/* Test-only C declarations for the native x64 procedures and their data layouts.
   The application and its assembly build do not include this header. */
#pragma once

#ifndef UNICODE
#define UNICODE
#endif
#ifndef _UNICODE
#define _UNICODE
#endif

#include <windows.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

#define PATHN 1024   /* file paths */
#define URLN 2084    /* URLs */
#define KEYN 1100    /* API keys (limit is 1024 characters) */
#define MSGN 1024    /* messages shown to the user */
#define VERN 96      /* version strings */

#define COUNTOF(a) (sizeof(a) / sizeof((a)[0]))

/* ---- Memory. Allocation failure ends the process, so callers never see NULL. ---- */
void init_stack_cookie(void);
void xfree(void *block);
void *fill_bytes(void *destination, int byte, size_t length);
void *copy_bytes(void *destination, const void *source, size_t length);
void *move_bytes(void *destination, const void *source, size_t length);
int compare_bytes(const void *left, const void *right, size_t length);
size_t wide_length(const wchar_t *text);
size_t wide_nlength(const wchar_t *text, size_t cap);
bool decode_utf8_strict(const char *text, size_t length, wchar_t *out);
void *xalloc(size_t size);
void *xmalloc(size_t size);
void *xrealloc(void *block, size_t size);
wchar_t *xwcsdup(const wchar_t *text);

typedef struct Arena { struct ArenaBlock *head; } Arena;
void *arena_alloc(Arena *arena, size_t size);
void arena_free(Arena *arena);

/* ---- Strings. Every copy truncates rather than overflowing. ---- */
void str_copy(wchar_t *dst, size_t cap, const wchar_t *src);
void str_copy_n(wchar_t *dst, size_t cap, const wchar_t *src, size_t count);
void str_cat(wchar_t *dst, size_t cap, const wchar_t *src);
void str_fmt(wchar_t *dst, size_t cap, const wchar_t *format, ...);
void str_vfmt(wchar_t *dst, size_t cap, const wchar_t *format, va_list args);
void str_trim(wchar_t *text);
void str_trim_chars(wchar_t *text, const wchar_t *chars);
bool str_ieq(const wchar_t *a, const wchar_t *b);
bool str_istarts(const wchar_t *text, const wchar_t *prefix);
bool str_iends(const wchar_t *text, const wchar_t *suffix);
bool str_blank(const wchar_t *text);
bool str_has_control(const wchar_t *text);
const wchar_t *str_ifind(const wchar_t *text, const wchar_t *needle);

typedef struct StrBuf { wchar_t *p; size_t len, cap; } StrBuf;
void sb_init(StrBuf *sb);
void sb_free(StrBuf *sb);
void sb_append(StrBuf *sb, const wchar_t *text);
void sb_append_n(StrBuf *sb, const wchar_t *text, size_t count);
void sb_append_ch(StrBuf *sb, wchar_t ch);
void sb_appendf(StrBuf *sb, const wchar_t *format, ...);

wchar_t *utf8_to_wide(const char *text, int length);          /* length -1: NUL terminated */
char *wide_to_utf8(const wchar_t *text, size_t *length);      /* length may be NULL */

/* ---- Files and folders. ---- */
typedef enum { FR_OK, FR_MISSING, FR_TOO_LARGE, FR_ERROR } FileRead;
FileRead file_read_all(const wchar_t *path, size_t max_bytes, char **data, size_t *length);
bool file_write_all(const wchar_t *path, const void *data, size_t length);
bool file_append(const wchar_t *path, const void *data, size_t length);
bool file_exists(const wchar_t *path);
bool dir_exists(const wchar_t *path);
bool dir_create(const wchar_t *path);
/* Deletes the files in `folder` whose names match `pattern` ("*" and "?" allowed), except the `keep` newest and any
   changed in the last `min_age_hours`. A file that is in use stays. Returns how many were deleted. */
int files_prune(const wchar_t *folder, const wchar_t *pattern, int keep, int min_age_hours);
void path_join(wchar_t *dst, size_t cap, const wchar_t *a, const wchar_t *b);
void path_dirname(wchar_t *dst, size_t cap, const wchar_t *path);
const wchar_t *path_filename(const wchar_t *path);
void path_change_extension(wchar_t *dst, size_t cap, const wchar_t *path, const wchar_t *extension);
bool path_is_absolute(const wchar_t *path);
bool path_same(const wchar_t *a, const wchar_t *b);
void folder_local_app_data(wchar_t *dst, size_t cap);
void folder_program_data(wchar_t *dst, size_t cap);
void folder_system(wchar_t *dst, size_t cap);
bool app_is_development(void);
void app_data_directory(wchar_t *dst, size_t cap);
void app_exe_path(wchar_t *dst, size_t cap);
void app_exe_directory(wchar_t *dst, size_t cap);

/* ---- Time. Ticks are 100 ns units since 1601 UTC (the FILETIME scale). ---- */
#define TICKS_PER_SECOND 10000000LL
#define TICKS_PER_MINUTE (60 * TICKS_PER_SECOND)
#define TICKS_PER_HOUR (60 * TICKS_PER_MINUTE)
#define TICKS_PER_DAY (24 * TICKS_PER_HOUR)

typedef struct DateTimeOffset { bool has; int64_t ticks; int offset_minutes; } DateTimeOffset;
int64_t time_now(void);
int64_t time_from_parts(const SYSTEMTIME *parts);
void time_to_parts(int64_t ticks, SYSTEMTIME *parts);
void time_to_local(int64_t ticks, SYSTEMTIME *local);
/* The UTC instants a local wall-clock time maps to: none in a spring-forward gap, two in a repeated hour. */
int time_local_to_utc(const SYSTEMTIME *local, int64_t out[2]);
DateTimeOffset dto_from_ticks(int64_t ticks);
DateTimeOffset dto_now(void);
bool dto_parse(const wchar_t *text, DateTimeOffset *out);
void dto_format(const DateTimeOffset *value, wchar_t *dst, size_t cap);
/* Formats in local time using the user's month names, for example "MMM d" and "h:mm tt". */
void time_format_local(int64_t ticks, const wchar_t *date_format, const wchar_t *joiner,
    const wchar_t *time_format, wchar_t *dst, size_t cap);

/* ---- Errors. Only ERR_PROVIDER messages are safe to show as written. ---- */
typedef enum { ERR_NONE, ERR_PROVIDER, ERR_TIMEOUT, ERR_NETWORK, ERR_CONNECT, ERR_ACCESS, ERR_OTHER } ErrKind;
typedef struct Err { ErrKind kind; wchar_t msg[MSGN]; } Err;
bool err_set(Err *err, ErrKind kind, const wchar_t *format, ...);   /* always returns false */

/* The application's data: supported apps, settings, and the results of checks. */

typedef enum { APP_PLEX, APP_SABNZBD, APP_RADARR, APP_SONARR, APP_PULSARR, APP_COUNT } ApplicationId;

typedef enum
{
    STATE_NOT_CHECKED, STATE_CHECKING, STATE_UP_TO_DATE, STATE_UPDATE_AVAILABLE, STATE_INSTALLING, STATE_UPDATED,
    STATE_NOT_INSTALLED, STATE_NEEDS_SETUP, STATE_ERROR, STATE_RESTART_REQUIRED
} UpdateState;

/* SCHEDULE_INTERVAL repeats after a length of time. SCHEDULE_DAILY runs at a set local time on chosen days of the week. */
typedef enum { SCHEDULE_INTERVAL, SCHEDULE_DAILY } ScheduleMode;
/* The unit the interval is shown and edited in. The interval itself is always kept in minutes. */
typedef enum { INTERVAL_MINUTES, INTERVAL_HOURS, INTERVAL_DAYS, INTERVAL_UNIT_COUNT } IntervalUnit;

#define INTERVAL_MIN_MINUTES 15                 /* often enough for anyone, and gentle on the release feeds */
#define INTERVAL_MAX_MINUTES (30 * 24 * 60)
#define ALL_DAYS 0x7F                           /* one bit per day of the week, bit 0 is Sunday */

/* When something repeats: scheduled updates, and checks for a new version of this app. */
typedef struct ScheduleTiming
{
    ScheduleMode mode;
    int interval_minutes;
    IntervalUnit interval_unit;
    int daily_hour;
    int daily_minute;
    int daily_days;                     /* days of the week the daily time applies to, as ALL_DAYS bits */
} ScheduleTiming;

typedef struct ProgramSettings
{
    ApplicationId id;
    bool enabled;
    bool auto_install;
    wchar_t server_url[URLN];
    wchar_t api_key[KEYN];
    /* Hold back automatic installs while the app is busy (for example Plex streaming). On by default. */
    bool wait_while_in_use;
} ProgramSettings;

/* Bumped when saved settings need a one-time upgrade. Files without it are version 0. */
#define SETTINGS_VERSION 1

typedef struct AppSettings
{
    int settings_version;
    wchar_t theme[16];                  /* "Dark", "Light" or "System" */
    bool minimize_to_tray;
    bool start_minimized;
    bool schedule_enabled;
    ScheduleTiming schedule;
    DateTimeOffset last_scheduled_run;
    DateTimeOffset next_run;
    /* Updates to Media Center Updater itself. Only used by copies installed with the setup program. */
    bool app_update_check;
    bool app_update_install;
    ScheduleTiming app_update_timing;   /* how often to check; the app also checks once each time it starts */
    DateTimeOffset last_app_update_check;
    ProgramSettings programs[APP_COUNT];
    int program_count;
} AppSettings;

typedef struct UpdateResult
{
    ApplicationId id;
    UpdateState state;
    wchar_t installed_version[VERN];
    wchar_t available_version[VERN];
    wchar_t message[MSGN];
    wchar_t download_url[URLN];
    wchar_t checksum[80];
} UpdateResult;

typedef enum { USAGE_IDLE, USAGE_IN_USE, USAGE_UNKNOWN } UsageState;
typedef struct UsageResult { UsageState state; wchar_t message[MSGN]; } UsageResult;

typedef struct ActivityEntry
{
    DateTimeOffset time;
    wchar_t application[64];
    wchar_t message[MSGN];
    bool is_error;
} ActivityEntry;

/* What a provider call reports besides its result. A failed call must not reveal why: the reason can hold credentials. */
typedef enum { CALL_OK, CALL_FAILED, CALL_TIMED_OUT } CallStatus;

/* Checks and installs updates. `deadline` is a GetTickCount64 value. */
typedef struct UpdateProvider
{
    void *context;
    CallStatus (*check)(void *context, const ProgramSettings *settings, ULONGLONG deadline, UpdateResult *result);
    CallStatus (*install)(void *context, const ProgramSettings *settings, const UpdateResult *update,
        ULONGLONG deadline, UpdateResult *result);
    /* Read-only check of whether the app is busy right now (streaming, downloading, running a task). */
    CallStatus (*check_usage)(void *context, const ProgramSettings *settings, ULONGLONG deadline, UsageResult *result);
} UpdateProvider;

void settings_defaults(AppSettings *settings);
void program_defaults(ProgramSettings *program, ApplicationId id);
ProgramSettings *settings_program(AppSettings *settings, ApplicationId id);   /* NULL when absent */

int interval_unit_minutes(IntervalUnit unit);                   /* minutes in one unit */
int interval_from_unit(int count, IntervalUnit unit);           /* minutes, kept within the allowed range */
/* Brings the values into range, and picks a smaller unit when the interval is not a whole number of its unit. */
void timing_normalize(ScheduleTiming *timing);

const wchar_t *app_name(ApplicationId id);
const wchar_t *app_key(ApplicationId id);                  /* short name used in file names */
const wchar_t *app_description(ApplicationId id);
const wchar_t *app_usage_description(ApplicationId id);

void result_set(UpdateResult *result, ApplicationId id, UpdateState state, const wchar_t *installed,
    const wchar_t *available, const wchar_t *message);

/* A small JSON reader and writer. Text is UTF-16 in memory and UTF-8 on disk and on the network. */

typedef enum { JSON_NULL, JSON_FALSE, JSON_TRUE, JSON_NUMBER, JSON_STRING, JSON_ARRAY, JSON_OBJECT } JsonKind;

typedef struct JsonValue
{
    JsonKind kind;
    const wchar_t *name;        /* member name when the parent is an object */
    const wchar_t *text;        /* string value, or the digits of a number */
    struct JsonValue *first;    /* first child of an array or object */
    struct JsonValue *next;     /* next sibling */
    int count;                  /* number of children */
} JsonValue;

typedef struct JsonDoc { JsonValue *root; Arena arena; } JsonDoc;

JsonDoc *json_parse(const wchar_t *text);                    /* NULL when the text is not valid JSON */
JsonDoc *json_parse_utf8(const char *data, size_t length);
void json_free(JsonDoc *doc);

const JsonValue *json_get(const JsonValue *object, const wchar_t *name);   /* NULL when missing or not an object */
/* The member as text: a string's value, a number's digits, "True"/"False", or "" when missing. */
const wchar_t *json_text(const JsonValue *object, const wchar_t *name);
/* The member's value only when it is a string, otherwise "". */
const wchar_t *json_string(const JsonValue *object, const wchar_t *name);
bool json_is_true(const JsonValue *object, const wchar_t *name);
bool json_int(const JsonValue *value, int *out);            /* whole numbers that fit an int */

void json_write_string(StrBuf *sb, const wchar_t *text);     /* quoted and escaped */

/* A small, strict XML reader for configuration files. Document type declarations are refused. */

typedef struct XmlNode
{
    const wchar_t *name;        /* element name without any prefix */
    const wchar_t *xmlns;       /* the element's own default namespace declaration, or NULL */
    const wchar_t *text;        /* all text inside the element, including text of child elements */
    struct XmlNode *first;      /* first child element */
    struct XmlNode *next;       /* next sibling element */
} XmlNode;

typedef struct XmlDoc { XmlNode *root; Arena arena; } XmlDoc;

XmlDoc *xml_parse(const char *data, size_t length);     /* NULL when malformed or when it declares a DTD */
XmlDoc *xml_parse_text(const wchar_t *text);
void xml_free(XmlDoc *doc);
const XmlNode *xml_child(const XmlNode *node, const wchar_t *name);
void xml_escape(StrBuf *sb, const wchar_t *text);

/* URL handling and HTTP requests. Requests never follow redirects by themselves. */

typedef struct Url
{
    wchar_t scheme[16];         /* lower case */
    wchar_t userinfo[256];
    wchar_t host[256];          /* lower case, IPv6 keeps its brackets */
    int port;
    wchar_t path[URLN];         /* always starts with '/' */
    wchar_t query[URLN];        /* includes the '?', or empty */
    wchar_t fragment[URLN];     /* includes the '#', or empty */
} Url;

bool url_parse(const wchar_t *text, Url *out);
bool url_is_http(const Url *url);                       /* http or https */
bool url_is_loopback(const Url *url);
void url_format(const Url *url, wchar_t *dst, size_t cap);
bool url_resolve(const Url *base, const wchar_t *reference, Url *out);
void url_escape_data(const wchar_t *text, wchar_t *dst, size_t cap);

typedef struct HttpRequest
{
    const wchar_t *method;          /* NULL means GET */
    const wchar_t *url;
    const wchar_t *headers;         /* "Name: value\r\n" lines, or NULL */
    const char *body;               /* request body, or NULL */
    size_t body_length;
    DWORD timeout_ms;               /* time allowed for the response (and for a body kept in memory) */
    const wchar_t *save_path;       /* when set, a successful response body is written to this file */
    bool save_create_new;           /* fail instead of replacing an existing file */
    uint64_t max_bytes;             /* largest body accepted; 0 uses a default for bodies kept in memory */
    ULONGLONG deadline;             /* GetTickCount64 value after which the transfer stops, or 0 */
} HttpRequest;

typedef struct HttpResponse
{
    int status;
    wchar_t location[URLN];         /* the Location header, or empty */
    char *body;                     /* NUL terminated; free with http_response_free */
    size_t body_length;
    uint64_t saved_bytes;
} HttpResponse;

typedef enum { HTTP_OK, HTTP_E_CONNECT, HTTP_E_TIMEOUT, HTTP_E_TOO_LARGE, HTTP_E_NETWORK, HTTP_E_FILE } HttpStatus;

/* Tests replace this with a function that returns canned responses. */
typedef HttpStatus (*HttpSendFn)(void *context, const HttpRequest *request, HttpResponse *response);

HttpStatus http_send(void *context, const HttpRequest *request, HttpResponse *response);
void http_response_free(HttpResponse *response);
/* Turns a transport failure into an error. Returns true when the status is HTTP_OK. */
bool http_check(HttpStatus status, Err *err);

/* Windows plumbing: processes, services, the registry, hashes and signatures. */

/* ---- Processes ---- */
/* Ids of running processes whose program name (without ".exe") matches. Returns the total found. */
int proc_find(const wchar_t *name, DWORD *ids, int max_ids);
bool proc_image_path(DWORD id, wchar_t *dst, size_t cap);
/* Reads a process's command line directly from Windows. On success, free `*out` with xfree(). */
bool proc_command_line(DWORD id, wchar_t **out);
bool proc_wmi_command_line(DWORD id, wchar_t **out);
/* Capture a non-elevated token for the same user and desktop session before an update. */
HANDLE proc_restart_token(DWORD id);
void proc_append_argument(StrBuf *command_line, const wchar_t *argument);
/* Splits a command line the way Windows does. Returns a block to free with LocalFree, or NULL. */
wchar_t **proc_split_command_line(const wchar_t *command_line, int *count);

typedef enum { PROC_OK, PROC_START_FAILED, PROC_TIMED_OUT } ProcStatus;
typedef struct ProcResult { DWORD exit_code; char *output; size_t output_length; } ProcResult;
/* Runs a hidden program and waits for it. With `capture`, its output (standard output and errors together) is
   returned in `result->output`, to free with xfree(). A program that times out is only ended when asked. */
ProcStatus proc_run(const wchar_t *program, const wchar_t *const *arguments, int count, DWORD timeout_ms,
    bool capture, bool kill_on_timeout, ProcResult *result);
/* Starts an updated app using a verified standard (non-elevated) token. Falls back to a temporary
   LeastPrivilege InteractiveToken scheduled task if CreateProcessWithTokenW fails while elevated.
   When `detail` is provided, receives a short diagnostic summary on failure. */
bool proc_restart(HANDLE token, const wchar_t *program, const wchar_t *const *arguments, int count,
    const wchar_t *directory, wchar_t *detail, size_t detail_cap);
/* Builds the Task Scheduler XML for a LeastPrivilege interactive restart fallback. */
bool proc_restart_task_xml(StrBuf *xml, const wchar_t *sid, const wchar_t *program,
    const wchar_t *const *arguments, int count, const wchar_t *directory);

#define INSTALL_LOCK L"Global\\MediaCenterUpdater.Install"
/* A named handle held by both the updater and setup, even if the updater exits or stops waiting. */
HANDLE installer_lock(const wchar_t *name);
ProcStatus proc_install(HANDLE lock, const wchar_t *program, const wchar_t *const *arguments, int count,
    const wchar_t *directory, DWORD timeout_ms, DWORD *exit_code); /* Zero timeout starts a detached helper. */

bool is_administrator(void);
bool current_user_sid(wchar_t *dst, size_t cap);

/* ---- Services ---- */
/* The service's current state (SERVICE_RUNNING, SERVICE_STOPPED, ...), or 0 when it does not exist or cannot be queried. */
DWORD service_state(const wchar_t *name);
/* Waits up to `timeout_ms` for the service to reach `desired_state`, polling every `poll_ms`. */
bool service_wait_state(const wchar_t *name, DWORD desired_state, DWORD timeout_ms, DWORD poll_ms);
/* Both return 0 on success (or when the service is already in that state), otherwise the Windows error code. */
DWORD service_start(const wchar_t *name);
bool service_ensure_running(const wchar_t *name);
DWORD service_stop(const wchar_t *name);

/* ---- Registry ---- */
/* `view` is KEY_WOW64_64KEY, KEY_WOW64_32KEY or 0. A missing value leaves `dst` empty and returns false. */
bool reg_read_string(HKEY root, const wchar_t *key, REGSAM view, const wchar_t *value, wchar_t *dst, size_t cap);
bool reg_key_exists(HKEY root, const wchar_t *key, REGSAM view);

/* ---- Files ---- */
typedef enum { HASH_SHA1, HASH_SHA256 } HashKind;
/* Upper-case hex digest of a file. */
bool file_hash(const wchar_t *path, HashKind kind, wchar_t *hex, size_t cap);
/* True when Windows trusts the file's signature. `signer` receives the name the certificate was issued to. */
bool file_signature_trusted(const wchar_t *path, wchar_t *signer, size_t cap);
/* 1 for a 64-bit program, 0 for 32-bit, -1 when the file is not a readable Windows program. */
int file_is_64bit_program(const wchar_t *path);
void new_guid_text(wchar_t *dst, size_t cap);      /* 32 hex digits */
void win_error_text(DWORD code, wchar_t *dst, size_t cap);

/* Loads and saves settings and the activity log in the app's data folder. */

typedef struct SettingsStore
{
    wchar_t data_directory[PATHN];
    wchar_t load_warning[256];      /* empty when the last load had nothing to report */
    CRITICAL_SECTION lock;
    unsigned char saved_input_hash[32], saved_file_hash[32];
    size_t saved_size;
} SettingsStore;

void store_init(SettingsStore *store, const wchar_t *data_directory);   /* NULL uses the app's data folder */
void store_destroy(SettingsStore *store);
void store_load(SettingsStore *store, AppSettings *settings);
/* API keys are encrypted for the current Windows user. On failure `error` says why. */
bool store_save(SettingsStore *store, const AppSettings *settings, wchar_t *error, size_t error_cap);
bool store_save_if_changed(SettingsStore *store, const AppSettings *settings, wchar_t *error, size_t error_cap);
/* Only the user's explicit Save connections action can replace unreadable settings. */
bool store_save_reviewed(SettingsStore *store, const AppSettings *settings, wchar_t *error, size_t error_cap);
bool store_log(SettingsStore *store, const ActivityEntry *entry);
/* The most recent entries, newest first. Returns how many were read. */
int store_read_recent_activity(SettingsStore *store, ActivityEntry *entries, int max_entries);

/* Independent checks can overlap. Install runs process one app at a time. */

/* Callbacks may arrive on the thread that runs the scan. */
typedef struct CoordinatorEvents
{
    void *context;
    void (*result_changed)(void *context, const UpdateResult *result);
    void (*activity)(void *context, const ActivityEntry *entry);
    void (*busy_changed)(void *context, bool busy);
    void (*summary_changed)(void *context, const wchar_t *summary, bool finished);
} CoordinatorEvents;

typedef struct Coordinator
{
    AppSettings *settings;
    SettingsStore *store;
    UpdateProvider provider;
    CoordinatorEvents events;
    volatile LONG busy;
    bool parallel_checks;       /* enable only for a thread-safe check callback */
} Coordinator;

/* The monitored apps as they were when a run began, so later edits only affect the next run. */
typedef struct RunSnapshot { ProgramSettings programs[APP_COUNT]; int count; } RunSnapshot;

/* How soon a scheduled run tries again after an update waited because its app was in use. */
#define IN_USE_RETRY_MINUTES 30

typedef enum { SCHEDULE_NOT_DUE, SCHEDULE_DUE, SCHEDULE_SAVE_FAILED } ScheduleCheck;

void coordinator_init(Coordinator *coordinator, AppSettings *settings, SettingsStore *store, UpdateProvider provider);
bool coordinator_is_busy(const Coordinator *coordinator);
bool coordinator_recalculate_schedule(Coordinator *coordinator, wchar_t *error, size_t error_cap);
/* The first time after `now` that the timing comes round. */
DateTimeOffset coordinator_compute_next_run(const ScheduleTiming *timing, DateTimeOffset now);

/* A run in two steps, so the snapshot is taken on the thread that owns the settings.
   coordinator_begin returns false when a run is already under way. */
bool coordinator_begin(Coordinator *coordinator, RunSnapshot *snapshot);
/* Returns how many updates waited because their app was in use. */
int coordinator_execute(Coordinator *coordinator, const RunSnapshot *snapshot, bool install_updates);
int coordinator_run(Coordinator *coordinator, bool install_updates);

/* The schedule in two steps around a run. coordinator_schedule_due moves the next run forward before it returns
   SCHEDULE_DUE, so a restart or a slow installer cannot cause a storm of scans. */
ScheduleCheck coordinator_schedule_due(Coordinator *coordinator, wchar_t *error, size_t error_cap);
void coordinator_schedule_finished(Coordinator *coordinator, int waiting);
void coordinator_evaluate_schedule(Coordinator *coordinator);

/* Reads this computer's existing setup without contacting or changing any application. */

/* `message` never contains the key itself. */
typedef struct KeyDiscovery { bool found; wchar_t api_key[KEYN]; wchar_t message[MSGN]; } KeyDiscovery;
typedef struct PulsarrSetup { bool supported; wchar_t message[MSGN]; } PulsarrSetup;

/* Finds Radarr's or Sonarr's API key in its settings file. `data_root` is NULL except in tests. */
void discover_api_key(ApplicationId id, const wchar_t *server_url, const wchar_t *data_root, KeyDiscovery *out);

void pulsarr_data_directory(wchar_t *dst, size_t cap);
typedef struct EnvLookup { const wchar_t *key; wchar_t *value; size_t cap; bool found; } EnvLookup;
/* Reads multiple values from Pulsarr's .env file in a single pass. `failed` reports an unreadable file. */
bool pulsarr_env_values(const wchar_t *data_directory, EnvLookup *items, size_t count, bool *failed);
/* One value from Pulsarr's .env file. Returns false when the key is absent. `failed` reports an unreadable file. */
bool pulsarr_env_value(const wchar_t *data_directory, const wchar_t *key, wchar_t *value, size_t cap, bool *failed);
/* True when Pulsarr turns away requests from this PC that have no API key. `data_directory` is NULL except in tests. */
bool pulsarr_requires_api_key(const wchar_t *data_directory);
/* Reads an active API key from Pulsarr's own database on this PC. Never changes the database. */
void discover_pulsarr_api_key(const wchar_t *data_directory, KeyDiscovery *out);

void check_pulsarr_setup(PulsarrSetup *out);
/* `service_command` and `selected_tasks` are NULL when Windows has no such value. */
void evaluate_pulsarr_setup(bool registered, const wchar_t *expected_executable, bool executable_exists,
    bool service_exists, const wchar_t *service_command, const wchar_t *selected_tasks, PulsarrSetup *out);

/* Uses official public release feeds and each application's own Windows updater. */

typedef struct Providers
{
    HttpSendFn send;                            /* how requests are sent; tests supply canned responses */
    void *send_context;
    wchar_t plex_address[128];
    const wchar_t *install_lock_name;           /* tests use a private lock */
    const wchar_t *sabnzbd_config_override;     /* tests only */
    const wchar_t *pulsarr_data_override;       /* tests only */
} Providers;

void providers_init(Providers *providers, HttpSendFn send, void *send_context);   /* send NULL: real requests */
UpdateProvider providers_interface(Providers *providers);
bool providers_install_ready(Providers *providers, const ProgramSettings *settings, UpdateResult *out);
bool providers_finish_service(const wchar_t *name, bool restore, bool installer_running, bool has_result,
    UpdateResult *out, const Err *err, bool (*ensure_running)(const wchar_t *));

/* How many installation logs are kept for each app, and for this app's own setup program. Pulsarr's installer
   writes several megabytes on every update, so keeping them all fills the data folder. */
#define INSTALLER_LOGS_KEPT 3
/* Removes old installation logs and any installer left behind in the data folder's Downloads folder. */
void providers_prune_downloads(const wchar_t *data_directory);

typedef struct Version { int part[4]; } Version;
/* Accepts "1.2", "v1.2.3", "1.2.3.4-beta" and similar. Missing parts count as zero. */
bool version_parse(const wchar_t *text, Version *out);
int version_compare(const Version *a, const Version *b);

typedef struct SabnzbdConfig
{
    wchar_t host[256];
    int port;
    bool https;
    wchar_t url_base[256];
    wchar_t api_key[KEYN];
} SabnzbdConfig;

void read_sabnzbd_config(const wchar_t *ini, SabnzbdConfig *out);
bool count_plex_sessions(const JsonValue *root, int *count);
void read_pulsarr_address(const wchar_t *data_directory, int *port, wchar_t *base_path, size_t cap);

/* Finds, downloads and starts new versions of this app's own setup program from GitHub releases. */

#define SELF_UPDATE_RELEASES_PAGE L"https://github.com/bommerts/Media-Center-Updater/releases/latest"

typedef struct SelfUpdateInfo
{
    wchar_t version[VERN];
    wchar_t download_url[URLN];
    wchar_t sha256[80];             /* upper-case hex */
} SelfUpdateInfo;

typedef enum { SELF_UPDATE_CURRENT, SELF_UPDATE_FOUND, SELF_UPDATE_FAILED } SelfUpdateCheck;

/* True when this copy is the one the setup program installed, so the setup program can replace it. */
bool self_update_is_installed_copy(void);
bool self_update_may_install(const AppSettings *settings, bool automatic);
/* `error` is filled in for SELF_UPDATE_FAILED. `send` is NULL except in tests. */
SelfUpdateCheck self_update_check(HttpSendFn send, void *send_context, const wchar_t *current_version,
    SelfUpdateInfo *info, wchar_t *error, size_t error_cap);
SelfUpdateCheck self_update_parse_release(const JsonValue *release, const wchar_t *current_version,
    SelfUpdateInfo *info, wchar_t *error, size_t error_cap);
bool self_update_is_allowed_download(const wchar_t *url);
/* Downloads the setup program and checks it against the release checksum. `file` receives its path. */
bool self_update_download(HttpSendFn send, void *send_context, const SelfUpdateInfo *info, const wchar_t *data_directory,
    wchar_t *file, size_t file_cap, wchar_t *error, size_t error_cap);
/* Removes old setup logs and a setup program left behind in the data folder's AppUpdates folder. */
void self_update_prune(const wchar_t *data_directory);
bool self_update_prepare(const wchar_t *path, const wchar_t *sha256, bool tray,
    const wchar_t *lock_name, wchar_t *error, size_t cap);
bool self_update_launch(void);

/* The application passes these records directly between assembly modules.
   Catch accidental changes in packing or field widths before running the tests. */
_Static_assert(sizeof(void *) == 8 && sizeof(wchar_t) == 2, "Windows x64");
_Static_assert(sizeof(JsonValue) == 48 && offsetof(JsonValue, count) == 40, "JsonValue layout");
_Static_assert(sizeof(ProgramSettings) == 6376 && offsetof(ProgramSettings, api_key) == 4174, "ProgramSettings layout");
_Static_assert(sizeof(AppSettings) == 32056 && offsetof(AppSettings, programs) == 168, "AppSettings layout");
_Static_assert(sizeof(UpdateResult) == 6768 && offsetof(UpdateResult, message) == 392, "UpdateResult layout");
_Static_assert(sizeof(ActivityEntry) == 2208 && offsetof(ActivityEntry, is_error) == 2200, "ActivityEntry layout");
_Static_assert(sizeof(Coordinator) == 96 && offsetof(Coordinator, busy) == 88 &&
    offsetof(Coordinator, parallel_checks) == 92, "Coordinator layout");
_Static_assert(sizeof(SettingsStore) == 2672 && offsetof(SettingsStore, lock) == 2560 &&
    offsetof(SettingsStore, saved_input_hash) == 2600 && offsetof(SettingsStore, saved_file_hash) == 2632 &&
    offsetof(SettingsStore, saved_size) == 2664, "SettingsStore layout");
