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

/* Each app has its own timer and request counter. Only the run thread
   records results, including when the two providers finish out of order. */
typedef struct CheckPair
{
    HANDLE timer[2];
    int requests[2], available;
} CheckPair;

static HttpStatus delayed_response(void *context, const HttpRequest *request, HttpResponse *response)
{
    static const wchar_t *const urls[2][2] = {
        { L"http://localhost:7878/radarr/api/v3/system/status", L"http://localhost:7878/radarr/api/v3/update" },
        { L"http://localhost:8989/sonarr/api/v3/system/status", L"http://localhost:8989/sonarr/api/v3/update" }
    };
    CheckPair *pair = context;
    int app = wcsstr(request->url, L"/sonarr/") != NULL;
    int step = pair->requests[app]++;
    if (request->method || step >= 2 || wcscmp(request->url, urls[app][step])) return HTTP_E_NETWORK;
    LARGE_INTEGER due;
    due.QuadPart = -50 * 10000;  /* 50 ms per simulated response */
    if (!SetWaitableTimer(pair->timer[app], &due, 0, NULL, NULL, FALSE) ||
        WaitForSingleObject(pair->timer[app], 5000) != WAIT_OBJECT_0) return HTTP_E_TIMEOUT;
    const char *body = step == 0 ? "{\"version\":\"5.18.4.9674\",\"packageUpdateMechanism\":\"builtIn\"}" :
        "[{\"version\":\"5.19.0.9700\",\"latest\":true,\"installable\":true}]";
    memset(response, 0, sizeof(*response));
    response->status = 200;
    response->body_length = strlen(body);
    response->body = xmalloc(response->body_length + 1);
    memcpy(response->body, body, response->body_length + 1);
    return HTTP_OK;
}

static void record_check(void *context, const UpdateResult *result)
{
    CheckPair *pair = context;
    if (result->state == STATE_CHECKING) return;
    require(result->state == STATE_UPDATE_AVAILABLE && !wcscmp(result->available_version, L"5.19.0.9700") &&
        result->id == (pair->available ? APP_SONARR : APP_RADARR));
    pair->available++;
}

static void benchmark_checks(LONGLONG frequency)
{
    enum { rounds = 8 };
    CheckPair pair = { 0 };
    AppSettings settings;
    Coordinator coordinator;
    LONGLONG elapsed[2] = { 0 };
    settings_defaults(&settings);
    settings.programs[APP_RADARR] = radarr;
    for (int i = 0; i < APP_COUNT; i++)
    {
        settings.programs[i].enabled = i == APP_RADARR || i == APP_SONARR;
        settings.programs[i].auto_install = false;
    }
    wcscpy_s(settings.programs[APP_SONARR].server_url, URLN, L"http://localhost:8989/sonarr");
    wcscpy_s(settings.programs[APP_SONARR].api_key, KEYN, L"test-only");
    providers_init(&providers, delayed_response, &pair);
    coordinator_init(&coordinator, &settings, &store, providers_interface(&providers));
    coordinator.events.context = &pair;
    coordinator.events.result_changed = record_check;
    for (int i = 0; i < 2; i++)
    {
        pair.timer[i] = CreateWaitableTimerExW(NULL, NULL, CREATE_WAITABLE_TIMER_HIGH_RESOLUTION,
            TIMER_MODIFY_STATE | SYNCHRONIZE);
        require(pair.timer[i] != NULL);
    }
    /* Warm up both paths once, then alternate which one goes first. */
    for (int round = 0; round <= rounds; round++)
        for (int turn = 0; turn < 2; turn++)
        {
            int concurrent = (round + turn) & 1;
            coordinator.parallel_checks = concurrent != 0;
            pair.requests[0] = pair.requests[1] = pair.available = 0;
            LARGE_INTEGER start, end;
            QueryPerformanceCounter(&start);
            coordinator_run(&coordinator, false);
            QueryPerformanceCounter(&end);
            require(pair.available == 2 && pair.requests[0] == 2 && pair.requests[1] == 2);
            if (round) elapsed[concurrent] += end.QuadPart - start.QuadPart;
        }
    for (int i = 0; i < 2; i++)
    {
        CloseHandle(pair.timer[i]);
        printf("two_apps_%s_50ms,%d,%.2f\n", i ? "parallel" : "serial", rounds, elapsed[i] * 1e9 / frequency / rounds);
    }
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

/* Time first use of each Windows service. Look up a deliberately missing
   task and read only this process's command line. No task is modified. */
static void benchmark_windows(void)
{
    LARGE_INTEGER frequency, start, end;
    wchar_t task[96], *line = NULL;
    DWORD pid = GetCurrentProcessId();
    require(QueryPerformanceFrequency(&frequency) != 0);
    require(swprintf_s(task, COUNTOF(task), L"MediaCenterUpdater.Benchmark.Missing.%lu", pid) > 0);
    puts("case,iterations,ns_per_operation");
    QueryPerformanceCounter(&start);
    int state = task_enabled(task);
    QueryPerformanceCounter(&end);
    require(state == 0);
    printf("startup_setting,1,%.2f\n", (end.QuadPart - start.QuadPart) * 1e9 / frequency.QuadPart);
    QueryPerformanceCounter(&start);
    bool found = proc_wmi_command_line(pid, &line);
    QueryPerformanceCounter(&end);
    require(found && line && wcscmp(line, GetCommandLineW()) == 0);
    xfree(line);
    printf("launch_options,1,%.2f\n", (end.QuadPart - start.QuadPart) * 1e9 / frequency.QuadPart);
}

int main(int argc, char **argv)
{
    if (argc == 2 && !strcmp(argv[1], "--windows"))
    {
        benchmark_windows();
        return 0;
    }
    if (argc > 2 || (argc == 2 && strcmp(argv[1], "--checks")))
    {
        fputs("Usage: benchmark.exe [--checks | --windows]\n", stderr);
        return 1;
    }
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
    if (argc == 2)
    {
        benchmark_checks(frequency.QuadPart);
        return 0;
    }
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
