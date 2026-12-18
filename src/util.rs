//! Files, paths, time and UTF-8 conversion.
use crate::*;

#[inline]
pub(crate) unsafe fn str_copy_n(dst: *mut u16, cap: usize, src: *const u16, count: usize) {
    if cap == 0 {
        return;
    }
    let limit = count.min(cap - 1);
    let mut i = 0;
    while i < limit {
        let ch = *src.add(i);
        if ch == 0 {
            break;
        }
        *dst.add(i) = ch;
        i += 1;
    }
    *dst.add(i) = 0;
}

#[cfg_attr(feature = "harness", no_mangle)]
#[inline(never)]
pub(crate) unsafe extern "system" fn str_copy(dst: *mut u16, cap: usize, src: *const u16) {
    str_copy_n(dst, cap, if !src.is_null() { src } else { w!("") }, usize::MAX);
}

#[inline(never)]
pub(crate) unsafe fn str_cat(dst: *mut u16, cap: usize, src: *const u16) {
    let used: usize = wide_len_bounded(dst, cap);
    if used < cap {
        str_copy(dst.add(used), cap - used, src);
    }
}

pub(crate) unsafe fn str_trim_chars(text: *mut u16, chars: *const u16) {
    let mut start: usize = 0;
    let mut end: usize = wide_len(text);
    while (start < end) && !wide_find(chars, *text.add(start)).is_null() {
        start += 1;
    }
    while (end > start) && !wide_find(chars, *text.add(end - 1)).is_null() {
        end -= 1;
    }
    if start != 0 {
        move_bytes(text, text.add(start), (end - start) * size_of::<u16>());
    }
    *text.add(end - start) = 0;
}

#[inline(never)]
pub(crate) unsafe fn str_trim(text: *mut u16) {
    let mut start: usize = 0;
    let mut end: usize = wide_len(text);
    while (start < end) && is_space(*text.add(start)) {
        start += 1;
    }
    while (end > start) && is_space(*text.add(end - 1)) {
        end -= 1;
    }
    if start != 0 {
        move_bytes(text, text.add(start), (end - start) * size_of::<u16>());
    }
    *text.add(end - start) = 0;
}

#[inline(never)]
pub(crate) unsafe fn str_ieq(a: *const u16, b: *const u16) -> bool {
    CompareStringOrdinal(a, -1, b, -1, TRUE) == CSTR_EQUAL
}

pub(crate) unsafe fn str_istarts(text: *const u16, prefix: *const u16) -> bool {
    let n: usize = wide_len(prefix);
    (wide_len_bounded(text, n) == n) && (CompareStringOrdinal(text, n as i32, prefix, n as i32, TRUE) == CSTR_EQUAL)
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn str_iends(text: *const u16, suffix: *const u16) -> bool {
    let n: usize = wide_len(suffix);
    let length: usize = wide_len(text);
    (length >= n) && (CompareStringOrdinal(text.add(length).sub(n), n as i32, suffix, n as i32, TRUE) == CSTR_EQUAL)
}

#[cfg_attr(feature = "harness", no_mangle)]
#[cfg_attr(not(feature = "harness"), inline)]
pub(crate) unsafe extern "system" fn str_blank(mut text: *const u16) -> bool {
    while *text != 0 {
        if !is_space(*text) {
            return false;
        }
        text = text.add(1);
    }
    true
}

pub(crate) unsafe fn str_has_control(mut text: *const u16) -> bool {
    while *text != 0 {
        if (*text < 0x20) || ((*text >= 0x7F) && (*text <= 0x9F)) {
            return true;
        }
        text = text.add(1);
    }
    false
}

pub(crate) unsafe fn str_ifind(text: *const u16, needle: *const u16) -> *const u16 {
    let n: usize = wide_len(needle);
    if n == 0 {
        return text;
    }
    let length: usize = wide_len(text);
    if length < n {
        return null();
    }
    let last: *const u16 = text.add(length - n);
    {
        let mut p: *const u16 = text;
        while p <= last {
            if CompareStringOrdinal(p, n as i32, needle, n as i32, TRUE) == CSTR_EQUAL {
                return p;
            }
            p = p.add(1);
        }
    }
    null()
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn sb_init(sb: *mut StrBuf) {
    (*sb).cap = 256;
    (*sb).len = 0;
    (*sb).p = xmalloc::<u16>((*sb).cap * size_of::<u16>());
    *(*sb).p = 0;
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn sb_free(sb: *mut StrBuf) {
    release((*sb).p);
    (*sb).p = null_mut();
    (*sb).len = {
        (*sb).cap = 0;
        (*sb).cap
    };
}

unsafe fn sb_reserve(sb: *mut StrBuf, extra: usize) {
    if (((*sb).len + extra) + 1) <= (*sb).cap {
        return;
    }
    if (*sb).cap == 0 {
        (*sb).cap = 256;
    }
    while (((*sb).len + extra) + 1) > (*sb).cap {
        (*sb).cap *= 2;
    }
    (*sb).p = xrealloc::<u16>((*sb).p, (*sb).cap * size_of::<u16>());
}

// UTF-8 needs at most one UTF-16 unit per byte, plus the terminator.
#[inline(never)]
pub(crate) unsafe fn sb_append_str(sb: *mut StrBuf, text: &str) {
    sb_reserve(sb, text.len());
    let tail = (*sb).p.add((*sb).len);
    write_message(tail, text.len() + 1, text);
    (*sb).len += wide_len(tail);
}

#[cfg_attr(feature = "harness", no_mangle)]
#[inline(never)]
pub(crate) unsafe extern "system" fn sb_append_n(sb: *mut StrBuf, text: *const u16, count: usize) {
    sb_reserve(sb, count);
    copy_bytes((*sb).p.add((*sb).len), text, count * size_of::<u16>());
    (*sb).len += count;
    *(*sb).p.add((*sb).len) = 0;
}

#[cfg_attr(feature = "harness", no_mangle)]
#[inline(never)]
pub(crate) unsafe extern "system" fn sb_append(sb: *mut StrBuf, text: *const u16) {
    sb_append_n(sb, text, wide_len(text));
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn sb_append_ch(sb: *mut StrBuf, mut ch: u16) {
    sb_append_n(sb, &raw mut ch, 1);
}

// JSON and XML are mostly ASCII. Widen 16 nonzero ASCII bytes per step,
// then let Windows validate and decode the remainder at a character boundary.
#[inline]
pub(crate) unsafe fn decode_utf8_strict(text: *const u8, length: usize, dst: *mut u16) -> usize {
    if (text.is_null() || (length == 0)) || (length > i32::MAX as usize) {
        return 0;
    }
    let mut i: usize = 0;
    let zero: __m128i = _mm_setzero_si128();
    while (length - i) >= 16 {
        let bytes: __m128i = _mm_loadu_si128(text.add(i).cast::<__m128i>());
        if _mm_movemask_epi8(_mm_cmpgt_epi8(bytes, zero)) != 0xffff {
            break;
        }
        _mm_storeu_si128(dst.add(i).cast::<__m128i>(), _mm_unpacklo_epi8(bytes, zero));
        _mm_storeu_si128(dst.add(i).add(8).cast::<__m128i>(), _mm_unpackhi_epi8(bytes, zero));
        i += 16;
    }
    while (i < length) && (*text.add(i) < 128) {
        if *text.add(i) == 0 {
            return 0;
        }
        *dst.add(i) = (*text.add(i)) as u16;
        i += 1;
    }
    if i < length {
        let left: i32 = (length - i) as i32;
        if !memchr(text.add(i).cast::<void>(), 0, left as usize).is_null() {
            return 0;
        }
        let count: i32 = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, text.add(i), left, dst.add(i), left);
        if count == 0 {
            return 0;
        }
        i += count as usize;
    }
    *dst.add(i) = 0;
    i
}

pub(crate) unsafe fn valid_utf16(text: *const u16, length: usize) -> bool {
    {
        let mut i: usize = 0;
        while i < length {
            let ch: u16 = *text.add(i);
            if ch == 0 {
                return false;
            }
            if !(0xd800..=0xdfff).contains(&ch) {
                i += 1;
                continue;
            }
            if (((ch > 0xdbff)
                || ({
                    i += 1;
                    i
                } == length))
                || (*text.add(i) < 0xdc00))
                || (*text.add(i) > 0xdfff)
            {
                return false;
            }
            i += 1;
        }
    }
    true
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn utf8_to_wide(text: *const u8, mut length: i32) -> *mut u16 {
    if length < 0 {
        length = byte_len(text) as i32;
    }
    let needed: i32 = if length != 0 { MultiByteToWideChar(CP_UTF8, 0, text, length, null_mut(), 0) } else { 0 };
    let wide: *mut u16 = xmalloc::<u16>((needed as usize + 1) * size_of::<u16>());
    if needed != 0 {
        MultiByteToWideChar(CP_UTF8, 0, text, length, wide, needed);
    }
    *wide.add(needed as usize) = 0;
    wide
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn wide_to_utf8(text: *const u16, length: *mut usize) -> *mut u8 {
    let count: i32 = wide_len(text) as i32;
    let needed: i32 = if count != 0 {
        WideCharToMultiByte(CP_UTF8, 0, text, count, null_mut(), 0, null(), null_mut())
    } else {
        0
    };
    let utf8: *mut u8 = xmalloc::<u8>(needed as usize + 1);
    if needed != 0 {
        WideCharToMultiByte(CP_UTF8, 0, text, count, utf8, needed, null(), null_mut());
    }
    *utf8.add(needed as usize) = 0;
    if !length.is_null() {
        *length = needed as usize;
    }
    utf8
}

// All data files are synchronous, ordinary disk files. Keep sharing flags
// compatible with the services that update their settings while we read.
pub(crate) struct InputFile(*mut void);

impl InputFile {
    pub(crate) unsafe fn open(path: *const u16) -> Result<Self, i32> {
        Self::open_shared(path, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE)
    }

    pub(crate) unsafe fn lock_installer(path: *const u16) -> Result<Self, i32> {
        Self::open_shared(path, FILE_SHARE_READ)
    }

    unsafe fn open_shared(path: *const u16, share: u32) -> Result<Self, i32> {
        let file = CreateFileW(path, GENERIC_READ, share, null(), OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, null_mut());
        if file != INVALID_HANDLE_VALUE {
            return Ok(Self(file));
        }
        Err(match GetLastError() {
            ERROR_FILE_NOT_FOUND | ERROR_PATH_NOT_FOUND => FR_MISSING,
            _ => FR_ERROR,
        })
    }

    pub(crate) fn size(&self, limit: usize) -> Result<usize, i32> {
        let mut size = 0;
        if unsafe { GetFileSizeEx(self.0, &raw mut size) } == 0 || size < 0 {
            return Err(FR_ERROR);
        }
        if size as usize > limit {
            return Err(FR_TOO_LARGE);
        }
        Ok(size as usize)
    }

    pub(crate) fn seek(&self, pos: usize) -> bool {
        unsafe { SetFilePointerEx(self.0, pos as i64, null_mut(), FILE_BEGIN) != 0 }
    }

    pub(crate) unsafe fn read(&self, dst: *mut u8, capacity: usize) -> Result<usize, i32> {
        let mut n = 0;
        let count = capacity.min(u32::MAX as usize) as u32;
        if ReadFile(self.0, dst, count, &raw mut n, null_mut()) == 0 {
            return Err(FR_ERROR);
        }
        Ok(n as usize)
    }
}

impl Drop for InputFile {
    fn drop(&mut self) {
        // SAFETY: only a successful open constructs this owner.
        unsafe {
            CloseHandle(self.0);
        }
    }
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn file_read_all(
    path: *const u16,
    max_bytes: usize,
    data: *mut *mut u8,
    length: *mut usize,
) -> i32 {
    *data = null_mut();
    *length = 0;
    let file = match InputFile::open(path) {
        Ok(file) => file,
        Err(status) => return status,
    };
    // Most configuration files fit in one read. A synchronous short disk
    // read signals EOF. Read one byte beyond a small limit to detect overflow.
    let first = max_bytes.min(4095) + 1;
    let mut buffer = xmalloc::<u8>(first + 2);
    let read = (|| {
        let mut total = file.read(buffer, first)?;
        if total > max_bytes {
            return Err(FR_TOO_LARGE);
        }
        if total == first {
            let size = file.size(max_bytes)?;
            if size > total {
                buffer = xrealloc(buffer, size + 2);
                while total < size {
                    let n = file.read(buffer.add(total), size - total)?;
                    if n == 0 {
                        break;
                    }
                    total += n;
                }
            }
        }
        Ok(total)
    })();
    match read {
        Ok(total) => {
            buffer.add(total).write_bytes(0, 2);
            *data = buffer;
            *length = total;
            FR_OK
        }
        Err(status) => {
            release(buffer);
            status
        }
    }
}

unsafe fn write_handle(file: *mut void, data: *const void, mut length: usize) -> bool {
    let mut bytes: *const u8 = data.cast::<u8>();
    while length != 0 {
        let chunk: u32 = if length > 0x100000 { 0x100000 } else { length as u32 };
        let mut written: u32 = 0;
        if (WriteFile(file, bytes, chunk, &raw mut written, null_mut()) == 0) || (written == 0) {
            return false;
        }
        bytes = bytes.add(written as usize);
        length -= written as usize;
    }
    true
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn file_write_all(path: *const u16, data: *const void, length: usize) -> bool {
    let file: *mut void =
        CreateFileW(path, GENERIC_WRITE, 0, null(), CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, null_mut());
    if file == INVALID_HANDLE_VALUE {
        return false;
    }
    let ok: bool = write_handle(file, data, length);
    let error: u32 = GetLastError();
    CloseHandle(file);
    SetLastError(error);
    ok
}

// Keep one previous file. If rotation fails, skip the entry instead of
// growing a locked log. This is also called by the crash filter.
pub(crate) unsafe fn file_append_rotated(
    path: *const u16,
    previous: *const u16,
    data: *const void,
    length: usize,
    limit: usize,
) -> bool {
    if length > limit {
        return false;
    }
    let mut info: WIN32_FILE_ATTRIBUTE_DATA = zeroed();
    if GetFileAttributesExW(path, GetFileExInfoStandard, (&raw mut info).cast::<void>()) != 0 {
        let size: u64 = ((info.nFileSizeHigh as u64) << 32) | info.nFileSizeLow as u64;
        if (size as usize > (limit - length)) && (MoveFileExW(path, previous, MOVEFILE_REPLACE_EXISTING) == 0) {
            return false;
        }
    } else if GetLastError() != ERROR_FILE_NOT_FOUND {
        return false;
    }

    let file: *mut void = CreateFileW(
        path,
        FILE_APPEND_DATA,
        FILE_SHARE_READ,
        null(),
        OPEN_ALWAYS,
        FILE_ATTRIBUTE_NORMAL,
        null_mut(),
    );
    if file == INVALID_HANDLE_VALUE {
        return false;
    }
    let ok: bool = write_handle(file, data, length);
    CloseHandle(file);
    ok
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn file_exists(path: *const u16) -> bool {
    let attributes: u32 = GetFileAttributesW(path);
    (attributes != INVALID_FILE_ATTRIBUTES) && ((attributes & FILE_ATTRIBUTE_DIRECTORY) == 0)
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn dir_exists(path: *const u16) -> bool {
    let attributes: u32 = GetFileAttributesW(path);
    (attributes != INVALID_FILE_ATTRIBUTES) && ((attributes & FILE_ATTRIBUTE_DIRECTORY) != 0)
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn dir_create(path: *const u16) -> bool {
    if *path == 0 {
        return false;
    }
    if dir_exists(path) {
        return true;
    }
    let result: i32 = SHCreateDirectoryExW(null_mut(), path, null());
    result as u32 == ERROR_SUCCESS
        || (matches!(result as u32, ERROR_ALREADY_EXISTS | ERROR_FILE_EXISTS) && dir_exists(path))
}

// The only protected files are the newest installer logs. Keep that
// small set while enumerating, even if a directory has thousands of files.
pub(crate) unsafe fn files_prune(folder: *const u16, pattern: *const u16, keep: usize, min_age_hours: i32) -> i32 {
    #[derive(Clone, Copy)]
    struct File {
        name: [u16; MAX_PATH as usize],
        written: i64,
    }

    let mut path = [0; PATHN];
    path_join(path.as_mut_ptr(), PATHN, folder, pattern);
    if path[0] == 0 {
        return 0;
    }
    let prefix = path_filename(path.as_ptr()).offset_from_unsigned(path.as_ptr());
    let mut newest = [File { name: [0; MAX_PATH as usize], written: 0 }; INSTALLER_LOGS_KEPT];
    let Some(newest) = newest.get_mut(..keep) else { return 0 };
    let mut retained = 0;
    let mut deleted = 0;
    let mut found = WIN32_FIND_DATAW::default();
    let search = FindFirstFileW(path.as_ptr(), &raw mut found);
    if search == INVALID_HANDLE_VALUE {
        return 0;
    }
    let cutoff = time_now() - min_age_hours as i64 * TICKS_PER_HOUR;
    loop {
        if found.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY == 0 {
            let mut file = File {
                name: found.cFileName,
                written: ((found.ftLastWriteTime.dwHighDateTime as i64) << 32)
                    | found.ftLastWriteTime.dwLowDateTime as i64,
            };
            if retained < keep {
                newest[retained] = file;
                retained += 1;
            } else {
                if let Some(oldest) = newest.iter_mut().min_by_key(|entry| entry.written) {
                    if file.written > oldest.written {
                        core::mem::swap(&mut file, oldest);
                    }
                }
                // Delete only a complete name, never a truncated path.
                let name = terminated(&file.name);
                if file.written <= cutoff && name.len() < PATHN - prefix {
                    path[prefix..prefix + name.len()].copy_from_slice(name);
                    path[prefix + name.len()] = 0;
                    deleted += i32::from(DeleteFileW(path.as_ptr()) != 0);
                }
            }
        }
        if FindNextFileW(search, &raw mut found) == 0 {
            break;
        }
    }
    FindClose(search);
    deleted
}

#[cfg_attr(feature = "harness", no_mangle)]
#[inline(never)]
pub(crate) unsafe extern "system" fn path_join(dst: *mut u16, cap: usize, a: *const u16, mut b: *const u16) {
    let cap = cap.min(PATHN);
    if cap == 0 {
        return;
    }
    while (*b == b'\\' as u16) || (*b == b'/' as u16) {
        b = b.add(1);
    }
    // Never let a failed parent lookup or a truncated name select another file.
    let length = wide_len_bounded(a, cap);
    let separator = length != 0 && *a.add(length - 1) != b'/' as u16 && *a.add(length - 1) != b'\\' as u16;
    let prefix = length + usize::from(separator);
    let name = wide_len_bounded(b, cap);
    if length == 0 || prefix + name >= cap {
        *dst = 0;
        return;
    }
    // Either input may share the output buffer.
    let mut joined = [0; PATHN];
    core::ptr::copy_nonoverlapping(a, joined.as_mut_ptr(), length);
    if separator {
        joined[length] = b'\\' as u16;
    }
    core::ptr::copy_nonoverlapping(b, joined.as_mut_ptr().add(prefix), name);
    core::ptr::copy_nonoverlapping(joined.as_ptr(), dst, prefix + name + 1);
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn path_filename(path: *const u16) -> *const u16 {
    let mut name: *const u16 = path;
    {
        let mut p: *const u16 = path;
        while *p != 0 {
            if ((*p == b'\\' as u16) || (*p == b'/' as u16)) || (*p == b':' as u16) {
                name = p.add(1);
            }
            p = p.add(1);
        }
    }
    name
}

#[cfg_attr(feature = "harness", no_mangle)]
#[inline(never)]
pub(crate) unsafe extern "system" fn path_dirname(dst: *mut u16, cap: usize, path: *const u16) {
    let name: *const u16 = path_filename(path);
    let mut length: usize = name.offset_from(path) as usize;
    // Keep the separator of a drive root ("C:\"), drop it otherwise.
    if (length > 3) && ((*path.add(length - 1) == b'\\' as u16) || (*path.add(length - 1) == b'/' as u16)) {
        length -= 1;
    }
    let mut result: [u16; PATHN] = [0; PATHN];
    str_copy_n(result.as_mut_ptr(), PATHN, path, length);
    str_copy(dst, cap, result.as_ptr());
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn path_change_extension(
    dst: *mut u16,
    cap: usize,
    path: *const u16,
    extension: *const u16,
) {
    let mut result: [u16; PATHN] = [0; PATHN];
    str_copy(result.as_mut_ptr(), PATHN, path);
    let name: *mut u16 = path_filename(result.as_ptr()) as *mut u16;
    let dot: *mut u16 = wide_find_last(name, b'.' as u16);
    if !dot.is_null() {
        *dot = 0;
    }
    str_cat(result.as_mut_ptr(), PATHN, extension);
    str_copy(dst, cap, result.as_ptr());
}

pub(crate) unsafe fn path_is_absolute(path: *const u16) -> bool {
    if path.is_null() || (*path == 0) {
        return false;
    }
    let sep0: bool = (*path == b'\\' as u16) || (*path == b'/' as u16);
    if sep0 {
        return ((*path.add(1) == b'\\' as u16) || (*path.add(1) == b'/' as u16)) || (*path.add(1) == b'?' as u16);
    }
    ((is_alpha(*path) && (*path < 128)) && (*path.add(1) == b':' as u16))
        && ((*path.add(2) == b'\\' as u16) || (*path.add(2) == b'/' as u16))
}

unsafe fn full_path(path: *const u16, dst: *mut u16, cap: u32) -> bool {
    let mut length: u32 = GetFullPathNameW(path, cap, dst, null_mut());
    if (length == 0) || (length >= cap) {
        return false;
    }
    while (length > 3)
        && ((*dst.add((length - 1) as usize) == b'\\' as u16) || (*dst.add((length - 1) as usize) == b'/' as u16))
    {
        *dst.add({
            length -= 1;
            length
        } as usize) = 0;
    }
    true
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn path_same(a: *const u16, b: *const u16) -> bool {
    let mut full_a: [u16; PATHN] = [0; PATHN];
    let mut full_b: [u16; PATHN] = [0; PATHN];
    (((path_is_absolute(a) && path_is_absolute(b)) && full_path(a, full_a.as_mut_ptr(), PATHN as u32))
        && full_path(b, full_b.as_mut_ptr(), PATHN as u32))
        && str_ieq(full_a.as_ptr(), full_b.as_ptr())
}

unsafe fn special_folder(csidl: i32, dst: *mut u16, cap: usize) {
    let mut path: [u16; MAX_PATH as usize] = [0; MAX_PATH as usize];
    SHGetFolderPathW(null_mut(), csidl, null_mut(), SHGFP_TYPE_CURRENT as u32, path.as_mut_ptr());
    str_copy(dst, cap, path.as_ptr());
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn folder_local_app_data(dst: *mut u16, cap: usize) {
    special_folder(CSIDL_LOCAL_APPDATA as i32, dst, cap);
}

pub(crate) unsafe fn folder_program_data(dst: *mut u16, cap: usize) {
    special_folder(CSIDL_COMMON_APPDATA as i32, dst, cap);
}

pub(crate) unsafe fn folder_system(dst: *mut u16, cap: usize) {
    special_folder(CSIDL_SYSTEM as i32, dst, cap);
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn app_data_directory(dst: *mut u16, cap: usize) {
    if app_is_development() {
        // Development builds can keep their settings away from the real ones.
        let mut override_path: [u16; PATHN] = [0; PATHN];
        let length: u32 = GetEnvironmentVariableW(w!("MCU_DEV_DATA"), override_path.as_mut_ptr(), PATHN as u32);
        if (length != 0) && ((length as usize) < PATHN) {
            str_copy(dst, cap, override_path.as_ptr());
            return;
        }
    }
    let mut base: [u16; PATHN] = [0; PATHN];
    folder_local_app_data(base.as_mut_ptr(), PATHN);
    if app_is_development() {
        path_join(dst, cap, base.as_ptr(), w!("MediaCenterUpdater.Dev"));
    } else {
        path_join(dst, cap, base.as_ptr(), w!("MediaCenterUpdater"));
    }
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn app_exe_path(dst: *mut u16, cap: usize) {
    let mut path: [u16; PATHN] = [0; PATHN];
    let length = GetModuleFileNameW(null_mut(), path.as_mut_ptr(), PATHN as u32) as usize;
    if length == 0 || length >= PATHN.min(cap) {
        path[0] = 0;
    }
    str_copy(dst, cap, path.as_ptr());
}

pub(crate) unsafe fn app_exe_directory(dst: *mut u16, cap: usize) {
    let mut path: [u16; PATHN] = [0; PATHN];
    app_exe_path(path.as_mut_ptr(), PATHN);
    path_dirname(dst, cap, path.as_ptr());
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn time_now() -> i64 {
    let mut now: FILETIME = zeroed();
    GetSystemTimeAsFileTime(&raw mut now);
    (((now.dwHighDateTime as u64) << 32) | now.dwLowDateTime as u64) as i64
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn time_from_parts(parts: *const SYSTEMTIME) -> i64 {
    let mut time: FILETIME = zeroed();
    if SystemTimeToFileTime(parts, &raw mut time) == 0 {
        return 0;
    }
    (((time.dwHighDateTime as u64) << 32) | time.dwLowDateTime as u64) as i64
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn time_to_parts(ticks: i64, parts: *mut SYSTEMTIME) {
    let mut time: FILETIME = FILETIME {
        dwLowDateTime: (ticks as u64 & 0xFFFFFFFF) as u32,
        dwHighDateTime: ((ticks as u64) >> 32) as u32,
    };
    if FileTimeToSystemTime(&raw mut time, parts) == 0 {
        set_bytes(parts, 0, size_of::<SYSTEMTIME>());
    }
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn time_to_local(ticks: i64, local: *mut SYSTEMTIME) {
    let mut utc: SYSTEMTIME = zeroed();
    time_to_parts(ticks, &raw mut utc);
    if SystemTimeToTzSpecificLocalTimeEx(null(), &raw mut utc, local) == 0 {
        *local = utc;
    }
}

// Local wall time can name zero, one or two instants at a clock change.
// Confirm both candidate offsets by converting back with the system's rules.
pub(crate) fn utc_instants(local: &SYSTEMTIME) -> [Option<i64>; 2] {
    let mut zone = TIME_ZONE_INFORMATION::default();
    // SAFETY: the system writes to the local structure and a null zone
    // selects the current Windows time zone.
    unsafe {
        if GetTimeZoneInformationForYear(local.wYear, null(), &raw mut zone) == 0 {
            GetTimeZoneInformation(&raw mut zone);
        }
    }
    let offsets = [zone.Bias + zone.StandardBias, zone.Bias + zone.DaylightBias];
    let candidates = if zone.StandardDate.wMonth != 0 && offsets[0] != offsets[1] { 2 } else { 1 };
    let wall = SYSTEMTIME { wSecond: 0, wMilliseconds: 0, ..*local };
    let wall_ticks = unsafe { time_from_parts(&wall) };
    let mut result = [None; 2];
    for &bias in &offsets[..candidates] {
        let utc = wall_ticks + i64::from(bias) * TICKS_PER_MINUTE;
        let mut back = SYSTEMTIME::default();
        unsafe { time_to_local(utc, &raw mut back) };
        if (back.wYear, back.wMonth, back.wDay, back.wHour, back.wMinute)
            == (wall.wYear, wall.wMonth, wall.wDay, wall.wHour, wall.wMinute)
        {
            match result[0] {
                None => result[0] = Some(utc),
                Some(first) => result = [Some(utc.min(first)), Some(utc.max(first))],
            }
        }
    }
    result
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn dto_from_ticks(ticks: i64) -> DateTimeOffset {
    let mut local: SYSTEMTIME = zeroed();
    time_to_local(ticks, &raw mut local);
    let difference: i64 = time_from_parts(&raw mut local) - ticks;
    let half: i64 = TICKS_PER_MINUTE / 2;
    let value: DateTimeOffset = DateTimeOffset {
        has: true,
        ticks,
        offset_minutes: ((difference + if difference >= 0 { half } else { -half }) / TICKS_PER_MINUTE) as i32,
    };
    value
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn dto_now() -> DateTimeOffset {
    dto_from_ticks(time_now())
}

// Parse the saved ISO date and offset, retaining .NET's 100 ns precision.
pub(crate) fn date_time(mut input: &[u16]) -> Option<DateTimeOffset> {
    #[inline]
    fn digits<const N: usize>(input: &mut &[u16]) -> Option<u16> {
        let (head, tail) = input.split_first_chunk::<N>()?;
        let mut n = 0;
        for &ch in head {
            let digit = ch.wrapping_sub(b'0' as u16);
            if digit > 9 {
                return None;
            }
            n = n * 10 + digit;
        }
        *input = tail;
        Some(n)
    }

    let year = digits::<4>(&mut input)?;
    input = input.strip_prefix(&[b'-' as u16])?;
    let month = digits::<2>(&mut input)?;
    input = input.strip_prefix(&[b'-' as u16])?;
    let day = digits::<2>(&mut input)?;
    let (&separator, rest) = input.split_first()?;
    if separator != b'T' as u16 && separator != b't' as u16 {
        return None;
    }
    input = rest;
    let hour = digits::<2>(&mut input)?;
    input = input.strip_prefix(&[b':' as u16])?;
    let minute = digits::<2>(&mut input)?;
    let mut second = 0;
    if let Some(rest) = input.strip_prefix(&[b':' as u16]) {
        input = rest;
        second = digits::<2>(&mut input)?;
    }

    let mut fraction = 0;
    if let Some(rest) = input.strip_prefix(&[b'.' as u16]) {
        input = rest;
        let mut scale = TICKS_PER_SECOND;
        while let Some((&ch, rest)) = input.split_first() {
            let digit = ch.wrapping_sub(b'0' as u16);
            if digit > 9 {
                break;
            }
            scale /= 10;
            fraction += scale * digit as i64;
            input = rest;
        }
        if scale == TICKS_PER_SECOND {
            return None;
        }
    }

    let time = SYSTEMTIME {
        wYear: year,
        wMonth: month,
        wDayOfWeek: 0,
        wDay: day,
        wHour: hour,
        wMinute: minute,
        wSecond: second,
        wMilliseconds: 0,
    };
    // SAFETY: Windows validates all calendar fields and initializes the output on success.
    let mut file_time = FILETIME::default();
    if unsafe { SystemTimeToFileTime(&time, &raw mut file_time) } == 0 {
        return None;
    }
    let wall = ((file_time.dwHighDateTime as i64) << 32) | file_time.dwLowDateTime as i64;
    let offset_minutes = match input {
        [90 | 122] => 0, // Z or z
        [sign @ (43 | 45), tail @ ..] => {
            input = tail;
            let hours = digits::<2>(&mut input)? as i32;
            input = input.strip_prefix(&[b':' as u16])?;
            let minutes = digits::<2>(&mut input)? as i32;
            if !input.is_empty() || minutes >= 60 || hours * 60 + minutes > 14 * 60 {
                return None;
            }
            let offset = hours * 60 + minutes;
            if *sign == b'-' as u16 {
                -offset
            } else {
                offset
            }
        }
        [] => {
            // An offset-free time is local. Use the first valid UTC mapping if ambiguous.
            let utc = utc_instants(&time)[0]?;
            ((wall - utc) / TICKS_PER_MINUTE) as i32
        }
        _ => return None,
    };
    Some(DateTimeOffset {
        has: true,
        ticks: wall + fraction - offset_minutes as i64 * TICKS_PER_MINUTE,
        offset_minutes,
    })
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn dto_parse(text: *const u16, out: *mut DateTimeOffset) -> bool {
    if text.is_null() || out.is_null() {
        return false;
    }
    let Some(value) = date_time(core::slice::from_raw_parts(text, wide_len(text))) else {
        return false;
    };
    out.write(value);
    true
}

pub(crate) unsafe fn dto_format(value: *const DateTimeOffset, dst: *mut u16, cap: usize) {
    let wall: i64 = (*value).ticks + ((*value).offset_minutes as i64 * TICKS_PER_MINUTE);
    let mut parts: SYSTEMTIME = zeroed();
    time_to_parts(wall, &raw mut parts);
    let offset: i32 = if (*value).offset_minutes < 0 { -(*value).offset_minutes } else { (*value).offset_minutes };
    wide_format(
        dst,
        cap,
        &[
            Padded(parts.wYear as u32, 4),
            Text(w!("-")),
            Padded(parts.wMonth as u32, 2),
            Text(w!("-")),
            Padded(parts.wDay as u32, 2),
            Text(w!("T")),
            Padded(parts.wHour as u32, 2),
            Text(w!(":")),
            Padded(parts.wMinute as u32, 2),
            Text(w!(":")),
            Padded(parts.wSecond as u32, 2),
            Text(w!(".")),
            Padded(((wall % TICKS_PER_SECOND) as i32) as u32, 7),
            Unit(if (*value).offset_minutes < 0 { b'-' as u16 } else { b'+' as u16 }),
            Padded((offset / 60) as u32, 2),
            Text(w!(":")),
            Padded((offset % 60) as u32, 2),
        ],
    );
}

pub(crate) unsafe fn time_format_local(
    ticks: i64,
    date_format: *const u16,
    joiner: *const u16,
    time_format: *const u16,
    dst: *mut u16,
    cap: usize,
) {
    let mut local: SYSTEMTIME = zeroed();
    time_to_local(ticks, &raw mut local);
    let mut date: [u16; 80] = [0; 80];
    let mut time: [u16; 80] = [0; 80];
    GetDateFormatEx(null(), 0, &raw mut local, date_format, date.as_mut_ptr(), 80, null());
    GetTimeFormatEx(null(), 0, &raw mut local, time_format, time.as_mut_ptr(), 80);
    wide_format(dst, cap, &[Text(date.as_ptr()), Text(joiner), Text(time.as_ptr())]);
}
