/* Verification for the update logic. Uses simulated providers and HTTP responses and never installs real updates.
   Run without arguments for the test suite, or with one of the --inspect options to look at this PC (read-only). */
#include <winsock2.h>
#include "updater.h"
#include <stdio.h>

static int passed;
static wchar_t directory[PATHN];

static void print(const wchar_t *format, ...)
{
    wchar_t text[4096];
    va_list args;
    va_start(args, format);
    _vsnwprintf_s(text, COUNTOF(text), _TRUNCATE, format, args);
    va_end(args);
    char *utf8 = wide_to_utf8(text, NULL);
    fputs(utf8, stdout);
    fputc('\n', stdout);
    fflush(stdout);
    xfree(utf8);
}

static void check(bool value, const wchar_t *message)
{
    if (!value)
    {
        print(L"FAIL %s", message);
        exit(1);
    }
    passed++;
    print(L"PASS %s", message);
}

static void sub_path(wchar_t *dst, size_t cap, const wchar_t *parent, const wchar_t *name)
{
    path_join(dst, cap, parent, name);
}

static void write_text(const wchar_t *path, const char *text)
{
    if (!file_write_all(path, text, strlen(text)))
    {
        print(L"FAIL could not write a test file");
        exit(1);
    }
}

static void make_store(SettingsStore *store, const wchar_t *name)
{
    wchar_t path[PATHN];
    sub_path(path, COUNTOF(path), directory, name);
    store_init(store, path);
}

static void only(AppSettings *settings, int count, const ApplicationId *ids)
{
    settings_defaults(settings);
    settings->program_count = count;
    for (int i = 0; i < count; i++)
    {
        program_defaults(&settings->programs[i], ids[i]);
        settings->programs[i].server_url[0] = 0;
    }
}

static void remove_tree(const wchar_t *path)
{
    wchar_t pattern[PATHN];
    WIN32_FIND_DATAW found;
    path_join(pattern, COUNTOF(pattern), path, L"*");
    HANDLE search = FindFirstFileW(pattern, &found);
    if (search != INVALID_HANDLE_VALUE)
    {
        do
        {
            wchar_t child[PATHN];
            if (!wcscmp(found.cFileName, L".") || !wcscmp(found.cFileName, L"..")) continue;
            path_join(child, COUNTOF(child), path, found.cFileName);
            if (found.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT) continue;
            if (found.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) remove_tree(child);
            else DeleteFileW(child);
        } while (FindNextFileW(search, &found));
        FindClose(search);
    }
    RemoveDirectoryW(path);
}

static void remove_fixtures(void)
{
    remove_tree(directory);
}

/* ---- A provider that records what it was asked to do ---- */

typedef struct FakeProvider
{
    ApplicationId checked[32], installed[32], usage_checked[32];
    int checked_count, installed_count, usage_count;
    int fail_id;
    bool defer_install;
    UsageState usage[APP_COUNT];
    HANDLE block;
} FakeProvider;

static CallStatus fake_check(void *context, const ProgramSettings *settings, ULONGLONG deadline, UpdateResult *result)
{
    FakeProvider *fake = context;
    (void)deadline;
    fake->checked[fake->checked_count++] = settings->id;
    if (fake->block) WaitForSingleObject(fake->block, INFINITE);
    /* The real reason for a failure ("https://secret@example.invalid/?apikey=secret") must never reach the screen. */
    if ((int)settings->id == fake->fail_id) return CALL_FAILED;
    result_set(result, settings->id, STATE_UPDATE_AVAILABLE, L"1.0.0", L"2.0.0", L"Update available.");
    return CALL_OK;
}

static CallStatus fake_install(void *context, const ProgramSettings *settings, const UpdateResult *update,
    ULONGLONG deadline, UpdateResult *result)
{
    FakeProvider *fake = context;
    (void)deadline;
    fake->installed[fake->installed_count++] = settings->id;
    *result = *update;
    if (fake->defer_install)
    {
        str_copy(result->message, MSGN, L"Update waiting: another install is running.");
        return CALL_OK;
    }
    result->state = STATE_UPDATED;
    str_copy(result->installed_version, COUNTOF(result->installed_version), L"2.0.0");
    str_copy(result->message, COUNTOF(result->message), L"Updated.");
    return CALL_OK;
}

static CallStatus fake_usage(void *context, const ProgramSettings *settings, ULONGLONG deadline, UsageResult *result)
{
    FakeProvider *fake = context;
    (void)deadline;
    fake->usage_checked[fake->usage_count++] = settings->id;
    result->state = fake->usage[settings->id];
    str_copy(result->message, COUNTOF(result->message), L"Test usage.");
    return CALL_OK;
}

static UpdateProvider fake_provider(FakeProvider *fake)
{
    UpdateProvider provider = { fake, fake_check, fake_install, fake_usage };
    memset(fake, 0, sizeof(*fake));
    fake->fail_id = -1;
    return provider;
}

static bool same_ids(const ApplicationId *actual, int count, const ApplicationId *expected, int expected_count)
{
    if (count != expected_count) return false;
    for (int i = 0; i < count; i++) if (actual[i] != expected[i]) return false;
    return true;
}

static bool has_id(const ApplicationId *ids, int count, ApplicationId id)
{
    for (int i = 0; i < count; i++) if (ids[i] == id) return true;
    return false;
}

typedef struct Recorder { UpdateResult results[64]; int count; } Recorder;

static void record_result(void *context, const UpdateResult *result)
{
    Recorder *recorder = context;
    if (recorder->count < (int)COUNTOF(recorder->results)) recorder->results[recorder->count++] = *result;
}

static DWORD WINAPI run_install_thread(LPVOID parameter)
{
    coordinator_run(parameter, true);
    return 0;
}

/* ---- Canned HTTP responses ---- */

typedef struct FakeHttp
{
    bool feed;                      /* answer like Radarr's update API instead of returning `body` */
    const char *body;
    int status;
    bool refuse;
    wchar_t last_url[URLN];
    wchar_t paths[16][256];
    int path_count, authenticated, posts;
    ULONGLONG last_deadline;
    const wchar_t *installed_version, *available_version;
    bool installable, docker;
    const char *commands;
} FakeHttp;

static HttpStatus fake_send(void *context, const HttpRequest *request, HttpResponse *response)
{
    FakeHttp *http = context;
    http->last_deadline = request->deadline;
    Url *url = xalloc(sizeof(Url));
    char body[512];
    memset(response, 0, sizeof(*response));
    str_copy(http->last_url, COUNTOF(http->last_url), request->url);
    url_parse(request->url, url);
    if (http->path_count < 16) str_copy(http->paths[http->path_count++], 256, url->path);
    if (request->method && wcscmp(request->method, L"POST") == 0) http->posts++;
    if (request->headers && wcsstr(request->headers, L"X-Api-Key: test-token\r\n")) http->authenticated++;
    bool status_path = str_iends(url->path, L"/status");
    bool commands = str_iends(url->path, L"/command");
    xfree(url);
    if (http->refuse) return HTTP_E_CONNECT;
    if (http->feed)
    {
        if (commands && http->commands) strcpy_s(body, sizeof(body), http->commands);
        else if (status_path)
            _snprintf_s(body, sizeof(body), _TRUNCATE, "{\"version\":\"%ls\",\"isDocker\":%s,\"packageUpdateMechanism\":\"builtIn\"}",
                http->installed_version, http->docker ? "true" : "false");
        else
            _snprintf_s(body, sizeof(body), _TRUNCATE, "[{\"version\":\"%ls\",\"latest\":true,\"installable\":%s}]",
                http->available_version, http->installable ? "true" : "false");
    }
    else strcpy_s(body, sizeof(body), http->body);
    response->status = http->status;
    response->body_length = strlen(body);
    response->body = xalloc(response->body_length + 1);
    memcpy(response->body, body, response->body_length);
    return HTTP_OK;
}

/* ---- A throwaway SQLite database, through the SQLite library built into Windows ---- */

static HMODULE sqlite;

typedef int (*SqliteOpen)(const char *, void **);
typedef int (*SqliteExec)(void *, const char *, void *, void *, char **);
typedef int (*SqlitePrepare)(void *, const char *, int, void **, const char **);
typedef int (*SqliteHandle)(void *);
typedef int (*SqliteColumn)(void *, int);

static FARPROC sqlite_function(const char *name)
{
    if (!sqlite) sqlite = LoadLibraryExW(L"winsqlite3.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
    FARPROC function = sqlite ? GetProcAddress(sqlite, name) : NULL;
    if (!function)
    {
        print(L"FAIL the Windows SQLite library is unavailable");
        exit(1);
    }
    return function;
}

static void sqlite_execute(const wchar_t *path, const char *sql)
{
    SqliteOpen open = (SqliteOpen)sqlite_function("sqlite3_open");
    SqliteExec exec = (SqliteExec)sqlite_function("sqlite3_exec");
    SqliteHandle close = (SqliteHandle)sqlite_function("sqlite3_close");
    void *database = NULL;
    char *utf8 = wide_to_utf8(path, NULL);
    bool ok = open(utf8, &database) == 0 && exec(database, sql, NULL, NULL, NULL) == 0;
    if (database) close(database);
    xfree(utf8);
    if (!ok)
    {
        print(L"FAIL test SQL failed");
        exit(1);
    }
}

static int sqlite_count(const wchar_t *path, const char *sql)
{
    SqliteOpen open = (SqliteOpen)sqlite_function("sqlite3_open");
    SqlitePrepare prepare = (SqlitePrepare)sqlite_function("sqlite3_prepare_v2");
    SqliteHandle step = (SqliteHandle)sqlite_function("sqlite3_step");
    SqliteColumn column_int = (SqliteColumn)sqlite_function("sqlite3_column_int");
    SqliteHandle finalize = (SqliteHandle)sqlite_function("sqlite3_finalize");
    SqliteHandle close = (SqliteHandle)sqlite_function("sqlite3_close");
    void *database = NULL, *statement = NULL;
    char *utf8 = wide_to_utf8(path, NULL);
    int result = -1;
    if (open(utf8, &database) == 0 && prepare(database, sql, -1, &statement, NULL) == 0 && step(statement) == 100)
        result = column_int(statement, 0);
    if (statement) finalize(statement);
    if (database) close(database);
    xfree(utf8);
    return result;
}

/* ---- Read-only looks at this PC ---- */

static const wchar_t *state_name(UpdateState state)
{
    static const wchar_t *const names[] = { L"NotChecked", L"Checking", L"UpToDate", L"UpdateAvailable", L"Installing",
        L"Updated", L"NotInstalled", L"NeedsSetup", L"Error", L"RestartRequired" };
    return names[state];
}

static int inspect_local(void)
{
    /* Deployment verification calls only the provider's read-only check method. */
    Providers providers;
    AppSettings *settings = xalloc(sizeof(AppSettings));
    UpdateResult *result = xalloc(sizeof(UpdateResult));
    providers_init(&providers, NULL, NULL);
    UpdateProvider provider = providers_interface(&providers);
    settings_defaults(settings);
    for (int i = 0; i < settings->program_count; i++)
    {
        CallStatus status = provider.check(provider.context, &settings->programs[i], GetTickCount64() + 120000, result);
        if (status != CALL_OK) print(L"%s: timed out", app_key(settings->programs[i].id));
        else print(L"%s: %s installed=%s available=%s - %s", app_key(result->id), state_name(result->state),
            result->installed_version, result->available_version, result->message);
    }
    return 0;
}

static int inspect_usage(void)
{
    /* Read-only: asks each app on this PC whether it is busy. Uses the saved Radarr/Sonarr/Pulsarr settings. */
    static const wchar_t *const names[] = { L"Idle", L"InUse", L"Unknown" };
    Providers providers;
    SettingsStore store;
    AppSettings *settings = xalloc(sizeof(AppSettings));
    UsageResult usage;
    providers_init(&providers, NULL, NULL);
    UpdateProvider provider = providers_interface(&providers);
    store_init(&store, NULL);
    store_load(&store, settings);
    for (int i = 0; i < settings->program_count; i++)
    {
        if (provider.check_usage(provider.context, &settings->programs[i], GetTickCount64() + 30000, &usage) != CALL_OK)
            print(L"%s: timed out", app_key(settings->programs[i].id));
        else print(L"%s: %s - %s", app_key(settings->programs[i].id), names[usage.state], usage.message);
    }
    return 0;
}

static int inspect_pulsarr_key(void)
{
    /* Read-only: looks for Pulsarr's API key on this PC. Prints whether one was found, never the key. */
    KeyDiscovery *found = xalloc(sizeof(KeyDiscovery));
    print(L"Sign-in required: %s", pulsarr_requires_api_key(NULL) ? L"True" : L"False");
    discover_pulsarr_api_key(NULL, found);
    print(L"%s", found->message);
    return 0;
}

static int inspect_self_update(const wchar_t *version)
{
    /* Finds and downloads the real latest release as if this were the given older version.
       It verifies the checksum but never runs the setup program. */
    SelfUpdateInfo info;
    wchar_t error[MSGN], folder[PATHN], temp[PATHN], guid[40], file[PATHN];
    SelfUpdateCheck result = self_update_check(NULL, NULL, version, &info, error, COUNTOF(error));
    if (result == SELF_UPDATE_FAILED) { print(L"Check failed: %s", error); return 1; }
    if (result == SELF_UPDATE_CURRENT) { print(L"Up to date."); return 0; }
    print(L"Found %s at %s", info.version, info.download_url);
    GetTempPathW(PATHN, temp);
    new_guid_text(guid, COUNTOF(guid));
    path_join(folder, COUNTOF(folder), temp, L"MediaCenterUpdater.Tests");
    path_join(folder, COUNTOF(folder), folder, guid);
    dir_create(folder);
    if (!self_update_download(NULL, NULL, &info, folder, file, COUNTOF(file), error, COUNTOF(error)))
    {
        print(L"Download failed: %s", error);
        remove_tree(folder);
        return 1;
    }
    WIN32_FILE_ATTRIBUTE_DATA data = { 0 };
    GetFileAttributesExW(file, GetFileExInfoStandard, &data);
    print(L"Downloaded and verified %llu bytes.", ((uint64_t)data.nFileSizeHigh << 32) | data.nFileSizeLow);
    remove_tree(folder);
    return 0;
}

static bool verify_restart_for_pid(DWORD pid, const wchar_t *label, const wchar_t *folder)
{
    wchar_t exe[PATHN], exe_dir[PATHN], marker[PATHN], detail[256] = L"", expected[256];
    DWORD session = 0;
    app_exe_path(exe, COUNTOF(exe));
    path_dirname(exe_dir, COUNTOF(exe_dir), exe);
    ProcessIdToSessionId(GetCurrentProcessId(), &session);
    HANDLE token = proc_restart_token(pid);
    if (!token)
    {
        print(L"FAIL %s: proc_restart_token(%lu) failed (error %lu)", label, pid, GetLastError());
        return false;
    }
    swprintf_s(marker, COUNTOF(marker), L"%s\\%s.txt", folder, label);
    const wchar_t *args[] = { L"--check-restart", marker, L"-b0 & test" };
    bool launched = proc_restart(token, exe, args, COUNTOF(args), exe_dir, detail, COUNTOF(detail));
    CloseHandle(token);
    if (!launched)
    {
        print(L"FAIL %s: proc_restart failed (%s)", label, detail);
        return false;
    }
    char *data = NULL;
    size_t len = 0;
    for (int i = 0; i < 200; i++)
    {
        if (file_read_all(marker, 4096, &data, &len) == FR_OK && len > 0) break;
        xfree(data);
        data = NULL;
        Sleep(50);
    }
    wchar_t *text = data ? utf8_to_wide(data, (int)len) : NULL;
    swprintf_s(expected, COUNTOF(expected), L"elevated=0 session=%lu arg=-b0 & test", session);
    bool ok = text && wcscmp(text, expected) == 0;
    print(L"%s %s: %s", ok ? L"PASS" : L"FAIL", label, text ? text : L"(no output)");
    xfree(text);
    xfree(data);
    return ok;
}

static int inspect_restart(void)
{
    wchar_t temp[PATHN], guid[40], folder[PATHN];
    DWORD session = 0;
    ProcessIdToSessionId(GetCurrentProcessId(), &session);
    print(L"Parent: pid=%lu session=%lu admin=%d", GetCurrentProcessId(), session, is_administrator() ? 1 : 0);
    GetTempPathW(PATHN, temp);
    new_guid_text(guid, COUNTOF(guid));
    path_join(folder, COUNTOF(folder), temp, L"MediaCenterUpdater.Tests");
    path_join(folder, COUNTOF(folder), folder, guid);
    if (!dir_create(folder)) { print(L"FAIL could not create temp folder"); return 1; }

    bool ok = verify_restart_for_pid(GetCurrentProcessId(), L"self", folder);
    DWORD ids[2];
    if (proc_find(L"SABnzbd", ids, COUNTOF(ids)) >= 1)
        ok = verify_restart_for_pid(ids[0], L"sabnzbd", folder) && ok;
    if (proc_find(L"Plex Media Server", ids, COUNTOF(ids)) >= 1)
        ok = verify_restart_for_pid(ids[0], L"plex", folder) && ok;
    remove_tree(folder);
    return ok ? 0 : 1;
}

/* ---- The test suite ---- */

static const char *release_json(char *buffer, size_t cap, const char *tag, const char *name, const char *digest,
    const char *url, bool prerelease)
{
    _snprintf_s(buffer, cap, _TRUNCATE,
        "{\"tag_name\":\"%s\",\"prerelease\":%s,\"draft\":false,\"assets\":[{\"name\":\"%s\",\"digest\":\"%s\",\"browser_download_url\":\"%s\"}]}",
        tag, prerelease ? "true" : "false", name, digest, url);
    return buffer;
}

static SelfUpdateCheck parse_release_text(const char *json, const wchar_t *current, SelfUpdateInfo *info)
{
    wchar_t error[MSGN];
    JsonDoc *doc = json_parse_utf8(json, strlen(json));
    SelfUpdateCheck result = doc ? self_update_parse_release(doc->root, current, info, error, COUNTOF(error)) : SELF_UPDATE_FAILED;
    json_free(doc);
    return result;
}

static void test_input_boundaries(void)
{
    const char embedded[] = "{\"a\":1}\0{\"a\":2}";
    check(!json_parse_utf8(embedded, sizeof(embedded) - 1) && !json_parse_utf8("\"\xc0\x81\"", 4) &&
        !json_parse(L"{\"Name\\u0000suffix\":true}") && !json_parse(L"\"value\\u0000suffix\""),
        L"Invalid UTF-8 and embedded zeros cannot hide part of an update or setting");
    check(!json_parse(L"\"unfinished\\") && !json_parse(L"\"\\u0a\"") && !json_parse(L"\"line\nbreak\"") &&
        !json_parse(L"\"\\uD800\"") && !json_parse(L"\"\\uDC00\"") && !json_parse(L"\"\\uD800\\u0061\""),
        L"Truncated strings, raw controls and incomplete Unicode pairs are rejected");
    const char data[] = "\xef\xbb\xbf{\"title\":\"first\",\"title\":\"1234567890123456"
        "abc\\\"\\\\\\/\\b\\f\\n\\r\\t\\u00E9\\ud83d\\ude00\",\"status\":\"日本語\"}";
    JsonDoc *doc = json_parse_utf8(data, sizeof(data) - 1);
    check(doc && !wcscmp(json_string(doc->root, L"title"), L"1234567890123456abc\"\\/\b\f\n\r\té\U0001f600") &&
        !wcscmp(json_string(doc->root, L"status"), L"日本語"),
        L"Escaped pairs, literal Unicode and the last duplicate key survive in-place decoding");
    json_free(doc);

    wchar_t nested[131];
    wmemset(nested, '[', 65);
    wmemset(nested + 65, ']', 65);
    nested[130] = 0;
    check(!json_parse(nested), L"JSON nesting is limited to 64 levels");
    nested[129] = 0;
    doc = json_parse(nested + 1);
    check(doc != NULL, L"Exactly 64 nested arrays are accepted");
    json_free(doc);

    doc = json_parse(L"[-0,1,2.50e-3,{\"n\":-2147483648,\"\":12,\"b\":false},null]");
    const JsonValue *first = doc ? doc->root->first : NULL;
    const JsonValue *group = first && first->next && first->next->next ? first->next->next->next : NULL;
    int integer = 0;
    check(group && !wcscmp(first->text, L"-0") && !wcscmp(first->next->text, L"1") &&
        !wcscmp(first->next->next->text, L"2.50e-3") && json_int(json_get(group, L"n"), &integer) &&
        integer == INT_MIN && !wcscmp(json_text(group, L""), L"12") &&
        json_get(group, L"b") && json_get(group, L"b")->kind == JSON_FALSE &&
        group->next && group->next->kind == JSON_NULL,
        L"Adjacent JSON numbers keep their exact spelling and preserve surrounding tokens");
    json_free(doc);
    doc = json_parse(L"123.4E+5");
    check(doc && !wcscmp(doc->root->text, L"123.4E+5") && !json_int(doc->root, &integer) &&
        !json_parse(L"[-]") && !json_parse(L"1.") && !json_parse(L"[1e+]") && !json_parse(L"[01]") &&
        !json_parse(L"[1,]") && !json_parse(L"false true"), L"Root numbers and invalid JSON delimiters are handled safely");
    json_free(doc);

    static const wchar_t xml[] = L"\xFEFF<r>ok &#x1f600; &amp; é</r>";
    XmlDoc *tree = xml_parse((const char *)xml, sizeof(xml) - 2);
    check(tree && !wcscmp(tree->root->text, L"ok \U0001f600 & é"), L"UTF-16 XML accepts valid numbers, entities and text");
    xml_free(tree);
    static const wchar_t unpaired[] = { 0xfeff, '<', 'r', '>', 0xd800, '<', '/', 'r', '>' };
    check(!xml_parse((const char *)xml, sizeof(xml) - 1) && !xml_parse((const char *)unpaired, sizeof(unpaired)) &&
        !xml_parse("<r/>\0x", 6) && !xml_parse_text(L"<r>&#xD800;</r>"),
        L"XML rejects odd byte counts, incomplete character pairs and hidden trailing data");

    tree = xml_parse_text(L"<r>a<one>&amp;<inner>b</inner><![CDATA[<c>]]></one>d<two/>e</r>");
    const XmlNode *one = tree ? tree->root->first : NULL;
    check(one && one->first && one->next && !wcscmp(tree->root->text, L"a&b<c>de") &&
        !wcscmp(one->text, L"&b<c>") && !wcscmp(one->first->text, L"b") && !*one->next->text,
        L"Mixed XML content preserves each element's own range of decoded text");
    xml_free(tree);
    check(!json_parse(L"fals") && !json_parse(L"{\"a\":nu") && !json_parse(L"[true,tru") &&
        !json_parse(L"\"1234567812345678") && !json_parse(L"\"1234567812345678\\uD800\\uD"),
        L"Truncated keywords, escaped pairs and full blocks of text fail cleanly");

    Url url;
    static const wchar_t canonical[] = L"https://[::1]:8443/site?x=1#part";
    wchar_t address[COUNTOF(canonical)];
    check(url_parse(L"HTTPS://[::1]:8443/site?x=1#part", &url) &&
        url_format(&url, address, COUNTOF(address)) == COUNTOF(address) - 1 && !wcscmp(address, canonical) &&
        !url_format(&url, address, COUNTOF(address) - 1) && !address[0],
        L"URL formatting preserves the address and rejects a short buffer without leaving a partial URL");
    check(url_parse(L"https://user@host:443/path?x", &url) && url.userinfo[0] && url_parse(L"http://Host", &url) &&
        !url.userinfo[0] && !url.query[0] && !url.fragment[0] && url.port == 80 &&
        url_format(&url, address, COUNTOF(address)) && !wcscmp(address, L"http://host/"),
        L"Parsing a second URL resets optional fields and supplies default ports and paths");
    wchar_t escaped[8];
    url_escape_data(L"a b", escaped, 6);
    check(!wcscmp(escaped, L"a%20b"), L"URL escaping uses all the available output space");
    url_escape_data(L"a b", escaped, 4);
    check(!wcscmp(escaped, L"a"), L"A truncated URL never ends in a partial escape");
    DateTimeOffset when;
    check(dto_parse(L"2026-01-01T00:00:00+14:00", &when) && !dto_parse(L"2026-01-01T00:00:00-14:01", &when),
        L"Time zone offsets stop at fourteen hours");
    Version version;
    wchar_t long_tag[300] = L"1.2-";
    wmemset(long_tag + 4, 'a', 294);
    long_tag[298] = L'/';
    check(!version_parse(long_tag, &version) && !version_parse(L"1.2147483648", &version) &&
        version_parse(L"v1.2147483647+release.1", &version) && version.part[1] == INT_MAX,
        L"Version parsing checks the whole tag and detects numeric overflow");

    SettingsStore store;
    make_store(&store, L"limits");
    wchar_t path[PATHN];
    path_join(path, PATHN, store.data_directory, L"settings.json");
    write_text(path, "{\"ScheduleEnabled\":true,\"Theme\":\"This value cannot fit in the theme field\"}");
    AppSettings settings;
    store_load(&store, &settings);
    check(store.load_warning[0] && !settings.schedule_enabled && file_exists(path),
        L"Overlong settings preserve the original file and keep the schedule off");
    ActivityEntry entry;
    check(store_read_recent_activity(&store, &entry, -1) == 0 && store_read_recent_activity(&store, NULL, 1) == 0,
        L"An empty activity destination never returns a negative count");
    store_destroy(&store);
}


static void test_activity_order(void)
{
    SettingsStore history;
    make_store(&history, L"activity-order");
    wchar_t path[PATHN];
    path_join(path, PATHN, history.data_directory, L"activity.jsonl");

    /* The first ten lines are outside the history window even though their
       timestamps are newer. Vary the order, repeat timestamps, omit the last LF. */
    FILE *file = NULL;
    check(!_wfopen_s(&file, path, L"wb") && file, L"The activity ordering fixture opens");
    for (int i = 0; i < 110; i++)
    {
        if (i == 16) fputs("broken\n", file);
        else if (i == 67) fputs("\n", file);
        else fprintf(file, "{\"Time\":\"2026-11-%02dT00:00:%02dZ\",\"Message\":\"row-%d\",\"IsError\":%s}%s",
            i < 10 ? 2 : 1, i * 37 % 60, i, i % 2 ? "true" : "false", i == 109 ? "" : "\n");
    }
    check(fclose(file) == 0, L"The activity fixture closes without a final newline");

    ActivityEntry *rows = xalloc(101 * sizeof(*rows));
    static const int limits[] = { 1, 4, 30, 100, 101 };
    bool ok = true;
    for (size_t test = 0; test < COUNTOF(limits) && ok; test++)
    {
        int limit = limits[test], expected = limit < 98 ? limit : 98;
        memset(rows, 0, 101 * sizeof(*rows));
        rows[expected].message[0] = L'!';
        ok = store_read_recent_activity(&history, rows, limit) == expected && rows[expected].message[0] == L'!';
        int slot = 0;
        for (int second = 59; second >= 0 && ok && slot < expected; second--)
            for (int i = 109; i >= 10 && ok && slot < expected; i--)
            {
                if (i == 16 || i == 67 || i * 37 % 60 != second) continue;
                wchar_t message[32];
                swprintf_s(message, COUNTOF(message), L"row-%d", i);
                ok = !wcscmp(rows[slot].message, message) && rows[slot].is_error == (i % 2 != 0);
                slot++;
            }
        ok = ok && slot == expected;
    }
    check(ok, L"Only the last 100 lines compete for the requested rows, with stable ties and damaged lines skipped");

    check(!_wfopen_s(&file, path, L"wb") && file, L"The wide activity fixture opens");
    for (int i = 0; i < 125; i++)
        fprintf(file, "{\"Time\":\"2026-11-01T00:00:00Z\",\"Message\":\"%04d\",\"Padding\":\"%0400d\"}%s",
            i, i, i == 124 ? "" : "\r\n");
    check(!fclose(file) && store_read_recent_activity(&history, rows, 100) == 100 &&
        !wcscmp(rows[0].message, L"0124") && !wcscmp(rows[99].message, L"0025"),
        L"An expanded activity window finds all 100 complete lines across multiple read boundaries");
    xfree(rows);
    store_destroy(&history);
}

/* Only the transport tests use a socket. Bind an ephemeral loopback port for one response. */
typedef struct LocalReply
{
    SOCKET server;
    const char *text;
    int length;
    bool gzip_only;
    char request_line[128];
} LocalReply;

static DWORD WINAPI reply_once(void *state)
{
    LocalReply *reply = state;
    fd_set waiting;
    FD_ZERO(&waiting);
    FD_SET(reply->server, &waiting);
    struct timeval timeout = { 3, 0 };
    if (select(0, &waiting, NULL, NULL, &timeout) != 1) return 1;
    SOCKET client = accept(reply->server, NULL, NULL);
    if (client == INVALID_SOCKET) return 1;
    DWORD ms = 3000;
    setsockopt(client, SOL_SOCKET, SO_RCVTIMEO, (const char *)&ms, sizeof(ms));
    setsockopt(client, SOL_SOCKET, SO_SNDTIMEO, (const char *)&ms, sizeof(ms));
    char headers[4096] = { 0 };
    int used = 0;
    while (used < (int)sizeof(headers) - 1)
    {
        int n = recv(client, headers + used, (int)sizeof(headers) - 1 - used, 0);
        if (n <= 0) break;
        used += n;
        headers[used] = 0;
        if (strstr(headers, "\r\n\r\n")) break;
    }
    size_t line = strcspn(headers, "\r\n");
    if (line < COUNTOF(reply->request_line)) memcpy(reply->request_line, headers, line);
    reply->gzip_only = strstr(headers, "gzip") && !strstr(headers, "deflate");
    int length = reply->length;
    for (int sent = 0; sent < length;)
    {
        int n = send(client, reply->text + sent, length - sent, 0);
        if (n <= 0) break;
        sent += n;
    }
    shutdown(client, SD_SEND);
    closesocket(client);
    return 0;
}

static HttpStatus loopback_path(const char *reply, size_t bytes, HttpRequest request, HttpResponse *response,
    bool *gzip_only, const wchar_t *suffix, const char *expected)
{
    struct sockaddr_in address = { 0 };
    address.sin_family = AF_INET;
    address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    int length = sizeof(address);
    LocalReply local = { socket(AF_INET, SOCK_STREAM, IPPROTO_TCP), reply, (int)bytes };
    if (local.server == INVALID_SOCKET || bind(local.server, (SOCKADDR *)&address, length) ||
        getsockname(local.server, (SOCKADDR *)&address, &length) || listen(local.server, 1))
        check(false, L"An isolated HTTP listener can start");
    wchar_t url[96];
    swprintf_s(url, COUNTOF(url), L"http://127.0.0.1:%u%ls", (unsigned)ntohs(address.sin_port), suffix);
    request.url = url;
    request.timeout_ms = 3000;
    HANDLE worker = CreateThread(NULL, 0, reply_once, &local, 0, NULL);
    if (!worker) check(false, L"The local HTTP fixture can start");
    HttpStatus status = http_send(NULL, &request, response);
    if (WaitForSingleObject(worker, 5000) != WAIT_OBJECT_0) check(false, L"The local HTTP fixture finishes");
    CloseHandle(worker);
    closesocket(local.server);
    if (gzip_only) *gzip_only = local.gzip_only;
    if (expected) check(!strcmp(local.request_line, expected), L"The server receives the correct HTTP request target");
    return status;
}

static HttpStatus loopback_bytes(const char *reply, size_t bytes, HttpRequest request, HttpResponse *response, bool *gzip_only)
{
    return loopback_path(reply, bytes, request, response, gzip_only, L"/fixture", NULL);
}

static HttpStatus loopback(const char *reply, HttpRequest request, HttpResponse *response)
{
    return loopback_bytes(reply, strlen(reply), request, response, NULL);
}

static void test_http(void)
{
    static const char exact[] = "HTTP/1.1 200 OK\r\nContent-Length: 5\r\nConnection: close\r\n\r\nhello";
    static const char compressed[] = "HTTP/1.1 200 OK\r\nContent-Encoding: gzip\r\nContent-Length: 25\r\nConnection: close\r\n\r\n"
        "\x1f\x8b\x08\x00\x00\x00\x00\x00\x02\xff\xcb\x48\xcd\xc9\xc9\x07\x00\x86\xa6\x10\x36\x05\x00\x00\x00";
    static const char chunked[] = "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\nConnection: close\r\n\r\n"
        "2\r\nhe\r\n3\r\nllo\r\n0\r\n\r\n";
    static const char partial[] = "HTTP/1.1 200 OK\r\nContent-Length: 5\r\nConnection: close\r\n\r\nhi";
    static const char redirect[] = "HTTP/1.1 302 Found\r\nLocation: /next\r\nContent-Length: 8\r\nConnection: close\r\n\r\nredirect";
    WSADATA sockets;
    check(!WSAStartup(MAKEWORD(2, 2), &sockets), L"Windows sockets are available for loopback checks");
    HttpRequest request = { 0 };
    HttpResponse response;
    request.max_bytes = 5;
    check(loopback(exact, request, &response) == HTTP_OK && response.status == 200 &&
        response.body_length == 5 && !memcmp(response.body, "hello", 6), L"An exact-size HTTP body has a separate terminator");
    http_response_free(&response);
    static const struct { const wchar_t *suffix; const char *line; } paths[] = {
        { L"", "GET / HTTP/1.1" },
        { L"?q=two#omitted", "GET /?q=two HTTP/1.1" },
        { L"/a/path?q=one&b=two", "GET /a/path?q=one&b=two HTTP/1.1" },
        { L"/a/path?q=one#omitted", "GET /a/path?q=one HTTP/1.1" }
    };
    for (size_t i = 0; i < COUNTOF(paths); i++)
    {
        check(loopback_path(exact, sizeof(exact) - 1, request, &response, NULL, paths[i].suffix, paths[i].line) == HTTP_OK,
            L"A loopback request with a path, query or fragment succeeds");
        http_response_free(&response);
    }
    bool gzip_only = false;
    check(loopback_bytes(compressed, sizeof(compressed) - 1, request, &response, &gzip_only) == HTTP_OK &&
        gzip_only && response.body_length == 5 && !memcmp(response.body, "hello", 6),
        L"Windows requests gzip and applies the size limit to the decoded body");
    http_response_free(&response);
    check(loopback(chunked, request, &response) == HTTP_OK && response.body_length == 5 &&
        !memcmp(response.body, "hello", 6), L"A chunked response can use the full byte limit");
    http_response_free(&response);
    check(loopback(partial, request, &response) == HTTP_E_NETWORK && !response.body,
        L"A short response cannot pass as a complete file");
    request.max_bytes = 4;
    check(loopback(exact, request, &response) == HTTP_E_TOO_LARGE && !response.body &&
        loopback(chunked, request, &response) == HTTP_E_TOO_LARGE && !response.body,
        L"Both declared and streamed HTTP sizes are bounded");
    static const char header[] = "HTTP/1.1 200 OK\r\nConnection: close\r\n\r\n";
    size_t large = 128 * 1024 + 37;
    char *stream = xmalloc(sizeof(header) + large);
    memcpy(stream, header, sizeof(header) - 1);
    char *body = stream + sizeof(header) - 1;
    for (size_t i = 0; i < large; i++) body[i] = (char)('A' + i % 26);
    body[large] = 0;
    request.max_bytes = large;
    check(loopback(stream, request, &response) == HTTP_OK && response.body_length == large &&
        !memcmp(response.body, body, large + 1), L"Responses without a length survive several buffer expansions");
    http_response_free(&response);
    request.max_bytes--;
    check(loopback(stream, request, &response) == HTTP_E_TOO_LARGE && !response.body,
        L"A large streamed response one byte over the limit is discarded");
    xfree(stream);
    request.max_bytes = 4;
    request.method = L"HEAD";
    check(loopback("HTTP/1.1 200 OK\r\nContent-Length: 20\r\nConnection: close\r\n\r\n", request, &response) == HTTP_OK &&
        response.body && !response.body_length && !*response.body, L"HEAD reports the resource size without a body");
    http_response_free(&response);
    request.method = NULL;
    wchar_t target[PATHN];
    path_join(target, PATHN, directory, L"download.bin");
    request.save_path = target;
    request.save_create_new = true;
    check(loopback(redirect, request, &response) == HTTP_OK && response.status == 302 &&
        !wcscmp(response.location, L"/next") && !response.body && !file_exists(target),
        L"A download redirect returns only the location and never follows it automatically");
    check(loopback(chunked, request, &response) == HTTP_E_TOO_LARGE && !file_exists(target),
        L"A streamed download that grows past the limit leaves no partial file");
    request.max_bytes = 5;
    check(loopback(partial, request, &response) == HTTP_E_NETWORK && !file_exists(target),
        L"Early EOF removes a partial download even if Windows reports a successful read");
    check(loopback(exact, request, &response) == HTTP_OK && response.saved_bytes == 5 && !response.body &&
        loopback(exact, request, &response) == HTTP_E_FILE && file_exists(target),
        L"Exclusive downloads preserve an existing file on a second attempt");
    DeleteFileW(target);
    request.url = L"http://127.0.0.1/";
    request.deadline = GetTickCount64() - 1;
    check(http_send(NULL, &request, &response) == HTTP_E_TIMEOUT && !file_exists(target),
        L"Expired transfers stop before connecting or creating a file");
    WSACleanup();
}


static void test_unchanged_preferences(void)
{
    SettingsStore store;
    wchar_t path[PATHN], temp[PATHN], error[MSGN];
    AppSettings *s = xalloc(sizeof(*s));
    settings_defaults(s);
    str_copy(s->programs[APP_RADARR].api_key, KEYN, L"offline-test");
    make_store(&store, L"unchanged");
    sub_path(path, PATHN, store.data_directory, L"settings.json");
    sub_path(temp, PATHN, store.data_directory, L"settings.json.tmp");
    check(store_save_if_changed(&store, s, error, MSGN) && file_exists(path),
        L"The first automatic save always writes the settings file");

    /* Prevent a replacement so an unnecessary write cannot go unnoticed. */
    HANDLE deny = CreateFileW(temp, GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    check(deny != INVALID_HANDLE_VALUE && store_save_if_changed(&store, s, error, MSGN),
        L"Unchanged preferences need no temporary file");
    str_copy(s->programs[APP_RADARR].api_key, KEYN, L"offline-test-temporary-edit");
    str_copy(s->programs[APP_RADARR].api_key, KEYN, L"offline-test");
    check(store_save_if_changed(&store, s, error, MSGN),
        L"Restoring a key after typing a longer value avoids a needless write");
    check(!store_save_reviewed(&store, s, error, MSGN),
        L"An explicit save still checks that settings can be written");
    s->programs[APP_RADARR].api_key[0] = L'X';
    check(!store_save_if_changed(&store, s, error, MSGN) && !store_save_if_changed(&store, s, error, MSGN),
        L"An edited API key requires a write even when the previous attempt failed");
    s->programs[APP_RADARR].api_key[0] = L'o';
    s->app_update_timing.daily_minute = 33;
    check(!store_save_if_changed(&store, s, error, MSGN), L"A schedule edit requires a write");
    s->app_update_timing.daily_minute = 0;

    char *data;
    size_t length;
    check(file_read_all(path, 1 << 20, &data, &length) == FR_OK && strstr(data, "Dark"),
        L"Read the saved theme before simulating an external edit");
    memcpy(strstr(data, "Dark"), "Test", 4);
    write_text(path, data);
    xfree(data);
    check(!store_save_if_changed(&store, s, error, MSGN), L"A same-size file edit invalidates the last save");
    check(DeleteFileW(path) && !store_save_if_changed(&store, s, error, MSGN),
        L"A missing settings file cannot count as saved");
    CloseHandle(deny);
    check(store_save_if_changed(&store, s, error, MSGN) && file_exists(path),
        L"An automatic save retries when the destination becomes writable");
    write_text(path, "{ broken");
    store_load(&store, s);
    check(store.load_warning[0] && !store_save_if_changed(&store, s, error, MSGN),
        L"A load warning still requires explicit review");
    store_destroy(&store);
    xfree(s);
}

static void test_settings(void)
{
    AppSettings *defaults = xalloc(sizeof(AppSettings)), *loaded = xalloc(sizeof(AppSettings));
    SettingsStore store, upgrade;
    wchar_t path[PATHN], error[MSGN];
    char *data;
    size_t length;

    settings_defaults(defaults);
    check(wcscmp(defaults->theme, L"Dark") == 0 && defaults->minimize_to_tray && !defaults->schedule_enabled,
        L"Dark and tray defaults, schedule requires opt-in");
    make_store(&store, L"secrets");
    str_copy(defaults->programs[2].api_key, KEYN, L"test-key-not-real-4321");
    /* Pulsarr still uses the original Windows encryption format, just like Radarr and Sonarr in 0.4.5. */
    str_copy(defaults->programs[APP_PULSARR].api_key, KEYN, L"test-key-not-real-legacy");
    check(store_save(&store, defaults, error, COUNTOF(error)), L"Settings can be saved");
    sub_path(path, COUNTOF(path), store.data_directory, L"settings.json");
    file_read_all(path, 1 << 20, &data, &length);
    check(data && !strstr(data, "test-key-not-real"), L"API keys are encrypted on disk");
    char *legacy = strstr(data, "dpapi:");
    char *end = legacy ? strchr(legacy, '"') : NULL;
    check(end && end - legacy < 2048, L"An earlier encrypted key is available for the upgrade test");
    *end = 0;
    char old_settings[4096];
    _snprintf_s(old_settings, sizeof(old_settings), _TRUNCATE,
        "{\"Programs\":[{\"Id\":3,\"ServerUrl\":\"http://localhost:8989\",\"ApiKey\":\"%s\"}]}", legacy);
    xfree(data);
    store_load(&store, loaded);
    check(wcscmp(loaded->programs[2].api_key, defaults->programs[2].api_key) == 0, L"API keys round-trip for the Windows user");
    check(wcscmp(defaults->programs[2].api_key, L"test-key-not-real-4321") == 0, L"Saving does not replace the in-memory API key");
    file_read_all(path, 1 << 20, &data, &length);
    char *port = data ? strstr(data, "localhost:7878") : NULL;
    check(port && strstr(data, "dpapi2:"), L"Saved Radarr keys are protected for a specific address");
    memcpy(port, "localhost:9999", 14);
    write_text(path, data);
    xfree(data);
    store_load(&store, loaded);
    check(!loaded->programs[APP_RADARR].api_key[0] && store.load_warning[0] && !store_save(&store, loaded, error, COUNTOF(error)),
        L"Editing the saved server address cannot send its old key to a different port or silently replace it");
    write_text(path, "{ broken");
    store_load(&store, loaded);
    check(!loaded->schedule_enabled && store.load_warning[0], L"Corrupt settings cannot resume automatic updates");
    check(!store_save(&store, loaded, error, COUNTOF(error)) &&
        file_read_all(path, 1 << 20, &data, &length) == FR_OK && !strcmp(data, "{ broken"),
        L"Startup discovery and other automatic saves preserve a damaged settings file");
    xfree(data);
    check(store_save_reviewed(&store, loaded, error, COUNTOF(error)) && !store.load_warning[0],
        L"An explicit save after review unlocks future saves");
    sub_path(path, COUNTOF(path), store.data_directory, L"settings.previous.json");
    check(file_read_all(path, 1 << 20, &data, &length) == FR_OK && !strcmp(data, "{ broken"),
        L"Recovery keeps the original settings as a single backup");
    xfree(data);
    str_copy(loaded->programs[APP_SONARR].server_url, URLN, L"https://user:secret@localhost:8989");
    check(!store_save(&store, loaded, error, COUNTOF(error)) && !wcsstr(error, L"secret"),
        L"Addresses containing passwords cannot be saved in clear text");
    settings_defaults(loaded);
    bool all_wait = true;
    for (int i = 0; i < loaded->program_count; i++) all_wait = all_wait && loaded->programs[i].wait_while_in_use;
    check(all_wait, L"New installs wait while every app is in use");

    make_store(&upgrade, L"upgrade");
    sub_path(path, COUNTOF(path), upgrade.data_directory, L"settings.json");
    write_text(path, "{\"SettingsVersion\":2,\"ScheduleEnabled\":true}");
    store_load(&upgrade, loaded);
    check(upgrade.load_warning[0] && !loaded->schedule_enabled && !store_save(&upgrade, loaded, error, COUNTOF(error)),
        L"An unsupported settings version stays untouched until reviewed");
    write_text(path, "{\"ScheduleEnabled\":true,\"Programs\":[{\"AutoInstall\":false}]}");
    store_load(&upgrade, loaded);
    check(upgrade.load_warning[0] && !loaded->schedule_enabled && settings_program(loaded, APP_PLEX)->auto_install,
        L"A missing program ID cannot change Plex settings or resume a schedule");
    write_text(path, old_settings);
    store_load(&upgrade, loaded);
    check(!upgrade.load_warning[0] && !wcscmp(settings_program(loaded, APP_SONARR)->api_key, L"test-key-not-real-legacy") &&
        store_save(&upgrade, loaded, error, COUNTOF(error)) && file_read_all(path, 1 << 20, &data, &length) == FR_OK &&
        strstr(data, "dpapi2:") && !strstr(data, "dpapi:"), L"Existing Sonarr keys upgrade on save without re-entry");
    xfree(data);
    store_load(&upgrade, loaded);
    check(!upgrade.load_warning[0] && !wcscmp(settings_program(loaded, APP_SONARR)->api_key, L"test-key-not-real-legacy"),
        L"An upgraded key still works for the saved Sonarr address");
    write_text(path, "{\"Programs\":[{\"Id\":0,\"WaitWhileInUse\":false},{\"Id\":4,\"WaitWhileInUse\":false}]}");
    store_load(&upgrade, loaded);
    all_wait = loaded->program_count == APP_COUNT;
    for (int i = 0; i < loaded->program_count; i++) all_wait = all_wait && loaded->programs[i].wait_while_in_use;
    check(all_wait, L"Settings saved by 0.3.0 are upgraded once to wait while apps are in use");
    loaded->programs[0].wait_while_in_use = false;
    store_save(&upgrade, loaded, error, COUNTOF(error));
    store_load(&upgrade, loaded);
    check(!loaded->programs[0].wait_while_in_use, L"Turning waiting off after the upgrade is kept");

    /* A settings file written by the earlier .NET version of the app, as that version formats it. */
    write_text(path, "{\r\n  \"SettingsVersion\": 1,\r\n  \"Theme\": \"Light\",\r\n  \"MinimizeToTray\": false,\r\n  \"StartMinimized\": true,\r\n"
        "  \"ScheduleEnabled\": true,\r\n  \"ScheduleMode\": 1,\r\n  \"IntervalHours\": 12,\r\n  \"DailyHour\": 4,\r\n  \"DailyMinute\": 45,\r\n"
        "  \"LastScheduledRun\": null,\r\n  \"NextRun\": \"2026-11-16T04:45:00.1234567-06:00\",\r\n  \"AppUpdateCheck\": false,\r\n"
        "  \"AppUpdateInstall\": true,\r\n  \"LastAppUpdateCheck\": \"2026-11-15T09:30:00+00:00\",\r\n  \"Programs\": [\r\n"
        "    {\r\n      \"Id\": 2,\r\n      \"Enabled\": false,\r\n      \"AutoInstall\": false,\r\n      \"ServerUrl\": \"http://localhost:7878/radarr\",\r\n"
        "      \"ApiKey\": \"\",\r\n      \"WaitWhileInUse\": false\r\n    }\r\n  ]\r\n}");
    store_load(&upgrade, loaded);
    SYSTEMTIME next;
    time_to_parts(loaded->next_run.ticks, &next);
    check(!upgrade.load_warning[0] && wcscmp(loaded->theme, L"Light") == 0 && !loaded->minimize_to_tray && loaded->start_minimized &&
        loaded->schedule_enabled && loaded->schedule.mode == SCHEDULE_DAILY && loaded->schedule.interval_minutes == 12 * 60 &&
        loaded->schedule.interval_unit == INTERVAL_HOURS && loaded->schedule.daily_days == ALL_DAYS &&
        loaded->schedule.daily_hour == 4 && loaded->schedule.daily_minute == 45 && !loaded->last_scheduled_run.has && loaded->next_run.has &&
        next.wDay == 16 && next.wHour == 10 && next.wMinute == 45 && loaded->next_run.offset_minutes == -360 &&
        !loaded->app_update_check && loaded->app_update_install && loaded->last_app_update_check.has &&
        loaded->app_update_timing.mode == SCHEDULE_INTERVAL && loaded->app_update_timing.interval_minutes == 24 * 60 &&
        loaded->app_update_timing.interval_unit == INTERVAL_DAYS &&
        loaded->program_count == APP_COUNT && loaded->programs[0].id == APP_RADARR && !loaded->programs[0].enabled &&
        !loaded->programs[0].auto_install && !loaded->programs[0].wait_while_in_use &&
        wcscmp(loaded->programs[0].server_url, L"http://localhost:7878/radarr") == 0,
        L"Settings saved by the earlier .NET version load unchanged");

    loaded->schedule.mode = SCHEDULE_INTERVAL;
    loaded->schedule.interval_minutes = 45;
    loaded->schedule.interval_unit = INTERVAL_MINUTES;
    loaded->schedule.daily_days = (1 << 1) | (1 << 5);
    loaded->app_update_timing.mode = SCHEDULE_DAILY;
    loaded->app_update_timing.interval_minutes = 7 * 24 * 60;
    loaded->app_update_timing.daily_hour = 21;
    loaded->app_update_timing.daily_minute = 5;
    loaded->app_update_timing.daily_days = 1 << 0;
    store_save(&upgrade, loaded, error, COUNTOF(error));
    store_load(&upgrade, loaded);
    check(loaded->schedule.interval_minutes == 45 && loaded->schedule.interval_unit == INTERVAL_MINUTES && loaded->schedule.daily_days == ((1 << 1) | (1 << 5)),
        L"An interval in minutes and chosen days of the week are saved and read back");
    check(loaded->app_update_timing.mode == SCHEDULE_DAILY && loaded->app_update_timing.interval_minutes == 7 * 24 * 60 &&
        loaded->app_update_timing.interval_unit == INTERVAL_DAYS && loaded->app_update_timing.daily_hour == 21 &&
        loaded->app_update_timing.daily_minute == 5 && loaded->app_update_timing.daily_days == 1 << 0 &&
        loaded->schedule.mode == SCHEDULE_INTERVAL,
        L"The timing of checks for a new app version is saved and read back, apart from the update schedule");
    write_text(path, "{\"IntervalMinutes\":90,\"IntervalUnit\":1,\"DailyDays\":0}");
    store_load(&upgrade, loaded);
    check(loaded->schedule.interval_minutes == 90 && loaded->schedule.interval_unit == INTERVAL_MINUTES && loaded->schedule.daily_days == ALL_DAYS,
        L"An interval that is not whole hours is shown in minutes, and a schedule with no days runs every day");
    write_text(path, "{\"IntervalMinutes\":1,\"IntervalUnit\":9}");
    store_load(&upgrade, loaded);
    check(loaded->schedule.interval_minutes == INTERVAL_MIN_MINUTES && interval_from_unit(0, INTERVAL_HOURS) == 60 &&
        interval_from_unit(1000, INTERVAL_DAYS) == INTERVAL_MAX_MINUTES && interval_from_unit(3, INTERVAL_MINUTES) == INTERVAL_MIN_MINUTES,
        L"Intervals stay between 15 minutes and 30 days");

    ActivityEntry entry = { dto_now(), L"Updater", L"A \"quoted\" message \x2192 with\nnew line", true }, read_back[4];
    store_log(&upgrade, &entry);
    entry.time.ticks += TICKS_PER_SECOND;
    str_copy(entry.message, COUNTOF(entry.message), L"Second");
    entry.is_error = false;
    store_log(&upgrade, &entry);
    int entries = store_read_recent_activity(&upgrade, read_back, 4);
    check(entries == 2 && wcscmp(read_back[0].message, L"Second") == 0 && !read_back[0].is_error && read_back[1].is_error &&
        wcscmp(read_back[1].message, L"A \"quoted\" message \x2192 with\nnew line") == 0 && wcscmp(read_back[1].application, L"Updater") == 0,
        L"Recent activity is read back newest first");

    /* Tail-reading a log larger than the 128 KB window keeps the newest entries and breaks ties latest-written first. */
    SettingsStore big_log;
    make_store(&big_log, L"big-activity");
    sub_path(path, COUNTOF(path), big_log.data_directory, L"activity.jsonl");
    StrBuf log_buf;
    sb_init(&log_buf);
    wchar_t pad[700];
    wmemset(pad, L'x', 650);
    pad[650] = 0;
    for (int i = 0; i < 250; i++)
    {
        wchar_t row[1024];
        swprintf_s(row, COUNTOF(row), L"{\"Time\":\"2026-11-01T00:00:%02d.0000000+00:00\",\"Application\":\"App\",\"Message\":\"row-%03d-%s\",\"IsError\":false}\r\n",
            i % 60, i, pad);
        sb_append(&log_buf, row);
    }
    /* Two final entries with identical timestamps; the later-written one must appear first. */
    sb_append(&log_buf, L"{\"Time\":\"2026-11-02T12:00:00.0000000+00:00\",\"Application\":\"App\",\"Message\":\"tie-first\",\"IsError\":false}\r\n");
    sb_append(&log_buf, L"{\"Time\":\"2026-11-02T12:00:00.0000000+00:00\",\"Application\":\"App\",\"Message\":\"tie-second\",\"IsError\":false}\r\n");
    size_t log_bytes = 0;
    char *log_utf8 = wide_to_utf8(log_buf.p, &log_bytes);
    check(log_bytes > 150000 && file_write_all(path, log_utf8, log_bytes), L"Large activity log is written for tail-read test");
    xfree(log_utf8);
    sb_free(&log_buf);
    entries = store_read_recent_activity(&big_log, read_back, 4);
    check(entries == 4 && wcscmp(read_back[0].message, L"tie-second") == 0 && wcscmp(read_back[1].message, L"tie-first") == 0,
        L"Tail-reading a large activity log returns the newest entries in stable order");
    wchar_t previous_log[PATHN];
    path_join(previous_log, PATHN, big_log.data_directory, L"activity.previous.jsonl");
    HANDLE current = CreateFileW(path, GENERIC_WRITE, 0, NULL, OPEN_EXISTING, 0, NULL);
    check(current != INVALID_HANDLE_VALUE && SetFilePointer(current, 2000000, NULL, FILE_BEGIN) == 2000000 &&
        SetEndOfFile(current), L"The log rotation fixture reaches the byte limit");
    CloseHandle(current);
    HANDLE locked = CreateFileW(previous_log, GENERIC_WRITE, 0, NULL, CREATE_NEW, 0, NULL);
    WIN32_FILE_ATTRIBUTE_DATA attributes;
    check(locked != INVALID_HANDLE_VALUE && !store_log(&big_log, &entry) &&
        GetFileAttributesExW(path, GetFileExInfoStandard, &attributes) && attributes.nFileSizeLow == 2000000,
        L"A locked previous log cannot cause unlimited activity log growth");
    CloseHandle(locked);
    check(store_log(&big_log, &entry) && GetFileAttributesExW(previous_log, GetFileExInfoStandard, &attributes) &&
        attributes.nFileSizeLow == 2000000 && store_read_recent_activity(&big_log, read_back, 4) == 1,
        L"Rotation resumes after the previous log is unlocked and keeps one backup");
    store_destroy(&big_log);

    /* Embedded NUL bytes in JSON must be rejected. */
    static const char with_nul[] = "{\"a\":1}\0{\"b\":2}";
    JsonDoc *bad_json = json_parse_utf8(with_nul, sizeof(with_nul) - 1);
    check(!bad_json, L"JSON with embedded NUL bytes is rejected");
    json_free(bad_json);

    /* Direct process command-line query works for the current process without spawning PowerShell. */
    wchar_t *self_cmd = NULL;
    bool got_cmd = proc_command_line(GetCurrentProcessId(), &self_cmd);
    check(got_cmd && self_cmd && !str_blank(self_cmd), L"Native process command-line lookup reads the current process");
    xfree(self_cmd);

    store_destroy(&store);
    store_destroy(&upgrade);
    xfree(defaults);
    xfree(loaded);
}

typedef struct
{
    HANDLE first, second;
    DWORD caller;
    bool serial;
    volatile LONG calls[APP_COUNT], overlapped, background;
} CheckProbe;

static CallStatus probe_check(void *context, const ProgramSettings *program, ULONGLONG deadline, UpdateResult *result)
{
    CheckProbe *probe = context;
    ApplicationId id = program->id;
    InterlockedIncrement(&probe->calls[id]);
    if (GetCurrentThreadId() != probe->caller) InterlockedIncrement(&probe->background);
    result_set(result, id, STATE_UP_TO_DATE, L"1.0", L"1.0", L"Current");
    if (probe->serial) return CALL_OK;

    /* The two checks must be in progress together. A sequential implementation
       fails the assertion without relying on how quickly the machine runs. */
    if (id == APP_RADARR || id == APP_SONARR)
    {
        SetEvent(id == APP_RADARR ? probe->first : probe->second);
        if (WaitForSingleObject(id == APP_RADARR ? probe->second : probe->first, 5000) == WAIT_OBJECT_0)
            InterlockedIncrement(&probe->overlapped);
    }
    if (id == APP_SONARR || id == APP_PLEX)
    {
        str_copy(result->message, MSGN, L"Private provider details");
        return id == APP_SONARR ? CALL_TIMED_OUT : CALL_FAILED;
    }
    return CALL_OK;
}

static void test_parallel_checks(void)
{
    const ApplicationId order[] = { APP_RADARR, APP_SONARR, APP_PULSARR, APP_PLEX, APP_SABNZBD };
    AppSettings *settings = xalloc(sizeof(*settings));
    Recorder *recorder = xalloc(sizeof(*recorder));
    SettingsStore store;
    Coordinator coordinator;
    CheckProbe probe = { 0 };
    probe.caller = GetCurrentThreadId();
    probe.first = CreateEventW(NULL, TRUE, FALSE, NULL);
    probe.second = CreateEventW(NULL, TRUE, FALSE, NULL);
    check(probe.first && probe.second, L"Prepare independent app checks");
    only(settings, APP_COUNT, order);
    make_store(&store, L"parallel");
    UpdateProvider provider = { &probe, probe_check, NULL, NULL };
    coordinator_init(&coordinator, settings, &store, provider);
    check(!coordinator.parallel_checks, L"Providers opt into concurrent checks");
    coordinator.parallel_checks = true;
    coordinator.events.context = recorder;
    coordinator.events.result_changed = record_result;
    coordinator_run(&coordinator, false);
    check(probe.overlapped == 2 && !coordinator_is_busy(&coordinator),
        L"Independent checks overlap and the coordinator waits for all results");
    bool ordered = recorder->count == 2 * APP_COUNT;
    for (int i = 0; i < APP_COUNT && ordered; ++i)
    {
        UpdateResult *start = &recorder->results[i * 2], *end = start + 1;
        bool failed = order[i] == APP_SONARR || order[i] == APP_PLEX;
        ordered = probe.calls[order[i]] == 1 && start->id == order[i] && start->state == STATE_CHECKING &&
            end->id == order[i] && end->state == (failed ? STATE_ERROR : STATE_UP_TO_DATE) &&
            !wcsstr(end->message, L"Private");
    }
    check(ordered && wcsstr(recorder->results[3].message, L"timed out"),
        L"Each result is reported once in settings order with safe timeout and failure messages");
    probe.serial = true;
    probe.background = 0;
    coordinator_run(&coordinator, true);
    bool serial = probe.background == 0;
    for (int i = 0; i < APP_COUNT; ++i) serial = serial && probe.calls[i] == 2;
    check(serial, L"Install runs check one app at a time on the run thread");
    CloseHandle(probe.first);
    CloseHandle(probe.second);
    store_destroy(&store);
    xfree(recorder);
    xfree(settings);
}

static void test_coordinator(void)
{
    static const ApplicationId three[] = { APP_PLEX, APP_SABNZBD, APP_SONARR }, plex_only[] = { APP_PLEX };
    static const ApplicationId plex_sonarr[] = { APP_PLEX, APP_SONARR }, sonarr_only[] = { APP_SONARR };
    AppSettings *settings = xalloc(sizeof(AppSettings)), *loaded = xalloc(sizeof(AppSettings));
    Recorder *recorder = xalloc(sizeof(Recorder));
    FakeProvider fake;
    Coordinator coordinator;
    SettingsStore store;
    bool found;

    only(settings, 3, three);
    settings->programs[1].enabled = false;
    settings->programs[2].auto_install = false;
    make_store(&store, L"check");
    coordinator_init(&coordinator, settings, &store, fake_provider(&fake));
    coordinator_run(&coordinator, false);
    check(same_ids(fake.checked, fake.checked_count, plex_sonarr, 2) && fake.installed_count == 0,
        L"Check-only scans skip disabled apps and never install");
    fake.checked_count = 0;
    coordinator_run(&coordinator, true);
    check(same_ids(fake.installed, fake.installed_count, plex_only, 1), L"Automatic updates respect each program's install switch");

    only(settings, 3, three);
    settings->programs[2].wait_while_in_use = false;
    make_store(&store, L"in-use");
    coordinator_init(&coordinator, settings, &store, fake_provider(&fake));
    fake.usage[APP_PLEX] = USAGE_IN_USE;
    fake.usage[APP_SABNZBD] = USAGE_UNKNOWN;
    fake.usage[APP_SONARR] = USAGE_IN_USE;
    coordinator.events.context = recorder;
    coordinator.events.result_changed = record_result;
    int waiting = coordinator_run(&coordinator, true);
    check(same_ids(fake.installed, fake.installed_count, sonarr_only, 1),
        L"Apps set to wait are not updated while busy or when their activity cannot be checked");
    found = false;
    for (int i = 0; i < recorder->count; i++)
        found = found || (recorder->results[i].id == APP_PLEX && recorder->results[i].state == STATE_UPDATE_AVAILABLE &&
            wcsncmp(recorder->results[i].message, L"Update waiting", 14) == 0);
    check(waiting == 1 && found, L"A busy app keeps its available update and says it is waiting");
    check(!has_id(fake.usage_checked, fake.usage_count, APP_SONARR), L"Apps not set to wait are installed without a busy check");

    make_store(&store, L"idle");
    coordinator_init(&coordinator, settings, &store, fake_provider(&fake));
    coordinator_run(&coordinator, true);
    check(fake.installed_count == 3, L"Idle apps set to wait are updated normally");
    make_store(&store, L"check-only-usage");
    coordinator_init(&coordinator, settings, &store, fake_provider(&fake));
    coordinator_run(&coordinator, false);
    check(fake.usage_count == 0, L"Check-only scans never ask whether apps are busy");

    settings->schedule_enabled = true;
    settings->schedule.mode = SCHEDULE_DAILY;
    settings->next_run = dto_from_ticks(time_now() - TICKS_PER_MINUTE);
    make_store(&store, L"retry");
    coordinator_init(&coordinator, settings, &store, fake_provider(&fake));
    fake.usage[APP_PLEX] = USAGE_IN_USE;
    coordinator_evaluate_schedule(&coordinator);
    check(fake.checked_count == 3 && settings->next_run.ticks <= time_now() + IN_USE_RETRY_MINUTES * TICKS_PER_MINUTE + 5 * TICKS_PER_SECOND,
        L"A scheduled update that waited for a busy app retries in about 30 minutes");
    fake.usage[APP_PLEX] = USAGE_IDLE;
    fake.defer_install = true;
    settings->schedule.mode = SCHEDULE_INTERVAL;
    settings->schedule.interval_minutes = 24 * 60;
    settings->next_run = dto_from_ticks(time_now() - TICKS_PER_MINUTE);
    coordinator_evaluate_schedule(&coordinator);
    check(fake.checked_count == 6 && settings->next_run.ticks > time_now() &&
        settings->next_run.ticks <= time_now() + IN_USE_RETRY_MINUTES * TICKS_PER_MINUTE + 5 * TICKS_PER_SECOND,
        L"An install deferred after the initial activity check also gets the shorter retry interval");

    make_store(&store, L"failure");
    coordinator_init(&coordinator, settings, &store, fake_provider(&fake));
    fake.fail_id = APP_PLEX;
    recorder->count = 0;
    coordinator.events.context = recorder;
    coordinator.events.result_changed = record_result;
    coordinator_run(&coordinator, true);
    check(has_id(fake.checked, fake.checked_count, APP_SONARR) && !coordinator_is_busy(&coordinator),
        L"A failed app does not stop the remaining checks or leave the updater busy");
    found = false;
    for (int i = 0; i < recorder->count; i++)
        found = found || (recorder->results[i].id == APP_PLEX && recorder->results[i].state == STATE_ERROR &&
            !wcsstr(recorder->results[i].message, L"secret"));
    check(found, L"Provider exceptions do not leak credentials to the UI");

    only(settings, 1, plex_only);
    make_store(&store, L"overlap");
    coordinator_init(&coordinator, settings, &store, fake_provider(&fake));
    fake.block = CreateEventW(NULL, TRUE, FALSE, NULL);
    HANDLE first_run = CreateThread(NULL, 0, run_install_thread, &coordinator, 0, NULL);
    for (int i = 0; i < 500 && fake.checked_count == 0; i++) Sleep(10);
    coordinator_run(&coordinator, true);
    check(fake.checked_count == 1, L"Overlapping manual and scheduled runs are excluded");
    SetEvent(fake.block);
    WaitForSingleObject(first_run, INFINITE);
    CloseHandle(first_run);
    CloseHandle(fake.block);
    check(fake.installed_count == 1, L"Overlapping requests cannot install an update twice");

    only(settings, 1, plex_only);
    settings->schedule_enabled = true;
    settings->schedule.interval_minutes = 6 * 60;
    settings->next_run = dto_from_ticks(time_now() - 3 * TICKS_PER_DAY);
    make_store(&store, L"schedule");
    coordinator_init(&coordinator, settings, &store, fake_provider(&fake));
    coordinator_evaluate_schedule(&coordinator);
    coordinator_evaluate_schedule(&coordinator);
    check(fake.checked_count == 1 && settings->next_run.ticks > time_now(), L"A missed schedule runs once and advances to the next interval");
    store_load(&store, loaded);
    check(loaded->next_run.has && loaded->next_run.ticks == settings->next_run.ticks, L"Next scheduled run survives restart");
    wchar_t blocked[PATHN], error[MSGN];
    sub_path(blocked, PATHN, store.data_directory, L"settings.json.tmp");
    HANDLE deny = CreateFileW(blocked, GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    check(deny != INVALID_HANDLE_VALUE, L"Simulate a temporarily locked settings file");
    DateTimeOffset last = settings->last_scheduled_run, due = dto_from_ticks(time_now() - TICKS_PER_MINUTE);
    settings->next_run = due;
    check(coordinator_schedule_due(&coordinator, error, COUNTOF(error)) == SCHEDULE_SAVE_FAILED &&
        settings->last_scheduled_run.ticks == last.ticks && settings->next_run.ticks == due.ticks,
        L"A failed schedule save preserves both the previous run and the overdue check");
    CloseHandle(deny);
    coordinator_evaluate_schedule(&coordinator);
    coordinator_evaluate_schedule(&coordinator);
    check(fake.checked_count == 2 && settings->next_run.ticks > time_now(), L"An overdue check runs exactly once after saving recovers");
    settings->schedule_enabled = false;
    settings->next_run = dto_from_ticks(time_now() - TICKS_PER_MINUTE);
    coordinator_evaluate_schedule(&coordinator);
    check(fake.checked_count == 2, L"Disabling the schedule blocks overdue work");

    SYSTEMTIME parts = { 2026, 9, 0, 11, 16, 0, 0, 0 }, local;
    DateTimeOffset now = { true, time_from_parts(&parts), 0 };
    settings->schedule.interval_minutes = 45;
    DateTimeOffset next = coordinator_compute_next_run(&settings->schedule, now);
    check(next.ticks - now.ticks == 45 * TICKS_PER_MINUTE, L"An interval can be shorter than an hour");
    settings->schedule.interval_minutes = 3 * 24 * 60;
    check(coordinator_compute_next_run(&settings->schedule, now).ticks - now.ticks == 3 * TICKS_PER_DAY, L"An interval can be several days");

    settings->schedule.mode = SCHEDULE_DAILY;
    settings->schedule.daily_hour = 3;
    settings->schedule.daily_minute = 15;
    next = coordinator_compute_next_run(&settings->schedule, now);
    time_to_local(next.ticks, &local);
    check(next.ticks > now.ticks && next.ticks - now.ticks <= 25 * TICKS_PER_HOUR && local.wHour == 3 && local.wMinute == 15,
        L"Daily schedule uses the next occurrence in local time");
    settings->schedule.daily_hour = 1;
    settings->schedule.daily_minute = 30;
    SYSTEMTIME repeated = { 2026, 11, 0, 1, 6, 15, 0, 0 };      /* 1:15 at UTC-5, inside the repeated hour in North America */
    now.ticks = time_from_parts(&repeated);
    check(coordinator_compute_next_run(&settings->schedule, now).ticks > now.ticks, L"Repeated daylight-saving hour cannot produce a past next-run time");
    /* Every minute across two years, a day at a time, must give a later time that lands on the requested minute. */
    bool consistent = true;
    for (int day = 0; day < 730 && consistent; day++)
    {
        for (int hour = 0; hour < 24 && consistent; hour += 1)
        {
            settings->schedule.daily_hour = hour;
            settings->schedule.daily_minute = 30;
            SYSTEMTIME start = { 2026, 1, 0, 1, 0, 0, 0, 0 };
            now.ticks = time_from_parts(&start) + day * TICKS_PER_DAY + 17 * TICKS_PER_MINUTE;
            next = coordinator_compute_next_run(&settings->schedule, now);
            consistent = next.ticks > now.ticks && next.ticks - now.ticks <= 25 * TICKS_PER_HOUR + TICKS_PER_MINUTE;
        }
    }
    check(consistent, L"Daily schedule always moves forward, by a day at most, on every day of the year");

    /* Chosen days: every start day across two years, for each single day and for a weekend pair. */
    static const int day_sets[] = { 1 << 0, 1 << 1, 1 << 2, 1 << 3, 1 << 4, 1 << 5, 1 << 6, (1 << 0) | (1 << 6) };
    settings->schedule.daily_hour = 3;
    consistent = true;
    for (int set = 0; set < (int)COUNTOF(day_sets) && consistent; set++)
    {
        settings->schedule.daily_days = day_sets[set];
        int64_t longest = (day_sets[set] == ((1 << 0) | (1 << 6)) ? 6 : 7) * TICKS_PER_DAY + 2 * TICKS_PER_HOUR;
        for (int day = 0; day < 730 && consistent; day++)
        {
            SYSTEMTIME start = { 2026, 1, 0, 1, 0, 0, 0, 0 };
            now.ticks = time_from_parts(&start) + day * TICKS_PER_DAY + 17 * TICKS_PER_MINUTE;
            next = coordinator_compute_next_run(&settings->schedule, now);
            time_to_local(next.ticks, &local);
            consistent = next.ticks > now.ticks && next.ticks - now.ticks <= longest && (day_sets[set] & (1 << local.wDayOfWeek)) &&
                local.wMinute == 30;
        }
    }
    check(consistent, L"A schedule for chosen days of the week only runs on those days, at the requested time");
    settings->schedule.daily_days = 0;
    SYSTEMTIME anytime = { 2026, 6, 0, 10, 12, 0, 0, 0 };
    now.ticks = time_from_parts(&anytime);
    check(coordinator_compute_next_run(&settings->schedule, now).ticks - now.ticks <= 25 * TICKS_PER_HOUR, L"A schedule with no days chosen still runs daily");
    settings->schedule.daily_days = ALL_DAYS;

    Version version;
    check(version_parse(L"v1.2.3", &version) && version.part[0] == 1 && version.part[1] == 2 && version.part[2] == 3 && version.part[3] == 0,
        L"Official release tags compare with normalized installed versions");
    check(!version_parse(L"unknown", &version), L"Unknown versions cannot be treated as update candidates");
    check(version_parse(L"1.41.3.9314-a0bfb8370", &version) && version.part[3] == 9314 && !version_parse(L"1", &version) &&
        !version_parse(L"1.2.3.4.5", &version) && !version_parse(L"1.2-", &version) && !version_parse(L"1.2 beta", &version),
        L"Version labels are accepted and malformed versions are refused");

    store_destroy(&store);
    xfree(settings);
    xfree(loaded);
    xfree(recorder);
}

static void test_discovery(void)
{
    wchar_t root[PATHN], radarr[PATHN], config[PATHN], address[300], computer[MAX_COMPUTERNAME_LENGTH + 1], executable[PATHN];
    wchar_t other[PATHN], command[PATHN + 8], folder[PATHN];
    DWORD size = COUNTOF(computer);
    KeyDiscovery *found = xalloc(sizeof(KeyDiscovery));
    PulsarrSetup setup;

    sub_path(root, COUNTOF(root), directory, L"local-setup");
    sub_path(radarr, COUNTOF(radarr), root, L"Radarr");
    dir_create(radarr);
    sub_path(config, COUNTOF(config), radarr, L"config.xml");
    discover_api_key(APP_RADARR, L"http://localhost:7878", root, found);
    check(!found->found && !found->api_key[0], L"Missing application settings leave the API key empty");
    write_text(config, "<Config><Port>7878</Port><ApiKey>test-discovered-key</ApiKey><UrlBase></UrlBase></Config>");
    discover_api_key(APP_RADARR, L"http://localhost:7878", root, found);
    check(found->found && wcscmp(found->api_key, L"test-discovered-key") == 0,
        L"Local retrieval finds the key in the matching application's existing settings");
    check(!wcsstr(found->message, L"test-discovered-key"), L"Discovery status and diagnostic text do not reveal API keys");
    GetComputerNameW(computer, &size);
    swprintf_s(address, COUNTOF(address), L"http://%s:7878", computer);
    discover_api_key(APP_RADARR, address, root, found);
    check(found->found, L"This PC's exact computer name is supported for local retrieval");
    discover_api_key(APP_RADARR, L"http://other-computer.invalid:7878", root, found);
    check(!found->found, L"A local API key is never discovered for another computer's address");
    discover_api_key(APP_RADARR, L"http://localhost:9999", root, found);
    check(!found->found, L"Another local port cannot receive the wrong application's key");
    discover_api_key(APP_RADARR, L"http://localhost:7878/another-instance", root, found);
    check(!found->found, L"Another base path cannot receive the wrong application's key");
    write_text(config, "<Config><Port>7878</Port><ApiKey>test-discovered-key</ApiKey><UrlBase>/radarr</UrlBase></Config>");
    discover_api_key(APP_RADARR, L"http://127.0.0.1:7878/radarr/", root, found);
    check(found->found, L"Retrieval accepts the configured base path and loopback address");
    write_text(config, "<Config><Port>7878</Port><ApiKey> </ApiKey></Config>");
    discover_api_key(APP_RADARR, L"http://localhost:7878", root, found);
    check(!found->found, L"An empty API key is reported without filling a field");
    write_text(config, "<Config><ApiKey>test-secret");
    discover_api_key(APP_RADARR, L"http://localhost:7878", root, found);
    check(!found->found && !wcsstr(found->message, L"test-secret"), L"Malformed settings fail without exposing configuration contents");
    write_text(config, "<!DOCTYPE Config [<!ENTITY key 'test-secret'>]><Config><ApiKey>&key;</ApiKey></Config>");
    discover_api_key(APP_RADARR, L"http://localhost:7878", root, found);
    check(!found->found, L"Configuration retrieval prohibits XML document type declarations");
    char *large = xalloc(1000100);
    strcpy_s(large, 1000100, "<Config><ApiKey>");
    memset(large + 16, 'x', 1000000);
    strcpy_s(large + 1000016, 80, "</ApiKey></Config>");
    write_text(config, large);
    xfree(large);
    discover_api_key(APP_RADARR, L"http://localhost:7878", root, found);
    check(!found->found, L"Oversized configuration files are rejected before parsing");
    write_text(config, "\xEF\xBB\xBF<?xml version=\"1.0\"?>\r\n<!-- settings -->\r\n<Config>\r\n  <BindAddress>*</BindAddress>\r\n  <Port>7878</Port>\r\n"
        "  <SslPort>9898</SslPort>\r\n  <EnableSsl>False</EnableSsl>\r\n  <ApiKey>abc&amp;def&#x31;<![CDATA[<2>]]></ApiKey>\r\n  <UrlBase />\r\n</Config>\r\n");
    discover_api_key(APP_RADARR, L"http://localhost:7878", root, found);
    check(found->found && wcscmp(found->api_key, L"abc&def1<2>") == 0, L"A settings file as Radarr writes it is read, including escaped characters");
    discover_api_key(APP_RADARR, L"https://localhost:9898", root, found);
    check(!found->found, L"An HTTPS address is not matched when the application has HTTPS turned off");

    sub_path(folder, COUNTOF(folder), directory, L"Pulsarr");
    sub_path(executable, COUNTOF(executable), folder, L"pulsarr-service.exe");
    swprintf_s(command, COUNTOF(command), L"\"%s\"", executable);
    evaluate_pulsarr_setup(true, executable, true, true, command, L"startafterinstall,firewall", &setup);
    check(setup.supported && wcsstr(setup.message, L"no reinstall"), L"A matching official Pulsarr service with saved options satisfies the requirement as-is");
    evaluate_pulsarr_setup(false, L"", false, false, NULL, NULL, &setup);
    check(!setup.supported, L"Unregistered Pulsarr copies cannot claim automatic-update support");
    evaluate_pulsarr_setup(true, executable, true, false, NULL, L"", &setup);
    check(!setup.supported, L"A Pulsarr installation without its Windows service needs setup");
    sub_path(folder, COUNTOF(folder), directory, L"Other");
    sub_path(other, COUNTOF(other), folder, L"pulsarr-service.exe");
    swprintf_s(command, COUNTOF(command), L"\"%s\"", other);
    evaluate_pulsarr_setup(true, executable, true, true, command, L"", &setup);
    check(!setup.supported, L"A service for a different Pulsarr copy cannot claim automatic-update support");
    swprintf_s(command, COUNTOF(command), L"\"%s\"", executable);
    evaluate_pulsarr_setup(true, executable, true, true, command, NULL, &setup);
    check(!setup.supported, L"Pulsarr support requires saved installation choices so updates can preserve them");
    swprintf_s(command, COUNTOF(command), L"%s --service", executable);
    evaluate_pulsarr_setup(true, executable, true, true, command, L"", &setup);
    check(setup.supported, L"A service command without quotes is matched up to its program name");
    xfree(found);
}

static void test_usage(void)
{
    wchar_t data[PATHN], keys[PATHN], path[PATHN], database[PATHN], broken[PATHN], base[256], ini[PATHN];
    int port, sessions;
    SabnzbdConfig *sab = xalloc(sizeof(SabnzbdConfig));
    KeyDiscovery *found = xalloc(sizeof(KeyDiscovery));
    ProgramSettings *program = xalloc(sizeof(ProgramSettings));
    Url *url = xalloc(sizeof(Url));
    UsageResult usage;
    UpdateResult *result = xalloc(sizeof(UpdateResult));

    read_sabnzbd_config(L"__version__ = 19\n[misc]\nhost = 0.0.0.0\nport = 8090\nurl_base = /sab\napi_key = test-sab-key\nenable_https = 0\n[servers]\n[[news]]\nport = 563\n", sab);
    check(wcscmp(sab->host, L"127.0.0.1") == 0 && sab->port == 8090 && !sab->https && wcscmp(sab->url_base, L"/sab") == 0 &&
        wcscmp(sab->api_key, L"test-sab-key") == 0, L"SABnzbd's address and key are read from its [misc] settings only");
    read_sabnzbd_config(L"[misc]\nenable_https = 1\n", sab);
    check(sab->https, L"SABnzbd with HTTPS on its main port is checked over HTTPS");
    JsonDoc *doc = json_parse(L"{\"MediaContainer\":{\"size\":2}}");
    check(doc && count_plex_sessions(doc->root, &sessions) && sessions == 2, L"Plex stream count comes from its sessions list");
    json_free(doc);

    sub_path(data, COUNTOF(data), directory, L"pulsarr-data");
    dir_create(data);
    read_pulsarr_address(data, &port, base, COUNTOF(base));
    check(port == 3003 && !base[0], L"Pulsarr defaults to port 3003");
    sub_path(path, COUNTOF(path), data, L".env");
    write_text(path, "# comment\nport=4000\nlistenPort=3100\nbasePath=/pulsarr\n");
    read_pulsarr_address(data, &port, base, COUNTOF(base));
    check(port == 3100 && wcscmp(base, L"/pulsarr") == 0, L"Pulsarr's listen port and base path come from its .env file");

    sub_path(keys, COUNTOF(keys), directory, L"pulsarr-keys");
    discover_pulsarr_api_key(keys, found);
    check(!found->found, L"A missing Pulsarr data folder finds no key");
    sub_path(path, COUNTOF(path), keys, L"db");
    dir_create(path);
    check(pulsarr_requires_api_key(keys), L"Pulsarr requires sign-in by default");
    sub_path(path, COUNTOF(path), keys, L".env");
    write_text(path, "authenticationMethod=required\n");
    check(pulsarr_requires_api_key(keys), L"Pulsarr's required sign-in setting is read from its .env file");
    write_text(path, "authenticationMethod=requiredExceptLocal\n");
    check(!pulsarr_requires_api_key(keys), L"Pulsarr's requiredExceptLocal sign-in setting is read from its .env file");
    write_text(path, "authenticationMethod=disabled\n");
    check(!pulsarr_requires_api_key(keys), L"Pulsarr's disabled sign-in setting is read from its .env file");
    discover_pulsarr_api_key(keys, found);
    check(!found->found && wcsstr(found->message, L"database was not found"), L"A missing Pulsarr database is reported");
    sub_path(database, COUNTOF(database), keys, L"db\\pulsarr.db");
    sqlite_execute(database, "CREATE TABLE admin_users (id integer PRIMARY KEY, role text); "
        "CREATE TABLE api_keys (id integer PRIMARY KEY AUTOINCREMENT, name text, key text, created_at datetime, is_active boolean DEFAULT '1', user_id integer NULL);");
    discover_pulsarr_api_key(keys, found);
    check(!found->found && wcsstr(found->message, L"Utilities"), L"Pulsarr without a key says where to create one");
    sqlite_execute(database, "INSERT INTO admin_users VALUES (1, 'admin'); "
        "INSERT INTO api_keys (name, key, created_at, is_active, user_id) VALUES ('old', 'test-pulsarr-old', '2026-01-01', 1, 1); "
        "INSERT INTO api_keys (name, key, created_at, is_active, user_id) VALUES ('revoked', 'test-pulsarr-revoked', '2026-03-01', 0, 1); "
        "INSERT INTO api_keys (name, key, created_at, is_active, user_id) VALUES ('orphan', 'test-pulsarr-orphan', '2026-04-01', 1, NULL); "
        "INSERT INTO api_keys (name, key, created_at, is_active, user_id) VALUES ('new', 'test-pulsarr-new', '2026-02-01', 1, 1);");
    discover_pulsarr_api_key(keys, found);
    check(found->found && wcscmp(found->api_key, L"test-pulsarr-new") == 0, L"The newest active admin key is read from Pulsarr's database");
    check(!wcsstr(found->message, L"test-pulsarr"), L"Pulsarr discovery messages never include the key");
    check(file_exists(database) && sqlite_count(database, "SELECT count(*) FROM api_keys") == 4, L"Reading Pulsarr's key does not change its database");
    write_text(path, "dbType=postgres\n");
    discover_pulsarr_api_key(keys, found);
    check(!found->found, L"Pulsarr on PostgreSQL asks for the key to be pasted");
    write_text(path, "");
    sub_path(broken, COUNTOF(broken), directory, L"pulsarr-broken");
    sub_path(path, COUNTOF(path), broken, L"db");
    dir_create(path);
    sub_path(path, COUNTOF(path), broken, L"db\\pulsarr.db");
    write_text(path, "not a database");
    discover_pulsarr_api_key(broken, found);
    check(!found->found && !wcsstr(found->message, broken), L"An unreadable Pulsarr database fails without showing its path");

    FakeHttp *http = xalloc(sizeof(FakeHttp));
    Providers providers;
    http->status = 200;
    http->body = "{}";
    sub_path(ini, COUNTOF(ini), directory, L"sabnzbd.ini");
    write_text(ini, "[misc]\nport = 8080\napi_key = test-sab-key\n");
    providers_init(&providers, fake_send, http);
    providers.sabnzbd_config_override = ini;
    providers.pulsarr_data_override = data;
    UpdateProvider provider = providers_interface(&providers);
    ULONGLONG deadline = GetTickCount64() + 60000;

    program_defaults(program, APP_RADARR);
    str_copy(program->api_key, KEYN, L"test-token");
    http->body = "[{\"name\":\"RefreshMonitoredDownloads\",\"status\":\"started\"},{\"name\":\"MoviesSearch\",\"commandName\":\"Movies Search\",\"status\":\"completed\"}]";
    provider.check_usage(provider.context, program, deadline, &usage);
    check(usage.state == USAGE_IDLE, L"Routine Radarr housekeeping does not count as in use");
    http->body = "[{\"name\":\"MoviesSearch\",\"commandName\":\"Movies Search\",\"status\":\"started\"}]";
    provider.check_usage(provider.context, program, deadline, &usage);
    check(usage.state == USAGE_IN_USE && wcsstr(usage.message, L"Movies Search"), L"A running Radarr search counts as in use");
    check(http->last_deadline == deadline, L"Activity requests use the caller's deadline");
    http->body = "[]";
    check(provider.check_usage(provider.context, program, GetTickCount64(), &usage) == CALL_TIMED_OUT,
        L"An expired activity check cannot approve installation");
    http->body = "[{\"name\":\"Backup\",\"status\":\"started\"}]";
    check(!providers_install_ready(&providers, program, result) && result->state == STATE_UPDATE_AVAILABLE,
        L"An active Radarr backup blocks installation");
    http->body = "[{\"name\":\"MoviesSearch\",\"status\":\" \"}]";
    check(!providers_install_ready(&providers, program, result) && result->state == STATE_ERROR,
        L"A blank task status cannot indicate an idle application");
    http->body = "{\"queue\":{\"paused\":false,\"noofslots_total\":3}}";
    program_defaults(program, APP_SABNZBD);
    provider.check_usage(provider.context, program, deadline, &usage);
    check(usage.state == USAGE_IN_USE, L"An active SABnzbd download counts as in use");
    check(url_parse(http->last_url, url) && wcscmp(url->path, L"/sabnzbd/api") == 0 && wcsstr(url->query, L"mode=queue"),
        L"SABnzbd is checked through its local API");
    http->body = "{\"MediaContainer\":{\"size\":0}}";
    program_defaults(program, APP_PLEX);
    provider.check_usage(provider.context, program, deadline, &usage);
    check(usage.state == USAGE_IDLE, L"Plex with no streams is idle");
    http->status = 401;
    program_defaults(program, APP_PULSARR);
    provider.check_usage(provider.context, program, deadline, &usage);
    check(usage.state == USAGE_UNKNOWN && wcsstr(usage.message, L"API key") && url_parse(http->last_url, url) && url->port == 3100,
        L"Pulsarr asks for an API key when its check is refused");
    http->status = 200;
    http->refuse = true;
    program_defaults(program, APP_PLEX);
    provider.check_usage(provider.context, program, deadline, &usage);
    check(usage.state == USAGE_UNKNOWN && !providers_install_ready(&providers, program, result) && result->state == STATE_ERROR,
        L"Connection failure is inconclusive and blocks installation");
    http->refuse = false;
    http->body = "{\"MediaContainer\":{}}";
    check(!providers_install_ready(&providers, program, result) && result->state == STATE_ERROR,
        L"An incomplete session response cannot prove Plex is idle");
    http->body = "{\"MediaContainer\":{\"size\":0}}";
    provider.check_usage(provider.context, program, deadline, &usage);
    http->body = "{\"MediaContainer\":{\"size\":1}}";
    check(usage.state == USAGE_IDLE && !providers_install_ready(&providers, program, result) &&
        result->state == STATE_UPDATE_AVAILABLE && wcsstr(result->message, L"streaming"),
        L"A Plex stream started during the download defers the verified installer");
    program->wait_while_in_use = false;
    check(providers_install_ready(&providers, program, result), L"Explicitly disabled activity checks also skip the final check");
    program_defaults(program, APP_PULSARR);
    http->body = "{}";
    check(!providers_install_ready(&providers, program, result) && result->state == STATE_ERROR,
        L"Missing Pulsarr workflow status blocks installation");
    program_defaults(program, APP_SABNZBD);
    http->body = "{\"queue\":{},\"history\":{}}";
    check(!providers_install_ready(&providers, program, result) && result->state == STATE_ERROR,
        L"Incomplete SABnzbd counters do not indicate an empty queue");
    http->body = "{\"queue\":{\"noofslots_total\":\"unknown\",\"noofslots\":0},\"history\":{\"slots\":[]}}";
    check(!providers_install_ready(&providers, program, result) && result->state == STATE_ERROR,
        L"A malformed SABnzbd total cannot fall back to a zero page count");
    http->body = "{\"queue\":{\"noofslots_total\":0,\"noofslots\":2},\"history\":{\"slots\":[]}}";
    check(!providers_install_ready(&providers, program, result), L"Contradictory queue counts cannot approve an update");
    http->body = "{\"queue\":{\"noofslots\":0},\"history\":{\"slots\":[]}}";
    check(providers_install_ready(&providers, program, result), L"An older SABnzbd queue without a total is supported");

    memset(http, 0, sizeof(*http));
    http->feed = true;
    http->status = 200;
    http->installed_version = L"1.0.0";
    http->available_version = L"2.0.0";
    http->installable = true;
    program_defaults(program, APP_RADARR);
    str_copy(program->server_url, URLN, L"http://localhost:7878/radarr");
    str_copy(program->api_key, KEYN, L"test-token");
    provider.check(provider.context, program, deadline, result);
    check(result->state == STATE_UPDATE_AVAILABLE && http->path_count == 2 &&
        wcscmp(http->paths[0], L"/radarr/api/v3/system/status") == 0 && wcscmp(http->paths[1], L"/radarr/api/v3/update") == 0,
        L"Arr checks preserve URL base paths and recognize a newer release");
    check(http->authenticated == 2 && http->posts == 0, L"Read-only provider checks authenticate without posting an update command");
    check(http->last_deadline == deadline, L"Version requests preserve the caller's deadline");
    UpdateResult before = *result;
    str_copy(program->api_key, KEYN, L"test-token\r\nAnother: value");
    provider.check(provider.context, program, deadline, result);
    check(http->path_count == 2 && result->state == STATE_ERROR,
        L"A key containing a line break is rejected before sending a request");
    str_copy(program->api_key, KEYN, L"  test-token \t");
    provider.check(provider.context, program, deadline, result);
    check(http->authenticated == 4 && http->path_count == 4 && !http->posts && result->state == STATE_UPDATE_AVAILABLE,
        L"Both provider requests use the same trimmed key");
    str_copy(program->api_key, KEYN, L"test-token");
    http->commands = "[{\"name\":\"MoviesSearch\",\"status\":\"started\"}]";
#ifdef MCU_DEV
    for (int id = 0; id < APP_COUNT; id++)
    {
        ProgramSettings dev;
        program_defaults(&dev, (ApplicationId)id);
        int requests = http->path_count;
        provider.install(provider.context, &dev, &before, deadline, result);
        check(result->state == STATE_NEEDS_SETUP && http->path_count == requests && !http->posts,
            L"Development installs stop at the provider boundary for every application");
    }
#else
    wchar_t lock_name[128];
    swprintf_s(lock_name, COUNTOF(lock_name), L"Local\\MCU.Tests.Provider.%lu", GetCurrentProcessId());
    providers.install_lock_name = lock_name;
    HANDLE active = installer_lock(lock_name);
    int requests = http->path_count;
    provider.install(provider.context, program, &before, deadline, result);
    check(active && result->state == STATE_UPDATE_AVAILABLE && http->path_count == requests && !http->posts,
        L"An active Windows installer prevents a second provider from starting an update");
    CloseHandle(active);
    provider.install(provider.context, program, &before, deadline, result);
    check(result->state == STATE_UPDATE_AVAILABLE && wcsstr(result->message, L"MoviesSearch") && !http->posts,
        L"Radarr activity is checked again after the version recheck and before posting");
#endif
    http->installable = false;
    provider.check(provider.context, program, deadline, result);
    check(result->state == STATE_NEEDS_SETUP, L"A newer release blocked by the app is not reported as up to date");
    http->installable = true;
    http->available_version = L"0.9.0";
    provider.check(provider.context, program, deadline, result);
    check(result->state == STATE_UP_TO_DATE, L"A lower available version cannot trigger a downgrade");
    http->docker = true;
    http->path_count = 0;
    provider.check(provider.context, program, deadline, result);
    check(result->state == STATE_NEEDS_SETUP && http->path_count == 1, L"Container installations are identified and excluded from native updates");
    http->docker = false;
    http->installed_version = L"invalid";
    provider.check(provider.context, program, deadline, result);
    check(result->state == STATE_ERROR, L"Malformed server versions are rejected");
    str_copy(program->server_url, URLN, L"http://user:secret@localhost:7878");
    http->path_count = 0;
    provider.check(provider.context, program, deadline, result);
    check(result->state == STATE_ERROR && http->path_count == 0 && !wcsstr(result->message, L"secret"),
        L"Embedded URL credentials are rejected before sending requests");

    xfree(http);
    xfree(sab);
    xfree(found);
    xfree(program);
    xfree(url);
    xfree(result);
}

/* A temporary copy of the test program acts as setup. It only checks arguments
   and signals the parent's unique event. It never writes to the setup log. */
static int check_setup_args(int argc, wchar_t **argv)
{
    if (argc != 7) return 1;
    wchar_t log[PATHN], argument[PATHN + 8], event_name[256];
    bool tray = !wcscmp(argv[1], L"/VERYSILENT");
    path_change_extension(log, PATHN, argv[0], L".log");
    swprintf_s(argument, COUNTOF(argument), L"/LOG=%s", log);
    if (wcscmp(argv[2], L"/SUPPRESSMSGBOXES") || wcscmp(argv[3], L"/NORESTART") ||
        wcscmp(argv[4], L"/SP-") || wcscmp(argv[5], tray ? L"/RELAUNCH=tray" : L"/RELAUNCH=window") ||
        wcscmp(argv[6], argument)) return 1;
    swprintf_s(event_name, COUNTOF(event_name), L"Local\\%s.%s", path_filename(argv[0]), tray ? L"tray" : L"window");
    HANDLE ready = OpenEventW(EVENT_MODIFY_STATE, FALSE, event_name);
    if (!ready) return 1;
    BOOL ok = SetEvent(ready);
    CloseHandle(ready);
    return ok ? 0 : 1;
}

static void test_setup_handoff(void)
{
    wchar_t exe[PATHN], path[PATHN], name[128], id[40], hash[65], lock_name[200], error[MSGN];
    new_guid_text(id, COUNTOF(id));
    swprintf_s(name, COUNTOF(name), L"Updater's test setup %s.exe", id);
    swprintf_s(lock_name, COUNTOF(lock_name), L"Local\\Updater.Test.%s", id);
    path_join(path, PATHN, directory, name);
    app_exe_path(exe, PATHN);
    check(CopyFileW(exe, path, TRUE) && file_hash(path, HASH_SHA256, hash, COUNTOF(hash)),
        L"The updater test executable stands in for setup");
#ifdef MCU_DEV
    check(!self_update_prepare(path, hash, false, lock_name, error, MSGN) && self_update_launch(),
        L"Development builds refuse even a correctly hashed setup program");
#else
    wchar_t wrong[65];
    wcscpy_s(wrong, COUNTOF(wrong), hash);
    wrong[0] = wrong[0] == '0' ? '1' : '0';
    check(!self_update_prepare(path, wrong, false, lock_name, error, MSGN) && self_update_launch(),
        L"A changed checksum stops setup before the updater exits");
    HANDLE lock = installer_lock(lock_name);
    check(lock && !self_update_prepare(path, hash, false, lock_name, error, MSGN),
        L"Another installation prevents a self-update handoff");
    CloseHandle(lock);
    for (int tray = 0; tray < 2; tray++)
    {
        wchar_t event_name[256];
        swprintf_s(event_name, COUNTOF(event_name), L"Local\\%s.%s", name, tray ? L"tray" : L"window");
        HANDLE ready = CreateEventW(NULL, TRUE, FALSE, event_name);
        check(ready && self_update_prepare(path, hash, tray != 0, lock_name, error, MSGN) &&
            WaitForSingleObject(ready, 0) == WAIT_TIMEOUT && !installer_lock(lock_name),
            L"Setup waits for the explicit final handoff and holds the installation lock");
        HANDLE edit = CreateFileW(path, GENERIC_WRITE, FILE_SHARE_READ, NULL, OPEN_EXISTING, 0, NULL);
        check(edit == INVALID_HANDLE_VALUE && !DeleteFileW(path), L"Verified setup cannot be overwritten or deleted during shutdown");
        check(self_update_launch() && WaitForSingleObject(ready, 5000) == WAIT_OBJECT_0,
            tray ? L"Tray updates run silently and reopen in the tray" :
            L"Visible updates show progress and reopen the window, including paths with spaces and apostrophes");
        CloseHandle(ready);
        for (int retry = 0; retry < 250; retry++)
        {
            lock = installer_lock(lock_name);
            if (lock) break;
            Sleep(10);
        }
        check(lock != NULL && self_update_launch(), L"Setup exit releases the lock and the handoff cannot run twice");
        CloseHandle(lock);
    }
#endif
    check(DeleteFileW(path) != 0, L"The temporary setup program can be removed after the test");
}


static void test_self_update(void)
{
    static const char digest[] = "sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
    static const char address[] = "https://github.com/bommerts/Media-Center-Updater/releases/download/v0.3.0/MediaCenterUpdater-0.3.0-Setup.exe";
    static const char setup[] = "MediaCenterUpdater-0.3.0-Setup.exe";
    char json[1024];
    wchar_t expected[80];
    AppSettings *defaults = xalloc(sizeof(AppSettings));
    SelfUpdateInfo info;

    settings_defaults(defaults);
    check(defaults->app_update_check && !defaults->app_update_install,
        L"App update checks are on by default, automatic self-install requires opt-in");
    defaults->app_update_install = true;
#ifdef MCU_DEV
    check(!self_update_is_installed_copy() && !self_update_may_install(defaults, true) && !self_update_may_install(defaults, false),
        L"Development copies never install their own updates");
#else
    check(self_update_may_install(defaults, true), L"Automatic installation can begin while both options are on");
    defaults->app_update_install = false;
    check(!self_update_may_install(defaults, true) && self_update_may_install(defaults, false),
        L"Disabling automatic install during download cancels automatic setup and preserves manual setup");
    defaults->app_update_check = false;
    defaults->app_update_install = true;
    check(!self_update_may_install(defaults, true), L"Turning off checks also blocks the delayed automatic setup");
#endif
    wmemset(expected, L'A', 64);
    expected[64] = 0;
    check(parse_release_text(release_json(json, sizeof(json), "v0.3.0", setup, digest, address, false), L"0.2.4", &info) == SELF_UPDATE_FOUND &&
        wcscmp(info.version, L"0.3.0") == 0 && wcscmp(info.sha256, expected) == 0 &&
        wcscmp(info.download_url, L"https://github.com/bommerts/Media-Center-Updater/releases/download/v0.3.0/MediaCenterUpdater-0.3.0-Setup.exe") == 0,
        L"A newer app release is found with its setup program and checksum");
    check(parse_release_text(release_json(json, sizeof(json), "v0.2.4", "MediaCenterUpdater-0.2.4-Setup.exe", digest, address, false), L"0.2.4", &info) == SELF_UPDATE_CURRENT,
        L"The same app version is not offered as an update");
    char long_tag[VERN + 8] = "v0.1.0-";
    memset(long_tag + 7, 'a', sizeof(long_tag) - 8);
    check(parse_release_text(release_json(json, sizeof(json), long_tag, setup, digest, address, false), L"0.2.4", &info) == SELF_UPDATE_FAILED,
        L"A long release tag is rejected before the version can be shortened");
    check(parse_release_text(release_json(json, sizeof(json), "v0.2.3", "MediaCenterUpdater-0.2.3-Setup.exe", digest, address, false), L"0.2.4", &info) == SELF_UPDATE_CURRENT,
        L"An older app release cannot trigger a downgrade");
    check(parse_release_text(release_json(json, sizeof(json), "v0.3.0", setup, digest, address, true), L"0.2.4", &info) == SELF_UPDATE_FAILED,
        L"Pre-releases are never installed");
    check(parse_release_text(release_json(json, sizeof(json), "v0.3.0", setup, "", address, false), L"0.2.4", &info) == SELF_UPDATE_FAILED,
        L"A release without a SHA-256 checksum is not installed");
    check(parse_release_text(release_json(json, sizeof(json), "v0.3.0", "Other-0.3.0.exe", digest, address, false), L"0.2.4", &info) == SELF_UPDATE_FAILED,
        L"A release without the expected setup program is not installed");
    check(parse_release_text(release_json(json, sizeof(json), "v0.3.0", setup, digest, "https://example.invalid/MediaCenterUpdater-0.3.0-Setup.exe", false), L"0.2.4", &info) == SELF_UPDATE_FAILED,
        L"A setup program from another site is not installed");
    check(!self_update_is_allowed_download(L"https://github.com/someone-else/Media-Center-Updater/releases/download/v1/MediaCenterUpdater-1.0.0-Setup.exe"),
        L"A setup program from another GitHub repository is not installed");
    check(!self_update_is_allowed_download(L"https://github.com/bommerts/Media-Center-Updater/releases/download/../../../../someone-else/x/releases/download/v1/MediaCenterUpdater-1.0.0-Setup.exe") &&
        !self_update_is_allowed_download(L"https://github.com@example.invalid/bommerts/Media-Center-Updater/releases/download/v1/MediaCenterUpdater-1.0.0-Setup.exe"),
        L"A download address cannot step outside this app's releases");

    check(parse_release_text("{\"tag_name\":\"v0.1.0\",\"prerelease\":false}", L"0.2.4", &info) == SELF_UPDATE_FAILED &&
        parse_release_text("{\"tag_name\":\"v0.1.0\",\"draft\":false,\"prerelease\":\"false\"}", L"0.2.4", &info) == SELF_UPDATE_FAILED,
        L"Missing or incorrectly typed release flags cannot pass as a stable release");
    xfree(defaults);
}

/* A small file last changed some hours ago. */
static void write_aged(const wchar_t *folder, const wchar_t *name, int hours_old)
{
    wchar_t path[PATHN];
    int64_t ticks = time_now() - hours_old * TICKS_PER_HOUR;
    FILETIME changed = { (DWORD)ticks, (DWORD)(ticks >> 32) };
    sub_path(path, COUNTOF(path), folder, name);
    write_text(path, "log");
    HANDLE file = CreateFileW(path, FILE_WRITE_ATTRIBUTES, 0, NULL, OPEN_EXISTING, 0, NULL);
    SetFileTime(file, NULL, NULL, &changed);
    CloseHandle(file);
}

static bool has_file(const wchar_t *folder, const wchar_t *name)
{
    wchar_t path[PATHN];
    sub_path(path, COUNTOF(path), folder, name);
    return file_exists(path);
}

static void test_cleanup(void)
{
    wchar_t data[PATHN], downloads[PATHN], updates[PATHN];
    sub_path(data, COUNTOF(data), directory, L"cleanup");
    sub_path(downloads, COUNTOF(downloads), data, L"Downloads");
    sub_path(updates, COUNTOF(updates), data, L"AppUpdates");
    providers_prune_downloads(data);
    self_update_prune(data);
    check(!dir_exists(downloads) && !dir_exists(updates), L"Cleaning up a data folder that has no downloads yet does nothing");

    dir_create(downloads);
    dir_create(updates);
    write_aged(downloads, L"Pulsarr-a.log", 500);
    write_aged(downloads, L"Pulsarr-b.log", 400);
    write_aged(downloads, L"Pulsarr-c.log", 300);
    write_aged(downloads, L"Pulsarr-d.log", 200);
    write_aged(downloads, L"Pulsarr-e.log", 1);
    write_aged(downloads, L"Plex-a.log", 900);
    write_aged(downloads, L"Plex-b.log", 800);
    write_aged(downloads, L"Pulsarr-old.exe", 48);
    write_aged(downloads, L"Pulsarr-new.exe", 1);
    write_aged(downloads, L"notes.txt", 900);
    providers_prune_downloads(data);
    check(!has_file(downloads, L"Pulsarr-a.log") && !has_file(downloads, L"Pulsarr-b.log") && has_file(downloads, L"Pulsarr-c.log") &&
        has_file(downloads, L"Pulsarr-d.log") && has_file(downloads, L"Pulsarr-e.log"),
        L"Only the newest three installation logs of an app are kept");
    check(has_file(downloads, L"Plex-a.log") && has_file(downloads, L"Plex-b.log") && has_file(downloads, L"notes.txt"),
        L"Each app keeps its own installation logs, and other files are left alone");
    check(!has_file(downloads, L"Pulsarr-old.exe") && has_file(downloads, L"Pulsarr-new.exe"),
        L"An installer left behind is removed after a day, and a recent one is kept in case it is still running");

    write_aged(updates, L"MediaCenterUpdater-0.3.0-Setup.log", 900);
    write_aged(updates, L"MediaCenterUpdater-0.3.1-Setup.log", 800);
    write_aged(updates, L"MediaCenterUpdater-0.4.0-Setup.log", 700);
    write_aged(updates, L"MediaCenterUpdater-0.4.1-Setup.log", 600);
    write_aged(updates, L"MediaCenterUpdater-0.4.0-Setup.exe", 600);
    write_aged(updates, L"MediaCenterUpdater-0.4.1-Setup.exe", 0);
    self_update_prune(data);
    check(!has_file(updates, L"MediaCenterUpdater-0.3.0-Setup.log") && has_file(updates, L"MediaCenterUpdater-0.3.1-Setup.log") &&
        has_file(updates, L"MediaCenterUpdater-0.4.1-Setup.log") && !has_file(updates, L"MediaCenterUpdater-0.4.0-Setup.exe") &&
        has_file(updates, L"MediaCenterUpdater-0.4.1-Setup.exe"),
        L"This app's own setup logs and setup programs are cleaned up the same way");
}

static int service_attempts;
static bool fake_restart(const wchar_t *name)
{
    service_attempts++;
    return !wcscmp(name, L"pulsarr");
}

static void test_install_safety(void)
{
    wchar_t base[PATHN], actual[PATHN], expected[PATHN];
    folder_local_app_data(base, PATHN);
#ifdef MCU_DEV
    SetEnvironmentVariableW(L"MCU_DEV_DATA", NULL);
    path_join(expected, PATHN, base, L"MediaCenterUpdater.Dev");
    app_data_directory(actual, PATHN);
    check(path_same(actual, expected), L"Development settings are separate from installed settings by default");
    SetEnvironmentVariableW(L"MCU_DEV_DATA", directory);
    app_data_directory(actual, PATHN);
    check(path_same(actual, directory), L"The development data directory override still works");
#else
    SetEnvironmentVariableW(L"MCU_DEV_DATA", directory);
    path_join(expected, PATHN, base, L"MediaCenterUpdater");
    app_data_directory(actual, PATHN);
    check(path_same(actual, expected), L"Release builds ignore development data overrides");
#endif
    UpdateResult result;
    Err error = { 0 };
    result_set(&result, APP_PULSARR, STATE_ERROR, L"1.0", L"2.0", L"Version check failed.");
    check(providers_finish_service(L"pulsarr", true, false, true, &result, &error, fake_restart) &&
        service_attempts == 1 && result.state == STATE_ERROR && !wcscmp(result.message, L"Version check failed."),
        L"An installer that finishes with an unverified version still restores Pulsarr and preserves the error");
    providers_finish_service(L"pulsarr", true, true, false, &result, &error, fake_restart);
    providers_finish_service(L"pulsarr", false, false, true, &result, &error, fake_restart);
    check(service_attempts == 1, L"Recovery never races an active installer or starts a previously stopped service");
    result.state = STATE_RESTART_REQUIRED;
    check(providers_finish_service(L"pulsarr", true, false, true, &result, &error, fake_restart) &&
        service_attempts == 2 && result.state == STATE_RESTART_REQUIRED,
        L"A pending Windows reboot does not skip recovery of a previously running service");
    result.state = STATE_ERROR;
    providers_finish_service(L"unavailable", true, false, true, &result, &error, fake_restart);
    check(service_attempts == 3 && wcsstr(result.message, L"Windows Services") && wcsstr(result.message, L"Version check failed"),
        L"Failed service recovery reports both the recovery problem and the original error");

    wchar_t exe[PATHN], exe_dir[PATHN], guid[40], name[128], event_name[128], detail[256];
    app_exe_path(exe, PATHN);
    path_dirname(exe_dir, COUNTOF(exe_dir), exe);

    HANDLE token = proc_restart_token(GetCurrentProcessId());
    TOKEN_ELEVATION elevation;
    DWORD bytes;
    check((!token && is_administrator()) || (token &&
        GetTokenInformation(token, TokenElevation, &elevation, sizeof(elevation), &bytes) && !elevation.TokenIsElevated),
        L"Restart tokens must be non-elevated, even when the parent runs as administrator");
    check(!proc_restart_token(0) && !proc_restart(NULL, exe, NULL, 0, NULL, detail, COUNTOF(detail)) && detail[0],
        L"No ordinary restart token means no fallback to an administrator launch, with a diagnostic detail");
    if (token)
    {
        wchar_t marker[PATHN], expected_line[256];
        DWORD session = 0;
        ProcessIdToSessionId(GetCurrentProcessId(), &session);
        sub_path(marker, COUNTOF(marker), directory, L"restarted.txt");
        const wchar_t *restart_args[] = { L"--check-restart", marker, L"-b0 & custom arg" };
        detail[0] = 0;
        check(!proc_restart(token, L"C:\\nonexistent-mcu-missing.exe", NULL, 0, exe_dir, detail, COUNTOF(detail)) && detail[0],
            L"Restarting a missing executable fails cleanly with a diagnostic detail");
        detail[0] = 0;
        bool launched = proc_restart(token, exe, restart_args, COUNTOF(restart_args), exe_dir, detail, COUNTOF(detail));
        char *marker_data = NULL;
        size_t marker_len = 0;
        for (int i = 0; launched && i < 200; i++)
        {
            if (file_read_all(marker, 4096, &marker_data, &marker_len) == FR_OK && marker_len > 0) break;
            xfree(marker_data);
            marker_data = NULL;
            Sleep(50);
        }
        wchar_t *marker_text = marker_data ? utf8_to_wide(marker_data, (int)marker_len) : NULL;
        swprintf_s(expected_line, COUNTOF(expected_line), L"elevated=0 session=%lu arg=-b0 & custom arg", session);
        check(launched && marker_text && wcscmp(marker_text, expected_line) == 0,
            L"A captured restart token launches an updated app with standard permissions and preserved arguments");
        xfree(marker_text);
        xfree(marker_data);
        CloseHandle(token);
    }
    if (is_administrator())
    {
        HANDLE self_token = NULL;
        if (OpenProcessToken(GetCurrentProcess(), TOKEN_QUERY | TOKEN_DUPLICATE, &self_token))
        {
            detail[0] = 0;
            check(!proc_restart(self_token, exe, NULL, 0, exe_dir, detail, COUNTOF(detail)) && detail[0],
                L"An administrator token is always refused by proc_restart");
            CloseHandle(self_token);
        }
    }

    StrBuf task_xml;
    sb_init(&task_xml);
    const wchar_t *task_args[] = { L"-b0", L"-f", L"C:\\Data & Logs\\sabnzbd.ini" };
    check(proc_restart_task_xml(&task_xml, L"S-1-5-21-1-2-3-1000", L"C:\\Program Files\\SABnzbd\\SABnzbd.exe",
            task_args, COUNTOF(task_args), L"C:\\Program Files\\SABnzbd"),
        L"The fallback restart task XML builds for apps with spaced and special-character arguments");
    XmlDoc *task_doc = xml_parse_text(task_xml.p);
    const XmlNode *principal = task_doc ? xml_child(xml_child(task_doc->root, L"Principals"), L"Principal") : NULL;
    const XmlNode *exec = task_doc ? xml_child(xml_child(task_doc->root, L"Actions"), L"Exec") : NULL;
    check(task_doc && principal && exec &&
        wcscmp(xml_child(principal, L"LogonType")->text, L"InteractiveToken") == 0 &&
        wcscmp(xml_child(principal, L"RunLevel")->text, L"LeastPrivilege") == 0 &&
        wcscmp(xml_child(principal, L"UserId")->text, L"S-1-5-21-1-2-3-1000") == 0 &&
        wcscmp(xml_child(exec, L"Command")->text, L"C:\\Program Files\\SABnzbd\\SABnzbd.exe") == 0 &&
        wcscmp(xml_child(exec, L"Arguments")->text, L"-b0 -f \"C:\\Data & Logs\\sabnzbd.ini\"") == 0 &&
        wcscmp(xml_child(exec, L"WorkingDirectory")->text, L"C:\\Program Files\\SABnzbd") == 0,
        L"The fallback restart task XML uses InteractiveToken and LeastPrivilege and preserves escaped arguments");
    xml_free(task_doc);
    task_xml.len = 0;
    check(proc_restart_task_xml(&task_xml, L"S-1-5-21-1-2-3-1000", L"C:\\App\\Plex.exe", NULL, 0, NULL),
        L"The fallback restart task XML supports apps with no extra arguments");
    task_doc = xml_parse_text(task_xml.p);
    exec = task_doc ? xml_child(xml_child(task_doc->root, L"Actions"), L"Exec") : NULL;
    check(task_doc && exec && !xml_child(exec, L"Arguments") && !xml_child(exec, L"WorkingDirectory"),
        L"Empty arguments and working directory are omitted from fallback task XML");
    xml_free(task_doc);
    task_xml.len = 0;
    check(!proc_restart_task_xml(&task_xml, L"S-1-5-21-1-2-3-1000", L"C:\\App\\Bad\nPath.exe", NULL, 0, NULL),
        L"Control characters are rejected when building fallback task XML");
    sb_free(&task_xml);

    /* A second copy of this test holds the inherited lock until signaled. No installer is run. */
    new_guid_text(guid, COUNTOF(guid));
    swprintf_s(name, COUNTOF(name), L"Local\\MCU.Tests.Install.%s", guid);
    swprintf_s(event_name, COUNTOF(event_name), L"Local\\MCU.Tests.Done.%s", guid);
    HANDLE lock = installer_lock(name), done = CreateEventW(NULL, TRUE, FALSE, event_name);
    const wchar_t *args[] = { L"--wait-for-test", event_name };
    DWORD code = 0;
    check(lock && done && proc_install(lock, exe, args, 2, NULL, 25, &code) == PROC_TIMED_OUT,
        L"A timed-out child remains alive without blocking the updater");
    CloseHandle(lock);
    check(!installer_lock(name), L"Other installs remain blocked after the updater drops its lock");
    SetEvent(done);
    for (int i = 0; i < 500; i++)
    {
        lock = installer_lock(name);
        if (lock) break;
        Sleep(10);
    }
    check(lock != NULL, L"An exited installer releases its lock automatically");
    CloseHandle(lock);
    CloseHandle(done);

    char *script;
    size_t length;
    wchar_t test_dir[PATHN], project[PATHN], installer[PATHN];
    path_dirname(test_dir, PATHN, _CRT_WIDE(__FILE__));
    path_dirname(project, PATHN, test_dir);
    path_join(installer, PATHN, project, L"Installer\\MediaCenterUpdater.iss");
    check(file_read_all(installer, 1024 * 1024, &script, &length) == FR_OK,
        L"The packaging script is available for upgrade checks");
    _strlwr_s(script, length + 1);
    bool safe = !strstr(script, "deltree") && !strstr(script, "[installdelete]") && strstr(script, "curstep <> sspostinstall");
    int deletions = 0;
    for (char *line = strstr(script, "deletefile("); line; line = strstr(line + 1, "deletefile("))
    {
        static const char *const approved[] = {
            "deletefile(app + '\\mediacenterupdater.dll');", "deletefile(app + '\\mediacenterupdater.pdb');",
            "deletefile(app + '\\mediacenterupdater.deps.json');", "deletefile(app + '\\mediacenterupdater.runtimeconfig.json');"
        };
        bool known = false;
        for (size_t i = 0; i < COUNTOF(approved); i++) if (!strncmp(line, approved[i], strlen(approved[i]))) known = true;
        if (!known) safe = false;
        deletions++;
    }
    check(safe && deletions == 4, L"Legacy upgrade cleanup only deletes named updater files after installation");
    xfree(script);
}

int wmain(int argc, wchar_t **argv)
{
    if (argc >= 2 && (!wcscmp(argv[1], L"/SILENT") || !wcscmp(argv[1], L"/VERYSILENT")))
        return check_setup_args(argc, argv);
    if (argc == 4 && !wcscmp(argv[1], L"--check-restart"))
    {
        DWORD session = 0, size = 0;
        HANDLE self_token = NULL;
        TOKEN_ELEVATION elevation = { 0 };
        bool elevated = is_administrator();
        if (OpenProcessToken(GetCurrentProcess(), TOKEN_QUERY, &self_token))
        {
            if (GetTokenInformation(self_token, TokenElevation, &elevation, sizeof(elevation), &size) && elevation.TokenIsElevated)
                elevated = true;
            CloseHandle(self_token);
        }
        ProcessIdToSessionId(GetCurrentProcessId(), &session);
        wchar_t line[512];
        swprintf_s(line, COUNTOF(line), L"elevated=%d session=%lu arg=%s", elevated ? 1 : 0, session, argv[3]);
        size_t len = 0;
        char *utf8 = wide_to_utf8(line, &len);
        bool written = file_write_all(argv[2], utf8, len);
        xfree(utf8);
        return written ? 0 : 1;
    }
    if (argc == 3 && !wcscmp(argv[1], L"--wait-for-test"))
    {
        HANDLE done = OpenEventW(SYNCHRONIZE, FALSE, argv[2]);
        if (!done) return 1;
        DWORD waited = WaitForSingleObject(done, 10000);
        CloseHandle(done);
        return waited == WAIT_OBJECT_0 ? 0 : 1;
    }
    SetConsoleOutputCP(CP_UTF8);
    for (int i = 1; i < argc; i++)
    {
        if (wcscmp(argv[i], L"--inspect-local") == 0) return inspect_local();
        if (wcscmp(argv[i], L"--inspect-usage") == 0) return inspect_usage();
        if (wcscmp(argv[i], L"--inspect-pulsarr-key") == 0) return inspect_pulsarr_key();
        if (wcscmp(argv[i], L"--inspect-restart") == 0) return inspect_restart();
    }
    if (argc == 3 && wcscmp(argv[1], L"--inspect-self-update") == 0) return inspect_self_update(argv[2]);

    wchar_t temp[PATHN], guid[40], parent[PATHN];
    GetTempPathW(PATHN, temp);
    new_guid_text(guid, COUNTOF(guid));
    path_join(parent, COUNTOF(parent), temp, L"MediaCenterUpdater.Tests");
    path_join(directory, COUNTOF(directory), parent, guid);
    if (!dir_create(directory))
    {
        print(L"FAIL could not create the test folder");
        return 1;
    }
    if (atexit(remove_fixtures)) { remove_fixtures(); return 1; }
    test_input_boundaries();
    test_http();
    test_activity_order();
    test_unchanged_preferences();
    test_settings();
    test_parallel_checks();
    test_coordinator();
    test_discovery();
    test_usage();
    test_setup_handoff();
    test_self_update();
    test_cleanup();
    test_install_safety();
    print(L"All %d assertions passed. No real updates were installed.", passed);
    return 0;
}
