//! Strict XML reader for application settings and task definitions.
use crate::*;

const MAX_INPUT: i32 = (32 * 1024) * 1024;
const MAX_TEXT: i32 = (16 * 1024) * 1024;
const MAX_NODES: i32 = 262144;
#[repr(C)]
#[derive(Clone, Copy)]
struct Parser {
    p: *const u16,
    arena: *mut Arena,
    depth: i32,
    nodes: i32,
    remaining: usize,
    text: StrBuf,
    owns_input: bool,
}

impl Parser {
    unsafe fn take(&mut self) -> u16 {
        let ch = *self.p;
        if ch != 0 {
            self.p = self.p.add(1);
        }
        ch
    }
}

fn is_space(ch: u16) -> bool {
    matches!(ch, 9 | 10 | 13 | 32)
}

#[inline]
fn is_name_char(ch: u16) -> bool {
    // Whitespace and XML delimiters end a name. Non-ASCII names are allowed.
    !matches!(ch, 0 | 9 | 10 | 13 | 32 | 33 | 34 | 38 | 39 | 47 | 60 | 61 | 62 | 63)
}

unsafe fn skip_space(parser: *mut Parser) {
    while is_space(*(*parser).p) {
        (*parser).p = (*parser).p.add(1);
    }
}

unsafe fn arena_text(arena: *mut Arena, text: *const u16, length: usize) -> *const u16 {
    if length == 0 {
        return w!("");
    }
    let copy: *mut u16 = arena_alloc(arena, (length + 1) * size_of::<u16>()).cast::<u16>();
    copy_bytes(copy, text, length * size_of::<u16>());
    *copy.add(length) = 0;
    copy
}

// Skips "<!-- -->" and "<? ?>". Returns false for anything malformed.
unsafe fn skip_comment_or_instruction(parser: *mut Parser) -> bool {
    let end: *const u16;
    if wide_cmp_n((*parser).p, w!("<!--"), 4) == 0 {
        end = wide_contains((*parser).p.add(4), w!("-->"));
        if end.is_null() {
            return false;
        }
        (*parser).p = end.add(3);
        return true;
    }
    if wide_cmp_n((*parser).p, w!("<?"), 2) == 0 {
        end = wide_contains((*parser).p.add(2), w!("?>"));
        if end.is_null() {
            return false;
        }
        (*parser).p = end.add(2);
        return true;
    }
    false
}

// Decodes one "&...;" reference at the cursor. When `out` is NULL, validates and skips it without writing.
unsafe fn decode_reference(parser: *mut Parser, out: *mut StrBuf) -> bool {
    #[repr(C)]
    #[derive(Clone, Copy)]
    struct Entity {
        name: *const u16,
        ch: u16,
    }
    const NAMED: [Entity; 5] = [
        Entity { name: w!("&lt;"), ch: b'<' as u16 },
        Entity { name: w!("&gt;"), ch: b'>' as u16 },
        Entity { name: w!("&amp;"), ch: b'&' as u16 },
        Entity { name: w!("&quot;"), ch: b'"' as u16 },
        Entity { name: w!("&apos;"), ch: b'\'' as u16 },
    ];
    for entity in NAMED {
        let n = wide_len(entity.name);
        if wide_cmp_n((*parser).p, entity.name, n) == 0 {
            if !out.is_null() {
                sb_append_ch(out, entity.ch);
            }
            (*parser).p = (*parser).p.add(n);
            return true;
        }
    }
    if *(*parser).p.add(1) != b'#' as u16 {
        return false;
    }
    let mut p: *const u16 = (*parser).p.add(2);
    let hex: bool = *p == b'x' as u16;
    if hex {
        p = p.add(1);
    }
    let mut code: u32 = 0;
    let mut digits: i32 = 0;
    while (*p != 0) && (*p != b';' as u16) {
        let digit: i32 = if (*p >= b'0' as u16) && (*p <= b'9' as u16) {
            (*p) as i32 - b'0' as i32
        } else {
            if (hex && (*p >= b'a' as u16)) && (*p <= b'f' as u16) {
                ((*p) as i32 - b'a' as i32) + 10
            } else {
                if (hex && (*p >= b'A' as u16)) && (*p <= b'F' as u16) {
                    ((*p) as i32 - b'A' as i32) + 10
                } else {
                    -1
                }
            }
        };
        if (digit < 0) || (digits > 7) {
            return false;
        }
        code = (code * (if hex { 16 } else { 10 }) as u32) + digit as u32;
        p = p.add(1);
        digits += 1;
    }
    if ((((*p != b';' as u16) || (digits == 0)) || (code == 0)) || (code > 0x10FFFF))
        || (0xD800..=0xDFFF).contains(&code)
    {
        return false;
    }
    if !out.is_null() {
        if code >= 0x10000 {
            code -= 0x10000;
            sb_append_ch(out, (0xD800 + (code >> 10)) as u16);
            sb_append_ch(out, (0xDC00 + (code & 0x3FF)) as u16);
        } else {
            sb_append_ch(out, code as u16);
        }
    }
    (*parser).p = p.add(1);
    true
}

unsafe fn parse_element(parser: *mut Parser) -> *mut XmlNode {
    if *(*parser).p != b'<' as u16 || (*parser).depth >= 64 || (*parser).nodes >= MAX_NODES {
        return null_mut();
    }
    (*parser).depth += 1;
    (*parser).nodes += 1;
    let name = (*parser).p.add(1);
    let mut end = name;
    let mut local = name;
    while is_name_char(*end) {
        if *end == b':' as u16 && local == name {
            local = end.add(1);
        }
        end = end.add(1);
    }
    if end == name {
        return null_mut();
    }
    let name_length = end.offset_from_unsigned(name);
    (*parser).p = end;
    let node = arena_alloc((*parser).arena, size_of::<XmlNode>()).cast::<XmlNode>();
    node.write_bytes(0, 1);
    // Attributes. Only a default namespace declaration is kept.
    loop {
        let spaced: bool = is_space(*(*parser).p);
        skip_space(parser);
        if (*(*parser).p == b'>' as u16) || (*(*parser).p == b'/' as u16) {
            break;
        }
        if !spaced {
            return null_mut();
        }
        let attribute: *const u16 = (*parser).p;
        while is_name_char(*(*parser).p) {
            (*parser).p = (*parser).p.add(1);
        }
        let attribute_length: usize = (*parser).p.offset_from(attribute) as usize;
        if attribute_length == 0 {
            return null_mut();
        }
        skip_space(parser);
        if (*parser).take() != b'=' as u16 {
            return null_mut();
        }
        skip_space(parser);
        let quote: u16 = (*parser).take();
        if (quote != b'"' as u16) && (quote != b'\'' as u16) {
            return null_mut();
        }
        let keep_xmlns: bool = (attribute_length == 5) && (wide_cmp_n(attribute, w!("xmlns"), 5) == 0);
        if keep_xmlns {
            let mut value: StrBuf = zeroed();
            while (*(*parser).p != 0) && (*(*parser).p != quote) {
                if *(*parser).p == b'<' as u16 {
                    sb_free(&raw mut value);
                    return null_mut();
                }
                if *(*parser).p == b'&' as u16 {
                    if !decode_reference(parser, &raw mut value) {
                        sb_free(&raw mut value);
                        return null_mut();
                    }
                } else {
                    let run: *const u16 = (*parser).p;
                    while (((*(*parser).p != 0) && (*(*parser).p != quote)) && (*(*parser).p != b'<' as u16))
                        && (*(*parser).p != b'&' as u16)
                    {
                        (*parser).p = (*parser).p.add(1);
                    }
                    sb_append_n(&raw mut value, run, (*parser).p.offset_from(run) as usize);
                }
            }
            if (*parser).take() != quote {
                sb_free(&raw mut value);
                return null_mut();
            }
            (*node).xmlns = arena_text((*parser).arena, value.p, value.len);
            sb_free(&raw mut value);
        } else {
            while (*(*parser).p != 0) && (*(*parser).p != quote) {
                if *(*parser).p == b'<' as u16 {
                    return null_mut();
                }
                if *(*parser).p == b'&' as u16 {
                    if !decode_reference(parser, null_mut()) {
                        return null_mut();
                    }
                } else {
                    (*parser).p = (*parser).p.add(1);
                }
            }
            if (*parser).take() != quote {
                return null_mut();
            }
        }
    }
    // The byte decoder owns a writable, arena-backed buffer. The separator
    // after this name is no longer needed once the attributes have been read.
    // A caller's UTF-16 document is read-only and may go away after parsing.
    let empty = *(*parser).p == b'/' as u16;
    (*node).name = if (*parser).owns_input {
        end.cast_mut().write(0);
        local
    } else {
        arena_text((*parser).arena, local, end.offset_from_unsigned(local))
    };
    if empty {
        if *(*parser).p.add(1) != b'>' as u16 {
            return null_mut();
        }
        (*parser).p = (*parser).p.add(2);
        (*node).text = w!("");
        (*parser).depth -= 1;
        return node;
    }
    (*parser).p = (*parser).p.add(1);
    // Append each run once. A parent's range already includes its children's
    // text, including CDATA and decoded references.
    let start = (*parser).text.len;
    let content = (*parser).p;
    let closing;
    let mut tail: *mut *mut XmlNode = &raw mut (*node).first;
    loop {
        if (*(*parser).p == 0) || (((*parser).text.len - start) > (*parser).remaining) {
            return null_mut();
        }
        if *(*parser).p == b'&' as u16 {
            if !decode_reference(parser, &raw mut (*parser).text) {
                return null_mut();
            }
            continue;
        }
        if *(*parser).p != b'<' as u16 {
            let run: *const u16 = (*parser).p;
            while ((*(*parser).p != 0) && (*(*parser).p != b'<' as u16)) && (*(*parser).p != b'&' as u16) {
                (*parser).p = (*parser).p.add(1);
            }
            sb_append_n(&raw mut (*parser).text, run, (*parser).p.offset_from(run) as usize);
            continue;
        }
        if *(*parser).p.add(1) == b'/' as u16 {
            closing = (*parser).p;
            (*parser).p = (*parser).p.add(2);
            if wide_cmp_n((*parser).p, name, name_length) != 0 {
                return null_mut();
            }
            (*parser).p = (*parser).p.add(name_length);
            skip_space(parser);
            if *(*parser).p != b'>' as u16 {
                return null_mut();
            }
            (*parser).p = (*parser).p.add(1);
            break;
        }
        if wide_cmp_n((*parser).p, w!("<![CDATA["), 9) == 0 {
            let end: *const u16 = wide_contains((*parser).p.add(9), w!("]]>"));
            if end.is_null() {
                return null_mut();
            }
            sb_append_n(&raw mut (*parser).text, (*parser).p.add(9), (end.offset_from((*parser).p) - 9) as usize);
            (*parser).p = end.add(3);
            continue;
        }
        if (*(*parser).p.add(1) == b'!' as u16) || (*(*parser).p.add(1) == b'?' as u16) {
            if !skip_comment_or_instruction(parser) {
                return null_mut();
            }
            continue;
        }
        let child: *mut XmlNode = parse_element(parser);
        if child.is_null() {
            return null_mut();
        }
        *tail = child;
        tail = &raw mut (*child).next;
    }
    // Bound all copies together, even with many nested parent elements.
    let length: usize = (*parser).text.len - start;
    (*parser).remaining -= length;
    // A plain text leaf needs no second copy. References and markup always
    // consume more UTF-16 units than the text they contribute.
    (*node).text = if length == 0 {
        w!("")
    } else if (*parser).owns_input && closing.offset_from_unsigned(content) == length {
        closing.cast_mut().write(0);
        content
    } else {
        arena_text((*parser).arena, (*parser).text.p.add(start), length)
    };
    (*parser).depth -= 1;
    node
}

unsafe fn decode_document(arena: *mut Arena, data: *const u8, length: usize) -> *const u16 {
    let bytes: *const u8 = data;
    if (length >= 2)
        && (((*bytes == 0xFF) && (*bytes.add(1) == 0xFE)) || ((*bytes == 0xFE) && (*bytes.add(1) == 0xFF)))
    {
        if !length.is_multiple_of(2) {
            return null();
        }
        let big_endian: bool = *bytes == 0xFE;
        let count: usize = (length - 2) / 2;
        let wide: *mut u16 = arena_alloc(arena, (count + 1) * size_of::<u16>()).cast::<u16>();
        for i in 0..count {
            let a: u8 = *bytes.add(2 + (i * 2));
            let b: u8 = *bytes.add(3 + (i * 2));
            *wide.add(i) =
                (if big_endian { ((a as i32) << 8) | b as i32 } else { ((b as i32) << 8) | a as i32 }) as u16;
        }
        *wide.add(count) = 0;
        return if valid_utf16(wide, count) { wide } else { null() };
    }
    let wide: *mut u16 = arena_alloc(arena, (length + 1) * size_of::<u16>()).cast::<u16>();
    if decode_utf8_strict(data, length, wide) != 0 {
        wide
    } else {
        null()
    }
}

unsafe fn parse_document(bytes: *const u8, mut text: *const u16, length: usize) -> *mut XmlDoc {
    if (length == 0) || (length > MAX_INPUT as usize) {
        return null_mut();
    }
    let mut arena: Arena = zeroed();
    let doc: *mut XmlDoc = arena_alloc(&raw mut arena, size_of::<XmlDoc>()).cast::<XmlDoc>();
    (*doc).root = null_mut();
    (*doc).arena = arena;
    if !bytes.is_null() {
        text = decode_document(&raw mut (*doc).arena, bytes, length);
    }
    if text.is_null() {
        xml_free(doc);
        return null_mut();
    }
    let mut parser: Parser = Parser {
        p: text,
        arena: &raw mut (*doc).arena,
        depth: 0,
        nodes: 0,
        remaining: MAX_TEXT as usize,
        owns_input: !bytes.is_null(),
        ..zeroed()
    };
    let mut ok: bool = true;
    if *parser.p == 0xFEFF {
        parser.p = parser.p.add(1);
    }
    // Prolog: declaration, comments and processing instructions. "<!DOCTYPE" is not skipped, so it fails.
    loop {
        skip_space(&raw mut parser);
        if (*parser.p == b'<' as u16)
            && ((*parser.p.add(1) == b'?' as u16) || (wide_cmp_n(parser.p, w!("<!--"), 4) == 0))
        {
            if !skip_comment_or_instruction(&raw mut parser) {
                ok = false;
                break;
            }
        } else {
            break;
        }
    }
    if ok {
        (*doc).root = parse_element(&raw mut parser);
    }
    while !(*doc).root.is_null() {
        skip_space(&raw mut parser);
        if *parser.p == 0 {
            break;
        }
        if !skip_comment_or_instruction(&raw mut parser) {
            (*doc).root = null_mut();
            break;
        }
    }
    sb_free(&raw mut parser.text);
    if (*doc).root.is_null() {
        xml_free(doc);
        return null_mut();
    }
    doc
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn xml_parse_text(text: *const u16) -> *mut XmlDoc {
    let length: usize = if !text.is_null() { wide_len_bounded(text, (MAX_INPUT + 1) as usize) } else { 0 };
    if (length > MAX_INPUT as usize) || !valid_utf16(text, length) {
        return null_mut();
    }
    parse_document(null(), text, length)
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn xml_parse(data: *const u8, length: usize) -> *mut XmlDoc {
    if !data.is_null() {
        parse_document(data, null(), length)
    } else {
        null_mut()
    }
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn xml_free(doc: *mut XmlDoc) {
    if !doc.is_null() {
        arena_free(&raw mut (*doc).arena);
    }
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn xml_child(node: *const XmlNode, name: *const u16) -> *const XmlNode {
    if node.is_null() {
        return null();
    }
    {
        let mut child: *const XmlNode = (*node).first;
        while !child.is_null() {
            if wide_cmp((*child).name, name) == 0 {
                return child;
            }
            child = (*child).next;
        }
    }
    null()
}

pub(crate) unsafe fn xml_escape(sb: *mut StrBuf, mut text: *const u16) {
    let mut run: *const u16 = text;
    while *text != 0 {
        let escaped: *const u16 = if *text == b'<' as u16 {
            w!("&lt;")
        } else if *text == b'>' as u16 {
            w!("&gt;")
        } else if *text == b'&' as u16 {
            w!("&amp;")
        } else if *text == b'"' as u16 {
            w!("&quot;")
        } else {
            text = text.add(1);
            continue;
        };

        if text > run {
            sb_append_n(sb, run, text.offset_from(run) as usize);
        }
        sb_append(sb, escaped);
        run = text.add(1);
        text = text.add(1);
    }
    if text > run {
        sb_append_n(sb, run, text.offset_from(run) as usize);
    }
}
