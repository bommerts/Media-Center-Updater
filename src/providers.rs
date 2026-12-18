//! Update feeds, installation and activity checks for the five supported programs.
use crate::*;

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn providers_init(
    providers: *mut Providers,
    send: HttpSendFn,
    send_context: *mut void,
) {
    set_bytes(providers, 0, size_of::<Providers>());
    (*providers).send = send.or(Some(http_send));
    (*providers).send_context = send_context;
    (*providers).install_lock_name = INSTALL_LOCK;
    str_copy((&raw mut (*providers).plex_address).cast::<u16>(), 128, w!("http://127.0.0.1:32400/"));
}

#[inline]
fn is_digit(ch: u16) -> bool {
    ch.wrapping_sub(b'0' as u16) < 10
}

#[inline]
fn is_alnum(ch: u16) -> bool {
    is_digit(ch) || (ch | 32).wrapping_sub(b'a' as u16) < 26
}

// A suffix starts with an ASCII letter or digit. Later characters can
// also be a dot or hyphen. Check it without repeated character conversions.
const SUFFIX: [bool; 128] = {
    let mut allowed = [false; 128];
    let mut i = 0;
    while i < allowed.len() {
        allowed[i] = (i as u8).is_ascii_alphanumeric() || i == b'.' as usize || i == b'-' as usize;
        i += 1;
    }
    allowed
};

#[inline(always)]
unsafe fn component(cursor: &mut *const u16) -> Option<i32> {
    let mut p = *cursor;
    let first = (*p).wrapping_sub(b'0' as u16);
    if first > 9 {
        return None;
    }
    let mut value = first as u64;
    loop {
        p = p.add(1);
        let digit = (*p).wrapping_sub(b'0' as u16);
        if digit > 9 {
            *cursor = p;
            return Some(value as i32);
        }
        value = value * 10 + digit as u64;
        if value > i32::MAX as u64 {
            return None;
        }
    }
}

unsafe fn parse_version(mut p: *const u16) -> Option<Version> {
    while is_space(*p) {
        p = p.add(1);
    }
    if *p == b'v' as u16 {
        p = p.add(1);
    }
    // Major and minor are required. Missing build and revision compare as zero.
    let major = component(&mut p)?;
    if *p != b'.' as u16 {
        return None;
    }
    p = p.add(1);
    let minor = component(&mut p)?;
    let mut part = [major, minor, 0, 0];
    if *p == b'.' as u16 {
        p = p.add(1);
        part[2] = component(&mut p)?;
        if *p == b'.' as u16 {
            p = p.add(1);
            part[3] = component(&mut p)?;
        }
    }
    if *p == b'-' as u16 || *p == b'+' as u16 {
        p = p.add(1);
        if !is_alnum(*p) {
            return None;
        }
        p = p.add(1);
        while SUFFIX.get(*p as usize) == Some(&true) {
            p = p.add(1);
        }
    }
    while is_space(*p) {
        p = p.add(1);
    }
    (*p == 0).then_some(Version { part })
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn version_parse(p: *const u16, out: *mut Version) -> bool {
    if p.is_null() || out.is_null() {
        return false;
    }
    let Some(version) = parse_version(p) else { return false };
    out.write(version);
    true
}

#[cfg_attr(feature = "harness", no_mangle)]
#[cfg_attr(not(feature = "harness"), inline)]
pub(crate) unsafe extern "system" fn version_compare(a: *const Version, b: *const Version) -> i32 {
    let [a, b] = [&(*a).part, &(*b).part];
    a[0].cmp(&b[0]).then_with(|| a[1].cmp(&b[1])).then_with(|| a[2].cmp(&b[2])).then_with(|| a[3].cmp(&b[3])) as i32
}

unsafe fn compare_versions(left: *const u16, right: *const u16, comparison: *mut i32, err: *mut Err) -> bool {
    let mut a: Version = zeroed();
    let mut b: Version = zeroed();
    if !version_parse(left, &raw mut a) || !version_parse(right, &raw mut b) {
        return report_error(err, ERR_PROVIDER, "A version could not be compared safely.");
    }
    *comparison = version_compare(&raw mut a, &raw mut b);
    true
}

unsafe fn send_request(
    providers: *mut Providers,
    request: *const HttpRequest,
    response: *mut HttpResponse,
    err: *mut Err,
) -> bool {
    if GetTickCount64() >= (*request).deadline {
        return http_check(HTTP_E_TIMEOUT, err);
    }
    let status = (*providers).send.unwrap_or(http_send)((*providers).send_context, request, response);
    if status == HTTP_OK && GetTickCount64() >= (*request).deadline {
        http_response_free(response);
        return http_check(HTTP_E_TIMEOUT, err);
    }
    http_check(status, err)
}

#[inline(never)]
unsafe fn require_success(status: i32, err: *mut Err) -> bool {
    if (200..300).contains(&status) {
        return true;
    }
    if (300..400).contains(&status) {
        return report_error(err, ERR_PROVIDER, "The application address redirected. Enter its direct address; credentials are not forwarded to redirects.");
    }
    if (status == 401) || (status == 403) {
        return report_error(
            err,
            ERR_PROVIDER,
            "Access was denied. Check the API key or wait for the publisher's request limit to reset.",
        );
    }
    report_error_fmt(
        err,
        ERR_PROVIDER,
        &[Text(w!("The update service returned HTTP ")), Number(status), Text(w!("."))],
    )
}

// Only the value comes from a setting. Reject control characters before
// copying anything so that a value cannot add an extra HTTP header.
unsafe fn header_line(dst: &mut [u16], name: &[u8], value: &[u16], err: *mut Err) -> bool {
    let end = name.len() + value.len() + 2;
    if end + 3 > dst.len() || value.iter().any(|&ch| matches!(ch, 0..=31 | 127..=159)) {
        return report_error(err, ERR_OTHER, "The request could not be built.");
    }
    for (unit, &byte) in dst.iter_mut().zip(name) {
        *unit = byte as u16;
    }
    dst[name.len()..name.len() + 2].copy_from_slice(&[b':' as u16, b' ' as u16]);
    dst[name.len() + 2..end].copy_from_slice(value);
    dst[end..end + 3].copy_from_slice(&[13, 10, 0]);
    true
}

#[inline(never)]
unsafe fn get_json(
    providers: *mut Providers,
    deadline: u64,
    url: *const u16,
    headers: *const u16,
    doc: *mut *mut JsonDoc,
    err: *mut Err,
) -> bool {
    let mut request: HttpRequest = zeroed();
    let mut response = core::mem::MaybeUninit::<HttpResponse>::uninit();
    *doc = null_mut();
    request.url = url;
    request.timeout_ms = 30000;
    request.deadline = deadline;
    request.headers = headers;
    if !send_request(providers, &raw mut request, response.as_mut_ptr(), err) {
        return false;
    }
    // The HTTP sender owns the output buffer and initializes the whole
    // response on success, including the (usually unused) redirect URL.
    let response = response.assume_init_mut();
    let mut ok: bool = require_success(response.status, err);
    if ok {
        *doc = json_parse_utf8(response.body, response.body_length);
        if (*doc).is_null() {
            ok = report_error(err, ERR_OTHER, "The response was not understood.");
        }
    }
    http_response_free(response);
    ok
}

unsafe fn failure_message(err: *const Err) -> *const u16 {
    match (*err).kind {
        ERR_PROVIDER => (&raw const (*err).msg).cast::<u16>(),
        ERR_TIMEOUT => {
            w!("The update service timed out. The next check can retry.")
        }
        ERR_NETWORK | ERR_CONNECT => {
            w!("The update service could not be reached. Check the address and network connection.")
        }
        ERR_ACCESS => {
            w!("Windows denied access. Check the application installation and administrator permissions.")
        }
        _ => {
            w!("The update could not be completed safely. Check the installation, settings, and publisher availability.")
        }
    }
}

#[inline(never)]
unsafe fn result_message(
    out: *mut UpdateResult,
    id: i32,
    state: i32,
    installed: *const u16,
    available: *const u16,
    message: &str,
) {
    result_set(out, id, state, installed, available, w!(""));
    write_message((*out).message.as_mut_ptr(), MSGN, message);
}

#[inline(never)]
unsafe fn failure(id: i32, err: *const Err, out: *mut UpdateResult) {
    result_set(out, id, STATE_ERROR, w!(""), w!(""), failure_message(err));
}

#[inline(never)]
pub(crate) unsafe fn is_hex(text: *const u16, length: usize) -> bool {
    for i in 0..length {
        let ch = *text.add(i);
        if !is_digit(ch) && (ch | 32).wrapping_sub(b'a' as u16) >= 6 {
            return false;
        }
    }
    *text.add(length) == 0
}

const ARR_HEADER: usize = KEYN + 128;

// Reuse both the validated address prefix and the header for every request
// in one operation. Each worker erases its header on return, including errors.
#[inline(never)]
unsafe fn arr_connection(
    settings: *const ProgramSettings,
    address: &mut [u16; URLN],
    headers: &mut Secret<ARR_HEADER>,
    err: *mut Err,
) -> Option<usize> {
    let settings = &*settings;
    let Some(prefix) = api_base(terminated(&settings.server_url), address) else {
        report_error(
            err,
            ERR_PROVIDER,
            "Enter an HTTP or HTTPS application address without embedded credentials, a query, or a fragment.",
        );
        return None;
    };
    let mut saved = terminated(&settings.api_key);
    while saved.first().is_some_and(|&ch| is_space(ch)) {
        saved = &saved[1..];
    }
    while saved.last().is_some_and(|&ch| is_space(ch)) {
        saved = &saved[..saved.len() - 1];
    }
    let built = if saved.is_empty() {
        let found = xalloc::<KeyDiscovery>(size_of::<KeyDiscovery>());
        discover_api_key(settings.id, settings.server_url.as_ptr(), null(), found);
        let key = terminated(&(*found).api_key);
        let ok = key.is_empty() || header_line(&mut headers.0, b"X-Api-Key", key, err);
        erase(found, size_of::<KeyDiscovery>());
        release(found);
        ok
    } else {
        header_line(&mut headers.0, b"X-Api-Key", saved, err)
    };
    if !built {
        return None;
    }
    Some(prefix)
}

#[inline]
unsafe fn endpoint(address: &mut [u16; URLN], prefix: usize, relative: *const u16, err: *mut Err) -> bool {
    // Suffixes are constant API paths or formatted numeric command identifiers.
    let len = wide_len(relative);
    if len >= URLN - prefix {
        return report_error(err, ERR_OTHER, "The address could not be built.");
    }
    core::ptr::copy_nonoverlapping(relative, address.as_mut_ptr().add(prefix), len + 1);
    true
}

#[inline(never)]
unsafe fn check_arr(
    providers: *mut Providers,
    deadline: u64,
    settings: *const ProgramSettings,
    out: *mut UpdateResult,
    err: *mut Err,
) -> bool {
    let mut headers = Secret([0; ARR_HEADER]);
    let mut address: [u16; URLN] = [0; URLN];
    let mut status: *mut JsonDoc = null_mut();
    let mut updates: *mut JsonDoc = null_mut();
    let mut parsed: Version = zeroed();
    let mut ok: bool = false;
    let Some(prefix) = arr_connection(settings, &mut address, &mut headers, err) else {
        return false;
    };
    'work: {
        if headers.0[0] == 0 {
            result_message(out, (*settings).id, STATE_NEEDS_SETUP, w!(""), w!(""), "This application's API key was not found automatically. In Settings, choose Find API keys again, or copy its key from the application's Settings > General > Security page.");
            ok = true;
            break 'work;
        }
        if !endpoint(&mut address, prefix, w!("api/v3/system/status"), err)
            || !get_json(providers, deadline, address.as_ptr(), headers.0.as_ptr(), &raw mut status, err)
        {
            break 'work;
        }
        let installed: *const u16 = json_text((*status).root, w!("version"));
        if (wide_len(installed) >= VERN) || !version_parse(installed, &raw mut parsed) {
            report_error(err, ERR_PROVIDER, "The application returned an unrecognized installed version.");
            break 'work;
        }
        let mechanism: *const u16 = json_text((*status).root, w!("packageUpdateMechanism"));
        if json_is_true((*status).root, w!("isDocker"))
            || (((*mechanism != 0) && !str_ieq(mechanism, w!("builtIn"))) && (wide_cmp(mechanism, w!("0")) != 0))
        {
            result_message(out, (*settings).id, STATE_NEEDS_SETUP, installed, w!(""), "This installation uses an external package or container updater. Its installation is left unchanged.");
            ok = true;
            break 'work;
        }
        if !endpoint(&mut address, prefix, w!("api/v3/update"), err)
            || !get_json(providers, deadline, address.as_ptr(), headers.0.as_ptr(), &raw mut updates, err)
        {
            break 'work;
        }
        if (*(*updates).root).kind != JSON_ARRAY {
            report_error(err, ERR_OTHER, "The response was not understood.");
            break 'work;
        }
        let mut available: *const JsonValue = null();
        {
            let mut item: *const JsonValue = (*(*updates).root).first;
            while !item.is_null() && available.is_null() {
                if json_is_true(item, w!("latest")) {
                    available = item;
                }
                item = (*item).next;
            }
        }
        if available.is_null() {
            result_set(
                out,
                (*settings).id,
                STATE_UP_TO_DATE,
                installed,
                installed,
                w!("The application's update service reports no newer release."),
            );
            ok = true;
            break 'work;
        }
        let version: *const u16 = json_text(available, w!("version"));
        let mut latest: Version = zeroed();
        if (wide_len(version) >= VERN) || !version_parse(version, &raw mut latest) {
            report_error(err, ERR_PROVIDER, "The application returned an unrecognized version.");
            break 'work;
        }
        let newer: bool = version_compare(&raw mut latest, &raw mut parsed) > 0;
        let installable: bool = json_is_true(available, w!("installable")) && newer;
        if newer && !installable {
            result_message(out, (*settings).id, STATE_NEEDS_SETUP, installed, version, "A newer version exists, but the application's update service says it cannot be installed automatically. Check System > Updates in the application.");
        } else {
            result_set(
                out,
                (*settings).id,
                if installable { STATE_UPDATE_AVAILABLE } else { STATE_UP_TO_DATE },
                installed,
                version,
                if installable {
                    w!("An update is available on the application's configured release branch.")
                } else {
                    w!("The application's configured release branch is current.")
                },
            );
        }
        ok = true;
    }
    json_free(status);
    json_free(updates);
    ok
}

unsafe fn install_arr(
    providers: *mut Providers,
    settings: *const ProgramSettings,
    update: *const UpdateResult,
    deadline: u64,
    out: *mut UpdateResult,
    err: *mut Err,
) -> bool {
    const BODY: [u8; 55] = *b"{\"name\":\"ApplicationUpdate\",\"installMajorUpdate\":true}\0";
    let mut headers = Secret([0; ARR_HEADER]);
    let mut address: [u16; URLN] = [0; URLN];
    let mut relative: [u16; 64] = [0; 64];
    let mut request: HttpRequest = zeroed();
    let mut response: HttpResponse = zeroed();
    let mut command: *mut JsonDoc = null_mut();
    let mut command_id: i32 = 0;
    let mut ok: bool = false;
    let Some(prefix) = arr_connection(settings, &mut address, &mut headers, err) else {
        return false;
    };
    'work: {
        if headers.0[0] == 0 {
            return report_error(err, ERR_PROVIDER, "The application's API key is missing.");
        }
        if !endpoint(&mut address, prefix, w!("api/v3/command"), err) {
            break 'work;
        }
        let header_length = wide_len(headers.0.as_ptr());
        str_cat(headers.0.as_mut_ptr(), ARR_HEADER, w!("Content-Type: application/json; charset=utf-8\r\n"));
        request.method = w!("POST");
        request.url = address.as_ptr();
        request.headers = headers.0.as_ptr();
        request.body = BODY.as_ptr();
        request.body_length = size_of::<[u8; 55]>() - 1;
        request.timeout_ms = 30000;
        request.deadline = deadline;
        if !send_request(providers, &raw mut request, &raw mut response, err)
            || !require_success(response.status, err)
        {
            break 'work;
        }
        // The follow-up GETs use only the original API key header.
        headers.0[header_length] = 0;
        command = json_parse_utf8(response.body, response.body_length);
        if command.is_null() || !json_int(json_get((*command).root, w!("id")), &raw mut command_id) {
            report_error(err, ERR_OTHER, "The response was not understood.");
            break 'work;
        }
        // A successful POST only accepts work. The server restart and running version prove completion.
        *out = *update;
        let poll_deadline = deadline.min(GetTickCount64() + 5 * 60_000);
        while GetTickCount64() < poll_deadline {
            if (GetTickCount64() + 5000) >= deadline {
                report_error(err, ERR_TIMEOUT, "The update took too long.");
                break 'work;
            }
            Sleep(5000);
            let mut ignored: Err = zeroed();
            let mut status: *mut JsonDoc = null_mut();
            let mut running: *mut JsonDoc = null_mut();
            let mut comparison: i32 = 0;
            let mut failed: bool = false;
            // While the application restarts, requests fail. Those failures are expected and skipped.
            if (endpoint(&mut address, prefix, w!("api/v3/system/status"), &raw mut ignored)
                && get_json(
                    providers,
                    poll_deadline,
                    address.as_ptr(),
                    headers.0.as_ptr(),
                    &raw mut status,
                    &raw mut ignored,
                ))
                && compare_versions(
                    json_text((*status).root, w!("version")),
                    (&raw const (*update).available_version).cast::<u16>(),
                    &raw mut comparison,
                    &raw mut ignored,
                )
            {
                if comparison >= 0 {
                    (*out).state = STATE_UPDATED;
                    str_copy(
                        (&raw mut (*out).installed_version).cast::<u16>(),
                        VERN,
                        json_text((*status).root, w!("version")),
                    );
                    write_message(
                        (&raw mut (*out).message).cast::<u16>(),
                        MSGN,
                        "Update installed and the running application responded with the new version.",
                    );
                    json_free(status);
                    ok = true;
                    break 'work;
                }
                wide_format(relative.as_mut_ptr(), 64, &[Text(w!("api/v3/command/")), Number(command_id)]);
                if endpoint(&mut address, prefix, relative.as_ptr(), &raw mut ignored)
                    && get_json(
                        providers,
                        poll_deadline,
                        address.as_ptr(),
                        headers.0.as_ptr(),
                        &raw mut running,
                        &raw mut ignored,
                    )
                {
                    failed = str_ieq(json_text((*running).root, w!("status")), w!("failed"));
                }
            }
            json_free(status);
            json_free(running);
            if failed {
                (*out).state = STATE_ERROR;
                write_message(
                    (&raw mut (*out).message).cast::<u16>(),
                    MSGN,
                    "The application's updater failed. Check its System > Logs page for details.",
                );
                ok = true;
                break 'work;
            }
            if ignored.kind == ERR_OTHER {
                *err = ignored;
                break 'work;
            }
        }
        (*out).state = STATE_ERROR;
        write_message((&raw mut (*out).message).cast::<u16>(), MSGN, "The update was requested, but the new running version was not verified within five minutes. It may still be applying. Check the application before retrying.");
        ok = true;
    }
    json_free(command);
    http_response_free(&raw mut response);
    ok
}

#[repr(C)]
#[derive(Clone, Copy)]
struct Installation {
    version: [u16; VERN],
    executable: [u16; PATHN],
    has_tasks: bool,
    selected_tasks: [u16; 1024],
}

#[repr(C)]
#[derive(Clone, Copy)]
struct Pending {
    version: [u16; VERN],
    installer_path: [u16; PATHN],
}

unsafe fn pending_path(id: i32, dst: *mut u16, cap: usize) {
    let mut base: [u16; PATHN] = [0; PATHN];
    let mut folder: [u16; PATHN] = [0; PATHN];
    let mut name: [u16; 64] = [0; 64];
    app_data_directory(base.as_mut_ptr(), PATHN);
    path_join(folder.as_mut_ptr(), PATHN, base.as_ptr(), w!("Pending"));
    wide_format(name.as_mut_ptr(), 64, &[Text(app_key(id)), Text(w!(".json"))]);
    path_join(dst, cap, folder.as_ptr(), name.as_ptr());
}

// Returns 1 with the record, 0 when there is none, -1 when it cannot be trusted.
unsafe fn read_pending(id: i32, out: *mut Pending, err: *mut Err) -> i32 {
    let mut path: [u16; PATHN] = [0; PATHN];
    let mut data: *mut u8 = null_mut();
    let mut length: usize = 0;
    pending_path(id, path.as_mut_ptr(), PATHN);
    let read: i32 = file_read_all(path.as_ptr(), (1024 * 1024) as usize, &raw mut data, &raw mut length);
    if read == FR_MISSING {
        return 0;
    }
    let doc: *mut JsonDoc = if read == FR_OK { json_parse_utf8(data, length) } else { null_mut() };
    release(data);
    let version: *const u16 = if !doc.is_null() { json_string((*doc).root, w!("Version")) } else { w!("") };
    let installer: *const u16 = if !doc.is_null() { json_string((*doc).root, w!("InstallerPath")) } else { w!("") };
    let ok: bool = (*version != 0) && (*installer != 0);
    if ok {
        str_copy((&raw mut (*out).version).cast::<u16>(), VERN, version);
        str_copy((&raw mut (*out).installer_path).cast::<u16>(), PATHN, installer);
    }
    json_free(doc);
    if !ok {
        report_error(
            err,
            ERR_PROVIDER,
            "A previous installer record is invalid. Automatic updates are paused until its state is reviewed.",
        );
        return -1;
    }
    1
}

unsafe fn read_installation_entry(
    root: *mut void,
    view: u32,
    entries: *mut void,
    name: *const u16,
    id: i32,
    out: *mut Installation,
    err: *mut Err,
) -> i32 {
    let mut directory: [u16; PATHN] = [0; PATHN];
    let mut uninstall: [u16; PATHN * 2] = [0; PATHN * 2];
    reg_read_string(entries, name, 0, w!("InstallLocation"), directory.as_mut_ptr(), PATHN);
    str_trim_chars(directory.as_mut_ptr(), w!("\""));
    if id == APP_SABNZBD {
        let mut registered: [u16; PATHN] = [0; PATHN];
        if reg_read_string(root, w!("SOFTWARE\\SABnzbd"), view, null(), registered.as_mut_ptr(), PATHN) {
            str_copy(directory.as_mut_ptr(), PATHN, registered.as_ptr());
        }
    }
    if directory[0] == 0 {
        reg_read_string(entries, name, 0, w!("UninstallString"), uninstall.as_mut_ptr(), PATHN * 2);
        let mut program: *mut u16 = uninstall.as_mut_ptr();
        if uninstall[0] == b'"' as u16 {
            program = program.add(1);
            let closing: *mut u16 = wide_find(program, b'"' as u16);
            if !closing.is_null() {
                *closing = 0;
            }
        }
        if !str_blank(program) && str_iends(program, w!(".exe")) {
            path_dirname(directory.as_mut_ptr(), PATHN, program);
        }
    }
    if (directory[0] == 0) && (id == APP_PLEX) {
        let mut program_files: [u16; PATHN] = [0; PATHN];
        let mut plex: [u16; PATHN] = [0; PATHN];
        let length = GetEnvironmentVariableW(
            if view == KEY_WOW64_64KEY { w!("ProgramW6432") } else { w!("ProgramFiles(x86)") },
            program_files.as_mut_ptr(),
            PATHN as u32,
        );
        if (1..PATHN as u32).contains(&length) {
            path_join(plex.as_mut_ptr(), PATHN, program_files.as_ptr(), w!("Plex"));
            path_join(directory.as_mut_ptr(), PATHN, plex.as_ptr(), w!("Plex Media Server"));
        }
    }
    if !path_is_absolute(directory.as_ptr()) {
        report_error(
            err,
            ERR_PROVIDER,
            "The application's registered installation directory is not an absolute path.",
        );
        return -1;
    }
    reg_read_string(entries, name, 0, w!("DisplayVersion"), (&raw mut (*out).version).cast::<u16>(), VERN);
    path_join(
        (&raw mut (*out).executable).cast::<u16>(),
        PATHN,
        directory.as_ptr(),
        if id == APP_PLEX {
            w!("Plex Media Server.exe")
        } else {
            if id == APP_SABNZBD {
                w!("SABnzbd.exe")
            } else {
                w!("pulsarr-service.exe")
            }
        },
    );
    (*out).has_tasks = reg_read_string(
        entries,
        name,
        0,
        w!("Inno Setup: Selected Tasks"),
        (&raw mut (*out).selected_tasks).cast::<u16>(),
        1024,
    );
    1
}

// Returns 1 with the installation, 0 when the app is not installed, -1 on an unsafe registration.
unsafe fn find_installation(id: i32, out: *mut Installation, err: *mut Err) -> i32 {
    const HIVES: [*mut void; 2] = [HKEY_LOCAL_MACHINE, HKEY_CURRENT_USER];
    const VIEWS: [u32; 2] = [KEY_WOW64_64KEY, KEY_WOW64_32KEY];
    set_bytes(out, 0, size_of::<Installation>());
    for h in 0..2 {
        for v in 0..2 {
            let mut entries: *mut void = null_mut();
            if RegOpenKeyExW(HIVES[h as usize], UNINSTALL_ROOT, 0, KEY_READ | VIEWS[v as usize], &raw mut entries)
                != ERROR_SUCCESS
            {
                continue;
            }
            if id != APP_PLEX {
                let known: *const u16 = if id == APP_SABNZBD { w!("SABnzbd") } else { PULSARR_KEY };
                if reg_key_exists(entries, known, 0) {
                    let found: i32 =
                        read_installation_entry(HIVES[h as usize], VIEWS[v as usize], entries, known, id, out, err);
                    RegCloseKey(entries);
                    return found;
                }
                RegCloseKey(entries);
                continue;
            }
            {
                let mut index: u32 = 0;
                loop {
                    let mut name: [u16; 256] = [0; 256];
                    let mut display: [u16; 512] = [0; 512];
                    let mut size: u32 = 256;
                    let status: i32 = RegEnumKeyExW(
                        entries,
                        index,
                        name.as_mut_ptr(),
                        &raw mut size,
                        null(),
                        null_mut(),
                        null_mut(),
                        null_mut(),
                    ) as i32;
                    if status as u32 == ERROR_NO_MORE_ITEMS {
                        break;
                    }
                    if status as u32 != ERROR_SUCCESS {
                        index += 1;
                        continue;
                    }
                    reg_read_string(entries, name.as_ptr(), 0, w!("DisplayName"), display.as_mut_ptr(), 512);
                    if !(str_istarts(display.as_ptr(), w!("Plex Media Server"))
                        && ((display[17] == 0) || (display[17] == b' ' as u16)))
                    {
                        index += 1;
                        continue;
                    }
                    let found: i32 = read_installation_entry(
                        HIVES[h as usize],
                        VIEWS[v as usize],
                        entries,
                        name.as_ptr(),
                        id,
                        out,
                        err,
                    );
                    RegCloseKey(entries);
                    return found;
                }
            }
            RegCloseKey(entries);
        }
    }
    0
}

unsafe fn validate_download_url(id: i32, text: *const u16, err: *mut Err) -> bool {
    let prefix = match id {
        APP_PLEX => w!("https://downloads.plex.tv/plex-media-server-new/"),
        APP_SABNZBD => w!("https://github.com/sabnzbd/sabnzbd/releases/download/"),
        APP_PULSARR => w!("https://github.com/jamcalli/Pulsarr/releases/download/"),
        _ => return report_error(err, ERR_PROVIDER, "Unsupported Windows installer."),
    };
    match installer_address(text, prefix, w!(".exe")) {
        Some(true) => true,
        Some(false) => report_error(err, ERR_PROVIDER, "The release contained an unsupported installer URL."),
        None => report_error(err, ERR_OTHER, "The release address was not understood."),
    }
}

unsafe fn check_installer(
    providers: *mut Providers,
    deadline: u64,
    id: i32,
    out: *mut UpdateResult,
    err: *mut Err,
) -> bool {
    let install: *mut Installation = xalloc::<Installation>(size_of::<Installation>());
    let pending: *mut Pending = xalloc::<Pending>(size_of::<Pending>());
    let mut feed: *mut JsonDoc = null_mut();
    let mut path: [u16; PATHN] = [0; PATHN];
    // The feed owns these strings until the result is copied.
    let mut version: *const u16;
    let url: *const u16;
    let digest: *const u16;
    let mut installed: Version = zeroed();
    let mut available: Version = zeroed();
    let mut ok: bool = false;
    let found: i32 = find_installation(id, install, err);
    'work: {
        if found < 0 {
            break 'work;
        }
        let has_pending: i32 = read_pending(id, pending, err);
        if has_pending < 0 {
            break 'work;
        }
        if has_pending != 0 {
            let mut program: [u16; PATHN] = [0; PATHN];
            let mut ids: [u32; 1] = [0; 1];
            let mut comparison: i32 = -1;
            str_copy(
                program.as_mut_ptr(),
                PATHN,
                path_filename((&raw const (*pending).installer_path).cast::<u16>()),
            );
            let dot: *mut u16 = wide_find_last(program.as_ptr(), b'.' as u16);
            if !dot.is_null() {
                *dot = 0;
            }
            let still_running = proc_find(program.as_ptr(), ids.as_mut_ptr(), 1) != 0;
            let comparable: bool = (!still_running && (found != 0))
                && version_parse((&raw const (*install).version).cast::<u16>(), &raw mut installed);
            if comparable
                && !compare_versions(
                    (&raw const (*install).version).cast::<u16>(),
                    (&raw const (*pending).version).cast::<u16>(),
                    &raw mut comparison,
                    err,
                )
            {
                break 'work;
            }
            if comparable && (comparison >= 0) {
                pending_path(id, path.as_mut_ptr(), PATHN);
                DeleteFileW(path.as_ptr());
            } else {
                result_message(out, id, STATE_NEEDS_SETUP, if found != 0 { (&raw mut (*install).version).cast::<u16>() } else { w!("") }, (&raw const (*pending).version).cast::<u16>(), "A previous installer is running or its outcome is unverified. Automatic retries are paused to avoid overlapping installations. Check the application and its installer log.");
                ok = true;
                break 'work;
            }
        }
        if found == 0 {
            result_message(out, id, STATE_NOT_INSTALLED, w!(""), w!(""), "No supported native Windows installation was found. Docker and source installations are not changed.");
            ok = true;
            break 'work;
        }
        if !version_parse((&raw const (*install).version).cast::<u16>(), &raw mut installed) {
            {
                result_set(
                    out,
                    id,
                    STATE_NEEDS_SETUP,
                    (&raw const (*install).version).cast(),
                    w!(""),
                    w!("The installed version could not be determined safely."),
                );
                ok = true;
                break 'work;
            };
        }
        if !file_exists((&raw const (*install).executable).cast::<u16>()) {
            {
                result_set(
                    out,
                    id,
                    STATE_NEEDS_SETUP,
                    (&raw const (*install).version).cast(),
                    w!(""),
                    w!("The registered application files were not found. Repair its Windows installation first."),
                );
                ok = true;
                break 'work;
            };
        }
        let bits: i32 = if id == APP_PULSARR {
            1
        } else {
            file_is_64bit_program((&raw const (*install).executable).cast::<u16>())
        };
        if bits < 0 {
            report_error(err, ERR_PROVIDER, "The installed application is not a recognized Windows executable.");
            break 'work;
        }
        if (id == APP_SABNZBD) && (bits == 0) {
            {
                result_message(out, id, STATE_NEEDS_SETUP, (&raw const (*install).version).cast(), w!(""), "SABnzbd's current Windows installer is 64-bit. Migrate this 32-bit installation manually first.");
                ok = true;
                break 'work;
            };
        }
        if id == APP_PULSARR {
            let mut setup: PulsarrSetup = zeroed();
            check_pulsarr_setup(&raw mut setup);
            if !setup.supported {
                {
                    result_set(
                        out,
                        id,
                        STATE_NEEDS_SETUP,
                        (&raw const (*install).version).cast(),
                        w!(""),
                        (&raw const setup.message).cast::<u16>(),
                    );
                    ok = true;
                    break 'work;
                };
            }
        }
        if id == APP_PLEX {
            if !get_json(
                providers,
                deadline,
                w!("https://plex.tv/api/downloads/5.json"),
                null(),
                &raw mut feed,
                err,
            ) {
                break 'work;
            }
            let releases: *const JsonValue =
                json_get(json_get(json_get((*feed).root, w!("computer")), w!("Windows")), w!("releases"));
            if releases.is_null() || ((*releases).kind != JSON_ARRAY) {
                report_error(err, ERR_OTHER, "The response was not understood.");
                break 'work;
            }
            let build: *const u16 = if bits != 0 { w!("windows-x86_64") } else { w!("windows-x86") };
            let mut release: *const JsonValue = null();
            {
                let mut item: *const JsonValue = (*releases).first;
                while !item.is_null() && release.is_null() {
                    if wide_cmp(json_text(item, w!("build")), build) == 0 {
                        release = item;
                    }
                    item = (*item).next;
                }
            }
            if release.is_null() {
                {
                    result_set(
                        out,
                        id,
                        STATE_NEEDS_SETUP,
                        (&raw const (*install).version).cast(),
                        w!(""),
                        w!("Plex has no public Windows release for this installed architecture."),
                    );
                    ok = true;
                    break 'work;
                };
            }
            version = json_string(release, w!("version"));
            url = json_string(release, w!("url"));
            digest = json_string(release, w!("checksum"));
            if !is_hex(digest, 40) {
                report_error(err, ERR_PROVIDER, "The official Plex feed did not provide a valid checksum.");
                break 'work;
            }
        } else {
            let mut expected: [u16; 160] = [0; 160];
            if !get_json(
                providers,
                deadline,
                if id == APP_SABNZBD {
                    w!("https://api.github.com/repos/sabnzbd/sabnzbd/releases/latest")
                } else {
                    w!("https://api.github.com/repos/jamcalli/Pulsarr/releases/latest")
                },
                null(),
                &raw mut feed,
                err,
            ) {
                break 'work;
            }
            let prerelease: *const JsonValue = json_get((*feed).root, w!("prerelease"));
            let draft: *const JsonValue = json_get((*feed).root, w!("draft"));
            let assets: *const JsonValue = json_get((*feed).root, w!("assets"));
            if ((((prerelease.is_null() || draft.is_null())
                || (((*prerelease).kind != JSON_TRUE) && ((*prerelease).kind != JSON_FALSE)))
                || (((*draft).kind != JSON_TRUE) && ((*draft).kind != JSON_FALSE)))
                || assets.is_null())
                || ((*assets).kind != JSON_ARRAY)
            {
                report_error(err, ERR_OTHER, "The response was not understood.");
                break 'work;
            }
            if ((*prerelease).kind == JSON_TRUE) || ((*draft).kind == JSON_TRUE) {
                report_error(err, ERR_PROVIDER, "The release feed did not return a stable published release.");
                break 'work;
            }
            version = json_string((*feed).root, w!("tag_name"));
            while *version == b'v' as u16 {
                version = version.add(1);
            }
            if wide_len_bounded(version, VERN) == VERN {
                report_error(err, ERR_PROVIDER, "The published version is too long.");
                break 'work;
            }
            if id == APP_SABNZBD {
                wide_format(
                    expected.as_mut_ptr(),
                    160,
                    &[Text(w!("SABnzbd-")), Text(version), Text(w!("-win-setup.exe"))],
                );
            } else {
                wide_format(
                    expected.as_mut_ptr(),
                    160,
                    &[Text(w!("pulsarr-v")), Text(version), Text(w!("-windows-x64-setup.exe"))],
                );
            }
            let mut asset: *const JsonValue = null();
            {
                let mut item: *const JsonValue = (*assets).first;
                while !item.is_null() && asset.is_null() {
                    if wide_cmp(json_text(item, w!("name")), expected.as_ptr()) == 0 {
                        asset = item;
                    }
                    item = (*item).next;
                }
            }
            if asset.is_null() {
                report_error(err, ERR_PROVIDER, "The latest stable release has no supported Windows installer.");
                break 'work;
            }
            url = json_string(asset, w!("browser_download_url"));
            let published: *const u16 = json_text(asset, w!("digest"));
            if (wide_cmp_n(published, w!("sha256:"), 7) != 0) || !is_hex(published.add(7), 64) {
                report_error(
                    err,
                    ERR_PROVIDER,
                    "The official release did not provide a SHA-256 digest. Installation was disabled.",
                );
                break 'work;
            }
            digest = published.add(7);
        }
        if wide_len_bounded(url, URLN) == URLN {
            report_error(err, ERR_PROVIDER, "The installer address is too long.");
            break 'work;
        }
        if !validate_download_url(id, url, err) {
            break 'work;
        }
        if (wide_len_bounded(version, VERN) == VERN) || !version_parse(version, &raw mut available) {
            report_error(err, ERR_PROVIDER, "The published version could not be compared safely.");
            break 'work;
        }
        let newer: bool = version_compare(&raw mut available, &raw mut installed) > 0;
        // Plex changed installers at 1.43. Never guess switches for older versions.
        if ((id == APP_PLEX) && newer)
            && ((available.part[0] < 1) || ((available.part[0] == 1) && (available.part[1] < 43)))
        {
            {
                result_message(
                    out,
                    id,
                    STATE_NEEDS_SETUP,
                    (&raw const (*install).version).cast(),
                    version,
                    "This older Plex installer requires a manual upgrade. Current 64-bit releases are supported.",
                );
                ok = true;
                break 'work;
            };
        }
        result_set(
            out,
            id,
            if newer { STATE_UPDATE_AVAILABLE } else { STATE_UP_TO_DATE },
            (&raw const (*install).version).cast::<u16>(),
            version,
            if newer {
                w!("A stable update is available from the official publisher.")
            } else {
                w!("The installed version is current or newer than the public release.")
            },
        );
        str_copy((&raw mut (*out).download_url).cast::<u16>(), URLN, url);
        str_copy((&raw mut (*out).checksum).cast::<u16>(), 80, digest);
        ok = true;
    }
    json_free(feed);
    release(install);
    release(pending);
    ok
}

unsafe fn download(
    providers: *mut Providers,
    id: i32,
    address: *const u16,
    file: *const u16,
    err: *mut Err,
) -> bool {
    if !validate_download_url(id, address, err) {
        return false;
    }
    let current: *mut Url = xmalloc::<Url>(size_of::<Url>());
    let next: *mut Url = xmalloc::<Url>(size_of::<Url>());
    let text: *mut u16 = xalloc::<u16>(size_of::<u16>() * URLN);
    let deadline: u64 = GetTickCount64() + ((10 * 60) * 1000) as u64;
    let mut ok: bool = false;
    let mut finished: bool = false;
    str_copy(text, URLN, address);
    {
        let mut redirects: i32 = 0;
        while (redirects < 6) && !finished {
            let mut request: HttpRequest = zeroed();
            let mut response: HttpResponse = zeroed();
            request.url = text;
            request.timeout_ms = 30000;
            request.save_path = file;
            request.save_create_new = true;
            request.max_bytes = DOWNLOAD_LIMIT;
            request.deadline = deadline;
            let status: i32 = (*providers).send.unwrap_or(http_send)(
                (*providers).send_context,
                &raw mut request,
                &raw mut response,
            );
            finished = true;
            if status == HTTP_E_TOO_LARGE {
                report_error(err, ERR_PROVIDER, "The installer exceeded the download size limit.");
            } else if !http_check(status, err) {
            } else if (response.status >= 300) && (response.status < 400) {
                if response.location[0] == 0 {
                    report_error(err, ERR_PROVIDER, "The download redirect had no destination.");
                } else if ((((!url_parse(text, current)
                    || !url_resolve(current, (&raw const response.location).cast::<u16>(), next))
                    || (wide_cmp((&raw const (*next).scheme).cast::<u16>(), w!("https")) != 0))
                    || ((*next).userinfo[0] != 0))
                    || !((wide_cmp((&raw const (*next).host).cast::<u16>(), w!("downloads.plex.tv")) == 0)
                        || str_iends((&raw const (*next).host).cast::<u16>(), w!(".githubusercontent.com"))))
                    || (url_format(next, text, URLN) == 0)
                {
                    report_error(
                        err,
                        ERR_PROVIDER,
                        "The publisher redirected the download to an unsupported destination.",
                    );
                } else {
                    finished = false;
                }
            } else {
                ok = require_success(response.status, err);
            }

            if status == HTTP_OK {
                http_response_free(&raw mut response);
            }
            redirects += 1;
        }
    }
    if !finished {
        report_error(err, ERR_PROVIDER, "The download exceeded the redirect limit.");
    }
    release(text);
    release(current);
    release(next);
    ok
}

unsafe fn verify_download(id: i32, file: *const u16, expected: *const u16, err: *mut Err) -> bool {
    let mut hash: [u16; 80] = [0; 80];
    let mut signer: [u16; 256] = [0; 256];
    if !file_hash(file, if id == APP_PLEX { HASH_SHA1 } else { HASH_SHA256 }, hash.as_mut_ptr(), 80) {
        return report_error(err, ERR_OTHER, "The download could not be read.");
    }
    if !str_ieq(hash.as_ptr(), expected) {
        return report_error(
            err,
            ERR_PROVIDER,
            "The downloaded installer did not match the official checksum. It was not run.",
        );
    }
    // Plex's feed provides SHA-1 only. Also require a trusted Authenticode chain and Plex publisher.
    if id == APP_PLEX {
        if !file_signature_trusted(file, signer.as_mut_ptr(), 256) {
            return report_error(
                err,
                ERR_PROVIDER,
                "The Plex installer did not pass Windows signature verification. It was not run.",
            );
        }
        if ((wide_cmp(signer.as_ptr(), w!("Plex, Inc.")) != 0) && (wide_cmp(signer.as_ptr(), w!("Plex Inc.")) != 0))
            && (wide_cmp(signer.as_ptr(), w!("Plex Inc")) != 0)
        {
            return report_error(
                err,
                ERR_PROVIDER,
                "The installer signature was not issued to the expected Plex publisher. It was not run.",
            );
        }
    }
    true
}

unsafe fn is_expected_process_running(name: *const u16, executable: *const u16) -> Option<bool> {
    let mut ids: [u32; 64] = [0; 64];
    let mut path: [u16; PATHN] = [0; PATHN];
    let count: i32 = proc_find(name, ids.as_mut_ptr(), 64);
    if !(0..=64).contains(&count) {
        return None;
    }
    let mut found = Some(false);
    {
        let mut i: i32 = 0;
        while (i < count) && (i < 64i32) {
            if !proc_image_path(ids[i as usize], path.as_mut_ptr(), PATHN) {
                found = None;
            } else if str_ieq(path.as_ptr(), executable) {
                return Some(true);
            }
            i += 1;
        }
    }
    found
}

// Finds the one running copy of an app and how it was started, so it can be started the same way afterwards.
// `arguments` (free with LocalFree) is NULL when the app is not running.
unsafe fn get_running_application(
    name: *const u16,
    executable: *const u16,
    arguments: *mut *mut *mut u16,
    count: *mut i32,
    restart_token: *mut *mut void,
    err: *mut Err,
) -> bool {
    let mut ids: [u32; 2] = [0; 2];
    let mut path: [u16; PATHN] = [0; PATHN];
    *arguments = null_mut();
    *count = 0;
    let matches: i32 = proc_find(name, ids.as_mut_ptr(), 2);
    if matches < 0 {
        return report_error(err, ERR_PROVIDER, "Windows could not check which copies are running. Try again.");
    }
    if matches == 0 {
        return true;
    }
    if matches > 1 {
        return report_error(err, ERR_PROVIDER, "Multiple application instances are running. Automatic installation is disabled to preserve their separate settings.");
    }
    if !proc_image_path(ids[0], path.as_mut_ptr(), PATHN) {
        return report_error(err, ERR_OTHER, "The running application could not be inspected.");
    }
    if !str_ieq(path.as_ptr(), executable) {
        return report_error(err, ERR_PROVIDER, "The running application does not match its Windows installation. Close the separate copy before updating.");
    }
    *restart_token = proc_restart_token(ids[0]);
    if (*restart_token).is_null() {
        let error: u32 = GetLastError();
        if error != 0 {
            return report_error_fmt(
                err,
                ERR_PROVIDER,
                &[
                    Text(w!("The app cannot be restarted as a standard user in this Windows session (error ")),
                    Unsigned(error),
                    Text(w!("). Close it before updating.")),
                ],
            );
        }
        return report_error(
            err,
            ERR_PROVIDER,
            "The app cannot be restarted as a standard user in this Windows session. Close it before updating.",
        );
    }
    // Preserve command-line configuration such as SABnzbd's custom data-file argument.
    let mut line: *mut u16 = null_mut();
    if (!proc_command_line(ids[0], &raw mut line) && !proc_wmi_command_line(ids[0], &raw mut line))
        || str_blank(line)
    {
        release(line);
        return report_error(
            err,
            ERR_PROVIDER,
            "The running application's launch options could not be preserved. Close it before updating.",
        );
    }
    let mut total: i32 = 0;
    let split: *mut *mut u16 = proc_split_command_line(line, &raw mut total);
    release(line);
    if split.is_null() {
        return report_error(err, ERR_PROVIDER, "The application's launch options could not be read.");
    }
    for i in 1..total {
        let option: bool = (wide_cmp(*split.add(i as usize), w!("-f")) == 0)
            || (wide_cmp(*split.add(i as usize), w!("--config-file")) == 0);
        if (option && (((i + 1) >= total) || !path_is_absolute(*split.add((i + 1) as usize))))
            || ((wide_cmp_n(*split.add(i as usize), w!("--config-file="), 14) == 0)
                && !path_is_absolute((*split.add(i as usize)).add(14)))
        {
            LocalFree(split.cast::<void>());
            return report_error(err, ERR_PROVIDER, "The application uses a relative configuration path. Close it before updating so its settings are not changed by a restart.");
        }
    }
    *arguments = split;
    *count = total;
    true
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn providers_prune_downloads(data_directory: *const u16) {
    let mut folder: [u16; PATHN] = [0; PATHN];
    let mut pattern: [u16; 80] = [0; 80];
    path_join(folder.as_mut_ptr(), PATHN, data_directory, w!("Downloads"));
    // An installer is deleted as soon as it finishes. One that was left behind (the updater closed during an
    // install, or the installer was still running) goes once it is a day old.
    files_prune(folder.as_ptr(), w!("*.exe"), 0, 24);
    for id in 0..APP_COUNT {
        wide_format(pattern.as_mut_ptr(), 80, &[Text(app_key(id)), Text(w!("-*.log"))]);
        files_prune(folder.as_ptr(), pattern.as_ptr(), INSTALLER_LOGS_KEPT, 0);
    }
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn providers_install_ready(
    providers: *mut Providers,
    settings: *const ProgramSettings,
    out: *mut UpdateResult,
) -> bool {
    if !(*settings).wait_while_in_use {
        return true;
    }
    let mut usage: UsageResult = UsageResult { state: USAGE_UNKNOWN, message: [0; MSGN] };
    if provider_check_usage(providers.cast::<void>(), settings, GetTickCount64() + 30000, &raw mut usage) != CALL_OK
    {
        usage.state = USAGE_UNKNOWN;
        write_message(
            (&raw mut usage.message).cast::<u16>(),
            MSGN,
            "The final activity check did not finish in time.",
        );
    }
    if usage.state == USAGE_IDLE {
        return true;
    }
    (*out).state = if usage.state == USAGE_IN_USE { STATE_UPDATE_AVAILABLE } else { STATE_ERROR };
    wide_format(
        (&raw mut (*out).message).cast::<u16>(),
        MSGN,
        &[Text(w!("Update waiting: ")), Text((&raw const usage.message).cast::<u16>())],
    );
    false
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn providers_finish_service(
    name: *const u16,
    restore: bool,
    installer_running: bool,
    has_result: bool,
    out: *mut UpdateResult,
    err: *const Err,
    ensure_running: Option<unsafe extern "system" fn(*const u16) -> bool>,
) -> bool {
    if !restore || installer_running || ensure_running.is_some_and(|ensure| ensure(name)) {
        return has_result;
    }
    let mut reason: [u16; MSGN] = [0; MSGN];
    str_copy(
        reason.as_mut_ptr(),
        MSGN,
        if !has_result {
            failure_message(err)
        } else {
            if (*out).state == STATE_UPDATED {
                w!("The new version was verified.")
            } else {
                (&raw mut (*out).message).cast::<u16>()
            }
        },
    );
    (*out).state = STATE_ERROR;
    wide_format(
        (&raw mut (*out).message).cast::<u16>(),
        MSGN,
        &[
            Text(w!("The ")),
            Text(name),
            Text(w!(" service could not be restarted. Check Windows Services. ")),
            Text(reason.as_ptr()),
        ],
    );
    true
}

unsafe fn install_windows(
    providers: *mut Providers,
    settings: *const ProgramSettings,
    update: *const UpdateResult,
    out: *mut UpdateResult,
    lock: *mut void,
    err: *mut Err,
) -> bool {
    let id: i32 = (*settings).id;
    let mut restart_token: *mut void = null_mut();
    let install: *mut Installation = xalloc::<Installation>(size_of::<Installation>());
    let after: *mut Installation = xalloc::<Installation>(size_of::<Installation>());
    let mut running: *mut *mut u16 = null_mut();
    let mut running_count: i32 = 0;
    let mut file: [u16; PATHN] = [0; PATHN];
    let mut pending: [u16; PATHN] = [0; PATHN];
    let mut folder: [u16; PATHN] = [0; PATHN];
    let mut base: [u16; PATHN] = [0; PATHN];
    let mut name: [u16; 80] = [0; 80];
    let mut guid: [u16; 40] = [0; 40];
    let mut log_argument: [u16; PATHN + 16] = [0; PATHN + 16];
    let mut tasks_argument: [u16; 1100] = [0; 1100];
    let mut arguments: [*const u16; 8] = [null(); 8];
    let mut argument_count: i32;
    let mut ok: bool = false;
    let mut stopped_service: bool = false;
    let mut installer_running: bool = false;
    let mut downloaded = false;
    let mut service_name: *const u16 = w!("");
    *out = *update;
    let mut found: i32 = find_installation(id, install, err);
    'work: {
        if found < 0 {
            break 'work;
        }
        if found == 0 {
            report_error(err, ERR_PROVIDER, "The Windows installation was removed before updating.");
            break 'work;
        }
        app_data_directory(base.as_mut_ptr(), PATHN);
        path_join(folder.as_mut_ptr(), PATHN, base.as_ptr(), w!("Downloads"));
        if !dir_create(folder.as_ptr()) {
            report_error(err, ERR_ACCESS, "The download folder could not be created.");
            break 'work;
        }
        new_guid_text(guid.as_mut_ptr(), 40);
        wide_format(
            name.as_mut_ptr(),
            80,
            &[Text(app_key(id)), Text(w!("-")), Text(guid.as_ptr()), Text(w!(".exe"))],
        );
        path_join(file.as_mut_ptr(), PATHN, folder.as_ptr(), name.as_ptr());
        if file[0] == 0 {
            report_error(err, ERR_PROVIDER, "The installer path is too long.");
            break 'work;
        }
        downloaded = download(providers, id, (*update).download_url.as_ptr(), file.as_ptr(), err);
        if !downloaded {
            break 'work;
        }
        // Keep the same file read-only from verification through installer launch.
        let Ok(_installer) = InputFile::lock_installer(file.as_ptr()) else {
            report_error(err, ERR_PROVIDER, "Windows could not open the downloaded installer for verification.");
            break 'work;
        };
        if !verify_download(id, file.as_ptr(), (*update).checksum.as_ptr(), err) {
            break 'work;
        }
        // Downloads can take minutes. Capture the current launch options and service state after verification.
        service_name = if id == APP_SABNZBD {
            w!("SABnzbd")
        } else {
            if id == APP_PULSARR {
                w!("pulsarr")
            } else {
                w!("")
            }
        };
        let service_was_running = if *service_name == 0 {
            false
        } else {
            match service_state(service_name) {
                Ok(SERVICE_RUNNING) => true,
                Ok(SERVICE_STOPPED) => false,
                Err(ERROR_SERVICE_DOES_NOT_EXIST) if id == APP_SABNZBD => false,
                _ => {
                    report_error(err, ERR_PROVIDER, "The service is changing state or cannot be checked. Try again when it is running or stopped.");
                    break 'work;
                }
            }
        };
        let process_name: *const u16 = if id == APP_PLEX { w!("Plex Media Server") } else { w!("SABnzbd") };
        if ((id != APP_PULSARR) && !service_was_running)
            && !get_running_application(
                process_name,
                (&raw const (*install).executable).cast::<u16>(),
                &raw mut running,
                &raw mut running_count,
                &raw mut restart_token,
                err,
            )
        {
            break 'work;
        }
        if service_was_running && (id == APP_SABNZBD) {
            let mut ids: [u32; 2] = [0; 2];
            let matches = proc_find(process_name, ids.as_mut_ptr(), 2);
            if matches < 0 {
                report_error(err, ERR_PROVIDER, "Windows could not check which copies are running. Try again.");
                break 'work;
            }
            if matches > 1 {
                report_error(err, ERR_PROVIDER, "Multiple SABnzbd instances are running. Automatic installation is disabled to preserve their separate settings.");
                break 'work;
            }
        }
        if id == APP_SABNZBD {
            // NSIS treats the last /D argument specially. Quote handling belongs to its parser,
            // so let the official installer recover its registered existing directory instead.
            arguments[0] = w!("/S");
            argument_count = 1;
        } else {
            let mut log = [0; PATHN];
            path_change_extension(log.as_mut_ptr(), PATHN, file.as_ptr(), w!(".log"));
            wide_format(log_argument.as_mut_ptr(), PATHN + 16, &[Text(w!("/LOG=")), Text(log.as_ptr())]);
            arguments[..6].copy_from_slice(&[
                w!("/VERYSILENT"),
                w!("/SUPPRESSMSGBOXES"),
                w!("/SP-"),
                w!("/NORESTART"),
                w!("/RESTARTEXITCODE=3010"),
                log_argument.as_ptr(),
            ]);
            argument_count = 6;
            if id == APP_PULSARR {
                // Preserve the existing service and firewall choices on unattended upgrades.
                arguments[6] = w!("/COMPONENTS=main,service");
                if !(*install).has_tasks {
                    report_error(err, ERR_PROVIDER, "Pulsarr's saved installation options could not be read. Run its current installer once interactively before enabling automatic updates.");
                    break 'work;
                }
                let mut list: [u16; 1024] = [0; 1024];
                let mut context: *mut u16 = null_mut();
                let mut start_listed: bool = false;
                str_copy(list.as_mut_ptr(), 1024, (&raw const (*install).selected_tasks).cast::<u16>());
                str_copy(tasks_argument.as_mut_ptr(), 1100, w!("/TASKS="));
                {
                    let mut task: *mut u16 = wide_token(list.as_mut_ptr(), w!(","), &raw mut context);
                    while !task.is_null() {
                        str_trim(task);
                        let is_start: bool = str_ieq(task, w!("startafterinstall"));
                        // Start Pulsarr afterwards only if it was running before.
                        if (*task == 0) || (is_start && (start_listed || !service_was_running)) {
                            task = wide_token(null_mut(), w!(","), &raw mut context);
                            continue;
                        }
                        if is_start {
                            start_listed = true;
                        }
                        if tasks_argument[7] != 0 {
                            str_cat(tasks_argument.as_mut_ptr(), 1100, w!(","));
                        }
                        str_cat(tasks_argument.as_mut_ptr(), 1100, task);
                        task = wide_token(null_mut(), w!(","), &raw mut context);
                    }
                }
                if service_was_running && !start_listed {
                    if tasks_argument[7] != 0 {
                        str_cat(tasks_argument.as_mut_ptr(), 1100, w!(","));
                    }
                    str_cat(tasks_argument.as_mut_ptr(), 1100, w!("startafterinstall"));
                }
                arguments[7] = tasks_argument.as_ptr();
                argument_count = 8;
            }
        }
        if !providers_install_ready(providers, settings, out) {
            ok = true;
            break 'work;
        }
        if (id == APP_PULSARR) && service_was_running {
            // Pulsarr's installer gives up with error 5 when its service is still shutting down,
            // so stop the service and wait until Windows reports it stopped before running Setup.
            let stop_error: u32 = service_stop(service_name);
            if stop_error != 0 {
                report_error_fmt(
                    err,
                    ERR_PROVIDER,
                    &[
                        Text(w!("The application's Windows service could not be stopped for the update (error ")),
                        Unsigned(stop_error),
                        Text(w!("). Nothing was installed.")),
                    ],
                );
                break 'work;
            }
            stopped_service = true;
            if !service_wait_state(service_name, SERVICE_STOPPED, 60000, 250) {
                report_error(err, ERR_PROVIDER, "The application's Windows service did not finish stopping within a minute. Nothing was installed.");
                break 'work;
            }
        }
        // Once an installer starts it must finish even if the window closes.
        // A timeout reports uncertainty and deliberately does not kill a live installer.
        {
            let mut record: StrBuf = zeroed();
            let mut length: usize = 0;
            pending_path(id, pending.as_mut_ptr(), PATHN);
            path_dirname(folder.as_mut_ptr(), PATHN, pending.as_ptr());
            sb_init(&raw mut record);
            sb_append(&raw mut record, w!("{\"Version\":"));
            json_write_string(&raw mut record, (&raw const (*update).available_version).cast::<u16>());
            sb_append(&raw mut record, w!(",\"InstallerPath\":"));
            json_write_string(&raw mut record, file.as_ptr());
            sb_append(&raw mut record, w!("}"));
            let utf8: *mut u8 = wide_to_utf8(record.p, &raw mut length);
            let written: bool =
                dir_create(folder.as_ptr()) && file_write_all(pending.as_ptr(), utf8.cast::<void>(), length);
            release(utf8);
            sb_free(&raw mut record);
            if !written {
                report_error(err, ERR_ACCESS, "The installer record could not be written.");
                break 'work;
            }
        }
        let mut exit_code: u32 = 0;
        installer_running = true;
        let status: i32 = proc_install(
            lock,
            file.as_ptr(),
            arguments.as_mut_ptr(),
            argument_count,
            null(),
            ((15 * 60) * 1000) as u32,
            &raw mut exit_code,
        );
        // SABnzbd's setup stops the service itself.
        if ((id == APP_SABNZBD) && service_was_running) && (status != PROC_START_FAILED) {
            stopped_service = true;
        }
        if status == PROC_TIMED_OUT {
            // The record stays in place across restarts until the new version is verified.
            report_error(
                err,
                ERR_PROVIDER,
                "The installer is still running after fifteen minutes. Other installs will wait for it to finish.",
            );
            break 'work;
        }
        installer_running = false;
        // A completed installer can be retried after a reported error, and one that never started changed nothing.
        DeleteFileW(pending.as_ptr());
        if status != PROC_OK {
            report_error(err, ERR_OTHER, "Windows could not start the installer.");
            break 'work;
        }
        if (exit_code != 0) && (exit_code != 3010) {
            report_error_fmt(
                err,
                ERR_PROVIDER,
                &[
                    Text(w!("The official installer returned error ")),
                    Unsigned(exit_code),
                    Text(w!(". Check the application's installation log.")),
                ],
            );
            break 'work;
        }
        let mut comparison: i32 = -1;
        found = find_installation(id, after, err);
        if found < 0 {
            break 'work;
        }
        if (found != 0)
            && !compare_versions(
                (&raw const (*after).version).cast::<u16>(),
                (&raw const (*update).available_version).cast::<u16>(),
                &raw mut comparison,
                err,
            )
        {
            break 'work;
        }
        if (found == 0) || (comparison < 0) {
            {
                finish_setup(out,STATE_ERROR,null(),w!("The installer finished, but Windows did not report the expected new version. Check the application before retrying."));
                ok = true;
                break 'work;
            };
        }
        if exit_code == 3010 {
            {
                finish_setup(out,STATE_RESTART_REQUIRED,(&raw const (*after).version).cast::<u16>(),w!("The new version is installed. Windows reports that a restart is required; no restart was performed."));
                ok = true;
                break 'work;
            };
        }
        if !running.is_null()
            && is_expected_process_running(process_name, (*after).executable.as_ptr()) == Some(false)
        {
            let mut directory: [u16; PATHN] = [0; PATHN];
            let mut detail: [u16; 256] = [0; 256];
            path_dirname(directory.as_mut_ptr(), PATHN, (&raw const (*after).executable).cast::<u16>());
            if !proc_restart(
                restart_token,
                (&raw const (*after).executable).cast::<u16>(),
                running.add(1).cast::<*const u16>(),
                running_count - 1,
                directory.as_ptr(),
                detail.as_mut_ptr(),
                256,
            ) {
                let mut message: [u16; MSGN] = [0; MSGN];
                if detail[0] != 0 {
                    wide_format(
                        message.as_mut_ptr(),
                        MSGN,
                        &[
                            Text(w!(
                                "Update installed. Windows could not restart the app with standard permissions ("
                            )),
                            Text(detail.as_ptr()),
                            Text(w!("). Open it manually.")),
                        ],
                    );
                } else {
                    write_message(message.as_mut_ptr(), MSGN, "Update installed. Windows could not restart the app with standard permissions. Open it manually.");
                }
                {
                    finish_setup(out, STATE_ERROR, (&raw const (*after).version).cast::<u16>(), message.as_ptr());
                    ok = true;
                    break 'work;
                };
            }
        }
        if !running.is_null() {
            // Give the restarted app a few seconds to appear (for example via the task fallback) and stay running.
            let mut appeared: bool = false;
            {
                let mut attempt: i32 = 0;
                while (attempt < 10) && !appeared {
                    appeared =
                        is_expected_process_running(process_name, (*after).executable.as_ptr()) == Some(true);
                    if !appeared {
                        Sleep(500);
                    }
                    attempt += 1;
                }
            }
            if appeared {
                Sleep(3000);
            }
            if !appeared || is_expected_process_running(process_name, (*after).executable.as_ptr()) != Some(true) {
                {
                    finish_setup(out,STATE_ERROR,(&raw const (*after).version).cast::<u16>(),w!("The new version installed, but the previously running application did not stay running."));
                    ok = true;
                    break 'work;
                };
            }
        }
        {
            finish_setup(out,STATE_UPDATED,(&raw const (*after).version).cast::<u16>(),w!("The new installed version was verified. Previously running applications or services were restored."));
            ok = true;
            break 'work;
        };
    }
    // FINISH can report a verification error even when ok is true. Recovery depends on service ownership only.
    ok = providers_finish_service(
        service_name,
        stopped_service,
        installer_running,
        ok,
        out,
        err,
        Some(service_ensure_running),
    );
    // Remove this invocation's downloaded installer, and all but the newest few installation logs.
    if downloaded && !installer_running {
        DeleteFileW(file.as_ptr());
    }
    app_data_directory(base.as_mut_ptr(), PATHN);
    providers_prune_downloads(base.as_ptr());
    if !running.is_null() {
        LocalFree(running.cast::<void>());
    }
    if !restart_token.is_null() {
        CloseHandle(restart_token);
    }
    release(install);
    release(after);
    ok
}

unsafe fn in_list(text: *const u16, list: &[*const u16]) -> bool {
    list.iter().any(|&item| str_ieq(text, item))
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn count_plex_sessions(root: *const JsonValue, count: *mut i32) -> bool {
    let container: *const JsonValue = json_get(root, w!("MediaContainer"));
    if container.is_null() || ((*container).kind != JSON_OBJECT) {
        return false;
    }
    let items: *const JsonValue = json_get(container, w!("Metadata"));
    if !items.is_null() && ((*items).kind != JSON_ARRAY) {
        return false;
    }
    let size: *const JsonValue = json_get(container, w!("size"));
    if size.is_null() && items.is_null() {
        return false;
    }
    if !size.is_null() && (!json_int(size, count) || (*count < 0)) {
        return false;
    }
    if !items.is_null() && (size.is_null() || ((*items).count > *count)) {
        *count = (*items).count;
    }
    true
}

unsafe fn check_plex_usage(providers: *mut Providers, deadline: u64, out: *mut UsageResult, err: *mut Err) -> bool {
    let mut address: [u16; 256] = [0; 256];
    let mut token: [u16; 512] = [0; 512];
    let mut headers: [u16; 640] = wide_array(w!("Accept: application/json\r\n"));
    let mut line: [u16; 560] = [0; 560];
    let mut request: HttpRequest = zeroed();
    let mut response: HttpResponse = zeroed();
    let mut ok: bool = false;
    wide_format(
        address.as_mut_ptr(),
        256,
        &[Text((&raw const (*providers).plex_address).cast::<u16>()), Text(w!("status/sessions"))],
    );
    'work: {
        // Plex keeps its server token in the registry of the Windows account it runs under.
        if reg_read_string(
            HKEY_CURRENT_USER,
            w!("Software\\Plex, Inc.\\Plex Media Server"),
            0,
            w!("PlexOnlineToken"),
            token.as_mut_ptr(),
            512,
        ) && (token[0] != 0)
        {
            if !header_line(&mut line, b"X-Plex-Token", terminated(&token), err) {
                break 'work;
            }
            str_cat(headers.as_mut_ptr(), 640, line.as_ptr());
        }
        request.url = address.as_ptr();
        request.headers = headers.as_ptr();
        request.timeout_ms = 30000;
        request.deadline = deadline;
        if !send_request(providers, &raw mut request, &raw mut response, err) {
            break 'work;
        }
        let mut streams: i32 = 0;
        if (response.status == 401) || (response.status == 403) {
            ok = report_error(err, ERR_PROVIDER, "Plex did not allow the check. Make sure Plex Media Server is signed in on this PC under the same Windows account.");
        } else {
            ok = require_success(response.status, err);
        }
        if ok {
            let body: *mut JsonDoc = json_parse_utf8(response.body, response.body_length);
            if body.is_null() {
                ok = report_error(err, ERR_OTHER, "The response was not understood.");
            } else if !count_plex_sessions((*body).root, &raw mut streams) {
                ok = report_error(err, ERR_PROVIDER, "Plex returned an unexpected response.");
            }

            json_free(body);
        }
        http_response_free(&raw mut response);
        if ok {
            if streams == 1 {
                usage_set(out, USAGE_IN_USE, "Plex is streaming 1 item.");
            } else if streams > 0 {
                usage_set_fmt(
                    out,
                    USAGE_IN_USE,
                    &[Text(w!("Plex is streaming ")), Number(streams), Text(w!(" items."))],
                );
            } else {
                usage_set(out, USAGE_IDLE, "Plex has no active streams.");
            }
        }
    }
    erase(token.as_mut_ptr(), size_of::<[u16; 512]>());
    erase(line.as_mut_ptr(), size_of::<[u16; 560]>());
    erase(headers.as_mut_ptr(), size_of::<[u16; 640]>());
    ok
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn read_sabnzbd_config(ini: *const u16, out: *mut SabnzbdConfig) {
    // sabnzbd.ini is a ConfigObj file. Read the top-level [misc] section only, scanning in place.
    const NAMES: [*const u16; 6] =
        [w!("host"), w!("enable_https"), w!("https_port"), w!("port"), w!("url_base"), w!("api_key")];
    let mut values: [[u16; KEYN]; 6] = zeroed();
    let mut line: [u16; KEYN + 128] = [0; KEYN + 128];
    let mut in_misc: bool = false;
    let mut has_base = false;
    set_bytes(values.as_mut_ptr(), 0, size_of::<[[u16; KEYN]; 6]>());
    {
        let mut p = ini.add(usize::from(*ini == 0xfeff));
        while *p != 0 {
            let eol: *const u16 = wide_find(p, b'\n' as u16);
            let mut end: *const u16 = if !eol.is_null() { eol } else { p.add(wide_len(p)) };
            let mut start: *const u16 = p;
            p = if !eol.is_null() { eol.add(1) } else { end };
            while (start < end) && is_space(*start) {
                start = start.add(1);
            }
            while (end > start) && is_space(*end.offset(-1)) {
                end = end.sub(1);
            }
            if (start == end) || (*start == b'#' as u16) {
                continue;
            }
            if *start == b'[' as u16 {
                let len: usize = end.offset_from(start) as usize;
                in_misc = (len == 6) && (CompareStringOrdinal(start, 6, w!("[misc]"), 6, TRUE) == CSTR_EQUAL);
                continue;
            }
            if !in_misc {
                continue;
            }
            let mut len: usize = end.offset_from(start) as usize;
            if len >= KEYN + 128 {
                len = KEYN + 128 - 1;
            }
            copy_bytes(line.as_mut_ptr(), start, len * size_of::<u16>());
            line[len] = 0;
            let equals: *mut u16 = wide_find(line.as_ptr(), b'=' as u16);
            if equals.is_null() || (equals == line.as_mut_ptr()) {
                continue;
            }
            *equals = 0;
            str_trim(line.as_mut_ptr());
            str_trim(equals.add(1));
            str_trim_chars(equals.add(1), w!("\""));
            for i in 0..6 {
                if str_ieq(line.as_ptr(), NAMES[i]) {
                    has_base |= i == 4;
                    str_copy((&raw mut values[i]).cast::<u16>(), KEYN, equals.add(1));
                    break;
                }
            }
        }
    }
    erase(line.as_mut_ptr(), size_of::<[u16; KEYN + 128]>());
    set_bytes(out, 0, size_of::<SabnzbdConfig>());
    str_copy(
        (&raw mut (*out).host).cast::<u16>(),
        256,
        if values[0][0] != 0 { (&raw mut values[0]).cast::<u16>() } else { w!("127.0.0.1") },
    );
    if (((wide_cmp((&raw const (*out).host).cast::<u16>(), w!("0.0.0.0")) == 0)
        || (wide_cmp((&raw const (*out).host).cast::<u16>(), w!("::")) == 0))
        || (wide_cmp((&raw const (*out).host).cast::<u16>(), w!("[::]")) == 0))
        || (wide_cmp((&raw const (*out).host).cast::<u16>(), w!("localhost")) == 0)
    {
        str_copy((&raw mut (*out).host).cast::<u16>(), 256, w!("127.0.0.1"));
    }
    // With HTTPS on and no separate HTTPS port, the main port serves HTTPS only.
    (*out).https = (wide_cmp((&raw const values[1]).cast::<u16>(), w!("1")) == 0) && (values[2][0] == 0);
    (*out).port = 0;
    let mut p: *const u16 = (&raw const values[3]).cast::<u16>();
    while is_digit(*p) && ((*out).port <= 65535) {
        (*out).port = ((*out).port * 10) + ((*p) as i32 - b'0' as i32);
        p = p.add(1);
    }
    if (((*p != 0) || (values[3][0] == 0)) || ((*out).port < 1)) || ((*out).port > 65535) {
        (*out).port = 8080;
    }
    let mut base: [u16; 256] = [0; 256];
    str_copy(base.as_mut_ptr(), 256, if has_base { values[4].as_ptr() } else { w!("/sabnzbd") });
    str_trim_chars(base.as_mut_ptr(), w!("/"));
    wide_format((&raw mut (*out).url_base).cast::<u16>(), 256, &[Text(w!("/")), Text(base.as_ptr())]);
    str_copy((&raw mut (*out).api_key).cast::<u16>(), KEYN, (&raw const values[5]).cast::<u16>());
    erase(values.as_mut_ptr(), size_of::<[[u16; KEYN]; 6]>());
}

unsafe fn sabnzbd_api(config: *const SabnzbdConfig, mode: *const u16, dst: *mut u16, cap: usize) {
    let mut base: [u16; 256] = [0; 256];
    let mut key: [u16; KEYN * 3] = [0; KEYN * 3];
    str_copy(base.as_mut_ptr(), 256, (&raw const (*config).url_base).cast::<u16>());
    let mut length: usize = wide_len(base.as_ptr());
    while (length != 0) && (base[length - 1] == b'/' as u16) {
        base[{
            length -= 1;
            length
        }] = 0;
    }
    url_escape_data((&raw const (*config).api_key).cast::<u16>(), key.as_mut_ptr(), KEYN * 3);
    let bare_ipv6: bool = !wide_find((&raw const (*config).host).cast::<u16>(), b':' as u16).is_null()
        && ((*config).host[0] != b'[' as u16);
    wide_format(
        dst,
        cap,
        &[
            Text(if (*config).https { w!("https") } else { w!("http") }),
            Text(w!("://")),
            Text(if bare_ipv6 { w!("[") } else { w!("") }),
            Text((&raw const (*config).host).cast::<u16>()),
            Text(if bare_ipv6 { w!("]") } else { w!("") }),
            Text(w!(":")),
            Number((*config).port),
            Text(base.as_ptr()),
            Text(w!("/api?mode=")),
            Text(mode),
            Text(w!("&output=json&limit=20&apikey=")),
            Text(key.as_ptr()),
        ],
    );
}

// A service with an explicit but unusable path must not check another profile.
unsafe fn service_config_argument(command: *const u16, dst: *mut u16, cap: usize) -> bool {
    let mut count = 0;
    let arguments = proc_split_command_line(command, &raw mut count);
    *dst = 0;
    if arguments.is_null() {
        return true;
    }
    let args = core::slice::from_raw_parts(arguments, count as usize);
    let mut specified = false;
    for (i, &arg) in args.iter().enumerate().skip(1) {
        let path = if wide_cmp(arg, w!("-f")) == 0 || wide_cmp(arg, w!("--config-file")) == 0 {
            args.get(i + 1).copied().unwrap_or(null_mut())
        } else if wide_cmp_n(arg, w!("--config-file="), 14) == 0 {
            arg.add(14)
        } else {
            continue;
        };
        specified = true;
        if path_is_absolute(path) && wide_len_bounded(path, cap) < cap {
            str_copy(dst, cap, path);
        }
        break;
    }
    LocalFree(arguments.cast());
    specified
}

unsafe fn find_sabnzbd_config(dst: *mut u16, cap: usize) {
    // A SABnzbd Windows service is started with "-f <path to sabnzbd.ini>".
    let mut parameters: [u16; PATHN * 2] = [0; PATHN * 2];
    let mut command: [u16; PATHN * 2 + 16] = [0; PATHN * 2 + 16];
    let mut base: [u16; PATHN] = [0; PATHN];
    let mut folder: [u16; PATHN] = [0; PATHN];
    if reg_read_string(
        HKEY_LOCAL_MACHINE,
        w!("SYSTEM\\CurrentControlSet\\Services\\SABnzbd\\Parameters"),
        0,
        w!("AppParameters"),
        parameters.as_mut_ptr(),
        PATHN * 2,
    ) && !str_blank(parameters.as_ptr())
    {
        wide_format(command.as_mut_ptr(), PATHN * 2 + 16, &[Text(w!("sabnzbd ")), Text(parameters.as_ptr())]);
        if service_config_argument(command.as_ptr(), dst, cap) {
            return;
        }
    }
    folder_local_app_data(base.as_mut_ptr(), PATHN);
    path_join(folder.as_mut_ptr(), PATHN, base.as_ptr(), w!("sabnzbd"));
    path_join(dst, cap, folder.as_ptr(), w!("sabnzbd.ini"));
}

unsafe fn check_sabnzbd_usage(
    providers: *mut Providers,
    deadline: u64,
    out: *mut UsageResult,
    err: *mut Err,
) -> bool {
    const BUSY_HISTORY: [*const u16; 8] = [
        w!("Queued"),
        w!("QuickCheck"),
        w!("Verifying"),
        w!("Repairing"),
        w!("Fetching"),
        w!("Extracting"),
        w!("Moving"),
        w!("Running"),
    ];
    let mut path: [u16; PATHN] = [0; PATHN];
    let mut address: [u16; URLN] = [0; URLN];
    let mut data: *mut u8 = null_mut();
    let mut length: usize = 0;
    if !(*providers).sabnzbd_config_override.is_null() {
        str_copy(path.as_mut_ptr(), PATHN, (*providers).sabnzbd_config_override);
    } else {
        find_sabnzbd_config(path.as_mut_ptr(), PATHN);
    }
    if path[0] == 0 {
        return report_error(err, ERR_PROVIDER, "SABnzbd's settings path is missing, relative, or too long.");
    }
    let read: i32 = file_read_all(path.as_ptr(), ((16 * 1024) * 1024) as usize, &raw mut data, &raw mut length);
    if read == FR_MISSING {
        return report_error(err, ERR_PROVIDER, "SABnzbd's settings file (sabnzbd.ini) was not found.");
    }
    if read != FR_OK {
        return report_error(err, ERR_OTHER, "SABnzbd's settings file could not be read.");
    }
    let config: *mut SabnzbdConfig = xalloc::<SabnzbdConfig>(size_of::<SabnzbdConfig>());
    let ini: *mut u16 = utf8_to_wide(data, length as i32);
    let mut queue: *mut JsonDoc = null_mut();
    let mut history: *mut JsonDoc = null_mut();
    let mut ok: bool = false;
    erase(data, length);
    release(data);
    read_sabnzbd_config(ini, config);
    erase(ini, wide_len(ini) * size_of::<u16>());
    release(ini);
    'work: {
        if (*config).api_key[0] == 0 {
            report_error(err, ERR_PROVIDER, "SABnzbd's settings file has no API key.");
            break 'work;
        }
        sabnzbd_api(config, w!("queue"), address.as_mut_ptr(), URLN);
        if !get_json(providers, deadline, address.as_ptr(), null(), &raw mut queue, err) {
            break 'work;
        }
        let q: *const JsonValue = json_get((*queue).root, w!("queue"));
        if q.is_null() || ((*q).kind != JSON_OBJECT) {
            report_error(err, ERR_OTHER, "The response was not understood.");
            break 'work;
        }
        // Older servers omit the total. A malformed total is not an empty queue.
        let total = json_get(q, w!("noofslots_total"));
        let page = json_get(q, w!("noofslots"));
        let mut slots = 0;
        let mut visible = 0;
        if !json_int(if total.is_null() { page } else { total }, &raw mut slots)
            || slots < 0
            || (!page.is_null() && (!json_int(page, &raw mut visible) || !(0..=slots).contains(&visible)))
        {
            report_error(err, ERR_PROVIDER, "SABnzbd did not report a valid queue size.");
            break 'work;
        }
        if !json_is_true(q, w!("paused")) && (slots > 0) {
            if slots == 1 {
                usage_set(out, USAGE_IN_USE, "SABnzbd is downloading 1 item.");
            } else {
                usage_set_fmt(
                    out,
                    USAGE_IN_USE,
                    &[Text(w!("SABnzbd is downloading ")), Number(slots), Text(w!(" items."))],
                );
            }
            ok = true;
            break 'work;
        }
        sabnzbd_api(config, w!("history"), address.as_mut_ptr(), URLN);
        if !get_json(providers, deadline, address.as_ptr(), null(), &raw mut history, err) {
            break 'work;
        }
        let h: *const JsonValue = json_get((*history).root, w!("history"));
        if h.is_null() || ((*h).kind != JSON_OBJECT) {
            report_error(err, ERR_OTHER, "The response was not understood.");
            break 'work;
        }
        let items: *const JsonValue = json_get(h, w!("slots"));
        if items.is_null() || ((*items).kind != JSON_ARRAY) {
            report_error(err, ERR_PROVIDER, "SABnzbd did not return its history list.");
            break 'work;
        }
        let mut processing: i32 = 0;
        {
            let mut item: *const JsonValue = (*items).first;
            while !item.is_null() {
                let status: *const u16 = json_string(item, w!("status"));
                if str_blank(status) {
                    report_error(err, ERR_PROVIDER, "SABnzbd returned an incomplete history entry.");
                    break 'work;
                }
                if in_list(status, &BUSY_HISTORY) {
                    processing += 1;
                }
                item = (*item).next;
            }
        }
        if processing > 0 {
            usage_set(out, USAGE_IN_USE, "SABnzbd is checking or unpacking a finished download.");
        } else {
            usage_set(out, USAGE_IDLE, "SABnzbd has no active downloads.");
        }
        ok = true;
    }
    json_free(queue);
    json_free(history);
    erase(config, size_of::<SabnzbdConfig>());
    erase(address.as_mut_ptr(), size_of::<[u16; URLN]>());
    release(config);
    ok
}

unsafe fn check_arr_usage(
    providers: *mut Providers,
    deadline: u64,
    settings: *const ProgramSettings,
    out: *mut UsageResult,
    err: *mut Err,
) -> bool {
    // Frequent, short housekeeping that Radarr and Sonarr run on their own. These do not count as "in use".
    const ROUTINE: [*const u16; 8] = [
        w!("RefreshMonitoredDownloads"),
        w!("CheckHealth"),
        w!("MessagingCleanup"),
        w!("Housekeeping"),
        w!("RssSync"),
        w!("ApplicationUpdateCheck"),
        w!("ImportListSync"),
        w!("CleanUpRecycleBin"),
    ];
    let name: *const u16 = app_name((*settings).id);
    let mut headers = Secret([0; ARR_HEADER]);
    let mut address: [u16; URLN] = [0; URLN];
    let mut commands: *mut JsonDoc = null_mut();
    let mut ok: bool = false;
    let Some(prefix) = arr_connection(settings, &mut address, &mut headers, err) else {
        return false;
    };
    'work: {
        if headers.0[0] == 0 {
            report_error_fmt(err, ERR_PROVIDER, &[Text(name), Text(w!("'s API key is missing."))]);
            break 'work;
        }
        if !endpoint(&mut address, prefix, w!("api/v3/command"), err)
            || !get_json(providers, deadline, address.as_ptr(), headers.0.as_ptr(), &raw mut commands, err)
        {
            break 'work;
        }
        if (*(*commands).root).kind != JSON_ARRAY {
            report_error(err, ERR_OTHER, "The response was not understood.");
            break 'work;
        }
        let mut labels: [*const u16; 16] = [null(); 16];
        let mut count: i32 = 0;
        {
            let mut command: *const JsonValue = (*(*commands).root).first;
            while !command.is_null() {
                let status = json_string(command, w!("status"));
                let task = json_string(command, w!("name"));
                if str_blank(status) || str_blank(task) {
                    report_error(err, ERR_PROVIDER, "The application returned an incomplete task list.");
                    break 'work;
                }
                if !str_ieq(status, w!("started")) || in_list(task, &ROUTINE) {
                    command = (*command).next;
                    continue;
                }
                let mut label: *const u16 = json_text(command, w!("commandName"));
                if *label == 0 {
                    label = task;
                }
                let mut listed: bool = false;
                for i in 0..count {
                    if wide_cmp(labels[i as usize], label) == 0 {
                        listed = true;
                    }
                }
                if !listed && (count < 16i32) {
                    labels[count as usize] = label;
                    count += 1;
                }
                command = (*command).next;
            }
        }
        if count > 0 {
            let mut list: [u16; 600] = [0; 600];
            for i in 0..count {
                if i != 0 {
                    str_cat(list.as_mut_ptr(), 600, w!(", "));
                }
                str_cat(list.as_mut_ptr(), 600, labels[i as usize]);
            }
            usage_set_fmt(
                out,
                USAGE_IN_USE,
                &[Text(name), Text(w!(" is running: ")), Text(list.as_ptr()), Text(w!("."))],
            );
        } else {
            usage_set_fmt(out, USAGE_IDLE, &[Text(name), Text(w!(" is not running any tasks."))]);
        }
        ok = true;
    }
    json_free(commands);
    ok
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn read_pulsarr_address(
    data_directory: *const u16,
    port: *mut i32,
    base_path: *mut u16,
    cap: usize,
) {
    // listenPort is what the server binds to; port is the public port and the usual fallback.
    let mut listen_port: [u16; 64] = [0; 64];
    let mut public_port: [u16; 64] = [0; 64];
    let mut base: [u16; 256] = [0; 256];
    let mut env: [EnvLookup; 3] = [
        EnvLookup { key: w!("listenPort"), value: listen_port.as_mut_ptr(), cap: 64, found: false },
        EnvLookup { key: w!("port"), value: public_port.as_mut_ptr(), cap: 64, found: false },
        EnvLookup { key: w!("basePath"), value: base.as_mut_ptr(), cap: 256, found: false },
    ];
    pulsarr_env_values(data_directory, env.as_mut_ptr(), 3, null_mut());
    *port = 3003;
    for i in 0..2 {
        if !(env[i as usize].found) || (*(env[i as usize].value) == 0) {
            continue;
        }
        let mut parsed: i32 = 0;
        let mut p: *const u16 = env[i as usize].value;
        while is_digit(*p) && (parsed < 65536) {
            parsed = (parsed * 10) + ((*p) as i32 - b'0' as i32);
            p = p.add(1);
        }
        if ((*p == 0) && (parsed > 0)) && (parsed < 65536) {
            *port = parsed;
            break;
        }
    }
    *base_path = 0;
    if env[2].found && (base[0] != 0) {
        str_trim_chars(base.as_mut_ptr(), w!("/"));
        wide_format(base_path, cap, &[Text(w!("/")), Text(base.as_ptr())]);
    }
}

unsafe fn check_pulsarr_usage(
    providers: *mut Providers,
    deadline: u64,
    settings: *const ProgramSettings,
    out: *mut UsageResult,
    err: *mut Err,
) -> bool {
    let mut directory: [u16; PATHN] = [0; PATHN];
    let mut base: [u16; 256] = [0; 256];
    let mut address: [u16; URLN] = [0; URLN];
    let mut key: [u16; KEYN] = [0; KEYN];
    let mut headers: [u16; KEYN + 32] = [0; KEYN + 32];
    let mut port: i32 = 0;
    let mut request: HttpRequest = zeroed();
    let mut response: HttpResponse = zeroed();
    if !(*providers).pulsarr_data_override.is_null() {
        str_copy(directory.as_mut_ptr(), PATHN, (*providers).pulsarr_data_override);
    } else {
        pulsarr_data_directory(directory.as_mut_ptr(), PATHN);
    }
    read_pulsarr_address(directory.as_ptr(), &raw mut port, base.as_mut_ptr(), 256);
    let mut length: usize = wide_len(base.as_ptr());
    while (length != 0) && (base[length - 1] == b'/' as u16) {
        base[{
            length -= 1;
            length
        }] = 0;
    }
    wide_format(
        address.as_mut_ptr(),
        URLN,
        &[
            Text(w!("http://127.0.0.1:")),
            Number(port),
            Text(base.as_ptr()),
            Text(w!("/v1/watchlist-workflow/status")),
        ],
    );
    str_copy(key.as_mut_ptr(), KEYN, (&raw const (*settings).api_key).cast::<u16>());
    str_trim(key.as_mut_ptr());
    request.url = address.as_ptr();
    request.timeout_ms = 30000;
    request.deadline = deadline;
    let mut built: bool = true;
    if key[0] != 0 {
        built = header_line(&mut headers, b"X-API-Key", terminated(&key), err);
        request.headers = headers.as_ptr();
    }
    let sent: bool = built && send_request(providers, &raw mut request, &raw mut response, err);
    erase(key.as_mut_ptr(), size_of::<[u16; KEYN]>());
    erase(headers.as_mut_ptr(), size_of::<[u16; KEYN + 32]>());
    if !sent {
        return false;
    }
    let mut ok: bool;
    if (response.status == 401) || (response.status == 403) {
        ok = report_error(err, ERR_PROVIDER, "Pulsarr turned the check away because it needs an API key. In Settings under Wait while apps are in use, choose Find key, or paste a key from Pulsarr's Utilities → API Keys.");
    } else {
        ok = require_success(response.status, err);
    }
    if ok {
        let body: *mut JsonDoc = json_parse_utf8(response.body, response.body_length);
        if body.is_null() {
            ok = report_error(err, ERR_OTHER, "The response was not understood.");
        } else {
            let status: *const u16 = json_text((*body).root, w!("status"));
            if (wide_cmp(status, w!("starting")) == 0) || (wide_cmp(status, w!("stopping")) == 0) {
                usage_set(out, USAGE_IN_USE, "Pulsarr is syncing watchlists.");
            } else if (wide_cmp(status, w!("running")) == 0) || (wide_cmp(status, w!("stopped")) == 0) {
                usage_set(out, USAGE_IDLE, "Pulsarr is not starting or stopping.");
            } else {
                ok = report_error(err, ERR_PROVIDER, "Pulsarr did not return a recognized workflow status.");
            }
        }
        json_free(body);
    }
    http_response_free(&raw mut response);
    ok
}

unsafe extern "system" fn provider_check(
    context: *mut void,
    settings: *const ProgramSettings,
    deadline: u64,
    result: *mut UpdateResult,
) -> i32 {
    let providers: *mut Providers = context.cast::<Providers>();
    let mut err: Err = zeroed();
    let ok: bool = if ((*settings).id == APP_RADARR) || ((*settings).id == APP_SONARR) {
        check_arr(providers, deadline, settings, result, &raw mut err)
    } else {
        check_installer(providers, deadline, (*settings).id, result, &raw mut err)
    };
    if ok {
        return CALL_OK;
    }
    if (err.kind == ERR_TIMEOUT) && (GetTickCount64() >= deadline) {
        return CALL_TIMED_OUT;
    }
    failure((*settings).id, &raw mut err, result);
    CALL_OK
}

unsafe extern "system" fn provider_install(
    context: *mut void,
    settings: *const ProgramSettings,
    update: *const UpdateResult,
    deadline: u64,
    result: *mut UpdateResult,
) -> i32 {
    if app_is_development() {
        *result = *update;
        (*result).state = STATE_NEEDS_SETUP;
        write_message(
            (&raw mut (*result).message).cast::<u16>(),
            MSGN,
            "Development copies only check for updates. Use the installed updater to install them.",
        );
        return CALL_OK;
    }
    let providers: *mut Providers = context.cast::<Providers>();
    let lock: *mut void = installer_lock((*providers).install_lock_name);
    if lock.is_null() {
        *result = *update;
        (*result).state = STATE_UPDATE_AVAILABLE;
        write_message(
            (&raw mut (*result).message).cast::<u16>(),
            MSGN,
            "Update waiting: another installation may still be running.",
        );
        return CALL_OK;
    }
    let mut err: Err = zeroed();
    let current: *mut UpdateResult = xalloc::<UpdateResult>(size_of::<UpdateResult>());
    let mut status: i32;
    let mut ok: bool = true;
    // Recheck immediately before changing an application. Never trust a stale result or URL.
    status = provider_check(context, settings, deadline, current);
    if status == CALL_OK {
        if (*current).state != STATE_UPDATE_AVAILABLE {
            *result = *current;
        } else if ((*settings).id == APP_RADARR) || ((*settings).id == APP_SONARR) {
            *result = *current;
            if providers_install_ready(providers, settings, result) {
                ok = install_arr(providers, settings, current, deadline, result, &raw mut err);
            }
        } else if !is_administrator() {
            *result = *current;
            (*result).state = STATE_NEEDS_SETUP;
            write_message(
                (&raw mut (*result).message).cast::<u16>(),
                MSGN,
                "Restart Media Center Updater as administrator to install Windows updates automatically.",
            );
        } else {
            ok = install_windows(providers, settings, current, result, lock, &raw mut err);
        }

        if !ok {
            if (err.kind == ERR_TIMEOUT) && (GetTickCount64() >= deadline) {
                status = CALL_TIMED_OUT;
            } else {
                failure((*settings).id, &raw mut err, result);
                str_copy(
                    (&raw mut (*result).installed_version).cast::<u16>(),
                    VERN,
                    (&raw const (*update).installed_version).cast::<u16>(),
                );
                str_copy(
                    (&raw mut (*result).available_version).cast::<u16>(),
                    VERN,
                    (&raw const (*update).available_version).cast::<u16>(),
                );
            }
        }
    }
    release(current);
    CloseHandle(lock);
    status
}

unsafe extern "system" fn provider_check_usage(
    context: *mut void,
    settings: *const ProgramSettings,
    deadline: u64,
    result: *mut UsageResult,
) -> i32 {
    let providers: *mut Providers = context.cast::<Providers>();
    let name: *const u16 = app_name((*settings).id);
    let mut err: Err = zeroed();

    let ok: bool = match (*settings).id {
        APP_PLEX => check_plex_usage(providers, deadline, result, &raw mut err),
        APP_SABNZBD => check_sabnzbd_usage(providers, deadline, result, &raw mut err),
        APP_RADARR | APP_SONARR => check_arr_usage(providers, deadline, settings, result, &raw mut err),
        _ => check_pulsarr_usage(providers, deadline, settings, result, &raw mut err),
    };
    if ok {
        return CALL_OK;
    }
    // A refused connection can also mean a wrong port or a temporarily unavailable API.
    if (err.kind == ERR_TIMEOUT) && (GetTickCount64() >= deadline) {
        return CALL_TIMED_OUT;
    }
    let detail: bool = (err.kind == ERR_PROVIDER) || (err.kind == ERR_CONNECT);
    usage_set_fmt(
        result,
        USAGE_UNKNOWN,
        &[
            Text(w!("Could not check whether ")),
            Text(name),
            Text(w!(" is in use, so the update was not installed.")),
            Text(if detail { w!(" ") } else { w!("") }),
            Text(if detail { (&raw mut err.msg).cast::<u16>() } else { w!("") }),
        ],
    );
    CALL_OK
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn providers_interface(providers: *mut Providers) -> UpdateProvider {
    let provider: UpdateProvider = UpdateProvider {
        context: providers.cast::<void>(),
        check: Some(provider_check),
        install: Some(provider_install),
        check_usage: Some(provider_check_usage),
    };
    provider
}

unsafe fn finish_setup(out: *mut UpdateResult, state: i32, version: *const u16, text: *const u16) {
    (*out).state = state;
    if !version.is_null() {
        str_copy((&raw mut (*out).installed_version).cast(), VERN, version);
    }
    str_copy((&raw mut (*out).message).cast(), MSGN, text);
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn sabnzbd_uses_the_configured_service_profile() {
        unsafe {
            let mut path = [0; PATHN];
            for command in [
                w!("sabnzbd -f \"C:\\App Data\\sab.ini\""),
                w!("sabnzbd --config-file \"C:\\App Data\\sab.ini\""),
                w!("sabnzbd --config-file=\"C:\\App Data\\sab.ini\""),
            ] {
                assert!(service_config_argument(command, path.as_mut_ptr(), PATHN));
                assert_eq!(path, wide_array(w!("C:\\App Data\\sab.ini")));
                assert!(service_config_argument(command, path.as_mut_ptr(), 10));
                assert_eq!(path[0], 0);
            }
            for command in [w!("sabnzbd -f"), w!("sabnzbd --config-file=relative.ini")] {
                assert!(service_config_argument(command, path.as_mut_ptr(), PATHN));
                assert_eq!(path[0], 0);
            }
            assert!(!service_config_argument(w!("sabnzbd -b0"), path.as_mut_ptr(), PATHN));
        }
    }

    #[test]
    fn sabnzbd_empty_base_uses_root() {
        unsafe {
            let mut config: SabnzbdConfig = zeroed();
            read_sabnzbd_config(w!("\u{feff}[misc]\nurl_base = \"\"\nport = 9090\n"), &raw mut config);
            let mut url = [0; URLN];
            sabnzbd_api(&config, w!("queue"), url.as_mut_ptr(), URLN);
            assert!(str_istarts(url.as_ptr(), w!("http://127.0.0.1:9090/api?mode=queue&")));
        }
    }
}
