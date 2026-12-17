; Notification icon, startup task and elevation handoff.
; The development build bypasses Windows startup and elevation.
; Query Task Scheduler directly, retaining the XML fallback for unavailable COM services.
include native.inc

EXTERN app_exe_directory:PROC
EXTERN app_exe_path:PROC
EXTERN app_is_development:PROC
EXTERN check_stack_cookie:PROC
EXTERN copy_bytes:PROC
EXTERN current_user_sid:PROC
EXTERN file_write_all:PROC
EXTERN fill_bytes:PROC
EXTERN folder_system:PROC
EXTERN is_administrator:PROC
EXTERN path_join:PROC
EXTERN probe_stack:PROC
EXTERN proc_run:PROC
EXTERN sb_append:PROC
EXTERN sb_appendf:PROC
EXTERN sb_free:PROC
EXTERN sb_init:PROC
EXTERN str_copy:PROC
EXTERN str_fmt:PROC
EXTERN str_ifind:PROC
EXTERN str_trim:PROC
EXTERN str_trim_chars:PROC
EXTERN wide_compare:PROC
EXTERN win_error_text:PROC
EXTERN xalloc:PROC
EXTERN xfree:PROC
EXTERN xml_child:PROC
EXTERN xml_escape:PROC
EXTERN xml_free:PROC
EXTERN xml_parse_text:PROC
EXTERN __imp_CoCreateInstance:QWORD
EXTERN __imp_CoInitializeEx:QWORD
EXTERN __imp_CoUninitialize:QWORD
EXTERN __imp_DeleteFileW:QWORD
EXTERN __imp_GetLastError:QWORD
EXTERN __imp_GetOEMCP:QWORD
EXTERN __imp_GetTempFileNameW:QWORD
EXTERN __imp_GetTempPathW:QWORD
EXTERN __imp_MultiByteToWideChar:QWORD
EXTERN __imp_ShellExecuteExW:QWORD
EXTERN __imp_Shell_NotifyIconW:QWORD
EXTERN __imp_SysAllocString:QWORD
EXTERN __imp_SysFreeString:QWORD
EXTERN CLSID_TaskScheduler:BYTE
EXTERN IID_ITaskService:BYTE
EXTERN stack_cookie:QWORD

.const
align 8
s_media_center_updater LABEL BYTE
    wide     "Media Center Updater"
    dw       0
align 4
s_backslash LABEL BYTE
    wide     "\"
    dw       0
align 8
s_query LABEL BYTE
    wide     "/Query"
    dw       0
align 8
s_tn LABEL BYTE
    wide     "/TN"
    dw       0
align 8
s_xml LABEL BYTE
    wide     "/XML"
    dw       0
align 16
s_windows_could_not_read_the_startup_task_s LABEL BYTE
    wide     "Windows could not read the startup task. %s"
    dw       0
align 8
s_task LABEL BYTE
    wide     "Task"
    dw       0
align 16
s_http_schemas_microsoft_com_windows_2004_02_mit LABEL BYTE
    wide     "http://schemas.microsoft.com/windows/2004/02/mit/task"
    dw       0
align 8
s_enabled LABEL BYTE
    wide     "Enabled"
    dw       0
align 8
s_settings LABEL BYTE
    wide     "Settings"
    dw       0
align 8
s_true LABEL BYTE
    wide     "true"
    dw       0
align 4
s_1 LABEL BYTE
    wide     "1"
    dw       0
align 8
s_false LABEL BYTE
    wide     "false"
    dw       0
align 4
s_0 LABEL BYTE
    wide     "0"
    dw       0
align 16
s_windows_returned_an_unreadable_startup_task LABEL BYTE
    wide     "Windows returned an unreadable startup task."
    dw       0
align 16
s_development_copies_cannot_change_the_startup_ta LABEL BYTE
    wide     "Development copies cannot change the startup task."
    dw       0
align 16
s_restart_media_center_updater_as_administrator_b LABEL BYTE
    wide     "Restart Media Center Updater as administrator before enabling Windows startup. The startup task needs administ"
    wide     "rator permission to install updates without repeated prompts."
    dw       0
align 8
s_mcu LABEL BYTE
    wide     "mcu"
    dw       0
align 16
s_the_startup_task_could_not_be_prepared LABEL BYTE
    wide     "The startup task could not be prepared."
    dw       0
align 8
s_create LABEL BYTE
    wide     "/Create"
    dw       0
align 4
s_f LABEL BYTE
    wide     "/F"
    dw       0
align 8
s_delete LABEL BYTE
    wide     "/Delete"
    dw       0
align 8
s_enable LABEL BYTE
    wide     "enable"
    dw       0
align 8
s_disable LABEL BYTE
    wide     "disable"
    dw       0
align 16
s_windows_could_not_s_the_startup_task_s LABEL BYTE
    wide     "Windows could not %s the startup task. %s"
    dw       0
align 16
s_development_copies_only_check_for_updates LABEL BYTE
    wide     "Development copies only check for updates."
    dw       0
align 8
s_runas LABEL BYTE
    wide     "runas"
    dw       0
align 8
s_elevated_handoff_tray LABEL BYTE
    wide     "--elevated-handoff --tray"
    dw       0
align 8
s_elevated_handoff LABEL BYTE
    wide     "--elevated-handoff"
    dw       0
align 16
s_windows_could_not_start_an_administrator_instan LABEL BYTE
    wide     "Windows could not start an administrator instance."
    dw       0
align 16
s_windows_could_not_identify_the_signed_in_user LABEL BYTE
    wide     "Windows could not identify the signed-in user."
    dw       0
align 8
s_media_center_updater_s LABEL BYTE
    wide     "Media Center Updater %s"
    dw       0
align 8
s_schtasks_exe LABEL BYTE
    wide     "schtasks.exe"
    dw       0
align 16
s_windows_task_scheduler_did_not_respond_within_1 LABEL BYTE
    wide     "Windows Task Scheduler did not respond within 15 seconds."
    dw       0
align 16
s_windows_task_scheduler_could_not_be_opened LABEL BYTE
    wide     "Windows Task Scheduler could not be opened."
    dw       0
align 8
s_punctuation LABEL BYTE
    dw       0FEFFh
    wide     " "
    dw       9, cr_ch, lf_ch, 0
align 8
s_punctuation_2 LABEL BYTE
    wide     ". "
    dw       cr_ch, lf_ch, 0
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
    wide     "Start Media Center Updater in the notification area at sign-in."
    dw       lt_ch
    wide     "/Description"
    dw       gt_ch, lt_ch
    wide     "/RegistrationInfo"
    dw       gt_ch, lt_ch
    wide     "Triggers"
    dw       gt_ch, lt_ch
    wide     "LogonTrigger"
    dw       gt_ch, lt_ch
    wide     "Enabled"
    dw       gt_ch
    wide     "true"
    dw       lt_ch
    wide     "/Enabled"
    dw       gt_ch, 0
align 8
s_userid LABEL BYTE
    wide     "UserId"
    dw       0
align 16
s_logontrigger_triggers_principals_principal_id_a LABEL BYTE
    dw       lt_ch
    wide     "/LogonTrigger"
    dw       gt_ch, lt_ch
    wide     "/Triggers"
    dw       gt_ch, lt_ch
    wide     "Principals"
    dw       gt_ch, lt_ch
    wide     "Principal id="
    dw       quote_ch
    wide     "Author"
    dw       quote_ch, gt_ch, 0
align 16
s_logontype_interactivetoken_logontype_runlevel_h LABEL BYTE
    dw       lt_ch
    wide     "LogonType"
    dw       gt_ch
    wide     "InteractiveToken"
    dw       lt_ch
    wide     "/LogonType"
    dw       gt_ch, lt_ch
    wide     "RunLevel"
    dw       gt_ch
    wide     "HighestAvailable"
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
    wide     "IgnoreNew"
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
    wide     "StartWhenAvailable"
    dw       gt_ch
    wide     "true"
    dw       lt_ch
    wide     "/StartWhenAvailable"
    dw       gt_ch, lt_ch
    wide     "Enabled"
    dw       gt_ch
    wide     "true"
    dw       lt_ch
    wide     "/Enabled"
    dw       gt_ch, lt_ch
    wide     "ExecutionTimeLimit"
    dw       gt_ch
    wide     "PT0S"
    dw       lt_ch
    wide     "/ExecutionTimeLimit"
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
s_arguments_tray_arguments LABEL BYTE
    dw       lt_ch
    wide     "Arguments"
    dw       gt_ch
    wide     "--tray"
    dw       lt_ch
    wide     "/Arguments"
    dw       gt_ch, 0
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
s_s LABEL BYTE
    dw       lt_ch
    wide     "%s"
    dw       gt_ch, 0
align 8
s_s_2 LABEL BYTE
    dw       lt_ch
    wide     "/%s"
    dw       gt_ch, 0

.code

; tray_add(TrayIcon *tray, HWND window, HICON icon, UINT message) -> bool
tray_add PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 1016
    .endprolog
    mov      ebx, r9d
    mov      r14, r8
    mov      r15, rdx
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 1008], rax
    xor      edi, edi
    lea      r12, [rsp + 32]
    mov      r8d, 976
    mov      rcx, r12
    xor      edx, edx
    call     fill_bytes
    mov      dword ptr [r12], 976
    mov      qword ptr [rsi], r15
    mov      qword ptr [rsi + 8], r14
    mov      dword ptr [rsi + 16], ebx
    mov      qword ptr [r12 + 8], r15
    mov      rax, 8700000001h
    mov      qword ptr [r12 + 16], rax
    mov      dword ptr [r12 + 24], ebx
    mov      qword ptr [r12 + 32], r14
    lea      rcx, [rsp + 72]
    lea      r8, [s_media_center_updater]
    mov      edx, 128
    call     str_copy
    xor      ecx, ecx
    mov      rdx, r12
    call     qword ptr [__imp_Shell_NotifyIconW]
    test     eax, eax
    setne    byte ptr [rsi + 20]
    je       L_branch
    lea      rdx, [rsp + 32]
    mov      dword ptr [rdx + 816], 4
    mov      ecx, 4
    call     qword ptr [__imp_Shell_NotifyIconW]
    mov      dil, byte ptr [rsi + 20]
L_branch:
    mov      rax, qword ptr [rsp + 1008]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, edi
    add      rsp, 1016
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 1008]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
tray_add ENDP

; tray_remove(TrayIcon *tray)
tray_remove PROC FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 1016
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 1008], rax
    cmp      byte ptr [rcx + 20], 1
    jne      L_branch
    mov      rsi, rcx
    lea      rdi, [rsp + 32]
    mov      r8d, 976
    mov      rcx, rdi
    xor      edx, edx
    call     fill_bytes
    mov      dword ptr [rdi], 976
    mov      rax, qword ptr [rsi]
    mov      qword ptr [rdi + 8], rax
    mov      dword ptr [rdi + 16], 1
    mov      ecx, 2
    mov      rdx, rdi
    call     qword ptr [__imp_Shell_NotifyIconW]
    mov      byte ptr [rsi + 20], 0
L_branch:
    mov      rax, qword ptr [rsp + 1008]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 1016
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 1008]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
tray_remove ENDP

; task_enabled(const wchar_t *name) -> StartupState
task_enabled PROC FRAME
    ; Query the enabled flag locally. Use the XML path below only when COM is unavailable.
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 208
    .endprolog
    mov      rbx, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 200], rax
    xor      ecx, ecx
    xor      edx, edx
    call     qword ptr [__imp_CoInitializeEx]
    mov      esi, eax
    test     eax, eax
    sets     al
    cmp      esi, -2147417850
    setne    cl
    mov      ebp, 2
    test     al, cl
    jne      L_branch_2
    xor      eax, eax
    mov      qword ptr [rsp + 192], rax
    mov      qword ptr [rsp + 184], rax
    mov      qword ptr [rsp + 176], rax
    lea      rcx, [s_backslash]
    mov      r14, qword ptr [__imp_SysAllocString]
    call     r14
    mov      rdi, rax
    mov      rcx, rbx
    call     r14
    mov      rbx, rax
    test     rdi, rdi
    setne    al
    test     rbx, rbx
    setne    cl
    and      cl, al
    mov      ebp, 2
    cmp      cl, 1
    jne      L_test_folder
    lea      rax, [rsp + 192]
    mov      qword ptr [rsp + 32], rax
    lea      rcx, [CLSID_TaskScheduler]
    lea      r9, [IID_ITaskService]
    xor      edx, edx
    mov      r8d, 1
    call     qword ptr [__imp_CoCreateInstance]
    test     eax, eax
    js       L_test_folder
    mov      rcx, qword ptr [rsp + 192]
    mov      rax, qword ptr [rcx]
    mov      rax, qword ptr [rax + 80]
    xor      r10d, r10d
    lea      rdx, [rsp + 144]
    mov      qword ptr [rdx + 16], r10
    xorps    xmm0, xmm0
    movaps   xmmword ptr [rdx], xmm0
    lea      r8, [rsp + 112]
    mov      qword ptr [r8 + 16], r10
    movaps   xmmword ptr [r8], xmm0
    lea      r9, [rsp + 80]
    mov      qword ptr [r9 + 16], r10
    movaps   xmmword ptr [r9], xmm0
    lea      r11, [rsp + 48]
    mov      qword ptr [r11 + 16], r10
    movaps   xmmword ptr [r11], xmm0
    mov      qword ptr [rsp + 32], r11
    call     rax
    test     eax, eax
    js       L_test_folder
    mov      rcx, qword ptr [rsp + 192]
    mov      rax, qword ptr [rcx]
    lea      r8, [rsp + 184]
    mov      rdx, rdi
    call     qword ptr [rax + 56]
    test     eax, eax
    js       L_test_folder
    mov      rcx, qword ptr [rsp + 184]
    mov      rax, qword ptr [rcx]
    lea      r14, [rsp + 176]
    mov      rdx, rbx
    mov      r8, r14
    call     qword ptr [rax + 104]
    xor      ebp, ebp
    mov      rcx, qword ptr [r14]
    cmp      eax, -2147024894
    je       L_test_task
    test     eax, eax
    setns    al
    test     rcx, rcx
    setne    dl
    and      dl, al
    mov      ebp, 2
    cmp      dl, 1
    jne      L_test_task
    mov      rax, qword ptr [rcx]
    lea      r14, [rsp + 144]
    mov      rdx, r14
    call     qword ptr [rax + 80]
    xor      ecx, ecx
    cmp      word ptr [r14], 0
    setne    cl
    test     eax, eax
    mov      ebp, 2
    cmovns   ebp, ecx
    mov      rcx, qword ptr [rsp + 176]
L_test_task:
    test     rcx, rcx
    je       L_test_folder
    mov      rax, qword ptr [rcx]
    call     qword ptr [rax + 16]
L_test_folder:
    mov      rcx, qword ptr [rsp + 184]
    test     rcx, rcx
    je       L_test_scheduler
    mov      rax, qword ptr [rcx]
    call     qword ptr [rax + 16]
L_test_scheduler:
    mov      rcx, qword ptr [rsp + 192]
    test     rcx, rcx
    je       L_branch
    mov      rax, qword ptr [rcx]
    call     qword ptr [rax + 16]
L_branch:
    mov      r14, qword ptr [__imp_SysFreeString]
    mov      rcx, rdi
    call     r14
    mov      rcx, rbx
    call     r14
    test     esi, esi
    js       L_branch_2
    call     qword ptr [__imp_CoUninitialize]
L_branch_2:
    mov      rax, qword ptr [rsp + 200]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebp
    add      rsp, 208
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 200]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
task_enabled ENDP

; startup_state(wchar_t *error, size_t error_cap) -> StartupState
startup_state PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 648
    .endprolog
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 640], rax
    xor      ebp, ebp
    call     app_is_development
    test     al, al
    jne      L_branch
    lea      rcx, [rsp + 120]
    mov      rdx, rdi
    mov      r8, rsi
    call     task_name
    mov      ebp, 2
    test     al, al
    je       L_branch
    lea      rbx, [rsp + 120]
    mov      rcx, rbx
    call     task_enabled
    mov      ebp, eax
    cmp      eax, 2
    jne      L_branch
    lea      rax, [s_query]
    lea      rcx, [rsp + 88]
    mov      qword ptr [rcx], rax
    lea      rax, [s_tn]
    mov      qword ptr [rcx + 8], rax
    mov      qword ptr [rcx + 16], rbx
    lea      rax, [s_xml]
    mov      qword ptr [rcx + 24], rax
    mov      qword ptr [rsp + 32], rsi
    lea      r8, [rsp + 40]
    mov      edx, 4
    mov      r9, rdi
    call     run_task_command
    mov      ebp, 2
    test     al, al
    je       L_branch
    cmp      dword ptr [rsp + 40], 0
    je       L_do_xml_parse_text
    lea      rbx, [rsp + 40]
    mov      rcx, rbx
    call     is_task_not_found
    xor      ebp, ebp
    mov      rbx, qword ptr [rbx + 8]
    test     al, al
    jne      L_do_xfree
    lea      r8, [s_windows_could_not_read_the_startup_task_s]
    mov      rcx, rdi
    mov      rdx, rsi
    mov      r9, rbx
    call     str_fmt
    mov      ebp, 2
    jmp      L_do_xfree
L_do_xml_parse_text:
    mov      rbx, qword ptr [rsp + 48]
    mov      rcx, rbx
    call     xml_parse_text
    mov      r14, rax
    test     rax, rax
    je       L_do_str_copy
    mov      r15, qword ptr [r14]
    mov      rcx, qword ptr [r15]
    lea      rdx, [s_task]
    call     wide_compare
    test     eax, eax
    je       L_do_wide_compare
L_do_str_copy:
    lea      r8, [s_windows_returned_an_unreadable_startup_task]
    mov      rcx, rdi
    mov      rdx, rsi
    call     str_copy
    mov      ebp, 2
L_do_xml_free:
    mov      rcx, r14
    call     xml_free
L_do_xfree:
    mov      rcx, rbx
    call     xfree
L_branch:
    mov      rax, qword ptr [rsp + 640]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebp
    add      rsp, 648
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_do_wide_compare:
    mov      rcx, qword ptr [r15 + 8]
    test     rcx, rcx
    je       L_do_str_copy
    lea      rdx, [s_http_schemas_microsoft_com_windows_2004_02_mit]
    call     wide_compare
    test     eax, eax
    jne      L_do_str_copy
    lea      rdx, [s_settings]
    mov      rcx, r15
    call     xml_child
    lea      rdx, [s_enabled]
    mov      rcx, rax
    call     xml_child
    test     rax, rax
    je       L_next
    mov      r8, qword ptr [rax + 16]
    jmp      L_do_str_copy_2
L_next:
    lea      r8, [s_true]
L_do_str_copy_2:
    lea      r15, [rsp + 56]
    mov      edx, 16
    mov      rcx, r15
    call     str_copy
    mov      rcx, r15
    call     str_trim
    lea      rdx, [s_true]
    mov      rcx, r15
    call     wide_compare
    mov      ebp, 1
    test     eax, eax
    je       L_do_xml_free
    lea      rdx, [s_1]
    lea      rcx, [rsp + 56]
    call     wide_compare
    test     eax, eax
    je       L_do_xml_free
    lea      rdx, [s_false]
    lea      rcx, [rsp + 56]
    call     wide_compare
    xor      ebp, ebp
    test     eax, eax
    je       L_do_xml_free
    lea      rdx, [s_0]
    lea      rcx, [rsp + 56]
    call     wide_compare
    test     eax, eax
    jne      L_do_str_copy
    jmp      L_do_xml_free
L_cookie_error:
    mov      rcx, qword ptr [rsp + 640]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
startup_state ENDP

; task_name(wchar_t *dst, size_t cap, wchar_t *error, size_t error_cap) -> bool
task_name PROC PRIVATE FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 440
    .endprolog
    mov      rdi, r8
    mov      r14, rdx
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 432], rax
    lea      rcx, [rsp + 32]
    mov      edx, 200
    call     current_user_sid
    mov      ebx, eax
    test     al, al
    je       L_do_str_copy
    lea      r8, [s_media_center_updater_s]
    lea      r9, [rsp + 32]
    mov      edx, 260
    mov      rcx, rsi
    call     str_fmt
    jmp      L_branch
L_do_str_copy:
    lea      r8, [s_windows_could_not_identify_the_signed_in_user]
    mov      rcx, r14
    mov      rdx, rdi
    call     str_copy
L_branch:
    mov      rax, qword ptr [rsp + 432]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebx
    add      rsp, 440
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 432]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
task_name ENDP

; run_task_command(const wchar_t *const *arguments, int count, TaskResult *result, wchar_t *error, size_t
; error_cap) -> bool
run_task_command PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 4184
    .endprolog
    mov      rsi, r9
    mov      rdi, r8
    mov      ebp, edx
    mov      r14, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 4176], rax
    lea      rbx, [rsp + 2128]
    mov      edx, 1024
    mov      rcx, rbx
    call     folder_system
    lea      r9, [s_schtasks_exe]
    lea      r15, [rsp + 80]
    mov      edx, 1024
    mov      rcx, r15
    mov      r8, rbx
    call     path_join
    lea      rax, [rsp + 56]
    mov      qword ptr [rsp + 48], rax
    mov      bl, 1
    mov      byte ptr [rsp + 40], bl
    mov      byte ptr [rsp + 32], bl
    mov      rcx, r15
    mov      rdx, r14
    mov      r8d, ebp
    mov      r9d, 15000
    call     proc_run
    test     eax, eax
    je       L_do_decode_task_output
    mov      rdi, qword ptr [rsp + 4272]
    cmp      eax, 2
    jne      L_next
    mov      rcx, qword ptr [rsp + 64]
    call     xfree
    lea      r8, [s_windows_task_scheduler_did_not_respond_within_1]
    jmp      L_do_str_copy
L_do_decode_task_output:
    mov      eax, dword ptr [rsp + 56]
    mov      dword ptr [rdi], eax
    mov      rcx, qword ptr [rsp + 64]
    mov      rdx, qword ptr [rsp + 72]
    call     decode_task_output
    mov      qword ptr [rdi + 8], rax
    mov      rcx, qword ptr [rsp + 64]
    call     xfree
    jmp      L_branch
L_next:
    lea      r8, [s_windows_task_scheduler_could_not_be_opened]
L_do_str_copy:
    mov      rcx, rsi
    mov      rdx, rdi
    call     str_copy
    xor      ebx, ebx
L_branch:
    mov      rax, qword ptr [rsp + 4176]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebx
    add      rsp, 4184
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 4176]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
run_task_command ENDP

; is_task_not_found(const TaskResult *result) -> bool
is_task_not_found PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 1064
    .endprolog
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 1056], rax
    lea      rdi, [rsp + 32]
    mov      r8d, 512
    mov      ecx, 2
    mov      rdx, rdi
    call     win_error_text
    lea      rdx, [s_punctuation_2]
    mov      rcx, rdi
    call     str_trim_chars
    xor      eax, eax
    cmp      dword ptr [rsi], 0
    je       L_branch
    cmp      word ptr [rsp + 32], 0
    je       L_branch
    mov      rcx, qword ptr [rsi + 8]
    lea      rdx, [rsp + 32]
    call     str_ifind
    test     rax, rax
    setne    al
L_branch:
    mov      rcx, qword ptr [rsp + 1056]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 1064
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 1056]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
is_task_not_found ENDP

; startup_set(bool enabled, wchar_t *error, size_t error_cap) -> bool
startup_set PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 1696
    .endprolog
    mov      rsi, r8
    mov      rdi, rdx
    mov      ebx, ecx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 1688], rax
    call     app_is_development
    test     al, al
    je       L_do_fill_bytes
    lea      r8, [s_development_copies_cannot_change_the_startup_ta]
L_do_str_copy:
    mov      rcx, rdi
    mov      rdx, rsi
    call     str_copy
L_next:
    xor      ebx, ebx
L_branch:
    mov      rax, qword ptr [rsp + 1688]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebx
    add      rsp, 1696
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    ret
L_do_fill_bytes:
    lea      rcx, [rsp + 648]
    mov      r8d, 520
    xor      edx, edx
    call     fill_bytes
    test     bl, bl
    je       L_do_task_name
    call     is_administrator
    test     al, al
    je       L_branch_2
    lea      rbx, [rsp + 1168]
    mov      rcx, rbx
    mov      rdx, rdi
    mov      r8, rsi
    call     task_name
    test     al, al
    je       L_next
    lea      r14, [rsp + 40]
    mov      rcx, r14
    call     sb_init
    mov      rcx, r14
    mov      rdx, rdi
    mov      r8, rsi
    call     startup_task_xml
    test     al, al
    je       L_do_sb_free
    ; schtasks.exe only accepts task XML files saved as UTF-16 with a byte order mark.
    mov      rax, qword ptr [rsp + 48]
    lea      r15, [2*rax + 2]
    mov      rcx, r15
    call     xalloc
    mov      r14, rax
    mov      word ptr [rax], -257
    lea      rcx, [rax + 2]
    mov      rdx, qword ptr [rsp + 40]
    mov      r8, qword ptr [rsp + 48]
    add      r8, r8
    call     copy_bytes
    lea      rdx, [rsp + 128]
    mov      ecx, 260
    call     qword ptr [__imp_GetTempPathW]
    test     eax, eax
    je       L_do_xfree_2
    lea      rdx, [s_mcu]
    lea      rcx, [rsp + 128]
    lea      r9, [rsp + 648]
    xor      r8d, r8d
    call     qword ptr [__imp_GetTempFileNameW]
    test     eax, eax
    je       L_do_xfree_2
    lea      r12, [rsp + 648]
    mov      rcx, r12
    mov      rdx, r14
    mov      r8, r15
    call     file_write_all
    mov      ebp, eax
    mov      rcx, r14
    call     xfree
    test     bpl, bpl
    je       L_do_str_copy_2
    lea      rcx, [rsp + 40]
    call     sb_free
    lea      rax, [s_create]
    lea      rcx, [rsp + 80]
    mov      qword ptr [rcx], rax
    lea      rax, [s_tn]
    mov      qword ptr [rcx + 8], rax
    mov      qword ptr [rcx + 16], rbx
    lea      rax, [s_xml]
    mov      qword ptr [rcx + 24], rax
    mov      qword ptr [rcx + 32], r12
    lea      rax, [s_f]
    mov      qword ptr [rcx + 40], rax
    mov      qword ptr [rsp + 32], rsi
    lea      r8, [rsp + 64]
    mov      edx, 6
    mov      r9, rdi
    call     run_task_command
    mov      ebx, eax
    mov      rcx, r12
    call     qword ptr [__imp_DeleteFileW]
    test     bl, bl
    je       L_next
    cmp      dword ptr [rsp + 64], 0
    je       L_branch_3
    lea      r9, [s_enable]
    jmp      L_do_str_fmt
L_do_task_name:
    lea      rbx, [rsp + 1168]
    mov      rcx, rbx
    mov      rdx, rdi
    mov      r8, rsi
    call     task_name
    test     al, al
    je       L_next
    lea      rax, [s_delete]
    lea      rcx, [rsp + 128]
    mov      qword ptr [rcx], rax
    lea      rax, [s_tn]
    mov      qword ptr [rcx + 8], rax
    mov      qword ptr [rcx + 16], rbx
    lea      rax, [s_f]
    mov      qword ptr [rcx + 24], rax
    mov      qword ptr [rsp + 32], rsi
    lea      r8, [rsp + 64]
    mov      edx, 4
    mov      r9, rdi
    call     run_task_command
    test     al, al
    je       L_next
    mov      bl, 1
    cmp      dword ptr [rsp + 64], 0
    je       L_do_xfree
    lea      rcx, [rsp + 64]
    call     is_task_not_found
    test     al, al
    jne      L_do_xfree
    lea      r9, [s_disable]
L_do_str_fmt:
    mov      rax, qword ptr [rsp + 72]
    mov      qword ptr [rsp + 32], rax
    lea      r8, [s_windows_could_not_s_the_startup_task_s]
    mov      rcx, rdi
    mov      rdx, rsi
    call     str_fmt
    xor      ebx, ebx
L_do_xfree:
    mov      rcx, qword ptr [rsp + 72]
    call     xfree
    jmp      L_branch
L_branch_2:
    lea      r8, [s_restart_media_center_updater_as_administrator_b]
    jmp      L_do_str_copy
L_do_xfree_2:
    mov      rcx, r14
    call     xfree
L_do_str_copy_2:
    lea      r8, [s_the_startup_task_could_not_be_prepared]
    mov      rcx, rdi
    mov      rdx, rsi
    call     str_copy
L_do_sb_free:
    lea      rcx, [rsp + 40]
    call     sb_free
    cmp      word ptr [rsp + 648], 0
    je       L_next
    lea      rcx, [rsp + 648]
    call     qword ptr [__imp_DeleteFileW]
    jmp      L_next
L_branch_3:
    mov      bl, 1
    jmp      L_do_xfree
L_cookie_error:
    mov      rcx, qword ptr [rsp + 1688]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
startup_set ENDP

; startup_task_xml(StrBuf *xml, wchar_t *error, size_t error_cap) -> bool
startup_task_xml PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 4536
    .endprolog
    mov      rdi, r8
    mov      r14, rdx
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 4528], rax
    lea      rcx, [rsp + 4128]
    mov      edx, 200
    call     current_user_sid
    mov      ebx, eax
    test     al, al
    je       L_do_str_copy
    lea      r14, [rsp + 2080]
    mov      edx, 1024
    mov      rcx, r14
    call     app_exe_path
    lea      rdi, [rsp + 32]
    mov      edx, 1024
    mov      rcx, rdi
    call     app_exe_directory
    lea      rdx, [s_xml_version_1_0_encoding_utf_16_task_version_1]
    mov      rcx, rsi
    call     sb_append
    lea      r15, [s_userid]
    lea      r12, [rsp + 4128]
    mov      rcx, rsi
    mov      rdx, r15
    mov      r8, r12
    call     task_element
    lea      rdx, [s_logontrigger_triggers_principals_principal_id_a]
    mov      rcx, rsi
    call     sb_append
    mov      rcx, rsi
    mov      rdx, r15
    mov      r8, r12
    call     task_element
    lea      rdx, [s_logontype_interactivetoken_logontype_runlevel_h]
    mov      rcx, rsi
    call     sb_append
    lea      rdx, [s_command]
    mov      rcx, rsi
    mov      r8, r14
    call     task_element
    lea      rdx, [s_arguments_tray_arguments]
    mov      rcx, rsi
    call     sb_append
    lea      rdx, [s_workingdirectory]
    mov      rcx, rsi
    mov      r8, rdi
    call     task_element
    lea      rdx, [s_exec_actions_task]
    mov      rcx, rsi
    call     sb_append
    jmp      L_branch
L_do_str_copy:
    lea      r8, [s_windows_could_not_identify_the_signed_in_user]
    mov      rcx, r14
    mov      rdx, rdi
    call     str_copy
L_branch:
    mov      rax, qword ptr [rsp + 4528]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebx
    add      rsp, 4536
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 4528]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
startup_task_xml ENDP

; restart_elevated(bool in_tray, wchar_t *error, size_t error_cap) -> bool
restart_elevated PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 4248
    .endprolog
    mov      rsi, r8
    mov      rdi, rdx
    mov      ebx, ecx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 4240], rax
    call     app_is_development
    test     al, al
    je       L_next
    lea      r8, [s_development_copies_only_check_for_updates]
    mov      rcx, rdi
    mov      rdx, rsi
    call     str_copy
    xor      ebx, ebx
    jmp      L_branch
L_next:
    xorps    xmm0, xmm0
    lea      r14, [rsp + 32]
    movups   xmmword ptr [r14 + 88], xmm0
    movups   xmmword ptr [r14 + 72], xmm0
    movups   xmmword ptr [r14 + 56], xmm0
    movups   xmmword ptr [r14 + 40], xmm0
    movups   xmmword ptr [r14 + 24], xmm0
    movups   xmmword ptr [r14 + 8], xmm0
    mov      qword ptr [r14 + 104], 0
    mov      dword ptr [r14], 112
    lea      r15, [rsp + 2192]
    mov      edx, 1024
    mov      rcx, r15
    call     app_exe_path
    lea      r12, [rsp + 144]
    mov      edx, 1024
    mov      rcx, r12
    call     app_exe_directory
    mov      dword ptr [r14 + 4], 1280
    lea      rax, [s_runas]
    mov      qword ptr [r14 + 16], rax
    lea      rax, [s_elevated_handoff_tray]
    test     bl, bl
    lea      rcx, [s_elevated_handoff]
    cmovne   rcx, rax
    mov      qword ptr [r14 + 24], r15
    mov      qword ptr [r14 + 32], rcx
    mov      qword ptr [r14 + 40], r12
    mov      dword ptr [r14 + 48], 1
    ; A declined administrator prompt fails with error 1223. The existing window stays open.
    mov      rcx, r14
    call     qword ptr [__imp_ShellExecuteExW]
    test     eax, eax
    setne    bl
    jne      L_branch
    call     qword ptr [__imp_GetLastError]
    mov      ecx, eax
    mov      rdx, rdi
    mov      r8, rsi
    call     win_error_text
    cmp      word ptr [rdi], 0
    jne      L_branch
    lea      r8, [s_windows_could_not_start_an_administrator_instan]
    mov      rcx, rdi
    mov      rdx, rsi
    call     str_copy
L_branch:
    mov      rax, qword ptr [rsp + 4240]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebx
    add      rsp, 4248
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 4240]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
restart_elevated ENDP

; decode_task_output(const char *data, size_t length) -> wchar_t *
decode_task_output PROC PRIVATE FRAME
    ; Redirected XML may be UTF-16, while diagnostic messages use the Windows OEM code page.
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 56
    .endprolog
    mov      rdi, rdx
    mov      rsi, rcx
    cmp      rdx, 2
    jb       L_do_GetOEMCP
    movzx    eax, byte ptr [rsi]
    cmp      eax, 255
    je       L_test_big_endian_length_2_byte
    cmp      eax, 254
    jne      L_branch
    cmp      byte ptr [rsi + 1], -1
    jne      L_branch
    mov      bpl, 1
    jmp      L_do_xalloc_2
L_do_GetOEMCP:
    call     qword ptr [__imp_GetOEMCP]
    mov      ebp, eax
    test     rdi, rdi
    jne      L_do_MultiByteToWideChar
    xor      r14d, r14d
    jmp      L_do_xalloc
L_test_big_endian_length_2_byte:
    cmp      byte ptr [rsi + 1], -2
    je       L_next
L_branch:
    cmp      rdi, 4
    jb       L_branch_3
    cmp      byte ptr [rsi + 1], 0
    jne      L_branch_2
    cmp      byte ptr [rsi + 3], 0
    je       L_next
L_branch_2:
    cmp      al, -17
    je       L_branch_4
    jmp      L_do_GetOEMCP_2
L_branch_3:
    cmp      rdi, 2
    setne    cl
    cmp      al, -17
    sete     al
    test     cl, al
    je       L_do_GetOEMCP_2
L_branch_4:
    cmp      byte ptr [rsi + 1], -69
    jne      L_do_GetOEMCP_2
    mov      ebp, 65001
    cmp      byte ptr [rsi + 2], -65
    je       L_do_MultiByteToWideChar
L_do_GetOEMCP_2:
    call     qword ptr [__imp_GetOEMCP]
    mov      ebp, eax
L_do_MultiByteToWideChar:
    mov      dword ptr [rsp + 40], 0
    mov      qword ptr [rsp + 32], 0
    mov      ecx, ebp
    xor      edx, edx
    mov      r8, rsi
    mov      r9d, edi
    call     qword ptr [__imp_MultiByteToWideChar]
    mov      r14d, eax
L_do_xalloc:
    movsxd   r15, r14d
    lea      rcx, [2*r15 + 2]
    call     xalloc
    mov      rbx, rax
    test     r15d, r15d
    je       L_do_str_trim_chars
    mov      dword ptr [rsp + 40], r14d
    mov      qword ptr [rsp + 32], rbx
    mov      ecx, ebp
    xor      edx, edx
    mov      r8, rsi
    mov      r9d, edi
    call     qword ptr [__imp_MultiByteToWideChar]
    jmp      L_do_str_trim_chars
L_next:
    xor      ebp, ebp
L_do_xalloc_2:
    mov      r14, rdi
    shr      r14, 1
    and      rdi, -2
    add      rdi, 2
    mov      rcx, rdi
    call     xalloc
    mov      rbx, rax
    xor      eax, eax
L_set_text_i:
    test     bpl, bpl
    je       L_loop_size_t_i_0_i_count_i
    movzx    edx, byte ptr [rsi + 2*rax]
    shl      edx, 8
    movzx    ecx, byte ptr [rsi + 2*rax + 1]
    or       ecx, edx
    jmp      L_loop_size_t_i_0_i_count_i_2
L_loop_size_t_i_0_i_count_i:
    movzx    ecx, word ptr [rsi + 2*rax]
L_loop_size_t_i_0_i_count_i_2:
    mov      word ptr [rbx + 2*rax], cx
    inc      rax
    cmp      r14, rax
    jne      L_set_text_i
L_do_str_trim_chars:
    lea      rdx, [s_punctuation]
    mov      rcx, rbx
    call     str_trim_chars
    mov      rax, rbx
    add      rsp, 56
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
decode_task_output ENDP

; task_element(StrBuf *xml, const wchar_t *name, const wchar_t *text)
task_element PROC PRIVATE FRAME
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
task_element ENDP

END
