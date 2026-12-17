#include "json.h"
#include <intrin.h>

enum { MAX_INPUT = 32 * 1024 * 1024, MAX_NODES = 524288, MAX_DEPTH = 64 };
typedef struct Parser { wchar_t *p; Arena *arena; int depth, nodes; } Parser;

static JsonValue *parse_value(Parser *parser);

static void skip_space(Parser *parser)
{
    if (*parser->p > L' ') return;
    while (*parser->p == L' ' || *parser->p == L'\t' || *parser->p == L'\n' || *parser->p == L'\r') parser->p++;
}

static int hex_digit(wchar_t ch)
{
    if (ch >= L'0' && ch <= L'9') return ch - L'0';
    if (ch >= L'a' && ch <= L'f') return ch - L'a' + 10;
    if (ch >= L'A' && ch <= L'F') return ch - L'A' + 10;
    return -1;
}

static unsigned read_escape(const wchar_t *p)
{
    unsigned value = 0;
    for (int i = 0; i < 4; i++)
    {
        int digit = hex_digit(p[i]);
        if (digit < 0) return 0;
        value = value * 16 + digit;
    }
    return value;
}

/* Scan ordinary characters eight at a time. Each input has eight final
   zero words, so even a missing closing quote stays inside the buffer. */
static const wchar_t *parse_string(Parser *parser)
{
    wchar_t *start = parser->p + 1, *p = start;
    for (;;)
    {
        __m128i block = _mm_loadu_si128((const __m128i *)p);
        __m128i stops = _mm_or_si128(_mm_cmpeq_epi16(block, _mm_set1_epi16('"')),
            _mm_cmpeq_epi16(block, _mm_set1_epi16('\\')));
        __m128i low = _mm_subs_epu16(block, _mm_set1_epi16(31));
        unsigned long bit;
        if (_BitScanForward(&bit, _mm_movemask_epi8(_mm_or_si128(stops, _mm_cmpeq_epi16(low, _mm_setzero_si128())))))
        {
            p += bit / 2;
            break;
        }
        p += 8;
    }

    /* Escapes can only shorten the string. Decode in the document's own copy. */
    wchar_t *out = p;
    while (*p != L'"')
    {
        wchar_t ch = *p++;
        if (ch < 0x20) return NULL;
        if (ch != L'\\') { *out++ = ch; continue; }
        ch = *p++;
        switch (ch)
        {
        case L'"': case L'\\': case L'/': *out++ = ch; break;
        case L'b': *out++ = L'\b'; break;
        case L'f': *out++ = L'\f'; break;
        case L'n': *out++ = L'\n'; break;
        case L'r': *out++ = L'\r'; break;
        case L't': *out++ = L'\t'; break;
        case L'u':
        {
            unsigned code = read_escape(p);
            if (!code || (code >= 0xdc00 && code <= 0xdfff)) return NULL;
            p += 4;
            if (code >= 0xd800 && code <= 0xdbff)
            {
                if (p[0] != L'\\' || p[1] != L'u') return NULL;
                *out++ = (wchar_t)code;
                code = read_escape(p + 2);
                if (code < 0xdc00 || code > 0xdfff) return NULL;
                p += 6;
            }
            *out++ = (wchar_t)code;
            break;
        }
        default: return NULL;
        }
    }
    *out = 0;
    parser->p = p + 1;
    return start;
}

static bool is_digit(wchar_t ch) { return ch >= L'0' && ch <= L'9'; }

/* Shift each digit into the consumed separator (or the root's reserved
   prefix) as we read it, leaving the next delimiter intact. */
static inline wchar_t *take_unit(wchar_t *p)
{
    p[-1] = *p;
    return p + 1;
}

static const wchar_t *parse_number(Parser *parser)
{
    wchar_t *p = parser->p;
    wchar_t *out = p - 1;
    if (*p == L'-') p = take_unit(p);
    if (*p == L'0') p = take_unit(p);
    else
    {
        if (!is_digit(*p)) return NULL;
        do { p = take_unit(p); } while (is_digit(*p));
    }
    if (*p == L'.')
    {
        p = take_unit(p);
        if (!is_digit(*p)) return NULL;
        do { p = take_unit(p); } while (is_digit(*p));
    }
    if (*p == L'e' || *p == L'E')
    {
        p = take_unit(p);
        if (*p == L'+' || *p == L'-') p = take_unit(p);
        if (!is_digit(*p)) return NULL;
        do { p = take_unit(p); } while (is_digit(*p));
    }
    p[-1] = 0;
    parser->p = p;
    return out;
}

static JsonValue *parse_container(Parser *parser, JsonValue *value, bool object)
{
    wchar_t close = object ? L'}' : L']';
    JsonValue **tail = &value->first;
    parser->p++;
    skip_space(parser);
    if (*parser->p == close) { parser->p++; return value; }
    for (;;)
    {
        const wchar_t *name = NULL;
        if (object)
        {
            skip_space(parser);
            if (*parser->p != L'"') return NULL;
            name = parse_string(parser);
            if (!name) return NULL;
            skip_space(parser);
            if (*parser->p++ != L':') return NULL;
        }
        JsonValue *child = parse_value(parser);
        if (!child) return NULL;
        child->name = name;
        *tail = child;
        tail = &child->next;
        value->count++;
        skip_space(parser);
        if (*parser->p == L',') { parser->p++; continue; }
        if (*parser->p == close) { parser->p++; return value; }
        return NULL;
    }
}

static JsonValue *parse_value(Parser *parser)
{
    skip_space(parser);
    if (++parser->depth > MAX_DEPTH || ++parser->nodes > MAX_NODES) return NULL;
    JsonValue *value = arena_alloc(parser->arena, sizeof(*value));
    memset(value, 0, sizeof(*value));
    wchar_t ch = *parser->p;
    if (ch == L'{' || ch == L'[')
    {
        value->kind = ch == L'{' ? JSON_OBJECT : JSON_ARRAY;
        if (!parse_container(parser, value, ch == L'{')) return NULL;
    }
    else if (ch == L'"')
    {
        value->kind = JSON_STRING;
        value->text = parse_string(parser);
        if (!value->text) return NULL;
    }
    else if (ch == L'-' || is_digit(ch))
    {
        value->kind = JSON_NUMBER;
        value->text = parse_number(parser);
        if (!value->text) return NULL;
    }
    /* The trailing padding covers even a truncated keyword. */
    else if (ch == L't' && !memcmp(parser->p, L"true", 4 * sizeof(wchar_t)))
    {
        value->kind = JSON_TRUE;
        parser->p += 4;
    }
    else if (ch == L'f' && !memcmp(parser->p, L"false", 5 * sizeof(wchar_t)))
    {
        value->kind = JSON_FALSE;
        parser->p += 5;
    }
    else if (ch == L'n' && !memcmp(parser->p, L"null", 4 * sizeof(wchar_t)))
    {
        value->kind = JSON_NULL;
        parser->p += 4;
    }
    else return NULL;
    parser->depth--;
    return value;
}

/* Place the document, input and first nodes in the same allocation. */
static JsonDoc *parse_document(const char *bytes, const wchar_t *wide, size_t length)
{
    if (!length || length > MAX_INPUT) return NULL;
    Arena arena = { 0 };
    /* Reserve a full vector on both sides. The prefix keeps the text aligned
       and leaves space for a root number to move one character to the left. */
    enum { PADDING = 8 };
    JsonDoc *doc = arena_alloc(&arena, sizeof(*doc) + (length + 2 * PADDING) * sizeof(wchar_t));
    doc->arena = arena;
    wchar_t *input = (wchar_t *)(doc + 1) + PADDING;
    if (bytes) length = decode_utf8_strict(bytes, length, input);
    else memcpy(input, wide, length * sizeof(*wide));
    if (!length) { json_free(doc); return NULL; }
    memset(input + length, 0, PADDING * sizeof(*input));
    Parser parser = { input, &doc->arena };
    if (*parser.p == 0xFEFF) parser.p++;
    doc->root = parse_value(&parser);
    if (doc->root) skip_space(&parser);
    if (!doc->root || *parser.p)
    {
        json_free(doc);
        return NULL;
    }
    return doc;
}

JsonDoc *json_parse(const wchar_t *text)
{
    size_t length = text ? wcsnlen(text, MAX_INPUT + 1) : 0;
    if (length > MAX_INPUT || !valid_utf16(text, length)) return NULL;
    return parse_document(NULL, text, length);
}

JsonDoc *json_parse_utf8(const char *data, size_t length)
{
    return data ? parse_document(data, NULL, length) : NULL;
}

void json_free(JsonDoc *doc)
{
    if (doc) arena_free(&doc->arena);
}

const JsonValue *json_get(const JsonValue *object, const wchar_t *name)
{
    if (!object || !name || object->kind != JSON_OBJECT) return NULL;
    const JsonValue *found = NULL;
    for (const JsonValue *child = object->first; child; child = child->next)
        if (child->name && child->name[0] == name[0] && !wcscmp(child->name, name)) found = child; /* last wins */
    return found;
}

const wchar_t *json_text(const JsonValue *object, const wchar_t *name)
{
    const JsonValue *value = json_get(object, name);
    if (!value) return L"";
    switch (value->kind)
    {
    case JSON_STRING: case JSON_NUMBER: return value->text;
    case JSON_TRUE: return L"True";
    case JSON_FALSE: return L"False";
    default: return L"";
    }
}

const wchar_t *json_string(const JsonValue *object, const wchar_t *name)
{
    const JsonValue *value = json_get(object, name);
    return value && value->kind == JSON_STRING ? value->text : L"";
}

bool json_is_true(const JsonValue *object, const wchar_t *name)
{
    const JsonValue *value = json_get(object, name);
    return value && value->kind == JSON_TRUE;
}

bool json_int(const JsonValue *value, int *out)
{
    if (!value || value->kind != JSON_NUMBER) return false;
    const wchar_t *p = value->text;
    bool negative = *p == L'-';
    if (negative) p++;
    int64_t result = 0;
    if (!*p) return false;
    for (; *p; p++)
    {
        if (!is_digit(*p)) return false;
        result = result * 10 + (*p - L'0');
        if (result > 0x80000000LL) return false;
    }
    if (negative) result = -result;
    if (result > INT_MAX || result < INT_MIN) return false;
    *out = (int)result;
    return true;
}

void json_write_string(StrBuf *sb, const wchar_t *text)
{
    sb_append_ch(sb, L'"');
    const wchar_t *run = text;
    for (; *text; text++)
    {
        wchar_t ch = *text;
        const wchar_t *escaped = NULL;
        if (ch == L'"') escaped = L"\\\"";
        else if (ch == L'\\') escaped = L"\\\\";
        else if (ch == L'\n') escaped = L"\\n";
        else if (ch == L'\r') escaped = L"\\r";
        else if (ch == L'\t') escaped = L"\\t";
        else if (ch >= 0xD800 && ch <= 0xDBFF && text[1] >= 0xDC00 && text[1] <= 0xDFFF)
        {
            text++;     /* a valid surrogate pair stays in the current run */
            continue;
        }
        else if (ch >= 0x20 && (ch < 0xD800 || ch > 0xDFFF)) continue;

        if (text > run) sb_append_n(sb, run, (size_t)(text - run));
        if (escaped) sb_append(sb, escaped);
        /* Escape control characters and lone surrogates so the file is always valid UTF-8. */
        else sb_appendf(sb, L"\\u%04X", (unsigned)ch);
        run = text + 1;
    }
    if (text > run) sb_append_n(sb, run, (size_t)(text - run));
    sb_append_ch(sb, L'"');
}
