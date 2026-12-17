/* Windows x64 test interface for the Rust core. The app never links this harness. */
#pragma once
#include <windows.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

#define COUNTOF(a) (sizeof(a) / sizeof((a)[0]))
#define PATHN 1024
#define URLN 2084
#define KEYN 1100
#define MSGN 1024
#define VERN 96
#define TICKS_PER_SECOND 10000000LL
#define TICKS_PER_MINUTE (60 * TICKS_PER_SECOND)
#define TICKS_PER_HOUR (60 * TICKS_PER_MINUTE)
#define TICKS_PER_DAY (24 * TICKS_PER_HOUR)
#define INTERVAL_MIN_MINUTES 15
#define INTERVAL_MAX_MINUTES (30 * 24 * 60)
#define ALL_DAYS 0x7F
#define SETTINGS_VERSION 1
#define IN_USE_RETRY_MINUTES 30
#define INSTALLER_LOGS_KEPT 3
#define INSTALL_LOCK L"Global\\MediaCenterUpdater.Install"
#define SELF_UPDATE_RELEASES_PAGE L"https://github.com/bommerts/Media-Center-Updater/releases/latest"

typedef struct Arena
{
  struct ArenaBlock *head;
} Arena;
typedef struct StrBuf
{
  wchar_t *p;
  size_t len;
  size_t cap;
} StrBuf;
typedef enum
{
  FR_OK,
  FR_MISSING,
  FR_TOO_LARGE,
  FR_ERROR
} FileRead;
typedef struct DateTimeOffset
{
  bool has;
  int64_t ticks;
  int offset_minutes;
} DateTimeOffset;
typedef enum
{
  ERR_NONE,
  ERR_PROVIDER,
  ERR_TIMEOUT,
  ERR_NETWORK,
  ERR_CONNECT,
  ERR_ACCESS,
  ERR_OTHER
} ErrKind;
typedef struct Err
{
  ErrKind kind;
  wchar_t msg[MSGN];
} Err;
typedef enum
{
  APP_PLEX,
  APP_SABNZBD,
  APP_RADARR,
  APP_SONARR,
  APP_PULSARR,
  APP_COUNT
} ApplicationId;
typedef enum
{
  STATE_NOT_CHECKED,
  STATE_CHECKING,
  STATE_UP_TO_DATE,
  STATE_UPDATE_AVAILABLE,
  STATE_INSTALLING,
  STATE_UPDATED,
  STATE_NOT_INSTALLED,
  STATE_NEEDS_SETUP,
  STATE_ERROR,
  STATE_RESTART_REQUIRED
} UpdateState;
typedef enum
{
  SCHEDULE_INTERVAL,
  SCHEDULE_DAILY
} ScheduleMode;
typedef enum
{
  INTERVAL_MINUTES,
  INTERVAL_HOURS,
  INTERVAL_DAYS,
  INTERVAL_UNIT_COUNT
} IntervalUnit;
typedef struct ScheduleTiming
{
  ScheduleMode mode;
  int interval_minutes;
  IntervalUnit interval_unit;
  int daily_hour;
  int daily_minute;
  int daily_days;
} ScheduleTiming;
typedef struct ProgramSettings
{
  ApplicationId id;
  bool enabled;
  bool auto_install;
  wchar_t server_url[URLN];
  wchar_t api_key[KEYN];
  bool wait_while_in_use;
} ProgramSettings;
typedef struct AppSettings
{
  int settings_version;
  wchar_t theme[16];
  bool minimize_to_tray;
  bool start_minimized;
  bool schedule_enabled;
  ScheduleTiming schedule;
  DateTimeOffset last_scheduled_run;
  DateTimeOffset next_run;
  bool app_update_check;
  bool app_update_install;
  ScheduleTiming app_update_timing;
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
typedef enum
{
  USAGE_IDLE,
  USAGE_IN_USE,
  USAGE_UNKNOWN
} UsageState;
typedef struct UsageResult
{
  UsageState state;
  wchar_t message[MSGN];
} UsageResult;
typedef struct ActivityEntry
{
  DateTimeOffset time;
  wchar_t application[64];
  wchar_t message[MSGN];
  bool is_error;
} ActivityEntry;
typedef enum
{
  CALL_OK,
  CALL_FAILED,
  CALL_TIMED_OUT
} CallStatus;
typedef struct UpdateProvider
{
  void *context;
  CallStatus (*check)(void *context, const ProgramSettings *settings, ULONGLONG deadline, UpdateResult *result);
  CallStatus (*install)(void *context, const ProgramSettings *settings, const UpdateResult *update, ULONGLONG deadline, UpdateResult *result);
  CallStatus (*check_usage)(void *context, const ProgramSettings *settings, ULONGLONG deadline, UsageResult *result);
} UpdateProvider;
typedef struct SettingsStore
{
  wchar_t data_directory[PATHN];
  wchar_t load_warning[256];
  CRITICAL_SECTION lock;
  unsigned char saved_input_hash[32];
  unsigned char saved_file_hash[32];
  size_t saved_size;
} SettingsStore;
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
  bool parallel_checks;
} Coordinator;
typedef struct RunSnapshot
{
  ProgramSettings programs[APP_COUNT];
  int count;
} RunSnapshot;
typedef enum
{
  SCHEDULE_NOT_DUE,
  SCHEDULE_DUE,
  SCHEDULE_SAVE_FAILED
} ScheduleCheck;
typedef struct Url
{
  wchar_t scheme[16];
  wchar_t userinfo[256];
  wchar_t host[256];
  int port;
  wchar_t path[URLN];
  wchar_t query[URLN];
  wchar_t fragment[URLN];
} Url;
typedef struct HttpRequest
{
  const wchar_t *method;
  const wchar_t *url;
  const wchar_t *headers;
  const char *body;
  size_t body_length;
  DWORD timeout_ms;
  const wchar_t *save_path;
  bool save_create_new;
  uint64_t max_bytes;
  ULONGLONG deadline;
} HttpRequest;
typedef struct HttpResponse
{
  int status;
  wchar_t location[URLN];
  char *body;
  size_t body_length;
  uint64_t saved_bytes;
} HttpResponse;
typedef enum
{
  HTTP_OK,
  HTTP_E_CONNECT,
  HTTP_E_TIMEOUT,
  HTTP_E_TOO_LARGE,
  HTTP_E_NETWORK,
  HTTP_E_FILE
} HttpStatus;
typedef HttpStatus (*HttpSendFn)(void *context, const HttpRequest *request, HttpResponse *response);
typedef enum
{
  JSON_NULL,
  JSON_FALSE,
  JSON_TRUE,
  JSON_NUMBER,
  JSON_STRING,
  JSON_ARRAY,
  JSON_OBJECT
} JsonKind;
typedef struct JsonValue
{
  JsonKind kind;
  const wchar_t *name;
  const wchar_t *text;
  struct JsonValue *first;
  struct JsonValue *next;
  int count;
} JsonValue;
typedef struct JsonDoc
{
  JsonValue *root;
  Arena arena;
} JsonDoc;
typedef struct XmlNode
{
  const wchar_t *name;
  const wchar_t *xmlns;
  const wchar_t *text;
  struct XmlNode *first;
  struct XmlNode *next;
} XmlNode;
typedef struct XmlDoc
{
  XmlNode *root;
  Arena arena;
} XmlDoc;
typedef struct Providers
{
  HttpSendFn send;
  void *send_context;
  wchar_t plex_address[128];
  const wchar_t *install_lock_name;
  const wchar_t *sabnzbd_config_override;
  const wchar_t *pulsarr_data_override;
} Providers;
typedef struct Version
{
  int part[4];
} Version;
typedef struct SabnzbdConfig
{
  wchar_t host[256];
  int port;
  bool https;
  wchar_t url_base[256];
  wchar_t api_key[KEYN];
} SabnzbdConfig;
typedef struct KeyDiscovery
{
  bool found;
  wchar_t api_key[KEYN];
  wchar_t message[MSGN];
} KeyDiscovery;
typedef struct PulsarrSetup
{
  bool supported;
  wchar_t message[MSGN];
} PulsarrSetup;
typedef struct EnvLookup
{
  const wchar_t *key;
  wchar_t *value;
  size_t cap;
  bool found;
} EnvLookup;
typedef enum
{
  PROC_OK,
  PROC_START_FAILED,
  PROC_TIMED_OUT
} ProcStatus;
typedef struct ProcResult
{
  DWORD exit_code;
  char *output;
  size_t output_length;
} ProcResult;
typedef enum
{
  HASH_SHA1,
  HASH_SHA256
} HashKind;
typedef struct SelfUpdateInfo
{
  wchar_t version[VERN];
  wchar_t download_url[URLN];
  wchar_t sha256[80];
} SelfUpdateInfo;
typedef enum
{
  SELF_UPDATE_CURRENT,
  SELF_UPDATE_FOUND,
  SELF_UPDATE_FAILED
} SelfUpdateCheck;

/* Test fixtures and the Rust core use the same Windows heap. */
void *xalloc(size_t size);
void *xmalloc(size_t size);
void xfree(void *block);
bool self_update_is_installed_copy(void);
bool app_is_development(void);
int task_enabled(const wchar_t *name);
bool proc_wmi_command_line(DWORD id, wchar_t **out);
void str_copy(wchar_t *dst, size_t cap, const wchar_t *src);
bool str_iends(const wchar_t *text, const wchar_t *suffix);
bool str_blank(const wchar_t *text);
void sb_init(StrBuf *sb);
void sb_free(StrBuf *sb);
void sb_append(StrBuf *sb, const wchar_t *text);
void sb_append_n(StrBuf *sb, const wchar_t *text, size_t count);
void sb_append_ch(StrBuf *sb, wchar_t ch);
wchar_t *utf8_to_wide(const char *text, int length);
char *wide_to_utf8(const wchar_t *text, size_t *length);
FileRead file_read_all(const wchar_t *path, size_t max_bytes, char **data, size_t *length);
bool file_write_all(const wchar_t *path, const void *data, size_t length);
bool file_exists(const wchar_t *path);
bool dir_exists(const wchar_t *path);
bool dir_create(const wchar_t *path);
void path_join(wchar_t *dst, size_t cap, const wchar_t *a, const wchar_t *b);
void path_dirname(wchar_t *dst, size_t cap, const wchar_t *path);
const wchar_t *path_filename(const wchar_t *path);
void path_change_extension(wchar_t *dst, size_t cap, const wchar_t *path, const wchar_t *extension);
bool path_same(const wchar_t *a, const wchar_t *b);
void folder_local_app_data(wchar_t *dst, size_t cap);
void app_data_directory(wchar_t *dst, size_t cap);
void app_exe_path(wchar_t *dst, size_t cap);
int64_t time_now(void);
int64_t time_from_parts(const SYSTEMTIME *parts);
void time_to_parts(int64_t ticks, SYSTEMTIME *parts);
void time_to_local(int64_t ticks, SYSTEMTIME *local);
DateTimeOffset dto_from_ticks(int64_t ticks);
DateTimeOffset dto_now(void);
bool dto_parse(const wchar_t *text, DateTimeOffset *out);
void settings_defaults(AppSettings *settings);
void program_defaults(ProgramSettings *program, ApplicationId id);
ProgramSettings *settings_program(AppSettings *settings, ApplicationId id);
int interval_from_unit(int count, IntervalUnit unit);
const wchar_t *app_key(ApplicationId id);
void result_set(UpdateResult *result, ApplicationId id, UpdateState state, const wchar_t *installed, const wchar_t *available, const wchar_t *message);
void store_init(SettingsStore *store, const wchar_t *data_directory);
void store_destroy(SettingsStore *store);
void store_load(SettingsStore *store, AppSettings *settings);
bool store_save(SettingsStore *store, const AppSettings *settings, wchar_t *error, size_t error_cap);
bool store_save_if_changed(SettingsStore *store, const AppSettings *settings, wchar_t *error, size_t error_cap);
bool store_save_reviewed(SettingsStore *store, const AppSettings *settings, wchar_t *error, size_t error_cap);
bool store_log(SettingsStore *store, const ActivityEntry *entry);
int store_read_recent_activity(SettingsStore *store, ActivityEntry *entries, int max_entries);
void coordinator_init(Coordinator *coordinator, AppSettings *settings, SettingsStore *store, UpdateProvider provider);
bool coordinator_is_busy(const Coordinator *coordinator);
DateTimeOffset coordinator_compute_next_run(const ScheduleTiming *timing, DateTimeOffset now);
int coordinator_run(Coordinator *coordinator, bool install_updates);
ScheduleCheck coordinator_schedule_due(Coordinator *coordinator, wchar_t *error, size_t error_cap);
void coordinator_evaluate_schedule(Coordinator *coordinator);
bool url_parse(const wchar_t *text, Url *out);
size_t url_format(const Url *url, wchar_t *dst, size_t cap);
void url_escape_data(const wchar_t *text, wchar_t *dst, size_t cap);
HttpStatus http_send(void *context, const HttpRequest *request, HttpResponse *response);
void http_response_free(HttpResponse *response);
JsonDoc *json_parse(const wchar_t *text);
JsonDoc *json_parse_utf8(const char *data, size_t length);
void json_free(JsonDoc *doc);
const JsonValue *json_get(const JsonValue *object, const wchar_t *name);
const wchar_t *json_text(const JsonValue *object, const wchar_t *name);
const wchar_t *json_string(const JsonValue *object, const wchar_t *name);
bool json_int(const JsonValue *value, int *out);
XmlDoc *xml_parse(const char *data, size_t length);
XmlDoc *xml_parse_text(const wchar_t *text);
void xml_free(XmlDoc *doc);
const XmlNode *xml_child(const XmlNode *node, const wchar_t *name);
void providers_init(Providers *providers, HttpSendFn send, void *send_context);
UpdateProvider providers_interface(Providers *providers);
bool providers_install_ready(Providers *providers, const ProgramSettings *settings, UpdateResult *out);
bool providers_finish_service(const wchar_t *name, bool restore, bool installer_running, bool has_result, UpdateResult *out, const Err *err, bool (*ensure_running)(const wchar_t *));
void providers_prune_downloads(const wchar_t *data_directory);
bool version_parse(const wchar_t *text, Version *out);
int version_compare(const Version *a, const Version *b);
void read_sabnzbd_config(const wchar_t *ini, SabnzbdConfig *out);
bool count_plex_sessions(const JsonValue *root, int *count);
void read_pulsarr_address(const wchar_t *data_directory, int *port, wchar_t *base_path, size_t cap);
void discover_api_key(ApplicationId id, const wchar_t *server_url, const wchar_t *data_root, KeyDiscovery *out);
bool pulsarr_requires_api_key(const wchar_t *data_directory);
void discover_pulsarr_api_key(const wchar_t *data_directory, KeyDiscovery *out);
void evaluate_pulsarr_setup(bool registered, const wchar_t *expected_executable, bool executable_exists, bool service_exists, const wchar_t *service_command, const wchar_t *selected_tasks, PulsarrSetup *out);
int proc_find(const wchar_t *name, DWORD *ids, int max_ids);
bool proc_command_line(DWORD id, wchar_t **out);
HANDLE proc_restart_token(DWORD id);
bool proc_restart(HANDLE token, const wchar_t *program, const wchar_t *const *arguments, int count, const wchar_t *directory, wchar_t *detail, size_t detail_cap);
bool proc_restart_task_xml(StrBuf *xml, const wchar_t *sid, const wchar_t *program, const wchar_t *const *arguments, int count, const wchar_t *directory);
HANDLE installer_lock(const wchar_t *name);
ProcStatus proc_install(HANDLE lock, const wchar_t *program, const wchar_t *const *arguments, int count, const wchar_t *directory, DWORD timeout_ms, DWORD *exit_code);
bool is_administrator(void);
bool file_hash(const wchar_t *path, HashKind kind, wchar_t *hex, size_t cap);
void new_guid_text(wchar_t *dst, size_t cap);
bool self_update_may_install(const AppSettings *settings, bool automatic);
SelfUpdateCheck self_update_check(HttpSendFn send, void *send_context, const wchar_t *current_version, SelfUpdateInfo *info, wchar_t *error, size_t error_cap);
SelfUpdateCheck self_update_parse_release(const JsonValue *release, const wchar_t *current_version, SelfUpdateInfo *info, wchar_t *error, size_t error_cap);
bool self_update_is_allowed_download(const wchar_t *url);
bool self_update_download(HttpSendFn send, void *send_context, const SelfUpdateInfo *info, const wchar_t *data_directory, wchar_t *file, size_t file_cap, wchar_t *error, size_t error_cap);
void self_update_prune(const wchar_t *data_directory);
bool self_update_prepare(const wchar_t *path, const wchar_t *sha256, bool tray, const wchar_t *lock_name, wchar_t *error, size_t cap);
bool self_update_launch(void);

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
