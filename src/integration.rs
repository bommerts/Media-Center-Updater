//! Notification area icon, startup task and elevation.
use crate::*;

pub(crate) unsafe fn tray_add(tray: *mut TrayIcon, window: *mut void, icon: *mut void, message: u32) -> bool {
    let mut data: NOTIFYICONDATAW = NOTIFYICONDATAW { cbSize: size_of::<NOTIFYICONDATAW>() as u32, ..zeroed() };
    (*tray).window = window;
    (*tray).icon = icon;
    (*tray).message = message;
    data.hWnd = window;
    data.uID = 1;
    data.uFlags = ((NIF_MESSAGE | NIF_ICON) | NIF_TIP) | NIF_SHOWTIP;
    data.uCallbackMessage = message;
    data.hIcon = icon;
    str_copy((&raw mut data.szTip).cast::<u16>(), 128, w!("Media Center Updater"));
    (*tray).added = Shell_NotifyIconW(NIM_ADD, &raw mut data) != 0;
    if (*tray).added {
        data.Anonymous.uVersion = NOTIFYICON_VERSION_4;
        Shell_NotifyIconW(NIM_SETVERSION, &raw mut data);
    }
    (*tray).added
}

pub(crate) unsafe fn tray_remove(tray: *mut TrayIcon) {
    if !(*tray).added {
        return;
    }
    let mut data: NOTIFYICONDATAW = NOTIFYICONDATAW { cbSize: size_of::<NOTIFYICONDATAW>() as u32, ..zeroed() };
    data.hWnd = (*tray).window;
    data.uID = 1;
    Shell_NotifyIconW(NIM_DELETE, &raw mut data);
    (*tray).added = false;
}

#[repr(C)]
#[derive(Clone, Copy)]
struct TaskResult {
    exit_code: u32,
    output: *mut u16,
}

unsafe fn task_name(dst: *mut u16, cap: usize, error: *mut u16, error_cap: usize) -> bool {
    let mut sid: [u16; 200] = [0; 200];
    if !current_user_sid(sid.as_mut_ptr(), 200) {
        write_message(error, error_cap, "Windows could not identify the signed-in user.");
        return false;
    }
    wide_format(dst, cap, &[Text(w!("Media Center Updater ")), Text(sid.as_ptr())]);
    true
}

// Redirected XML may be UTF-16, while diagnostic messages use the Windows OEM code page.
unsafe fn decode_task_output(data: *const u8, length: usize) -> *mut u16 {
    let bytes: *const u8 = data;
    let text: *mut u16;
    let big_endian: bool = ((length >= 2) && (*bytes == 0xFE)) && (*bytes.add(1) == 0xFF);
    if (big_endian || (((length >= 2) && (*bytes == 0xFF)) && (*bytes.add(1) == 0xFE)))
        || (((length >= 4) && (*bytes.add(1) == 0)) && (*bytes.add(3) == 0))
    {
        let count: usize = length / 2;
        text = xalloc::<u16>((count + 1) * size_of::<u16>());
        for i in 0..count {
            *text.add(i) = (if big_endian {
                (((*bytes.add(i * 2)) as i32) << 8) | (*bytes.add((i * 2) + 1)) as i32
            } else {
                (((*bytes.add((i * 2) + 1)) as i32) << 8) | (*bytes.add(i * 2)) as i32
            }) as u16;
        }
    } else {
        let code_page: u32 =
            if (((length >= 3) && (*bytes == 0xEF)) && (*bytes.add(1) == 0xBB)) && (*bytes.add(2) == 0xBF) {
                CP_UTF8
            } else {
                GetOEMCP()
            };
        let needed: i32 =
            if length != 0 { MultiByteToWideChar(code_page, 0, data, length as i32, null_mut(), 0) } else { 0 };
        text = xalloc::<u16>((needed as usize + 1) * size_of::<u16>());
        if needed != 0 {
            MultiByteToWideChar(code_page, 0, data, length as i32, text, needed);
        }
    }
    str_trim_chars(text, w!("﻿ \t\r\n"));
    text
}

unsafe fn run_task_command(
    arguments: *mut *const u16,
    count: i32,
    result: *mut TaskResult,
    error: *mut u16,
    error_cap: usize,
) -> bool {
    let mut system: [u16; PATHN] = [0; PATHN];
    let mut program: [u16; PATHN] = [0; PATHN];
    let mut process: ProcResult = zeroed();
    folder_system(system.as_mut_ptr(), PATHN);
    path_join(program.as_mut_ptr(), PATHN, system.as_ptr(), w!("schtasks.exe"));
    let status: i32 = proc_run(program.as_ptr(), arguments, count, 15000, true, true, &raw mut process);
    if status == PROC_TIMED_OUT {
        release(process.output);
        write_message(error, error_cap, "Windows Task Scheduler did not respond within 15 seconds.");
        return false;
    }
    if status != PROC_OK {
        write_message(error, error_cap, "Windows Task Scheduler could not be opened.");
        return false;
    }
    (*result).exit_code = process.exit_code;
    (*result).output = decode_task_output(process.output, process.output_length);
    release(process.output);
    true
}

unsafe fn is_task_not_found(result: *const TaskResult) -> bool {
    let mut not_found: [u16; 512] = [0; 512];
    win_error_text(ERROR_FILE_NOT_FOUND, not_found.as_mut_ptr(), 512);
    str_trim_chars(not_found.as_mut_ptr(), w!(". \r\n"));
    (((*result).exit_code != 0) && (not_found[0] != 0))
        && !str_ifind((*result).output, not_found.as_ptr()).is_null()
}

pub(crate) unsafe fn startup_state(error: *mut u16, error_cap: usize) -> i32 {
    if app_is_development() {
        return STARTUP_OFF;
    }
    let mut name: [u16; 260] = [0; 260];
    let mut result: TaskResult = zeroed();
    if !task_name(name.as_mut_ptr(), 260, error, error_cap) {
        return STARTUP_UNKNOWN;
    }
    let mut state: i32 = task_enabled(name.as_ptr());
    if state != STARTUP_UNKNOWN {
        return state;
    }
    let arguments: [*const u16; 4] = [w!("/Query"), w!("/TN"), name.as_ptr(), w!("/XML")];
    if !run_task_command(arguments.as_ptr() as *mut *const u16, 4, &raw mut result, error, error_cap) {
        return STARTUP_UNKNOWN;
    }
    if result.exit_code != 0 {
        if is_task_not_found(&raw mut result) {
            state = STARTUP_OFF;
        } else {
            wide_format(
                error,
                error_cap,
                &[Text(w!("Windows could not read the startup task. ")), Text(result.output)],
            );
        }
    } else {
        let doc: *mut XmlDoc = xml_parse_text(result.output);
        if ((!doc.is_null() && (wide_cmp((*(*doc).root).name, w!("Task")) == 0)) && !(*(*doc).root).xmlns.is_null())
            && (wide_cmp((*(*doc).root).xmlns, TASK_NAMESPACE) == 0)
        {
            let enabled: *const XmlNode = xml_child(xml_child((*doc).root, w!("Settings")), w!("Enabled"));
            let mut value: [u16; 16] = [0; 16];
            str_copy(value.as_mut_ptr(), 16, if !enabled.is_null() { (*enabled).text } else { w!("true") });
            str_trim(value.as_mut_ptr());
            if (wide_cmp(value.as_ptr(), w!("true")) == 0) || (wide_cmp(value.as_ptr(), w!("1")) == 0) {
                state = STARTUP_ON;
            } else if (wide_cmp(value.as_ptr(), w!("false")) == 0) || (wide_cmp(value.as_ptr(), w!("0")) == 0) {
                state = STARTUP_OFF;
            }
        }
        if state == STARTUP_UNKNOWN {
            write_message(error, error_cap, "Windows returned an unreadable startup task.");
        }
        xml_free(doc);
    }
    release(result.output);
    state
}

unsafe fn element(xml: *mut StrBuf, name: *const u16, text: *const u16) {
    sb_format(xml, &[Text(w!("<")), Text(name), Text(w!(">"))]);
    xml_escape(xml, text);
    sb_format(xml, &[Text(w!("</")), Text(name), Text(w!(">"))]);
}

unsafe fn startup_task_xml(xml: *mut StrBuf, error: *mut u16, error_cap: usize) -> bool {
    let mut sid: [u16; 200] = [0; 200];
    let mut program: [u16; PATHN] = [0; PATHN];
    let mut directory: [u16; PATHN] = [0; PATHN];
    if !current_user_sid(sid.as_mut_ptr(), 200) {
        write_message(error, error_cap, "Windows could not identify the signed-in user.");
        return false;
    }
    app_exe_path(program.as_mut_ptr(), PATHN);
    app_exe_directory(directory.as_mut_ptr(), PATHN);
    if program[0] == 0 || directory[0] == 0 {
        write_message(error, error_cap, "Windows could not determine the full updater path.");
        return false;
    }
    sb_append_str(xml, "<?xml version=\"1.0\" encoding=\"UTF-16\"?><Task version=\"1.2\" xmlns=\"http://schemas.microsoft.com/windows/2004/02/mit/task\"><RegistrationInfo><Description>Start Media Center Updater in the notification area at sign-in.</Description></RegistrationInfo><Triggers><LogonTrigger><Enabled>true</Enabled>");
    element(xml, w!("UserId"), sid.as_ptr());
    sb_append_str(xml, "</LogonTrigger></Triggers><Principals><Principal id=\"Author\">");
    element(xml, w!("UserId"), sid.as_ptr());
    sb_append_str(xml, "<LogonType>InteractiveToken</LogonType><RunLevel>HighestAvailable</RunLevel></Principal></Principals><Settings><MultipleInstancesPolicy>IgnoreNew</MultipleInstancesPolicy><DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries><StopIfGoingOnBatteries>false</StopIfGoingOnBatteries><StartWhenAvailable>true</StartWhenAvailable><Enabled>true</Enabled><ExecutionTimeLimit>PT0S</ExecutionTimeLimit></Settings><Actions Context=\"Author\"><Exec>");
    element(xml, w!("Command"), program.as_ptr());
    sb_append_str(xml, "<Arguments>--tray</Arguments>");
    element(xml, w!("WorkingDirectory"), directory.as_ptr());
    sb_append_str(xml, "</Exec></Actions></Task>");
    true
}

pub(crate) unsafe fn startup_set(enabled: bool, error: *mut u16, error_cap: usize) -> bool {
    if app_is_development() {
        write_message(error, error_cap, "Development copies cannot change the startup task.");
        return false;
    }
    let mut name: [u16; 260] = [0; 260];
    let mut temporary: [u16; MAX_PATH as usize] = [0; MAX_PATH as usize];
    let mut folder: [u16; MAX_PATH as usize] = [0; MAX_PATH as usize];
    let mut result: TaskResult = zeroed();
    let ran: bool;
    if enabled && !is_administrator() {
        write_message(error, error_cap, "Restart Media Center Updater as administrator before enabling Windows startup. The startup task needs administrator permission to install updates without repeated prompts.");
        return false;
    }
    if !task_name(name.as_mut_ptr(), 260, error, error_cap) {
        return false;
    }
    if enabled {
        let mut xml: StrBuf = zeroed();
        sb_init(&raw mut xml);
        let mut written: bool = startup_task_xml(&raw mut xml, error, error_cap);
        if written {
            // schtasks.exe only accepts task XML files saved as UTF-16 with a byte order mark.
            let bytes: usize = (xml.len + 1) * size_of::<u16>();
            let content: *mut u16 = xalloc::<u16>(bytes);
            *content = 0xFEFF;
            copy_bytes(content.add(1), xml.p, xml.len * size_of::<u16>());
            written = ((1..MAX_PATH).contains(&GetTempPathW(MAX_PATH, folder.as_mut_ptr()))
                && (GetTempFileNameW(folder.as_ptr(), w!("mcu"), 0, temporary.as_mut_ptr()) != 0))
                && file_write_all(temporary.as_ptr(), content.cast::<void>(), bytes);
            release(content);
            if !written {
                write_message(error, error_cap, "The startup task could not be prepared.");
            }
        }
        sb_free(&raw mut xml);
        if !written {
            if temporary[0] != 0 {
                DeleteFileW(temporary.as_ptr());
            }
            return false;
        }
        let arguments: [*const u16; 6] =
            [w!("/Create"), w!("/TN"), name.as_ptr(), w!("/XML"), temporary.as_ptr(), w!("/F")];
        ran = run_task_command(arguments.as_ptr() as *mut *const u16, 6, &raw mut result, error, error_cap);
        DeleteFileW(temporary.as_ptr());
    } else {
        let arguments: [*const u16; 4] = [w!("/Delete"), w!("/TN"), name.as_ptr(), w!("/F")];
        ran = run_task_command(arguments.as_ptr() as *mut *const u16, 4, &raw mut result, error, error_cap);
    }
    if !ran {
        return false;
    }
    let ok: bool = (result.exit_code == 0) || (!enabled && is_task_not_found(&raw mut result));
    if !ok {
        wide_format(
            error,
            error_cap,
            &[
                Text(w!("Windows could not ")),
                Text(if enabled { w!("enable") } else { w!("disable") }),
                Text(w!(" the startup task. ")),
                Text(result.output),
            ],
        );
    }
    release(result.output);
    ok
}

pub(crate) unsafe fn restart_elevated(in_tray: bool, error: *mut u16, error_cap: usize) -> bool {
    if app_is_development() {
        write_message(error, error_cap, "Development copies only check for updates.");
        return false;
    }
    let mut program: [u16; PATHN] = [0; PATHN];
    let mut directory: [u16; PATHN] = [0; PATHN];
    let mut info: SHELLEXECUTEINFOW =
        SHELLEXECUTEINFOW { cbSize: size_of::<SHELLEXECUTEINFOW>() as u32, ..zeroed() };
    app_exe_path(program.as_mut_ptr(), PATHN);
    app_exe_directory(directory.as_mut_ptr(), PATHN);
    if program[0] == 0 || directory[0] == 0 {
        write_message(error, error_cap, "Windows could not determine the full updater path.");
        return false;
    }
    info.fMask = SEE_MASK_NOASYNC | SEE_MASK_FLAG_NO_UI;
    info.lpVerb = w!("runas");
    info.lpFile = program.as_ptr();
    info.lpParameters = if in_tray { w!("--elevated-handoff --tray") } else { w!("--elevated-handoff") };
    info.lpDirectory = directory.as_ptr();
    info.nShow = SW_SHOWNORMAL;
    // A declined administrator prompt fails with error 1223. The existing window stays open.
    if ShellExecuteExW(&raw mut info) != 0 {
        return true;
    }
    win_error_text(GetLastError(), error, error_cap);
    if *error == 0 {
        write_message(error, error_cap, "Windows could not start an administrator instance.");
    }
    false
}
