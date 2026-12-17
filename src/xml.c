#include "xml.h"

enum { MAX_INPUT = 32 * 1024 * 1024, MAX_TEXT = 16 * 1024 * 1024, MAX_NODES = 262144 };
typedef struct Parser
{
    const wchar_t *p;
    Arena *arena;
    int depth, nodes;
    size_t remaining;
    StrBuf text;             /* shared by the parent and all its descendants */
} Parser;

static bool is_space(wchar_t ch) { return ch == L' ' || ch == L'\t' || ch == L'\n' || ch == L'\r'; }
static bool is_name_char(wchar_t ch)
{
    if ((unsigned)((ch | 32) - 'a') < 26 || (unsigned)(ch - '0') < 10) return true;
    return ch && !is_space(ch) && !wcschr(L"<>/=\"'&?!", ch);
}
static void skip_space(Parser *parser) { while (is_space(*parser->p)) parser->p++; }

static const wchar_t *arena_text(Arena *arena, const wchar_t *text, size_t length)
{
    if (!length) return L"";
    wchar_t *copy = arena_alloc(arena, (length + 1) * sizeof(wchar_t));
    memcpy(copy, text, length * sizeof(wchar_t));
    copy[length] = 0;
    return copy;
}

/* Skips "<!-- -->" and "<? ?>". Returns false for anything malformed. */
static bool skip_comment_or_instruction(Parser *parser)
{
    const wchar_t *end;
    if (wcsncmp(parser->p, L"<!--", 4) == 0)
    {
        end = wcsstr(parser->p + 4, L"-->");
        if (!end) return false;
        parser->p = end + 3;
        return true;
    }
    if (wcsncmp(parser->p, L"<?", 2) == 0)
    {
        end = wcsstr(parser->p + 2, L"?>");
        if (!end) return false;
        parser->p = end + 2;
        return true;
    }
    return false;
}

/* Decodes one "&...;" reference at the cursor. When `out` is NULL, validates and skips it without writing. */
static bool decode_reference(Parser *parser, StrBuf *out)
{
    static const struct { const wchar_t *name; wchar_t ch; } named[] =
        { { L"&lt;", L'<' }, { L"&gt;", L'>' }, { L"&amp;", L'&' }, { L"&quot;", L'"' }, { L"&apos;", L'\'' } };
    for (size_t i = 0; i < COUNTOF(named); i++)
    {
        size_t n = wcslen(named[i].name);
        if (wcsncmp(parser->p, named[i].name, n) == 0)
        {
            if (out) sb_append_ch(out, named[i].ch);
            parser->p += n;
            return true;
        }
    }
    if (parser->p[1] != L'#') return false;
    const wchar_t *p = parser->p + 2;
    bool hex = *p == L'x';
    if (hex) p++;
    unsigned code = 0;
    int digits = 0;
    for (; *p && *p != L';'; p++, digits++)
    {
        int digit = *p >= L'0' && *p <= L'9' ? *p - L'0' :
            hex && *p >= L'a' && *p <= L'f' ? *p - L'a' + 10 :
            hex && *p >= L'A' && *p <= L'F' ? *p - L'A' + 10 : -1;
        if (digit < 0 || digits > 7) return false;
        code = code * (hex ? 16 : 10) + (unsigned)digit;
    }
    if (*p != L';' || !digits || !code || code > 0x10FFFF || (code >= 0xD800 && code <= 0xDFFF)) return false;
    if (out)
    {
        if (code >= 0x10000)
        {
            code -= 0x10000;
            sb_append_ch(out, (wchar_t)(0xD800 + (code >> 10)));
            sb_append_ch(out, (wchar_t)(0xDC00 + (code & 0x3FF)));
        }
        else sb_append_ch(out, (wchar_t)code);
    }
    parser->p = p + 1;
    return true;
}

static XmlNode *parse_element(Parser *parser)
{
    if (*parser->p != L'<' || ++parser->depth > 64 || ++parser->nodes > MAX_NODES) return NULL;
    const wchar_t *name = ++parser->p;
    while (is_name_char(*parser->p)) parser->p++;
    size_t name_length = (size_t)(parser->p - name);
    if (!name_length) return NULL;

    XmlNode *node = arena_alloc(parser->arena, sizeof(XmlNode));
    memset(node, 0, sizeof(*node));
    const wchar_t *colon = wmemchr(name, L':', name_length);
    node->name = colon ? arena_text(parser->arena, colon + 1, name_length - (size_t)(colon + 1 - name))
        : arena_text(parser->arena, name, name_length);

    /* Attributes. Only a default namespace declaration is kept. */
    for (;;)
    {
        bool spaced = is_space(*parser->p);
        skip_space(parser);
        if (*parser->p == L'>' || *parser->p == L'/') break;
        if (!spaced) return NULL;
        const wchar_t *attribute = parser->p;
        while (is_name_char(*parser->p)) parser->p++;
        size_t attribute_length = (size_t)(parser->p - attribute);
        if (!attribute_length) return NULL;
        skip_space(parser);
        if (*parser->p++ != L'=') return NULL;
        skip_space(parser);
        wchar_t quote = *parser->p++;
        if (quote != L'"' && quote != L'\'') return NULL;
        bool keep_xmlns = attribute_length == 5 && wcsncmp(attribute, L"xmlns", 5) == 0;
        if (keep_xmlns)
        {
            StrBuf value = { 0 };
            while (*parser->p && *parser->p != quote)
            {
                if (*parser->p == L'<') { sb_free(&value); return NULL; }
                if (*parser->p == L'&') { if (!decode_reference(parser, &value)) { sb_free(&value); return NULL; } }
                else
                {
                    const wchar_t *run = parser->p;
                    while (*parser->p && *parser->p != quote && *parser->p != L'<' && *parser->p != L'&') parser->p++;
                    sb_append_n(&value, run, (size_t)(parser->p - run));
                }
            }
            if (*parser->p++ != quote) { sb_free(&value); return NULL; }
            node->xmlns = arena_text(parser->arena, value.p, value.len);
            sb_free(&value);
        }
        else
        {
            while (*parser->p && *parser->p != quote)
            {
                if (*parser->p == L'<') return NULL;
                if (*parser->p == L'&') { if (!decode_reference(parser, NULL)) return NULL; }
                else parser->p++;
            }
            if (*parser->p++ != quote) return NULL;
        }
    }

    if (*parser->p == L'/')
    {
        if (parser->p[1] != L'>') return NULL;
        parser->p += 2;
        node->text = L"";
        parser->depth--;
        return node;
    }
    parser->p++;

    /* Append each run once. A parent's range already includes its children's
       text, including CDATA and decoded references. */
    size_t start = parser->text.len;
    XmlNode **tail = &node->first;
    for (;;)
    {
        if (!*parser->p || parser->text.len - start > parser->remaining) return NULL;
        if (*parser->p == L'&') { if (!decode_reference(parser, &parser->text)) return NULL; continue; }
        if (*parser->p != L'<')
        {
            const wchar_t *run = parser->p;
            while (*parser->p && *parser->p != L'<' && *parser->p != L'&') parser->p++;
            sb_append_n(&parser->text, run, (size_t)(parser->p - run));
            continue;
        }
        if (parser->p[1] == L'/')
        {
            parser->p += 2;
            if (wcsncmp(parser->p, name, name_length) != 0) return NULL;
            parser->p += name_length;
            skip_space(parser);
            if (*parser->p != L'>') return NULL;
            parser->p++;
            break;
        }
        if (wcsncmp(parser->p, L"<![CDATA[", 9) == 0)
        {
            const wchar_t *end = wcsstr(parser->p + 9, L"]]>");
            if (!end) return NULL;
            sb_append_n(&parser->text, parser->p + 9, (size_t)(end - parser->p - 9));
            parser->p = end + 3;
            continue;
        }
        if (parser->p[1] == L'!' || parser->p[1] == L'?')
        {
            if (!skip_comment_or_instruction(parser)) return NULL;
            continue;
        }
        XmlNode *child = parse_element(parser);
        if (!child) return NULL;
        *tail = child;
        tail = &child->next;
    }
    /* Bound all copies together, even with many nested parent elements. */
    size_t length = parser->text.len - start;
    parser->remaining -= length;
    node->text = length ? arena_text(parser->arena, parser->text.p + start, length) : L"";
    parser->depth--;
    return node;
}

static const wchar_t *decode_document(Arena *arena, const char *data, size_t length)
{
    const unsigned char *bytes = (const unsigned char *)data;
    if (length >= 2 && ((bytes[0] == 0xFF && bytes[1] == 0xFE) || (bytes[0] == 0xFE && bytes[1] == 0xFF)))
    {
        if (length % 2) return NULL;
        bool big_endian = bytes[0] == 0xFE;
        size_t count = (length - 2) / 2;
        wchar_t *wide = arena_alloc(arena, (count + 1) * sizeof(*wide));
        for (size_t i = 0; i < count; i++)
        {
            unsigned char a = bytes[2 + i * 2], b = bytes[3 + i * 2];
            wide[i] = (wchar_t)(big_endian ? (a << 8) | b : (b << 8) | a);
        }
        wide[count] = 0;
        return valid_utf16(wide, count) ? wide : NULL;
    }
    wchar_t *wide = arena_alloc(arena, (length + 1) * sizeof(*wide));
    return decode_utf8_strict(data, length, wide) ? wide : NULL;
}

static XmlDoc *parse_document(const char *bytes, const wchar_t *text, size_t length)
{
    if (!length || length > MAX_INPUT) return NULL;
    Arena arena = { 0 };
    XmlDoc *doc = arena_alloc(&arena, sizeof(*doc));
    doc->root = NULL;
    doc->arena = arena;
    if (bytes) text = decode_document(&doc->arena, bytes, length);
    if (!text) { xml_free(doc); return NULL; }
    Parser parser = { text, &doc->arena, 0, 0, MAX_TEXT };
    bool ok = true;
    if (*parser.p == 0xFEFF) parser.p++;
    /* Prolog: declaration, comments and processing instructions. "<!DOCTYPE" is not skipped, so it fails. */
    for (;;)
    {
        skip_space(&parser);
        if (parser.p[0] == L'<' && (parser.p[1] == L'?' || wcsncmp(parser.p, L"<!--", 4) == 0))
        {
            if (!skip_comment_or_instruction(&parser)) { ok = false; break; }
        }
        else break;
    }
    if (ok) doc->root = parse_element(&parser);
    while (doc->root)
    {
        skip_space(&parser);
        if (!*parser.p) break;
        if (!skip_comment_or_instruction(&parser)) { doc->root = NULL; break; }
    }
    sb_free(&parser.text);
    if (!doc->root)
    {
        xml_free(doc);
        return NULL;
    }
    return doc;
}

XmlDoc *xml_parse_text(const wchar_t *text)
{
    size_t length = text ? wcsnlen(text, MAX_INPUT + 1) : 0;
    if (length > MAX_INPUT || !valid_utf16(text, length)) return NULL;
    return parse_document(NULL, text, length);
}

XmlDoc *xml_parse(const char *data, size_t length)
{
    return data ? parse_document(data, NULL, length) : NULL;
}

void xml_free(XmlDoc *doc)
{
    if (doc) arena_free(&doc->arena);
}

const XmlNode *xml_child(const XmlNode *node, const wchar_t *name)
{
    if (!node) return NULL;
    for (const XmlNode *child = node->first; child; child = child->next)
        if (wcscmp(child->name, name) == 0) return child;
    return NULL;
}

void xml_escape(StrBuf *sb, const wchar_t *text)
{
    const wchar_t *run = text;
    for (; *text; text++)
    {
        const wchar_t *escaped = NULL;
        if (*text == L'<') escaped = L"&lt;";
        else if (*text == L'>') escaped = L"&gt;";
        else if (*text == L'&') escaped = L"&amp;";
        else if (*text == L'"') escaped = L"&quot;";
        else continue;
        if (text > run) sb_append_n(sb, run, (size_t)(text - run));
        sb_append(sb, escaped);
        run = text + 1;
    }
    if (text > run) sb_append_n(sb, run, (size_t)(text - run));
}
