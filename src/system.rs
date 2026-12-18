//! Windows processes, services, registry, hashes and signature verification.
use crate::*;

// A failed snapshot is distinct from a complete list with no matching processes.
#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn proc_find(name: *const u16, ids: *mut u32, max_ids: i32) -> i32 {
    let mut found: i32 = 0;
    let name_len: usize = wide_len(name);
    let snapshot: *mut void = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if snapshot == INVALID_HANDLE_VALUE {
        return -1;
    }
    let mut entry: PROCESSENTRY32W = zeroed();
    entry.dwSize = size_of::<PROCESSENTRY32W>() as u32;
    {
        let mut more: i32 = Process32FirstW(snapshot, &raw mut entry);
        while more != 0 {
            let mut exe_len: usize = wide_len((&raw const entry.szExeFile).cast::<u16>());
            if (exe_len >= 4)
                && (CompareStringOrdinal(
                    (&raw mut entry.szExeFile).cast::<u16>().add(exe_len).sub(4),
                    4,
                    w!(".exe"),
                    4,
                    TRUE,
                ) == CSTR_EQUAL)
            {
                exe_len -= 4;
            }
            if (exe_len != name_len)
                || (CompareStringOrdinal(
                    (&raw const entry.szExeFile).cast::<u16>(),
                    exe_len as i32,
                    name,
                    name_len as i32,
                    TRUE,
                ) != CSTR_EQUAL)
            {
                more = Process32NextW(snapshot, &raw mut entry);
                continue;
            }
            if found < max_ids {
                *ids.add(found as usize) = entry.th32ProcessID;
            }
            found += 1;
            more = Process32NextW(snapshot, &raw mut entry);
        }
    }
    if GetLastError() != ERROR_NO_MORE_FILES {
        found = -1;
    }
    CloseHandle(snapshot);
    found
}

pub(crate) unsafe fn proc_image_path(id: u32, dst: *mut u16, cap: usize) -> bool {
    let mut path: [u16; PATHN] = [0; PATHN];
    let mut size: u32 = PATHN as u32;
    let process: *mut void = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, id);
    if process.is_null() {
        return false;
    }
    let ok: bool = QueryFullProcessImageNameW(process, 0, path.as_mut_ptr(), &raw mut size) != 0;
    CloseHandle(process);
    if ok {
        str_copy(dst, cap, path.as_ptr());
    }
    ok
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn proc_command_line(id: u32, out: *mut *mut u16) -> bool {
    #[repr(C)]
    #[derive(Clone, Copy)]
    struct NtUnicodeString {
        length: u16,
        maximum_length: u16,
        buffer: *mut u16,
    }
    type NtQueryInformationProcessFn =
        Option<unsafe extern "system" fn(*mut void, u32, *mut void, u32, *mut u32) -> i32>;
    const PROCESS_COMMAND_LINE_INFO: i32 = 60;
    *out = null_mut();
    let ntdll: *mut void = GetModuleHandleW(w!("ntdll.dll"));
    let query: NtQueryInformationProcessFn = if !ntdll.is_null() {
        core::mem::transmute::<FARPROC, NtQueryInformationProcessFn>(GetProcAddress(
            ntdll,
            s!("NtQueryInformationProcess"),
        ))
    } else {
        None
    };
    let Some(query) = query else {
        return false;
    };
    let process: *mut void = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, id);
    if process.is_null() {
        return false;
    }
    // The output begins with a pointer-aligned UNICODE_STRING.
    let mut stack = [0_usize; 2048 / size_of::<usize>()];
    let local = stack.as_mut_ptr().cast::<u8>();
    let mut buffer = local;
    let mut size = core::mem::size_of_val(&stack) as u32;
    let mut needed: u32 = 0;
    let mut status: i32 =
        query(process, PROCESS_COMMAND_LINE_INFO as u32, buffer.cast::<void>(), size, &raw mut needed);
    if (!nt_success(status) && (needed > size)) && (needed <= (1024 * 1024) as u32) {
        buffer = xmalloc::<u8>(needed as usize);
        size = needed;
        status = query(process, PROCESS_COMMAND_LINE_INFO as u32, buffer.cast::<void>(), size, &raw mut needed);
    }
    CloseHandle(process);
    let mut ok: bool = false;
    if nt_success(status) {
        let value: *const NtUnicodeString = buffer as *const NtUnicodeString;
        let start = (*value).buffer as usize;
        let bytes = (*value).length as usize;
        if bytes > 0
            && bytes.is_multiple_of(2)
            && (*value).buffer.is_aligned()
            && start >= buffer as usize
            && start.saturating_add(bytes) <= buffer as usize + size as usize
        {
            let chars: usize = (*value).length as usize / size_of::<u16>();
            let copy: *mut u16 = xmalloc::<u16>((chars + 1) * size_of::<u16>());
            copy_bytes(copy, (*value).buffer, chars * size_of::<u16>());
            *copy.add(chars) = 0;
            *out = copy;
            ok = true;
        }
    }
    if buffer != local {
        release(buffer);
    }
    ok
}

unsafe fn token_user_from_token(token: *mut void) -> *mut TOKEN_USER {
    let mut size: u32 = 0;
    GetTokenInformation(token, TokenUser, null_mut(), 0, &raw mut size);
    let mut user: *mut TOKEN_USER =
        if size != 0 { xalloc::<void>(size as usize).cast::<TOKEN_USER>() } else { null_mut() };
    if !user.is_null() && (GetTokenInformation(token, TokenUser, user.cast::<void>(), size, &raw mut size) == 0) {
        release(user);
        user = null_mut();
    }
    user
}

unsafe fn token_user(process: *mut void) -> *mut TOKEN_USER {
    let mut token: *mut void = null_mut();
    if OpenProcessToken(process, TOKEN_QUERY, &raw mut token) == 0 {
        return null_mut();
    }
    let user: *mut TOKEN_USER = token_user_from_token(token);
    CloseHandle(token);
    user
}

unsafe fn token_same_user(token: *mut void) -> bool {
    let target: *mut TOKEN_USER = if !token.is_null() { token_user_from_token(token) } else { null_mut() };
    let current: *mut TOKEN_USER = token_user(GetCurrentProcess());
    let same: bool =
        (!target.is_null() && !current.is_null()) && (EqualSid((*target).User.Sid, (*current).User.Sid) != 0);
    release(target);
    release(current);
    same
}

unsafe fn standard_token(token: *mut void) -> bool {
    let mut elevation: TOKEN_ELEVATION = zeroed();
    let mut size: u32 = 0;
    (!token.is_null()
        && (GetTokenInformation(
            token,
            TokenElevation,
            (&raw mut elevation).cast::<void>(),
            size_of::<TOKEN_ELEVATION>() as u32,
            &raw mut size,
        ) != 0))
        && (elevation.TokenIsElevated == 0)
}

unsafe fn self_is_standard_token() -> bool {
    let mut token: *mut void = null_mut();
    if OpenProcessToken(GetCurrentProcess(), TOKEN_QUERY, &raw mut token) == 0 {
        return false;
    }
    let standard: bool = standard_token(token);
    CloseHandle(token);
    standard
}

unsafe fn duplicate_standard_token(source: *mut void, last_error: *mut u32) -> *mut void {
    let mut restart: *mut void = null_mut();
    if !standard_token(source) {
        return null_mut();
    }
    if DuplicateTokenEx(source, RESTART_TOKEN_ACCESS, null(), SecurityImpersonation, TokenPrimary, &raw mut restart)
        == 0
    {
        if !last_error.is_null() {
            *last_error = GetLastError();
        }
        return null_mut();
    }
    if !standard_token(restart) {
        CloseHandle(restart);
        return null_mut();
    }
    restart
}

unsafe fn session_shell_restart_token(
    current_session: u32,
    current_user: *mut void,
    last_error: *mut u32,
) -> *mut void {
    let mut ids: [u32; 16] = [0; 16];
    let count: i32 = proc_find(w!("explorer"), ids.as_mut_ptr(), 16);
    {
        let mut i: i32 = 0;
        while (i < count) && (i < 16i32) {
            let mut session: u32 = 0;
            if (ProcessIdToSessionId(ids[i as usize], &raw mut session) == 0) || (session != current_session) {
                i += 1;
                continue;
            }
            let process: *mut void = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, ids[i as usize]);
            if process.is_null() {
                i += 1;
                continue;
            }
            let owner: *mut TOKEN_USER = token_user(process);
            let same: bool = !owner.is_null() && (EqualSid((*owner).User.Sid, current_user) != 0);
            release(owner);
            let mut original: *mut void = null_mut();
            let mut restart: *mut void = null_mut();
            if same && (OpenProcessToken(process, TOKEN_QUERY | TOKEN_DUPLICATE, &raw mut original) != 0) {
                restart = duplicate_standard_token(original, last_error);
                CloseHandle(original);
            }
            CloseHandle(process);
            if !restart.is_null() {
                return restart;
            }
            i += 1;
        }
    }
    null_mut()
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn proc_restart_token(id: u32) -> *mut void {
    let mut session: u32 = 0;
    let mut current_session: u32 = 0;
    let mut error: u32 = 0;
    SetLastError(0);
    if (((id == 0) || (ProcessIdToSessionId(id, &raw mut session) == 0))
        || (ProcessIdToSessionId(GetCurrentProcessId(), &raw mut current_session) == 0))
        || (session != current_session)
    {
        SetLastError(0);
        return null_mut();
    }
    let process: *mut void = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, id);
    if process.is_null() {
        return null_mut();
    }
    let owner: *mut TOKEN_USER = token_user(process);
    let current: *mut TOKEN_USER = token_user(GetCurrentProcess());
    let same: bool =
        (!owner.is_null() && !current.is_null()) && (EqualSid((*owner).User.Sid, (*current).User.Sid) != 0);
    let mut original: *mut void = null_mut();
    let mut restart: *mut void = null_mut();
    if same {
        if OpenProcessToken(process, TOKEN_QUERY | TOKEN_DUPLICATE, &raw mut original) != 0 {
            restart = duplicate_standard_token(original, &raw mut error);
            if restart.is_null() && !standard_token(original) {
                // An elevated app's linked token often has identification level only without SeTcbPrivilege.
                // Try it first, then fall back to the signed-in user's desktop shell in this same session.
                // Never fall back to the updater's elevated token.
                let mut linked: TOKEN_LINKED_TOKEN = zeroed();
                let mut size: u32 = 0;
                if (GetTokenInformation(
                    original,
                    TokenLinkedToken,
                    (&raw mut linked).cast::<void>(),
                    size_of::<TOKEN_LINKED_TOKEN>() as u32,
                    &raw mut size,
                ) != 0)
                    && !linked.LinkedToken.is_null()
                {
                    restart = duplicate_standard_token(linked.LinkedToken, &raw mut error);
                    CloseHandle(linked.LinkedToken);
                }
                if restart.is_null() {
                    restart = session_shell_restart_token(current_session, (*current).User.Sid, &raw mut error);
                }
            }
            CloseHandle(original);
        } else {
            error = GetLastError();
        }
    }
    release(owner);
    release(current);
    CloseHandle(process);
    if restart.is_null() {
        SetLastError(if same { error } else { 0 });
    }
    restart
}

pub(crate) unsafe fn proc_append_argument(command_line: *mut StrBuf, argument: *const u16) {
    if (*command_line).len != 0 {
        sb_append_ch(command_line, b' ' as u16);
    }
    if (*argument != 0) && wide_find_any(argument, w!(" \t\n\x0b\"")).is_null() {
        sb_append(command_line, argument);
        return;
    }
    sb_append_ch(command_line, b'"' as u16);
    {
        let mut p: *const u16 = argument;
        loop {
            let mut backslashes: usize = 0;
            while *p == b'\\' as u16 {
                p = p.add(1);
                backslashes += 1;
            }
            if *p == 0 {
                // Backslashes before the closing quote are doubled so the quote still closes.
                for _i in 0..(backslashes * 2) {
                    sb_append_ch(command_line, b'\\' as u16);
                }
                break;
            }
            if *p == b'"' as u16 {
                backslashes = (backslashes * 2) + 1;
            }
            for _i in 0..backslashes {
                sb_append_ch(command_line, b'\\' as u16);
            }
            sb_append_ch(command_line, *p);
            p = p.add(1);
        }
    }
    sb_append_ch(command_line, b'"' as u16);
}

pub(crate) unsafe fn proc_split_command_line(command_line: *const u16, count: *mut i32) -> *mut *mut u16 {
    CommandLineToArgvW(command_line, count)
}

unsafe fn build_command_line(
    command_line: *mut StrBuf,
    program: *const u16,
    arguments: *mut *const u16,
    count: i32,
) {
    sb_init(command_line);
    proc_append_argument(command_line, program);
    for i in 0..count {
        proc_append_argument(command_line, *arguments.add(i as usize));
    }
}

unsafe fn drain_pipe(pipe: *mut void, result: *mut ProcResult, capacity: *mut usize) {
    const MAX_CAPTURE: i32 = (16 * 1024) * 1024;
    let mut discard: [u8; 4096] = [0; 4096];
    loop {
        let mut available: u32 = 0;
        let mut read: u32 = 0;
        if (PeekNamedPipe(pipe, null_mut(), 0, null_mut(), &raw mut available, null_mut()) == 0) || (available == 0)
        {
            return;
        }
        if (*result).output_length >= MAX_CAPTURE as usize {
            // Keep draining the pipe so the child never blocks on a full buffer, without growing memory forever.
            let chunk: u32 = if available as usize > size_of::<[u8; 4096]>() {
                size_of::<[u8; 4096]>() as u32
            } else {
                available
            };
            if (ReadFile(pipe, discard.as_mut_ptr(), chunk, &raw mut read, null_mut()) == 0) || (read == 0) {
                return;
            }
            continue;
        }
        let mut take: u32 = available;
        if take as usize > (MAX_CAPTURE as usize - (*result).output_length) {
            take = (MAX_CAPTURE as usize - (*result).output_length) as u32;
        }
        if (((*result).output_length + take as usize) + 1) > *capacity {
            *capacity = (((*result).output_length + take as usize) + 1) * 2;
            (*result).output = xrealloc::<u8>((*result).output, *capacity);
        }
        if (ReadFile(pipe, (*result).output.add((*result).output_length), take, &raw mut read, null_mut()) == 0)
            || (read == 0)
        {
            return;
        }
        (*result).output_length += read as usize;
        *(*result).output.add((*result).output_length) = 0;
    }
}

pub(crate) unsafe fn proc_run(
    program: *const u16,
    arguments: *mut *const u16,
    count: i32,
    timeout_ms: u32,
    capture: bool,
    kill_on_timeout: bool,
    result: *mut ProcResult,
) -> i32 {
    set_bytes(result, 0, size_of::<ProcResult>());
    let mut command_line: StrBuf = zeroed();
    build_command_line(&raw mut command_line, program, arguments, count);
    let mut inherit: SECURITY_ATTRIBUTES = SECURITY_ATTRIBUTES {
        nLength: size_of::<SECURITY_ATTRIBUTES>() as u32,
        lpSecurityDescriptor: null_mut(),
        bInheritHandle: TRUE,
    };
    let mut read_pipe: *mut void = null_mut();
    let mut write_pipe: *mut void = null_mut();
    let mut nul: *mut void = INVALID_HANDLE_VALUE;
    let mut startup: STARTUPINFOW = STARTUPINFOW { cb: size_of::<STARTUPINFOW>() as u32, ..zeroed() };
    let mut process: PROCESS_INFORMATION = zeroed();
    if capture {
        if CreatePipe(&raw mut read_pipe, &raw mut write_pipe, &raw mut inherit, 0) == 0 {
            sb_free(&raw mut command_line);
            return PROC_START_FAILED;
        }
        SetHandleInformation(read_pipe, HANDLE_FLAG_INHERIT, 0);
        nul = CreateFileW(
            w!("NUL"),
            GENERIC_READ,
            FILE_SHARE_READ | FILE_SHARE_WRITE,
            &raw mut inherit,
            OPEN_EXISTING,
            0,
            null_mut(),
        );
        startup.dwFlags = STARTF_USESTDHANDLES;
        startup.hStdInput = nul;
        startup.hStdOutput = write_pipe;
        startup.hStdError = write_pipe;
    }
    let started: i32 = CreateProcessW(
        program,
        command_line.p,
        null(),
        null(),
        capture as i32,
        CREATE_NO_WINDOW,
        null(),
        null(),
        &raw mut startup,
        &raw mut process,
    );
    sb_free(&raw mut command_line);
    if !write_pipe.is_null() {
        CloseHandle(write_pipe);
    }
    if nul != INVALID_HANDLE_VALUE {
        CloseHandle(nul);
    }
    if started == 0 {
        if !read_pipe.is_null() {
            CloseHandle(read_pipe);
        }
        return PROC_START_FAILED;
    }
    CloseHandle(process.hThread);
    let mut status: i32 = PROC_OK;
    if !capture {
        if WaitForSingleObject(process.hProcess, timeout_ms) != WAIT_OBJECT_0 {
            if kill_on_timeout {
                TerminateProcess(process.hProcess, 1);
            }
            status = PROC_TIMED_OUT;
        }
    } else {
        let mut capacity: usize = 0;
        let started_at: u64 = GetTickCount64();
        loop {
            drain_pipe(read_pipe, result, &raw mut capacity);
            let elapsed: u64 = GetTickCount64() - started_at;
            let wait: u32 = if elapsed >= timeout_ms as u64 {
                0
            } else {
                if (timeout_ms as u64 - elapsed) < 50 {
                    (timeout_ms as u64 - elapsed) as u32
                } else {
                    50
                }
            };
            if WaitForSingleObject(process.hProcess, wait) == WAIT_OBJECT_0 {
                drain_pipe(read_pipe, result, &raw mut capacity);
                break;
            }
            if (GetTickCount64() - started_at) >= timeout_ms as u64 {
                if kill_on_timeout {
                    TerminateProcess(process.hProcess, 1);
                }
                status = PROC_TIMED_OUT;
                break;
            }
        }
    }
    if status == PROC_OK {
        GetExitCodeProcess(process.hProcess, &raw mut (*result).exit_code);
    }
    CloseHandle(process.hProcess);
    if !read_pipe.is_null() {
        CloseHandle(read_pipe);
    }
    if capture && (*result).output.is_null() {
        (*result).output = xalloc::<u8>(1);
    }
    status
}

unsafe fn enable_privilege(name: *const u16) {
    let mut token: *mut void = null_mut();
    let mut privilege: TOKEN_PRIVILEGES = zeroed();
    if OpenProcessToken(GetCurrentProcess(), TOKEN_ADJUST_PRIVILEGES | TOKEN_QUERY, &raw mut token) == 0 {
        return;
    }
    if LookupPrivilegeValueW(null(), name, &raw mut privilege.Privileges[0].Luid) != 0 {
        privilege.PrivilegeCount = 1;
        privilege.Privileges[0].Attributes = SE_PRIVILEGE_ENABLED;
        AdjustTokenPrivileges(
            token,
            FALSE,
            &raw mut privilege,
            size_of::<TOKEN_PRIVILEGES>() as u32,
            null_mut(),
            null_mut(),
        );
    }
    CloseHandle(token);
}

unsafe fn append_xml_element(xml: *mut StrBuf, name: *const u16, text: *const u16) {
    sb_format(xml, &[Text(w!("<")), Text(name), Text(w!(">"))]);
    xml_escape(xml, text);
    sb_format(xml, &[Text(w!("</")), Text(name), Text(w!(">"))]);
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn proc_restart_task_xml(
    xml: *mut StrBuf,
    sid: *const u16,
    program: *const u16,
    arguments: *mut *const u16,
    count: i32,
    directory: *const u16,
) -> bool {
    if ((((sid.is_null() || (*sid == 0)) || program.is_null()) || (*program == 0)) || str_has_control(sid))
        || str_has_control(program)
    {
        return false;
    }
    if (!directory.is_null() && (*directory != 0)) && str_has_control(directory) {
        return false;
    }
    let mut joined: StrBuf = zeroed();
    sb_init(&raw mut joined);
    for i in 0..count {
        if (arguments.is_null() || (*arguments.add(i as usize)).is_null())
            || str_has_control(*arguments.add(i as usize))
        {
            sb_free(&raw mut joined);
            return false;
        }
        proc_append_argument(&raw mut joined, *arguments.add(i as usize));
    }
    sb_append_str(xml, "<?xml version=\"1.0\" encoding=\"UTF-16\"?><Task version=\"1.2\" xmlns=\"http://schemas.microsoft.com/windows/2004/02/mit/task\"><RegistrationInfo><Description>Restart an updated application with standard permissions.</Description></RegistrationInfo><Principals><Principal id=\"Author\">");
    append_xml_element(xml, w!("UserId"), sid);
    sb_append_str(xml, "<LogonType>InteractiveToken</LogonType><RunLevel>LeastPrivilege</RunLevel></Principal></Principals><Settings><MultipleInstancesPolicy>Parallel</MultipleInstancesPolicy><DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries><StopIfGoingOnBatteries>false</StopIfGoingOnBatteries><AllowHardTerminate>false</AllowHardTerminate><StartWhenAvailable>false</StartWhenAvailable><ExecutionTimeLimit>PT0S</ExecutionTimeLimit><Enabled>true</Enabled></Settings><Actions Context=\"Author\"><Exec>");
    append_xml_element(xml, w!("Command"), program);
    if joined.len != 0 {
        append_xml_element(xml, w!("Arguments"), joined.p);
    }
    if !directory.is_null() && (*directory != 0) {
        append_xml_element(xml, w!("WorkingDirectory"), directory);
    }
    sb_append_str(xml, "</Exec></Actions></Task>");
    sb_free(&raw mut joined);
    true
}

unsafe fn restart_via_task(
    program: *const u16,
    arguments: *mut *const u16,
    count: i32,
    directory: *const u16,
    detail: *mut u16,
    detail_cap: usize,
) -> bool {
    let mut sid: [u16; 200] = [0; 200];
    let mut guid: [u16; 40] = [0; 40];
    let mut task_name: [u16; 128] = [0; 128];
    let mut folder: [u16; MAX_PATH as usize] = [0; MAX_PATH as usize];
    let mut temporary: [u16; MAX_PATH as usize] = [0; MAX_PATH as usize];
    let mut system: [u16; PATHN] = [0; PATHN];
    let mut schtasks: [u16; PATHN] = [0; PATHN];
    if !current_user_sid(sid.as_mut_ptr(), 200) {
        write_message(detail, detail_cap, "user SID unavailable");
        return false;
    }
    let mut xml: StrBuf = zeroed();
    sb_init(&raw mut xml);
    let built: bool = proc_restart_task_xml(&raw mut xml, sid.as_ptr(), program, arguments, count, directory);
    if !built {
        sb_free(&raw mut xml);
        str_copy(detail, detail_cap, w!("task XML invalid"));
        return false;
    }
    // schtasks.exe requires UTF-16LE with a byte order mark.
    let bytes: usize = (xml.len + 1) * size_of::<u16>();
    let content: *mut u16 = xalloc::<u16>(bytes);
    *content = 0xFEFF;
    copy_bytes(content.add(1), xml.p, xml.len * size_of::<u16>());
    sb_free(&raw mut xml);
    let written: bool = ((1..MAX_PATH).contains(&GetTempPathW(MAX_PATH, folder.as_mut_ptr()))
        && (GetTempFileNameW(folder.as_ptr(), w!("mcu"), 0, temporary.as_mut_ptr()) != 0))
        && file_write_all(temporary.as_ptr(), content.cast::<void>(), bytes);
    release(content);
    if !written {
        if temporary[0] != 0 {
            DeleteFileW(temporary.as_ptr());
        }
        write_message(detail, detail_cap, "temp XML write failed");
        return false;
    }
    new_guid_text(guid.as_mut_ptr(), 40);
    wide_format(task_name.as_mut_ptr(), 128, &[Text(w!("Media Center Updater Restart ")), Text(guid.as_ptr())]);
    folder_system(system.as_mut_ptr(), PATHN);
    path_join(schtasks.as_mut_ptr(), PATHN, system.as_ptr(), w!("schtasks.exe"));
    let mut result: ProcResult = zeroed();
    let create_args: [*const u16; 6] =
        [w!("/Create"), w!("/TN"), task_name.as_ptr(), w!("/XML"), temporary.as_ptr(), w!("/F")];
    let mut status: i32 = proc_run(
        schtasks.as_ptr(),
        create_args.as_ptr() as *mut *const u16,
        6,
        15000,
        false,
        true,
        &raw mut result,
    );
    DeleteFileW(temporary.as_ptr());
    if (status != PROC_OK) || (result.exit_code != 0) {
        if status == PROC_TIMED_OUT {
            write_message(detail, detail_cap, "task create timed out");
        } else if status != PROC_OK {
            write_message(detail, detail_cap, "schtasks could not start");
        } else {
            wide_format(detail, detail_cap, &[Text(w!("task create exit ")), Unsigned(result.exit_code)]);
        }

        return false;
    }
    let run_args: [*const u16; 3] = [w!("/Run"), w!("/TN"), task_name.as_ptr()];
    status =
        proc_run(schtasks.as_ptr(), run_args.as_ptr() as *mut *const u16, 3, 15000, false, true, &raw mut result);
    let ok: bool = (status == PROC_OK) && (result.exit_code == 0);
    if ok {
        // Let Task Scheduler finish launching the action before removing the one-shot registration.
        Sleep(500);
    } else if status == PROC_TIMED_OUT {
        str_copy(detail, detail_cap, w!("task run timed out"));
    } else if status != PROC_OK {
        write_message(detail, detail_cap, "task run could not start");
    } else {
        wide_format(detail, detail_cap, &[Text(w!("task run exit ")), Unsigned(result.exit_code)]);
    }

    let delete_args: [*const u16; 4] = [w!("/Delete"), w!("/TN"), task_name.as_ptr(), w!("/F")];
    proc_run(schtasks.as_ptr(), delete_args.as_ptr() as *mut *const u16, 4, 15000, false, true, &raw mut result);
    ok
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn proc_restart(
    token: *mut void,
    program: *const u16,
    arguments: *mut *const u16,
    count: i32,
    directory: *const u16,
    detail: *mut u16,
    detail_cap: usize,
) -> bool {
    if !detail.is_null() && (detail_cap != 0) {
        *detail = 0;
    }
    if program.is_null() || (*program == 0) {
        if !detail.is_null() && (detail_cap != 0) {
            write_message(detail, detail_cap, "missing executable path");
        }
        return false;
    }
    if !standard_token(token) {
        if !detail.is_null() && (detail_cap != 0) {
            write_message(detail, detail_cap, "no standard user token");
        }
        return false;
    }
    if !token_same_user(token) {
        if !detail.is_null() && (detail_cap != 0) {
            write_message(detail, detail_cap, "token belongs to a different user");
        }
        return false;
    }
    if !file_exists(program) {
        if !detail.is_null() && (detail_cap != 0) {
            write_message(detail, detail_cap, "executable not found");
        }
        return false;
    }
    let mut command_line: StrBuf = zeroed();
    build_command_line(&raw mut command_line, program, arguments, count);
    let mut startup: STARTUPINFOW = STARTUPINFOW { cb: size_of::<STARTUPINFOW>() as u32, ..zeroed() };
    let mut process: PROCESS_INFORMATION = zeroed();
    if !is_administrator() && self_is_standard_token() {
        let started: i32 = CreateProcessW(
            program,
            command_line.p,
            null(),
            null(),
            FALSE,
            CREATE_NO_WINDOW,
            null(),
            directory,
            &raw mut startup,
            &raw mut process,
        );
        let error: u32 = if started != 0 { 0 } else { GetLastError() };
        sb_free(&raw mut command_line);
        if started == 0 {
            if !detail.is_null() && (detail_cap != 0) {
                wide_format(detail, detail_cap, &[Text(w!("error ")), Unsigned(error)]);
            }
            return false;
        }
        CloseHandle(process.hThread);
        CloseHandle(process.hProcess);
        return true;
    }
    enable_privilege(SE_IMPERSONATE_NAME);
    let started: i32 = CreateProcessWithTokenW(
        token,
        0,
        program,
        command_line.p,
        CREATE_NO_WINDOW,
        null(),
        directory,
        &raw mut startup,
        &raw mut process,
    );
    let token_error: u32 = if started != 0 { 0 } else { GetLastError() };
    sb_free(&raw mut command_line);
    if started != 0 {
        CloseHandle(process.hThread);
        CloseHandle(process.hProcess);
        return true;
    }
    // Fall back to a one-shot LeastPrivilege interactive task if Secondary Logon is unavailable.
    let mut task_detail: [u16; 128] = [0; 128];
    if restart_via_task(program, arguments, count, directory, task_detail.as_mut_ptr(), 128) {
        return true;
    }
    if !detail.is_null() && (detail_cap != 0) {
        wide_format(
            detail,
            detail_cap,
            &[
                Text(w!("token launch error ")),
                Unsigned(token_error),
                Text(w!("; ")),
                Text(if task_detail[0] != 0 { task_detail.as_mut_ptr() } else { w!("task fallback failed") }),
            ],
        );
    }
    false
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn installer_lock(name: *const u16) -> *mut void {
    // The object's lifetime, not thread ownership, is the lock. Only the first creator can proceed.
    let lock: *mut void = CreateMutexW(null(), FALSE, name);
    if !lock.is_null() && (GetLastError() == ERROR_ALREADY_EXISTS) {
        CloseHandle(lock);
        return null_mut();
    }
    lock
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn proc_install(
    lock: *mut void,
    program: *const u16,
    arguments: *mut *const u16,
    count: i32,
    directory: *const u16,
    timeout_ms: u32,
    exit_code: *mut u32,
) -> i32 {
    // Give setup only its own copy of the lock. Its last handle closes automatically when setup exits.
    let mut child_lock: *mut void = null_mut();
    let this: *mut void = GetCurrentProcess();
    if (lock.is_null() || ((timeout_ms != 0) && exit_code.is_null()))
        || (DuplicateHandle(this, lock, this, &raw mut child_lock, SYNCHRONIZE, TRUE, 0) == 0)
    {
        return PROC_START_FAILED;
    }
    let mut startup: STARTUPINFOEXW = zeroed();
    startup.StartupInfo.cb = size_of::<STARTUPINFOEXW>() as u32;
    let mut process: PROCESS_INFORMATION = zeroed();
    let mut bytes: usize = 0;
    InitializeProcThreadAttributeList(null_mut(), 1, 0, &raw mut bytes);
    startup.lpAttributeList = xmalloc(bytes);
    let mut started: i32 = FALSE;
    if InitializeProcThreadAttributeList(startup.lpAttributeList, 1, 0, &raw mut bytes) != 0 {
        if UpdateProcThreadAttribute(
            startup.lpAttributeList,
            0,
            PROC_THREAD_ATTRIBUTE_HANDLE_LIST as usize,
            (&raw mut child_lock).cast::<void>(),
            size_of::<*mut void>(),
            null_mut(),
            null(),
        ) != 0
        {
            let mut command: StrBuf = zeroed();
            build_command_line(&raw mut command, program, arguments, count);
            started = CreateProcessW(
                program,
                command.p,
                null(),
                null(),
                TRUE,
                CREATE_NO_WINDOW | EXTENDED_STARTUPINFO_PRESENT,
                null(),
                directory,
                &raw mut startup.StartupInfo,
                &raw mut process,
            );
            sb_free(&raw mut command);
        }
        DeleteProcThreadAttributeList(startup.lpAttributeList);
    }
    release(startup.lpAttributeList);
    CloseHandle(child_lock);
    if started == 0 {
        return PROC_START_FAILED;
    }
    CloseHandle(process.hThread);
    let mut status: i32 = PROC_OK;
    if (timeout_ms != 0)
        && ((WaitForSingleObject(process.hProcess, timeout_ms) != WAIT_OBJECT_0)
            || (GetExitCodeProcess(process.hProcess, exit_code) == 0))
    {
        status = PROC_TIMED_OUT;
    }
    CloseHandle(process.hProcess);
    status
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn is_administrator() -> bool {
    let mut sid: [u8; SECURITY_MAX_SID_SIZE as usize] = [0; SECURITY_MAX_SID_SIZE as usize];
    let mut size: u32 = size_of::<[u8; SECURITY_MAX_SID_SIZE as usize]>() as u32;
    let mut member: i32 = FALSE;
    ((CreateWellKnownSid(WinBuiltinAdministratorsSid, null_mut(), sid.as_mut_ptr().cast::<void>(), &raw mut size)
        != 0)
        && (CheckTokenMembership(null_mut(), sid.as_mut_ptr().cast::<void>(), &raw mut member) != 0))
        && (member != 0)
}

pub(crate) unsafe fn current_user_sid(dst: *mut u16, cap: usize) -> bool {
    let user: *mut TOKEN_USER = token_user(GetCurrentProcess());
    let mut text: *mut u16 = null_mut();
    let ok: bool = !user.is_null() && (ConvertSidToStringSidW((*user).User.Sid, &raw mut text) != 0);
    if ok {
        str_copy(dst, cap, text);
        LocalFree(text.cast::<void>());
    }
    release(user);
    ok
}

unsafe fn open_service(name: *const u16, access: u32, manager: *mut *mut void) -> *mut void {
    *manager = if !name.is_null() && (*name != 0) {
        OpenSCManagerW(null(), null(), SC_MANAGER_CONNECT)
    } else {
        null_mut()
    };
    if (*manager).is_null() {
        return null_mut();
    }
    let service: *mut void = OpenServiceW(*manager, name, access);
    if service.is_null() {
        let error: u32 = GetLastError();
        CloseServiceHandle(*manager);
        *manager = null_mut();
        SetLastError(error);
    }
    service
}

pub(crate) unsafe fn service_state(name: *const u16) -> Result<u32, u32> {
    let mut manager: *mut void = null_mut();
    let service: *mut void = open_service(name, SERVICE_QUERY_STATUS, &raw mut manager);
    if service.is_null() {
        return Err(GetLastError());
    }
    let mut status: SERVICE_STATUS = zeroed();
    let state = if QueryServiceStatus(service, &raw mut status) != 0 {
        Ok(status.dwCurrentState)
    } else {
        Err(GetLastError())
    };
    CloseServiceHandle(service);
    CloseServiceHandle(manager);
    state
}

pub(crate) unsafe fn service_wait_state(
    name: *const u16,
    desired_state: u32,
    timeout_ms: u32,
    poll_ms: u32,
) -> bool {
    let mut manager: *mut void = null_mut();
    let service: *mut void = open_service(name, SERVICE_QUERY_STATUS, &raw mut manager);
    if service.is_null() {
        return false;
    }
    let started: u64 = GetTickCount64();
    let mut reached: bool = false;
    loop {
        let mut status: SERVICE_STATUS = zeroed();
        if QueryServiceStatus(service, &raw mut status) == 0 {
            break;
        }
        if status.dwCurrentState == desired_state {
            reached = true;
            break;
        }
        let elapsed: u64 = GetTickCount64() - started;
        if elapsed >= timeout_ms as u64 {
            break;
        }
        let remaining: u32 = (timeout_ms as u64 - elapsed) as u32;
        Sleep(if remaining < poll_ms { remaining } else { poll_ms });
    }
    CloseServiceHandle(service);
    CloseServiceHandle(manager);
    reached
}

pub(crate) unsafe fn service_stop(name: *const u16) -> u32 {
    let mut manager: *mut void = null_mut();
    let service: *mut void = open_service(name, SERVICE_STOP, &raw mut manager);
    if service.is_null() {
        return if GetLastError() != 0 { GetLastError() } else { ERROR_SERVICE_DOES_NOT_EXIST };
    }
    let mut status: SERVICE_STATUS = zeroed();
    let error: u32 =
        if ControlService(service, SERVICE_CONTROL_STOP, &raw mut status) != 0 { 0 } else { GetLastError() };
    CloseServiceHandle(service);
    CloseServiceHandle(manager);
    if error == ERROR_SERVICE_NOT_ACTIVE {
        0
    } else {
        error
    }
}

pub(crate) unsafe fn service_start(name: *const u16) -> u32 {
    let mut manager: *mut void = null_mut();
    let service: *mut void = open_service(name, SERVICE_START, &raw mut manager);
    if service.is_null() {
        return if GetLastError() != 0 { GetLastError() } else { ERROR_SERVICE_DOES_NOT_EXIST };
    }
    let error: u32 = if StartServiceW(service, 0, null()) != 0 { 0 } else { GetLastError() };
    CloseServiceHandle(service);
    CloseServiceHandle(manager);
    if error == ERROR_SERVICE_ALREADY_RUNNING {
        0
    } else {
        error
    }
}

pub(crate) unsafe extern "system" fn service_ensure_running(name: *const u16) -> bool {
    let Ok(state) = service_state(name) else { return false };
    if state == SERVICE_RUNNING {
        return true;
    }
    if (state == SERVICE_STOP_PENDING) && !service_wait_state(name, SERVICE_STOPPED, 30000, 500) {
        return false;
    }
    if (state != SERVICE_START_PENDING) && (service_start(name) != 0) {
        return false;
    }
    service_wait_state(name, SERVICE_RUNNING, 30000, 500)
}

pub(crate) unsafe fn reg_read_string(
    root: *mut void,
    key: *const u16,
    view: u32,
    value: *const u16,
    dst: *mut u16,
    cap: usize,
) -> bool {
    let mut handle: *mut void = null_mut();
    if cap != 0 {
        *dst = 0;
    }
    if RegOpenKeyExW(root, key, 0, KEY_QUERY_VALUE | view, &raw mut handle) != ERROR_SUCCESS {
        return false;
    }
    let mut stack: [u16; 1024] = [0; 1024];
    let mut size: u32 = size_of::<[u16; 1024]>() as u32;
    let mut status: i32 = RegGetValueW(
        handle,
        null(),
        value,
        RRF_RT_REG_SZ | RRF_RT_REG_EXPAND_SZ,
        null_mut(),
        stack.as_mut_ptr().cast::<void>(),
        &raw mut size,
    ) as i32;
    let mut ok: bool = false;
    if status as u32 == ERROR_SUCCESS {
        str_copy(dst, cap, stack.as_ptr());
        ok = true;
    } else if (status as u32 == ERROR_MORE_DATA) && (size <= (1024 * 1024) as u32) {
        let buffer: *mut u16 = xmalloc::<u16>(size as usize + size_of::<u16>());
        status = RegGetValueW(
            handle,
            null(),
            value,
            RRF_RT_REG_SZ | RRF_RT_REG_EXPAND_SZ,
            null_mut(),
            buffer.cast::<void>(),
            &raw mut size,
        ) as i32;
        if status as u32 == ERROR_SUCCESS {
            *buffer.add(size as usize / size_of::<u16>()) = 0;
            str_copy(dst, cap, buffer);
            ok = true;
        }
        release(buffer);
    }

    RegCloseKey(handle);
    ok
}

pub(crate) unsafe fn reg_key_exists(root: *mut void, key: *const u16, view: u32) -> bool {
    let mut handle: *mut void = null_mut();
    if RegOpenKeyExW(root, key, 0, KEY_QUERY_VALUE | view, &raw mut handle) != ERROR_SUCCESS {
        return false;
    }
    RegCloseKey(handle);
    true
}

#[cfg_attr(feature = "harness", no_mangle)]
#[inline(never)]
pub(crate) unsafe extern "system" fn file_hash(path: *const u16, kind: i32, hex: *mut u16, cap: usize) -> bool {
    let mut algorithm: *mut void = null_mut();
    let mut hash: *mut void = null_mut();
    let mut digest: [u8; 32] = [0; 32];
    let digest_size: u32 = if kind == HASH_SHA1 { 20 } else { 32 };
    let mut ok: bool = false;
    let file: *mut void = CreateFileW(
        path,
        GENERIC_READ,
        FILE_SHARE_READ,
        null(),
        OPEN_EXISTING,
        FILE_FLAG_SEQUENTIAL_SCAN,
        null_mut(),
    );
    if file == INVALID_HANDLE_VALUE {
        return false;
    }
    let buffer: *mut u8 = xmalloc::<u8>((1 << 16) as usize);
    if nt_success(BCryptOpenAlgorithmProvider(
        &raw mut algorithm,
        if kind == HASH_SHA1 { BCRYPT_SHA1_ALGORITHM } else { BCRYPT_SHA256_ALGORITHM },
        null(),
        0,
    )) && nt_success(BCryptCreateHash(algorithm, &raw mut hash, null_mut(), 0, null(), 0, 0))
    {
        ok = true;
        loop {
            let mut read: u32 = 0;
            if ReadFile(file, buffer, (1 << 16) as u32, &raw mut read, null_mut()) == 0 {
                ok = false;
                break;
            }
            if read == 0 {
                break;
            }
            if !nt_success(BCryptHashData(hash, buffer, read, 0)) {
                ok = false;
                break;
            }
        }
        ok = ok && nt_success(BCryptFinishHash(hash, digest.as_mut_ptr(), digest_size, 0));
    }
    if !hash.is_null() {
        BCryptDestroyHash(hash);
    }
    if !algorithm.is_null() {
        BCryptCloseAlgorithmProvider(algorithm, 0);
    }
    CloseHandle(file);
    release(buffer);
    if !ok || (cap < ((digest_size * 2) + 1) as usize) {
        return false;
    }
    let digits = b"0123456789ABCDEF";
    for (i, &byte) in digest[..digest_size as usize].iter().enumerate() {
        *hex.add(i * 2) = digits[(byte >> 4) as usize] as u16;
        *hex.add(i * 2 + 1) = digits[(byte & 15) as usize] as u16;
    }
    *hex.add((digest_size * 2) as usize) = 0;
    true
}

pub(crate) unsafe fn file_signature_trusted(path: *const u16, signer: *mut u16, cap: usize) -> bool {
    let mut file: WINTRUST_FILE_INFO = WINTRUST_FILE_INFO {
        cbStruct: size_of::<WINTRUST_FILE_INFO>() as u32,
        pcwszFilePath: path,
        hFile: null_mut(),
        pgKnownSubject: null_mut(),
    };
    let mut data: WINTRUST_DATA = zeroed();
    let mut action: GUID = WINTRUST_ACTION_GENERIC_VERIFY_V2;
    set_bytes(&raw mut data, 0, size_of::<WINTRUST_DATA>());
    data.cbStruct = size_of::<WINTRUST_DATA>() as u32;
    data.dwUIChoice = WTD_UI_NONE;
    data.fdwRevocationChecks = WTD_REVOKE_WHOLECHAIN;
    data.dwUnionChoice = WTD_CHOICE_FILE;
    data.Anonymous.pFile = &raw mut file;
    data.dwStateAction = WTD_STATEACTION_VERIFY;
    if cap != 0 {
        *signer = 0;
    }
    let trusted: bool = WinVerifyTrust(INVALID_HANDLE_VALUE, &raw mut action, (&raw mut data).cast::<void>())
        as u32
        == ERROR_SUCCESS;
    if trusted {
        // Read the name from the same certificate Windows just verified.
        let provider: *mut CRYPT_PROVIDER_DATA = WTHelperProvDataFromStateData(data.hWVTStateData);
        let chain: *mut CRYPT_PROVIDER_SGNR =
            if !provider.is_null() { WTHelperGetProvSignerFromChain(provider, 0, FALSE, 0) } else { null_mut() };
        let certificate: *mut CRYPT_PROVIDER_CERT =
            if !chain.is_null() { WTHelperGetProvCertFromChain(chain, 0) } else { null_mut() };
        if !certificate.is_null() && !(*certificate).pCert.is_null() {
            CertGetNameStringW((*certificate).pCert, CERT_NAME_SIMPLE_DISPLAY_TYPE, 0, null(), signer, cap as u32);
        }
    }
    data.dwStateAction = WTD_STATEACTION_CLOSE;
    WinVerifyTrust(INVALID_HANDLE_VALUE, &raw mut action, (&raw mut data).cast::<void>());
    trusted
}

pub(crate) unsafe fn file_is_64bit_program(path: *const u16) -> i32 {
    let mut header: [u8; 64] = [0; 64];
    let mut pe: [u8; 6] = [0; 6];
    let mut read: u32 = 0;
    let mut result: i32 = -1;
    let file: *mut void =
        CreateFileW(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_DELETE, null(), OPEN_EXISTING, 0, null_mut());
    if file == INVALID_HANDLE_VALUE {
        return -1;
    }
    if (((ReadFile(file, header.as_mut_ptr(), size_of::<[u8; 64]>() as u32, &raw mut read, null_mut()) != 0)
        && (read as usize == size_of::<[u8; 64]>()))
        && (header[0] == b'M'))
        && (header[1] == b'Z')
    {
        let offset: i64 = ((((header[0x3C] as i32 | ((header[0x3D] as i32) << 8)) | ((header[0x3E] as i32) << 16))
            as u32
            | ((header[0x3F] as u32) << 24)) as i32) as i64;
        if (((((((offset >= 0) && (SetFilePointerEx(file, offset, null_mut(), FILE_BEGIN) != 0))
            && (ReadFile(file, pe.as_mut_ptr(), size_of::<[u8; 6]>() as u32, &raw mut read, null_mut()) != 0))
            && (read as usize == size_of::<[u8; 6]>()))
            && (pe[0] == b'P'))
            && (pe[1] == b'E'))
            && (pe[2] == 0))
            && (pe[3] == 0)
        {
            result = if (pe[4] as i32 | ((pe[5] as i32) << 8)) == 0x8664 { 1 } else { 0 };
        }
    }
    CloseHandle(file);
    result
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn new_guid_text(dst: *mut u16, cap: usize) {
    let mut bytes: [u8; 16] = [0; 16];
    if !nt_success(BCryptGenRandom(
        null_mut(),
        bytes.as_mut_ptr(),
        size_of::<[u8; 16]>() as u32,
        BCRYPT_USE_SYSTEM_PREFERRED_RNG,
    )) {
        // Uniqueness is all that is needed here, so the clock is an acceptable fallback.
        let mut counter: i64 = 0;
        QueryPerformanceCounter(&raw mut counter);
        set_bytes(bytes.as_mut_ptr(), 0, size_of::<[u8; 16]>());
        copy_bytes(bytes.as_mut_ptr(), &raw mut counter, size_of::<i64>());
        bytes[8] = GetCurrentProcessId() as u8;
        bytes[9] = GetCurrentThreadId() as u8;
    }
    let hex = b"0123456789abcdef";
    if cap == 0 {
        return;
    }
    let n = bytes.len().min((cap - 1) / 2);
    for (i, &byte) in bytes[..n].iter().enumerate() {
        *dst.add(i * 2) = hex[(byte >> 4) as usize] as u16;
        *dst.add(i * 2 + 1) = hex[(byte & 15) as usize] as u16;
    }
    *dst.add(n * 2) = 0;
}

pub(crate) unsafe fn win_error_text(code: u32, dst: *mut u16, cap: usize) {
    let mut text: [u16; 512] = [0; 512];
    FormatMessageW(
        FORMAT_MESSAGE_FROM_SYSTEM | FORMAT_MESSAGE_IGNORE_INSERTS,
        null(),
        code,
        0,
        text.as_mut_ptr(),
        512,
        null(),
    );
    str_trim(text.as_mut_ptr());
    str_copy(dst, cap, text.as_ptr());
}
