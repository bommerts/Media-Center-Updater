//! Native Windows text is UTF-16. Inputs are NUL-terminated unless a length
//! is supplied. Outputs always reserve space for a terminator.
use crate::*;

#[inline]
pub(crate) fn terminated(buf: &[u16]) -> &[u16] {
    &buf[..buf.iter().position(|&ch| ch == 0).unwrap_or(buf.len())]
}

#[inline]
pub(crate) unsafe fn wide_len(s: *const u16) -> usize {
    let mut p = s;
    while *p != 0 {
        p = p.add(1);
    }
    p.offset_from_unsigned(s)
}

#[inline(never)]
pub(crate) unsafe fn wide_len_bounded(s: *const u16, cap: usize) -> usize {
    for i in 0..cap {
        if *s.add(i) == 0 {
            return i;
        }
    }
    cap
}

#[inline(never)]
pub(crate) unsafe fn byte_len(s: *const u8) -> usize {
    let mut p = s;
    while *p != 0 {
        p = p.add(1);
    }
    p.offset_from_unsigned(s)
}

#[inline(never)]
pub(crate) unsafe fn wide_cmp(mut a: *const u16, mut b: *const u16) -> i32 {
    while *a == *b && *a != 0 {
        a = a.add(1);
        b = b.add(1);
    }
    *a as i32 - *b as i32
}
#[inline]
pub(crate) unsafe fn wide_cmp_n(a: *const u16, b: *const u16, len: usize) -> i32 {
    for i in 0..len {
        let x = *a.add(i);
        let y = *b.add(i);
        if x != y || x == 0 {
            return x as i32 - y as i32;
        }
    }
    0
}
pub(crate) unsafe fn wide_icmp(a: *const u16, b: *const u16) -> i32 {
    CompareStringOrdinal(a, -1, b, -1, 1) - CSTR_EQUAL
}
pub(crate) unsafe fn wide_find(mut s: *const u16, ch: u16) -> *mut u16 {
    while *s != ch {
        if *s == 0 {
            return null_mut();
        }
        s = s.add(1);
    }
    s.cast_mut()
}
pub(crate) unsafe fn wide_find_last(mut s: *const u16, ch: u16) -> *mut u16 {
    let mut last = null_mut();
    loop {
        if *s == ch {
            last = s.cast_mut();
        }
        if *s == 0 {
            return last;
        }
        s = s.add(1);
    }
}
pub(crate) unsafe fn wide_fill(s: *mut u16, ch: u16, len: usize) {
    core::slice::from_raw_parts_mut(s, len).fill(ch);
}
pub(crate) unsafe fn wide_find_any(s: *const u16, chars: *const u16) -> *mut u16 {
    let p = s.add(wide_span(s, chars));
    if *p == 0 {
        null_mut()
    } else {
        p.cast_mut()
    }
}
#[inline]
pub(crate) unsafe fn wide_span(mut s: *const u16, chars: *const u16) -> usize {
    let start = s;
    while *s != 0 && wide_find(chars, *s).is_null() {
        s = s.add(1);
    }
    s.offset_from_unsigned(start)
}
pub(crate) unsafe fn wide_contains(mut s: *const u16, pattern: *const u16) -> *mut u16 {
    let n = wide_len(pattern);
    if n == 0 {
        return s.cast_mut();
    }
    while *s != 0 {
        if *s == *pattern && wide_cmp_n(s, pattern, n) == 0 {
            return s.cast_mut();
        }
        s = s.add(1);
    }
    null_mut()
}

pub(crate) unsafe fn wide_token(mut text: *mut u16, delims: *const u16, context: *mut *mut u16) -> *mut u16 {
    if text.is_null() {
        text = *context;
    }
    if text.is_null() {
        return text;
    }
    while *text != 0 && !wide_find(delims, *text).is_null() {
        text = text.add(1);
    }
    if *text == 0 {
        *context = text;
        return null_mut();
    }
    let end = text.add(wide_span(text, delims));
    if *end != 0 {
        *end = 0;
        *context = end.add(1);
    } else {
        *context = end;
    }
    text
}

#[inline]
pub(crate) fn is_space(ch: u16) -> bool {
    matches!(ch, 9..=13 | 32)
}
pub(crate) fn is_alpha(ch: u16) -> bool {
    ch < 128 && (ch as u8).is_ascii_alphabetic()
}

// Content-Length must have a value, fit in u64, and contain only decimal digits.
pub(crate) unsafe fn parse_u64(mut p: *const u16) -> u64 {
    if *p == 0 {
        return u64::MAX;
    }
    let mut value = 0_u64;
    while *p != 0 {
        let d = (*p).wrapping_sub(48);
        if d > 9 {
            return u64::MAX;
        }
        value = value.saturating_mul(10).saturating_add(d as u64);
        p = p.add(1);
    }
    value
}

pub(crate) unsafe fn wide_array<const N: usize>(s: *const u16) -> [u16; N] {
    let mut buf = [0; N];
    str_copy(buf.as_mut_ptr(), N, s);
    buf
}

// Use typed pieces in place of variadic arguments. Fixed labels need no
// formatting pass. The longest number is a 16-digit hexadecimal address.
pub(crate) enum Piece {
    Text(*const u16),
    Number(i32),
    Unsigned(u32),
    Padded(u32, u8),
    Hex(usize, u8),
    Unit(u16),
}
use Piece::*;
impl Piece {
    unsafe fn units<'a>(&'a self, buf: &'a mut [u16; 17]) -> &'a [u16] {
        let (mut n, width, negative, hex) = match *self {
            Text(p) => return if p.is_null() { &[] } else { core::slice::from_raw_parts(p, wide_len(p)) },
            Unit(ref u) => return core::slice::from_ref(u),
            Number(x) => (x.unsigned_abs() as usize, 0, x < 0, false),
            Unsigned(x) => (x as usize, 0, false, false),
            Padded(x, w) => (x as usize, w, false, false),
            Hex(x, w) => (x, w, false, true),
        };
        let mut i = buf.len();
        loop {
            i -= 1;
            let digit = if hex {
                let d = n & 15;
                n >>= 4;
                d
            } else {
                let d = n % 10;
                n /= 10;
                d
            };
            buf[i] = b"0123456789ABCDEF"[digit] as u16;
            if n == 0 && buf.len() - i >= width as usize {
                break;
            }
        }
        if negative {
            i -= 1;
            buf[i] = 45;
        }
        &buf[i..]
    }
}

#[inline(never)]
pub(crate) unsafe fn wide_format(dst: *mut u16, cap: usize, parts: &[Piece]) {
    if cap == 0 {
        return;
    }
    let mut pos = 0;
    let mut digits = [0; 17];
    for part in parts {
        let text = part.units(&mut digits);
        let count = text.len().min(cap - 1 - pos);
        core::ptr::copy(text.as_ptr(), dst.add(pos), count);
        pos += count;
        if pos + 1 == cap {
            break;
        }
    }
    *dst.add(pos) = 0;
}

#[inline(never)]
pub(crate) unsafe fn sb_format(sb: *mut StrBuf, parts: &[Piece]) {
    let mut digits = [0; 17];
    for part in parts {
        let text = part.units(&mut digits);
        sb_append_n(sb, text.as_ptr(), text.len());
    }
}
#[inline(never)]
pub(crate) unsafe fn report_error_fmt(err: *mut Err, kind: i32, parts: &[Piece]) -> bool {
    if !err.is_null() {
        (*err).kind = kind;
        wide_format((&raw mut (*err).msg).cast(), MSGN, parts);
    }
    false
}
#[inline(never)]
pub(crate) unsafe fn missing_fmt(out: *mut KeyDiscovery, parts: &[Piece]) {
    (*out).found = false;
    (*out).api_key[0] = 0;
    wide_format((&raw mut (*out).message).cast(), MSGN, parts);
}
#[inline(never)]
pub(crate) unsafe fn fail_fmt(dst: *mut u16, cap: usize, parts: &[Piece]) -> i32 {
    wide_format(dst, cap, parts);
    SELF_UPDATE_FAILED
}
#[inline(never)]
pub(crate) unsafe fn usage_set_fmt(out: *mut UsageResult, state: i32, parts: &[Piece]) {
    (*out).state = state;
    wide_format((&raw mut (*out).message).cast(), MSGN, parts);
}

// Keep static messages in the source encoding until they reach a Windows
// control or an output buffer. Only messages with substitutions need Piece.
#[inline(never)]
pub(crate) unsafe fn write_message(dst: *mut u16, cap: usize, text: &str) {
    if cap == 0 {
        return;
    }
    // A UTF-8 byte always takes at most one UTF-16 unit. Reuse the
    // vectorized conversion when even the largest result fits.
    if text.len() < cap && decode_utf8_strict(text.as_ptr(), text.len(), dst) != 0 {
        return;
    }
    let mut end = dst;
    for unit in text.encode_utf16().take(cap - 1) {
        end.write(unit);
        end = end.add(1);
    }
    end.write(0);
}

#[inline(never)]
pub(crate) unsafe fn report_error(err: *mut Err, kind: i32, text: &str) -> bool {
    if !err.is_null() {
        (*err).kind = kind;
        write_message((*err).msg.as_mut_ptr(), MSGN, text);
    }
    false
}

#[inline(never)]
pub(crate) unsafe fn missing(out: *mut KeyDiscovery, text: &str) {
    (*out).found = false;
    (*out).api_key[0] = 0;
    write_message((*out).message.as_mut_ptr(), MSGN, text);
}

#[inline(never)]
pub(crate) unsafe fn fail(dst: *mut u16, cap: usize, text: &str) -> i32 {
    write_message(dst, cap, text);
    SELF_UPDATE_FAILED
}

#[inline(never)]
pub(crate) unsafe fn usage_set(out: *mut UsageResult, state: i32, text: &str) {
    (*out).state = state;
    write_message((*out).message.as_mut_ptr(), MSGN, text);
}
