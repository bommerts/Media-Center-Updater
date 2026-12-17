/* Finds, downloads and starts new versions of this app's own setup program from GitHub releases. */
#ifndef MCU_SELFUPDATE_H
#define MCU_SELFUPDATE_H

#include "http.h"
#include "json.h"
#include "models.h"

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
/* Prepare before closing the window, then launch once after releasing the
   instance mutex. A launch without a pending update does nothing. */
bool self_update_prepare(const wchar_t *path, const wchar_t *sha256, bool tray, const wchar_t *lock_name,
    wchar_t *error, size_t cap);
bool self_update_launch(void);

#endif
