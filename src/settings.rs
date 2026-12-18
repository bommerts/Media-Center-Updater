//! Encrypted preferences, recovery writes and bounded activity logs.
use crate::*;

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn store_init(store: *mut SettingsStore, data_directory: *const u16) {
    set_bytes(store, 0, size_of::<SettingsStore>());
    if !data_directory.is_null() {
        if wide_len_bounded(data_directory, PATHN) < PATHN {
            str_copy((*store).data_directory.as_mut_ptr(), PATHN, data_directory);
        }
    } else {
        app_data_directory((&raw mut (*store).data_directory).cast::<u16>(), PATHN);
    }
    dir_create((&raw const (*store).data_directory).cast::<u16>());
    InitializeCriticalSection(&raw mut (*store).lock);
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn store_destroy(store: *mut SettingsStore) {
    DeleteCriticalSection(&raw mut (*store).lock);
}

unsafe fn is_arr(id: i32) -> bool {
    (id == APP_RADARR) || (id == APP_SONARR)
}

// Bind new protected keys to the specific app and address. Legacy dpapi: keys are upgraded on save.
unsafe fn key_context(id: i32, address: *const u16, context: *mut u16, cap: usize) -> CRYPT_INTEGER_BLOB {
    wide_format(context, cap, &[Number(id), Text(w!(":")), Text(address)]);
    let entropy: CRYPT_INTEGER_BLOB =
        CRYPT_INTEGER_BLOB { cbData: (wide_len(context) * size_of::<u16>()) as u32, pbData: context.cast::<u8>() };
    entropy
}

unsafe fn protect_key(program: *const ProgramSettings, out: *mut StrBuf) -> bool {
    let mut context: [u16; URLN + 16] = [0; URLN + 16];
    let mut entropy: CRYPT_INTEGER_BLOB = key_context(
        (*program).id,
        (&raw const (*program).server_url).cast::<u16>(),
        context.as_mut_ptr(),
        URLN + 16,
    );
    let bind: bool = is_arr((*program).id);
    let mut length: usize = 0;
    let utf8: *mut u8 = wide_to_utf8((&raw const (*program).api_key).cast::<u16>(), &raw mut length);
    let mut input: CRYPT_INTEGER_BLOB = CRYPT_INTEGER_BLOB { cbData: length as u32, pbData: utf8 };
    let mut output: CRYPT_INTEGER_BLOB = zeroed();
    let mut ok: bool = CryptProtectData(
        &raw mut input,
        null(),
        if bind { &raw mut entropy } else { null() },
        null(),
        null(),
        CRYPTPROTECT_UI_FORBIDDEN,
        &raw mut output,
    ) != 0;
    if ok {
        let mut chars: u32 = 0;
        CryptBinaryToStringW(
            output.pbData,
            output.cbData,
            CRYPT_STRING_BASE64 | CRYPT_STRING_NOCRLF,
            null_mut(),
            &raw mut chars,
        );
        let encoded: *mut u16 = xalloc::<u16>((chars as usize + 1) * size_of::<u16>());
        ok = CryptBinaryToStringW(
            output.pbData,
            output.cbData,
            CRYPT_STRING_BASE64 | CRYPT_STRING_NOCRLF,
            encoded,
            &raw mut chars,
        ) != 0;
        if ok {
            sb_append(out, if bind { w!("dpapi2:") } else { w!("dpapi:") });
            sb_append(out, encoded);
        }
        release(encoded);
        LocalFree(output.pbData.cast::<void>());
    }
    erase(utf8, length);
    release(utf8);
    ok
}

unsafe fn unprotect_key(mut stored: *const u16, program: *mut ProgramSettings) -> bool {
    let bound: bool = wide_cmp_n(stored, w!("dpapi2:"), 7) == 0;
    if !bound && (wide_cmp_n(stored, w!("dpapi:"), 6) != 0) {
        return false;
    }
    stored = stored.add((if bound { 7 } else { 6 }) as usize);
    let mut context: [u16; URLN + 16] = [0; URLN + 16];
    let mut entropy: CRYPT_INTEGER_BLOB = key_context(
        (*program).id,
        (&raw const (*program).server_url).cast::<u16>(),
        context.as_mut_ptr(),
        URLN + 16,
    );
    let mut bytes: u32 = 0;
    if (CryptStringToBinaryW(stored, 0, CRYPT_STRING_BASE64, null_mut(), &raw mut bytes, null_mut(), null_mut())
        == 0)
        || (bytes == 0)
    {
        return false;
    }
    let decoded: *mut u8 = xalloc::<u8>(bytes as usize);
    let mut ok: bool =
        CryptStringToBinaryW(stored, 0, CRYPT_STRING_BASE64, decoded, &raw mut bytes, null_mut(), null_mut()) != 0;
    let mut input: CRYPT_INTEGER_BLOB = CRYPT_INTEGER_BLOB { cbData: bytes, pbData: decoded };
    let mut output: CRYPT_INTEGER_BLOB = zeroed();
    ok = ok
        && (CryptUnprotectData(
            &raw mut input,
            null_mut(),
            if bound { &raw mut entropy } else { null() },
            null(),
            null(),
            CRYPTPROTECT_UI_FORBIDDEN,
            &raw mut output,
        ) != 0);
    if ok {
        // Reject invalid or truncated text, including embedded zeros.
        ok = (output.cbData != 0) && (output.cbData as usize <= ((KEYN - 1) * 3));
        if ok {
            let wide_bytes: usize = (output.cbData + 1) as usize * size_of::<u16>();
            let wide: *mut u16 = xmalloc::<u16>(wide_bytes);
            let n: usize = decode_utf8_strict(output.pbData as *const u8, output.cbData as usize, wide);
            ok = (n != 0) && (n < KEYN);
            if ok {
                copy_bytes((&raw mut (*program).api_key).cast::<u16>(), wide, (n + 1) * size_of::<u16>());
            }
            erase(wide, wide_bytes);
            release(wide);
        }
        erase(output.pbData, output.cbData as usize);
        LocalFree(output.pbData.cast::<void>());
    }
    release(decoded);
    ok
}

unsafe fn read_bool(object: *const JsonValue, name: *const u16, value: *mut bool, bad: *mut bool) {
    let member: *const JsonValue = json_get(object, name);
    if member.is_null() {
        return;
    }
    if (*member).kind == JSON_TRUE {
        *value = true;
    } else if (*member).kind == JSON_FALSE {
        *value = false;
    } else {
        *bad = true;
    }
}

unsafe fn read_int(object: *const JsonValue, name: *const u16, value: *mut i32, bad: *mut bool) {
    let member: *const JsonValue = json_get(object, name);
    if !member.is_null() && !json_int(member, value) {
        *bad = true;
    }
}

unsafe fn read_string(object: *const JsonValue, name: *const u16, value: *mut u16, cap: usize, bad: *mut bool) {
    let member: *const JsonValue = json_get(object, name);
    if member.is_null() {
        return;
    }
    if ((*member).kind == JSON_STRING) && (wide_len_bounded((*member).text, cap) < cap) {
        str_copy(value, cap, (*member).text);
    } else if (*member).kind == JSON_NULL {
        *value = 0;
    } else {
        *bad = true;
    }
}

unsafe fn read_time(object: *const JsonValue, name: *const u16, value: *mut DateTimeOffset, bad: *mut bool) {
    let member: *const JsonValue = json_get(object, name);
    if member.is_null() {
        return;
    }
    if (*member).kind == JSON_NULL {
        (*value).has = false;
    } else if ((*member).kind != JSON_STRING) || !dto_parse((*member).text, value) {
        *bad = true;
    }
}

unsafe fn parse_settings(root: *const JsonValue, settings: *mut AppSettings, key_failed: *mut bool) -> bool {
    if root.is_null() || ((*root).kind != JSON_OBJECT) {
        return false;
    }
    let mut bad: bool = false;
    let mut mode: i32 = 0;
    let mut unit: i32 = INTERVAL_HOURS;
    let mut hours: i32 = 0;
    let mut app_mode: i32 = 0;
    let mut app_unit: i32 = INTERVAL_DAYS;
    let schedule: *mut ScheduleTiming = &raw mut (*settings).schedule;
    let app_timing: *mut ScheduleTiming = &raw mut (*settings).app_update_timing;
    read_int(root, w!("SettingsVersion"), &raw mut (*settings).settings_version, &raw mut bad);
    if !(0..=SETTINGS_VERSION).contains(&(*settings).settings_version) {
        return false;
    }
    read_string(root, w!("Theme"), (&raw mut (*settings).theme).cast::<u16>(), 16, &raw mut bad);
    read_bool(root, w!("MinimizeToTray"), &raw mut (*settings).minimize_to_tray, &raw mut bad);
    read_bool(root, w!("StartMinimized"), &raw mut (*settings).start_minimized, &raw mut bad);
    read_bool(root, w!("ScheduleEnabled"), &raw mut (*settings).schedule_enabled, &raw mut bad);
    read_int(root, w!("ScheduleMode"), &raw mut mode, &raw mut bad);
    // Earlier versions saved the interval as whole hours, from 1 to 168.
    if !json_get(root, w!("IntervalMinutes")).is_null() {
        read_int(root, w!("IntervalMinutes"), &raw mut (*schedule).interval_minutes, &raw mut bad);
        read_int(root, w!("IntervalUnit"), &raw mut unit, &raw mut bad);
    } else if !json_get(root, w!("IntervalHours")).is_null() {
        read_int(root, w!("IntervalHours"), &raw mut hours, &raw mut bad);
        (*schedule).interval_minutes = hours.clamp(1, 168) * 60;
    }

    read_int(root, w!("DailyHour"), &raw mut (*schedule).daily_hour, &raw mut bad);
    read_int(root, w!("DailyMinute"), &raw mut (*schedule).daily_minute, &raw mut bad);
    read_int(root, w!("DailyDays"), &raw mut (*schedule).daily_days, &raw mut bad);
    read_time(root, w!("LastScheduledRun"), &raw mut (*settings).last_scheduled_run, &raw mut bad);
    read_time(root, w!("NextRun"), &raw mut (*settings).next_run, &raw mut bad);
    read_bool(root, w!("AppUpdateCheck"), &raw mut (*settings).app_update_check, &raw mut bad);
    read_bool(root, w!("AppUpdateInstall"), &raw mut (*settings).app_update_install, &raw mut bad);
    // Versions before 0.4.3 always checked once a day, which is still the default.
    read_int(root, w!("AppUpdateMode"), &raw mut app_mode, &raw mut bad);
    read_int(root, w!("AppUpdateIntervalMinutes"), &raw mut (*app_timing).interval_minutes, &raw mut bad);
    read_int(root, w!("AppUpdateIntervalUnit"), &raw mut app_unit, &raw mut bad);
    read_int(root, w!("AppUpdateHour"), &raw mut (*app_timing).daily_hour, &raw mut bad);
    read_int(root, w!("AppUpdateMinute"), &raw mut (*app_timing).daily_minute, &raw mut bad);
    read_int(root, w!("AppUpdateDays"), &raw mut (*app_timing).daily_days, &raw mut bad);
    read_time(root, w!("LastAppUpdateCheck"), &raw mut (*settings).last_app_update_check, &raw mut bad);
    // Keep the saved order, drop unknown or repeated apps, then add any that are missing.
    let programs: *const JsonValue = json_get(root, w!("Programs"));
    if !programs.is_null() {
        if ((*programs).kind != JSON_ARRAY) && ((*programs).kind != JSON_NULL) {
            return false;
        }
        (*settings).program_count = 0;
        {
            let mut item: *const JsonValue = (*programs).first;
            while !item.is_null() {
                if (*item).kind == JSON_NULL {
                    item = (*item).next;
                    continue;
                }
                if (*item).kind != JSON_OBJECT {
                    return false;
                }
                let mut id: i32 = 0;
                if !json_int(json_get(item, w!("Id")), &raw mut id) {
                    return false;
                }
                if !(0..APP_COUNT).contains(&id) || !settings_program(settings, id).is_null() {
                    item = (*item).next;
                    continue;
                }
                // Defaults already cleared all five slots. Populate each once in the saved order.
                let index = (*settings).program_count as usize;
                (*settings).program_count += 1;
                let program = &raw mut (*settings).programs[index];
                (*program).id = id;
                (*program).enabled = true;
                (*program).auto_install = true;
                (*program).wait_while_in_use = true;
                (*program).server_url[0] = 0;
                (*program).api_key[0] = 0;
                read_bool(item, w!("Enabled"), &raw mut (*program).enabled, &raw mut bad);
                read_bool(item, w!("AutoInstall"), &raw mut (*program).auto_install, &raw mut bad);
                read_string(
                    item,
                    w!("ServerUrl"),
                    (&raw mut (*program).server_url).cast::<u16>(),
                    URLN,
                    &raw mut bad,
                );
                let key: *const JsonValue = json_get(item, w!("ApiKey"));
                if !key.is_null() && ((*key).kind == JSON_STRING) {
                    if (*(*key).text != 0) && !unprotect_key((*key).text, program) {
                        (*program).api_key[0] = 0;
                        *key_failed = true;
                    }
                } else if !key.is_null() && ((*key).kind != JSON_NULL) {
                    bad = true;
                }

                read_bool(item, w!("WaitWhileInUse"), &raw mut (*program).wait_while_in_use, &raw mut bad);
                item = (*item).next;
            }
        }
        for id in 0..APP_COUNT {
            if settings_program(settings, id).is_null() {
                let index = (*settings).program_count as usize;
                (*settings).program_count += 1;
                program_defaults(&raw mut (*settings).programs[index], id);
            }
        }
    }
    if bad {
        return false;
    }
    (*schedule).mode = mode;
    (*schedule).interval_unit = unit;
    (*schedule).normalize();
    (*app_timing).mode = app_mode;
    (*app_timing).interval_unit = app_unit;
    (*app_timing).normalize();
    if ((wide_cmp((&raw const (*settings).theme).cast::<u16>(), w!("Dark")) != 0)
        && (wide_cmp((&raw const (*settings).theme).cast::<u16>(), w!("Light")) != 0))
        && (wide_cmp((&raw const (*settings).theme).cast::<u16>(), w!("System")) != 0)
    {
        str_copy((&raw mut (*settings).theme).cast::<u16>(), 16, w!("Dark"));
    }
    // Version 0.3.0 saved "wait while in use" as off. It is now on by default so updates never interrupt an app.
    if (*settings).settings_version < 1 {
        for i in 0..(*settings).program_count {
            (*settings).programs[i as usize].wait_while_in_use = true;
        }
    }
    (*settings).settings_version = SETTINGS_VERSION;
    true
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn store_load(store: *mut SettingsStore, settings: *mut AppSettings) {
    let mut path: [u16; PATHN] = [0; PATHN];
    let mut data: *mut u8 = null_mut();
    let mut length: usize = 0;
    (*store).load_warning[0] = 0;
    (*store).saved_size = 0;
    settings_defaults(settings);
    path_join(path.as_mut_ptr(), PATHN, (&raw const (*store).data_directory).cast::<u16>(), w!("settings.json"));
    if path[0] == 0 {
        write_message(
            (*store).load_warning.as_mut_ptr(),
            256,
            "The settings path is missing or too long. Scheduled updates are paused.",
        );
        return;
    }
    let read: i32 = file_read_all(path.as_ptr(), SETTINGS_LIMIT, &raw mut data, &raw mut length);
    if read == FR_MISSING {
        return;
    }
    let doc: *mut JsonDoc = if read == FR_OK { json_parse_utf8(data, length) } else { null_mut() };
    release(data);
    let mut key_failed: bool = false;
    let ok: bool = !doc.is_null() && parse_settings((*doc).root, settings, &raw mut key_failed);
    json_free(doc);
    if !ok {
        // Keep the original file for diagnosis; never silently resume an unknown schedule.
        settings_defaults(settings);
        write_message((&raw mut (*store).load_warning).cast::<u16>(), 256, "Settings could not be loaded. The schedule is off. Review Settings and choose Save connections to back up and replace the original file.");
        return;
    }
    if key_failed {
        (*settings).schedule_enabled = false;
        write_message((&raw mut (*store).load_warning).cast::<u16>(), 256, "A saved API key could not be read. Review the keys, choose Save connections, then enable the schedule again.");
    }
}

unsafe fn write_time(sb: *mut StrBuf, name: *const u16, value: *const DateTimeOffset) {
    let mut text: [u16; 64] = [0; 64];
    sb_format(sb, &[Text(w!("  \"")), Text(name), Text(w!("\": "))]);
    if (*value).has {
        dto_format(value, text.as_mut_ptr(), 64);
        json_write_string(sb, text.as_ptr());
    } else {
        sb_append(sb, w!("null"));
    }
    sb_append(sb, w!(",\n"));
}

unsafe fn bool_text(value: bool) -> *const u16 {
    if value {
        w!("true")
    } else {
        w!("false")
    }
}

unsafe fn digest(data: *const void, size: usize, hash: *mut u8) -> bool {
    (size <= SETTINGS_LIMIT)
        && (BCryptHash(BCRYPT_SHA256_ALG_HANDLE, null(), 0, data as *mut u8, size as u32, hash, 32) >= 0)
}

// Hash the actual fields in a fixed order. Padding bytes and the old suffix
// left after editing a text box are not settings. Never keep an extra copy
// of a plaintext key. A failed hash simply forces a normal save.
unsafe fn input_digest(settings: *const AppSettings, output: *mut u8) -> bool {
    let s = &*settings;
    let mut hash = null_mut();
    if BCryptCreateHash(BCRYPT_SHA256_ALG_HANDLE, &raw mut hash, null_mut(), 0, null(), 0, 0) < 0 {
        return false;
    }
    let numbers = |values: &[i64]| {
        BCryptHashData(hash, values.as_ptr().cast(), core::mem::size_of_val(values) as u32, 0) >= 0
    };
    let text = |values: &[u16]| {
        let units = terminated(values);
        numbers(&[units.len() as i64])
            && (units.is_empty()
                || BCryptHashData(hash, units.as_ptr().cast(), core::mem::size_of_val(units) as u32, 0) >= 0)
    };
    let timing = |t: &ScheduleTiming| {
        numbers(&[
            t.mode as i64,
            t.interval_minutes as i64,
            t.interval_unit as i64,
            t.daily_hour as i64,
            t.daily_minute as i64,
            t.daily_days as i64,
        ])
    };
    let date = |t: &DateTimeOffset| numbers(&[t.has as i64, t.ticks, t.offset_minutes as i64]);
    let ok = numbers(&[
        s.settings_version as i64,
        s.minimize_to_tray as i64,
        s.start_minimized as i64,
        s.schedule_enabled as i64,
        s.app_update_check as i64,
        s.app_update_install as i64,
        s.program_count as i64,
    ]) && text(&s.theme)
        && timing(&s.schedule)
        && timing(&s.app_update_timing)
        && date(&s.last_scheduled_run)
        && date(&s.next_run)
        && date(&s.last_app_update_check)
        && s.programs.iter().take(s.program_count as usize).all(|p| {
            numbers(&[p.id as i64, p.enabled as i64, p.auto_install as i64, p.wait_while_in_use as i64])
                && text(&p.server_url)
                && text(&p.api_key)
        })
        && BCryptFinishHash(hash, output, 32, 0) >= 0;
    BCryptDestroyHash(hash);
    ok
}

// Reuse a successful write only if the encrypted file still matches. The
// caller holds the settings lock, and an external change invalidates the cache.
unsafe fn already_saved(store: *mut SettingsStore, settings: *const AppSettings) -> bool {
    let mut hash = [0; 32];
    if (*store).saved_size == 0
        || (*store).load_warning[0] != 0
        || !input_digest(settings, hash.as_mut_ptr())
        || hash != (*store).saved_input_hash
    {
        return false;
    }
    let mut path = [0; PATHN];
    let mut data = null_mut();
    let mut length = 0;
    path_join(path.as_mut_ptr(), PATHN, (*store).data_directory.as_ptr(), w!("settings.json"));
    let same = file_read_all(path.as_ptr(), (*store).saved_size, &raw mut data, &raw mut length) == FR_OK
        && length == (*store).saved_size
        && digest(data.cast(), length, hash.as_mut_ptr())
        && hash == (*store).saved_file_hash;
    release(data);
    same
}

unsafe fn save(
    store: *mut SettingsStore,
    settings: *const AppSettings,
    reviewed: bool,
    error: *mut u16,
    error_cap: usize,
) -> bool {
    if !(0..=APP_COUNT).contains(&(*settings).program_count) {
        write_message(error, error_cap, "The number of applications is invalid.");
        return false;
    }
    let recovery: bool = (*store).load_warning[0] != 0;
    if recovery && !reviewed {
        str_copy(error, error_cap, (&raw const (*store).load_warning).cast::<u16>());
        return false;
    }
    for i in 0..(*settings).program_count {
        let program: *const ProgramSettings = &raw const (*settings).programs[i as usize];
        if !is_arr((*program).id) || ((*program).server_url[0] == 0) {
            continue;
        }
        if !valid_api_address(terminated(&(*program).server_url)) {
            wide_format(
                error,
                error_cap,
                &[
                    Text(w!("Use an HTTP or HTTPS address for ")),
                    Text(app_name((*program).id)),
                    Text(w!(" without credentials, a query or a fragment.")),
                ],
            );
            return false;
        }
    }
    let mut sb: StrBuf = zeroed();
    let mut ok: bool = true;
    sb_init(&raw mut sb);
    sb_format(
        &raw mut sb,
        &[Text(w!("{\n  \"SettingsVersion\": ")), Number(SETTINGS_VERSION), Text(w!(",\n  \"Theme\": "))],
    );
    json_write_string(&raw mut sb, (&raw const (*settings).theme).cast::<u16>());
    sb_format(
        &raw mut sb,
        &[
            Text(w!(",\n  \"MinimizeToTray\": ")),
            Text(bool_text((*settings).minimize_to_tray)),
            Text(w!(",\n  \"StartMinimized\": ")),
            Text(bool_text((*settings).start_minimized)),
            Text(w!(",\n  \"ScheduleEnabled\": ")),
            Text(bool_text((*settings).schedule_enabled)),
            Text(w!(",\n  \"ScheduleMode\": ")),
            Number((*settings).schedule.mode),
            Text(w!(",\n  \"IntervalMinutes\": ")),
            Number((*settings).schedule.interval_minutes),
            Text(w!(",\n  \"IntervalUnit\": ")),
            Number((*settings).schedule.interval_unit),
            Text(w!(",\n  \"DailyHour\": ")),
            Number((*settings).schedule.daily_hour),
            Text(w!(",\n  \"DailyMinute\": ")),
            Number((*settings).schedule.daily_minute),
            Text(w!(",\n  \"DailyDays\": ")),
            Number((*settings).schedule.daily_days),
            Text(w!(",\n")),
        ],
    );
    write_time(&raw mut sb, w!("LastScheduledRun"), &raw const (*settings).last_scheduled_run);
    write_time(&raw mut sb, w!("NextRun"), &raw const (*settings).next_run);
    sb_format(
        &raw mut sb,
        &[
            Text(w!("  \"AppUpdateCheck\": ")),
            Text(bool_text((*settings).app_update_check)),
            Text(w!(",\n  \"AppUpdateInstall\": ")),
            Text(bool_text((*settings).app_update_install)),
            Text(w!(",\n  \"AppUpdateMode\": ")),
            Number((*settings).app_update_timing.mode),
            Text(w!(",\n  \"AppUpdateIntervalMinutes\": ")),
            Number((*settings).app_update_timing.interval_minutes),
            Text(w!(",\n  \"AppUpdateIntervalUnit\": ")),
            Number((*settings).app_update_timing.interval_unit),
            Text(w!(",\n  \"AppUpdateHour\": ")),
            Number((*settings).app_update_timing.daily_hour),
            Text(w!(",\n  \"AppUpdateMinute\": ")),
            Number((*settings).app_update_timing.daily_minute),
            Text(w!(",\n  \"AppUpdateDays\": ")),
            Number((*settings).app_update_timing.daily_days),
            Text(w!(",\n")),
        ],
    );
    write_time(&raw mut sb, w!("LastAppUpdateCheck"), &raw const (*settings).last_app_update_check);
    sb_append(&raw mut sb, w!("  \"Programs\": ["));
    {
        let mut i: i32 = 0;
        while (i < (*settings).program_count) && ok {
            let program: *const ProgramSettings = &raw const (*settings).programs[i as usize];
            sb_format(
                &raw mut sb,
                &[
                    Text(if i != 0 { w!(",") } else { w!("") }),
                    Text(w!("\n    {\n      \"Id\": ")),
                    Number((*program).id),
                    Text(w!(",\n      \"Enabled\": ")),
                    Text(bool_text((*program).enabled)),
                    Text(w!(",\n      \"AutoInstall\": ")),
                    Text(bool_text((*program).auto_install)),
                    Text(w!(",\n      \"ServerUrl\": ")),
                ],
            );
            json_write_string(&raw mut sb, (&raw const (*program).server_url).cast::<u16>());
            sb_append(&raw mut sb, w!(",\n      \"ApiKey\": \""));
            if (*program).api_key[0] != 0 {
                ok = protect_key(program, &raw mut sb);
            }
            sb_format(
                &raw mut sb,
                &[
                    Text(w!("\",\n      \"WaitWhileInUse\": ")),
                    Text(bool_text((*program).wait_while_in_use)),
                    Text(w!("\n    }")),
                ],
            );
            i += 1;
        }
    }
    sb_append(&raw mut sb, w!("\n  ]\n}"));
    if !ok {
        write_message(error, error_cap, "Windows could not encrypt an API key.");
    } else {
        let mut path: [u16; PATHN] = [0; PATHN];
        let mut temporary: [u16; PATHN] = [0; PATHN];
        let mut length: usize = 0;
        let utf8: *mut u8 = wide_to_utf8(sb.p, &raw mut length);
        path_join(
            path.as_mut_ptr(),
            PATHN,
            (&raw const (*store).data_directory).cast::<u16>(),
            w!("settings.json"),
        );
        path_join(temporary.as_mut_ptr(), PATHN, (*store).data_directory.as_ptr(), w!("settings.json.tmp"));
        EnterCriticalSection(&raw mut (*store).lock);
        let wrote: bool = file_write_all(temporary.as_ptr(), utf8.cast::<void>(), length);
        if wrote && recovery {
            let mut backup: [u16; PATHN] = [0; PATHN];
            path_join(
                backup.as_mut_ptr(),
                PATHN,
                (&raw const (*store).data_directory).cast::<u16>(),
                w!("settings.previous.json"),
            );
            ok = backup[0] != 0
                && ReplaceFileW(path.as_ptr(), temporary.as_ptr(), backup.as_ptr(), 0, null(), null()) != FALSE;
            if ok {
                (*store).load_warning[0] = 0;
            }
        } else {
            ok = wrote && (MoveFileExW(temporary.as_ptr(), path.as_ptr(), MOVEFILE_REPLACE_EXISTING) != 0);
        }
        let code: u32 = GetLastError();
        if !ok {
            DeleteFileW(temporary.as_ptr());
        } else {
            (*store).saved_size = if input_digest(settings, (&raw mut (*store).saved_input_hash).cast())
                && digest(utf8.cast::<void>(), length, (&raw mut (*store).saved_file_hash).cast::<u8>())
            {
                length
            } else {
                0
            };
        }
        LeaveCriticalSection(&raw mut (*store).lock);
        release(utf8);
        if !ok {
            let mut reason: [u16; 300] = [0; 300];
            win_error_text(code, reason.as_mut_ptr(), 300);
            wide_format(
                error,
                error_cap,
                &[Text(w!("The settings file could not be written. ")), Text(reason.as_ptr())],
            );
        }
    }
    erase(sb.p, sb.len * size_of::<u16>());
    sb_free(&raw mut sb);
    ok
}

#[cfg_attr(feature = "harness", no_mangle)]
#[inline(never)]
pub(crate) unsafe extern "system" fn store_save(
    store: *mut SettingsStore,
    settings: *const AppSettings,
    error: *mut u16,
    error_cap: usize,
) -> bool {
    save(store, settings, false, error, error_cap)
}

// Scheduled and explicitly reviewed saves always go through the full write path.
#[cfg_attr(feature = "harness", no_mangle)]
#[inline(never)]
pub(crate) unsafe extern "system" fn store_save_if_changed(
    store: *mut SettingsStore,
    settings: *const AppSettings,
    error: *mut u16,
    error_cap: usize,
) -> bool {
    EnterCriticalSection(&raw mut (*store).lock);
    let same: bool = already_saved(store, settings);
    LeaveCriticalSection(&raw mut (*store).lock);
    same || store_save(store, settings, error, error_cap)
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn store_save_reviewed(
    store: *mut SettingsStore,
    settings: *const AppSettings,
    error: *mut u16,
    error_cap: usize,
) -> bool {
    save(store, settings, true, error, error_cap)
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn store_log(store: *mut SettingsStore, entry: *const ActivityEntry) -> bool {
    let mut path: [u16; PATHN] = [0; PATHN];
    let mut previous: [u16; PATHN] = [0; PATHN];
    let mut time: [u16; 64] = [0; 64];
    let mut sb: StrBuf = zeroed();
    sb_init(&raw mut sb);
    dto_format(&raw const (*entry).time, time.as_mut_ptr(), 64);
    sb_append(&raw mut sb, w!("{\"Time\":"));
    json_write_string(&raw mut sb, time.as_ptr());
    sb_append(&raw mut sb, w!(",\"Application\":"));
    json_write_string(&raw mut sb, (&raw const (*entry).application).cast::<u16>());
    sb_append(&raw mut sb, w!(",\"Message\":"));
    json_write_string(&raw mut sb, (&raw const (*entry).message).cast::<u16>());
    sb_format(&raw mut sb, &[Text(w!(",\"IsError\":")), Text(bool_text((*entry).is_error)), Text(w!("}\r\n"))]);
    let mut length: usize = 0;
    let utf8: *mut u8 = wide_to_utf8(sb.p, &raw mut length);
    sb_free(&raw mut sb);
    path_join(path.as_mut_ptr(), PATHN, (&raw const (*store).data_directory).cast::<u16>(), w!("activity.jsonl"));
    path_join(
        previous.as_mut_ptr(),
        PATHN,
        (&raw const (*store).data_directory).cast::<u16>(),
        w!("activity.previous.jsonl"),
    );
    EnterCriticalSection(&raw mut (*store).lock);
    let ok: bool = file_append_rotated(path.as_ptr(), previous.as_ptr(), utf8.cast::<void>(), length, 2000000);
    LeaveCriticalSection(&raw mut (*store).lock);
    release(utf8);
    ok
}

// Search backwards without reading before the start of the tail buffer.
unsafe fn line_start(data: *const u8, mut end: usize) -> usize {
    let lf: __m128i = _mm_set1_epi8(b'\n' as i8);
    while end >= 16 {
        end -= 16;
        let bytes: __m128i = _mm_loadu_si128(data.add(end).cast::<__m128i>());
        let mut index: u32 = 0;
        if last_bit(&raw mut index, _mm_movemask_epi8(_mm_cmpeq_epi8(bytes, lf))) {
            return (end + index as usize) + 1;
        }
    }
    while (end != 0) && (*data.add(end - 1) != b'\n') {
        end -= 1;
    }
    end
}

#[cfg(feature = "harness")]
#[no_mangle]
pub(crate) unsafe extern "system" fn store_read_recent_activity(
    store: *mut SettingsStore,
    entries: *mut ActivityEntry,
    max_entries: i32,
) -> i32 {
    if entries.is_null() {
        return 0;
    }
    read_recent_activity(store, max_entries, |_| entries)
}

// A full list cannot use an older entry or an earlier line with the
// same time. Read the timestamp written by store_log before decoding
// the rest. Other formats and possible duplicate keys use the full parser.
pub(crate) fn can_skip_activity(line: &[u8], cutoff: i64) -> bool {
    const STAMP_LEN: usize = "yyyy-MM-ddTHH:mm:ss.fffffff+hh:mm".len();
    let Some((stamp, tail)) = line.strip_prefix(br#"{"Time":""#).and_then(<[u8]>::split_first_chunk::<STAMP_LEN>)
    else {
        return false;
    };
    if tail.first() != Some(&b'"') || tail.len() < 17 {
        return false;
    }
    // A later Time key wins. Fall back on any "Ti" or escape, including
    // escaped key names. Two loads check 16 possible starting positions.
    let mut i = tail.len() - 17;
    loop {
        // SAFETY: both 16-byte windows are within the last 17 bytes or earlier.
        unsafe {
            let p = tail.as_ptr().add(i);
            let a = _mm_loadu_si128(p.cast());
            let b = _mm_loadu_si128(p.add(1).cast());
            let name = _mm_and_si128(
                _mm_cmpeq_epi8(a, _mm_set1_epi8(b'T' as i8)),
                _mm_cmpeq_epi8(b, _mm_set1_epi8(b'i' as i8)),
            );
            let escaped = _mm_cmpeq_epi8(a, _mm_set1_epi8(b'\\' as i8));
            if _mm_movemask_epi8(_mm_or_si128(name, escaped)) != 0 {
                return false;
            }
        }
        if i == 0 {
            break;
        }
        i = i.saturating_sub(16);
    }
    let text = stamp.map(u16::from);
    date_time(&text).is_some_and(|when| when.ticks <= cutoff)
}

// Request only as many rows as we can display, or none for an empty log.
// The caller supplies writable storage for that capacity and owns it on return.
#[inline(never)]
pub(crate) unsafe fn read_recent_activity(
    store: *const SettingsStore,
    max_entries: i32,
    storage: impl FnOnce(usize) -> *mut ActivityEntry,
) -> i32 {
    const LINES: i32 = 100;
    if max_entries <= 0 {
        return 0;
    }
    let mut path = [0; PATHN];
    path_join(path.as_mut_ptr(), PATHN, (*store).data_directory.as_ptr(), w!("activity.jsonl"));
    let Ok(file) = InputFile::open(path.as_ptr()) else { return 0 };
    let Ok(file_size) = file.size(64 * 1024 * 1024) else { return 0 };
    if file_size == 0 {
        return 0;
    }

    // Read just the tail of a normal log. Only expand the window if the
    // last 100 lines are longer than expected, up to the file size cap.
    let mut data = null_mut();
    #[derive(Clone, Copy, Default)]
    struct Span {
        start: usize,
        length: usize,
    }
    let mut spans = [Span::default(); LINES as usize];
    let mut lines;
    let mut length;
    let mut window = 16 * 1024;
    loop {
        let want = file_size.min(window);
        let offset = file_size - want;
        if !file.seek(offset) {
            release(data);
            return 0;
        }
        data = xrealloc::<u8>(data, want);
        length = 0;
        while length < want {
            let Ok(read) = file.read(data.add(length), want - length) else {
                release(data);
                return 0;
            };
            if read == 0 {
                break;
            }
            length += read;
        }
        // Only the last 100 physical lines qualify, even when a line is damaged.
        // Discard a partial first line unless this window starts at byte zero.
        let mut end: usize = length;
        if (end != 0) && (*data.add(end - 1) == b'\n') {
            end -= 1;
        }
        lines = 0;
        while lines < LINES {
            let start: usize = line_start(data, end);
            if (start == 0) && (offset != 0) {
                break;
            }
            spans[lines as usize] = Span { start, length: end - start };
            lines += 1;
            if start == 0 {
                break;
            }
            end = start - 1;
        }
        if (lines == LINES) || (offset == 0) {
            break;
        }
        window *= 2;
    }
    drop(file);
    if length == 0 || lines == 0 {
        release(data);
        return 0;
    }
    // Rank indices while parsing. Reading backwards and inserting after
    // equal timestamps gives the later physical line priority on ties.
    let mut reader = JsonLines::new();
    let mut order = [0_usize; LINES as usize];
    let mut count = 0_usize;
    let capacity = max_entries.min(lines) as usize;
    let entries = storage(capacity);
    if entries.is_null() {
        release(data);
        return 0;
    }
    let buffer = core::slice::from_raw_parts(data, length);
    for span in &spans[..lines as usize] {
        let line = &buffer[span.start..span.start + span.length];
        if count == capacity && can_skip_activity(line, (*entries.add(order[count - 1])).time.ticks) {
            continue;
        }
        let Some(root) = reader.read(line) else {
            continue;
        };
        let mut when: DateTimeOffset = zeroed();
        if !dto_parse(json_string(root, w!("Time")), &raw mut when)
            || (count == capacity && when.ticks <= (*entries.add(order[count - 1])).time.ticks)
        {
            continue;
        }
        let slot = if count == capacity {
            order[count - 1]
        } else {
            count += 1;
            count - 1
        };
        let mut at = count - 1;
        while at != 0 && (*entries.add(order[at - 1])).time.ticks < when.ticks {
            order[at] = order[at - 1];
            at -= 1;
        }
        order[at] = slot;
        let entry = entries.add(slot);
        entry.write_bytes(0, 1);
        (*entry).time = when;
        str_copy((*entry).application.as_mut_ptr(), 64, json_string(root, w!("Application")));
        str_copy((*entry).message.as_mut_ptr(), MSGN, json_string(root, w!("Message")));
        (*entry).is_error = json_is_true(root, w!("IsError"));
    }
    release(data);

    // Chronological files need no moves. Otherwise follow each cycle once.
    let rows = core::slice::from_raw_parts_mut(entries, count);
    for i in 0..count {
        if order[i] == i {
            continue;
        }
        let temp = rows[i];
        let mut to = i;
        while order[to] != i {
            let from = order[to];
            rows[to] = rows[from];
            order[to] = to;
            to = from;
        }
        rows[to] = temp;
        order[to] = to;
    }
    count as i32
}
