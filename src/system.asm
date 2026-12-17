; Windows processes, services, registry, file hashes and publisher verification.
; Setup inherits only its copy of the installation lock. A timeout never kills
; an active installer. Restart a media app only in its original user session.
include native.inc

EXTERN BCryptCloseAlgorithmProvider:PROC
EXTERN BCryptCreateHash:PROC
EXTERN BCryptDestroyHash:PROC
EXTERN BCryptFinishHash:PROC
EXTERN BCryptGenRandom:PROC
EXTERN BCryptHashData:PROC
EXTERN BCryptOpenAlgorithmProvider:PROC
EXTERN ConvertSidToStringSidW:PROC
EXTERN CreateToolhelp32Snapshot:PROC
EXTERN Process32FirstW:PROC
EXTERN Process32NextW:PROC
EXTERN WTHelperGetProvCertFromChain:PROC
EXTERN WTHelperGetProvSignerFromChain:PROC
EXTERN WTHelperProvDataFromStateData:PROC
EXTERN WinVerifyTrust:PROC
EXTERN check_stack_cookie:PROC
EXTERN copy_bytes:PROC
EXTERN file_exists:PROC
EXTERN file_write_all:PROC
EXTERN fill_bytes:PROC
EXTERN folder_system:PROC
EXTERN path_join:PROC
EXTERN probe_stack:PROC
EXTERN sb_append:PROC
EXTERN sb_append_ch:PROC
EXTERN sb_appendf:PROC
EXTERN sb_free:PROC
EXTERN sb_init:PROC
EXTERN str_copy:PROC
EXTERN str_fmt:PROC
EXTERN str_has_control:PROC
EXTERN str_trim:PROC
EXTERN wide_find_any:PROC
EXTERN wide_length:PROC
EXTERN xalloc:PROC
EXTERN xfree:PROC
EXTERN xmalloc:PROC
EXTERN xml_escape:PROC
EXTERN xrealloc:PROC
EXTERN xwcsdup:PROC
EXTERN __imp_AdjustTokenPrivileges:QWORD
EXTERN __imp_CertGetNameStringW:QWORD
EXTERN __imp_CheckTokenMembership:QWORD
EXTERN __imp_CloseHandle:QWORD
EXTERN __imp_CloseServiceHandle:QWORD
EXTERN __imp_CoCreateInstance:QWORD
EXTERN __imp_CoInitializeEx:QWORD
EXTERN __imp_CoSetProxyBlanket:QWORD
EXTERN __imp_CoUninitialize:QWORD
EXTERN __imp_CommandLineToArgvW:QWORD
EXTERN __imp_CompareStringOrdinal:QWORD
EXTERN __imp_ControlService:QWORD
EXTERN __imp_CreateFileW:QWORD
EXTERN __imp_CreateMutexW:QWORD
EXTERN __imp_CreatePipe:QWORD
EXTERN __imp_CreateProcessW:QWORD
EXTERN __imp_CreateProcessWithTokenW:QWORD
EXTERN __imp_CreateWellKnownSid:QWORD
EXTERN __imp_DeleteFileW:QWORD
EXTERN __imp_DeleteProcThreadAttributeList:QWORD
EXTERN __imp_DuplicateHandle:QWORD
EXTERN __imp_DuplicateTokenEx:QWORD
EXTERN __imp_EqualSid:QWORD
EXTERN __imp_FormatMessageW:QWORD
EXTERN __imp_GetCurrentProcess:QWORD
EXTERN __imp_GetCurrentProcessId:QWORD
EXTERN __imp_GetCurrentThreadId:QWORD
EXTERN __imp_GetExitCodeProcess:QWORD
EXTERN __imp_GetLastError:QWORD
EXTERN __imp_GetModuleHandleW:QWORD
EXTERN __imp_GetProcAddress:QWORD
EXTERN __imp_GetTempFileNameW:QWORD
EXTERN __imp_GetTempPathW:QWORD
EXTERN __imp_GetTickCount64:QWORD
EXTERN __imp_GetTokenInformation:QWORD
EXTERN __imp_InitializeProcThreadAttributeList:QWORD
EXTERN __imp_LocalFree:QWORD
EXTERN __imp_LookupPrivilegeValueW:QWORD
EXTERN __imp_OpenProcess:QWORD
EXTERN __imp_OpenProcessToken:QWORD
EXTERN __imp_OpenSCManagerW:QWORD
EXTERN __imp_OpenServiceW:QWORD
EXTERN __imp_PeekNamedPipe:QWORD
EXTERN __imp_ProcessIdToSessionId:QWORD
EXTERN __imp_QueryFullProcessImageNameW:QWORD
EXTERN __imp_QueryPerformanceCounter:QWORD
EXTERN __imp_QueryServiceStatus:QWORD
EXTERN __imp_ReadFile:QWORD
EXTERN __imp_RegCloseKey:QWORD
EXTERN __imp_RegGetValueW:QWORD
EXTERN __imp_RegOpenKeyExW:QWORD
EXTERN __imp_SetFilePointerEx:QWORD
EXTERN __imp_SetHandleInformation:QWORD
EXTERN __imp_SetLastError:QWORD
EXTERN __imp_Sleep:QWORD
EXTERN __imp_StartServiceW:QWORD
EXTERN __imp_SysAllocString:QWORD
EXTERN __imp_SysFreeString:QWORD
EXTERN __imp_TerminateProcess:QWORD
EXTERN __imp_UpdateProcThreadAttribute:QWORD
EXTERN __imp_VariantClear:QWORD
EXTERN __imp_VariantInit:QWORD
EXTERN __imp_WaitForSingleObject:QWORD
EXTERN CLSID_WbemLocator:BYTE
EXTERN IID_IWbemLocator:BYTE
EXTERN stack_cookie:QWORD

.const
align 8
s_exe LABEL BYTE
    wide     ".exe"
    dw       0
align 8
s_ntdll_dll LABEL BYTE
    wide     "ntdll.dll"
    dw       0
align 8
a_ntqueryinformationprocess LABEL BYTE
    db       'NtQueryInformationProcess', 0
align 8
s_win32_process_handle_lu LABEL BYTE
    wide     "Win32_Process.Handle="
    dw       quote_ch
    wide     "%lu"
    dw       quote_ch, 0
align 8
s_root_cimv2 LABEL BYTE
    wide     "ROOT\CIMV2"
    dw       0
align 8
s_commandline LABEL BYTE
    wide     "CommandLine"
    dw       0
align 8
s_punctuation LABEL BYTE
    wide     " "
    dw       9, lf_ch, 11, quote_ch, 0
align 8
k_proc_run_inherit LABEL BYTE
    dd       24
    db       4 dup(0)
    dq       0
    dd       1
    db       4 dup(0)
align 8
s_nul LABEL BYTE
    wide     "NUL"
    dw       0
align 16
s_xml_version_1_0_encoding_utf_16_task_version_1 LABEL BYTE
    dw       lt_ch
    wide     "?xml version="
    dw       quote_ch
    wide     "1.0"
    dw       quote_ch
    wide     " encoding="
    dw       quote_ch
    wide     "UTF-16"
    dw       quote_ch
    wide     "?"
    dw       gt_ch, lt_ch
    wide     "Task version="
    dw       quote_ch
    wide     "1.2"
    dw       quote_ch
    wide     " xmlns="
    dw       quote_ch
    wide     "http://schemas.microsoft.com/windows/2004/02/mit/task"
    dw       quote_ch, gt_ch, lt_ch
    wide     "RegistrationInfo"
    dw       gt_ch, lt_ch
    wide     "Description"
    dw       gt_ch
    wide     "Restart an updated application with standard permissions."
    dw       lt_ch
    wide     "/Description"
    dw       gt_ch, lt_ch
    wide     "/RegistrationInfo"
    dw       gt_ch, lt_ch
    wide     "Principals"
    dw       gt_ch, lt_ch
    wide     "Principal id="
    dw       quote_ch
    wide     "Author"
    dw       quote_ch, gt_ch, 0
align 8
s_userid LABEL BYTE
    wide     "UserId"
    dw       0
align 16
s_logontype_interactivetoken_logontype_runlevel_l LABEL BYTE
    dw       lt_ch
    wide     "LogonType"
    dw       gt_ch
    wide     "InteractiveToken"
    dw       lt_ch
    wide     "/LogonType"
    dw       gt_ch, lt_ch
    wide     "RunLevel"
    dw       gt_ch
    wide     "LeastPrivilege"
    dw       lt_ch
    wide     "/RunLevel"
    dw       gt_ch, lt_ch
    wide     "/Principal"
    dw       gt_ch, lt_ch
    wide     "/Principals"
    dw       gt_ch, lt_ch
    wide     "Settings"
    dw       gt_ch, lt_ch
    wide     "MultipleInstancesPolicy"
    dw       gt_ch
    wide     "Parallel"
    dw       lt_ch
    wide     "/MultipleInstancesPolicy"
    dw       gt_ch, lt_ch
    wide     "DisallowStartIfOnBatteries"
    dw       gt_ch
    wide     "false"
    dw       lt_ch
    wide     "/DisallowStartIfOnBatteries"
    dw       gt_ch, lt_ch
    wide     "StopIfGoingOnBatteries"
    dw       gt_ch
    wide     "false"
    dw       lt_ch
    wide     "/StopIfGoingOnBatteries"
    dw       gt_ch, lt_ch
    wide     "AllowHardTerminate"
    dw       gt_ch
    wide     "false"
    dw       lt_ch
    wide     "/AllowHardTerminate"
    dw       gt_ch, lt_ch
    wide     "StartWhenAvailable"
    dw       gt_ch
    wide     "false"
    dw       lt_ch
    wide     "/StartWhenAvailable"
    dw       gt_ch, lt_ch
    wide     "ExecutionTimeLimit"
    dw       gt_ch
    wide     "PT0S"
    dw       lt_ch
    wide     "/ExecutionTimeLimit"
    dw       gt_ch, lt_ch
    wide     "Enabled"
    dw       gt_ch
    wide     "true"
    dw       lt_ch
    wide     "/Enabled"
    dw       gt_ch, lt_ch
    wide     "/Settings"
    dw       gt_ch, lt_ch
    wide     "Actions Context="
    dw       quote_ch
    wide     "Author"
    dw       quote_ch, gt_ch, lt_ch
    wide     "Exec"
    dw       gt_ch, 0
align 8
s_command LABEL BYTE
    wide     "Command"
    dw       0
align 8
s_arguments LABEL BYTE
    wide     "Arguments"
    dw       0
align 8
s_workingdirectory LABEL BYTE
    wide     "WorkingDirectory"
    dw       0
align 8
s_exec_actions_task LABEL BYTE
    dw       lt_ch
    wide     "/Exec"
    dw       gt_ch, lt_ch
    wide     "/Actions"
    dw       gt_ch, lt_ch
    wide     "/Task"
    dw       gt_ch, 0
align 8
s_missing_executable_path LABEL BYTE
    wide     "missing executable path"
    dw       0
align 8
s_no_standard_user_token LABEL BYTE
    wide     "no standard user token"
    dw       0
align 16
s_token_belongs_to_a_different_user LABEL BYTE
    wide     "token belongs to a different user"
    dw       0
align 8
s_executable_not_found LABEL BYTE
    wide     "executable not found"
    dw       0
align 8
s_error_lu LABEL BYTE
    wide     "error %lu"
    dw       0
align 8
s_seimpersonateprivilege LABEL BYTE
    wide     "SeImpersonatePrivilege"
    dw       0
align 8
s_task_fallback_failed LABEL BYTE
    wide     "task fallback failed"
    dw       0
align 8
s_token_launch_error_lu_s LABEL BYTE
    wide     "token launch error %lu; %s"
    dw       0
align 8
s_sha1 LABEL BYTE
    wide     "SHA1"
    dw       0
align 8
s_sha256 LABEL BYTE
    wide     "SHA256"
    dw       0
align 8
file_hash_hex_upper LABEL BYTE
    wide     "0123456789ABCDEF"
    dw       0
align 4
k_file_signature_trusted_action LABEL BYTE
    dd       0AAC56Bh
    dw       0CD44h
    dw       4560
    db       140, 194, 0, 192, 79, 194, 149, 238
align 8
new_guid_text_hex_lower LABEL BYTE
    wide     "0123456789abcdef"
    dw       0
align 8
s_explorer LABEL BYTE
    wide     "explorer"
    dw       0
align 8
s_s LABEL BYTE
    dw       lt_ch
    wide     "%s"
    dw       gt_ch, 0
align 8
s_s_2 LABEL BYTE
    dw       lt_ch
    wide     "/%s"
    dw       gt_ch, 0
align 8
s_user_sid_unavailable LABEL BYTE
    wide     "user SID unavailable"
    dw       0
align 8
s_task_xml_invalid LABEL BYTE
    wide     "task XML invalid"
    dw       0
align 8
s_mcu LABEL BYTE
    wide     "mcu"
    dw       0
align 8
s_temp_xml_write_failed LABEL BYTE
    wide     "temp XML write failed"
    dw       0
align 16
s_media_center_updater_restart_s LABEL BYTE
    wide     "Media Center Updater Restart %s"
    dw       0
align 8
s_schtasks_exe LABEL BYTE
    wide     "schtasks.exe"
    dw       0
align 8
s_create LABEL BYTE
    wide     "/Create"
    dw       0
align 8
s_tn LABEL BYTE
    wide     "/TN"
    dw       0
align 8
s_xml LABEL BYTE
    wide     "/XML"
    dw       0
align 4
s_f LABEL BYTE
    wide     "/F"
    dw       0
align 8
s_task_create_timed_out LABEL BYTE
    wide     "task create timed out"
    dw       0
align 8
s_schtasks_could_not_start LABEL BYTE
    wide     "schtasks could not start"
    dw       0
align 8
s_task_create_exit_lu LABEL BYTE
    wide     "task create exit %lu"
    dw       0
align 8
s_run LABEL BYTE
    wide     "/Run"
    dw       0
align 8
s_task_run_timed_out LABEL BYTE
    wide     "task run timed out"
    dw       0
align 8
s_task_run_could_not_start LABEL BYTE
    wide     "task run could not start"
    dw       0
align 8
s_task_run_exit_lu LABEL BYTE
    wide     "task run exit %lu"
    dw       0
align 8
s_delete LABEL BYTE
    wide     "/Delete"
    dw       0

.code

; proc_find(const wchar_t *name, DWORD *ids, int max_ids) -> int
proc_find PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 632
    .endprolog
    mov      dword ptr [rsp + 44], r8d
    mov      qword ptr [rsp + 48], rdx
    mov      rbx, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 624], rax
    call     wide_length
    mov      r15, rax
    xor      ebp, ebp
    mov      ecx, 2
    xor      edx, edx
    call     CreateToolhelp32Snapshot
    cmp      rax, -1
    je       L_branch
    mov      r14, rax
    lea      rdx, [rsp + 56]
    mov      dword ptr [rdx], 568
    mov      rcx, rax
    call     Process32FirstW
    test     eax, eax
    je       L_next_2
    lea      r12, [rsp + 100]
    xor      ebp, ebp
    mov      r13, qword ptr [__imp_CompareStringOrdinal]
    lea      rdi, [rsp + 56]
L_do_wide_length:
    mov      rcx, r12
    call     wide_length
    mov      rsi, rax
    cmp      rax, 4
    jb       L_test_exe_len_name_len_compare
    lea      rcx, [r12 + 2*rsi]
    add      rcx, -8
    mov      dword ptr [rsp + 32], 1
    mov      edx, 4
    lea      r8, [s_exe]
    mov      r9d, 4
    call     r13
    cmp      eax, 2
    jne      L_test_exe_len_name_len_compare
    add      rsi, -4
L_test_exe_len_name_len_compare:
    cmp      rsi, r15
    jne      L_do_Process32NextW
    mov      dword ptr [rsp + 32], 1
    mov      rcx, r12
    mov      edx, r15d
    mov      r8, rbx
    mov      r9d, r15d
    call     r13
    cmp      eax, 2
    jne      L_do_Process32NextW
    cmp      ebp, dword ptr [rsp + 44]
    jge      L_next
    mov      eax, dword ptr [rsp + 64]
    movsxd   rcx, ebp
    mov      rdx, qword ptr [rsp + 48]
    mov      dword ptr [rdx + 4*rcx], eax
L_next:
    inc      ebp
L_do_Process32NextW:
    mov      rcx, r14
    mov      rdx, rdi
    call     Process32NextW
    test     eax, eax
    je       L_do_CloseHandle
    jmp      L_do_wide_length
L_next_2:
    xor      ebp, ebp
L_do_CloseHandle:
    mov      rcx, r14
    call     qword ptr [__imp_CloseHandle]
L_branch:
    mov      rax, qword ptr [rsp + 624]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebp
    add      rsp, 632
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 624]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
proc_find ENDP

; proc_image_path(DWORD id, wchar_t *dst, size_t cap) -> bool
proc_image_path PROC FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 2096
    .endprolog
    mov      rdi, r8
    mov      rbx, rdx
    mov      r8d, ecx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2088], rax
    mov      dword ptr [rsp + 36], 1024
    xor      esi, esi
    mov      ecx, 4096
    xor      edx, edx
    call     qword ptr [__imp_OpenProcess]
    test     rax, rax
    je       L_branch
    mov      r14, rax
    xor      esi, esi
    lea      r8, [rsp + 40]
    lea      r9, [rsp + 36]
    mov      rcx, rax
    xor      edx, edx
    call     qword ptr [__imp_QueryFullProcessImageNameW]
    mov      ebp, eax
    mov      rcx, r14
    call     qword ptr [__imp_CloseHandle]
    test     ebp, ebp
    je       L_branch
    lea      r8, [rsp + 40]
    mov      rcx, rbx
    mov      rdx, rdi
    call     str_copy
    mov      sil, 1
L_branch:
    mov      rax, qword ptr [rsp + 2088]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, esi
    add      rsp, 2096
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2088]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
proc_image_path ENDP

; proc_command_line(DWORD id, wchar_t **out) -> bool
proc_command_line PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 2112
    .endprolog
    mov      rsi, rdx
    mov      edi, ecx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2104], rax
    mov      qword ptr [rdx], 0
    lea      rcx, [s_ntdll_dll]
    call     qword ptr [__imp_GetModuleHandleW]
    test     rax, rax
    je       L_next
    lea      rdx, [a_ntqueryinformationprocess]
    mov      rcx, rax
    call     qword ptr [__imp_GetProcAddress]
    test     rax, rax
    je       L_next
    mov      r14, rax
    xor      ebp, ebp
    mov      ecx, 4096
    xor      edx, edx
    mov      r8d, edi
    call     qword ptr [__imp_OpenProcess]
    test     rax, rax
    je       L_branch
    mov      r15, rax
    lea      r12, [rsp + 52]
    mov      dword ptr [r12], 0
    mov      qword ptr [rsp + 32], r12
    lea      rdi, [rsp + 56]
    mov      rcx, rax
    mov      edx, 60
    mov      r8, rdi
    mov      r9d, 2048
    call     r14
    test     eax, eax
    js       L_do_xmalloc_2
    mov      rcx, r15
    call     qword ptr [__imp_CloseHandle]
    mov      rbx, rdi
L_do_xmalloc:
    cmp      qword ptr [rbx + 8], 0
    je       L_test_buffer_stack
    movzx    r14d, word ptr [rbx]
    test     r14, r14
    je       L_test_buffer_stack
    and      r14d, -2
    lea      rcx, [r14 + 2]
    call     xmalloc
    mov      r15, rax
    mov      rdx, qword ptr [rbx + 8]
    mov      rcx, rax
    mov      r8, r14
    call     copy_bytes
    mov      word ptr [r15 + r14], 0
    mov      qword ptr [rsi], r15
    mov      bpl, 1
    jmp      L_do_xfree
L_do_xmalloc_2:
    mov      ecx, dword ptr [rsp + 52]
    lea      eax, [rcx - 2049]
    cmp      eax, 1046528
    jae      L_do_CloseHandle
    call     xmalloc
    mov      rbx, rax
    mov      r9d, dword ptr [rsp + 52]
    mov      qword ptr [rsp + 32], r12
    mov      rcx, r15
    mov      edx, 60
    mov      r8, rax
    call     r14
    mov      ebp, eax
    mov      rcx, r15
    call     qword ptr [__imp_CloseHandle]
    test     ebp, ebp
    jns      L_do_xmalloc
L_test_buffer_stack:
    xor      ebp, ebp
L_do_xfree:
    cmp      rbx, rdi
    je       L_branch
    mov      rcx, rbx
    call     xfree
    jmp      L_branch
L_do_CloseHandle:
    mov      rcx, r15
    call     qword ptr [__imp_CloseHandle]
L_next:
    xor      ebp, ebp
L_branch:
    mov      rax, qword ptr [rsp + 2104]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebp
    add      rsp, 2112
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2104]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
proc_command_line ENDP

; proc_wmi_command_line(DWORD id, wchar_t **out) -> bool
proc_wmi_command_line PROC FRAME
    ; Only used if the local media app's launch options are unavailable by direct query. Read the same Unicode
    ; value from WMI without a shell, code-page conversion or JSON.
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 272
    .endprolog
    mov      rsi, rdx
    mov      ebx, ecx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 264], rax
    mov      qword ptr [rdx], 0
    xor      r14d, r14d
    xor      ecx, ecx
    xor      edx, edx
    call     qword ptr [__imp_CoInitializeEx]
    mov      edi, eax
    test     eax, eax
    sets     al
    cmp      edi, -2147417850
    setne    cl
    test     al, cl
    jne      L_branch_2
    xor      eax, eax
    mov      qword ptr [rsp + 128], rax
    mov      qword ptr [rsp + 120], rax
    mov      qword ptr [rsp + 112], rax
    mov      qword ptr [rsp + 104], rax
    lea      rcx, [rsp + 80]
    call     qword ptr [__imp_VariantInit]
    lea      r8, [s_win32_process_handle_lu]
    lea      r14, [rsp + 136]
    mov      edx, 64
    mov      rcx, r14
    mov      r9d, ebx
    call     str_fmt
    lea      rcx, [s_root_cimv2]
    mov      r15, qword ptr [__imp_SysAllocString]
    call     r15
    mov      rbx, rax
    mov      rcx, r14
    call     r15
    mov      r14, rax
    test     rbx, rbx
    setne    al
    test     r14, r14
    setne    cl
    and      cl, al
    cmp      cl, 1
    jne      L_do_VariantClear
    lea      rax, [rsp + 128]
    mov      qword ptr [rsp + 32], rax
    lea      rcx, [CLSID_WbemLocator]
    lea      r9, [IID_IWbemLocator]
    xor      edx, edx
    mov      r8d, 1
    call     qword ptr [__imp_CoCreateInstance]
    test     eax, eax
    js       L_do_VariantClear
    mov      rcx, qword ptr [rsp + 128]
    mov      rax, qword ptr [rcx]
    lea      rdx, [rsp + 120]
    mov      qword ptr [rsp + 64], rdx
    xorps    xmm0, xmm0
    movups   xmmword ptr [rsp + 48], xmm0
    mov      dword ptr [rsp + 40], 128
    mov      qword ptr [rsp + 32], 0
    mov      rdx, rbx
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [rax + 24]
    test     eax, eax
    js       L_do_VariantClear
    mov      rcx, qword ptr [rsp + 120]
    mov      eax, 3
    mov      dword ptr [rsp + 40], eax
    mov      dword ptr [rsp + 32], eax
    mov      dword ptr [rsp + 56], 0
    mov      qword ptr [rsp + 48], 0
    mov      edx, 10
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_CoSetProxyBlanket]
    test     eax, eax
    js       L_do_VariantClear
    mov      rcx, qword ptr [rsp + 120]
    mov      rax, qword ptr [rcx]
    lea      r15, [rsp + 112]
    mov      qword ptr [rsp + 40], r15
    mov      qword ptr [rsp + 32], 0
    mov      rdx, r14
    mov      r8d, 16
    xor      r9d, r9d
    call     qword ptr [rax + 48]
    test     eax, eax
    setns    al
    mov      rcx, qword ptr [r15]
    test     rcx, rcx
    setne    dl
    and      dl, al
    cmp      dl, 1
    jne      L_do_VariantClear
    mov      rax, qword ptr [rcx]
    lea      r15, [rsp + 104]
    mov      edx, 20000
    mov      r8, r15
    call     qword ptr [rax + 24]
    test     eax, eax
    sete     al
    mov      rcx, qword ptr [r15]
    test     rcx, rcx
    setne    dl
    and      dl, al
    cmp      dl, 1
    jne      L_do_VariantClear
    mov      rax, qword ptr [rcx]
    xorps    xmm0, xmm0
    movups   xmmword ptr [rsp + 32], xmm0
    lea      rdx, [s_commandline]
    lea      r15, [rsp + 80]
    xor      r8d, r8d
    mov      r9, r15
    call     qword ptr [rax + 32]
    test     eax, eax
    setns    al
    cmp      word ptr [r15], 8
    sete     dl
    mov      rcx, qword ptr [r15 + 8]
    test     rcx, rcx
    setne    r8b
    and      r8b, dl
    and      r8b, al
    cmp      r8b, 1
    jne      L_do_VariantClear
    cmp      word ptr [rcx], 0
    je       L_do_VariantClear
    call     xwcsdup
    mov      qword ptr [rsi], rax
L_do_VariantClear:
    lea      rcx, [rsp + 80]
    call     qword ptr [__imp_VariantClear]
    mov      rcx, qword ptr [rsp + 104]
    test     rcx, rcx
    je       L_test_call
    mov      rax, qword ptr [rcx]
    call     qword ptr [rax + 16]
L_test_call:
    mov      rcx, qword ptr [rsp + 112]
    test     rcx, rcx
    je       L_test_services
    mov      rax, qword ptr [rcx]
    call     qword ptr [rax + 16]
L_test_services:
    mov      rcx, qword ptr [rsp + 120]
    test     rcx, rcx
    je       L_test_locator
    mov      rax, qword ptr [rcx]
    call     qword ptr [rax + 16]
L_test_locator:
    mov      rcx, qword ptr [rsp + 128]
    test     rcx, rcx
    je       L_branch
    mov      rax, qword ptr [rcx]
    call     qword ptr [rax + 16]
L_branch:
    mov      r15, qword ptr [__imp_SysFreeString]
    mov      rcx, r14
    call     r15
    mov      rcx, rbx
    call     r15
    test     edi, edi
    js       L_return_out_null
    call     qword ptr [__imp_CoUninitialize]
L_return_out_null:
    cmp      qword ptr [rsi], 0
    setne    r14b
L_branch_2:
    mov      rax, qword ptr [rsp + 264]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, r14d
    add      rsp, 272
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 264]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
proc_wmi_command_line ENDP

; proc_restart_token(DWORD id) -> HANDLE
proc_restart_token PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 96
    .endprolog
    mov      esi, ecx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 88], rax
    mov      dword ptr [rsp + 76], 0
    xor      ecx, ecx
    call     qword ptr [__imp_SetLastError]
    test     esi, esi
    je       L_next
    lea      rdx, [rsp + 84]
    mov      ecx, esi
    call     qword ptr [__imp_ProcessIdToSessionId]
    test     eax, eax
    je       L_next
    call     qword ptr [__imp_GetCurrentProcessId]
    lea      rdx, [rsp + 80]
    mov      ecx, eax
    call     qword ptr [__imp_ProcessIdToSessionId]
    test     eax, eax
    je       L_next
    mov      eax, dword ptr [rsp + 84]
    cmp      eax, dword ptr [rsp + 80]
    jne      L_next
    xor      r14d, r14d
    mov      ecx, 4096
    xor      edx, edx
    mov      r8d, esi
    call     qword ptr [__imp_OpenProcess]
    test     rax, rax
    je       L_branch
    mov      rsi, rax
    mov      rcx, rax
    call     token_user
    mov      rdi, rax
    call     qword ptr [__imp_GetCurrentProcess]
    mov      rcx, rax
    call     token_user
    mov      rbx, rax
    test     rdi, rdi
    setne    al
    test     rbx, rbx
    setne    cl
    test     al, cl
    je       L_next_2
    mov      rdx, qword ptr [rbx]
    mov      rcx, qword ptr [rdi]
    call     qword ptr [__imp_EqualSid]
    mov      qword ptr [rsp + 64], 0
    test     eax, eax
    je       L_next_3
    lea      r8, [rsp + 64]
    mov      rcx, rsi
    mov      edx, 10
    call     qword ptr [__imp_OpenProcessToken]
    test     eax, eax
    je       L_do_GetLastError
    mov      rcx, qword ptr [rsp + 64]
    lea      rdx, [rsp + 76]
    call     duplicate_standard_token
    mov      r14, rax
    test     rax, rax
    jne      L_do_CloseHandle
    mov      rcx, qword ptr [rsp + 64]
    call     standard_token
    test     al, al
    je       L_do_GetTokenInformation
    xor      r14d, r14d
    jmp      L_do_CloseHandle
L_next:
    xor      r14d, r14d
    xor      ecx, ecx
L_do_SetLastError:
    call     qword ptr [__imp_SetLastError]
L_branch:
    mov      rax, qword ptr [rsp + 88]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      rax, r14
    add      rsp, 96
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_next_2:
    mov      qword ptr [rsp + 64], 0
L_next_3:
    xor      r15d, r15d
L_next_4:
    xor      r14d, r14d
L_do_xfree:
    mov      rcx, rdi
    call     xfree
    mov      rcx, rbx
    call     xfree
    mov      rcx, rsi
    call     qword ptr [__imp_CloseHandle]
    test     r14, r14
    jne      L_branch
    xor      ecx, ecx
    test     r15b, r15b
    je       L_do_SetLastError
    mov      ecx, dword ptr [rsp + 76]
    jmp      L_do_SetLastError
L_do_GetLastError:
    call     qword ptr [__imp_GetLastError]
    mov      dword ptr [rsp + 76], eax
    mov      r15b, 1
    jmp      L_next_4
L_do_GetTokenInformation:
    ; An elevated app's linked token often has identification level only without SeTcbPrivilege. Try it first,
    ; then fall back to the signed-in user's desktop shell in this same session. Never fall back to the updater's
    ; elevated token.
    lea      r14, [rsp + 56]
    mov      qword ptr [r14], 0
    mov      rcx, qword ptr [rsp + 64]
    lea      rax, [rsp + 52]
    mov      qword ptr [rsp + 32], rax
    mov      edx, 19
    mov      r8, r14
    mov      r9d, 8
    call     qword ptr [__imp_GetTokenInformation]
    test     eax, eax
    setne    al
    mov      rcx, qword ptr [r14]
    test     rcx, rcx
    setne    dl
    and      dl, al
    cmp      dl, 1
    jne      L_do_session_shell_restart_token
    lea      rdx, [rsp + 76]
    call     duplicate_standard_token
    mov      r14, rax
    mov      rcx, qword ptr [rsp + 56]
    call     qword ptr [__imp_CloseHandle]
    test     r14, r14
    jne      L_do_CloseHandle
L_do_session_shell_restart_token:
    mov      rdx, qword ptr [rbx]
    mov      ecx, dword ptr [rsp + 80]
    lea      r8, [rsp + 76]
    call     session_shell_restart_token
    mov      r14, rax
L_do_CloseHandle:
    mov      rcx, qword ptr [rsp + 64]
    call     qword ptr [__imp_CloseHandle]
    mov      r15b, 1
    jmp      L_do_xfree
L_cookie_error:
    mov      rcx, qword ptr [rsp + 88]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
proc_restart_token ENDP

; token_user(HANDLE process) -> TOKEN_USER *
token_user PROC PRIVATE FRAME
    push_nv  rsi
    frame_space 48
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 40], rax
    lea      r8, [rsp + 32]
    mov      edx, 8
    call     qword ptr [__imp_OpenProcessToken]
    test     eax, eax
    je       L_next
    mov      rcx, qword ptr [rsp + 32]
    call     token_user_from_token
    mov      rsi, rax
    mov      rcx, qword ptr [rsp + 32]
    call     qword ptr [__imp_CloseHandle]
    jmp      L_branch
L_next:
    xor      esi, esi
L_branch:
    mov      rax, qword ptr [rsp + 40]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      rax, rsi
    add      rsp, 48
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 40]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
token_user ENDP

; duplicate_standard_token(HANDLE source, DWORD *last_error) -> HANDLE
duplicate_standard_token PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 72
    .endprolog
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 64], rax
    mov      qword ptr [rsp + 56], 0
    call     standard_token
    test     al, al
    je       L_next
    lea      rax, [rsp + 56]
    mov      qword ptr [rsp + 40], rax
    mov      dword ptr [rsp + 32], 1
    mov      rcx, rdi
    mov      edx, 395
    xor      r8d, r8d
    mov      r9d, 2
    call     qword ptr [__imp_DuplicateTokenEx]
    test     eax, eax
    je       L_do_GetLastError
    mov      rcx, qword ptr [rsp + 56]
    call     standard_token
    mov      ecx, eax
    mov      rax, qword ptr [rsp + 56]
    test     cl, cl
    jne      L_branch
    mov      rcx, rax
    call     qword ptr [__imp_CloseHandle]
    jmp      L_next
L_do_GetLastError:
    call     qword ptr [__imp_GetLastError]
    mov      dword ptr [rsi], eax
L_next:
    xor      eax, eax
L_branch:
    mov      rcx, qword ptr [rsp + 64]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 72
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 64]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
duplicate_standard_token ENDP

; standard_token(HANDLE token) -> bool
standard_token PROC PRIVATE FRAME
    frame_space 56
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 48], rax
    test     rcx, rcx
    je       L_next
    lea      rax, [rsp + 40]
    mov      qword ptr [rsp + 32], rax
    lea      r8, [rsp + 44]
    mov      edx, 20
    mov      r9d, 4
    call     qword ptr [__imp_GetTokenInformation]
    test     eax, eax
    je       L_next
    cmp      dword ptr [rsp + 44], 0
    sete     al
    jmp      L_branch
L_next:
    xor      eax, eax
L_branch:
    mov      rcx, qword ptr [rsp + 48]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 56
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 48]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
standard_token ENDP

; session_shell_restart_token(DWORD current_session, PSID current_user, DWORD *last_error) -> HANDLE
session_shell_restart_token PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 136
    .endprolog
    mov      qword ptr [rsp + 32], r8
    mov      qword ptr [rsp + 40], rdx
    mov      ebx, ecx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 128], rax
    lea      rcx, [s_explorer]
    lea      rdx, [rsp + 64]
    mov      r8d, 16
    call     proc_find
    test     eax, eax
    jle      L_next_2
    dec      eax
    cmp      eax, 15
    mov      r15d, 15
    cmovb    r15d, eax
    inc      r15d
    lea      r14, [rsp + 60]
    mov      rsi, qword ptr [__imp_ProcessIdToSessionId]
    xor      edi, edi
L_test_processidtosessionid_ids:
    mov      ebp, dword ptr [rsp + 4*rdi + 64]
    mov      ecx, ebp
    mov      rdx, r14
    call     rsi
    test     eax, eax
    je       L_loop_int_i_0_i_count_i_int
    cmp      dword ptr [rsp + 60], ebx
    jne      L_loop_int_i_0_i_count_i_int
    mov      ecx, 4096
    xor      edx, edx
    mov      r8d, ebp
    call     qword ptr [__imp_OpenProcess]
    test     rax, rax
    je       L_loop_int_i_0_i_count_i_int
    mov      r12, rax
    mov      rcx, rax
    call     token_user
    test     rax, rax
    je       L_next
    mov      r13, rax
    mov      rcx, qword ptr [rax]
    mov      rdx, qword ptr [rsp + 40]
    call     qword ptr [__imp_EqualSid]
    mov      ebp, eax
    mov      rcx, r13
    call     xfree
    mov      qword ptr [rsp + 48], 0
    test     ebp, ebp
    je       L_do_CloseHandle
    mov      rcx, r12
    mov      edx, 10
    lea      r8, [rsp + 48]
    call     qword ptr [__imp_OpenProcessToken]
    test     eax, eax
    je       L_do_CloseHandle
    mov      rcx, qword ptr [rsp + 48]
    mov      rdx, qword ptr [rsp + 32]
    call     duplicate_standard_token
    mov      r13, rax
    mov      rcx, qword ptr [rsp + 48]
    mov      rbp, qword ptr [__imp_CloseHandle]
    call     rbp
    mov      rcx, r12
    call     rbp
    test     r13, r13
    jne      L_branch
    jmp      L_loop_int_i_0_i_count_i_int
L_next:
    mov      qword ptr [rsp + 48], 0
L_do_CloseHandle:
    mov      rcx, r12
    call     qword ptr [__imp_CloseHandle]
L_loop_int_i_0_i_count_i_int:
    inc      rdi
    cmp      r15, rdi
    jne      L_test_processidtosessionid_ids
L_next_2:
    xor      r13d, r13d
L_branch:
    mov      rax, qword ptr [rsp + 128]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      rax, r13
    add      rsp, 136
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 128]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
session_shell_restart_token ENDP

; proc_append_argument(StrBuf *command_line, const wchar_t *argument)
proc_append_argument PROC FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      rdi, rdx
    mov      rsi, rcx
    cmp      qword ptr [rcx + 8], 0
    je       L_do_wide_find_any
    mov      rcx, rsi
    mov      dx, 32
    call     sb_append_ch
L_do_wide_find_any:
    cmp      word ptr [rdi], 0
    je       L_do_sb_append_ch
    lea      rdx, [s_punctuation]
    mov      rcx, rdi
    call     wide_find_any
    test     rax, rax
    je       L_branch_2
L_do_sb_append_ch:
    mov      rcx, rsi
    mov      dx, 34
    call     sb_append_ch
L_loop_p_l:
    movzx    edx, word ptr [rdi]
    xor      ebx, ebx
L_loop_p_l_2:
    cmp      dx, 92
    jne      L_test_p
    inc      rbx
    movzx    edx, word ptr [rdi + 2]
    add      rdi, 2
    jmp      L_loop_p_l_2
L_test_p:
    test     dx, dx
    je       L_loop_size_t_i_0_i_backslashes
    cmp      dx, 34
    lea      r14, [rbx + rbx + 1]
    cmovne   r14, rbx
    test     r14, r14
    je       L_do_sb_append_ch_3
L_do_sb_append_ch_2:
    mov      rcx, rsi
    mov      dx, 92
    call     sb_append_ch
    dec      r14
    jne      L_do_sb_append_ch_2
    movzx    edx, word ptr [rdi]
L_do_sb_append_ch_3:
    mov      rcx, rsi
    call     sb_append_ch
    add      rdi, 2
    jmp      L_loop_p_l
L_loop_size_t_i_0_i_backslashes:
    ; Backslashes before the closing quote are doubled so the quote still closes.
    add      rbx, rbx
    je       L_branch
L_do_sb_append_ch_4:
    mov      rcx, rsi
    mov      dx, 92
    call     sb_append_ch
    dec      rbx
    jne      L_do_sb_append_ch_4
L_branch:
    mov      rcx, rsi
    mov      dx, 34
    add      rsp, 40
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    jmp      sb_append_ch
L_branch_2:
    mov      rcx, rsi
    mov      rdx, rdi
    add      rsp, 40
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    jmp      sb_append
proc_append_argument ENDP

; proc_split_command_line(const wchar_t *command_line, int *count) -> wchar_t **
proc_split_command_line PROC
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_CommandLineToArgvW]
proc_split_command_line ENDP

; proc_run(const wchar_t *program, const wchar_t *const *arguments, int count, DWORD timeout_ms, bool capture,
; bool kill_on_timeout, ProcResult *result) -> ProcStatus
proc_run PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 344
    movaps   xmmword ptr [rsp + 320], xmm6
    .savexmm128 xmm6, 320
    .endprolog
    mov      edi, r9d
    mov      r9d, r8d
    mov      r8, rdx
    mov      rbx, rcx
    mov      rsi, qword ptr [rsp + 464]
    mov      bpl, byte ptr [rsp + 448]
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 312], rax
    xor      r14d, r14d
    mov      qword ptr [rsi + 16], r14
    xorps    xmm6, xmm6
    movups   xmmword ptr [rsi], xmm6
    lea      rcx, [rsp + 288]
    mov      rdx, rbx
    call     build_command_line
    mov      rax, qword ptr [k_proc_run_inherit+16]
    mov      qword ptr [rsp + 272], rax
    movups   xmm0, xmmword ptr [k_proc_run_inherit]
    movaps   xmmword ptr [rsp + 256], xmm0
    mov      qword ptr [rsp + 248], r14
    mov      qword ptr [rsp + 240], r14
    movaps   xmmword ptr [rsp + 128], xmm6
    mov      qword ptr [rsp + 224], r14
    movaps   xmmword ptr [rsp + 208], xmm6
    movaps   xmmword ptr [rsp + 192], xmm6
    movaps   xmmword ptr [rsp + 176], xmm6
    movaps   xmmword ptr [rsp + 160], xmm6
    movaps   xmmword ptr [rsp + 144], xmm6
    mov      dword ptr [rsp + 128], 104
    mov      qword ptr [rsp + 112], r14
    movaps   xmmword ptr [rsp + 96], xmm6
    mov      r14, -1
    test     bpl, bpl
    je       L_next
    lea      rcx, [rsp + 248]
    lea      rdx, [rsp + 240]
    lea      r8, [rsp + 256]
    xor      r9d, r9d
    call     qword ptr [__imp_CreatePipe]
    test     eax, eax
    je       L_do_sb_free
    mov      rcx, qword ptr [rsp + 248]
    mov      edx, 1
    xor      r8d, r8d
    call     qword ptr [__imp_SetHandleInformation]
    mov      qword ptr [rsp + 48], 0
    mov      dword ptr [rsp + 40], 0
    mov      dword ptr [rsp + 32], 3
    lea      rcx, [s_nul]
    lea      r9, [rsp + 256]
    mov      edx, -2147483648
    mov      r8d, 3
    call     qword ptr [__imp_CreateFileW]
    mov      r14, rax
    mov      dword ptr [rsp + 188], 256
    mov      qword ptr [rsp + 208], rax
    mov      rax, qword ptr [rsp + 240]
    mov      qword ptr [rsp + 216], rax
    mov      qword ptr [rsp + 224], rax
L_next:
    movzx    eax, bpl
    lea      r15, [rsp + 288]
    mov      rdx, qword ptr [r15]
    lea      rcx, [rsp + 96]
    mov      qword ptr [rsp + 72], rcx
    lea      rcx, [rsp + 128]
    mov      qword ptr [rsp + 64], rcx
    movups   xmmword ptr [rsp + 48], xmm6
    mov      dword ptr [rsp + 32], eax
    mov      dword ptr [rsp + 40], 134217728
    mov      rcx, rbx
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_CreateProcessW]
    mov      ebx, eax
    mov      rcx, r15
    call     sb_free
    mov      rcx, qword ptr [rsp + 240]
    test     rcx, rcx
    je       L_do_CloseHandle
    call     qword ptr [__imp_CloseHandle]
L_do_CloseHandle:
    cmp      r14, -1
    je       L_do_CloseHandle_2
    mov      rcx, r14
    call     qword ptr [__imp_CloseHandle]
L_do_CloseHandle_2:
    test     ebx, ebx
    je       L_do_CloseHandle_3
    mov      r15b, byte ptr [rsp + 456]
    mov      rcx, qword ptr [rsp + 104]
    call     qword ptr [__imp_CloseHandle]
    test     bpl, bpl
    je       L_do_WaitForSingleObject
    lea      rbx, [rsp + 88]
    mov      qword ptr [rbx], 0
    call     qword ptr [__imp_GetTickCount64]
    mov      r14, rax
    mov      edi, edi
    mov      r12, qword ptr [__imp_GetTickCount64]
    xor      r13d, r13d
    mov      rbp, qword ptr [__imp_WaitForSingleObject]
    xor      r15b, 1
L_do_drain_pipe:
    mov      rcx, qword ptr [rsp + 248]
    mov      rdx, rsi
    mov      r8, rbx
    call     drain_pipe
    call     r12
    sub      rax, r14
    mov      rdx, rdi
    sub      rdx, rax
    cmp      rdx, 50
    jb       L_test_waitforsingleobject_proc
    mov      edx, 50
L_test_waitforsingleobject_proc:
    cmp      rdi, rax
    cmovbe   edx, r13d
    mov      rcx, qword ptr [rsp + 96]
    call     rbp
    test     eax, eax
    je       L_do_drain_pipe_2
    call     r12
    sub      rax, r14
    cmp      rax, rdi
    setb     cl
    or       cl, r15b
    je       L_do_TerminateProcess
    cmp      rax, rdi
    jb       L_do_drain_pipe
    jmp      L_test_status_proc_ok
L_do_CloseHandle_3:
    mov      rcx, qword ptr [rsp + 248]
    mov      edi, 1
    test     rcx, rcx
    je       L_branch
    call     qword ptr [__imp_CloseHandle]
    jmp      L_branch
L_do_WaitForSingleObject:
    mov      rcx, qword ptr [rsp + 96]
    mov      edx, edi
    call     qword ptr [__imp_WaitForSingleObject]
    xor      edi, edi
    test     eax, eax
    setne    al
    and      r15b, al
    cmp      r15b, 1
    jne      L_test_waitforsingleobject_proc_2
    mov      rcx, qword ptr [rsp + 96]
    mov      edx, 1
    call     qword ptr [__imp_TerminateProcess]
    mov      edi, 2
    jmp      L_do_CloseHandle_4
L_do_sb_free:
    lea      rcx, [rsp + 288]
    call     sb_free
    mov      edi, 1
    jmp      L_branch
L_test_waitforsingleobject_proc_2:
    mov      dil, al
    add      edi, edi
    jmp      L_do_GetExitCodeProcess
L_do_drain_pipe_2:
    mov      rcx, qword ptr [rsp + 248]
    lea      r8, [rsp + 88]
    mov      rdx, rsi
    call     drain_pipe
    xor      edi, edi
    jmp      L_test_status_proc_ok_2
L_do_TerminateProcess:
    mov      rcx, qword ptr [rsp + 96]
    mov      edx, 1
    call     qword ptr [__imp_TerminateProcess]
L_test_status_proc_ok:
    mov      edi, 2
L_test_status_proc_ok_2:
    mov      bpl, byte ptr [rsp + 448]
L_do_GetExitCodeProcess:
    test     edi, edi
    jne      L_do_CloseHandle_4
    mov      rcx, qword ptr [rsp + 96]
    mov      rdx, rsi
    call     qword ptr [__imp_GetExitCodeProcess]
    xor      edi, edi
L_do_CloseHandle_4:
    mov      rcx, qword ptr [rsp + 96]
    call     qword ptr [__imp_CloseHandle]
    mov      rcx, qword ptr [rsp + 248]
    test     rcx, rcx
    je       L_do_xalloc
    call     qword ptr [__imp_CloseHandle]
L_do_xalloc:
    test     bpl, bpl
    je       L_branch
    cmp      qword ptr [rsi + 8], 0
    jne      L_branch
    mov      ecx, 1
    call     xalloc
    mov      qword ptr [rsi + 8], rax
L_branch:
    mov      rax, qword ptr [rsp + 312]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, edi
    movaps   xmm6, xmmword ptr [rsp + 320]
    add      rsp, 344
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 312]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
proc_run ENDP

; build_command_line(StrBuf *command_line, const wchar_t *program, const wchar_t *const *arguments, int count)
build_command_line PROC PRIVATE FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      ebx, r9d
    mov      rsi, r8
    mov      r14, rdx
    mov      rdi, rcx
    call     sb_init
    mov      rcx, rdi
    mov      rdx, r14
    call     proc_append_argument
    test     ebx, ebx
    jle      L_return
    mov      ebx, ebx
    xor      r14d, r14d
L_do_proc_append_argument:
    mov      rdx, qword ptr [rsi + 8*r14]
    mov      rcx, rdi
    call     proc_append_argument
    inc      r14
    cmp      rbx, r14
    jne      L_do_proc_append_argument
L_return:
    add      rsp, 40
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
build_command_line ENDP

; drain_pipe(HANDLE pipe, ProcResult *result, size_t *capacity)
drain_pipe PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 4168
    .endprolog
    mov      rsi, r8
    mov      rdi, rdx
    mov      rbx, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 4160], rax
    xor      r13d, r13d
    lea      rbp, [rsp + 60]
    mov      dword ptr [rbp], r13d
    mov      dword ptr [rsp + 56], r13d
    mov      qword ptr [rsp + 32], rbp
    mov      qword ptr [rsp + 40], 0
    xor      edx, edx
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_PeekNamedPipe]
    test     eax, eax
    setne    al
    mov      r8d, dword ptr [rbp]
    test     r8d, r8d
    setne    cl
    and      cl, al
    cmp      cl, 1
    jne      L_branch_2
    lea      r15, [rsp + 56]
    mov      r14, qword ptr [__imp_PeekNamedPipe]
L_test_result_output_length_max:
    mov      rdx, qword ptr [rdi + 16]
    cmp      rdx, 16777216
    jb       L_test_take_max_capture_result
    ; Keep draining the pipe so the child never blocks on a full buffer, without growing memory forever.
    mov      eax, 4096
    cmp      r8d, eax
    cmovae   r8d, eax
    mov      qword ptr [rsp + 32], 0
    mov      rcx, rbx
    lea      rdx, [rsp + 64]
    mov      r9, r15
    call     qword ptr [__imp_ReadFile]
    test     eax, eax
    je       L_branch_2
    cmp      dword ptr [rsp + 56], 0
    je       L_branch_2
    jmp      L_branch
L_test_take_max_capture_result:
    mov      eax, r8d
    mov      r12d, 16777216
    sub      r12, rdx
    cmp      r12, rax
    cmovae   r12, rax
    lea      rax, [r12 + rdx]
    cmp      rax, qword ptr [rsi]
    jae      L_do_xrealloc
    mov      rax, qword ptr [rdi + 8]
    jmp      L_do_ReadFile
L_do_xrealloc:
    lea      rdx, [2*rax + 2]
    mov      qword ptr [rsi], rdx
    mov      rcx, qword ptr [rdi + 8]
    call     xrealloc
    mov      qword ptr [rdi + 8], rax
    mov      rdx, qword ptr [rdi + 16]
L_do_ReadFile:
    add      rdx, rax
    mov      qword ptr [rsp + 32], 0
    mov      rcx, rbx
    mov      r8d, r12d
    mov      r9, r15
    call     qword ptr [__imp_ReadFile]
    test     eax, eax
    je       L_branch_2
    mov      eax, dword ptr [rsp + 56]
    test     eax, eax
    je       L_branch_2
    add      rax, qword ptr [rdi + 16]
    mov      qword ptr [rdi + 16], rax
    mov      rcx, qword ptr [rdi + 8]
    mov      byte ptr [rcx + rax], 0
L_branch:
    mov      dword ptr [rsp + 60], r13d
    mov      dword ptr [rsp + 56], r13d
    mov      qword ptr [rsp + 32], rbp
    mov      qword ptr [rsp + 40], 0
    mov      rcx, rbx
    xor      edx, edx
    xor      r8d, r8d
    xor      r9d, r9d
    call     r14
    test     eax, eax
    je       L_branch_2
    mov      r8d, dword ptr [rsp + 60]
    test     r8d, r8d
    jne      L_test_result_output_length_max
L_branch_2:
    mov      rax, qword ptr [rsp + 4160]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 4168
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 4160]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
drain_pipe ENDP

; proc_restart_task_xml(StrBuf *xml, const wchar_t *sid, const wchar_t *program, const wchar_t *const
; *arguments, int count, const wchar_t *directory) -> bool
proc_restart_task_xml PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 72
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 64], rax
    test     rdx, rdx
    je       L_next
    mov      rdi, r8
    xor      ebx, ebx
    test     r8, r8
    je       L_branch
    mov      r14, rdx
    cmp      word ptr [rdx], 0
    je       L_branch
    cmp      word ptr [rdi], 0
    je       L_next
    mov      r15, r9
    mov      rsi, rcx
    mov      rcx, r14
    call     str_has_control
    test     al, al
    jne      L_next
    mov      rcx, rdi
    call     str_has_control
    test     al, al
    je       L_do_str_has_control
L_next:
    xor      ebx, ebx
L_branch:
    mov      rax, qword ptr [rsp + 64]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebx
    add      rsp, 72
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_do_str_has_control:
    mov      rbx, qword ptr [rsp + 184]
    test     rbx, rbx
    je       L_do_sb_init
    cmp      word ptr [rbx], 0
    je       L_do_sb_init
    mov      rcx, rbx
    call     str_has_control
    test     al, al
    jne      L_next
L_do_sb_init:
    mov      ebp, dword ptr [rsp + 176]
    lea      rcx, [rsp + 40]
    call     sb_init
    test     ebp, ebp
    jle      L_do_sb_append
    mov      r13d, ebp
    xor      ebp, ebp
    lea      r12, [rsp + 40]
L_do_str_has_control_2:
    test     r15, r15
    je       L_next_2
    mov      rcx, qword ptr [r15 + 8*rbp]
    test     rcx, rcx
    je       L_next_2
    call     str_has_control
    test     al, al
    jne      L_next_2
    mov      rdx, qword ptr [r15 + 8*rbp]
    mov      rcx, r12
    call     proc_append_argument
    inc      rbp
    cmp      r13, rbp
    jne      L_do_str_has_control_2
L_do_sb_append:
    lea      rdx, [s_xml_version_1_0_encoding_utf_16_task_version_1]
    mov      rcx, rsi
    call     sb_append
    lea      rdx, [s_userid]
    mov      rcx, rsi
    mov      r8, r14
    call     append_xml_element
    lea      rdx, [s_logontype_interactivetoken_logontype_runlevel_l]
    mov      rcx, rsi
    call     sb_append
    lea      rdx, [s_command]
    mov      rcx, rsi
    mov      r8, rdi
    call     append_xml_element
    cmp      qword ptr [rsp + 48], 0
    je       L_do_append_xml_element
    mov      r8, qword ptr [rsp + 40]
    lea      rdx, [s_arguments]
    mov      rcx, rsi
    call     append_xml_element
L_do_append_xml_element:
    test     rbx, rbx
    je       L_do_sb_append_2
    cmp      word ptr [rbx], 0
    je       L_do_sb_append_2
    lea      rdx, [s_workingdirectory]
    mov      rcx, rsi
    mov      r8, rbx
    call     append_xml_element
L_do_sb_append_2:
    lea      rdx, [s_exec_actions_task]
    mov      rcx, rsi
    call     sb_append
    mov      bl, 1
    jmp      L_do_sb_free
L_next_2:
    xor      ebx, ebx
L_do_sb_free:
    lea      rcx, [rsp + 40]
    call     sb_free
    jmp      L_branch
L_cookie_error:
    mov      rcx, qword ptr [rsp + 64]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
proc_restart_task_xml ENDP

; append_xml_element(StrBuf *xml, const wchar_t *name, const wchar_t *text)
append_xml_element PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rsi, r8
    mov      rdi, rdx
    mov      rbx, rcx
    lea      rdx, [s_s]
    mov      r8, rdi
    call     sb_appendf
    mov      rcx, rbx
    mov      rdx, rsi
    call     xml_escape
    lea      rdx, [s_s_2]
    mov      rcx, rbx
    mov      r8, rdi
    call     sb_appendf
    nop
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    ret
append_xml_element ENDP

; proc_restart(HANDLE token, const wchar_t *program, const wchar_t *const *arguments, int count, const wchar_t
; *directory, wchar_t *detail, size_t detail_cap) -> bool
proc_restart PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 520
    .endprolog
    mov      r12d, r9d
    mov      r14, r8
    mov      rbx, rdx
    mov      r15, rcx
    mov      rsi, qword ptr [rsp + 640]
    mov      rdi, qword ptr [rsp + 632]
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 512], rax
    test     rdi, rdi
    sete     al
    test     rsi, rsi
    sete     bpl
    or       bpl, al
    jne      L_do_standard_token
    mov      word ptr [rdi], 0
L_do_standard_token:
    test     rbx, rbx
    je       L_test_detail_detail_cap
    cmp      word ptr [rbx], 0
    je       L_test_detail_detail_cap
    mov      rcx, r15
    call     standard_token
    test     al, al
    je       L_test_detail_detail_cap_2
    test     r15, r15
    mov      dword ptr [rsp + 92], r12d
    je       L_next
    mov      rcx, r15
    call     token_user_from_token
    mov      r12, rax
    jmp      L_do_GetCurrentProcess
L_test_detail_detail_cap:
    test     bpl, bpl
    jne      L_next_2
    lea      r8, [s_missing_executable_path]
    jmp      L_do_str_copy
L_test_detail_detail_cap_2:
    test     bpl, bpl
    jne      L_next_2
    lea      r8, [s_no_standard_user_token]
    jmp      L_do_str_copy
L_next:
    xor      r12d, r12d
L_do_GetCurrentProcess:
    call     qword ptr [__imp_GetCurrentProcess]
    mov      rcx, rax
    call     token_user
    mov      r13, rax
    test     r12, r12
    setne    al
    test     r13, r13
    setne    cl
    and      cl, al
    cmp      cl, 1
    jne      L_do_xfree
    mov      rdx, qword ptr [r13]
    mov      rcx, qword ptr [r12]
    call     qword ptr [__imp_EqualSid]
    mov      esi, eax
    mov      rcx, r12
    call     xfree
    mov      rcx, r13
    call     xfree
    test     esi, esi
    mov      rsi, qword ptr [rsp + 640]
    je       L_test_detail_detail_cap_3
    mov      rcx, rbx
    call     file_exists
    test     al, al
    je       L_test_detail_detail_cap_4
    mov      r12, qword ptr [rsp + 624]
    lea      rcx, [rsp + 232]
    mov      rdx, rbx
    mov      r8, r14
    mov      r13d, dword ptr [rsp + 92]
    mov      r9d, r13d
    call     build_command_line
    xorps    xmm0, xmm0
    movaps   xmmword ptr [rsp + 128], xmm0
    xor      eax, eax
    mov      qword ptr [rsp + 224], rax
    movaps   xmmword ptr [rsp + 208], xmm0
    movaps   xmmword ptr [rsp + 192], xmm0
    movaps   xmmword ptr [rsp + 176], xmm0
    movaps   xmmword ptr [rsp + 160], xmm0
    movaps   xmmword ptr [rsp + 144], xmm0
    mov      dword ptr [rsp + 128], 104
    mov      qword ptr [rsp + 112], rax
    movaps   xmmword ptr [rsp + 96], xmm0
    call     is_administrator
    test     al, al
    jne      L_do_enable_privilege
    lea      rsi, [rsp + 256]
    mov      qword ptr [rsi], 0
    call     qword ptr [__imp_GetCurrentProcess]
    mov      rcx, rax
    mov      edx, 8
    mov      r8, rsi
    call     qword ptr [__imp_OpenProcessToken]
    test     eax, eax
    je       L_next_3
    mov      rcx, qword ptr [rsp + 256]
    call     standard_token
    mov      esi, eax
    mov      rcx, qword ptr [rsp + 256]
    call     qword ptr [__imp_CloseHandle]
    test     sil, sil
    mov      rsi, qword ptr [rsp + 640]
    je       L_do_enable_privilege
    mov      rdx, qword ptr [rsp + 232]
    lea      rax, [rsp + 96]
    mov      qword ptr [rsp + 72], rax
    lea      rax, [rsp + 128]
    mov      qword ptr [rsp + 64], rax
    mov      qword ptr [rsp + 56], r12
    mov      qword ptr [rsp + 48], 0
    mov      dword ptr [rsp + 40], 134217728
    mov      dword ptr [rsp + 32], 0
    mov      rcx, rbx
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_CreateProcessW]
    test     eax, eax
    jne      L_do_sb_free
    call     qword ptr [__imp_GetLastError]
    mov      ebx, eax
    lea      rcx, [rsp + 232]
    call     sb_free
    test     bpl, bpl
    jne      L_next_2
    lea      r8, [s_error_lu]
    mov      rcx, rdi
    mov      rdx, rsi
    mov      r9d, ebx
    call     str_fmt
    jmp      L_next_2
L_do_xfree:
    mov      rcx, r12
    call     xfree
    mov      rcx, r13
    call     xfree
L_test_detail_detail_cap_3:
    test     bpl, bpl
    jne      L_next_2
    lea      r8, [s_token_belongs_to_a_different_user]
L_do_str_copy:
    mov      rcx, rdi
    mov      rdx, rsi
    call     str_copy
L_next_2:
    xor      ebx, ebx
L_branch:
    mov      rax, qword ptr [rsp + 512]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebx
    add      rsp, 520
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_test_detail_detail_cap_4:
    test     bpl, bpl
    jne      L_next_2
    lea      r8, [s_executable_not_found]
    jmp      L_do_str_copy
L_next_3:
    mov      rsi, qword ptr [rsp + 640]
L_do_enable_privilege:
    call     enable_privilege
    mov      r9, qword ptr [rsp + 232]
    lea      rax, [rsp + 96]
    mov      qword ptr [rsp + 64], rax
    lea      rax, [rsp + 128]
    mov      qword ptr [rsp + 56], rax
    mov      qword ptr [rsp + 48], r12
    mov      qword ptr [rsp + 40], 0
    mov      dword ptr [rsp + 32], 134217728
    mov      rcx, r15
    xor      edx, edx
    mov      r8, rbx
    call     qword ptr [__imp_CreateProcessWithTokenW]
    test     eax, eax
    je       L_do_GetLastError
L_do_sb_free:
    lea      rcx, [rsp + 232]
    call     sb_free
    mov      rcx, qword ptr [rsp + 104]
    mov      rsi, qword ptr [__imp_CloseHandle]
    call     rsi
    mov      rcx, qword ptr [rsp + 96]
    call     rsi
    mov      bl, 1
    jmp      L_branch
L_do_GetLastError:
    call     qword ptr [__imp_GetLastError]
    mov      dword ptr [rsp + 88], eax
    lea      rcx, [rsp + 232]
    call     sb_free
    mov      r15d, r13d
    lea      r13, [rsp + 256]
    ; Fall back to a one-shot LeastPrivilege interactive task if Secondary Logon is unavailable.
    mov      r8d, 256
    mov      rcx, r13
    xor      edx, edx
    call     fill_bytes
    mov      qword ptr [rsp + 32], r13
    mov      rcx, rbx
    mov      rdx, r14
    mov      r8d, r15d
    mov      r9, r12
    call     restart_via_task
    mov      ebx, eax
    or       bpl, al
    jne      L_branch
    cmp      word ptr [rsp + 256], 0
    lea      rax, [s_task_fallback_failed]
    cmove    r13, rax
    mov      qword ptr [rsp + 32], r13
    lea      r8, [s_token_launch_error_lu_s]
    mov      rcx, rdi
    mov      rdx, rsi
    mov      r9d, dword ptr [rsp + 88]
    call     str_fmt
    jmp      L_branch
L_cookie_error:
    mov      rcx, qword ptr [rsp + 512]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
proc_restart ENDP

; is_administrator(void) -> bool
is_administrator PROC FRAME
    push_nv  rsi
    frame_space 128
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 120], rax
    lea      r9, [rsp + 48]
    mov      dword ptr [r9], 68
    mov      dword ptr [rsp + 44], 0
    xor      esi, esi
    lea      r8, [rsp + 52]
    mov      ecx, 26
    xor      edx, edx
    call     qword ptr [__imp_CreateWellKnownSid]
    test     eax, eax
    je       L_branch
    xor      esi, esi
    lea      rdx, [rsp + 52]
    lea      r8, [rsp + 44]
    xor      ecx, ecx
    call     qword ptr [__imp_CheckTokenMembership]
    test     eax, eax
    je       L_branch
    cmp      dword ptr [rsp + 44], 0
    setne    sil
L_branch:
    mov      rax, qword ptr [rsp + 120]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, esi
    add      rsp, 128
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 120]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
is_administrator ENDP

; enable_privilege(const wchar_t *name)
enable_privilege PROC PRIVATE FRAME
    frame_space 88
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 80], rax
    call     qword ptr [__imp_GetCurrentProcess]
    lea      r8, [rsp + 56]
    mov      rcx, rax
    mov      edx, 40
    call     qword ptr [__imp_OpenProcessToken]
    test     eax, eax
    je       L_branch
    lea      r8, [rsp + 68]
    lea      rdx, [s_seimpersonateprivilege]
    xor      ecx, ecx
    call     qword ptr [__imp_LookupPrivilegeValueW]
    test     eax, eax
    je       L_do_CloseHandle
    lea      r8, [rsp + 64]
    mov      dword ptr [r8], 1
    mov      dword ptr [r8 + 12], 2
    mov      rcx, qword ptr [rsp + 56]
    xorps    xmm0, xmm0
    movups   xmmword ptr [rsp + 32], xmm0
    xor      edx, edx
    mov      r9d, 16
    call     qword ptr [__imp_AdjustTokenPrivileges]
L_do_CloseHandle:
    mov      rcx, qword ptr [rsp + 56]
    call     qword ptr [__imp_CloseHandle]
L_branch:
    mov      rax, qword ptr [rsp + 80]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 88
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 80]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
enable_privilege ENDP

; restart_via_task(const wchar_t *program, const wchar_t *const *arguments, int count, const wchar_t
; *directory, wchar_t *detail, size_t detail_cap) -> bool
restart_via_task PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 6088
    .endprolog
    mov      r14, r9
    mov      ebp, r8d
    mov      rdi, rdx
    mov      rbx, rcx
    mov      rsi, qword ptr [rsp + 6192]
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 6080], rax
    lea      rcx, [rsp + 4304]
    mov      r8d, 520
    xor      edx, edx
    call     fill_bytes
    lea      rcx, [rsp + 5680]
    mov      edx, 200
    call     current_user_sid
    test     al, al
    je       L_branch
    lea      r15, [rsp + 80]
    mov      rcx, r15
    call     sb_init
    mov      qword ptr [rsp + 40], r14
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [rsp + 5680]
    mov      rcx, r15
    mov      r8, rbx
    mov      r9, rdi
    call     proc_restart_task_xml
    test     al, al
    je       L_do_sb_free
    ; schtasks.exe requires UTF-16LE with a byte order mark.
    lea      rbx, [rsp + 80]
    mov      rax, qword ptr [rbx + 8]
    lea      r14, [2*rax + 2]
    mov      rcx, r14
    call     xalloc
    mov      rdi, rax
    mov      word ptr [rax], -257
    lea      rcx, [rax + 2]
    mov      rdx, qword ptr [rbx]
    mov      r8, qword ptr [rbx + 8]
    add      r8, r8
    call     copy_bytes
    mov      rcx, rbx
    call     sb_free
    lea      rdx, [rsp + 4824]
    mov      ecx, 260
    call     qword ptr [__imp_GetTempPathW]
    test     eax, eax
    je       L_do_xfree
    lea      rdx, [s_mcu]
    lea      rcx, [rsp + 4824]
    lea      r9, [rsp + 4304]
    xor      r8d, r8d
    call     qword ptr [__imp_GetTempFileNameW]
    test     eax, eax
    je       L_do_xfree
    lea      rbx, [rsp + 4304]
    mov      rcx, rbx
    mov      rdx, rdi
    mov      r8, r14
    call     file_write_all
    mov      ebp, eax
    mov      rcx, rdi
    call     xfree
    test     bpl, bpl
    je       L_do_DeleteFileW
    lea      r14, [rsp + 5600]
    mov      edx, 40
    mov      rcx, r14
    call     new_guid_text
    lea      r8, [s_media_center_updater_restart_s]
    lea      rdi, [rsp + 5344]
    mov      edx, 128
    mov      rcx, rdi
    mov      r9, r14
    call     str_fmt
    lea      r14, [rsp + 2256]
    mov      edx, 1024
    mov      rcx, r14
    call     folder_system
    lea      r9, [s_schtasks_exe]
    lea      r15, [rsp + 208]
    mov      edx, 1024
    mov      rcx, r15
    mov      r8, r14
    call     path_join
    lea      rax, [s_create]
    lea      rdx, [rsp + 160]
    mov      qword ptr [rdx], rax
    lea      r14, [s_tn]
    mov      qword ptr [rdx + 8], r14
    mov      qword ptr [rdx + 16], rdi
    lea      rax, [s_xml]
    mov      qword ptr [rdx + 24], rax
    mov      qword ptr [rdx + 32], rbx
    lea      r12, [s_f]
    mov      qword ptr [rdx + 40], r12
    lea      r13, [rsp + 56]
    mov      qword ptr [rsp + 48], r13
    mov      byte ptr [rsp + 40], 1
    mov      byte ptr [rsp + 32], 0
    mov      rcx, r15
    mov      r8d, 6
    mov      r9d, 15000
    call     proc_run
    mov      ebp, eax
    mov      rcx, rbx
    call     qword ptr [__imp_DeleteFileW]
    mov      r9d, dword ptr [r13]
    mov      eax, ebp
    or       eax, r9d
    je       L_next_3
    cmp      ebp, 2
    jne      L_test_status_proc_ok_result_ex
    lea      r8, [s_task_create_timed_out]
    jmp      L_do_str_copy
L_branch:
    lea      r8, [s_user_sid_unavailable]
    jmp      L_do_str_copy
L_do_sb_free:
    lea      rcx, [rsp + 80]
    call     sb_free
    lea      r8, [s_task_xml_invalid]
    jmp      L_do_str_copy
L_do_xfree:
    mov      rcx, rdi
    call     xfree
L_do_DeleteFileW:
    cmp      word ptr [rsp + 4304], 0
    je       L_next
    lea      rcx, [rsp + 4304]
    call     qword ptr [__imp_DeleteFileW]
L_next:
    lea      r8, [s_temp_xml_write_failed]
L_do_str_copy:
    mov      edx, 128
    mov      rcx, rsi
    call     str_copy
L_next_2:
    xor      ebx, ebx
L_branch_2:
    mov      rax, qword ptr [rsp + 6080]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebx
    add      rsp, 6088
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_next_3:
    lea      rax, [s_run]
    lea      rdx, [rsp + 136]
    mov      qword ptr [rdx], rax
    mov      qword ptr [rdx + 8], r14
    mov      qword ptr [rdx + 16], rdi
    mov      qword ptr [rsp + 48], r13
    mov      byte ptr [rsp + 40], 1
    mov      byte ptr [rsp + 32], 0
    lea      rcx, [rsp + 208]
    mov      r8d, 3
    mov      r9d, 15000
    call     proc_run
    mov      r9d, dword ptr [rsp + 56]
    mov      ecx, eax
    or       ecx, r9d
    sete     bl
    jne      L_test_status_proc_timed_out
    ; Let Task Scheduler finish launching the action before removing the one-shot registration.
    mov      ecx, 500
    call     qword ptr [__imp_Sleep]
    jmp      L_next_4
L_test_status_proc_ok_result_ex:
    test     ebp, ebp
    je       L_do_str_fmt
    lea      r8, [s_schtasks_could_not_start]
    jmp      L_do_str_copy
L_test_status_proc_timed_out:
    test     eax, eax
    je       L_do_str_fmt_2
    cmp      eax, 2
    jne      L_test_status_proc_ok
    lea      r8, [s_task_run_timed_out]
    jmp      L_do_str_copy_2
L_do_str_fmt:
    lea      r8, [s_task_create_exit_lu]
    mov      edx, 128
    mov      rcx, rsi
    call     str_fmt
    jmp      L_next_2
L_do_str_fmt_2:
    lea      r8, [s_task_run_exit_lu]
    mov      edx, 128
    mov      rcx, rsi
    call     str_fmt
    jmp      L_next_4
L_test_status_proc_ok:
    lea      r8, [s_task_run_could_not_start]
L_do_str_copy_2:
    mov      edx, 128
    mov      rcx, rsi
    call     str_copy
L_next_4:
    lea      rax, [s_delete]
    lea      rdx, [rsp + 104]
    mov      qword ptr [rdx], rax
    mov      qword ptr [rdx + 8], r14
    mov      qword ptr [rdx + 16], rdi
    mov      qword ptr [rdx + 24], r12
    mov      qword ptr [rsp + 48], r13
    mov      byte ptr [rsp + 40], 1
    mov      byte ptr [rsp + 32], 0
    lea      rcx, [rsp + 208]
    mov      r8d, 4
    mov      r9d, 15000
    call     proc_run
    jmp      L_branch_2
L_cookie_error:
    mov      rcx, qword ptr [rsp + 6080]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
restart_via_task ENDP

; installer_lock(const wchar_t *name) -> HANDLE
installer_lock PROC FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    mov      r8, rcx
    ; The object's lifetime, not thread ownership, is the lock. Only the first creator can proceed.
    xor      esi, esi
    xor      ecx, ecx
    xor      edx, edx
    call     qword ptr [__imp_CreateMutexW]
    test     rax, rax
    je       L_return
    mov      rdi, rax
    call     qword ptr [__imp_GetLastError]
    cmp      eax, 183
    jne      L_next
    mov      rcx, rdi
    call     qword ptr [__imp_CloseHandle]
    xor      esi, esi
    jmp      L_return
L_next:
    mov      rsi, rdi
L_return:
    mov      rax, rsi
    add      rsp, 40
    pop      rdi
    pop      rsi
    ret
installer_lock ENDP

; proc_install(HANDLE lock, const wchar_t *program, const wchar_t *const *arguments, int count, const wchar_t
; *directory, DWORD timeout_ms, DWORD *exit_code) -> ProcStatus
proc_install PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 296
    movaps   xmmword ptr [rsp + 272], xmm6
    .savexmm128 xmm6, 272
    .endprolog
    mov      r15d, r9d
    mov      r12, r8
    mov      r14, rdx
    mov      r13, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 264], rax
    ; Give setup only its own copy of the lock. Its last handle closes automatically when setup exits.
    mov      qword ptr [rsp + 256], 0
    call     qword ptr [__imp_GetCurrentProcess]
    mov      edi, 1
    test     r13, r13
    je       L_branch_2
    cmp      dword ptr [rsp + 408], 0
    setne    cl
    cmp      qword ptr [rsp + 416], 0
    sete     dl
    test     cl, dl
    jne      L_branch_2
    mov      dword ptr [rsp + 48], 0
    mov      dword ptr [rsp + 40], 1
    mov      dword ptr [rsp + 32], 1048576
    lea      rsi, [rsp + 256]
    mov      rcx, rax
    mov      rdx, r13
    mov      r8, rax
    mov      r9, rsi
    call     qword ptr [__imp_DuplicateHandle]
    test     eax, eax
    je       L_branch_2
    xorps    xmm6, xmm6
    movaps   xmmword ptr [rsp + 144], xmm6
    movaps   xmmword ptr [rsp + 224], xmm6
    movaps   xmmword ptr [rsp + 208], xmm6
    movaps   xmmword ptr [rsp + 192], xmm6
    movaps   xmmword ptr [rsp + 176], xmm6
    movaps   xmmword ptr [rsp + 160], xmm6
    xor      eax, eax
    mov      qword ptr [rsp + 240], rax
    mov      dword ptr [rsp + 144], 112
    mov      qword ptr [rsp + 128], rax
    movaps   xmmword ptr [rsp + 112], xmm6
    lea      rbx, [rsp + 104]
    mov      qword ptr [rbx], rax
    mov      rbp, qword ptr [__imp_InitializeProcThreadAttributeList]
    mov      edi, 1
    xor      ecx, ecx
    mov      edx, 1
    xor      r8d, r8d
    mov      r9, rbx
    call     rbp
    mov      rcx, qword ptr [rbx]
    call     xmalloc
    mov      r13, rax
    mov      qword ptr [rsp + 248], rax
    mov      rcx, rax
    mov      edx, 1
    xor      r8d, r8d
    mov      r9, rbx
    call     rbp
    test     eax, eax
    je       L_do_xfree
    movups   xmmword ptr [rsp + 40], xmm6
    mov      qword ptr [rsp + 32], 8
    lea      rsi, [rsp + 256]
    mov      r8d, 131074
    mov      rcx, r13
    xor      edx, edx
    mov      r9, rsi
    call     qword ptr [__imp_UpdateProcThreadAttribute]
    test     eax, eax
    je       L_do_DeleteProcThreadAttributeList
    mov      rdi, qword ptr [rsp + 400]
    lea      rbx, [rsp + 80]
    mov      rcx, rbx
    mov      rdx, r14
    mov      r8, r12
    mov      r9d, r15d
    call     build_command_line
    mov      rdx, qword ptr [rbx]
    lea      rsi, [rsp + 112]
    mov      qword ptr [rsp + 72], rsi
    lea      r15, [rsp + 144]
    mov      qword ptr [rsp + 64], r15
    mov      qword ptr [rsp + 56], rdi
    mov      qword ptr [rsp + 48], 0
    mov      dword ptr [rsp + 40], 134742016
    mov      dword ptr [rsp + 32], 1
    xor      edi, edi
    mov      rcx, r14
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_CreateProcessW]
    mov      r14d, eax
    mov      rcx, rbx
    call     sb_free
    mov      rcx, qword ptr [r15 + 104]
    call     qword ptr [__imp_DeleteProcThreadAttributeList]
    mov      rcx, qword ptr [r15 + 104]
    call     xfree
    mov      rcx, qword ptr [rsp + 256]
    call     qword ptr [__imp_CloseHandle]
    test     r14d, r14d
    je       L_test_started
    mov      rcx, qword ptr [rsp + 120]
    call     qword ptr [__imp_CloseHandle]
    mov      edx, dword ptr [rsp + 408]
    test     edx, edx
    je       L_do_CloseHandle
    mov      rcx, qword ptr [rsp + 112]
    call     qword ptr [__imp_WaitForSingleObject]
    test     eax, eax
    je       L_do_GetExitCodeProcess
L_branch:
    mov      edi, 2
    jmp      L_do_CloseHandle
L_do_xfree:
    mov      rcx, r13
    call     xfree
    jmp      L_do_CloseHandle
L_do_DeleteProcThreadAttributeList:
    mov      rcx, r13
    call     qword ptr [__imp_DeleteProcThreadAttributeList]
    mov      rcx, r13
    call     xfree
    mov      edi, 1
L_do_CloseHandle:
    mov      rcx, qword ptr [rsi]
    call     qword ptr [__imp_CloseHandle]
L_branch_2:
    mov      rax, qword ptr [rsp + 264]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, edi
    movaps   xmm6, xmmword ptr [rsp + 272]
    add      rsp, 296
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_test_started:
    mov      edi, 1
    jmp      L_branch_2
L_do_GetExitCodeProcess:
    mov      rcx, qword ptr [rsp + 112]
    mov      rdx, qword ptr [rsp + 416]
    call     qword ptr [__imp_GetExitCodeProcess]
    test     eax, eax
    je       L_branch
    jmp      L_do_CloseHandle
L_cookie_error:
    mov      rcx, qword ptr [rsp + 264]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
proc_install ENDP

; current_user_sid(wchar_t *dst, size_t cap) -> bool
current_user_sid PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 48
    .endprolog
    mov      rdi, rdx
    mov      rbx, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 40], rax
    call     qword ptr [__imp_GetCurrentProcess]
    mov      rcx, rax
    call     token_user
    mov      rsi, rax
    mov      qword ptr [rsp + 32], 0
    test     rax, rax
    je       L_next
    mov      rcx, qword ptr [rsi]
    lea      rdx, [rsp + 32]
    call     ConvertSidToStringSidW
    test     eax, eax
    je       L_next
    mov      r8, qword ptr [rsp + 32]
    mov      rcx, rbx
    mov      rdx, rdi
    call     str_copy
    mov      rcx, qword ptr [rsp + 32]
    call     qword ptr [__imp_LocalFree]
    mov      dil, 1
    jmp      L_do_xfree
L_next:
    xor      edi, edi
L_do_xfree:
    mov      rcx, rsi
    call     xfree
    mov      rax, qword ptr [rsp + 40]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, edi
    add      rsp, 48
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 40]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
current_user_sid ENDP

; service_state(const wchar_t *name) -> DWORD
service_state PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 80
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 72], rax
    lea      r8, [rsp + 64]
    mov      edx, 4
    call     open_service
    test     rax, rax
    je       L_next
    mov      rdi, rax
    lea      rdx, [rsp + 36]
    mov      rcx, rax
    call     qword ptr [__imp_QueryServiceStatus]
    mov      esi, eax
    test     eax, eax
    je       L_branch
    mov      esi, dword ptr [rsp + 40]
L_branch:
    mov      rbx, qword ptr [__imp_CloseServiceHandle]
    mov      rcx, rdi
    call     rbx
    mov      rcx, qword ptr [rsp + 64]
    call     rbx
    jmp      L_branch_2
L_next:
    xor      esi, esi
L_branch_2:
    mov      rax, qword ptr [rsp + 72]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, esi
    add      rsp, 80
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 72]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
service_state ENDP

; open_service(const wchar_t *name, DWORD access, SC_HANDLE *manager) -> SC_HANDLE
open_service PROC PRIVATE FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      rsi, r8
    test     rcx, rcx
    je       L_next
    mov      r14, rcx
    cmp      word ptr [rcx], 0
    je       L_next
    mov      edi, edx
    xor      ebx, ebx
    xor      ecx, ecx
    xor      edx, edx
    mov      r8d, 1
    call     qword ptr [__imp_OpenSCManagerW]
    mov      qword ptr [rsi], rax
    test     rax, rax
    je       L_return
    mov      rcx, rax
    mov      rdx, r14
    mov      r8d, edi
    call     qword ptr [__imp_OpenServiceW]
    mov      rbx, rax
    test     rax, rax
    jne      L_return
    call     qword ptr [__imp_GetLastError]
    mov      edi, eax
    mov      rcx, qword ptr [rsi]
    call     qword ptr [__imp_CloseServiceHandle]
    mov      qword ptr [rsi], 0
    mov      ecx, edi
    call     qword ptr [__imp_SetLastError]
    jmp      L_next_2
L_next:
    mov      qword ptr [rsi], 0
L_next_2:
    xor      ebx, ebx
L_return:
    mov      rax, rbx
    add      rsp, 40
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
open_service ENDP

; service_wait_state(const wchar_t *name, DWORD desired_state, DWORD timeout_ms, DWORD poll_ms) -> bool
service_wait_state PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 88
    .endprolog
    mov      edi, r9d
    mov      ebx, r8d
    mov      ebp, edx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 80], rax
    lea      r8, [rsp + 72]
    mov      edx, 4
    call     open_service
    test     rax, rax
    je       L_test_service
    mov      rsi, rax
    call     qword ptr [__imp_GetTickCount64]
    mov      r15, rax
    lea      rdx, [rsp + 44]
    mov      rcx, rsi
    call     qword ptr [__imp_QueryServiceStatus]
    test     eax, eax
    je       L_next
    mov      r13d, ebx
    mov      r12, qword ptr [__imp_QueryServiceStatus]
L_do_GetTickCount64:
    cmp      dword ptr [rsp + 48], ebp
    sete     r14b
    je       L_next_2
    call     qword ptr [__imp_GetTickCount64]
    sub      rax, r15
    cmp      rax, r13
    jae      L_next_2
    mov      ecx, ebx
    sub      ecx, eax
    cmp      ecx, edi
    cmovae   ecx, edi
    call     qword ptr [__imp_Sleep]
    mov      rcx, rsi
    lea      rdx, [rsp + 44]
    call     r12
    test     eax, eax
    jne      L_do_GetTickCount64
    jmp      L_next_2
L_test_service:
    xor      r14d, r14d
    jmp      L_branch
L_next:
    xor      r14d, r14d
L_next_2:
    mov      rdi, qword ptr [__imp_CloseServiceHandle]
    mov      rcx, rsi
    call     rdi
    mov      rcx, qword ptr [rsp + 72]
    call     rdi
L_branch:
    mov      rax, qword ptr [rsp + 80]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, r14d
    add      rsp, 88
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 80]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
service_wait_state ENDP

; service_stop(const wchar_t *name) -> DWORD
service_stop PROC FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 88
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 80], rax
    lea      r8, [rsp + 72]
    mov      edx, 32
    call     open_service
    test     rax, rax
    je       L_do_GetLastError
    mov      rdi, rax
    lea      r8, [rsp + 44]
    mov      rcx, rax
    mov      edx, 1
    call     qword ptr [__imp_ControlService]
    xor      esi, esi
    mov      ebx, 0
    test     eax, eax
    jne      L_next
    call     qword ptr [__imp_GetLastError]
    mov      ebx, eax
L_next:
    mov      r14, qword ptr [__imp_CloseServiceHandle]
    mov      rcx, rdi
    call     r14
    mov      rcx, qword ptr [rsp + 72]
    call     r14
    cmp      ebx, 1062
    cmovne   esi, ebx
L_branch:
    mov      rax, qword ptr [rsp + 80]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, esi
    add      rsp, 88
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_do_GetLastError:
    call     qword ptr [__imp_GetLastError]
    test     eax, eax
    je       L_branch_2
    mov      rax, qword ptr [rsp + 80]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 88
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_GetLastError]
L_branch_2:
    mov      esi, 1060
    jmp      L_branch
L_cookie_error:
    mov      rcx, qword ptr [rsp + 80]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
service_stop ENDP

; service_start(const wchar_t *name) -> DWORD
service_start PROC FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 56
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 48], rax
    lea      r8, [rsp + 40]
    mov      edx, 16
    call     open_service
    test     rax, rax
    je       L_do_GetLastError
    mov      rdi, rax
    xor      esi, esi
    mov      rcx, rax
    xor      edx, edx
    xor      r8d, r8d
    call     qword ptr [__imp_StartServiceW]
    mov      ebx, 0
    test     eax, eax
    jne      L_next
    call     qword ptr [__imp_GetLastError]
    mov      ebx, eax
L_next:
    mov      r14, qword ptr [__imp_CloseServiceHandle]
    mov      rcx, rdi
    call     r14
    mov      rcx, qword ptr [rsp + 40]
    call     r14
    cmp      ebx, 1056
    cmovne   esi, ebx
L_branch:
    mov      rax, qword ptr [rsp + 48]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, esi
    add      rsp, 56
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_do_GetLastError:
    call     qword ptr [__imp_GetLastError]
    test     eax, eax
    je       L_branch_2
    mov      rax, qword ptr [rsp + 48]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 56
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_GetLastError]
L_branch_2:
    mov      esi, 1060
    jmp      L_branch
L_cookie_error:
    mov      rcx, qword ptr [rsp + 48]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
service_start ENDP

; service_ensure_running(const wchar_t *name) -> bool
service_ensure_running PROC FRAME
    push_nv  rsi
    frame_space 32
    .endprolog
    mov      rsi, rcx
    call     service_state
    cmp      eax, 2
    je       L_return_service_wait_state_name_service_runnin
    cmp      eax, 4
    je       L_next
    cmp      eax, 3
    jne      L_do_service_start
    mov      rcx, rsi
    mov      edx, 1
    mov      r8d, 30000
    mov      r9d, 500
    call     service_wait_state
    test     al, al
    je       L_test_state_service_stop_pendi
L_do_service_start:
    mov      rcx, rsi
    call     service_start
    test     eax, eax
    je       L_return_service_wait_state_name_service_runnin
L_test_state_service_stop_pendi:
    xor      eax, eax
    jmp      L_return
L_return_service_wait_state_name_service_runnin:
    mov      rcx, rsi
    mov      edx, 4
    mov      r8d, 30000
    mov      r9d, 500
    add      rsp, 32
    pop      rsi
    jmp      service_wait_state
L_next:
    mov      al, 1
L_return:
    add      rsp, 32
    pop      rsi
    ret
service_ensure_running ENDP

; reg_read_string(HKEY root, const wchar_t *key, REGSAM view, const wchar_t *value, wchar_t *dst, size_t cap)
; -> bool
reg_read_string PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 2136
    .endprolog
    mov      rbx, r9
    mov      r9d, r8d
    mov      rsi, qword ptr [rsp + 2232]
    mov      rdi, qword ptr [rsp + 2224]
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2128], rax
    test     rsi, rsi
    je       L_do_RegOpenKeyExW
    mov      word ptr [rdi], 0
L_do_RegOpenKeyExW:
    or       r9d, 1
    lea      rax, [rsp + 72]
    mov      qword ptr [rsp + 32], rax
    xor      ebp, ebp
    xor      r8d, r8d
    call     qword ptr [__imp_RegOpenKeyExW]
    test     eax, eax
    jne      L_branch
    lea      r15, [rsp + 68]
    mov      dword ptr [r15], 2048
    mov      rcx, qword ptr [rsp + 72]
    mov      qword ptr [rsp + 48], r15
    lea      rax, [rsp + 80]
    mov      qword ptr [rsp + 40], rax
    mov      qword ptr [rsp + 32], 0
    xor      edx, edx
    mov      r8, rbx
    mov      r9d, 6
    call     qword ptr [__imp_RegGetValueW]
    test     eax, eax
    je       L_do_str_copy
    cmp      eax, 234
    sete     al
    mov      ecx, dword ptr [rsp + 68]
    cmp      rcx, 1048577
    setb     dl
    and      dl, al
    cmp      dl, 1
    jne      L_next
    add      rcx, 2
    call     xmalloc
    mov      r14, rax
    mov      rcx, qword ptr [rsp + 72]
    mov      qword ptr [rsp + 48], r15
    mov      qword ptr [rsp + 40], rax
    mov      qword ptr [rsp + 32], 0
    xor      edx, edx
    mov      r8, rbx
    mov      r9d, 6
    call     qword ptr [__imp_RegGetValueW]
    test     eax, eax
    sete     bpl
    jne      L_do_xfree
    mov      eax, dword ptr [rsp + 68]
    and      eax, -2
    mov      word ptr [r14 + rax], 0
    mov      rcx, rdi
    mov      rdx, rsi
    mov      r8, r14
    call     str_copy
L_do_xfree:
    mov      rcx, r14
    call     xfree
    jmp      L_do_RegCloseKey
L_do_str_copy:
    lea      r8, [rsp + 80]
    mov      rcx, rdi
    mov      rdx, rsi
    call     str_copy
    mov      bpl, 1
    jmp      L_do_RegCloseKey
L_next:
    xor      ebp, ebp
L_do_RegCloseKey:
    mov      rcx, qword ptr [rsp + 72]
    call     qword ptr [__imp_RegCloseKey]
L_branch:
    mov      rax, qword ptr [rsp + 2128]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebp
    add      rsp, 2136
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2128]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
reg_read_string ENDP

; reg_key_exists(HKEY root, const wchar_t *key, REGSAM view) -> bool
reg_key_exists PROC FRAME
    push_nv  rsi
    frame_space 64
    .endprolog
    mov      r9d, r8d
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 56], rax
    or       r9d, 1
    lea      rax, [rsp + 48]
    mov      qword ptr [rsp + 32], rax
    xor      r8d, r8d
    call     qword ptr [__imp_RegOpenKeyExW]
    mov      esi, eax
    test     eax, eax
    jne      L_test_regopenkeyexw_root_key_0
    mov      rcx, qword ptr [rsp + 48]
    call     qword ptr [__imp_RegCloseKey]
L_test_regopenkeyexw_root_key_0:
    test     esi, esi
    sete     al
    mov      rcx, qword ptr [rsp + 56]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 64
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 56]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
reg_key_exists ENDP

; file_hash(const wchar_t *path, HashKind kind, wchar_t *hex, size_t cap) -> bool
file_hash PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 120
    .endprolog
    mov      rbx, r9
    mov      rsi, r8
    mov      ebp, edx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 112], rax
    xor      r15d, r15d
    mov      qword ptr [rsp + 72], r15
    mov      qword ptr [rsp + 64], r15
    test     edx, edx
    mov      eax, 20
    mov      edi, 32
    cmove    edi, eax
    mov      qword ptr [rsp + 48], r15
    mov      dword ptr [rsp + 40], 134217728
    mov      dword ptr [rsp + 32], 3
    mov      edx, -2147483648
    mov      r8d, 1
    xor      r9d, r9d
    call     qword ptr [__imp_CreateFileW]
    cmp      rax, -1
    je       L_branch
    mov      r14, rax
    mov      ecx, 65536
    call     xmalloc
    mov      r15, rax
    test     ebp, ebp
    lea      rax, [s_sha1]
    lea      rdx, [s_sha256]
    cmove    rdx, rax
    xor      r13d, r13d
    lea      rcx, [rsp + 72]
    xor      r8d, r8d
    xor      r9d, r9d
    call     BCryptOpenAlgorithmProvider
    test     eax, eax
    js       L_do_BCryptDestroyHash
    mov      rcx, qword ptr [rsp + 72]
    mov      dword ptr [rsp + 48], r13d
    mov      dword ptr [rsp + 40], r13d
    mov      qword ptr [rsp + 32], 0
    lea      rdx, [rsp + 64]
    xor      r8d, r8d
    xor      r9d, r9d
    call     BCryptCreateHash
    test     eax, eax
    js       L_do_BCryptDestroyHash
    lea      r9, [rsp + 80]
    mov      dword ptr [r9], 0
    mov      qword ptr [rsp + 32], 0
    mov      rcx, r14
    mov      rdx, r15
    mov      r8d, 65536
    call     qword ptr [__imp_ReadFile]
    test     eax, eax
    je       L_set_ok
    lea      r12, [rsp + 80]
    mov      rbp, qword ptr [__imp_ReadFile]
L_do_BCryptHashData:
    mov      r8d, dword ptr [rsp + 80]
    test     r8d, r8d
    je       L_do_BCryptFinishHash
    mov      rcx, qword ptr [rsp + 64]
    xor      r13d, r13d
    mov      rdx, r15
    xor      r9d, r9d
    call     BCryptHashData
    test     eax, eax
    js       L_do_BCryptDestroyHash
    mov      dword ptr [rsp + 80], 0
    mov      qword ptr [rsp + 32], 0
    mov      rcx, r14
    mov      rdx, r15
    mov      r8d, 65536
    mov      r9, r12
    call     rbp
    test     eax, eax
    jne      L_do_BCryptHashData
L_set_ok:
    xor      r13d, r13d
    jmp      L_do_BCryptDestroyHash
L_do_BCryptFinishHash:
    mov      rcx, qword ptr [rsp + 64]
    lea      rdx, [rsp + 80]
    mov      r8d, edi
    xor      r9d, r9d
    call     BCryptFinishHash
    test     eax, eax
    setns    r13b
L_do_BCryptDestroyHash:
    mov      rcx, qword ptr [rsp + 64]
    test     rcx, rcx
    je       L_do_BCryptCloseAlgorithmProvider
    call     BCryptDestroyHash
L_do_BCryptCloseAlgorithmProvider:
    mov      rcx, qword ptr [rsp + 72]
    test     rcx, rcx
    je       L_do_CloseHandle
    xor      edx, edx
    call     BCryptCloseAlgorithmProvider
L_do_CloseHandle:
    mov      rcx, r14
    call     qword ptr [__imp_CloseHandle]
    mov      rcx, r15
    call     xfree
    test     r13b, r13b
    je       L_loop_dword_i_0_i_digest_size
    lea      eax, [2*rdi + 1]
    cmp      rbx, rax
    jae      L_loop_dword_i_0_i_digest_size_2
L_loop_dword_i_0_i_digest_size:
    xor      r15d, r15d
    jmp      L_branch
L_loop_dword_i_0_i_digest_size_2:
    mov      eax, edi
    add      edi, edi
    xor      ecx, ecx
    lea      rdx, [file_hash_hex_upper]
L_next:
    movzx    r8d, byte ptr [rsp + rcx + 80]
    mov      r9d, r8d
    shr      r9d, 4
    movzx    r9d, word ptr [rdx + 2*r9]
    mov      word ptr [rsi + 4*rcx], r9w
    and      r8d, 15
    movzx    r8d, word ptr [rdx + 2*r8]
    mov      word ptr [rsi + 4*rcx + 2], r8w
    inc      rcx
    cmp      rax, rcx
    jne      L_next
    mov      eax, edi
    mov      word ptr [rsi + 2*rax], 0
    mov      r15b, 1
L_branch:
    mov      rax, qword ptr [rsp + 112]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, r15d
    add      rsp, 120
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 112]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
file_hash ENDP

; file_signature_trusted(const wchar_t *path, wchar_t *signer, size_t cap) -> bool
file_signature_trusted PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 208
    .endprolog
    mov      rdi, r8
    mov      rsi, rdx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 200], rax
    lea      rax, [rsp + 144]
    mov      qword ptr [rax], 32
    mov      qword ptr [rax + 8], rcx
    xorps    xmm0, xmm0
    movups   xmmword ptr [rax + 16], xmm0
    movups   xmm1, xmmword ptr [k_file_signature_trusted_action]
    movaps   xmmword ptr [rsp + 176], xmm1
    movaps   xmmword ptr [rsp + 48], xmm0
    movaps   xmmword ptr [rsp + 64], xmm0
    movaps   xmmword ptr [rsp + 80], xmm0
    movaps   xmmword ptr [rsp + 96], xmm0
    movaps   xmmword ptr [rsp + 112], xmm0
    mov      qword ptr [rsp + 128], 0
    mov      dword ptr [rsp + 48], 88
    mov      rcx, 100000002h
    mov      qword ptr [rsp + 72], rcx
    mov      ecx, 1
    mov      dword ptr [rsp + 80], ecx
    mov      qword ptr [rsp + 88], rax
    mov      dword ptr [rsp + 96], ecx
    test     r8, r8
    je       L_do_WinVerifyTrust
    mov      word ptr [rsi], 0
L_do_WinVerifyTrust:
    lea      rdx, [rsp + 176]
    lea      r8, [rsp + 48]
    mov      rcx, -1
    call     WinVerifyTrust
    mov      ebx, eax
    test     eax, eax
    je       L_do_WTHelperProvDataFromStateData
L_do_WinVerifyTrust_2:
    test     ebx, ebx
    sete     bl
    lea      r8, [rsp + 48]
    mov      dword ptr [r8 + 48], 2
    lea      rdx, [rsp + 176]
    mov      rcx, -1
    call     WinVerifyTrust
    mov      rax, qword ptr [rsp + 200]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebx
    add      rsp, 208
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_do_WTHelperProvDataFromStateData:
    ; Read the name from the same certificate Windows just verified.
    mov      rcx, qword ptr [rsp + 104]
    call     WTHelperProvDataFromStateData
    test     rax, rax
    je       L_do_WinVerifyTrust_2
    mov      rcx, rax
    xor      edx, edx
    xor      r8d, r8d
    xor      r9d, r9d
    call     WTHelperGetProvSignerFromChain
    test     rax, rax
    je       L_do_WinVerifyTrust_2
    mov      rcx, rax
    xor      edx, edx
    call     WTHelperGetProvCertFromChain
    test     rax, rax
    je       L_do_WinVerifyTrust_2
    mov      rcx, qword ptr [rax + 8]
    test     rcx, rcx
    je       L_do_WinVerifyTrust_2
    mov      dword ptr [rsp + 40], edi
    mov      qword ptr [rsp + 32], rsi
    mov      edx, 4
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_CertGetNameStringW]
    jmp      L_do_WinVerifyTrust_2
L_cookie_error:
    mov      rcx, qword ptr [rsp + 200]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
file_signature_trusted ENDP

; file_is_64bit_program(const wchar_t *path) -> int
file_is_64bit_program PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 144
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 136], rax
    xor      eax, eax
    mov      dword ptr [rsp + 60], eax
    mov      dword ptr [rsp + 40], eax
    mov      qword ptr [rsp + 48], 0
    mov      dword ptr [rsp + 32], 3
    mov      edx, -2147483648
    mov      r8d, 5
    xor      r9d, r9d
    call     qword ptr [__imp_CreateFileW]
    cmp      rax, -1
    je       L_next
    mov      rsi, rax
    mov      qword ptr [rsp + 32], 0
    lea      rdx, [rsp + 72]
    lea      r9, [rsp + 60]
    mov      rcx, rax
    mov      r8d, 64
    call     qword ptr [__imp_ReadFile]
    mov      edi, -1
    test     eax, eax
    je       L_do_CloseHandle
    cmp      dword ptr [rsp + 60], 64
    jne      L_do_CloseHandle
    cmp      byte ptr [rsp + 72], 77
    jne      L_do_CloseHandle
    cmp      byte ptr [rsp + 73], 90
    jne      L_do_CloseHandle
    movzx    eax, byte ptr [rsp + 135]
    shl      eax, 24
    js       L_do_CloseHandle
    movzx    ecx, word ptr [rsp + 132]
    movzx    edx, byte ptr [rsp + 134]
    shl      edx, 16
    or       edx, ecx
    or       edx, eax
    mov      rcx, rsi
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SetFilePointerEx]
    test     eax, eax
    je       L_do_CloseHandle
    mov      qword ptr [rsp + 32], 0
    lea      rbx, [rsp + 64]
    lea      r9, [rsp + 60]
    mov      rcx, rsi
    mov      rdx, rbx
    mov      r8d, 6
    call     qword ptr [__imp_ReadFile]
    cmp      dword ptr [rbx], 17744
    jne      L_do_CloseHandle
    test     eax, eax
    je       L_do_CloseHandle
    cmp      dword ptr [rsp + 60], 6
    jne      L_do_CloseHandle
    xor      edi, edi
    cmp      word ptr [rsp + 68], -31132
    sete     dil
L_do_CloseHandle:
    mov      rcx, rsi
    call     qword ptr [__imp_CloseHandle]
    jmp      L_branch
L_next:
    mov      edi, -1
L_branch:
    mov      rax, qword ptr [rsp + 136]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, edi
    add      rsp, 144
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 136]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
file_is_64bit_program ENDP

; new_guid_text(wchar_t *dst, size_t cap)
new_guid_text PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 64
    .endprolog
    mov      rdi, rdx
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 56], rax
    lea      rdx, [rsp + 40]
    xor      ecx, ecx
    mov      r8d, 16
    mov      r9d, 2
    call     BCryptGenRandom
    test     eax, eax
    jns      L_loop_int_i_0_i_16_out_3_cap_i
    ; Uniqueness is all that is needed here, so the clock is an acceptable fallback.
    lea      rbx, [rsp + 32]
    mov      rcx, rbx
    call     qword ptr [__imp_QueryPerformanceCounter]
    mov      qword ptr [rsp + 48], 0
    mov      rax, qword ptr [rbx]
    mov      qword ptr [rsp + 40], rax
    call     qword ptr [__imp_GetCurrentProcessId]
    mov      byte ptr [rsp + 48], al
    call     qword ptr [__imp_GetCurrentThreadId]
    mov      byte ptr [rsp + 49], al
L_loop_int_i_0_i_16_out_3_cap_i:
    cmp      rdi, 3
    jb       L_test_cap
    xor      ecx, ecx
    lea      rax, [new_guid_text_hex_lower]
    xor      edx, edx
L_next:
    movzx    r8d, byte ptr [rsp + rdx + 40]
    mov      r9d, r8d
    shr      r9d, 4
    movzx    r9d, word ptr [rax + 2*r9]
    mov      word ptr [rsi + 2*rcx], r9w
    and      r8d, 15
    movzx    r9d, word ptr [rax + 2*r8]
    lea      r8, [rcx + 2]
    mov      word ptr [rsi + 2*rcx + 2], r9w
    cmp      rdx, 14
    ja       L_test_cap_2
    inc      rdx
    add      rcx, 5
    cmp      rcx, rdi
    mov      rcx, r8
    jbe      L_next
    jmp      L_test_cap_2
L_test_cap:
    test     rdi, rdi
    je       L_branch
    xor      r8d, r8d
L_test_cap_2:
    mov      word ptr [rsi + 2*r8], 0
L_branch:
    mov      rax, qword ptr [rsp + 56]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 64
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 56]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
new_guid_text ENDP

; win_error_text(DWORD code, wchar_t *dst, size_t cap)
win_error_text PROC FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 1096
    .endprolog
    mov      rsi, r8
    mov      rdi, rdx
    mov      ebx, ecx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 1088], rax
    lea      r14, [rsp + 64]
    mov      r8d, 1024
    mov      rcx, r14
    xor      edx, edx
    call     fill_bytes
    mov      qword ptr [rsp + 32], r14
    mov      qword ptr [rsp + 48], 0
    mov      dword ptr [rsp + 40], 512
    mov      ecx, 4608
    xor      edx, edx
    mov      r8d, ebx
    xor      r9d, r9d
    call     qword ptr [__imp_FormatMessageW]
    mov      rcx, r14
    call     str_trim
    mov      rcx, rdi
    mov      rdx, rsi
    mov      r8, r14
    call     str_copy
    mov      rax, qword ptr [rsp + 1088]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 1096
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 1088]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
win_error_text ENDP

; token_user_from_token(HANDLE token) -> TOKEN_USER *
token_user_from_token PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 64
    .endprolog
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 56], rax
    lea      rbx, [rsp + 52]
    mov      dword ptr [rbx], 0
    mov      qword ptr [rsp + 32], rbx
    xor      esi, esi
    mov      edx, 1
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_GetTokenInformation]
    mov      ecx, dword ptr [rbx]
    test     rcx, rcx
    je       L_return_user_2
    call     xalloc
    test     rax, rax
    je       L_return_user
    mov      rsi, rax
    mov      r9d, dword ptr [rsp + 52]
    mov      qword ptr [rsp + 32], rbx
    mov      rcx, rdi
    mov      edx, 1
    mov      r8, rax
    call     qword ptr [__imp_GetTokenInformation]
    test     eax, eax
    jne      L_return_user_2
    mov      rcx, rsi
    call     xfree
L_return_user:
    xor      esi, esi
L_return_user_2:
    mov      rax, qword ptr [rsp + 56]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      rax, rsi
    add      rsp, 64
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 56]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
token_user_from_token ENDP

END
