//! Read local service configuration without contacting the services.
use crate::*;

unsafe fn child_text(config: *const XmlNode, name: *const u16, dst: *mut u16, cap: usize) -> *const u16 {
    let child: *const XmlNode = xml_child(config, name);
    str_copy(dst, cap, if !child.is_null() { (*child).text } else { w!("") });
    str_trim(dst);
    if !child.is_null() {
        dst
    } else {
        null()
    }
}

unsafe fn endpoint_matches(id: i32, address: *const Url, config: *const XmlNode) -> bool {
    let mut text: [u16; URLN] = [0; URLN];
    let mut path: [u16; URLN] = [0; URLN];
    let use_ssl: bool = wide_cmp((&raw const (*address).scheme).cast::<u16>(), w!("https")) == 0;
    if use_ssl
        && (child_text(config, w!("EnableSsl"), text.as_mut_ptr(), URLN).is_null()
            || !str_ieq(text.as_ptr(), w!("true")))
    {
        return false;
    }
    let mut port: i32 = if id == APP_RADARR {
        if use_ssl {
            9898
        } else {
            7878
        }
    } else {
        if use_ssl {
            9898
        } else {
            8989
        }
    };
    if !child_text(config, if use_ssl { w!("SslPort") } else { w!("Port") }, text.as_mut_ptr(), URLN).is_null()
        && (text[0] != 0)
    {
        port = 0;
        {
            let mut p: *const u16 = text.as_ptr();
            while *p != 0 {
                if ((*p < b'0' as u16) || (*p > b'9' as u16)) || (port > 65535) {
                    return false;
                }
                port = (port * 10) + ((*p) as i32 - b'0' as i32);
                p = p.add(1);
            }
        }
        if !(1..=65535).contains(&port) {
            return false;
        }
    }
    child_text(config, w!("UrlBase"), text.as_mut_ptr(), URLN);
    str_trim_chars(text.as_mut_ptr(), w!("/"));
    str_copy(path.as_mut_ptr(), URLN, (&raw const (*address).path).cast::<u16>());
    str_trim_chars(path.as_mut_ptr(), w!("/"));
    ((*address).port == port) && (wide_cmp(path.as_ptr(), text.as_ptr()) == 0)
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn discover_api_key(
    id: i32,
    server_url: *const u16,
    data_root: *const u16,
    out: *mut KeyDiscovery,
) {
    set_bytes(out, 0, size_of::<KeyDiscovery>());
    if (id != APP_RADARR) && (id != APP_SONARR) {
        missing(out, &[Text(w!("Automatic key retrieval is available for Radarr and Sonarr."))]);
        return;
    }
    let name: *const u16 = app_name(id);
    let mut trimmed: [u16; URLN] = [0; URLN];
    let mut computer: [u16; MAX_COMPUTERNAME_LENGTH as usize + 1] = [0; MAX_COMPUTERNAME_LENGTH as usize + 1];
    let mut computer_size: u32 = (MAX_COMPUTERNAME_LENGTH as usize + 1) as u32;
    let address: *mut Url = xalloc::<Url>(size_of::<Url>());
    str_copy(trimmed.as_mut_ptr(), URLN, server_url);
    str_trim(trimmed.as_mut_ptr());
    if (((!url_parse(trimmed.as_ptr(), address) || !url_is_http(address)) || ((*address).userinfo[0] != 0))
        || ((*address).query[0] != 0))
        || ((*address).fragment[0] != 0)
    {
        missing(
            out,
            &[
                Text(w!("Enter a valid HTTP or HTTPS address for ")),
                Text(name),
                Text(w!(", then try retrieving its key again.")),
            ],
        );
        release(address);
        return;
    }
    GetComputerNameW(computer.as_mut_ptr(), &raw mut computer_size);
    if !url_is_loopback(address) && !str_ieq((&raw const (*address).host).cast::<u16>(), computer.as_ptr()) {
        missing(out, &[Text(name), Text(w!(" uses another computer's address. Automatic retrieval only reads keys on this PC; enter that application's key yourself."))]);
        release(address);
        return;
    }
    let mut root: [u16; PATHN] = [0; PATHN];
    let mut folder: [u16; PATHN] = [0; PATHN];
    let mut path: [u16; PATHN] = [0; PATHN];
    if !data_root.is_null() {
        str_copy(root.as_mut_ptr(), PATHN, data_root);
    } else {
        folder_program_data(root.as_mut_ptr(), PATHN);
    }
    path_join(folder.as_mut_ptr(), PATHN, root.as_ptr(), name);
    path_join(path.as_mut_ptr(), PATHN, folder.as_ptr(), w!("config.xml"));
    let mut data: *mut u8 = null_mut();
    let mut length: usize = 0;
    let read: i32 = file_read_all(path.as_ptr(), MAXIMUM_CONFIG_LENGTH, &raw mut data, &raw mut length);
    if read == FR_MISSING {
        missing(
            out,
            &[
                Text(name),
                Text(w!("'s settings were not found in the usual location on this PC. Start ")),
                Text(name),
                Text(w!(" and try again, or enter its key yourself.")),
            ],
        );
    } else if read == FR_TOO_LARGE {
        missing(out, &[Text(name), Text(w!("'s settings file could not be read safely. Enter its key yourself."))]);
    } else {
        // File and XML problems are reported without detail: the text may hold configuration values or private paths.
        let doc: *mut XmlDoc = if read == FR_OK { xml_parse(data, length) } else { null_mut() };
        // Only need enough room to tell whether the key exceeds the 1024-character limit.
        let mut key: [u16; 1032] = [0; 1032];
        if doc.is_null() {
            missing(out, &[Text(w!("Could not read ")), Text(name), Text(w!("'s settings on this PC. Try retrieving its key again, or copy it from Settings > General > Security."))]);
        } else if !endpoint_matches(id, address, (*doc).root) {
            missing(out, &[Text(w!("The ")), Text(name), Text(w!(" address does not match the copy installed on this PC. Check its address or enter its key yourself."))]);
        } else {
            child_text((*doc).root, w!("ApiKey"), key.as_mut_ptr(), 1032);
            if key[0] == 0 {
                missing(
                    out,
                    &[
                        Text(name),
                        Text(w!("'s settings were found, but they do not contain an API key. Start ")),
                        Text(name),
                        Text(w!(" and try again, or copy its key from Settings > General > Security.")),
                    ],
                );
            } else if (wide_len(key.as_ptr()) > 1024) || str_has_control(key.as_ptr()) {
                missing(out, &[Text(name), Text(w!("'s saved API key could not be read safely. Copy its key from Settings > General > Security."))]);
            } else {
                (*out).found = true;
                str_copy((&raw mut (*out).api_key).cast::<u16>(), KEYN, key.as_ptr());
                wide_format(
                    (&raw mut (*out).message).cast::<u16>(),
                    MSGN,
                    &[Text(name), Text(w!("'s API key was found in its settings on this PC."))],
                );
            }
        }

        erase(key.as_mut_ptr(), size_of::<[u16; 1032]>());
        xml_free(doc);
    }

    release(data);
    release(address);
}

pub(crate) unsafe fn pulsarr_data_directory(dst: *mut u16, cap: usize) {
    let mut root: [u16; PATHN] = [0; PATHN];
    folder_program_data(root.as_mut_ptr(), PATHN);
    path_join(dst, cap, root.as_ptr(), w!("Pulsarr"));
}

pub(crate) unsafe fn pulsarr_env_values(
    data_directory: *const u16,
    items: *mut EnvLookup,
    count: usize,
    failed: *mut bool,
) -> bool {
    let mut path: [u16; PATHN] = [0; PATHN];
    let mut data: *mut u8 = null_mut();
    let mut length: usize = 0;
    let mut any: bool = false;
    if !failed.is_null() {
        *failed = false;
    }
    for i in 0..count {
        (*items.add(i)).found = false;
        if (*items.add(i)).cap != 0 {
            *(*items.add(i)).value = 0;
        }
    }
    path_join(path.as_mut_ptr(), PATHN, data_directory, w!(".env"));
    let read: i32 = file_read_all(path.as_ptr(), ((4 * 1024) * 1024) as usize, &raw mut data, &raw mut length);
    if read != FR_OK {
        if !failed.is_null() {
            *failed = read != FR_MISSING;
        }
        return false;
    }
    let text: *mut u16 = utf8_to_wide(data, length as i32);
    let mut context: *mut u16 = null_mut();
    release(data);
    {
        let mut line: *mut u16 = wide_token(text, w!("\r\n"), &raw mut context);
        while !line.is_null() {
            str_trim(line);
            if *line == 0xFEFF {
                line = line.add(1);
            }
            if *line == b'#' as u16 {
                line = wide_token(null_mut(), w!("\r\n"), &raw mut context);
                continue;
            }
            let equals: *mut u16 = wide_find(line, b'=' as u16);
            if equals.is_null() || (equals == line) {
                line = wide_token(null_mut(), w!("\r\n"), &raw mut context);
                continue;
            }
            *equals = 0;
            str_trim(line);
            for i in 0..count {
                if !str_ieq(line, (*items.add(i)).key) {
                    continue;
                }
                str_trim(equals.add(1));
                str_trim_chars(equals.add(1), w!("\"'"));
                str_copy((*items.add(i)).value, (*items.add(i)).cap, equals.add(1));
                (*items.add(i)).found = true;
                any = true;
                break;
            }
            line = wide_token(null_mut(), w!("\r\n"), &raw mut context);
        }
    }
    release(text);
    any
}

pub(crate) unsafe fn pulsarr_env_value(
    data_directory: *const u16,
    key: *const u16,
    value: *mut u16,
    cap: usize,
    failed: *mut bool,
) -> bool {
    let mut item: EnvLookup = EnvLookup { key, value, cap, found: false };
    pulsarr_env_values(data_directory, &raw mut item, 1, failed)
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn pulsarr_requires_api_key(data_directory: *const u16) -> bool {
    let mut directory: [u16; PATHN] = [0; PATHN];
    let mut method: [u16; 64] = [0; 64];
    let mut failed: bool = false;
    if !data_directory.is_null() {
        str_copy(directory.as_mut_ptr(), PATHN, data_directory);
    } else {
        pulsarr_data_directory(directory.as_mut_ptr(), PATHN);
    }
    pulsarr_env_value(directory.as_ptr(), w!("authenticationMethod"), method.as_mut_ptr(), 64, &raw mut failed);
    // Pulsarr requires sign-in unless its .env says otherwise.
    failed
        || ((wide_cmp(method.as_ptr(), w!("disabled")) != 0)
            && (wide_cmp(method.as_ptr(), w!("requiredExceptLocal")) != 0))
}

// Read-only access to Pulsarr's SQLite database through the SQLite library built into Windows.
// Returns 1 with the key, 0 when there is no key, -1 when the database cannot be read.
unsafe fn read_active_api_key(database_path: *const u16, key: *mut u16, cap: usize) -> i32 {
    type OpenFn = Option<unsafe extern "system" fn(*const u8, *mut *mut void, i32, *const u8) -> i32>;
    type TimeoutFn = Option<unsafe extern "system" fn(*mut void, i32) -> i32>;
    type PrepareFn =
        Option<unsafe extern "system" fn(*mut void, *const u8, i32, *mut *mut void, *mut *const u8) -> i32>;
    type StepFn = Option<unsafe extern "system" fn(*mut void) -> i32>;
    type TextFn = Option<unsafe extern "system" fn(*mut void, i32) -> *const u8>;
    type BytesFn = Option<unsafe extern "system" fn(*mut void, i32) -> i32>;
    type CloseFn = Option<unsafe extern "system" fn(*mut void) -> i32>;
    const OPEN_READ_ONLY: i32 = 1;
    const OK: i32 = 0;
    const ROW: i32 = 100;
    const DONE: i32 = 101;
    // Pulsarr only accepts active keys that belong to an admin account.
    const QUERY: [u8; 136] = *b"SELECT k.key FROM api_keys k JOIN admin_users u ON u.id = k.user_id WHERE k.is_active = 1 ORDER BY k.created_at DESC, k.id DESC LIMIT 1\0";
    let library: *mut void = LoadLibraryExW(w!("winsqlite3.dll"), null_mut(), LOAD_LIBRARY_SEARCH_SYSTEM32);
    if library.is_null() {
        return -1;
    }
    let open: OpenFn = core::mem::transmute::<FARPROC, OpenFn>(GetProcAddress(library, s!("sqlite3_open_v2")));
    let busy_timeout: TimeoutFn =
        core::mem::transmute::<FARPROC, TimeoutFn>(GetProcAddress(library, s!("sqlite3_busy_timeout")));
    let prepare: PrepareFn =
        core::mem::transmute::<FARPROC, PrepareFn>(GetProcAddress(library, s!("sqlite3_prepare_v2")));
    let step: StepFn = core::mem::transmute::<FARPROC, StepFn>(GetProcAddress(library, s!("sqlite3_step")));
    let column_text: TextFn =
        core::mem::transmute::<FARPROC, TextFn>(GetProcAddress(library, s!("sqlite3_column_text")));
    let column_bytes: BytesFn =
        core::mem::transmute::<FARPROC, BytesFn>(GetProcAddress(library, s!("sqlite3_column_bytes")));
    let finalize: StepFn = core::mem::transmute::<FARPROC, StepFn>(GetProcAddress(library, s!("sqlite3_finalize")));
    let close: CloseFn = core::mem::transmute::<FARPROC, CloseFn>(GetProcAddress(library, s!("sqlite3_close_v2")));
    let mut result: i32 = -1;
    if let (
        Some(open),
        Some(busy_timeout),
        Some(prepare),
        Some(step),
        Some(column_text),
        Some(column_bytes),
        Some(finalize),
        Some(close),
    ) = (open, busy_timeout, prepare, step, column_text, column_bytes, finalize, close)
    {
        let mut database: *mut void = null_mut();
        let mut statement: *mut void = null_mut();
        let path: *mut u8 = wide_to_utf8(database_path, null_mut());
        if open(path, &raw mut database, OPEN_READ_ONLY, null()) == OK {
            busy_timeout(database, 3000);
            if prepare(database, QUERY.as_ptr(), -1, &raw mut statement, null_mut()) == OK {
                let stepped: i32 = step(statement);
                if stepped == DONE {
                    result = 0;
                } else if stepped == ROW {
                    let text: *const u8 = column_text(statement, 0);
                    if text.is_null() {
                        result = 0;
                    } else {
                        let wide: *mut u16 = utf8_to_wide(text, column_bytes(statement, 0));
                        let wide_len: usize = wide_len(wide);
                        str_copy(key, cap, wide);
                        // A key too long for the buffer is reported as unreadable by the caller.
                        if (wide_len >= cap) && (cap > 1) {
                            wide_fill(key, b'x' as u16, cap - 1);
                        }
                        erase(wide, wide_len * size_of::<u16>());
                        release(wide);
                        result = 1;
                    }
                }
            }
        }
        if !statement.is_null() {
            finalize(statement);
        }
        if !database.is_null() {
            close(database);
        }
        release(path);
    }
    FreeLibrary(library);
    result
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn discover_pulsarr_api_key(data_directory: *const u16, out: *mut KeyDiscovery) {
    let mut directory: [u16; PATHN] = [0; PATHN];
    let mut database: [u16; PATHN] = [0; PATHN];
    let mut folder: [u16; PATHN] = [0; PATHN];
    let mut failed: bool = false;
    set_bytes(out, 0, size_of::<KeyDiscovery>());
    if !data_directory.is_null() {
        str_copy(directory.as_mut_ptr(), PATHN, data_directory);
    } else {
        pulsarr_data_directory(directory.as_mut_ptr(), PATHN);
    }
    if !dir_exists(directory.as_ptr()) {
        missing(out, &[Text(w!("Pulsarr's data folder was not found on this PC. Start Pulsarr and try again, or paste a key from Utilities → API Keys."))]);
        return;
    }
    let mut db_type: [u16; 64] = [0; 64];
    let mut db_path: [u16; PATHN] = [0; PATHN];
    let mut env: [EnvLookup; 2] = [
        EnvLookup { key: w!("dbType"), value: db_type.as_mut_ptr(), cap: 64, found: false },
        EnvLookup { key: w!("dbPath"), value: db_path.as_mut_ptr(), cap: PATHN, found: false },
    ];
    pulsarr_env_values(directory.as_ptr(), env.as_mut_ptr(), 2, &raw mut failed);
    if env[0].found && str_ieq(db_type.as_ptr(), w!("postgres")) {
        missing(out, &[Text(w!("Pulsarr keeps its settings in PostgreSQL, so its key cannot be read automatically. Paste a key from Pulsarr's Utilities → API Keys."))]);
        return;
    }
    if (!failed && env[1].found) && path_is_absolute(db_path.as_ptr()) {
        str_copy(database.as_mut_ptr(), PATHN, db_path.as_ptr());
    } else {
        path_join(folder.as_mut_ptr(), PATHN, directory.as_ptr(), w!("db"));
        path_join(database.as_mut_ptr(), PATHN, folder.as_ptr(), w!("pulsarr.db"));
    }
    if failed {
        // Database and file errors can include paths, so only a general message is shown.
        missing(out, &[Text(w!("Could not read Pulsarr's database on this PC. Try Find key again, or paste a key from Utilities → API Keys."))]);
        return;
    }
    if !file_exists(database.as_ptr()) {
        missing(out, &[Text(w!("Pulsarr's database was not found on this PC. Start Pulsarr and try again, or paste a key from Utilities → API Keys."))]);
        return;
    }
    let mut key: [u16; KEYN + 8] = [0; KEYN + 8];
    let result: i32 = read_active_api_key(database.as_ptr(), key.as_mut_ptr(), KEYN + 8);
    str_trim(key.as_mut_ptr());
    if result < 0 {
        missing(out, &[Text(w!("Could not read Pulsarr's database on this PC. Try Find key again, or paste a key from Utilities → API Keys."))]);
    } else if (result == 0) || (key[0] == 0) {
        missing(out, &[Text(w!("Pulsarr does not have an API key yet. In Pulsarr, open Utilities → API Keys and generate a key, then choose Find key again."))]);
    } else if (wide_len(key.as_ptr()) > 1024) || str_has_control(key.as_ptr()) {
        missing(
            out,
            &[Text(w!("Pulsarr's saved API key could not be read safely. Paste a key from Utilities → API Keys."))],
        );
    } else {
        (*out).found = true;
        str_copy((&raw mut (*out).api_key).cast::<u16>(), KEYN, key.as_ptr());
        str_copy(
            (&raw mut (*out).message).cast::<u16>(),
            MSGN,
            w!("Pulsarr's API key was found on this PC and saved securely."),
        );
    }

    erase(key.as_mut_ptr(), size_of::<[u16; KEYN + 8]>());
}

// The program path at the start of a command line, or "" when it cannot be told.
unsafe fn executable_from_command(command: *const u16, dst: *mut u16, cap: usize) {
    let mut text: [u16; PATHN * 2] = [0; PATHN * 2];
    str_copy(text.as_mut_ptr(), PATHN * 2, command);
    str_trim(text.as_mut_ptr());
    *dst = 0;
    if text[0] == b'"' as u16 {
        let closing: *mut u16 = wide_find(text.as_mut_ptr().add(1), b'"' as u16);
        if !closing.is_null() && (closing > text.as_mut_ptr().add(1)) {
            str_copy_n(dst, cap, text.as_mut_ptr().add(1), (closing.offset_from(text.as_mut_ptr()) - 1) as usize);
        }
        return;
    }
    let end: *const u16 = str_ifind(text.as_ptr(), w!(".exe"));
    if !end.is_null() && ((*end.add(4) == 0) || is_space(*end.add(4))) {
        str_copy_n(dst, cap, text.as_ptr(), end.offset_from(text.as_mut_ptr()) as usize + 4);
    }
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn evaluate_pulsarr_setup(
    registered: bool,
    expected_executable: *const u16,
    executable_exists: bool,
    service_exists: bool,
    service_command: *const u16,
    selected_tasks: *const u16,
    out: *mut PulsarrSetup,
) {
    let mut actual: [u16; PATHN] = [0; PATHN];

    (*out).supported = false;
    executable_from_command(
        if !service_command.is_null() { service_command } else { w!("") },
        actual.as_mut_ptr(),
        PATHN,
    );
    let message: *const u16 = if !registered {
        w!("Pulsarr's official Windows installation was not found on this PC. Automatic updates require its Windows installer with the service option selected. Copies started by hand or through Docker need a different update method.")
    } else if !executable_exists {
        w!("Pulsarr's Windows installation was found, but its background service program is missing. Run its official Windows installer with the service option selected before using automatic updates.")
    } else if !service_exists {
        w!("Pulsarr is installed, but its Windows service was not found. Run its official Windows installer with the service option selected before using automatic updates.")
    } else if !path_same(expected_executable, actual.as_ptr()) {
        w!("Pulsarr's Windows service points to a different or unrecognized copy. Its setup needs to be corrected with the official Windows installer before automatic updates can be used.")
    } else if selected_tasks.is_null() {
        w!("Pulsarr's Windows service was found, but its saved installation choices could not be read. Run its official Windows installer once to save those choices before using automatic updates.")
    } else {
        (*out).supported = true;
        w!("This PC already meets the requirement: Pulsarr is installed using its official Windows installer and is set up as a Windows service. Its saved installation choices were found, so no reinstall is needed for automatic updates.")
    };

    str_copy((&raw mut (*out).message).cast::<u16>(), MSGN, message);
}

pub(crate) unsafe fn check_pulsarr_setup(out: *mut PulsarrSetup) {
    const HIVES: [*mut void; 2] = [HKEY_LOCAL_MACHINE, HKEY_CURRENT_USER];
    const VIEWS: [u32; 2] = [KEY_WOW64_64KEY, KEY_WOW64_32KEY];
    for h in 0..2 {
        for v in 0..2 {
            if !reg_key_exists(HIVES[h as usize], PULSARR_INSTALLER_KEY, VIEWS[v as usize]) {
                continue;
            }
            let mut directory: [u16; PATHN] = [0; PATHN];
            let mut uninstall: [u16; PATHN * 2] = [0; PATHN * 2];
            let mut executable: [u16; PATHN] = [0; PATHN];
            let mut command: [u16; PATHN * 2] = [0; PATHN * 2];
            let mut tasks: [u16; 1024] = [0; 1024];
            reg_read_string(
                HIVES[h as usize],
                PULSARR_INSTALLER_KEY,
                VIEWS[v as usize],
                w!("InstallLocation"),
                directory.as_mut_ptr(),
                PATHN,
            );
            str_trim_chars(directory.as_mut_ptr(), w!("\""));
            if directory[0] == 0 {
                let mut program: [u16; PATHN] = [0; PATHN];
                reg_read_string(
                    HIVES[h as usize],
                    PULSARR_INSTALLER_KEY,
                    VIEWS[v as usize],
                    w!("UninstallString"),
                    uninstall.as_mut_ptr(),
                    PATHN * 2,
                );
                executable_from_command(uninstall.as_ptr(), program.as_mut_ptr(), PATHN);
                if program[0] != 0 {
                    path_dirname(directory.as_mut_ptr(), PATHN, program.as_ptr());
                }
            }
            if path_is_absolute(directory.as_ptr()) {
                path_join(executable.as_mut_ptr(), PATHN, directory.as_ptr(), w!("pulsarr-service.exe"));
            }
            let service_key: *const u16 = w!("SYSTEM\\CurrentControlSet\\Services\\pulsarr");
            let service: bool = reg_key_exists(HKEY_LOCAL_MACHINE, service_key, 0);
            let has_command: bool = service
                && reg_read_string(
                    HKEY_LOCAL_MACHINE,
                    service_key,
                    0,
                    w!("ImagePath"),
                    command.as_mut_ptr(),
                    PATHN * 2,
                );
            let has_tasks: bool = reg_read_string(
                HIVES[h as usize],
                PULSARR_INSTALLER_KEY,
                VIEWS[v as usize],
                w!("Inno Setup: Selected Tasks"),
                tasks.as_mut_ptr(),
                1024,
            );
            evaluate_pulsarr_setup(
                true,
                executable.as_ptr(),
                (executable[0] != 0) && file_exists(executable.as_ptr()),
                service,
                if has_command { command.as_mut_ptr() } else { null() },
                if has_tasks { tasks.as_mut_ptr() } else { null() },
                out,
            );
            return;
        }
    }
    evaluate_pulsarr_setup(false, w!(""), false, false, null(), null(), out);
}
