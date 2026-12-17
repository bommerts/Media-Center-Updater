/* Offline workloads for the real updater core. Link this same harness with either revision.
   Each run writes one CSV row per case. Fixture creation, warm-up and cleanup are untimed. */
#include "updater.h"
#include <stdio.h>

static SettingsStore store;
static ProgramSettings radarr;
static Providers providers;
static UpdateProvider api;
static char sessions[16384];
static size_t sessions_size;
static wchar_t settings_file[PATHN], log_file[PATHN];

static void cleanup(void)
{
    if (!store.data_directory[0]) return;
    store_destroy(&store);
    DeleteFileW(log_file);
    DeleteFileW(settings_file);
    if (RemoveDirectoryW(store.data_directory)) store.data_directory[0] = 0;
    else fwprintf(stderr, L"Could not remove benchmark folder %ls\n", store.data_directory);
}

static void require(bool ok)
{
    if (!ok)
    {
        fputs("Unexpected benchmark result.\n", stderr);
        exit(1);
    }
}

/* The update check must make exactly two local requests and never post an install command. */
static HttpStatus respond(void *state, const HttpRequest *request, HttpResponse *response)
{
    int *calls = state;
    bool first = (*calls)++ == 0;
    require(!request->method && *calls <= 2 && !wcscmp(request->url, first ?
        L"http://localhost:7878/radarr/api/v3/system/status" : L"http://localhost:7878/radarr/api/v3/update"));
    const char *body = first ?
        "{\"appName\":\"Radarr\",\"version\":\"5.18.4.9674\",\"branch\":\"master\",\"isDocker\":false,"
        "\"packageUpdateMechanism\":\"builtIn\",\"osName\":\"Windows\",\"isWindows\":true}" :
        "[{\"version\":\"5.19.0.9700\",\"latest\":true,\"installable\":true,\"changes\":{\"new\":[\"Library\"],"
        "\"fixed\":[\"Import\"]}},{\"version\":\"5.18.4.9674\",\"latest\":false,\"installable\":false}]";
    memset(response, 0, sizeof(*response));
    response->status = 200;
    response->body_length = strlen(body);
    response->body = xmalloc(response->body_length + 1);
    memcpy(response->body, body, response->body_length + 1);
    return HTTP_OK;
}

static void provider_check(void)
{
    UpdateResult result;
    int calls = 0;
    providers.send_context = &calls;
    require(api.check(api.context, &radarr, GetTickCount64() + 30000, &result) == CALL_OK && calls == 2 &&
        result.state == STATE_UPDATE_AVAILABLE && !wcscmp(result.available_version, L"5.19.0.9700"));
}

static void release_check(void)
{
    static const char release[] =
        "{\"tag_name\":\"v1.2.4\",\"draft\":false,\"prerelease\":false,\"assets\":["
        "{\"name\":\"notes.txt\"},{\"name\":\"MediaCenterUpdater-1.2.4-Setup.exe\","
        "\"digest\":\"sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\","
        "\"browser_download_url\":\"https://github.com/bommerts/Media-Center-Updater/"
        "releases/download/v1.2.4/MediaCenterUpdater-1.2.4-Setup.exe\"}]}";
    SelfUpdateInfo info;
    wchar_t error[MSGN];
    JsonDoc *doc = json_parse_utf8(release, sizeof(release) - 1);
    require(doc && self_update_parse_release(doc->root, L"1.2.3", &info, error, COUNTOF(error)) == SELF_UPDATE_FOUND &&
        !wcscmp(info.version, L"1.2.4") && wcslen(info.sha256) == 64);
    json_free(doc);
}

static void plex_sessions(void)
{
    int count = 0;
    JsonDoc *doc = json_parse_utf8(sessions, sessions_size);
    require(doc && count_plex_sessions(doc->root, &count) && count == 64);
    json_free(doc);
}

static void read_config(void)
{
    static const char xml[] = "<?xml version=\"1.0\" encoding=\"utf-8\"?>\r\n<Config><BindAddress>*</BindAddress>"
        "<Port>7878</Port><SslPort>9898</SslPort><EnableSsl>False</EnableSsl><LaunchBrowser>True</LaunchBrowser>"
        "<ApiKey>test-only</ApiKey><AuthenticationMethod>Forms</AuthenticationMethod><Branch>master</Branch>"
        "<LogLevel>info</LogLevel><UrlBase>/radarr</UrlBase><InstanceName>Media &amp; TV</InstanceName></Config>";
    XmlDoc *doc = xml_parse(xml, sizeof(xml) - 1);
    const XmlNode *name = doc ? xml_child(doc->root, L"InstanceName") : NULL;
    require(name && !wcscmp(name->text, L"Media & TV"));
    xml_free(doc);
}

static void compare_versions(void)
{
    Version a, b;
    require(version_parse(L"1.41.3.9314-a0bfb8370", &a) && version_parse(L" v1.41.3.9315 ", &b) &&
        version_compare(&a, &b) < 0);
}

static void read_settings(void)
{
    AppSettings settings;
    store_load(&store, &settings);
    require(!store.load_warning[0] && settings.program_count == APP_COUNT && settings.schedule.interval_minutes == 135);
}

static void read_activity(void)
{
    ActivityEntry rows[30];
    require(store_read_recent_activity(&store, rows, COUNTOF(rows)) == 30 &&
        !wcscmp(rows[0].message, L"Record 8999. The installed version is up to date.") &&
        !wcscmp(rows[29].message, L"Record 8970. The installed version is up to date."));
}

static void prepare(void)
{
    strcpy_s(sessions, sizeof(sessions), "{\"MediaContainer\":{\"size\":64,\"Metadata\":[");
    for (int i = 0; i < 64; i++)
    {
        if (i) strcat_s(sessions, sizeof(sessions), ",");
        strcat_s(sessions, sizeof(sessions), "{\"title\":\"A movie with a long title\",\"type\":\"movie\","
            "\"duration\":7200000,\"Player\":{\"state\":\"playing\",\"local\":true},"
            "\"Session\":{\"location\":\"lan\",\"bandwidth\":24000}}");
    }
    strcat_s(sessions, sizeof(sessions), "]}}");
    sessions_size = strlen(sessions);

    wchar_t temp[PATHN], id[40], folder[PATHN], error[MSGN];
    DWORD length = GetTempPathW(PATHN, temp);
    require(length && length < PATHN - 48);
    new_guid_text(id, COUNTOF(id));
    path_join(folder, PATHN, temp, id);
    require(CreateDirectoryW(folder, NULL) != 0);
    store_init(&store, folder);
    path_join(settings_file, PATHN, folder, L"settings.json");
    path_join(log_file, PATHN, folder, L"activity.jsonl");
    AppSettings settings;
    settings_defaults(&settings);
    settings.schedule.interval_minutes = 135;
    settings.schedule.interval_unit = INTERVAL_MINUTES;
    require(store_save(&store, &settings, error, COUNTOF(error)));
    FILE *log = NULL;
    require(!_wfopen_s(&log, log_file, L"wb") && log);
    int i;
    for (i = 0; i < 9000; i++)
        if (fprintf(log, "{\"Time\":\"2026-11-01T%02d:%02d:%02d.0000000+00:00\",\"Application\":\"Radarr\","
            "\"Message\":\"Record %d. The installed version is up to date.\",\"IsError\":false}\r\n",
            i / 3600, i / 60 % 60, i % 60, i) < 0) break;
    require(fclose(log) == 0 && i == 9000);

    providers_init(&providers, respond, NULL);
    api = providers_interface(&providers);
    program_defaults(&radarr, APP_RADARR);
    wcscpy_s(radarr.server_url, URLN, L"http://localhost:7878/radarr");
    wcscpy_s(radarr.api_key, KEYN, L"test-only");
}

int main(void)
{
    static const struct { const char *name; void (*run)(void); int repetitions; } cases[] = {
        { "radarr_check", provider_check, 36000 },
        { "release_check", release_check, 60000 },
        { "plex_64_sessions", plex_sessions, 4500 },
        { "xml_config", read_config, 54000 },
        { "version_pair", compare_versions, 1200000 },
        { "load_settings", read_settings, 6600 },
        { "recent_activity", read_activity, 1350 }
    };
    /* Pin both revisions to the same available logical processor on hybrid or multi-die CPUs. */
    DWORD_PTR allowed, system;
    if (GetProcessAffinityMask(GetCurrentProcess(), &allowed, &system) && allowed)
        require(SetThreadAffinityMask(GetCurrentThread(), allowed & (~allowed + 1)) != 0);
    LARGE_INTEGER frequency, start, end;
    require(QueryPerformanceFrequency(&frequency) != 0);
    require(atexit(cleanup) == 0);
    prepare();
    puts("case,iterations,ns_per_operation");
    for (size_t i = 0; i < COUNTOF(cases); i++)
    {
        for (int j = 0; j < 20; j++) cases[i].run();
        QueryPerformanceCounter(&start);
        for (int j = 0; j < cases[i].repetitions; j++) cases[i].run();
        QueryPerformanceCounter(&end);
        printf("%s,%d,%.2f\n", cases[i].name, cases[i].repetitions,
            (end.QuadPart - start.QuadPart) * 1e9 / frequency.QuadPart / cases[i].repetitions);
    }
    return 0;
}
