//! Schedule scans, run independent checks together and serialize installations.
use crate::*;

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn coordinator_init(
    coordinator: *mut Coordinator,
    settings: *mut AppSettings,
    store: *mut SettingsStore,
    provider: UpdateProvider,
) {
    set_bytes(coordinator, 0, size_of::<Coordinator>());
    (*coordinator).settings = settings;
    (*coordinator).store = store;
    (*coordinator).provider = provider;
    if (*settings).schedule_enabled && !(*settings).next_run.has {
        let mut error: [u16; MSGN] = [0; MSGN];
        coordinator_recalculate_schedule(coordinator, error.as_mut_ptr(), MSGN);
    }
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn coordinator_is_busy(coordinator: *const Coordinator) -> bool {
    AtomicI32::from_ptr((&raw const (*coordinator).busy).cast_mut()).load(Ordering::Acquire) != 0
}

pub(crate) unsafe fn coordinator_recalculate_schedule(
    coordinator: *mut Coordinator,
    error: *mut u16,
    error_cap: usize,
) -> bool {
    let settings: *mut AppSettings = (*coordinator).settings;
    if (*settings).schedule_enabled {
        (*settings).next_run = coordinator_compute_next_run(&raw mut (*settings).schedule, dto_now());
    } else {
        (*settings).next_run.has = false;
    }
    store_save((*coordinator).store, settings, error, error_cap)
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn coordinator_compute_next_run(
    timing: *const ScheduleTiming,
    now: DateTimeOffset,
) -> DateTimeOffset {
    let timing = &*timing;
    if timing.mode == SCHEDULE_INTERVAL {
        let minutes = timing.interval_minutes.clamp(INTERVAL_MIN_MINUTES, INTERVAL_MAX_MINUTES);
        return dto_from_ticks(now.ticks + i64::from(minutes) * TICKS_PER_MINUTE);
    }

    let mut local = SYSTEMTIME::default();
    time_to_local(now.ticks, &raw mut local);
    let local_now = time_from_parts(&local);
    local.wHour = timing.daily_hour.clamp(0, 23) as u16;
    local.wMinute = timing.daily_minute.clamp(0, 59) as u16;
    local.wSecond = 0;
    local.wMilliseconds = 0;
    let mut candidate = time_from_parts(&local);
    if candidate <= local_now {
        candidate += TICKS_PER_DAY;
    }
    let days = timing.days();
    // Include a full week even when the only selected day is today.
    for day in 0..9 {
        let start = candidate + day * TICKS_PER_DAY;
        let mut wall = SYSTEMTIME::default();
        time_to_parts(start, &raw mut wall);
        if days & (1 << wall.wDayOfWeek) == 0 {
            continue;
        }
        // Skip a nonexistent spring minute. In a repeated hour choose the
        // first matching instant that has not already passed.
        for minute in 0..24 * 60 {
            if minute != 0 {
                time_to_parts(start + minute * TICKS_PER_MINUTE, &raw mut wall);
            }
            let instants = utc_instants(&wall);
            if instants[0].is_none() {
                continue;
            }
            if let Some(next) = instants.into_iter().flatten().find(|&utc| utc > now.ticks) {
                return dto_from_ticks(next);
            }
            break;
        }
    }
    dto_from_ticks(now.ticks + TICKS_PER_DAY)
}

unsafe fn write_activity(coordinator: *mut Coordinator, application: *const u16, message: *const u16, error: bool) {
    // The callback copies the row before returning. It never owns this buffer.
    let mut entry = ActivityEntry { time: dto_now(), is_error: error, ..zeroed() };
    str_copy(entry.application.as_mut_ptr(), entry.application.len(), application);
    str_copy(entry.message.as_mut_ptr(), entry.message.len(), message);
    store_log((*coordinator).store, &entry);
    if let Some(callback) = (*coordinator).events.activity {
        callback((*coordinator).events.context, &entry);
    }
}

unsafe fn notify_result(coordinator: *mut Coordinator, result: *const UpdateResult) {
    if let Some(callback) = (*coordinator).events.result_changed {
        callback((*coordinator).events.context, result);
    }
}

unsafe fn notify_summary(coordinator: *mut Coordinator, summary: *const u16, finished: bool) {
    if let Some(callback) = (*coordinator).events.summary_changed {
        callback((*coordinator).events.context, summary, finished);
    }
}

unsafe fn notify_busy(coordinator: *mut Coordinator, busy: bool) {
    if let Some(callback) = (*coordinator).events.busy_changed {
        callback((*coordinator).events.context, busy);
    }
}

// One private copy per monitored program. The worker may outlive changes
// in Settings. All child checks finish before the snapshot is dropped.
pub(crate) struct RunSnapshot {
    programs: *mut ProgramSettings,
    count: usize,
}

impl Drop for RunSnapshot {
    fn drop(&mut self) {
        unsafe {
            erase(self.programs, self.count * size_of::<ProgramSettings>());
            release(self.programs);
        }
    }
}

pub(crate) unsafe fn coordinator_begin(coordinator: *mut Coordinator) -> Option<RunSnapshot> {
    if atomic_compare_exchange(&raw mut (*coordinator).busy, 1, 0) != 0 {
        return None;
    }
    notify_busy(coordinator, true);
    let settings = &*(*coordinator).settings;
    let active = settings.programs.iter().take(settings.program_count as usize).filter(|p| p.enabled);
    let count = active.clone().count();
    let programs = xmalloc::<ProgramSettings>(count * size_of::<ProgramSettings>());
    for (i, program) in active.enumerate() {
        programs.add(i).write(*program);
    }
    Some(RunSnapshot { programs, count })
}

#[repr(C)]
#[derive(Clone, Copy)]
struct CheckJob {
    work: isize,
    provider: *const UpdateProvider,
    program: *const ProgramSettings,
    status: i32,
    result: UpdateResult,
}

unsafe fn check_one(
    provider: *const UpdateProvider,
    program: *const ProgramSettings,
    result: *mut UpdateResult,
) -> i32 {
    let Some(check) = (*provider).check else { return CALL_TIMED_OUT };
    check((*provider).context, program, GetTickCount64() + ((2 * 60) * 1000) as u64, result)
}

unsafe extern "system" fn check_worker(_instance: isize, context: *mut void, _work: isize) {
    let job: *mut CheckJob = context.cast::<CheckJob>();
    (*job).status = check_one((*job).provider, (*job).program, &raw mut (*job).result);
}

unsafe fn queue_checks(coordinator: *const Coordinator, programs: &[ProgramSettings]) -> *mut CheckJob {
    if !(*coordinator).parallel_checks || programs.len() <= 1 {
        return null_mut();
    }
    let jobs = xalloc::<CheckJob>((programs.len() - 1) * size_of::<CheckJob>());
    for (i, program) in programs[1..].iter().enumerate() {
        let job = jobs.add(i);
        (*job).provider = &raw const (*coordinator).provider;
        (*job).program = program;
        (*job).work = CreateThreadpoolWork(Some(check_worker), job.cast::<void>(), null());
        if (*job).work != 0 {
            SubmitThreadpoolWork((*job).work);
        }
    }
    jobs
}

pub(crate) unsafe fn coordinator_execute(
    coordinator: *mut Coordinator,
    snapshot: RunSnapshot,
    install_updates: bool,
) -> i32 {
    let programs = core::slice::from_raw_parts(snapshot.programs, snapshot.count);
    let mut updated: i32 = 0;
    let mut available: i32 = 0;
    let mut needs_attention: i32 = 0;
    let mut waiting: i32 = 0;
    let mut text: [u16; MSGN] = [0; MSGN];
    let result: *mut UpdateResult = xalloc::<UpdateResult>(size_of::<UpdateResult>());
    let shown: *mut UpdateResult = xalloc::<UpdateResult>(size_of::<UpdateResult>());
    'work: {
        if programs.is_empty() {
            notify_summary(coordinator, w!("Turn on monitoring for at least one program."), true);
            break 'work;
        }
        write_activity(
            coordinator,
            w!("Updater"),
            if install_updates {
                w!("Scan and automatic updates started.")
            } else {
                w!("Update check started. No updates will be installed during this check.")
            },
            false,
        );
        // An earlier install can invalidate a later check. Always check and install serially.
        let jobs: *mut CheckJob = if install_updates { null_mut() } else { queue_checks(coordinator, programs) };
        for (i, program) in programs.iter().enumerate() {
            let name: *const u16 = app_name(program.id);
            wide_format(text.as_mut_ptr(), MSGN, &[Text(w!("Checking ")), Text(name), Text(w!("..."))]);
            notify_summary(coordinator, text.as_ptr(), false);
            result_set(shown, program.id, STATE_CHECKING, w!(""), w!(""), w!("Checking for updates..."));
            notify_result(coordinator, shown);
            let job: *mut CheckJob = if !jobs.is_null() && (i != 0) { jobs.add(i - 1) } else { null_mut() };
            let mut status: i32;
            if !job.is_null() && ((*job).work != 0) {
                WaitForThreadpoolWorkCallbacks((*job).work, FALSE);
                CloseThreadpoolWork((*job).work);
                status = (*job).status;
                if status == CALL_OK {
                    *result = (*job).result;
                }
            } else {
                status = check_one(&raw mut (*coordinator).provider, program, result);
            }
            if status == CALL_OK {
                notify_result(coordinator, result);
                write_activity(
                    coordinator,
                    name,
                    (&raw const (*result).message).cast::<u16>(),
                    (*result).state == STATE_ERROR,
                );
                if (*result).state == STATE_UPDATE_AVAILABLE {
                    let mut usage: UsageResult = UsageResult { state: USAGE_IDLE, message: [0; MSGN] };
                    if install_updates
                        && program.auto_install
                        && program.wait_while_in_use
                        && !(*coordinator).provider.check_usage.is_some_and(|check| {
                            check(
                                (*coordinator).provider.context,
                                program,
                                GetTickCount64() + 30_000,
                                &raw mut usage,
                            ) == CALL_OK
                        })
                    {
                        // Never install when the busy check itself failed; the user asked to wait.
                        usage.state = USAGE_UNKNOWN;
                        wide_format(
                            (&raw mut usage.message).cast::<u16>(),
                            MSGN,
                            &[
                                Text(w!("Could not check whether ")),
                                Text(name),
                                Text(w!(" is in use, so the update was not installed.")),
                            ],
                        );
                    }
                    if usage.state != USAGE_IDLE {
                        *shown = *result;
                        if usage.state == USAGE_IN_USE {
                            wide_format(
                                (&raw mut (*shown).message).cast::<u16>(),
                                MSGN,
                                &[
                                    Text(w!("Update waiting: ")),
                                    Text((&raw const usage.message).cast::<u16>()),
                                    Text(w!(" It will be installed when ")),
                                    Text(name),
                                    Text(w!(" is not in use.")),
                                ],
                            );
                        } else {
                            wide_format(
                                (&raw mut (*shown).message).cast::<u16>(),
                                MSGN,
                                &[Text(w!("Update waiting: ")), Text((&raw const usage.message).cast::<u16>())],
                            );
                        }
                        notify_result(coordinator, shown);
                        write_activity(
                            coordinator,
                            name,
                            (&raw const (*shown).message).cast::<u16>(),
                            usage.state == USAGE_UNKNOWN,
                        );
                        if usage.state == USAGE_IN_USE {
                            waiting += 1;
                        } else {
                            needs_attention += 1;
                        }
                    } else if install_updates && program.auto_install {
                        wide_format(text.as_mut_ptr(), MSGN, &[Text(w!("Updating ")), Text(name), Text(w!("..."))]);
                        notify_summary(coordinator, text.as_ptr(), false);
                        *shown = *result;
                        (*shown).state = STATE_INSTALLING;
                        write_message(
                            (&raw mut (*shown).message).cast::<u16>(),
                            MSGN,
                            "Installing update. Keep the updater running.",
                        );
                        notify_result(coordinator, shown);
                        // Do not cancel or terminate a running installer just because the user hides the window.
                        *shown = *result;
                        status = (*coordinator).provider.install.map_or(CALL_TIMED_OUT, |install| {
                            install(
                                (*coordinator).provider.context,
                                program,
                                shown,
                                GetTickCount64() + 30 * 60_000,
                                result,
                            )
                        });
                        if status == CALL_OK {
                            notify_result(coordinator, result);
                            write_activity(
                                coordinator,
                                name,
                                (&raw const (*result).message).cast::<u16>(),
                                (*result).state == STATE_ERROR,
                            );
                            if ((*result).state == STATE_UPDATED) || ((*result).state == STATE_RESTART_REQUIRED) {
                                updated += 1;
                            } else if (*result).state == STATE_UPDATE_AVAILABLE {
                                waiting += 1;
                            } else if (*result).state != STATE_UP_TO_DATE {
                                needs_attention += 1;
                            }
                        }
                    } else {
                        available += 1;
                    }
                } else if ((*result).state == STATE_ERROR) || ((*result).state == STATE_NEEDS_SETUP) {
                    needs_attention += 1;
                }
            }
            if status != CALL_OK {
                // Provider errors can contain endpoint credentials. Show a safe category only.
                let message: *const u16 = if status == CALL_TIMED_OUT {
                    w!("The operation timed out. Check the program before retrying.")
                } else {
                    w!("The operation failed. Check the connection and program settings, then try again.")
                };
                result_set(shown, program.id, STATE_ERROR, w!(""), w!(""), message);
                notify_result(coordinator, shown);
                write_activity(coordinator, name, message, true);
                needs_attention += 1;
            }
        }
        release(jobs);
        let mut waiting_text: [u16; 80] = [0; 80];
        if waiting > 0 {
            wide_format(waiting_text.as_mut_ptr(), 80, &[Number(waiting), Text(w!(" waiting, "))]);
        }
        wide_format(
            text.as_mut_ptr(),
            MSGN,
            &[
                Text(w!("Finished: ")),
                Number(updated),
                Text(w!(" updated, ")),
                Number(available),
                Text(w!(" updates available, ")),
                Text(waiting_text.as_ptr()),
                Number(needs_attention),
                Text(w!(" need attention.")),
            ],
        );
        notify_summary(coordinator, text.as_ptr(), true);
        write_activity(coordinator, w!("Updater"), text.as_ptr(), false);
    }
    release(result);
    release(shown);
    drop(snapshot);
    atomic_set(&raw mut (*coordinator).busy, 0);
    notify_busy(coordinator, false);
    waiting
}

#[cfg(feature = "harness")]
#[no_mangle]
pub(crate) unsafe extern "system" fn coordinator_run(coordinator: *mut Coordinator, install_updates: bool) -> i32 {
    let Some(snapshot) = coordinator_begin(coordinator) else { return 0 };
    coordinator_execute(coordinator, snapshot, install_updates)
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn coordinator_schedule_due(
    coordinator: *mut Coordinator,
    error: *mut u16,
    error_cap: usize,
) -> i32 {
    let settings: *mut AppSettings = (*coordinator).settings;
    if !(*settings).schedule_enabled || coordinator_is_busy(coordinator) {
        return SCHEDULE_NOT_DUE;
    }
    if !(*settings).next_run.has {
        return if coordinator_recalculate_schedule(coordinator, error, error_cap) {
            SCHEDULE_NOT_DUE
        } else {
            SCHEDULE_SAVE_FAILED
        };
    }
    let now: DateTimeOffset = dto_now();
    if (*settings).next_run.ticks > now.ticks {
        return SCHEDULE_NOT_DUE;
    }
    // Persist the next due time before running.
    let previous: DateTimeOffset = (*settings).last_scheduled_run;
    let due: DateTimeOffset = (*settings).next_run;
    (*settings).last_scheduled_run = now;
    (*settings).next_run = coordinator_compute_next_run(&raw mut (*settings).schedule, now);
    if store_save((*coordinator).store, settings, error, error_cap) {
        return SCHEDULE_DUE;
    }
    // Nothing ran. Keep the original due time so the next timer tick retries the save.
    (*settings).last_scheduled_run = previous;
    (*settings).next_run = due;
    SCHEDULE_SAVE_FAILED
}

pub(crate) unsafe fn coordinator_schedule_finished(coordinator: *mut Coordinator, waiting: i32) {
    let settings: *mut AppSettings = (*coordinator).settings;
    if (waiting <= 0) || !(*settings).schedule_enabled {
        return;
    }
    // Try again soon instead of waiting a full interval or a whole day.
    let retry: DateTimeOffset = dto_from_ticks(time_now() + (IN_USE_RETRY_MINUTES as i64 * TICKS_PER_MINUTE));
    if !(*settings).next_run.has || (retry.ticks < (*settings).next_run.ticks) {
        let mut error: [u16; MSGN] = [0; MSGN];
        (*settings).next_run = retry;
        store_save((*coordinator).store, settings, error.as_mut_ptr(), MSGN);
    }
}

#[cfg(feature = "harness")]
#[no_mangle]
pub(crate) unsafe extern "system" fn coordinator_evaluate_schedule(coordinator: *mut Coordinator) {
    let mut error: [u16; MSGN] = [0; MSGN];
    if coordinator_schedule_due(coordinator, error.as_mut_ptr(), MSGN) == SCHEDULE_DUE {
        coordinator_schedule_finished(coordinator, coordinator_run(coordinator, true));
    }
}
