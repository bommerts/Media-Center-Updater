#include "settings.h"
#include "json.h"
#include "system.h"
#include "http.h"
#include <wincrypt.h>
#include <bcrypt.h>
#include <intrin.h>

#define SETTINGS_LIMIT (16u * 1024 * 1024)

void store_init(SettingsStore *store, const wchar_t *data_directory)
{
    memset(store, 0, sizeof(*store));
    if (data_directory) str_copy(store->data_directory, COUNTOF(store->data_directory), data_directory);
    else app_data_directory(store->data_directory, COUNTOF(store->data_directory));
    dir_create(store->data_directory);
    InitializeCriticalSection(&store->lock);
}

void store_destroy(SettingsStore *store)
{
    DeleteCriticalSection(&store->lock);
}

/* ---- API key encryption (Windows data protection, current user) ---- */

static bool is_arr(ApplicationId id) { return id == APP_RADARR || id == APP_SONARR; }

/* Bind new protected keys to the specific app and address. Legacy dpapi: keys are upgraded on save. */
static DATA_BLOB key_context(ApplicationId id, const wchar_t *address, wchar_t *context, size_t cap)
{
    str_fmt(context, cap, L"%d:%s", (int)id, address);
    DATA_BLOB entropy = { (DWORD)(wcslen(context) * sizeof(wchar_t)), (BYTE *)context };
    return entropy;
}

static bool protect_key(const ProgramSettings *program, StrBuf *out)
{
    wchar_t context[URLN + 16];
    DATA_BLOB entropy = key_context(program->id, program->server_url, context, COUNTOF(context));
    bool bind = is_arr(program->id);
    size_t length;
    char *utf8 = wide_to_utf8(program->api_key, &length);
    DATA_BLOB input = { (DWORD)length, (BYTE *)utf8 }, output = { 0 };
    bool ok = CryptProtectData(&input, NULL, bind ? &entropy : NULL, NULL, NULL, CRYPTPROTECT_UI_FORBIDDEN, &output) != 0;
    if (ok)
    {
        DWORD chars = 0;
        CryptBinaryToStringW(output.pbData, output.cbData, CRYPT_STRING_BASE64 | CRYPT_STRING_NOCRLF, NULL, &chars);
        wchar_t *encoded = xalloc(((size_t)chars + 1) * sizeof(wchar_t));
        ok = CryptBinaryToStringW(output.pbData, output.cbData, CRYPT_STRING_BASE64 | CRYPT_STRING_NOCRLF, encoded, &chars) != 0;
        if (ok)
        {
            sb_append(out, bind ? L"dpapi2:" : L"dpapi:");
            sb_append(out, encoded);
        }
        free(encoded);
        LocalFree(output.pbData);
    }
    SecureZeroMemory(utf8, length);
    free(utf8);
    return ok;
}

static bool unprotect_key(const wchar_t *stored, ProgramSettings *program)
{
    bool bound = wcsncmp(stored, L"dpapi2:", 7) == 0;
    if (!bound && wcsncmp(stored, L"dpapi:", 6) != 0) return false;
    stored += bound ? 7 : 6;
    wchar_t context[URLN + 16];
    DATA_BLOB entropy = key_context(program->id, program->server_url, context, COUNTOF(context));
    DWORD bytes = 0;
    if (!CryptStringToBinaryW(stored, 0, CRYPT_STRING_BASE64, NULL, &bytes, NULL, NULL) || !bytes) return false;
    BYTE *decoded = xalloc(bytes);
    bool ok = CryptStringToBinaryW(stored, 0, CRYPT_STRING_BASE64, decoded, &bytes, NULL, NULL) != 0;
    DATA_BLOB input = { bytes, decoded }, output = { 0 };
    ok = ok && CryptUnprotectData(&input, NULL, bound ? &entropy : NULL, NULL, NULL, CRYPTPROTECT_UI_FORBIDDEN, &output);
    if (ok)
    {
        /* Reject invalid or truncated text, including embedded zeros. */
        ok = output.cbData && output.cbData <= (KEYN - 1) * 3;
        if (ok)
        {
            size_t wide_bytes = (output.cbData + 1) * sizeof(wchar_t);
            wchar_t *wide = xmalloc(wide_bytes);
            size_t n = decode_utf8_strict((const char *)output.pbData, output.cbData, wide);
            ok = n && n < KEYN;
            if (ok) memcpy(program->api_key, wide, (n + 1) * sizeof(*wide));
            SecureZeroMemory(wide, wide_bytes);
            free(wide);
        }
        SecureZeroMemory(output.pbData, output.cbData);
        LocalFree(output.pbData);
    }
    free(decoded);
    return ok;
}

/* ---- Reading. A value of the wrong type makes the whole file invalid. ---- */

static void read_bool(const JsonValue *object, const wchar_t *name, bool *value, bool *bad)
{
    const JsonValue *member = json_get(object, name);
    if (!member) return;
    if (member->kind == JSON_TRUE) *value = true;
    else if (member->kind == JSON_FALSE) *value = false;
    else *bad = true;
}

static void read_int(const JsonValue *object, const wchar_t *name, int *value, bool *bad)
{
    const JsonValue *member = json_get(object, name);
    if (member && !json_int(member, value)) *bad = true;
}

static void read_string(const JsonValue *object, const wchar_t *name, wchar_t *value, size_t cap, bool *bad)
{
    const JsonValue *member = json_get(object, name);
    if (!member) return;
    if (member->kind == JSON_STRING && wcsnlen(member->text, cap) < cap) str_copy(value, cap, member->text);
    else if (member->kind == JSON_NULL) value[0] = 0;
    else *bad = true;
}

static void read_time(const JsonValue *object, const wchar_t *name, DateTimeOffset *value, bool *bad)
{
    const JsonValue *member = json_get(object, name);
    if (!member) return;
    if (member->kind == JSON_NULL) value->has = false;
    else if (member->kind != JSON_STRING || !dto_parse(member->text, value)) *bad = true;
}

static int clamp(int value, int low, int high) { return value < low ? low : value > high ? high : value; }

static bool parse_settings(const JsonValue *root, AppSettings *settings, bool *key_failed)
{
    if (!root || root->kind != JSON_OBJECT) return false;
    bool bad = false;
    int mode = 0, unit = INTERVAL_HOURS, hours = 0, app_mode = 0, app_unit = INTERVAL_DAYS;
    ScheduleTiming *schedule = &settings->schedule, *app_timing = &settings->app_update_timing;
    read_int(root, L"SettingsVersion", &settings->settings_version, &bad);
    read_string(root, L"Theme", settings->theme, COUNTOF(settings->theme), &bad);
    read_bool(root, L"MinimizeToTray", &settings->minimize_to_tray, &bad);
    read_bool(root, L"StartMinimized", &settings->start_minimized, &bad);
    read_bool(root, L"ScheduleEnabled", &settings->schedule_enabled, &bad);
    read_int(root, L"ScheduleMode", &mode, &bad);
    /* Earlier versions saved the interval as whole hours, from 1 to 168. */
    if (json_get(root, L"IntervalMinutes"))
    {
        read_int(root, L"IntervalMinutes", &schedule->interval_minutes, &bad);
        read_int(root, L"IntervalUnit", &unit, &bad);
    }
    else if (json_get(root, L"IntervalHours"))
    {
        read_int(root, L"IntervalHours", &hours, &bad);
        schedule->interval_minutes = clamp(hours, 1, 168) * 60;
    }
    read_int(root, L"DailyHour", &schedule->daily_hour, &bad);
    read_int(root, L"DailyMinute", &schedule->daily_minute, &bad);
    read_int(root, L"DailyDays", &schedule->daily_days, &bad);
    read_time(root, L"LastScheduledRun", &settings->last_scheduled_run, &bad);
    read_time(root, L"NextRun", &settings->next_run, &bad);
    read_bool(root, L"AppUpdateCheck", &settings->app_update_check, &bad);
    read_bool(root, L"AppUpdateInstall", &settings->app_update_install, &bad);
    /* Versions before 0.4.3 always checked once a day, which is still the default. */
    read_int(root, L"AppUpdateMode", &app_mode, &bad);
    read_int(root, L"AppUpdateIntervalMinutes", &app_timing->interval_minutes, &bad);
    read_int(root, L"AppUpdateIntervalUnit", &app_unit, &bad);
    read_int(root, L"AppUpdateHour", &app_timing->daily_hour, &bad);
    read_int(root, L"AppUpdateMinute", &app_timing->daily_minute, &bad);
    read_int(root, L"AppUpdateDays", &app_timing->daily_days, &bad);
    read_time(root, L"LastAppUpdateCheck", &settings->last_app_update_check, &bad);

    /* Keep the saved order, drop unknown or repeated apps, then add any that are missing. */
    const JsonValue *programs = json_get(root, L"Programs");
    if (programs)
    {
        if (programs->kind != JSON_ARRAY && programs->kind != JSON_NULL) return false;
        settings->program_count = 0;
        for (const JsonValue *item = programs->first; item; item = item->next)
        {
            if (item->kind == JSON_NULL) continue;
            if (item->kind != JSON_OBJECT) return false;
            int id = 0;
            read_int(item, L"Id", &id, &bad);
            if (id < 0 || id >= APP_COUNT || settings_program(settings, (ApplicationId)id)) continue;
            /* Defaults already cleared all five slots. Populate each once in the saved order. */
            ProgramSettings *program = &settings->programs[settings->program_count++];
            program->id = (ApplicationId)id;
            program->enabled = program->auto_install = program->wait_while_in_use = true;
            program->server_url[0] = program->api_key[0] = 0;
            read_bool(item, L"Enabled", &program->enabled, &bad);
            read_bool(item, L"AutoInstall", &program->auto_install, &bad);
            read_string(item, L"ServerUrl", program->server_url, COUNTOF(program->server_url), &bad);
            const JsonValue *key = json_get(item, L"ApiKey");
            if (key && key->kind == JSON_STRING)
            {
                if (key->text[0] && !unprotect_key(key->text, program))
                {
                    program->api_key[0] = 0;
                    *key_failed = true;
                }
            }
            else if (key && key->kind != JSON_NULL) bad = true;
            read_bool(item, L"WaitWhileInUse", &program->wait_while_in_use, &bad);
        }
        for (int id = 0; id < APP_COUNT; id++)
            if (!settings_program(settings, (ApplicationId)id))
                program_defaults(&settings->programs[settings->program_count++], (ApplicationId)id);
    }
    if (bad) return false;

    schedule->mode = mode == SCHEDULE_DAILY ? SCHEDULE_DAILY : SCHEDULE_INTERVAL;
    schedule->interval_unit = unit >= 0 && unit < INTERVAL_UNIT_COUNT ? (IntervalUnit)unit : INTERVAL_HOURS;
    timing_normalize(schedule);
    app_timing->mode = app_mode == SCHEDULE_DAILY ? SCHEDULE_DAILY : SCHEDULE_INTERVAL;
    app_timing->interval_unit = app_unit >= 0 && app_unit < INTERVAL_UNIT_COUNT ? (IntervalUnit)app_unit : INTERVAL_HOURS;
    timing_normalize(app_timing);
    if (wcscmp(settings->theme, L"Dark") != 0 && wcscmp(settings->theme, L"Light") != 0 && wcscmp(settings->theme, L"System") != 0)
        str_copy(settings->theme, COUNTOF(settings->theme), L"Dark");
    /* Version 0.3.0 saved "wait while in use" as off. It is now on by default so updates never interrupt an app. */
    if (settings->settings_version < 1)
        for (int i = 0; i < settings->program_count; i++) settings->programs[i].wait_while_in_use = true;
    settings->settings_version = SETTINGS_VERSION;
    return true;
}

void store_load(SettingsStore *store, AppSettings *settings)
{
    wchar_t path[PATHN];
    char *data;
    size_t length;
    store->load_warning[0] = 0;
    store->saved_size = 0;
    settings_defaults(settings);
    path_join(path, COUNTOF(path), store->data_directory, L"settings.json");
    FileRead read = file_read_all(path, SETTINGS_LIMIT, &data, &length);
    if (read == FR_MISSING) return;

    JsonDoc *doc = read == FR_OK ? json_parse_utf8(data, length) : NULL;
    free(data);
    bool key_failed = false;
    bool ok = doc && parse_settings(doc->root, settings, &key_failed);
    json_free(doc);
    if (!ok)
    {
        /* Keep the original file for diagnosis; never silently resume an unknown schedule. */
        settings_defaults(settings);
        str_copy(store->load_warning, COUNTOF(store->load_warning),
            L"Settings could not be loaded. The schedule is off. Review Settings and choose Save connections to back up and replace the original file.");
        return;
    }
    if (key_failed)
    {
        settings->schedule_enabled = false;
        str_copy(store->load_warning, COUNTOF(store->load_warning),
            L"A saved API key could not be read. Review the keys, choose Save connections, then enable the schedule again.");
    }
}

/* ---- Writing ---- */

static void write_time(StrBuf *sb, const wchar_t *name, const DateTimeOffset *value)
{
    wchar_t text[64];
    sb_appendf(sb, L"  \"%s\": ", name);
    if (value->has)
    {
        dto_format(value, text, COUNTOF(text));
        json_write_string(sb, text);
    }
    else sb_append(sb, L"null");
    sb_append(sb, L",\n");
}

static const wchar_t *bool_text(bool value) { return value ? L"true" : L"false"; }

static bool digest(const void *data, size_t size, unsigned char hash[32])
{
    return size <= SETTINGS_LIMIT &&
        BCryptHash(BCRYPT_SHA256_ALG_HANDLE, NULL, 0, (PUCHAR)data, (ULONG)size, hash, 32) >= 0;
}

/* Only reuse a successful write when both the input and encrypted file still
   match. Keep no extra plaintext copy of API keys. Called under the store lock. */
static bool already_saved(SettingsStore *store, const AppSettings *settings)
{
    unsigned char hash[32];
    if (!store->saved_size || store->load_warning[0] || !digest(settings, sizeof(*settings), hash) ||
        memcmp(hash, store->saved_input_hash, sizeof(hash))) return false;

    wchar_t path[PATHN];
    char *data;
    size_t length;
    path_join(path, COUNTOF(path), store->data_directory, L"settings.json");
    bool same = file_read_all(path, store->saved_size, &data, &length) == FR_OK &&
        length == store->saved_size && digest(data, length, hash) && !memcmp(hash, store->saved_file_hash, sizeof(hash));
    free(data);
    return same;
}

static bool save(SettingsStore *store, const AppSettings *settings, bool reviewed, wchar_t *error, size_t error_cap)
{
    bool recovery = store->load_warning[0] != 0;
    if (recovery && !reviewed)
    {
        str_copy(error, error_cap, store->load_warning);
        return false;
    }
    for (int i = 0; i < settings->program_count; i++)
    {
        const ProgramSettings *program = &settings->programs[i];
        if (!is_arr(program->id) || !program->server_url[0]) continue;
        Url url;
        if (!url_parse(program->server_url, &url) || !url_is_http(&url) || url.userinfo[0] || url.query[0] || url.fragment[0])
        {
            str_fmt(error, error_cap, L"Use an HTTP or HTTPS address for %s without credentials, a query or a fragment.", app_name(program->id));
            return false;
        }
    }
    StrBuf sb;
    bool ok = true;
    sb_init(&sb);
    sb_appendf(&sb, L"{\n  \"SettingsVersion\": %d,\n  \"Theme\": ", SETTINGS_VERSION);
    json_write_string(&sb, settings->theme);
    sb_appendf(&sb, L",\n  \"MinimizeToTray\": %s,\n  \"StartMinimized\": %s,\n  \"ScheduleEnabled\": %s,\n"
        L"  \"ScheduleMode\": %d,\n  \"IntervalMinutes\": %d,\n  \"IntervalUnit\": %d,\n  \"DailyHour\": %d,\n  \"DailyMinute\": %d,\n"
        L"  \"DailyDays\": %d,\n",
        bool_text(settings->minimize_to_tray), bool_text(settings->start_minimized), bool_text(settings->schedule_enabled),
        (int)settings->schedule.mode, settings->schedule.interval_minutes, (int)settings->schedule.interval_unit,
        settings->schedule.daily_hour, settings->schedule.daily_minute, settings->schedule.daily_days);
    write_time(&sb, L"LastScheduledRun", &settings->last_scheduled_run);
    write_time(&sb, L"NextRun", &settings->next_run);
    sb_appendf(&sb, L"  \"AppUpdateCheck\": %s,\n  \"AppUpdateInstall\": %s,\n  \"AppUpdateMode\": %d,\n"
        L"  \"AppUpdateIntervalMinutes\": %d,\n  \"AppUpdateIntervalUnit\": %d,\n  \"AppUpdateHour\": %d,\n"
        L"  \"AppUpdateMinute\": %d,\n  \"AppUpdateDays\": %d,\n",
        bool_text(settings->app_update_check), bool_text(settings->app_update_install), (int)settings->app_update_timing.mode,
        settings->app_update_timing.interval_minutes, (int)settings->app_update_timing.interval_unit,
        settings->app_update_timing.daily_hour, settings->app_update_timing.daily_minute, settings->app_update_timing.daily_days);
    write_time(&sb, L"LastAppUpdateCheck", &settings->last_app_update_check);
    sb_append(&sb, L"  \"Programs\": [");
    for (int i = 0; i < settings->program_count && ok; i++)
    {
        const ProgramSettings *program = &settings->programs[i];
        sb_appendf(&sb, L"%s\n    {\n      \"Id\": %d,\n      \"Enabled\": %s,\n      \"AutoInstall\": %s,\n      \"ServerUrl\": ",
            i ? L"," : L"", (int)program->id, bool_text(program->enabled), bool_text(program->auto_install));
        json_write_string(&sb, program->server_url);
        sb_append(&sb, L",\n      \"ApiKey\": \"");
        if (program->api_key[0]) ok = protect_key(program, &sb);
        sb_appendf(&sb, L"\",\n      \"WaitWhileInUse\": %s\n    }", bool_text(program->wait_while_in_use));
    }
    sb_append(&sb, L"\n  ]\n}");

    if (!ok) str_copy(error, error_cap, L"Windows could not encrypt an API key.");
    else
    {
        wchar_t path[PATHN], temporary[PATHN];
        size_t length;
        char *utf8 = wide_to_utf8(sb.p, &length);
        path_join(path, COUNTOF(path), store->data_directory, L"settings.json");
        str_fmt(temporary, COUNTOF(temporary), L"%s.tmp", path);
        EnterCriticalSection(&store->lock);
        bool wrote = file_write_all(temporary, utf8, length);
        if (wrote && recovery)
        {
            wchar_t backup[PATHN];
            path_join(backup, COUNTOF(backup), store->data_directory, L"settings.previous.json");
            ok = ReplaceFileW(path, temporary, backup, 0, NULL, NULL) != FALSE;
            if (ok) store->load_warning[0] = 0;
        }
        else ok = wrote && MoveFileExW(temporary, path, MOVEFILE_REPLACE_EXISTING);
        DWORD code = GetLastError();
        if (!ok) DeleteFileW(temporary);
        else
        {
            store->saved_size = digest(settings, sizeof(*settings), store->saved_input_hash) &&
                digest(utf8, length, store->saved_file_hash) ? length : 0;
        }
        LeaveCriticalSection(&store->lock);
        free(utf8);
        if (!ok)
        {
            wchar_t reason[300] = L"";
            win_error_text(code, reason, COUNTOF(reason));
            str_fmt(error, error_cap, L"The settings file could not be written. %s", reason);
        }
    }
    SecureZeroMemory(sb.p, sb.len * sizeof(wchar_t));
    sb_free(&sb);
    return ok;
}

bool store_save(SettingsStore *store, const AppSettings *settings, wchar_t *error, size_t error_cap)
{
    return save(store, settings, false, error, error_cap);
}

/* Scheduled and explicitly reviewed saves always go through the full write path. */
bool store_save_if_changed(SettingsStore *store, const AppSettings *settings, wchar_t *error, size_t error_cap)
{
    EnterCriticalSection(&store->lock);
    bool same = already_saved(store, settings);
    LeaveCriticalSection(&store->lock);
    return same || store_save(store, settings, error, error_cap);
}

bool store_save_reviewed(SettingsStore *store, const AppSettings *settings, wchar_t *error, size_t error_cap)
{
    return save(store, settings, true, error, error_cap);
}

/* ---- Activity log ---- */

bool store_log(SettingsStore *store, const ActivityEntry *entry)
{
    wchar_t path[PATHN], previous[PATHN], time[64];
    StrBuf sb;
    sb_init(&sb);
    dto_format(&entry->time, time, COUNTOF(time));
    sb_append(&sb, L"{\"Time\":");
    json_write_string(&sb, time);
    sb_append(&sb, L",\"Application\":");
    json_write_string(&sb, entry->application);
    sb_append(&sb, L",\"Message\":");
    json_write_string(&sb, entry->message);
    sb_appendf(&sb, L",\"IsError\":%s}\r\n", bool_text(entry->is_error));
    size_t length;
    char *utf8 = wide_to_utf8(sb.p, &length);
    sb_free(&sb);

    path_join(path, COUNTOF(path), store->data_directory, L"activity.jsonl");
    path_join(previous, COUNTOF(previous), store->data_directory, L"activity.previous.jsonl");
    EnterCriticalSection(&store->lock);
    bool ok = file_append_rotated(path, previous, utf8, length, 2000000);
    LeaveCriticalSection(&store->lock);
    free(utf8);
    return ok;
}

/* Search backwards without reading before the start of the tail buffer. */
static size_t line_start(const char *data, size_t end)
{
    const __m128i lf = _mm_set1_epi8('\n');
    while (end >= 16)
    {
        end -= 16;
        __m128i bytes = _mm_loadu_si128((const __m128i *)(data + end));
        unsigned long index;
        if (_BitScanReverse(&index, _mm_movemask_epi8(_mm_cmpeq_epi8(bytes, lf)))) return end + index + 1;
    }
    while (end && data[end - 1] != '\n') end--;
    return end;
}

int store_read_recent_activity(SettingsStore *store, ActivityEntry *entries, int max_entries)
{
    enum { LINES = 100 };
    if (!entries || max_entries <= 0) return 0;
    if (max_entries > LINES) max_entries = LINES;
    wchar_t path[PATHN];
    path_join(path, COUNTOF(path), store->data_directory, L"activity.jsonl");
    HANDLE file = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, NULL,
        OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
    if (file == INVALID_HANDLE_VALUE) return 0;
    LARGE_INTEGER file_size;
    if (!GetFileSizeEx(file, &file_size) || file_size.QuadPart <= 0 || (uint64_t)file_size.QuadPart > 64u * 1024 * 1024)
    {
        CloseHandle(file);
        return 0;
    }

    /* Read only the tail of the log instead of loading the entire file into memory. */
    char *data = NULL;
    struct { size_t start, length; } spans[LINES];
    int lines;
    size_t length;
    uint64_t window = 16u * 1024;
    for (;;)
    {
        uint64_t want = (uint64_t)file_size.QuadPart < window ? (uint64_t)file_size.QuadPart : window;
        LARGE_INTEGER offset;
        offset.QuadPart = file_size.QuadPart - (LONGLONG)want;
        if (!SetFilePointerEx(file, offset, NULL, FILE_BEGIN)) { free(data); CloseHandle(file); return 0; }
        data = xrealloc(data, (size_t)want);
        length = 0;
        while (length < (size_t)want)
        {
            DWORD read = 0;
            if (!ReadFile(file, data + length, (DWORD)((size_t)want - length), &read, NULL))
            {
                free(data);
                CloseHandle(file);
                return 0;
            }
            if (!read) break;
            length += read;
        }

        /* Only the last 100 physical lines qualify, even when a line is damaged.
           Discard a partial first line unless this window starts at byte zero. */
        size_t end = length;
        if (end && data[end - 1] == '\n') end--;
        lines = 0;
        while (lines < LINES)
        {
            size_t start = line_start(data, end);
            if (!start && offset.QuadPart) break;
            spans[lines].start = start;
            spans[lines++].length = end - start;
            if (!start) break;
            end = start - 1;
        }
        if (lines == LINES || offset.QuadPart == 0) break;
        window *= 2;
    }
    CloseHandle(file);

    /* Rank small indices, not 2 KB records. Later log lines win ties. */
    int order[LINES], count = 0;
    for (int i = 0; i < lines; i++)
    {
        JsonDoc *doc = json_parse_utf8(data + spans[i].start, spans[i].length);
        DateTimeOffset when = { 0 };
        if (doc && dto_parse(json_string(doc->root, L"Time"), &when) &&
            (count < max_entries || when.ticks > entries[order[count - 1]].time.ticks))
        {
            int slot;
            if (count < max_entries) slot = count++;
            else slot = order[count - 1];    /* reuse the oldest row */
            int at = count - 1;
            while (at && entries[order[at - 1]].time.ticks < when.ticks)
            {
                order[at] = order[at - 1];
                at--;
            }
            order[at] = slot;
            ActivityEntry *entry = &entries[slot];
            memset(entry, 0, sizeof(*entry));
            entry->time = when;
            str_copy(entry->application, COUNTOF(entry->application), json_string(doc->root, L"Application"));
            str_copy(entry->message, COUNTOF(entry->message), json_string(doc->root, L"Message"));
            entry->is_error = json_is_true(doc->root, L"IsError");
        }
        json_free(doc);
    }
    free(data);

    /* Chronological files need no moves. Otherwise follow each cycle once. */
    for (int i = 0; i < count; i++)
    {
        if (order[i] == i) continue;
        ActivityEntry temp = entries[i];
        int to = i;
        while (order[to] != i)
        {
            int from = order[to];
            entries[to] = entries[from];
            order[to] = to;
            to = from;
        }
        entries[to] = temp;
        order[to] = to;
    }
    return count;
}
