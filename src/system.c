#define COBJMACROS
#include "system.h"
#include "xml.h"
#include <bcrypt.h>
#include <sddl.h>
#include <shellapi.h>
#include <softpub.h>
#include <tlhelp32.h>
#include <wincrypt.h>
#include <wintrust.h>
#include <wbemidl.h>

#ifndef NT_SUCCESS
#define NT_SUCCESS(status) (((NTSTATUS)(status)) >= 0)
#endif

#define TASK_NAMESPACE L"http://schemas.microsoft.com/windows/2004/02/mit/task"
/* CreateProcessWithTokenW calls Secondary Logon, which adjusts default DACL and session ID on the primary token. */
#define RESTART_TOKEN_ACCESS (TOKEN_QUERY | TOKEN_DUPLICATE | TOKEN_ASSIGN_PRIMARY | TOKEN_ADJUST_DEFAULT | TOKEN_ADJUST_SESSIONID)

/* ---- Processes ---- */

int proc_find(const wchar_t *name, DWORD *ids, int max_ids)
{
    int found = 0;
    size_t name_len = wcslen(name);
    HANDLE snapshot = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (snapshot == INVALID_HANDLE_VALUE) return 0;
    PROCESSENTRY32W entry;
    entry.dwSize = sizeof(entry);
    for (BOOL more = Process32FirstW(snapshot, &entry); more; more = Process32NextW(snapshot, &entry))
    {
        size_t exe_len = wcslen(entry.szExeFile);
        if (exe_len >= 4 && CompareStringOrdinal(entry.szExeFile + exe_len - 4, 4, L".exe", 4, TRUE) == CSTR_EQUAL)
            exe_len -= 4;
        if (exe_len != name_len || CompareStringOrdinal(entry.szExeFile, (int)exe_len, name, (int)name_len, TRUE) != CSTR_EQUAL)
            continue;
        if (found < max_ids) ids[found] = entry.th32ProcessID;
        found++;
    }
    CloseHandle(snapshot);
    return found;
}

bool proc_image_path(DWORD id, wchar_t *dst, size_t cap)
{
    wchar_t path[PATHN];
    DWORD size = PATHN;
    HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, id);
    if (!process) return false;
    bool ok = QueryFullProcessImageNameW(process, 0, path, &size) != 0;
    CloseHandle(process);
    if (ok) str_copy(dst, cap, path);
    return ok;
}

bool proc_command_line(DWORD id, wchar_t **out)
{
    typedef struct NtUnicodeString { USHORT length, maximum_length; PWSTR buffer; } NtUnicodeString;
    typedef LONG (NTAPI *NtQueryInformationProcessFn)(HANDLE, ULONG, PVOID, ULONG, PULONG);
    enum { PROCESS_COMMAND_LINE_INFO = 60 };
    *out = NULL;
    HMODULE ntdll = GetModuleHandleW(L"ntdll.dll");
    NtQueryInformationProcessFn query = ntdll ? (NtQueryInformationProcessFn)GetProcAddress(ntdll, "NtQueryInformationProcess") : NULL;
    if (!query) return false;
    HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, id);
    if (!process) return false;

    BYTE stack[2048];
    BYTE *buffer = stack;
    ULONG size = sizeof(stack), needed = 0;
    LONG status = query(process, PROCESS_COMMAND_LINE_INFO, buffer, size, &needed);
    if (!NT_SUCCESS(status) && needed > size && needed <= 1024 * 1024)
    {
        buffer = xmalloc(needed);
        size = needed;
        status = query(process, PROCESS_COMMAND_LINE_INFO, buffer, size, &needed);
    }
    CloseHandle(process);

    bool ok = false;
    if (NT_SUCCESS(status))
    {
        const NtUnicodeString *value = (const NtUnicodeString *)buffer;
        if (value->buffer && value->length > 0)
        {
            size_t chars = value->length / sizeof(wchar_t);
            wchar_t *copy = xmalloc((chars + 1) * sizeof(wchar_t));
            memcpy(copy, value->buffer, chars * sizeof(wchar_t));
            copy[chars] = 0;
            *out = copy;
            ok = true;
        }
    }
    if (buffer != stack) free(buffer);
    return ok;
}

/* The fallback asks local WMI for just this app's Unicode command line.
   Avoid starting a shell and converting its console output to JSON. */
bool proc_wmi_command_line(DWORD id, wchar_t **out)
{
    *out = NULL;
    HRESULT initialized = CoInitializeEx(NULL, COINIT_MULTITHREADED);
    if (FAILED(initialized) && initialized != RPC_E_CHANGED_MODE) return false;

    IWbemLocator *locator = NULL;
    IWbemServices *services = NULL;
    IWbemCallResult *call = NULL;
    IWbemClassObject *process = NULL;
    VARIANT value;
    VariantInit(&value);
    wchar_t path[64];
    str_fmt(path, COUNTOF(path), L"Win32_Process.Handle=\"%lu\"", id);
    BSTR space = SysAllocString(L"ROOT\\CIMV2"), object = SysAllocString(path);
    if (!space || !object || FAILED(CoCreateInstance(&CLSID_WbemLocator, NULL, CLSCTX_INPROC_SERVER,
            &IID_IWbemLocator, (void **)&locator))) goto done;
    if (FAILED(IWbemLocator_ConnectServer(locator, space, NULL, NULL, NULL, WBEM_FLAG_CONNECT_USE_MAX_WAIT,
            NULL, NULL, &services))) goto done;
    if (FAILED(CoSetProxyBlanket((IUnknown *)services, RPC_C_AUTHN_WINNT, RPC_C_AUTHZ_NONE, NULL,
            RPC_C_AUTHN_LEVEL_CALL, RPC_C_IMP_LEVEL_IMPERSONATE, NULL, EOAC_NONE))) goto done;
    if (FAILED(IWbemServices_GetObject(services, object, WBEM_FLAG_RETURN_IMMEDIATELY, NULL, NULL, &call)) ||
        !call || IWbemCallResult_GetResultObject(call, 20000, &process) != S_OK || !process) goto done;
    if (SUCCEEDED(IWbemClassObject_Get(process, L"CommandLine", 0, &value, NULL, NULL)) &&
        V_VT(&value) == VT_BSTR && V_BSTR(&value) && *V_BSTR(&value))
        *out = xwcsdup(V_BSTR(&value));

done:
    VariantClear(&value);
    if (process) IWbemClassObject_Release(process);
    if (call) IWbemCallResult_Release(call);
    if (services) IWbemServices_Release(services);
    if (locator) IWbemLocator_Release(locator);
    SysFreeString(space);
    SysFreeString(object);
    if (SUCCEEDED(initialized)) CoUninitialize();
    return *out != NULL;
}

static TOKEN_USER *token_user_from_token(HANDLE token)
{
    DWORD size = 0;
    GetTokenInformation(token, TokenUser, NULL, 0, &size);
    TOKEN_USER *user = size ? xalloc(size) : NULL;
    if (user && !GetTokenInformation(token, TokenUser, user, size, &size))
    {
        free(user);
        user = NULL;
    }
    return user;
}

static TOKEN_USER *token_user(HANDLE process)
{
    HANDLE token;
    if (!OpenProcessToken(process, TOKEN_QUERY, &token)) return NULL;
    TOKEN_USER *user = token_user_from_token(token);
    CloseHandle(token);
    return user;
}

static bool token_same_user(HANDLE token)
{
    TOKEN_USER *target = token ? token_user_from_token(token) : NULL;
    TOKEN_USER *current = token_user(GetCurrentProcess());
    bool same = target && current && EqualSid(target->User.Sid, current->User.Sid);
    free(target);
    free(current);
    return same;
}

static bool standard_token(HANDLE token)
{
    TOKEN_ELEVATION elevation;
    DWORD size;
    return token && GetTokenInformation(token, TokenElevation, &elevation, sizeof(elevation), &size) &&
        !elevation.TokenIsElevated;
}

static bool self_is_standard_token(void)
{
    HANDLE token = NULL;
    if (!OpenProcessToken(GetCurrentProcess(), TOKEN_QUERY, &token)) return false;
    bool standard = standard_token(token);
    CloseHandle(token);
    return standard;
}

static HANDLE duplicate_standard_token(HANDLE source, DWORD *last_error)
{
    HANDLE restart = NULL;
    if (!standard_token(source)) return NULL;
    if (!DuplicateTokenEx(source, RESTART_TOKEN_ACCESS, NULL, SecurityImpersonation, TokenPrimary, &restart))
    {
        if (last_error) *last_error = GetLastError();
        return NULL;
    }
    if (!standard_token(restart))
    {
        CloseHandle(restart);
        return NULL;
    }
    return restart;
}

static HANDLE session_shell_restart_token(DWORD current_session, PSID current_user, DWORD *last_error)
{
    DWORD ids[16];
    int count = proc_find(L"explorer", ids, COUNTOF(ids));
    for (int i = 0; i < count && i < (int)COUNTOF(ids); i++)
    {
        DWORD session;
        if (!ProcessIdToSessionId(ids[i], &session) || session != current_session) continue;
        HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, ids[i]);
        if (!process) continue;
        TOKEN_USER *owner = token_user(process);
        bool same = owner && EqualSid(owner->User.Sid, current_user);
        free(owner);
        HANDLE original = NULL, restart = NULL;
        if (same && OpenProcessToken(process, TOKEN_QUERY | TOKEN_DUPLICATE, &original))
        {
            restart = duplicate_standard_token(original, last_error);
            CloseHandle(original);
        }
        CloseHandle(process);
        if (restart) return restart;
    }
    return NULL;
}

HANDLE proc_restart_token(DWORD id)
{
    DWORD session, current_session, error = 0;
    SetLastError(0);
    if (!id || !ProcessIdToSessionId(id, &session) || !ProcessIdToSessionId(GetCurrentProcessId(), &current_session) ||
        session != current_session)
    {
        SetLastError(0);
        return NULL;
    }
    HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, id);
    if (!process) return NULL;
    TOKEN_USER *owner = token_user(process), *current = token_user(GetCurrentProcess());
    bool same = owner && current && EqualSid(owner->User.Sid, current->User.Sid);
    HANDLE original = NULL, restart = NULL;
    if (same)
    {
        if (OpenProcessToken(process, TOKEN_QUERY | TOKEN_DUPLICATE, &original))
        {
            restart = duplicate_standard_token(original, &error);
            if (!restart && !standard_token(original))
            {
                /* An elevated app's linked token often has identification level only without SeTcbPrivilege.
                   Try it first, then fall back to the signed-in user's desktop shell in this same session.
                   Never fall back to the updater's elevated token. */
                TOKEN_LINKED_TOKEN linked = { 0 };
                DWORD size;
                if (GetTokenInformation(original, TokenLinkedToken, &linked, sizeof(linked), &size) && linked.LinkedToken)
                {
                    restart = duplicate_standard_token(linked.LinkedToken, &error);
                    CloseHandle(linked.LinkedToken);
                }
                if (!restart) restart = session_shell_restart_token(current_session, current->User.Sid, &error);
            }
            CloseHandle(original);
        }
        else error = GetLastError();
    }
    free(owner);
    free(current);
    CloseHandle(process);
    if (!restart) SetLastError(same ? error : 0);
    return restart;
}

void proc_append_argument(StrBuf *command_line, const wchar_t *argument)
{
    if (command_line->len) sb_append_ch(command_line, L' ');
    if (*argument && !wcspbrk(argument, L" \t\n\v\""))
    {
        sb_append(command_line, argument);
        return;
    }
    sb_append_ch(command_line, L'"');
    for (const wchar_t *p = argument;; p++)
    {
        size_t backslashes = 0;
        while (*p == L'\\') { p++; backslashes++; }
        if (!*p)
        {
            /* Backslashes before the closing quote are doubled so the quote still closes. */
            for (size_t i = 0; i < backslashes * 2; i++) sb_append_ch(command_line, L'\\');
            break;
        }
        if (*p == L'"') backslashes = backslashes * 2 + 1;
        for (size_t i = 0; i < backslashes; i++) sb_append_ch(command_line, L'\\');
        sb_append_ch(command_line, *p);
    }
    sb_append_ch(command_line, L'"');
}

wchar_t **proc_split_command_line(const wchar_t *command_line, int *count)
{
    return CommandLineToArgvW(command_line, count);
}

static void build_command_line(StrBuf *command_line, const wchar_t *program, const wchar_t *const *arguments, int count)
{
    sb_init(command_line);
    proc_append_argument(command_line, program);
    for (int i = 0; i < count; i++) proc_append_argument(command_line, arguments[i]);
}

static void drain_pipe(HANDLE pipe, ProcResult *result, size_t *capacity)
{
    enum { MAX_CAPTURE = 16 * 1024 * 1024 };
    char discard[4096];
    for (;;)
    {
        DWORD available = 0, read = 0;
        if (!PeekNamedPipe(pipe, NULL, 0, NULL, &available, NULL) || !available) return;
        if (result->output_length >= MAX_CAPTURE)
        {
            /* Keep draining the pipe so the child never blocks on a full buffer, without growing memory forever. */
            DWORD chunk = available > sizeof(discard) ? sizeof(discard) : available;
            if (!ReadFile(pipe, discard, chunk, &read, NULL) || !read) return;
            continue;
        }
        DWORD take = available;
        if (take > MAX_CAPTURE - result->output_length) take = (DWORD)(MAX_CAPTURE - result->output_length);
        if (result->output_length + take + 1 > *capacity)
        {
            *capacity = (result->output_length + take + 1) * 2;
            result->output = xrealloc(result->output, *capacity);
        }
        if (!ReadFile(pipe, result->output + result->output_length, take, &read, NULL) || !read) return;
        result->output_length += read;
        result->output[result->output_length] = 0;
    }
}

ProcStatus proc_run(const wchar_t *program, const wchar_t *const *arguments, int count, DWORD timeout_ms,
    bool capture, bool kill_on_timeout, ProcResult *result)
{
    memset(result, 0, sizeof(*result));
    StrBuf command_line;
    build_command_line(&command_line, program, arguments, count);

    SECURITY_ATTRIBUTES inherit = { sizeof(inherit), NULL, TRUE };
    HANDLE read_pipe = NULL, write_pipe = NULL, nul = INVALID_HANDLE_VALUE;
    STARTUPINFOW startup = { sizeof(startup) };
    PROCESS_INFORMATION process = { 0 };
    if (capture)
    {
        if (!CreatePipe(&read_pipe, &write_pipe, &inherit, 0)) { sb_free(&command_line); return PROC_START_FAILED; }
        SetHandleInformation(read_pipe, HANDLE_FLAG_INHERIT, 0);
        nul = CreateFileW(L"NUL", GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE, &inherit, OPEN_EXISTING, 0, NULL);
        startup.dwFlags = STARTF_USESTDHANDLES;
        startup.hStdInput = nul;
        startup.hStdOutput = write_pipe;
        startup.hStdError = write_pipe;
    }
    BOOL started = CreateProcessW(program, command_line.p, NULL, NULL, capture, CREATE_NO_WINDOW, NULL, NULL, &startup, &process);
    sb_free(&command_line);
    if (write_pipe) CloseHandle(write_pipe);
    if (nul != INVALID_HANDLE_VALUE) CloseHandle(nul);
    if (!started)
    {
        if (read_pipe) CloseHandle(read_pipe);
        return PROC_START_FAILED;
    }
    CloseHandle(process.hThread);

    ProcStatus status = PROC_OK;
    if (!capture)
    {
        if (WaitForSingleObject(process.hProcess, timeout_ms) != WAIT_OBJECT_0)
        {
            if (kill_on_timeout) TerminateProcess(process.hProcess, 1);
            status = PROC_TIMED_OUT;
        }
    }
    else
    {
        size_t capacity = 0;
        ULONGLONG started_at = GetTickCount64();
        for (;;)
        {
            drain_pipe(read_pipe, result, &capacity);
            ULONGLONG elapsed = GetTickCount64() - started_at;
            DWORD wait = elapsed >= timeout_ms ? 0 : (timeout_ms - elapsed < 50 ? (DWORD)(timeout_ms - elapsed) : 50);
            if (WaitForSingleObject(process.hProcess, wait) == WAIT_OBJECT_0)
            {
                drain_pipe(read_pipe, result, &capacity);
                break;
            }
            if (GetTickCount64() - started_at >= timeout_ms)
            {
                if (kill_on_timeout) TerminateProcess(process.hProcess, 1);
                status = PROC_TIMED_OUT;
                break;
            }
        }
    }
    if (status == PROC_OK) GetExitCodeProcess(process.hProcess, &result->exit_code);
    CloseHandle(process.hProcess);
    if (read_pipe) CloseHandle(read_pipe);
    if (capture && !result->output) result->output = xalloc(1);
    return status;
}

static void enable_privilege(const wchar_t *name)
{
    HANDLE token;
    TOKEN_PRIVILEGES priv;
    if (!OpenProcessToken(GetCurrentProcess(), TOKEN_ADJUST_PRIVILEGES | TOKEN_QUERY, &token)) return;
    if (LookupPrivilegeValueW(NULL, name, &priv.Privileges[0].Luid))
    {
        priv.PrivilegeCount = 1;
        priv.Privileges[0].Attributes = SE_PRIVILEGE_ENABLED;
        AdjustTokenPrivileges(token, FALSE, &priv, sizeof(priv), NULL, NULL);
    }
    CloseHandle(token);
}

static void append_xml_element(StrBuf *xml, const wchar_t *name, const wchar_t *text)
{
    sb_appendf(xml, L"<%s>", name);
    xml_escape(xml, text);
    sb_appendf(xml, L"</%s>", name);
}

bool proc_restart_task_xml(StrBuf *xml, const wchar_t *sid, const wchar_t *program,
    const wchar_t *const *arguments, int count, const wchar_t *directory)
{
    if (!sid || !*sid || !program || !*program || str_has_control(sid) || str_has_control(program)) return false;
    if (directory && *directory && str_has_control(directory)) return false;
    StrBuf joined;
    sb_init(&joined);
    for (int i = 0; i < count; i++)
    {
        if (!arguments || !arguments[i] || str_has_control(arguments[i]))
        {
            sb_free(&joined);
            return false;
        }
        proc_append_argument(&joined, arguments[i]);
    }
    sb_append(xml, L"<?xml version=\"1.0\" encoding=\"UTF-16\"?><Task version=\"1.2\" xmlns=\"" TASK_NAMESPACE L"\">"
        L"<RegistrationInfo><Description>Restart an updated application with standard permissions.</Description></RegistrationInfo>"
        L"<Principals><Principal id=\"Author\">");
    append_xml_element(xml, L"UserId", sid);
    sb_append(xml, L"<LogonType>InteractiveToken</LogonType><RunLevel>LeastPrivilege</RunLevel></Principal></Principals>"
        L"<Settings><MultipleInstancesPolicy>Parallel</MultipleInstancesPolicy><DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries>"
        L"<StopIfGoingOnBatteries>false</StopIfGoingOnBatteries><AllowHardTerminate>false</AllowHardTerminate>"
        L"<StartWhenAvailable>false</StartWhenAvailable><ExecutionTimeLimit>PT0S</ExecutionTimeLimit><Enabled>true</Enabled></Settings>"
        L"<Actions Context=\"Author\"><Exec>");
    append_xml_element(xml, L"Command", program);
    if (joined.len) append_xml_element(xml, L"Arguments", joined.p);
    if (directory && *directory) append_xml_element(xml, L"WorkingDirectory", directory);
    sb_append(xml, L"</Exec></Actions></Task>");
    sb_free(&joined);
    return true;
}

static bool restart_via_task(const wchar_t *program, const wchar_t *const *arguments, int count,
    const wchar_t *directory, wchar_t *detail, size_t detail_cap)
{
    wchar_t sid[200], guid[40], task_name[128], folder[MAX_PATH], temporary[MAX_PATH] = L"";
    wchar_t system[PATHN], schtasks[PATHN];
    if (!current_user_sid(sid, COUNTOF(sid)))
    {
        str_copy(detail, detail_cap, L"user SID unavailable");
        return false;
    }
    StrBuf xml;
    sb_init(&xml);
    bool built = proc_restart_task_xml(&xml, sid, program, arguments, count, directory);
    if (!built)
    {
        sb_free(&xml);
        str_copy(detail, detail_cap, L"task XML invalid");
        return false;
    }
    /* schtasks.exe requires UTF-16LE with a byte order mark. */
    size_t bytes = (xml.len + 1) * sizeof(wchar_t);
    wchar_t *content = xalloc(bytes);
    content[0] = 0xFEFF;
    memcpy(content + 1, xml.p, xml.len * sizeof(wchar_t));
    sb_free(&xml);
    bool written = GetTempPathW(MAX_PATH, folder) && GetTempFileNameW(folder, L"mcu", 0, temporary) &&
        file_write_all(temporary, content, bytes);
    free(content);
    if (!written)
    {
        if (temporary[0]) DeleteFileW(temporary);
        str_copy(detail, detail_cap, L"temp XML write failed");
        return false;
    }

    new_guid_text(guid, COUNTOF(guid));
    str_fmt(task_name, COUNTOF(task_name), L"Media Center Updater Restart %s", guid);
    folder_system(system, COUNTOF(system));
    path_join(schtasks, COUNTOF(schtasks), system, L"schtasks.exe");

    ProcResult result;
    const wchar_t *create_args[] = { L"/Create", L"/TN", task_name, L"/XML", temporary, L"/F" };
    ProcStatus status = proc_run(schtasks, create_args, COUNTOF(create_args), 15000, false, true, &result);
    DeleteFileW(temporary);
    if (status != PROC_OK || result.exit_code != 0)
    {
        if (status == PROC_TIMED_OUT) str_copy(detail, detail_cap, L"task create timed out");
        else if (status != PROC_OK) str_copy(detail, detail_cap, L"schtasks could not start");
        else str_fmt(detail, detail_cap, L"task create exit %lu", result.exit_code);
        return false;
    }

    const wchar_t *run_args[] = { L"/Run", L"/TN", task_name };
    status = proc_run(schtasks, run_args, COUNTOF(run_args), 15000, false, true, &result);
    bool ok = status == PROC_OK && result.exit_code == 0;
    if (ok)
    {
        /* Let Task Scheduler finish launching the action before removing the one-shot registration. */
        Sleep(500);
    }
    else if (status == PROC_TIMED_OUT) str_copy(detail, detail_cap, L"task run timed out");
    else if (status != PROC_OK) str_copy(detail, detail_cap, L"task run could not start");
    else str_fmt(detail, detail_cap, L"task run exit %lu", result.exit_code);

    const wchar_t *delete_args[] = { L"/Delete", L"/TN", task_name, L"/F" };
    proc_run(schtasks, delete_args, COUNTOF(delete_args), 15000, false, true, &result);
    return ok;
}

bool proc_restart(HANDLE token, const wchar_t *program, const wchar_t *const *arguments, int count,
    const wchar_t *directory, wchar_t *detail, size_t detail_cap)
{
    if (detail && detail_cap) detail[0] = 0;
    if (!program || !*program)
    {
        if (detail && detail_cap) str_copy(detail, detail_cap, L"missing executable path");
        return false;
    }
    if (!standard_token(token))
    {
        if (detail && detail_cap) str_copy(detail, detail_cap, L"no standard user token");
        return false;
    }
    if (!token_same_user(token))
    {
        if (detail && detail_cap) str_copy(detail, detail_cap, L"token belongs to a different user");
        return false;
    }
    if (!file_exists(program))
    {
        if (detail && detail_cap) str_copy(detail, detail_cap, L"executable not found");
        return false;
    }

    StrBuf command_line;
    build_command_line(&command_line, program, arguments, count);
    STARTUPINFOW startup = { sizeof(startup) };
    PROCESS_INFORMATION process = { 0 };

    if (!is_administrator() && self_is_standard_token())
    {
        BOOL started = CreateProcessW(program, command_line.p, NULL, NULL, FALSE, CREATE_NO_WINDOW,
            NULL, directory, &startup, &process);
        DWORD error = started ? 0 : GetLastError();
        sb_free(&command_line);
        if (!started)
        {
            if (detail && detail_cap) str_fmt(detail, detail_cap, L"error %lu", error);
            return false;
        }
        CloseHandle(process.hThread);
        CloseHandle(process.hProcess);
        return true;
    }

    enable_privilege(SE_IMPERSONATE_NAME);
    BOOL started = CreateProcessWithTokenW(token, 0, program, command_line.p, CREATE_NO_WINDOW,
        NULL, directory, &startup, &process);
    DWORD token_error = started ? 0 : GetLastError();
    sb_free(&command_line);
    if (started)
    {
        CloseHandle(process.hThread);
        CloseHandle(process.hProcess);
        return true;
    }

    /* Fall back to a one-shot LeastPrivilege interactive task if Secondary Logon is unavailable. */
    wchar_t task_detail[128] = L"";
    if (restart_via_task(program, arguments, count, directory, task_detail, COUNTOF(task_detail)))
        return true;

    if (detail && detail_cap)
        str_fmt(detail, detail_cap, L"token launch error %lu; %s", token_error,
            task_detail[0] ? task_detail : L"task fallback failed");
    return false;
}

HANDLE installer_lock(const wchar_t *name)
{
    /* The object's lifetime, not thread ownership, is the lock. Only the first creator can proceed. */
    HANDLE lock = CreateMutexW(NULL, FALSE, name);
    if (lock && GetLastError() == ERROR_ALREADY_EXISTS)
    {
        CloseHandle(lock);
        return NULL;
    }
    return lock;
}

ProcStatus proc_install(HANDLE lock, const wchar_t *program, const wchar_t *const *arguments, int count,
    const wchar_t *directory, DWORD timeout_ms, DWORD *exit_code)
{
    /* Give setup only its own copy of the lock. Its last handle closes automatically when setup exits. */
    HANDLE child_lock = NULL, self = GetCurrentProcess();
    if (!lock || (timeout_ms && !exit_code) || !DuplicateHandle(self, lock, self, &child_lock, SYNCHRONIZE, TRUE, 0))
        return PROC_START_FAILED;
    STARTUPINFOEXW startup = { 0 };
    startup.StartupInfo.cb = sizeof(startup);
    PROCESS_INFORMATION process = { 0 };
    SIZE_T bytes = 0;
    InitializeProcThreadAttributeList(NULL, 1, 0, &bytes);
    startup.lpAttributeList = xmalloc(bytes);
    BOOL started = FALSE;
    if (InitializeProcThreadAttributeList(startup.lpAttributeList, 1, 0, &bytes))
    {
        if (UpdateProcThreadAttribute(startup.lpAttributeList, 0, PROC_THREAD_ATTRIBUTE_HANDLE_LIST,
                &child_lock, sizeof(child_lock), NULL, NULL))
        {
            StrBuf command;
            build_command_line(&command, program, arguments, count);
            started = CreateProcessW(program, command.p, NULL, NULL, TRUE, CREATE_NO_WINDOW | EXTENDED_STARTUPINFO_PRESENT,
                NULL, directory, &startup.StartupInfo, &process);
            sb_free(&command);
        }
        DeleteProcThreadAttributeList(startup.lpAttributeList);
    }
    free(startup.lpAttributeList);
    CloseHandle(child_lock);
    if (!started) return PROC_START_FAILED;
    CloseHandle(process.hThread);
    ProcStatus status = PROC_OK;
    if (timeout_ms && (WaitForSingleObject(process.hProcess, timeout_ms) != WAIT_OBJECT_0 ||
        !GetExitCodeProcess(process.hProcess, exit_code))) status = PROC_TIMED_OUT;
    CloseHandle(process.hProcess);
    return status;
}

bool is_administrator(void)
{
    BYTE sid[SECURITY_MAX_SID_SIZE];
    DWORD size = sizeof(sid);
    BOOL member = FALSE;
    return CreateWellKnownSid(WinBuiltinAdministratorsSid, NULL, sid, &size) &&
        CheckTokenMembership(NULL, sid, &member) && member;
}

bool current_user_sid(wchar_t *dst, size_t cap)
{
    TOKEN_USER *user = token_user(GetCurrentProcess());
    wchar_t *text = NULL;
    bool ok = user && ConvertSidToStringSidW(user->User.Sid, &text);
    if (ok)
    {
        str_copy(dst, cap, text);
        LocalFree(text);
    }
    free(user);
    return ok;
}

/* ---- Services ---- */

static SC_HANDLE open_service(const wchar_t *name, DWORD access, SC_HANDLE *manager)
{
    *manager = name && *name ? OpenSCManagerW(NULL, NULL, SC_MANAGER_CONNECT) : NULL;
    if (!*manager) return NULL;
    SC_HANDLE service = OpenServiceW(*manager, name, access);
    if (!service)
    {
        DWORD error = GetLastError();
        CloseServiceHandle(*manager);
        *manager = NULL;
        SetLastError(error);
    }
    return service;
}

DWORD service_state(const wchar_t *name)
{
    SC_HANDLE manager, service = open_service(name, SERVICE_QUERY_STATUS, &manager);
    if (!service) return 0;
    SERVICE_STATUS status;
    DWORD state = QueryServiceStatus(service, &status) ? status.dwCurrentState : 0;
    CloseServiceHandle(service);
    CloseServiceHandle(manager);
    return state;
}

bool service_wait_state(const wchar_t *name, DWORD desired_state, DWORD timeout_ms, DWORD poll_ms)
{
    SC_HANDLE manager, service = open_service(name, SERVICE_QUERY_STATUS, &manager);
    if (!service) return false;
    ULONGLONG started = GetTickCount64();
    bool reached = false;
    for (;;)
    {
        SERVICE_STATUS status;
        if (!QueryServiceStatus(service, &status)) break;
        if (status.dwCurrentState == desired_state) { reached = true; break; }
        ULONGLONG elapsed = GetTickCount64() - started;
        if (elapsed >= timeout_ms) break;
        DWORD remaining = (DWORD)(timeout_ms - elapsed);
        Sleep(remaining < poll_ms ? remaining : poll_ms);
    }
    CloseServiceHandle(service);
    CloseServiceHandle(manager);
    return reached;
}

DWORD service_stop(const wchar_t *name)
{
    SC_HANDLE manager, service = open_service(name, SERVICE_STOP, &manager);
    if (!service) return GetLastError() ? GetLastError() : ERROR_SERVICE_DOES_NOT_EXIST;
    SERVICE_STATUS status;
    DWORD error = ControlService(service, SERVICE_CONTROL_STOP, &status) ? 0 : GetLastError();
    CloseServiceHandle(service);
    CloseServiceHandle(manager);
    return error == ERROR_SERVICE_NOT_ACTIVE ? 0 : error;
}

DWORD service_start(const wchar_t *name)
{
    SC_HANDLE manager, service = open_service(name, SERVICE_START, &manager);
    if (!service) return GetLastError() ? GetLastError() : ERROR_SERVICE_DOES_NOT_EXIST;
    DWORD error = StartServiceW(service, 0, NULL) ? 0 : GetLastError();
    CloseServiceHandle(service);
    CloseServiceHandle(manager);
    return error == ERROR_SERVICE_ALREADY_RUNNING ? 0 : error;
}

bool service_ensure_running(const wchar_t *name)
{
    DWORD state = service_state(name);
    if (state == SERVICE_RUNNING) return true;
    if (state == SERVICE_STOP_PENDING && !service_wait_state(name, SERVICE_STOPPED, 30000, 500)) return false;
    if (state != SERVICE_START_PENDING && service_start(name) != 0) return false;
    return service_wait_state(name, SERVICE_RUNNING, 30000, 500);
}

/* ---- Registry ---- */

bool reg_read_string(HKEY root, const wchar_t *key, REGSAM view, const wchar_t *value, wchar_t *dst, size_t cap)
{
    HKEY handle;
    if (cap) dst[0] = 0;
    if (RegOpenKeyExW(root, key, 0, KEY_QUERY_VALUE | view, &handle) != ERROR_SUCCESS) return false;
    wchar_t stack[1024];
    DWORD size = sizeof(stack);
    LONG status = RegGetValueW(handle, NULL, value, RRF_RT_REG_SZ | RRF_RT_REG_EXPAND_SZ, NULL, stack, &size);
    bool ok = false;
    if (status == ERROR_SUCCESS)
    {
        str_copy(dst, cap, stack);
        ok = true;
    }
    else if (status == ERROR_MORE_DATA && size <= 1024 * 1024)
    {
        wchar_t *buffer = xmalloc(size + sizeof(wchar_t));
        status = RegGetValueW(handle, NULL, value, RRF_RT_REG_SZ | RRF_RT_REG_EXPAND_SZ, NULL, buffer, &size);
        if (status == ERROR_SUCCESS)
        {
            buffer[size / sizeof(wchar_t)] = 0;
            str_copy(dst, cap, buffer);
            ok = true;
        }
        free(buffer);
    }
    RegCloseKey(handle);
    return ok;
}

bool reg_key_exists(HKEY root, const wchar_t *key, REGSAM view)
{
    HKEY handle;
    if (RegOpenKeyExW(root, key, 0, KEY_QUERY_VALUE | view, &handle) != ERROR_SUCCESS) return false;
    RegCloseKey(handle);
    return true;
}

/* ---- Files ---- */

bool file_hash(const wchar_t *path, HashKind kind, wchar_t *hex, size_t cap)
{
    BCRYPT_ALG_HANDLE algorithm = NULL;
    BCRYPT_HASH_HANDLE hash = NULL;
    BYTE digest[32];
    DWORD digest_size = kind == HASH_SHA1 ? 20 : 32;
    bool ok = false;
    HANDLE file = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, FILE_FLAG_SEQUENTIAL_SCAN, NULL);
    if (file == INVALID_HANDLE_VALUE) return false;
    BYTE *buffer = xmalloc(1 << 16);
    if (NT_SUCCESS(BCryptOpenAlgorithmProvider(&algorithm, kind == HASH_SHA1 ? BCRYPT_SHA1_ALGORITHM : BCRYPT_SHA256_ALGORITHM, NULL, 0)) &&
        NT_SUCCESS(BCryptCreateHash(algorithm, &hash, NULL, 0, NULL, 0, 0)))
    {
        ok = true;
        for (;;)
        {
            DWORD read = 0;
            if (!ReadFile(file, buffer, 1 << 16, &read, NULL)) { ok = false; break; }
            if (!read) break;
            if (!NT_SUCCESS(BCryptHashData(hash, buffer, read, 0))) { ok = false; break; }
        }
        ok = ok && NT_SUCCESS(BCryptFinishHash(hash, digest, digest_size, 0));
    }
    if (hash) BCryptDestroyHash(hash);
    if (algorithm) BCryptCloseAlgorithmProvider(algorithm, 0);
    CloseHandle(file);
    free(buffer);
    if (!ok || cap < digest_size * 2 + 1) return false;
    static const wchar_t hex_upper[] = L"0123456789ABCDEF";
    for (DWORD i = 0; i < digest_size; i++)
    {
        hex[i * 2] = hex_upper[digest[i] >> 4];
        hex[i * 2 + 1] = hex_upper[digest[i] & 15];
    }
    hex[digest_size * 2] = 0;
    return true;
}

bool file_signature_trusted(const wchar_t *path, wchar_t *signer, size_t cap)
{
    WINTRUST_FILE_INFO file = { sizeof(file), path, NULL, NULL };
    WINTRUST_DATA data;
    GUID action = WINTRUST_ACTION_GENERIC_VERIFY_V2;
    memset(&data, 0, sizeof(data));
    data.cbStruct = sizeof(data);
    data.dwUIChoice = WTD_UI_NONE;
    data.fdwRevocationChecks = WTD_REVOKE_WHOLECHAIN;
    data.dwUnionChoice = WTD_CHOICE_FILE;
    data.pFile = &file;
    data.dwStateAction = WTD_STATEACTION_VERIFY;
    if (cap) signer[0] = 0;
    bool trusted = WinVerifyTrust((HWND)INVALID_HANDLE_VALUE, &action, &data) == ERROR_SUCCESS;
    if (trusted)
    {
        /* Read the name from the same certificate Windows just verified. */
        CRYPT_PROVIDER_DATA *provider = WTHelperProvDataFromStateData(data.hWVTStateData);
        CRYPT_PROVIDER_SGNR *chain = provider ? WTHelperGetProvSignerFromChain(provider, 0, FALSE, 0) : NULL;
        CRYPT_PROVIDER_CERT *certificate = chain ? WTHelperGetProvCertFromChain(chain, 0) : NULL;
        if (certificate && certificate->pCert)
            CertGetNameStringW(certificate->pCert, CERT_NAME_SIMPLE_DISPLAY_TYPE, 0, NULL, signer, (DWORD)cap);
    }
    data.dwStateAction = WTD_STATEACTION_CLOSE;
    WinVerifyTrust((HWND)INVALID_HANDLE_VALUE, &action, &data);
    return trusted;
}

int file_is_64bit_program(const wchar_t *path)
{
    BYTE header[64], pe[6];
    DWORD read = 0;
    int result = -1;
    HANDLE file = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_DELETE, NULL, OPEN_EXISTING, 0, NULL);
    if (file == INVALID_HANDLE_VALUE) return -1;
    if (ReadFile(file, header, sizeof(header), &read, NULL) && read == sizeof(header) && header[0] == 'M' && header[1] == 'Z')
    {
        LARGE_INTEGER offset;
        offset.QuadPart = (LONG)(header[0x3C] | (header[0x3D] << 8) | (header[0x3E] << 16) | ((DWORD)header[0x3F] << 24));
        if (offset.QuadPart >= 0 && SetFilePointerEx(file, offset, NULL, FILE_BEGIN) &&
            ReadFile(file, pe, sizeof(pe), &read, NULL) && read == sizeof(pe) &&
            pe[0] == 'P' && pe[1] == 'E' && pe[2] == 0 && pe[3] == 0)
            result = (pe[4] | (pe[5] << 8)) == 0x8664 ? 1 : 0;
    }
    CloseHandle(file);
    return result;
}

void new_guid_text(wchar_t *dst, size_t cap)
{
    BYTE bytes[16];
    if (!NT_SUCCESS(BCryptGenRandom(NULL, bytes, sizeof(bytes), BCRYPT_USE_SYSTEM_PREFERRED_RNG)))
    {
        /* Uniqueness is all that is needed here, so the clock is an acceptable fallback. */
        LARGE_INTEGER counter;
        QueryPerformanceCounter(&counter);
        memset(bytes, 0, sizeof(bytes));
        memcpy(bytes, &counter, sizeof(counter));
        bytes[8] = (BYTE)GetCurrentProcessId();
        bytes[9] = (BYTE)GetCurrentThreadId();
    }
    static const wchar_t hex_lower[] = L"0123456789abcdef";
    size_t out = 0;
    for (int i = 0; i < 16 && out + 3 <= cap; i++)
    {
        dst[out++] = hex_lower[bytes[i] >> 4];
        dst[out++] = hex_lower[bytes[i] & 15];
    }
    if (cap) dst[out] = 0;
}

void win_error_text(DWORD code, wchar_t *dst, size_t cap)
{
    wchar_t text[512] = L"";
    FormatMessageW(FORMAT_MESSAGE_FROM_SYSTEM | FORMAT_MESSAGE_IGNORE_INSERTS, NULL, code, 0, text, COUNTOF(text), NULL);
    str_trim(text);
    str_copy(dst, cap, text);
}
