//! Single instance, message loop and orderly installer handoff.
use crate::*;

static mut SETTINGS: AppSettings = unsafe { zeroed() };
static mut STORE: SettingsStore = unsafe { zeroed() };
static mut PROVIDERS: Providers = unsafe { zeroed() };
static mut COORDINATOR: Coordinator = unsafe { zeroed() };
unsafe fn has_argument(count: i32, arguments: *mut *mut u16, name: *const u16, ignore_case: bool) -> bool {
    for i in 1..count {
        if if ignore_case {
            str_ieq(*arguments.add(i as usize), name)
        } else {
            wide_cmp(*arguments.add(i as usize), name) == 0
        } {
            return true;
        }
    }
    false
}

unsafe extern "system" fn record_crash(exception: *const EXCEPTION_POINTERS) -> i32 {
    let mut path: [u16; PATHN] = [0; PATHN];
    let mut previous: [u16; PATHN] = [0; PATHN];
    let mut line: [u16; 200] = [0; 200];
    let mut utf8: [u8; 512] = [0; 512];
    let mut now: DateTimeOffset = dto_now();
    dto_format(&raw mut now, line.as_mut_ptr(), 200);
    let used: usize = wide_len(line.as_ptr());
    wide_format(
        line.as_mut_ptr().add(used),
        200 - used,
        &[
            Text(w!(" Exception 0x")),
            Hex((*(*exception).ExceptionRecord).ExceptionCode as usize, 8),
            Text(w!(" at ")),
            Hex((*(*exception).ExceptionRecord).ExceptionAddress as usize, 16),
            Text(w!("\r\n")),
        ],
    );
    // Avoid heap allocations inside an unhandled exception filter, and rotate crash.log so it never grows unbounded.
    let bytes: i32 = WideCharToMultiByte(
        CP_UTF8,
        0,
        line.as_ptr(),
        -1,
        utf8.as_mut_ptr(),
        size_of::<[u8; 512]>() as i32,
        null(),
        null_mut(),
    );
    if bytes > 1 {
        path_join(path.as_mut_ptr(), PATHN, (&raw const STORE.data_directory).cast::<u16>(), w!("crash.log"));
        path_join(
            previous.as_mut_ptr(),
            PATHN,
            (&raw const STORE.data_directory).cast::<u16>(),
            w!("crash.previous.log"),
        );
        file_append_rotated(
            path.as_ptr(),
            previous.as_ptr(),
            utf8.as_ptr().cast::<void>(),
            (bytes - 1) as usize,
            (512 * 1024) as usize,
        );
    }
    EXCEPTION_EXECUTE_HANDLER
}

unsafe extern "system" fn show_requested(_context: *mut void, _timed_out: bool) {
    main_window_show();
}

pub(crate) unsafe fn window_main(
    instance: *mut void,
    _previous: *mut void,
    _command_line: *mut u16,
    show_command: i32,
) -> i32 {
    let mut count: i32 = 0;
    let arguments: *mut *mut u16 = CommandLineToArgvW(GetCommandLineW(), &raw mut count);
    if arguments.is_null() {
        count = 0;
    }
    // Used by the uninstaller: remove the sign-in startup task, then quit without showing a window.
    if has_argument(count, arguments, w!("--remove-startup"), true) {
        let mut error: [u16; MSGN] = [0; MSGN];
        startup_set(false, error.as_mut_ptr(), MSGN);
        if !arguments.is_null() {
            LocalFree(arguments.cast::<void>());
        }
        return 0;
    }
    // One updater per desktop session, including elevated and ordinary launches.
    let mutex: *mut void = CreateMutexW(null(), TRUE, INSTANCE_MUTEX);
    if mutex.is_null() {
        if !arguments.is_null() {
            LocalFree(arguments.cast::<void>());
        }
        return 0;
    }
    let mut first: bool = GetLastError() != ERROR_ALREADY_EXISTS;
    if !first && has_argument(count, arguments, w!("--elevated-handoff"), false) {
        // The copy that asked for administrator rights is closing; wait for it to let go.
        let waited: u32 = WaitForSingleObject(mutex, 15000);
        first = (waited == WAIT_OBJECT_0) || (waited == WAIT_ABANDONED);
    }
    if !first {
        let existing: *mut void = OpenEventW(EVENT_MODIFY_STATE, FALSE, SHOW_EVENT);
        if !existing.is_null() {
            SetEvent(existing);
            CloseHandle(existing);
        }
        CloseHandle(mutex);
        if !arguments.is_null() {
            LocalFree(arguments.cast::<void>());
        }
        return 0;
    }
    let show_event: *mut void = CreateEventW(null(), FALSE, FALSE, SHOW_EVENT);
    let mut show_wait: *mut void = null_mut();
    let start_in_tray: bool = has_argument(count, arguments, w!("--tray"), true);
    if !arguments.is_null() {
        LocalFree(arguments.cast::<void>());
    }
    store_init(&raw mut STORE, null());
    SetUnhandledExceptionFilter(Some(record_crash));
    store_load(&raw mut STORE, &raw mut SETTINGS);
    // Installation logs from earlier updates would otherwise pile up for good.
    providers_prune_downloads((&raw const STORE.data_directory).cast::<u16>());
    self_update_prune((&raw const STORE.data_directory).cast::<u16>());
    providers_init(&raw mut PROVIDERS, None, null_mut());
    coordinator_init(
        &raw mut COORDINATOR,
        &raw mut SETTINGS,
        &raw mut STORE,
        providers_interface(&raw mut PROVIDERS),
    );
    // Each built-in check owns its requests and responses.
    COORDINATOR.parallel_checks = true;
    let mut exit_code: i32 = 1;
    if main_window_create(
        instance,
        &raw mut SETTINGS,
        &raw mut STORE,
        &raw mut COORDINATOR,
        start_in_tray,
        show_command,
    ) {
        if !show_event.is_null() {
            RegisterWaitForSingleObject(
                &raw mut show_wait,
                show_event,
                Some(show_requested),
                null(),
                INFINITE,
                WT_EXECUTEDEFAULT,
            );
        }
        let mut message: MSG = zeroed();
        while GetMessageW(&raw mut message, null_mut(), 0, 0) > 0 {
            if main_window_handle_message(&raw mut message) {
                continue;
            }
            TranslateMessage(&raw mut message);
            DispatchMessageW(&raw mut message);
        }
        exit_code = message.wParam as i32;
    }
    if !show_wait.is_null() {
        UnregisterWaitEx(show_wait, INVALID_HANDLE_VALUE);
    }
    main_window_shutdown();
    if !show_event.is_null() {
        CloseHandle(show_event);
    }
    ReleaseMutex(mutex);
    CloseHandle(mutex);
    // Inno Setup checks the instance mutex. Start only after it is released.
    if !self_update_launch() {
        let mut entry: ActivityEntry = zeroed();
        entry.time = dto_now();
        entry.is_error = true;
        str_copy((&raw mut entry.application).cast::<u16>(), 64, w!("Media Center Updater"));
        write_message(
            (&raw mut entry.message).cast::<u16>(),
            MSGN,
            "Windows could not start the update. Reopen the updater and try again.",
        );
        store_log(&raw mut STORE, &raw mut entry);
        exit_code = 1;
    }
    store_destroy(&raw mut STORE);
    exit_code
}
