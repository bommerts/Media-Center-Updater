/* Program entry: one updater per desktop session, then the window and its message loop. */
#include "app.h"
#include "integration.h"
#include "providers.h"
#include "selfupdate.h"
#include <shellapi.h>

#ifdef MCU_DEV
#define INSTANCE_MUTEX L"Local\\MediaCenterUpdater.Dev.Instance"
#define SHOW_EVENT L"Local\\MediaCenterUpdater.Dev.Show"
#else
#define INSTANCE_MUTEX L"Local\\MediaCenterUpdater.Instance"
#define SHOW_EVENT L"Local\\MediaCenterUpdater.Show"
#endif

static AppSettings settings;
static SettingsStore store;
static Providers providers;
static Coordinator coordinator;

static bool has_argument(int count, wchar_t **arguments, const wchar_t *name, bool ignore_case)
{
    for (int i = 1; i < count; i++)
        if (ignore_case ? str_ieq(arguments[i], name) : wcscmp(arguments[i], name) == 0) return true;
    return false;
}

static LONG WINAPI record_crash(EXCEPTION_POINTERS *exception)
{
    wchar_t path[PATHN], previous[PATHN], line[200];
    char utf8[512];
    DateTimeOffset now = dto_now();
    dto_format(&now, line, COUNTOF(line));
    size_t used = wcslen(line);
    str_fmt(line + used, COUNTOF(line) - used, L" Exception 0x%08lX at %p\r\n",
        exception->ExceptionRecord->ExceptionCode, exception->ExceptionRecord->ExceptionAddress);
    /* Avoid heap allocations inside an unhandled exception filter, and rotate crash.log so it never grows unbounded. */
    int bytes = WideCharToMultiByte(CP_UTF8, 0, line, -1, utf8, (int)sizeof(utf8), NULL, NULL);
    if (bytes > 1)
    {
        path_join(path, COUNTOF(path), store.data_directory, L"crash.log");
        path_join(previous, COUNTOF(previous), store.data_directory, L"crash.previous.log");
        file_append_rotated(path, previous, utf8, (size_t)(bytes - 1), 512u * 1024);
    }
    return EXCEPTION_EXECUTE_HANDLER;
}

static void CALLBACK show_requested(void *context, BOOLEAN timed_out)
{
    main_window_show();
}

int WINAPI wWinMain(HINSTANCE instance, HINSTANCE previous, PWSTR command_line, int show_command)
{
    int count = 0;
    wchar_t **arguments = CommandLineToArgvW(GetCommandLineW(), &count);
    if (!arguments) count = 0;

    /* Used by the uninstaller: remove the sign-in startup task, then quit without showing a window. */
    if (has_argument(count, arguments, L"--remove-startup", true))
    {
        wchar_t error[MSGN];
        startup_set(false, error, COUNTOF(error));
        if (arguments) LocalFree(arguments);
        return 0;
    }

    /* One updater per desktop session, including elevated and ordinary launches. */
    HANDLE mutex = CreateMutexW(NULL, TRUE, INSTANCE_MUTEX);
    if (!mutex) { if (arguments) LocalFree(arguments); return 0; }
    bool first = GetLastError() != ERROR_ALREADY_EXISTS;
    if (!first && has_argument(count, arguments, L"--elevated-handoff", false))
    {
        /* The copy that asked for administrator rights is closing; wait for it to let go. */
        DWORD waited = WaitForSingleObject(mutex, 15000);
        first = waited == WAIT_OBJECT_0 || waited == WAIT_ABANDONED;
    }
    if (!first)
    {
        HANDLE existing = OpenEventW(EVENT_MODIFY_STATE, FALSE, SHOW_EVENT);
        if (existing)
        {
            SetEvent(existing);
            CloseHandle(existing);
        }
        CloseHandle(mutex);
        if (arguments) LocalFree(arguments);
        return 0;
    }
    HANDLE show_event = CreateEventW(NULL, FALSE, FALSE, SHOW_EVENT), show_wait = NULL;
    bool start_in_tray = has_argument(count, arguments, L"--tray", true);
    if (arguments) LocalFree(arguments);

    store_init(&store, NULL);
    SetUnhandledExceptionFilter(record_crash);
    store_load(&store, &settings);
    /* Installation logs from earlier updates would otherwise pile up for good. */
    providers_prune_downloads(store.data_directory);
    self_update_prune(store.data_directory);
    providers_init(&providers, NULL, NULL);
    coordinator_init(&coordinator, &settings, &store, providers_interface(&providers));
    /* Each built-in check owns its requests and responses. */
    coordinator.parallel_checks = true;

    int exit_code = 1;
    if (main_window_create(instance, &settings, &store, &coordinator, start_in_tray, show_command))
    {
        if (show_event) RegisterWaitForSingleObject(&show_wait, show_event, show_requested, NULL, INFINITE, WT_EXECUTEDEFAULT);
        MSG message;
        while (GetMessageW(&message, NULL, 0, 0) > 0)
        {
            if (main_window_handle_message(&message)) continue;
            TranslateMessage(&message);
            DispatchMessageW(&message);
        }
        exit_code = (int)message.wParam;
    }
    if (show_wait) UnregisterWaitEx(show_wait, INVALID_HANDLE_VALUE);
    main_window_shutdown();
    if (show_event) CloseHandle(show_event);
    ReleaseMutex(mutex);
    CloseHandle(mutex);
    /* Inno Setup checks the instance mutex. Start only after it is released. */
    if (!self_update_launch())
    {
        ActivityEntry entry = { 0 };
        entry.time = dto_now();
        entry.is_error = true;
        str_copy(entry.application, COUNTOF(entry.application), L"Media Center Updater");
        str_copy(entry.message, COUNTOF(entry.message), L"Windows could not start the update. Reopen the updater and try again.");
        store_log(&store, &entry);
        exit_code = 1;
    }
    store_destroy(&store);
    return exit_code;
}
