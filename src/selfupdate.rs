//! Find and verify releases of the updater itself.
use crate::*;

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn self_update_may_install(
    settings: *const AppSettings,
    automatic: bool,
) -> bool {
    !app_is_development() && (!automatic || ((*settings).app_update_check && (*settings).app_update_install))
}

unsafe fn is_hex64(mut text: *const u16) -> bool {
    if wide_len(text) != 64 {
        return false;
    }
    while *text != 0 {
        if !((((*text >= b'0' as u16) && (*text <= b'9' as u16))
            || ((*text >= b'a' as u16) && (*text <= b'f' as u16)))
            || ((*text >= b'A' as u16) && (*text <= b'F' as u16)))
        {
            return false;
        }
        text = text.add(1);
    }
    true
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn self_update_is_allowed_download(text: *const u16) -> bool {
    let url: *mut Url = xmalloc::<Url>(size_of::<Url>());
    let ok: bool = (((((url_parse(text, url)
        && (wide_cmp((&raw const (*url).scheme).cast::<u16>(), w!("https")) == 0))
        && ((*url).userinfo[0] == 0))
        && str_istarts(text, DOWNLOAD_PREFIX))
        && str_iends((&raw const (*url).path).cast::<u16>(), w!("-Setup.exe")))
        && wide_contains((&raw const (*url).path).cast::<u16>(), w!("/.")).is_null())
        && wide_find((&raw const (*url).path).cast::<u16>(), b'%' as u16).is_null();
    release(url);
    ok
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn self_update_parse_release(
    release: *const JsonValue,
    current_version: *const u16,
    info: *mut SelfUpdateInfo,
    error: *mut u16,
    error_cap: usize,
) -> i32 {
    let mut current: Version = zeroed();
    let mut latest: Version = zeroed();
    let mut tag: [u16; VERN] = [0; VERN];
    let mut expected: [u16; VERN + 64] = [0; VERN + 64];
    if !version_parse(current_version, &raw mut current) {
        return fail(error, error_cap, &[Text(w!("This app's own version could not be read."))]);
    }
    let prerelease: *const JsonValue = json_get(release, w!("prerelease"));
    let draft: *const JsonValue = json_get(release, w!("draft"));
    if ((prerelease.is_null() || ((*prerelease).kind != JSON_FALSE)) || draft.is_null())
        || ((*draft).kind != JSON_FALSE)
    {
        return fail(error, error_cap, &[Text(w!("GitHub did not return a stable release."))]);
    }
    let name: *const u16 = json_string(release, w!("tag_name"));
    if wide_len_bounded(name, VERN) == VERN {
        return fail(error, error_cap, &[Text(w!("The latest release has a version that could not be compared."))]);
    }
    str_copy(tag.as_mut_ptr(), VERN, name);
    str_trim(tag.as_mut_ptr());
    let mut version: *const u16 = tag.as_ptr();
    while *version == b'v' as u16 {
        version = version.add(1);
    }
    if !version_parse(version, &raw mut latest) {
        return fail(error, error_cap, &[Text(w!("The latest release has a version that could not be compared."))]);
    }
    if version_compare(&raw mut latest, &raw mut current) <= 0 {
        return SELF_UPDATE_CURRENT;
    }
    wide_format(
        expected.as_mut_ptr(),
        VERN + 64,
        &[Text(w!("MediaCenterUpdater-")), Text(version), Text(w!("-Setup.exe"))],
    );
    let assets: *const JsonValue = json_get(release, w!("assets"));
    if assets.is_null() || ((*assets).kind != JSON_ARRAY) {
        return fail(error, error_cap, &[Text(w!("The latest release has no setup program."))]);
    }
    {
        let mut asset: *const JsonValue = (*assets).first;
        while !asset.is_null() {
            if wide_cmp(json_string(asset, w!("name")), expected.as_ptr()) != 0 {
                asset = (*asset).next;
                continue;
            }
            let digest: *const u16 = json_string(asset, w!("digest"));
            let url: *const u16 = json_string(asset, w!("browser_download_url"));
            if (wide_cmp_n(digest, w!("sha256:"), 7) != 0) || !is_hex64(digest.add(7)) {
                return fail(
                    error,
                    error_cap,
                    &[Text(w!(
                        "The release did not include a SHA-256 checksum, so it cannot be installed automatically."
                    ))],
                );
            }
            if (wide_len_bounded(url, URLN) == URLN) || !self_update_is_allowed_download(url) {
                return fail(
                    error,
                    error_cap,
                    &[Text(w!("The release's setup program has an unexpected download address."))],
                );
            }
            set_bytes(info, 0, size_of::<SelfUpdateInfo>());
            str_copy((&raw mut (*info).version).cast::<u16>(), VERN, version);
            str_copy((&raw mut (*info).download_url).cast::<u16>(), URLN, url);
            str_copy((&raw mut (*info).sha256).cast::<u16>(), 80, digest.add(7));
            CharUpperW((&raw mut (*info).sha256).cast::<u16>());
            return SELF_UPDATE_FOUND;
        }
    }
    fail(
        error,
        error_cap,
        &[
            Text(w!("The latest release (version ")),
            Text(version),
            Text(w!(") has no ")),
            Text(expected.as_ptr()),
            Text(w!(".")),
        ],
    )
}

unsafe fn transport_problem(status: i32, timed_out: *const u16) -> *const u16 {
    if status == HTTP_E_TIMEOUT {
        timed_out
    } else {
        w!("GitHub could not be reached. Check the network connection.")
    }
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn self_update_check(
    send: HttpSendFn,
    send_context: *mut void,
    current_version: *const u16,
    info: *mut SelfUpdateInfo,
    error: *mut u16,
    error_cap: usize,
) -> i32 {
    let mut request: HttpRequest = zeroed();
    let mut response: HttpResponse = zeroed();
    request.url = w!("https://api.github.com/repos/bommerts/Media-Center-Updater/releases/latest");
    request.headers = w!("Accept: application/vnd.github+json\r\n");
    request.timeout_ms = 60000;
    let status: i32 = send.unwrap_or(http_send)(send_context, &raw mut request, &raw mut response);
    if status != HTTP_OK {
        return fail(error, error_cap, &[Text(transport_problem(status, w!("GitHub did not respond in time.")))]);
    }
    let result: i32;
    if (response.status < 200) || (response.status >= 300) {
        result = fail(
            error,
            error_cap,
            &[
                Text(w!("GitHub returned HTTP ")),
                Number(response.status),
                Text(w!(" while checking for a new version.")),
            ],
        );
    } else {
        let release: *mut JsonDoc = json_parse_utf8(response.body, response.body_length);
        result = if !release.is_null() {
            self_update_parse_release((*release).root, current_version, info, error, error_cap)
        } else {
            fail(error, error_cap, &[Text(w!("GitHub's answer could not be read."))])
        };
        json_free(release);
    }
    http_response_free(&raw mut response);
    result
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn self_update_download(
    send: HttpSendFn,
    send_context: *mut void,
    info: *const SelfUpdateInfo,
    data_directory: *const u16,
    file: *mut u16,
    file_cap: usize,
    error: *mut u16,
    error_cap: usize,
) -> bool {
    let mut folder: [u16; PATHN] = [0; PATHN];
    let mut name: [u16; VERN + 64] = [0; VERN + 64];
    let mut path: [u16; PATHN] = [0; PATHN];
    let mut hash: [u16; 80] = [0; 80];
    path_join(folder.as_mut_ptr(), PATHN, data_directory, w!("AppUpdates"));
    if !dir_create(folder.as_ptr()) {
        str_copy(error, error_cap, w!("The download folder could not be created."));
        return false;
    }
    // Only keep the setup program for this attempt.
    files_prune(folder.as_ptr(), w!("*.exe"), 0, 0);
    wide_format(
        name.as_mut_ptr(),
        VERN + 64,
        &[
            Text(w!("MediaCenterUpdater-")),
            Text((&raw const (*info).version).cast::<u16>()),
            Text(w!("-Setup.exe")),
        ],
    );
    path_join(path.as_mut_ptr(), PATHN, folder.as_ptr(), name.as_ptr());
    let current: *mut Url = xmalloc::<Url>(size_of::<Url>());
    let next: *mut Url = xmalloc::<Url>(size_of::<Url>());
    let address: *mut u16 = xalloc::<u16>(size_of::<u16>() * URLN);
    let deadline: u64 = GetTickCount64() + ((10 * 60) * 1000) as u64;
    let mut ok: bool = false;
    let mut finished: bool = false;
    str_copy(address, URLN, (&raw const (*info).download_url).cast::<u16>());
    *error = 0;
    {
        let mut redirects: i32 = 0;
        while (redirects <= 5) && !finished {
            let mut request: HttpRequest = zeroed();
            let mut response: HttpResponse = zeroed();
            request.url = address;
            request.timeout_ms = 60000;
            request.save_path = path.as_ptr();
            request.max_bytes = MAX_INSTALLER_BYTES;
            request.deadline = deadline;
            let status: i32 = send.unwrap_or(http_send)(send_context, &raw mut request, &raw mut response);
            finished = true;
            if status == HTTP_E_TOO_LARGE {
                str_copy(error, error_cap, w!("The setup program is larger than expected."));
            } else if status == HTTP_E_FILE {
                str_copy(error, error_cap, w!("The setup program could not be saved."));
            } else if status != HTTP_OK {
                str_copy(error, error_cap, transport_problem(status, w!("The download took too long.")));
            } else if (response.status >= 300) && (response.status < 400) {
                // GitHub serves release files from its own content host.
                if response.location[0] == 0 {
                    str_copy(error, error_cap, w!("The download redirect had no destination."));
                } else if ((((!url_parse(address, current)
                    || !url_resolve(current, (&raw const response.location).cast::<u16>(), next))
                    || (wide_cmp((&raw const (*next).scheme).cast::<u16>(), w!("https")) != 0))
                    || ((*next).userinfo[0] != 0))
                    || !str_iends((&raw const (*next).host).cast::<u16>(), w!(".githubusercontent.com")))
                    || (url_format(next, address, URLN) == 0)
                {
                    str_copy(error, error_cap, w!("GitHub redirected the download to an unexpected address."));
                } else {
                    finished = false;
                }
            } else if (response.status < 200) || (response.status >= 300) {
                wide_format(
                    error,
                    error_cap,
                    &[Text(w!("The download failed with HTTP ")), Number(response.status), Text(w!("."))],
                );
            } else {
                ok = true;
            }

            if status == HTTP_OK {
                http_response_free(&raw mut response);
            }
            redirects += 1;
        }
    }
    if !finished {
        str_copy(error, error_cap, w!("The download redirected too many times."));
    }
    release(address);
    release(current);
    release(next);
    if ok && !file_hash(path.as_ptr(), HASH_SHA256, hash.as_mut_ptr(), 80) {
        ok = false;
        str_copy(error, error_cap, w!("The downloaded setup program could not be read."));
    }
    if ok && !str_ieq(hash.as_ptr(), (&raw const (*info).sha256).cast::<u16>()) {
        ok = false;
        str_copy(
            error,
            error_cap,
            w!("The downloaded setup program did not match the release checksum. It was not run."),
        );
    }
    if ok {
        str_copy(file, file_cap, path.as_ptr());
    } else {
        DeleteFileW(path.as_ptr());
    }
    ok
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn self_update_prune(data_directory: *const u16) {
    let mut folder: [u16; PATHN] = [0; PATHN];
    path_join(folder.as_mut_ptr(), PATHN, data_directory, w!("AppUpdates"));
    // The setup program that installed this version is still needed for a moment after the app reopens.
    files_prune(folder.as_ptr(), w!("*.exe"), 0, 24);
    files_prune(folder.as_ptr(), w!("*.log"), INSTALLER_LOGS_KEPT, 0);
}

#[repr(C)]
#[derive(Clone, Copy)]
struct PendingSetup {
    lock: *mut void,
    file: *mut void,
    path: [u16; PATHN],
    tray: bool,
}
static mut SETUP: PendingSetup = unsafe { zeroed() };
#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn self_update_prepare(
    path: *const u16,
    sha256: *const u16,
    tray: bool,
    lock_name: *const u16,
    error: *mut u16,
    cap: usize,
) -> bool {
    if app_is_development() {
        str_copy(error, cap, w!("Development copies cannot install updates."));
        return false;
    }
    if (!is_hex64(sha256) || (wide_len_bounded(path, PATHN) == PATHN)) || !path_is_absolute(path) {
        str_copy(error, cap, w!("Invalid setup path or checksum."));
        return false;
    }
    if !SETUP.lock.is_null() || {
        SETUP.lock = installer_lock(lock_name);
        SETUP.lock
    }
    .is_null()
    {
        str_copy(error, cap, w!("Another installation may still be running. Try again later."));
        return false;
    }
    let mut actual: [u16; 65] = [0; 65];
    SETUP.file =
        CreateFileW(path, GENERIC_READ, FILE_SHARE_READ, null(), OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, null_mut());
    if ((SETUP.file == INVALID_HANDLE_VALUE) || !file_hash(path, HASH_SHA256, actual.as_mut_ptr(), 65))
        || !str_ieq(actual.as_ptr(), sha256)
    {
        if SETUP.file != INVALID_HANDLE_VALUE {
            CloseHandle(SETUP.file);
        }
        CloseHandle(SETUP.lock);
        SETUP.lock = null_mut();
        str_copy(error, cap, w!("The setup program could not be verified again. It was not run."));
        return false;
    }
    str_copy((&raw mut SETUP.path).cast::<u16>(), PATHN, path);
    SETUP.tray = tray;
    true
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn self_update_launch() -> bool {
    if SETUP.lock.is_null() {
        return true;
    }
    let mut directory: [u16; PATHN] = [0; PATHN];
    let mut log: [u16; PATHN] = [0; PATHN];
    let mut log_argument: [u16; PATHN + 8] = [0; PATHN + 8];
    path_dirname(directory.as_mut_ptr(), PATHN, (&raw const SETUP.path).cast::<u16>());
    path_change_extension(log.as_mut_ptr(), PATHN, (&raw const SETUP.path).cast::<u16>(), w!(".log"));
    wide_format(log_argument.as_mut_ptr(), PATHN + 8, &[Text(w!("/LOG=")), Text(log.as_ptr())]);
    let arguments: [*const u16; 6] = [
        if SETUP.tray { w!("/VERYSILENT") } else { w!("/SILENT") },
        w!("/SUPPRESSMSGBOXES"),
        w!("/NORESTART"),
        w!("/SP-"),
        if SETUP.tray { w!("/RELAUNCH=tray") } else { w!("/RELAUNCH=window") },
        log_argument.as_ptr(),
    ];
    // Setup inherits the lock. Its exit releases the last handle.
    let started: bool = proc_install(
        SETUP.lock,
        (&raw const SETUP.path).cast::<u16>(),
        arguments.as_ptr() as *mut *const u16,
        6,
        directory.as_ptr(),
        0,
        null_mut(),
    ) == PROC_OK;
    CloseHandle(SETUP.file);
    CloseHandle(SETUP.lock);
    SETUP.lock = null_mut();
    started
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn self_update_is_installed_copy() -> bool {
    if cfg!(feature = "dev") {
        return false;
    }
    static INSTALLED: AtomicI32 = AtomicI32::new(-1);
    let cached = INSTALLED.load(Ordering::Acquire);
    if cached >= 0 {
        return cached == 1;
    }
    let mut location = [0u16; PATHN];
    let mut directory = [0u16; PATHN];
    app_exe_directory(directory.as_mut_ptr(), PATHN);
    let installed = reg_read_string(
        HKEY_LOCAL_MACHINE,
        UNINSTALL_KEY,
        KEY_WOW64_64KEY,
        w!("InstallLocation"),
        location.as_mut_ptr(),
        PATHN,
    ) && location[0] != 0
        && path_same(location.as_ptr(), directory.as_ptr());
    INSTALLED.store(installed as i32, Ordering::Release);
    installed
}
