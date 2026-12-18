//! URL handling and size-limited Windows HTTP requests. Redirects are handled by the caller.
use crate::*;
use core::sync::atomic::AtomicPtr;
use windows_sys::Win32::System::Threading::TrySubmitThreadpoolCallback;

// Validate once and borrow the original components. A normal provider check
// can then build all of its endpoints in one address buffer without allocating
// a Url (which also reserves space for a full query and fragment).
struct UrlView<'a> {
    scheme: &'a [u16],
    userinfo: &'a [u16],
    host: &'a [u16],
    port: i32,
    default_port: i32,
    path: &'a [u16],
    query: &'a [u16],
    fragment: &'a [u16],
}

const SLASH: u16 = b'/' as u16;
const COLON: u16 = b':' as u16;
const QUERY: u16 = b'?' as u16;
const FRAGMENT: u16 = b'#' as u16;

#[inline]
fn lower(ch: u16) -> u16 {
    if (65..=90).contains(&ch) {
        ch + 32
    } else {
        ch
    }
}

fn default_port(scheme: &[u16]) -> i32 {
    if !(scheme.len() == 4 || scheme.len() == 5)
        || !scheme.iter().zip(b"http").all(|(&ch, &expected)| lower(ch) == expected as u16)
    {
        return 0;
    }
    match scheme.get(4) {
        None => 80,
        Some(&ch) if lower(ch) == b's' as u16 => 443,
        _ => 0,
    }
}

impl<'a> UrlView<'a> {
    fn api(input: &'a [u16]) -> Option<Self> {
        let url = Self::parse(input)?;
        (url.default_port != 0 && url.userinfo.is_empty() && url.query.is_empty() && url.fragment.is_empty())
            .then_some(url)
    }

    fn parse(input: &'a [u16]) -> Option<Self> {
        if input.iter().any(|&ch| matches!(ch, 0..=32 | 127 | 92)) {
            return None;
        }
        let colon = input.iter().position(|&c| c == COLON)?;
        let scheme = &input[..colon];
        if scheme.is_empty()
            || scheme.len() >= 16
            || !is_alpha(scheme[0])
            || !scheme[1..].iter().all(|&c| is_alpha(c) || matches!(c, 48..=57 | 43 | 45 | 46))
        {
            return None;
        }
        let rest = input[colon + 1..].strip_prefix(&[SLASH, SLASH])?;
        let split = rest.iter().position(|&c| matches!(c, SLASH | QUERY | FRAGMENT)).unwrap_or(rest.len());
        let (authority, suffix) = rest.split_at(split);
        let (userinfo, address) = match authority.iter().rposition(|&c| c == b'@' as u16) {
            Some(0 | 256..) => return None,
            Some(i) => (&authority[..i], &authority[i + 1..]),
            None => (&[][..], authority),
        };
        let host_end = if address.first() == Some(&(b'[' as u16)) {
            address.iter().position(|&c| c == b']' as u16)? + 1
        } else {
            address.iter().position(|&c| c == COLON).unwrap_or(address.len())
        };
        if !(1..256).contains(&host_end) {
            return None;
        }
        let (host, tail) = address.split_at(host_end);
        let default_port = default_port(scheme);
        let port = if tail.is_empty() {
            default_port
        } else {
            let digits = tail.strip_prefix(&[COLON])?;
            if digits.is_empty() || digits.len() > 5 {
                return None;
            }
            let mut value = 0;
            for &c in digits {
                let digit = c.wrapping_sub(b'0' as u16);
                if digit > 9 {
                    return None;
                }
                value = value * 10 + digit as i32;
            }
            if !(1..=65535).contains(&value) {
                return None;
            }
            value
        };
        let pos = suffix.iter().position(|&c| matches!(c, QUERY | FRAGMENT)).unwrap_or(suffix.len());
        let (path, rest) = suffix.split_at(pos);
        let pos = rest.iter().position(|&c| c == FRAGMENT).unwrap_or(rest.len());
        let (query, fragment) = rest.split_at(pos);
        if path.len() >= URLN || query.len() >= URLN || fragment.len() >= URLN {
            return None;
        }
        Some(Self { scheme, userinfo, host, port, default_port, path, query, fragment })
    }
}

fn port_suffix(mut port: i32, default: i32, digits: &mut [u16; 6]) -> &[u16] {
    if port == default || port == 0 {
        return &[];
    }
    let mut start = digits.len();
    while port > 0 {
        start -= 1;
        digits[start] = b'0' as u16 + (port % 10) as u16;
        port /= 10;
    }
    start -= 1;
    digits[start] = COLON;
    &digits[start..]
}

// Validate the borrowed path in place. Only redirects that rewrite the URL
// need a full Url buffer. None denotes malformed input, Some(false) a valid
// URL outside this publisher's allowed directory.
pub(crate) unsafe fn installer_address(text: *const u16, prefix: *const u16, suffix: *const u16) -> Option<bool> {
    if text.is_null() {
        return None;
    }
    let input = core::slice::from_raw_parts(text, wide_len(text));
    let url = UrlView::parse(input)?;
    let path = url.path;
    let start = wide_len(prefix);
    let end = wide_len(suffix);
    if url.default_port != 443 || !url.userinfo.is_empty() || input.len() < start || path.len() < end {
        return Some(false);
    }
    let tail = path.as_ptr().add(path.len() - end);
    Some(
        CompareStringOrdinal(text, start as i32, prefix, start as i32, TRUE) == CSTR_EQUAL
            && CompareStringOrdinal(tail, end as i32, suffix, end as i32, TRUE) == CSTR_EQUAL
            && !path.contains(&(b'%' as u16))
            && !path.windows(2).any(|pair| pair == [SLASH, b'.' as u16]),
    )
}

pub(crate) fn api_base(input: &[u16], dst: &mut [u16; URLN]) -> Option<usize> {
    let parsed = UrlView::api(input)?;
    let mut path = parsed.path;
    while let Some(shorter) = path.strip_suffix(&[SLASH]) {
        path = shorter;
    }
    let mut digits = [0; 6];
    let port = port_suffix(parsed.port, parsed.default_port, &mut digits);
    let host_end = parsed.scheme.len() + 3 + parsed.host.len();
    let path_start = host_end + port.len();
    let last = path_start + path.len();
    if last + 1 >= dst.len() {
        return None;
    }
    for (unit, &original) in dst[..host_end].iter_mut().zip(input) {
        *unit = lower(original);
    }
    dst[host_end..path_start].copy_from_slice(port);
    dst[path_start..last].copy_from_slice(path);
    dst[last] = SLASH;
    dst[last + 1] = 0;
    Some(last + 1)
}

#[cfg_attr(feature = "harness", no_mangle)]
#[inline(never)]
pub(crate) unsafe extern "system" fn url_parse(text: *const u16, out: *mut Url) -> bool {
    if text.is_null() || out.is_null() {
        return false;
    }
    let Some(url) = UrlView::parse(core::slice::from_raw_parts(text, wide_len(text))) else {
        return false;
    };
    // Some redirect paths copy a Url by value. Initialize even the unused tails.
    out.write_bytes(0, 1);
    let parsed = &mut *out;
    for (dst, &src) in parsed.scheme.iter_mut().zip(url.scheme) {
        *dst = lower(src);
    }
    for (dst, &src) in parsed.host.iter_mut().zip(url.host) {
        *dst = lower(src);
    }
    parsed.userinfo[..url.userinfo.len()].copy_from_slice(url.userinfo);
    parsed.port = url.port;
    parsed.path[0] = SLASH;
    parsed.path[..url.path.len()].copy_from_slice(url.path);
    parsed.query[..url.query.len()].copy_from_slice(url.query);
    parsed.fragment[..url.fragment.len()].copy_from_slice(url.fragment);
    true
}

#[inline(never)]
pub(crate) unsafe fn url_is_http(url: *const Url) -> bool {
    (wide_cmp((&raw const (*url).scheme).cast::<u16>(), w!("http")) == 0)
        || (wide_cmp((&raw const (*url).scheme).cast::<u16>(), w!("https")) == 0)
}

fn loopback(host: &[u16]) -> bool {
    let matches = |ascii: &[u8]| {
        host.len() == ascii.len() && host.iter().zip(ascii).all(|(&ch, &byte)| lower(ch) == byte as u16)
    };
    if matches(b"localhost") || matches(b"loopback") || matches(b"[::1]") {
        return true;
    }
    // Accept only four decimal octets in 127.0.0.0/8.
    let mut parts = host.split(|&ch| ch == b'.' as u16);
    for index in 0..4 {
        let Some(part) = parts.next() else { return false };
        let mut value = 0;
        for &ch in part {
            let digit = ch.wrapping_sub(b'0' as u16);
            if digit > 9 {
                return false;
            }
            value = value * 10 + digit;
            if value > 255 {
                return false;
            }
        }
        if part.is_empty() || (index == 0 && value != 127) {
            return false;
        }
    }
    parts.next().is_none()
}

pub(crate) unsafe fn url_is_loopback(url: *const Url) -> bool {
    loopback(terminated(&(*url).host))
}

pub(crate) fn valid_api_address(input: &[u16]) -> bool {
    UrlView::api(input).is_some()
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn url_format(url: *const Url, dst: *mut u16, cap: usize) -> usize {
    if cap == 0 || dst.is_null() {
        return 0;
    }
    *dst = 0;
    let Some(url) = url.as_ref() else { return 0 };
    if !(0..=65535).contains(&url.port) {
        return 0;
    }
    // Do not put user information back into a redirect URL.
    let mut digits = [0; 6];
    let scheme = terminated(&url.scheme);
    let parts = [
        scheme,
        &[COLON, SLASH, SLASH],
        terminated(&url.host),
        port_suffix(url.port, default_port(scheme), &mut digits),
        terminated(&url.path),
        terminated(&url.query),
        terminated(&url.fragment),
    ];
    let mut used = 0;
    for part in parts {
        if part.len() >= cap - used {
            *dst = 0;
            return 0;
        }
        core::ptr::copy_nonoverlapping(part.as_ptr(), dst.add(used), part.len());
        used += part.len();
    }
    *dst.add(used) = 0;
    used
}

pub(crate) unsafe fn url_resolve(base: *const Url, reference: *const u16, out: *mut Url) -> bool {
    let combined: *mut u16 = xalloc::<u16>((size_of::<u16>() * URLN) * 3);
    let cap: usize = URLN * 3;
    let mut origin: [u16; 400] = [0; 400];
    let mut root: Url = *base;
    root.path[0] = 0;
    root.query[0] = 0;
    root.fragment[0] = 0;
    if url_format(&raw mut root, origin.as_mut_ptr(), 400) == 0 {
        release(combined);
        return false;
    }
    let scheme_end: *const u16 = wide_contains(reference, w!("://"));
    if (!scheme_end.is_null() && (scheme_end.offset_from(reference) < 16))
        && (wide_span(reference, w!("/?#")) > scheme_end.offset_from(reference) as usize)
    {
        str_copy(combined, cap, reference);
    } else if (*reference == b'/' as u16) && (*reference.add(1) == b'/' as u16) {
        wide_format(
            combined,
            cap,
            &[Text((&raw const (*base).scheme).cast::<u16>()), Text(w!(":")), Text(reference)],
        );
    } else if *reference == b'/' as u16 {
        wide_format(combined, cap, &[Text(origin.as_ptr()), Text(reference)]);
    } else if ((*reference == b'?' as u16) || (*reference == b'#' as u16)) || (*reference == 0) {
        wide_format(
            combined,
            cap,
            &[Text(origin.as_ptr()), Text((&raw const (*base).path).cast::<u16>()), Text(reference)],
        );
    } else {
        let mut directory: [u16; URLN] = [0; URLN];
        str_copy(directory.as_mut_ptr(), URLN, (&raw const (*base).path).cast::<u16>());
        let slash: *mut u16 = wide_find_last(directory.as_ptr(), b'/' as u16);
        if !slash.is_null() {
            *slash.add(1) = 0;
        }
        wide_format(combined, cap, &[Text(origin.as_ptr()), Text(directory.as_ptr()), Text(reference)]);
    }

    let ok: bool = (wide_len(combined) < URLN) && url_parse(combined, out);
    release(combined);
    ok
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn url_escape_data(text: *const u16, dst: *mut u16, cap: usize) {
    if cap == 0 {
        return;
    }
    let mut size = 0;
    let utf8 = wide_to_utf8(text, &raw mut size);
    let mut used = 0;
    for &byte in core::slice::from_raw_parts(utf8, size) {
        if byte.is_ascii_alphanumeric() || matches!(byte, b'-' | b'_' | b'.' | b'~') {
            if used + 1 >= cap {
                break;
            }
            *dst.add(used) = byte as u16;
            used += 1;
        } else {
            if used + 3 >= cap {
                break;
            }
            let hex = b"0123456789ABCDEF";
            *dst.add(used) = b'%' as u16;
            *dst.add(used + 1) = hex[(byte >> 4) as usize] as u16;
            *dst.add(used + 2) = hex[(byte & 15) as usize] as u16;
            used += 3;
        }
    }
    *dst.add(used) = 0;
    erase(utf8, size);
    release(utf8);
}

// Two process-lifetime sessions. Publish only after configuring the session.
// Windows manages the underlying connection pool.
static SESSIONS: [AtomicPtr<void>; 2] = [const { AtomicPtr::new(null_mut()) }; 2];

unsafe fn session_for(direct: bool) -> *mut void {
    let slot = &SESSIONS[direct as usize];
    let ready = slot.load(Ordering::Acquire);
    if !ready.is_null() {
        return ready;
    }
    static mut LOCK: SRWLOCK = unsafe { zeroed() };
    AcquireSRWLockExclusive(&raw mut LOCK);
    let mut session = slot.load(Ordering::Relaxed);
    if session.is_null() {
        session = WinHttpOpen(
            w!("MediaCenterUpdater/1.0"),
            if direct { WINHTTP_ACCESS_TYPE_NO_PROXY } else { WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY },
            null(),
            null(),
            0,
        );
        if !session.is_null() {
            // WinHTTP rejects some zlib-wrapped deflate replies. Advertise
            // gzip so servers can send a compatible stream or plain data.
            let mut decompress = WINHTTP_DECOMPRESSION_FLAG_GZIP;
            WinHttpSetOption(
                session,
                WINHTTP_OPTION_DECOMPRESSION,
                (&raw mut decompress).cast(),
                size_of::<u32>() as u32,
            );
            slot.store(session, Ordering::Release);
        }
    }
    ReleaseSRWLockExclusive(&raw mut LOCK);
    session
}

// Overlap WinHTTP initialization with saving the user's preferences. The
// callback receives only a route choice, never an address or key. No server
// connection or request can start until the save succeeds. If submission
// fails or arrives late, the normal request path initializes the same slot.
pub(crate) fn prepare_http(settings: &AppSettings) {
    unsafe extern "system" fn initialize(_: isize, direct: *mut void) {
        session_for(!direct.is_null());
    }
    for p in settings.programs.iter().take(settings.program_count as usize) {
        if !p.enabled || !matches!(p.id, APP_RADARR | APP_SONARR) {
            continue;
        }
        let Some(url) = UrlView::api(terminated(&p.server_url)) else { continue };
        let direct = loopback(url.host);
        if SESSIONS[direct as usize].load(Ordering::Acquire).is_null() {
            // SAFETY: initialize interprets the context only as a boolean.
            unsafe {
                TrySubmitThreadpoolCallback(Some(initialize), direct as usize as *mut void, null());
            }
        }
        break;
    }
}

unsafe fn map_error(error: u32) -> i32 {
    match error {
        ERROR_WINHTTP_TIMEOUT => HTTP_E_TIMEOUT,
        ERROR_WINHTTP_CANNOT_CONNECT => HTTP_E_CONNECT,
        _ => HTTP_E_NETWORK,
    }
}

// Request and connection handles are per operation. Windows manages TCP
// connection reuse inside the process-wide sessions.
struct InternetHandle(*mut void);

impl InternetHandle {
    unsafe fn checked(raw: *mut void) -> Result<Self, i32> {
        if raw.is_null() {
            Err(map_error(GetLastError()))
        } else {
            Ok(Self(raw))
        }
    }
}

impl Drop for InternetHandle {
    fn drop(&mut self) {
        // SAFETY: checked constructs one owner for each non-null handle.
        unsafe {
            WinHttpCloseHandle(self.0);
        }
    }
}

struct Request {
    handle: InternetHandle,
    // Drop only after the request handle has closed.
    _connection: InternetHandle,
}

// Most request targets are already a nul-terminated suffix of the URL.
// Only make a copy to add a missing slash or to exclude a fragment.
#[inline(never)]
fn with_path<T>(url: &UrlView<'_>, open: impl FnOnce(*const u16) -> T) -> T {
    let mut target = Secret([0; URLN * 2 + 1]);
    let path = if url.path.is_empty() { &[SLASH][..] } else { url.path };
    target.0[..path.len()].copy_from_slice(path);
    target.0[path.len()..path.len() + url.query.len()].copy_from_slice(url.query);
    open(target.0.as_ptr())
}

unsafe fn open_request(request: &HttpRequest) -> Result<Request, i32> {
    if request.url.is_null() {
        return Err(HTTP_E_NETWORK);
    }
    let length = wide_len(request.url);
    let input = core::slice::from_raw_parts(request.url, length);
    let url = UrlView::parse(input).ok_or(HTTP_E_NETWORK)?;
    if url.default_port == 0 || !url.userinfo.is_empty() {
        return Err(HTTP_E_NETWORK);
    }
    let session = session_for(loopback(url.host));
    if session.is_null() {
        return Err(HTTP_E_NETWORK);
    }
    let mut host = [0; 256];
    for (dst, &src) in host.iter_mut().zip(url.host) {
        *dst = lower(src);
    }
    let connection = InternetHandle::checked(WinHttpConnect(session, host.as_ptr(), url.port as u16, 0))?;
    let open = |path| {
        InternetHandle::checked(WinHttpOpenRequest(
            connection.0,
            if request.method.is_null() { w!("GET") } else { request.method },
            path,
            null(),
            null(),
            null(),
            if url.default_port == 443 { WINHTTP_FLAG_SECURE } else { 0 },
        ))
    };
    let handle = if url.path.is_empty() && url.query.is_empty() {
        open(w!("/"))
    } else if !url.path.is_empty() && url.fragment.is_empty() {
        open(request.url.add(length - url.path.len() - url.query.len()))
    } else {
        with_path(&url, open)
    }?;
    Ok(Request { handle, _connection: connection })
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn http_send(
    _context: *mut void,
    request: *const HttpRequest,
    response: *mut HttpResponse,
) -> i32 {
    set_bytes(response, 0, size_of::<HttpResponse>());
    let mut buffer: *mut u8 = null_mut();
    let mut file: *mut void = INVALID_HANDLE_VALUE;
    let mut result: i32 = HTTP_E_NETWORK;
    let started: u64 = GetTickCount64();
    let mut timeout: u32 = if (*request).timeout_ms != 0 { (*request).timeout_ms } else { 30000 };
    'work: {
        if (*request).deadline != 0 {
            if started >= (*request).deadline {
                result = HTTP_E_TIMEOUT;
                break 'work;
            }
            let remaining: u64 = (*request).deadline - started;
            if remaining < timeout as u64 {
                timeout = remaining as u32;
            }
        }
        let opened = match open_request(&*request) {
            Ok(opened) => opened,
            Err(code) => return code,
        };
        let handle = opened.handle.0;
        let mut disabled: u32 =
            (WINHTTP_DISABLE_REDIRECTS | WINHTTP_DISABLE_COOKIES) | WINHTTP_DISABLE_AUTHENTICATION;
        if (WinHttpSetOption(
            handle,
            WINHTTP_OPTION_DISABLE_FEATURE,
            (&raw mut disabled).cast::<void>(),
            size_of::<u32>() as u32,
        ) == 0)
            || (WinHttpSetTimeouts(handle, timeout as i32, timeout as i32, timeout as i32, timeout as i32) == 0)
        {
            break 'work;
        }
        if (WinHttpSendRequest(
            handle,
            if !(*request).headers.is_null() { (*request).headers } else { null() },
            if !(*request).headers.is_null() { u32::MAX } else { 0 },
            if !(*request).body.is_null() { (*request).body as *mut void } else { null() },
            (*request).body_length as u32,
            (*request).body_length as u32,
            0,
        ) == 0)
            || (WinHttpReceiveResponse(handle, null_mut()) == 0)
        {
            result = map_error(GetLastError());
            break 'work;
        }
        let mut status: u32 = 0;
        let mut size: u32 = size_of::<u32>() as u32;
        if WinHttpQueryHeaders(
            handle,
            WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER,
            null(),
            (&raw mut status).cast::<void>(),
            &raw mut size,
            null_mut(),
        ) == 0
        {
            break 'work;
        }
        (*response).status = status as i32;
        size = size_of::<[u16; URLN]>() as u32;
        if WinHttpQueryHeaders(
            handle,
            WINHTTP_QUERY_LOCATION,
            null(),
            (&raw mut (*response).location).cast::<u16>().cast::<void>(),
            &raw mut size,
            null_mut(),
        ) == 0
        {
            (*response).location[0] = 0;
        }
        let save: bool = !(*request).save_path.is_null();
        if save && !(200..300).contains(&status) {
            // Redirects and errors need only the status and location.
            result = HTTP_OK;
            break 'work;
        }
        let no_body: bool = ((status == 204) || (status == 304))
            || (!(*request).method.is_null() && str_ieq((*request).method, w!("HEAD")));
        let mut limit: u64 = if (*request).max_bytes != 0 { (*request).max_bytes } else { u64::MAX };
        if !save && (limit > ((32 * 1024) * 1024) as u64) {
            limit = ((32 * 1024) * 1024) as u64;
        }
        let mut length_text: [u16; 32] = [0; 32];
        size = size_of::<[u16; 32]>() as u32;
        let mut content_length: u64 = 0;
        let has_length: bool = !no_body
            && (WinHttpQueryHeaders(
                handle,
                WINHTTP_QUERY_CONTENT_LENGTH,
                null(),
                length_text.as_mut_ptr().cast::<void>(),
                &raw mut size,
                null_mut(),
            ) != 0);
        if has_length {
            content_length = parse_u64(length_text.as_ptr());
            if content_length > limit {
                result = HTTP_E_TOO_LARGE;
                break 'work;
            }
        }
        let mut capacity: usize = 0;
        if save {
            file = CreateFileW(
                (*request).save_path,
                GENERIC_WRITE,
                0,
                null(),
                if (*request).save_create_new { CREATE_NEW } else { CREATE_ALWAYS },
                FILE_ATTRIBUTE_NORMAL,
                null_mut(),
            );
            if file == INVALID_HANDLE_VALUE {
                result = HTTP_E_FILE;
                break 'work;
            }
            buffer = xmalloc::<u8>(65536);
        } else {
            // The extra byte holds the terminator or detects data over the limit.
            capacity = if has_length && (content_length <= ((8 * 1024) * 1024) as u64) {
                content_length as usize + 1
            } else {
                16384
            };
            if capacity > (limit + 1) as usize {
                capacity = limit as usize + 1;
            }
            (*response).body = xmalloc::<u8>(capacity);
        }
        let mut total: u64 = 0;
        loop {
            let now: u64 = GetTickCount64();
            if (((*request).deadline != 0) && (now >= (*request).deadline))
                || (!save && ((now - started) > timeout as u64))
            {
                result = HTTP_E_TIMEOUT;
                break 'work;
            }
            let mut destination: *mut u8 = buffer;
            let mut room: u32 = 65536;
            let mut read: u32 = 0;
            if !save {
                if total as usize == capacity {
                    capacity *= 2;
                    if capacity > (limit + 1) as usize {
                        capacity = limit as usize + 1;
                    }
                    (*response).body = xrealloc::<u8>((*response).body, capacity);
                }
                destination = (*response).body.add(total as usize);
                if (capacity - total as usize) < room as usize {
                    room = (capacity - total as usize) as u32;
                }
            }
            if WinHttpReadData(handle, destination.cast::<void>(), room, &raw mut read) == 0 {
                result = map_error(GetLastError());
                break 'work;
            }
            if read == 0 {
                break;
            }
            total += read as u64;
            if total > limit {
                result = HTTP_E_TOO_LARGE;
                break 'work;
            }
            if save {
                let mut written: u32 = 0;
                if (WriteFile(file, buffer, read, &raw mut written, null_mut()) == 0) || (written != read) {
                    result = HTTP_E_FILE;
                    break 'work;
                }
            }
        }
        if has_length && (total != content_length) {
            break 'work;
        }
        if !save {
            (*response).body_length = total as usize;
            *(*response).body.add((*response).body_length) = 0;
        }
        (*response).saved_bytes = if save { total } else { 0 };
        result = HTTP_OK;
    }
    if file != INVALID_HANDLE_VALUE {
        CloseHandle(file);
        if (result != HTTP_OK) && !(*request).save_path.is_null() {
            DeleteFileW((*request).save_path);
        }
    }
    if result != HTTP_OK {
        http_response_free(response);
    }
    release(buffer);
    result
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn http_response_free(response: *mut HttpResponse) {
    release((*response).body);
    (*response).body = null_mut();
    (*response).body_length = 0;
}

pub(crate) unsafe fn http_check(status: i32, err: *mut Err) -> bool {
    match status {
        HTTP_OK => true,
        HTTP_E_CONNECT => report_error(err, ERR_CONNECT, "The server could not be reached."),
        HTTP_E_TIMEOUT => report_error(err, ERR_TIMEOUT, "The request timed out."),
        HTTP_E_NETWORK => report_error(err, ERR_NETWORK, "The server could not be reached."),
        _ => report_error(err, ERR_OTHER, "The response could not be saved."),
    }
}
