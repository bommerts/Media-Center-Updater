//! Bounded JSON parsing and escaping. Each document owns one arena.
use crate::*;

const MAX_INPUT: usize = 32 * 1024 * 1024;
const MAX_NODES: usize = 524_288;
const MAX_DEPTH: u32 = 64;
const PADDING: usize = 8;

const QUOTE: u16 = b'"' as u16;
const ESCAPE: u16 = b'\\' as u16;
const OBJECT: u16 = b'{' as u16;
const ARRAY: u16 = b'[' as u16;
const MINUS: u16 = b'-' as u16;

struct Parser<'a> {
    cursor: *mut u16,
    arena: &'a mut Arena,
    remaining: usize,
}

#[inline]
fn is_digit(ch: u16) -> bool {
    ch.wrapping_sub(b'0' as u16) < 10
}

// SAFETY: the parser is private to parse_document. It works on the document's
// own validated UTF-16 copy, with room for a number prefix and eight final zero
// words. A cursor never advances beyond the first NUL. Decoding a JSON string
// can shorten but never lengthen it. Every returned pointer is owned by the arena.
impl Parser<'_> {
    #[inline]
    unsafe fn skip_space(&mut self) {
        while matches!(*self.cursor, 32 | 9 | 10 | 13) {
            self.cursor = self.cursor.add(1);
        }
    }

    #[inline]
    unsafe fn string(&mut self) -> Option<*const u16> {
        let start = self.cursor.add(1);
        let mut p = start;
        loop {
            // SSE2 is available on every x64 target. Detect quotes, escapes
            // and control characters in the same eight UTF-16 code units.
            let words = _mm_loadu_si128(p.cast());
            let special = _mm_or_si128(
                _mm_cmpeq_epi16(words, _mm_set1_epi16(QUOTE as i16)),
                _mm_cmpeq_epi16(words, _mm_set1_epi16(ESCAPE as i16)),
            );
            let low = _mm_subs_epu16(words, _mm_set1_epi16(31));
            let mask = _mm_movemask_epi8(_mm_or_si128(special, _mm_cmpeq_epi16(low, _mm_setzero_si128())));
            if mask != 0 {
                p = p.add((mask.trailing_zeros() / 2) as usize);
                break;
            }
            p = p.add(8);
        }
        if *p == QUOTE {
            *p = 0;
            self.cursor = p.add(1);
        } else {
            self.cursor = unescape(p)?;
        }
        Some(start)
    }

    #[inline]
    unsafe fn number(&mut self) -> Option<*const u16> {
        // Store the spelling one position to the left. This reuses the
        // consumed separator and leaves the next delimiter untouched.
        let mut p = self.cursor;
        let start = p.sub(1);
        if *p == MINUS {
            p = take_unit(p);
        }
        if *p == b'0' as u16 {
            p = take_unit(p);
        } else {
            p = digits(p)?;
        }
        if *p == b'.' as u16 {
            p = digits(take_unit(p))?;
        }
        if *p == b'e' as u16 || *p == b'E' as u16 {
            p = take_unit(p);
            if *p == b'+' as u16 || *p == MINUS {
                p = take_unit(p);
            }
            p = digits(p)?;
        }
        *p.sub(1) = 0;
        self.cursor = p;
        Some(start)
    }

    #[inline(always)]
    unsafe fn value(&mut self, name: *const u16, depth: u32) -> Option<*mut JsonValue> {
        if depth > MAX_DEPTH || self.remaining == 0 {
            return None;
        }
        self.remaining -= 1;
        let ch = *self.cursor;
        let node = arena_alloc(self.arena, size_of::<JsonValue>()).cast::<JsonValue>();
        let mut text = null();
        let kind = match ch {
            OBJECT => JSON_OBJECT,
            ARRAY => JSON_ARRAY,
            QUOTE => {
                text = self.string()?;
                JSON_STRING
            }
            MINUS | 48..=57 => {
                text = self.number()?;
                JSON_NUMBER
            }
            116 if self.literal(w!("true"), 4) => JSON_TRUE,
            102 if self.literal(w!("false"), 5) => JSON_FALSE,
            110 if self.literal(w!("null"), 4) => JSON_NULL,
            _ => return None,
        };
        node.write(JsonValue { kind, name, text, first: null_mut(), next: null_mut(), count: 0 });
        if ch == OBJECT || ch == ARRAY {
            self.container(node, ch == OBJECT, depth)?;
        }
        Some(node)
    }

    #[inline(always)]
    unsafe fn literal(&mut self, word: *const u16, units: usize) -> bool {
        // The padding covers a truncated literal at the end of the input.
        // All three JSON keywords have four or five UTF-16 units.
        let head = self.cursor.cast::<u64>().read_unaligned();
        if head != word.cast::<u64>().read_unaligned() || (units == 5 && *self.cursor.add(4) != *word.add(4)) {
            return false;
        }
        self.cursor = self.cursor.add(units);
        true
    }

    #[inline(never)]
    unsafe fn container(&mut self, parent: *mut JsonValue, object: bool, depth: u32) -> Option<()> {
        let close = if object { b'}' } else { b']' } as u16;
        let mut tail = &raw mut (*parent).first;
        let mut count = 0;
        self.cursor = self.cursor.add(1);
        self.skip_space();
        if *self.cursor != close {
            loop {
                let mut name = null();
                if object {
                    if *self.cursor != QUOTE {
                        return None;
                    }
                    name = self.string()?;
                    self.skip_space();
                    if *self.cursor != b':' as u16 {
                        return None;
                    }
                    self.cursor = self.cursor.add(1);
                    self.skip_space();
                }
                let child = self.value(name, depth + 1)?;
                *tail = child;
                tail = &raw mut (*child).next;
                count += 1;
                self.skip_space();
                if *self.cursor == close {
                    break;
                }
                if *self.cursor != b',' as u16 {
                    return None;
                }
                self.cursor = self.cursor.add(1);
                self.skip_space();
            }
        }
        (*parent).count = count;
        self.cursor = self.cursor.add(1);
        Some(())
    }
}

#[inline]
unsafe fn take_unit(p: *mut u16) -> *mut u16 {
    *p.sub(1) = *p;
    p.add(1)
}

#[inline]
unsafe fn digits(mut p: *mut u16) -> Option<*mut u16> {
    if !is_digit(*p) {
        return None;
    }
    while is_digit(*p) {
        p = take_unit(p);
    }
    Some(p)
}

unsafe fn unicode_escape(p: *const u16) -> Option<u16> {
    let mut value = 0;
    for i in 0..4 {
        let ch = *p.add(i);
        let digit = match ch {
            48..=57 => ch - 48,
            65..=70 => ch - 65 + 10,
            97..=102 => ch - 97 + 10,
            _ => return None,
        };
        value = (value << 4) | digit;
    }
    Some(value)
}

#[inline(never)]
unsafe fn unescape(mut p: *mut u16) -> Option<*mut u16> {
    let mut dst = p;
    while *p != QUOTE {
        let mut ch = *p;
        if ch < 32 {
            return None;
        }
        p = p.add(1);
        if ch == ESCAPE {
            let escaped = *p;
            p = p.add(1);
            ch = match escaped {
                QUOTE | ESCAPE | 47 => escaped,
                98 => 8,
                102 => 12,
                110 => 10,
                114 => 13,
                116 => 9,
                117 => {
                    let code = unicode_escape(p)?;
                    p = p.add(4);
                    match code {
                        0 | 0xdc00..=0xdfff => return None,
                        0xd800..=0xdbff => {
                            if *p != ESCAPE || *p.add(1) != b'u' as u16 {
                                return None;
                            }
                            let low = unicode_escape(p.add(2))?;
                            if !(0xdc00..=0xdfff).contains(&low) {
                                return None;
                            }
                            p = p.add(6);
                            *dst = code;
                            dst = dst.add(1);
                            low
                        }
                        _ => code,
                    }
                }
                _ => return None,
            };
        }
        *dst = ch;
        dst = dst.add(1);
    }
    *dst = 0;
    Some(p.add(1))
}

unsafe fn parse_in(arena: &mut Arena, bytes: *const u8, wide: *const u16, length: usize) -> *mut JsonDoc {
    if length == 0 || length > MAX_INPUT {
        return null_mut();
    }
    let size = size_of::<JsonDoc>() + (length + 2 * PADDING) * size_of::<u16>();
    let doc = arena_alloc(arena, size).cast::<JsonDoc>();
    let input = doc.add(1).cast::<u16>().add(PADDING);
    let units = if !bytes.is_null() {
        decode_utf8_strict(bytes, length, input)
    } else {
        core::ptr::copy_nonoverlapping(wide, input, length);
        length
    };
    if units != 0 {
        input.add(units).write_bytes(0, PADDING);
        let cursor = input.add(usize::from(*input == 0xfeff));
        let mut parser = Parser { cursor, arena, remaining: MAX_NODES };
        parser.skip_space();
        if let Some(root) = parser.value(null(), 1) {
            parser.skip_space();
            if *parser.cursor == 0 {
                doc.write(JsonDoc { root, arena: *arena });
                return doc;
            }
        }
    }
    null_mut()
}

unsafe fn parse_document(bytes: *const u8, wide: *const u16, length: usize) -> *mut JsonDoc {
    let mut arena = Arena { head: null_mut() };
    let doc = parse_in(&mut arena, bytes, wide, length);
    if doc.is_null() {
        arena_free(&raw mut arena);
    }
    // On success the document owns the arena until json_free.
    doc
}

/// One reusable allocation for consecutive JSON lines. A result can only
/// be borrowed until the next read. Oversized lines cannot grow the cache.
pub(crate) struct JsonLines(Arena);

impl JsonLines {
    pub(crate) fn new() -> Self {
        Self(Arena { head: null_mut() })
    }

    pub(crate) fn read(&mut self, line: &[u8]) -> Option<&JsonValue> {
        // SAFETY: each parse has exclusive access to the arena. Reset a
        // single ordinary block, or release all storage after a large line.
        unsafe {
            let block = self.0.head;
            if !block.is_null() {
                if (*block).next.is_null() && (*block).cap <= 8064 {
                    (*block).used = 0;
                } else {
                    arena_free(&raw mut self.0);
                }
            }
            let doc = parse_in(&mut self.0, line.as_ptr(), null(), line.len());
            doc.as_ref()?.root.as_ref()
        }
    }
}

impl Drop for JsonLines {
    fn drop(&mut self) {
        // SAFETY: readers cannot outlive the owner.
        unsafe { arena_free(&raw mut self.0) }
    }
}

#[cfg(feature = "harness")]
#[no_mangle]
pub(crate) unsafe extern "system" fn json_parse(text: *const u16) -> *mut JsonDoc {
    let length: usize = if !text.is_null() { wide_len_bounded(text, MAX_INPUT + 1) } else { 0 };
    if length > MAX_INPUT || !valid_utf16(text, length) {
        return null_mut();
    }
    parse_document(null(), text, length)
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn json_parse_utf8(data: *const u8, length: usize) -> *mut JsonDoc {
    if !data.is_null() {
        parse_document(data, null(), length)
    } else {
        null_mut()
    }
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn json_free(doc: *mut JsonDoc) {
    if !doc.is_null() {
        arena_free(&raw mut (*doc).arena);
    }
}

#[cfg_attr(feature = "harness", no_mangle)]
#[cfg_attr(not(feature = "harness"), inline)]
pub(crate) unsafe extern "system" fn json_get(object: *const JsonValue, name: *const u16) -> *const JsonValue {
    if (object.is_null() || name.is_null()) || ((*object).kind != JSON_OBJECT) {
        return null();
    }
    let mut found: *const JsonValue = null();
    {
        let mut child: *const JsonValue = (*object).first;
        while !child.is_null() {
            if (!(*child).name.is_null() && (*(*child).name == *name)) && (wide_cmp((*child).name, name) == 0) {
                found = child;
            }
            child = (*child).next;
        }
    }
    found
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn json_text(object: *const JsonValue, name: *const u16) -> *const u16 {
    let value: *const JsonValue = json_get(object, name);
    if value.is_null() {
        return w!("");
    }
    match (*value).kind {
        JSON_STRING | JSON_NUMBER => (*value).text,
        JSON_TRUE => {
            w!("True")
        }
        JSON_FALSE => {
            w!("False")
        }
        _ => {
            w!("")
        }
    }
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn json_string(object: *const JsonValue, name: *const u16) -> *const u16 {
    let value: *const JsonValue = json_get(object, name);
    if !value.is_null() && ((*value).kind == JSON_STRING) {
        (*value).text
    } else {
        w!("")
    }
}

pub(crate) unsafe fn json_is_true(object: *const JsonValue, name: *const u16) -> bool {
    let value: *const JsonValue = json_get(object, name);
    !value.is_null() && ((*value).kind == JSON_TRUE)
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn json_int(value: *const JsonValue, out: *mut i32) -> bool {
    if value.is_null() || ((*value).kind != JSON_NUMBER) {
        return false;
    }
    let mut p: *const u16 = (*value).text;
    let negative: bool = *p == b'-' as u16;
    if negative {
        p = p.add(1);
    }
    let mut result: i64 = 0;
    if *p == 0 {
        return false;
    }
    while *p != 0 {
        if !is_digit(*p) {
            return false;
        }
        result = (result * 10) + ((*p) as i32 - b'0' as i32) as i64;
        if result > 0x80000000 {
            return false;
        }
        p = p.add(1);
    }
    if negative {
        result = -result;
    }
    if (result > i32::MAX as i64) || (result < i32::MIN as i64) {
        return false;
    }
    *out = result as i32;
    true
}

pub(crate) unsafe fn json_write_string(sb: *mut StrBuf, mut text: *const u16) {
    sb_append_ch(sb, b'"' as u16);
    let mut run: *const u16 = text;
    while *text != 0 {
        let ch: u16 = *text;
        let mut escaped: *const u16 = null();
        if ch == b'"' as u16 {
            escaped = w!("\\\"");
        } else if ch == b'\\' as u16 {
            escaped = w!("\\\\");
        } else if ch == b'\n' as u16 {
            escaped = w!("\\n");
        } else if ch == b'\r' as u16 {
            escaped = w!("\\r");
        } else if ch == b'\t' as u16 {
            escaped = w!("\\t");
        } else if ((0xD800..=0xDBFF).contains(&ch) && (*text.add(1) >= 0xDC00)) && (*text.add(1) <= 0xDFFF) {
            text = text.add(1);
            text = text.add(1);
            continue;
        } else if (ch >= 0x20) && !(0xD800..=0xDFFF).contains(&ch) {
            text = text.add(1);
            continue;
        }

        if text > run {
            sb_append_n(sb, run, text.offset_from(run) as usize);
        }
        if !escaped.is_null() {
            sb_append(sb, escaped);
        } else {
            // Escape control characters and lone surrogates so the file is always valid UTF-8.
            sb_format(sb, &[Text(w!("\\u")), Hex((ch as u32) as usize, 4)]);
        }
        run = text.add(1);
        text = text.add(1);
    }
    if text > run {
        sb_append_n(sb, run, text.offset_from(run) as usize);
    }
    sb_append_ch(sb, b'"' as u16);
}
