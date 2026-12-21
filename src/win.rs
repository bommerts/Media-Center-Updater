//! Windows declarations shared by multiple modules, and the small helpers
//! that are macros in the Windows SDK.
use crate::{w, AtomicI32, Ordering};

pub(crate) use windows_sys::Win32::Foundation::{
    CloseHandle, DuplicateHandle, FreeLibrary, GetLastError, LocalFree, SetHandleInformation, SetLastError,
    SysAllocString, SysFreeString, ERROR_ALREADY_EXISTS, ERROR_FILE_EXISTS, ERROR_FILE_NOT_FOUND, ERROR_MORE_DATA,
    ERROR_NO_MORE_FILES, ERROR_NO_MORE_ITEMS, ERROR_PATH_NOT_FOUND, ERROR_SERVICE_ALREADY_RUNNING,
    ERROR_SERVICE_DOES_NOT_EXIST, ERROR_SERVICE_NOT_ACTIVE, ERROR_SUCCESS, FALSE, FARPROC, FILETIME, GENERIC_READ,
    GENERIC_WRITE, HANDLE_FLAG_INHERIT, INVALID_HANDLE_VALUE, MAX_PATH, POINT, RECT, RPC_E_CHANGED_MODE, SIZE,
    SYSTEMTIME, TRUE, WAIT_ABANDONED, WAIT_OBJECT_0,
};
pub(crate) use windows_sys::Win32::Globalization::{
    CompareStringOrdinal, GetDateFormatEx, GetLocaleInfoEx, GetOEMCP, GetTimeFormatEx, MultiByteToWideChar,
    WideCharToMultiByte, CP_UTF8, CSTR_EQUAL, LOCALE_IFIRSTDAYOFWEEK, LOCALE_RETURN_NUMBER, LOCALE_SABBREVDAYNAME1,
    MB_ERR_INVALID_CHARS,
};
pub(crate) use windows_sys::Win32::Graphics::Dwm::DwmSetWindowAttribute;
pub(crate) use windows_sys::Win32::Graphics::Gdi::{
    BeginPaint, BitBlt, ClientToScreen, CreateCompatibleBitmap, CreateCompatibleDC, CreateFontW, CreateSolidBrush,
    DeleteDC, DeleteObject, DrawTextW, EndPaint, FillRect, GetDC, GetMonitorInfoW, GetTextExtentPoint32W,
    GetTextMetricsW, InflateRect, InvalidateRect, MapWindowPoints, MonitorFromWindow, OffsetRect, RedrawWindow,
    ReleaseDC, SelectObject, SetBkColor, SetBkMode, SetTextColor, SetViewportOrgEx, UnionRect, UpdateWindow,
    CLEARTYPE_QUALITY, CLIP_DEFAULT_PRECIS, DEFAULT_CHARSET, DEFAULT_PITCH, DT_CALCRECT, DT_CENTER, DT_EDITCONTROL,
    DT_END_ELLIPSIS, DT_LEFT, DT_NOPREFIX, DT_SINGLELINE, DT_VCENTER, DT_WORDBREAK, FF_DONTCARE, MONITORINFO,
    MONITOR_DEFAULTTONEAREST, OUT_DEFAULT_PRECIS, PAINTSTRUCT, RDW_ALLCHILDREN, RDW_ERASE, RDW_FRAME,
    RDW_INVALIDATE, SRCCOPY, TEXTMETRICW, TRANSPARENT,
};
pub(crate) use windows_sys::Win32::Graphics::GdiPlus::{
    GdipAddPathArc, GdipClosePathFigure, GdipCreateFromHDC, GdipCreatePath, GdipCreatePen1, GdipCreateSolidFill,
    GdipDeleteBrush, GdipDeleteGraphics, GdipDeletePath, GdipDeletePen, GdipDrawArc, GdipDrawEllipse,
    GdipDrawLines, GdipDrawPath, GdipDrawPolygon, GdipFillEllipse, GdipFillPath, GdipFillPolygon, GdipSetPenEndCap,
    GdipSetPenLineJoin, GdipSetPenStartCap, GdipSetPixelOffsetMode, GdipSetSmoothingMode, GdiplusShutdown,
    GdiplusStartup, GdiplusStartupInput, GpBrush, GpGraphics, GpPath, GpPen, GpSolidFill, PointF,
};
pub(crate) use windows_sys::Win32::Networking::WinHttp::{
    WinHttpCloseHandle, WinHttpConnect, WinHttpOpen, WinHttpOpenRequest, WinHttpQueryHeaders, WinHttpReadData,
    WinHttpReceiveResponse, WinHttpSendRequest, WinHttpSetOption, WinHttpSetTimeouts, ERROR_WINHTTP_CANNOT_CONNECT,
    ERROR_WINHTTP_TIMEOUT, WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY, WINHTTP_ACCESS_TYPE_NO_PROXY,
    WINHTTP_DECOMPRESSION_FLAG_GZIP, WINHTTP_DISABLE_AUTHENTICATION, WINHTTP_DISABLE_COOKIES,
    WINHTTP_DISABLE_REDIRECTS, WINHTTP_FLAG_SECURE, WINHTTP_OPTION_DECOMPRESSION, WINHTTP_OPTION_DISABLE_FEATURE,
    WINHTTP_QUERY_CONTENT_LENGTH, WINHTTP_QUERY_FLAG_NUMBER, WINHTTP_QUERY_LOCATION, WINHTTP_QUERY_STATUS_CODE,
};
pub(crate) use windows_sys::Win32::Security::Authorization::ConvertSidToStringSidW;
pub(crate) use windows_sys::Win32::Security::Cryptography::{
    BCryptCloseAlgorithmProvider, BCryptCreateHash, BCryptDestroyHash, BCryptFinishHash, BCryptGenRandom,
    BCryptHash, BCryptHashData, BCryptOpenAlgorithmProvider, CertGetNameStringW, CryptBinaryToStringW,
    CryptProtectData, CryptStringToBinaryW, CryptUnprotectData, BCRYPT_SHA1_ALGORITHM, BCRYPT_SHA256_ALGORITHM,
    BCRYPT_SHA256_ALG_HANDLE, BCRYPT_USE_SYSTEM_PREFERRED_RNG, CERT_NAME_SIMPLE_DISPLAY_TYPE,
    CRYPTPROTECT_UI_FORBIDDEN, CRYPT_INTEGER_BLOB, CRYPT_STRING_BASE64, CRYPT_STRING_NOCRLF,
};
pub(crate) use windows_sys::Win32::Security::WinTrust::{
    WTHelperGetProvCertFromChain, WTHelperGetProvSignerFromChain, WTHelperProvDataFromStateData, WinVerifyTrust,
    CRYPT_PROVIDER_CERT, CRYPT_PROVIDER_DATA, CRYPT_PROVIDER_SGNR, WINTRUST_ACTION_GENERIC_VERIFY_V2,
    WINTRUST_DATA, WINTRUST_FILE_INFO, WTD_CHOICE_FILE, WTD_REVOKE_WHOLECHAIN, WTD_STATEACTION_CLOSE,
    WTD_STATEACTION_VERIFY, WTD_UI_NONE,
};
pub(crate) use windows_sys::Win32::Security::{
    AdjustTokenPrivileges, CheckTokenMembership, CreateWellKnownSid, DuplicateTokenEx, EqualSid,
    GetTokenInformation, LookupPrivilegeValueW, SecurityImpersonation, TokenElevation, TokenLinkedToken,
    TokenPrimary, TokenUser, WinBuiltinAdministratorsSid, SECURITY_ATTRIBUTES, SECURITY_MAX_SID_SIZE,
    SE_IMPERSONATE_NAME, SE_PRIVILEGE_ENABLED, TOKEN_ADJUST_DEFAULT, TOKEN_ADJUST_PRIVILEGES,
    TOKEN_ADJUST_SESSIONID, TOKEN_ASSIGN_PRIMARY, TOKEN_DUPLICATE, TOKEN_ELEVATION, TOKEN_LINKED_TOKEN,
    TOKEN_PRIVILEGES, TOKEN_QUERY, TOKEN_USER,
};
pub(crate) use windows_sys::Win32::Storage::FileSystem::{
    CreateFileW, DeleteFileW, FindClose, FindFirstFileW, FindNextFileW, GetFileAttributesExW, GetFileAttributesW,
    GetFileExInfoStandard, GetFileSizeEx, GetFullPathNameW, GetTempFileNameW, GetTempPathW, MoveFileExW, ReadFile,
    ReplaceFileW, SetFilePointerEx, WriteFile, CREATE_ALWAYS, CREATE_NEW, FILE_APPEND_DATA,
    FILE_ATTRIBUTE_DIRECTORY, FILE_ATTRIBUTE_NORMAL, FILE_BEGIN, FILE_FLAG_SEQUENTIAL_SCAN, FILE_SHARE_DELETE,
    FILE_SHARE_READ, FILE_SHARE_WRITE, INVALID_FILE_ATTRIBUTES, MOVEFILE_REPLACE_EXISTING, OPEN_ALWAYS,
    OPEN_EXISTING, SYNCHRONIZE, WIN32_FILE_ATTRIBUTE_DATA, WIN32_FIND_DATAW,
};
pub(crate) use windows_sys::Win32::System::Com::{
    CoCreateInstance, CoInitializeEx, CoSetProxyBlanket, CoUninitialize, CLSCTX_INPROC_SERVER,
    COINIT_MULTITHREADED, EOAC_NONE, RPC_C_AUTHN_LEVEL_CALL, RPC_C_IMP_LEVEL_IMPERSONATE,
};
pub(crate) use windows_sys::Win32::System::Diagnostics::Debug::{
    FatalAppExitW, FormatMessageW, SetUnhandledExceptionFilter, EXCEPTION_EXECUTE_HANDLER, EXCEPTION_POINTERS,
    FORMAT_MESSAGE_FROM_SYSTEM, FORMAT_MESSAGE_IGNORE_INSERTS,
};
pub(crate) use windows_sys::Win32::System::Diagnostics::ToolHelp::{
    CreateToolhelp32Snapshot, Process32FirstW, Process32NextW, PROCESSENTRY32W, TH32CS_SNAPPROCESS,
};
pub(crate) use windows_sys::Win32::System::Environment::{GetCommandLineW, GetEnvironmentVariableW};
pub(crate) use windows_sys::Win32::System::LibraryLoader::{
    GetModuleFileNameW, GetModuleHandleW, GetProcAddress, LoadLibraryExW, LOAD_LIBRARY_SEARCH_SYSTEM32,
};
pub(crate) use windows_sys::Win32::System::Performance::QueryPerformanceCounter;
pub(crate) use windows_sys::Win32::System::Pipes::{CreatePipe, PeekNamedPipe};
pub(crate) use windows_sys::Win32::System::Registry::{
    RegCloseKey, RegEnumKeyExW, RegGetValueW, RegOpenKeyExW, HKEY_CURRENT_USER, HKEY_LOCAL_MACHINE,
    KEY_QUERY_VALUE, KEY_READ, KEY_WOW64_32KEY, KEY_WOW64_64KEY, RRF_RT_REG_DWORD, RRF_RT_REG_EXPAND_SZ,
    RRF_RT_REG_SZ,
};
pub(crate) use windows_sys::Win32::System::RemoteDesktop::ProcessIdToSessionId;
pub(crate) use windows_sys::Win32::System::Rpc::{RPC_C_AUTHN_WINNT, RPC_C_AUTHZ_NONE};
pub(crate) use windows_sys::Win32::System::Services::{
    CloseServiceHandle, ControlService, OpenSCManagerW, OpenServiceW, QueryServiceStatus, StartServiceW,
    SC_MANAGER_CONNECT, SERVICE_CONTROL_STOP, SERVICE_QUERY_STATUS, SERVICE_RUNNING, SERVICE_START,
    SERVICE_START_PENDING, SERVICE_STATUS, SERVICE_STOP, SERVICE_STOPPED, SERVICE_STOP_PENDING,
};
pub(crate) use windows_sys::Win32::System::SystemInformation::{
    GetSystemTimeAsFileTime, GetTickCount64, OSVERSIONINFOW,
};
pub(crate) use windows_sys::Win32::System::SystemServices::{SS_EDITCONTROL, SS_LEFT, SS_NOPREFIX};
pub(crate) use windows_sys::Win32::System::Threading::{
    AcquireSRWLockExclusive, CloseThreadpoolWork, CreateEventW, CreateMutexW, CreateProcessW,
    CreateProcessWithTokenW, CreateThread, CreateThreadpoolWork, DeleteCriticalSection,
    DeleteProcThreadAttributeList, EnterCriticalSection, ExitProcess, GetCurrentProcess, GetCurrentProcessId,
    GetCurrentThreadId, GetExitCodeProcess, GetStartupInfoW, InitializeCriticalSection,
    InitializeProcThreadAttributeList, LeaveCriticalSection, OpenEventW, OpenProcess, OpenProcessToken,
    QueryFullProcessImageNameW, RegisterWaitForSingleObject, ReleaseMutex, ReleaseSRWLockExclusive, SetEvent,
    Sleep, SubmitThreadpoolWork, TerminateProcess, UnregisterWaitEx, UpdateProcThreadAttribute,
    WaitForSingleObject, WaitForThreadpoolWorkCallbacks, CREATE_NO_WINDOW, CRITICAL_SECTION, EVENT_MODIFY_STATE,
    EXTENDED_STARTUPINFO_PRESENT, INFINITE, LPTHREAD_START_ROUTINE, PROCESS_INFORMATION,
    PROCESS_QUERY_LIMITED_INFORMATION, PROC_THREAD_ATTRIBUTE_HANDLE_LIST, SRWLOCK, STARTF_USESTDHANDLES,
    STARTUPINFOEXW, STARTUPINFOW, WT_EXECUTEDEFAULT,
};
pub(crate) use windows_sys::Win32::System::Time::{
    FileTimeToSystemTime, GetTimeZoneInformation, GetTimeZoneInformationForYear, SystemTimeToFileTime,
    SystemTimeToTzSpecificLocalTimeEx, TIME_ZONE_INFORMATION,
};
pub(crate) use windows_sys::Win32::System::Variant::{VariantClear, VARIANT, VT_BSTR};
pub(crate) use windows_sys::Win32::System::WindowsProgramming::{
    GetComputerNameW, MulDiv, MAX_COMPUTERNAME_LENGTH,
};
pub(crate) use windows_sys::Win32::System::Wmi::{WBEM_FLAG_CONNECT_USE_MAX_WAIT, WBEM_FLAG_RETURN_IMMEDIATELY};
pub(crate) use windows_sys::Win32::UI::Controls::{
    GetComboBoxInfo, InitCommonControlsEx, SetScrollInfo, SetWindowTheme, TaskDialog, BST_CHECKED, BST_UNCHECKED,
    CDDS_PREERASE, CDDS_PREPAINT, CDIS_DISABLED, CDIS_FOCUS, CDIS_HOT, CDIS_SELECTED, CDRF_SKIPDEFAULT,
    COMBOBOXINFO, DRAWITEMSTRUCT, EM_GETPASSWORDCHAR, EM_SETCUEBANNER, EM_SETLIMITTEXT, EM_SETPASSWORDCHAR,
    ICC_STANDARD_CLASSES, ICC_WIN95_CLASSES, INITCOMMONCONTROLSEX, NMCUSTOMDRAW, NMHDR, NM_CUSTOMDRAW,
    ODS_COMBOBOXEDIT, ODS_DISABLED, ODS_SELECTED, ODT_COMBOBOX, TDCBF_NO_BUTTON, TDCBF_OK_BUTTON, TDCBF_YES_BUTTON,
    TD_INFORMATION_ICON, TD_WARNING_ICON, TOOLTIPS_CLASSW, TTDT_AUTOPOP, TTF_IDISHWND, TTF_SUBCLASS, TTM_ADDTOOLW,
    TTM_SETDELAYTIME, TTM_SETMAXTIPWIDTH, TTS_ALWAYSTIP, TTS_NOPREFIX, TTTOOLINFOW,
};
pub(crate) use windows_sys::Win32::UI::HiDpi::GetDpiForWindow;
pub(crate) use windows_sys::Win32::UI::Input::KeyboardAndMouse::{
    EnableWindow, GetFocus, GetKeyState, IsWindowEnabled, SetFocus, VK_CONTROL, VK_DOWN, VK_LEFT, VK_RIGHT, VK_TAB,
};
pub(crate) use windows_sys::Win32::UI::Shell::{
    CommandLineToArgvW, SHCreateDirectoryExW, SHGetFolderPathW, ShellExecuteExW, ShellExecuteW, Shell_NotifyIconW,
    CSIDL_COMMON_APPDATA, CSIDL_LOCAL_APPDATA, CSIDL_SYSTEM, NIF_ICON, NIF_MESSAGE, NIF_SHOWTIP, NIF_TIP, NIM_ADD,
    NIM_DELETE, NIM_SETVERSION, NIN_SELECT, NOTIFYICONDATAW, NOTIFYICON_VERSION_4, SEE_MASK_FLAG_NO_UI,
    SEE_MASK_NOASYNC, SHELLEXECUTEINFOW, SHGFP_TYPE_CURRENT,
};
pub(crate) use windows_sys::Win32::UI::WindowsAndMessaging::{
    AppendMenuW, BeginDeferWindowPos, CharUpperW, CreatePopupMenu, CreateWindowExW, DefWindowProcW, DeferWindowPos,
    DestroyMenu, DestroyWindow, DispatchMessageW, EndDeferWindowPos, EnumChildWindows, GetAncestor, GetClassNameW,
    GetClientRect, GetCursorPos, GetDlgCtrlID, GetMessageW, GetParent, GetScrollInfo, GetSystemMetrics,
    GetWindowLongPtrW, GetWindowLongW, GetWindowRect, GetWindowTextLengthW, GetWindowTextW, IsChild,
    IsDialogMessageW, IsIconic, KillTimer, LoadCursorW, LoadImageW, PostMessageW, PostQuitMessage,
    RegisterClassExW, RegisterClassW, RegisterWindowMessageW, ScrollWindowEx, SendMessageW, SetForegroundWindow,
    SetMenuDefaultItem, SetTimer, SetWindowLongPtrW, SetWindowLongW, SetWindowPos, SetWindowTextW, ShowWindow,
    SystemParametersInfoW, TrackPopupMenu, TranslateMessage, BM_GETCHECK, BM_SETCHECK, BN_CLICKED, BS_AUTOCHECKBOX,
    BS_PUSHBUTTON, CBN_SELCHANGE, CBS_DROPDOWNLIST, CBS_HASSTRINGS, CBS_OWNERDRAWFIXED, CB_ADDSTRING, CB_GETCOUNT,
    CB_GETCURSEL, CB_GETDROPPEDSTATE, CB_GETLBTEXT, CB_GETLBTEXTLEN, CB_INITSTORAGE, CB_RESETCONTENT, CB_SETCURSEL,
    CB_SETITEMHEIGHT, CW_USEDEFAULT, EN_CHANGE, EN_KILLFOCUS, EN_SETFOCUS, ES_AUTOHSCROLL, ES_NUMBER, ES_PASSWORD,
    GA_ROOT, GWLP_USERDATA, GWL_STYLE, IDC_ARROW, IDNO, IDYES, IMAGE_ICON, LR_SHARED, MF_SEPARATOR, MF_STRING,
    MINMAXINFO, MSG, SB_BOTTOM, SB_LINEDOWN, SB_LINEUP, SB_PAGEDOWN, SB_PAGEUP, SB_THUMBPOSITION, SB_THUMBTRACK,
    SB_TOP, SB_VERT, SCROLLINFO, SIF_PAGE, SIF_POS, SIF_RANGE, SIF_TRACKPOS, SIZE_MINIMIZED, SM_CXICON,
    SM_CXSMICON, SM_CYICON, SM_CYSMICON, SPI_GETWHEELSCROLLLINES, SWP_NOACTIVATE, SWP_NOCOPYBITS, SWP_NOMOVE,
    SWP_NOREDRAW, SWP_NOSIZE, SWP_NOZORDER, SW_ERASE, SW_HIDE, SW_INVALIDATE, SW_RESTORE, SW_SCROLLCHILDREN,
    SW_SHOW, SW_SHOWMINIMIZED, SW_SHOWMINNOACTIVE, SW_SHOWNA, SW_SHOWNORMAL, TPM_BOTTOMALIGN, TPM_RIGHTBUTTON,
    UISF_HIDEFOCUS, WHEEL_DELTA, WM_APP, WM_CLOSE, WM_COMMAND, WM_CONTEXTMENU, WM_CTLCOLORBTN, WM_CTLCOLOREDIT,
    WM_CTLCOLORLISTBOX, WM_CTLCOLORSTATIC, WM_DESTROY, WM_DPICHANGED, WM_DRAWITEM, WM_ERASEBKGND, WM_GETFONT,
    WM_GETMINMAXINFO, WM_KEYDOWN, WM_MOUSEWHEEL, WM_NOTIFY, WM_NULL, WM_PAINT, WM_QUERYENDSESSION, WM_QUERYUISTATE,
    WM_SETFONT, WM_SETREDRAW, WM_SETTINGCHANGE, WM_SIZE, WM_TIMER, WM_VSCROLL, WNDCLASSEXW, WNDCLASSW, WS_CHILD,
    WS_CLIPCHILDREN, WS_EX_CONTROLPARENT, WS_EX_TOPMOST, WS_OVERLAPPEDWINDOW, WS_POPUP, WS_TABSTOP, WS_VISIBLE,
    WS_VSCROLL,
};

pub(crate) const SELF_UPDATE_RELEASES_PAGE: *const u16 =
    w!("https://github.com/bommerts/Media-Center-Updater/releases/latest");
pub(crate) const INSTALL_LOCK: *const u16 = w!("Global\\MediaCenterUpdater.Install");
pub(crate) const PULSARR_INSTALLER_KEY: *const u16 =
    w!("SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\{B8A42C5E-7D91-4F8C-B5E3-9A7C6D8E2F10}_is1");
pub(crate) const TASK_NAMESPACE: *const u16 = w!("http://schemas.microsoft.com/windows/2004/02/mit/task");
#[cfg(feature = "dev")]
pub(crate) const INSTANCE_MUTEX: *const u16 = w!("Local\\MediaCenterUpdater.Dev.Instance");
#[cfg(not(feature = "dev"))]
pub(crate) const INSTANCE_MUTEX: *const u16 = w!("Local\\MediaCenterUpdater.Instance");
#[cfg(feature = "dev")]
pub(crate) const SHOW_EVENT: *const u16 = w!("Local\\MediaCenterUpdater.Dev.Show");
#[cfg(not(feature = "dev"))]
pub(crate) const SHOW_EVENT: *const u16 = w!("Local\\MediaCenterUpdater.Show");
pub(crate) const PULSARR_KEY: *const u16 = w!("{B8A42C5E-7D91-4F8C-B5E3-9A7C6D8E2F10}_is1");
pub(crate) const UNINSTALL_ROOT: *const u16 = w!("SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Uninstall");
pub(crate) const DOWNLOAD_PREFIX: *const u16 =
    w!("https://github.com/bommerts/Media-Center-Updater/releases/download/");
pub(crate) const UNINSTALL_KEY: *const u16 =
    w!("SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\{6F1B8C2E-4A3D-4E8B-9C71-2D5A0E7F3B94}_is1");
pub(crate) const RESTART_TOKEN_ACCESS: u32 =
    TOKEN_QUERY | TOKEN_DUPLICATE | TOKEN_ASSIGN_PRIMARY | TOKEN_ADJUST_DEFAULT | TOKEN_ADJUST_SESSIONID;
pub(crate) fn low_word(w: usize) -> i32 {
    (w & 0xffff) as i32
}
pub(crate) fn high_word(w: usize) -> i32 {
    ((w >> 16) & 0xffff) as i32
}
pub(crate) fn make_long(low: i32, high: i32) -> isize {
    ((low as u16 as u32) | ((high as u16 as u32) << 16)) as isize
}
pub(crate) fn wheel_delta(w: usize) -> i32 {
    (w >> 16) as i16 as i32
}
pub(crate) fn nt_success(s: i32) -> bool {
    s >= 0
}
pub(crate) fn hresult_from_win32(code: u32) -> i32 {
    if (code as i32) <= 0 {
        code as i32
    } else {
        (0x80070000 | (code & 65535)) as i32
    }
}
pub(crate) unsafe fn atomic_set(p: *mut i32, v: i32) -> i32 {
    AtomicI32::from_ptr(p).swap(v, Ordering::SeqCst)
}
pub(crate) unsafe fn atomic_compare_exchange(p: *mut i32, v: i32, current: i32) -> i32 {
    AtomicI32::from_ptr(p).compare_exchange(current, v, Ordering::SeqCst, Ordering::SeqCst).unwrap_or_else(|e| e)
}
pub(crate) unsafe fn last_bit(out: *mut u32, mask: i32) -> bool {
    if mask == 0 {
        return false;
    }
    *out = 31 - mask.leading_zeros();
    true
}
