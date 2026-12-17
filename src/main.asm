; Desktop session ownership, crash logging and the Windows message loop.
; The loader calls start. Use the development mutex and event only with MCU_DEV.
; Cleanup releases the window and instance mutex before any pending setup handoff.
include native.inc

EXTERN check_stack_cookie:PROC
EXTERN coordinator_init:PROC
EXTERN dto_format:PROC
EXTERN dto_now:PROC
EXTERN file_append_rotated:PROC
EXTERN fill_bytes:PROC
EXTERN main_window_create:PROC
EXTERN main_window_handle_message:PROC
EXTERN main_window_show:PROC
EXTERN main_window_shutdown:PROC
EXTERN path_join:PROC
EXTERN probe_stack:PROC
EXTERN providers_init:PROC
EXTERN providers_interface:PROC
EXTERN providers_prune_downloads:PROC
EXTERN self_update_launch:PROC
EXTERN self_update_prune:PROC
EXTERN startup_set:PROC
EXTERN store_destroy:PROC
EXTERN store_init:PROC
EXTERN store_load:PROC
EXTERN store_log:PROC
EXTERN str_copy:PROC
EXTERN str_fmt:PROC
EXTERN str_ieq:PROC
EXTERN wide_compare:PROC
EXTERN wide_length:PROC
EXTERN __imp_CloseHandle:QWORD
EXTERN __imp_CommandLineToArgvW:QWORD
EXTERN __imp_CreateEventW:QWORD
EXTERN __imp_CreateMutexW:QWORD
EXTERN __imp_DispatchMessageW:QWORD
EXTERN __imp_GetCommandLineW:QWORD
EXTERN __imp_GetLastError:QWORD
EXTERN __imp_GetMessageW:QWORD
EXTERN __imp_LocalFree:QWORD
EXTERN __imp_OpenEventW:QWORD
EXTERN __imp_RegisterWaitForSingleObject:QWORD
EXTERN __imp_ReleaseMutex:QWORD
EXTERN __imp_SetEvent:QWORD
EXTERN __imp_SetUnhandledExceptionFilter:QWORD
EXTERN __imp_TranslateMessage:QWORD
EXTERN __imp_UnregisterWaitEx:QWORD
EXTERN __imp_WaitForSingleObject:QWORD
EXTERN __imp_WideCharToMultiByte:QWORD
EXTERN stack_cookie:QWORD

.const
align 8
s_remove_startup LABEL BYTE
    wide     "--remove-startup"
    dw       0
align 16
s_local_mediacenterupdater_instance LABEL BYTE
IFDEF MCU_DEV
    wide     "Local\MediaCenterUpdater.Dev.Instance"
    dw       0
ELSE
    wide     "Local\MediaCenterUpdater.Instance"
    dw       0
ENDIF
align 8
s_elevated_handoff LABEL BYTE
    wide     "--elevated-handoff"
    dw       0
align 8
s_local_mediacenterupdater_show LABEL BYTE
IFDEF MCU_DEV
    wide     "Local\MediaCenterUpdater.Dev.Show"
    dw       0
ELSE
    wide     "Local\MediaCenterUpdater.Show"
    dw       0
ENDIF
align 8
s_tray LABEL BYTE
    wide     "--tray"
    dw       0
align 8
s_media_center_updater LABEL BYTE
    wide     "Media Center Updater"
    dw       0
align 16
s_windows_could_not_start_the_update_reopen_the_u LABEL BYTE
    wide     "Windows could not start the update. Reopen the updater to try again."
    dw       0
align 8
s_exception_0x_08lx_at_p LABEL BYTE
    wide     " Exception 0x%08lX at %p"
    dw       cr_ch, lf_ch, 0
align 8
s_crash_log LABEL BYTE
    wide     "crash.log"
    dw       0
align 8
s_crash_previous_log LABEL BYTE
    wide     "crash.previous.log"
    dw       0

.data?
align 16
store db STORE_BYTES dup(?)
align 16
settings db SETTINGS_BYTES dup(?)
align 16
providers db 296 dup(?)
align 16
coordinator db 96 dup(?)

.code

; The PE loader starts here. Honour STARTF_USESHOWWINDOW, then hand the
; module and show mode to the ordinary window initialization path.
EXTERN init_stack_cookie:PROC
EXTERN __imp_GetModuleHandleW:QWORD
EXTERN __imp_GetStartupInfoW:QWORD
EXTERN __imp_ExitProcess:QWORD

start PROC FRAME
    frame_space 152
    .endprolog
    call     init_stack_cookie
    lea      rcx, [rsp+32]
    call     qword ptr [__imp_GetStartupInfoW]
    xor      ecx, ecx
    call     qword ptr [__imp_GetModuleHandleW]
    mov      rcx, rax
    xor      edx, edx
    xor      r8d, r8d
    mov      r9d, 10                 ; SW_SHOWDEFAULT
    test     dword ptr [rsp+32+60], 1
    jz       launch
    movzx    r9d, word ptr [rsp+32+64]
launch:
    call     wWinMain
    mov      ecx, eax
    call     qword ptr [__imp_ExitProcess]
    int      3
start ENDP

; wWinMain(HINSTANCE instance, HINSTANCE previous, PWSTR command_line, int show_command) -> int WINAPI
wWinMain PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 2328
    .endprolog
    mov      ebx, r9d
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2320], rax
    lea      rsi, [rsp + 108]
    mov      dword ptr [rsi], 0
    call     qword ptr [__imp_GetCommandLineW]
    mov      rcx, rax
    mov      rdx, rsi
    call     qword ptr [__imp_CommandLineToArgvW]
    mov      r14, rax
    test     rax, rax
    je       L_do_CreateMutexW_2
    ; Used by the uninstaller: remove the sign-in startup task, then quit without showing a window.
    movsxd   r15, dword ptr [rsp + 108]
    cmp      r15, 2
    jl       L_do_CreateMutexW
    mov      r12d, 1
    lea      rsi, [s_remove_startup]
L_do_str_ieq:
    mov      rcx, qword ptr [r14 + 8*r12]
    mov      rdx, rsi
    call     str_ieq
    test     al, al
    jne      L_do_startup_set
    inc      r12
    cmp      r15, r12
    jne      L_do_str_ieq
L_do_CreateMutexW:
    ; One updater per desktop session, including elevated and ordinary launches.
    lea      r8, [s_local_mediacenterupdater_instance]
    xor      ecx, ecx
    mov      edx, 1
    call     qword ptr [__imp_CreateMutexW]
    test     rax, rax
    jne      L_do_GetLastError
    mov      rcx, r14
    call     qword ptr [__imp_LocalFree]
    xor      r12d, r12d
    jmp      L_branch
L_do_CreateMutexW_2:
    mov      dword ptr [rsp + 108], 0
    lea      r8, [s_local_mediacenterupdater_instance]
    xor      r12d, r12d
    xor      ecx, ecx
    mov      edx, 1
    call     qword ptr [__imp_CreateMutexW]
    test     rax, rax
    je       L_branch
L_do_GetLastError:
    mov      rsi, rax
    call     qword ptr [__imp_GetLastError]
    cmp      eax, 183
    jne      L_do_CreateEventW
    movsxd   r12, dword ptr [rsp + 108]
    cmp      r12, 2
    jl       L_do_OpenEventW
    mov      r13d, 1
    lea      r15, [s_elevated_handoff]
L_do_wide_compare:
    mov      rcx, qword ptr [r14 + 8*r13]
    mov      rdx, r15
    call     wide_compare
    test     eax, eax
    je       L_do_WaitForSingleObject
    inc      r13
    cmp      r12, r13
    jne      L_do_wide_compare
    jmp      L_do_OpenEventW
L_do_startup_set:
    xor      r12d, r12d
    lea      rdx, [rsp + 112]
    mov      r8d, 1024
    xor      ecx, ecx
    call     startup_set
    jmp      L_do_LocalFree
L_do_WaitForSingleObject:
    ; The copy that asked for administrator rights is closing; wait for it to let go.
    mov      rcx, rsi
    mov      edx, 15000
    call     qword ptr [__imp_WaitForSingleObject]
    test     eax, -129
    je       L_do_CreateEventW
L_do_OpenEventW:
    lea      r8, [s_local_mediacenterupdater_show]
    xor      r12d, r12d
    mov      ecx, 2
    xor      edx, edx
    call     qword ptr [__imp_OpenEventW]
    test     rax, rax
    je       L_do_CloseHandle
    mov      rdi, rax
    mov      rcx, rax
    call     qword ptr [__imp_SetEvent]
    mov      rcx, rdi
    call     qword ptr [__imp_CloseHandle]
L_do_CloseHandle:
    mov      rcx, rsi
    call     qword ptr [__imp_CloseHandle]
    test     r14, r14
    je       L_branch
L_do_LocalFree:
    mov      rcx, r14
    call     qword ptr [__imp_LocalFree]
    jmp      L_branch
L_do_CreateEventW:
    lea      r9, [s_local_mediacenterupdater_show]
    xor      ecx, ecx
    xor      edx, edx
    xor      r8d, r8d
    call     qword ptr [__imp_CreateEventW]
    mov      qword ptr [rsp + 56], rax
    mov      qword ptr [rsp + 96], 0
    movsxd   r15, dword ptr [rsp + 108]
    cmp      r15, 2
    jl       L_test_arguments
    add      r15, -2
    xor      r13d, r13d
    lea      r12, [s_tray]
L_do_str_ieq_2:
    mov      rcx, qword ptr [r14 + 8*r13 + 8]
    mov      rdx, r12
    call     str_ieq
    mov      ebp, eax
    test     al, al
    jne      L_do_LocalFree_2
    cmp      r15, r13
    lea      r13, [r13 + 1]
    jne      L_do_str_ieq_2
    jmp      L_do_LocalFree_2
L_test_arguments:
    xor      ebp, ebp
    test     r14, r14
    je       L_do_store_init
L_do_LocalFree_2:
    mov      rcx, r14
    call     qword ptr [__imp_LocalFree]
L_do_store_init:
    lea      r14, [store]
    mov      rcx, r14
    xor      edx, edx
    call     store_init
    lea      rcx, [record_crash]
    call     qword ptr [__imp_SetUnhandledExceptionFilter]
    lea      r12, [settings]
    mov      rcx, r14
    mov      rdx, r12
    call     store_load
    ; Installation logs from earlier updates would otherwise pile up for good.
    mov      rcx, r14
    call     providers_prune_downloads
    mov      rcx, r14
    call     self_update_prune
    lea      r13, [providers]
    mov      rcx, r13
    xor      edx, edx
    xor      r8d, r8d
    call     providers_init
    lea      r15, [rsp + 64]
    mov      rcx, r15
    mov      rdx, r13
    call     providers_interface
    lea      r13, [coordinator]
    mov      rcx, r13
    mov      rdx, r12
    mov      r8, r14
    mov      r9, r15
    call     coordinator_init
    ; The built-in provider has separate request and response state per app.
    mov      byte ptr [r13 + COORD_PARALLEL], 1
    mov      dword ptr [rsp + 40], ebx
    mov      byte ptr [rsp + 32], bpl
    mov      rcx, rdi
    mov      rdx, r12
    mov      r8, r14
    mov      r9, r13
    call     main_window_create
    mov      r12d, 1
    test     al, al
    mov      r13, qword ptr [rsp + 56]
    je       L_do_main_window_shutdown
    test     r13, r13
    je       L_do_GetMessageW
    mov      dword ptr [rsp + 40], 0
    mov      dword ptr [rsp + 32], -1
    lea      r8, [show_requested]
    lea      rcx, [rsp + 96]
    mov      rdx, r13
    xor      r9d, r9d
    call     qword ptr [__imp_RegisterWaitForSingleObject]
L_do_GetMessageW:
    lea      rcx, [rsp + 112]
    xor      edx, edx
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_GetMessageW]
    test     eax, eax
    jle      L_test_status_0
    lea      rdi, [rsp + 112]
    mov      rbx, qword ptr [__imp_GetMessageW]
    mov      r14, qword ptr [__imp_TranslateMessage]
    mov      r15, qword ptr [__imp_DispatchMessageW]
L_do_main_window_handle_message:
    mov      rcx, rdi
    call     main_window_handle_message
    test     al, al
    jne      L_loop_status_getmessagew_messa
    mov      rcx, rdi
    call     r14
    mov      rcx, rdi
    call     r15
L_loop_status_getmessagew_messa:
    mov      rcx, rdi
    xor      edx, edx
    xor      r8d, r8d
    xor      r9d, r9d
    call     rbx
    test     eax, eax
    jg       L_do_main_window_handle_message
L_test_status_0:
    mov      r12d, 1
    test     eax, eax
    jne      L_do_UnregisterWaitEx
    mov      r12d, dword ptr [rsp + 128]
L_do_UnregisterWaitEx:
    mov      rcx, qword ptr [rsp + 96]
    test     rcx, rcx
    je       L_do_main_window_shutdown
    mov      rdx, -1
    call     qword ptr [__imp_UnregisterWaitEx]
L_do_main_window_shutdown:
    call     main_window_shutdown
    test     r13, r13
    je       L_do_ReleaseMutex
    mov      rcx, r13
    call     qword ptr [__imp_CloseHandle]
L_do_ReleaseMutex:
    mov      rcx, rsi
    call     qword ptr [__imp_ReleaseMutex]
    mov      rcx, rsi
    call     qword ptr [__imp_CloseHandle]
    ; Inno Setup checks the instance mutex. Hand off at the very end of shutdown.
    call     self_update_launch
    test     al, al
    jne      L_do_store_destroy
    lea      rsi, [rsp + 112]
    mov      rcx, rsi
    call     dto_now
    lea      rdi, [rsp + 136]
    mov      r8d, 2184
    mov      rcx, rdi
    xor      edx, edx
    call     fill_bytes
    mov      byte ptr [rdi + 2176], 1
    lea      r8, [s_media_center_updater]
    mov      edx, 64
    mov      rcx, rdi
    call     str_copy
    lea      rcx, [rsp + 264]
    lea      r8, [s_windows_could_not_start_the_update_reopen_the_u]
    mov      edx, 1024
    call     str_copy
    lea      rcx, [store]
    mov      rdx, rsi
    call     store_log
    mov      r12d, 1
L_do_store_destroy:
    lea      rcx, [store]
    call     store_destroy
L_branch:
    mov      rax, qword ptr [rsp + 2320]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, r12d
    add      rsp, 2328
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
    mov      rcx, qword ptr [rsp + 2320]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
wWinMain ENDP

; record_crash(EXCEPTION_POINTERS *exception) -> LONG WINAPI
record_crash PROC PRIVATE FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 5112
    .endprolog
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 5104], rax
    lea      rbx, [rsp + 72]
    mov      rcx, rbx
    call     dto_now
    lea      rsi, [rsp + 608]
    mov      r14d, 200
    mov      r8d, 200
    mov      rcx, rbx
    mov      rdx, rsi
    call     dto_format
    mov      rcx, rsi
    call     wide_length
    mov      rcx, qword ptr [rdi]
    mov      rdx, qword ptr [rcx + 16]
    mov      r9d, dword ptr [rcx]
    sub      r14, rax
    lea      rcx, [rsp + 2*rax]
    add      rcx, 608
    mov      qword ptr [rsp + 32], rdx
    lea      r8, [s_exception_0x_08lx_at_p]
    mov      rdx, r14
    call     str_fmt
    ; Avoid heap allocations inside an unhandled exception filter, and rotate crash.log so it never grows
    ; unbounded.
    xorps    xmm0, xmm0
    movups   xmmword ptr [rsp + 48], xmm0
    lea      rax, [rsp + 96]
    mov      qword ptr [rsp + 32], rax
    mov      dword ptr [rsp + 40], 512
    mov      ecx, 65001
    xor      edx, edx
    mov      r8, rsi
    mov      r9d, -1
    call     qword ptr [__imp_WideCharToMultiByte]
    cmp      eax, 2
    jl       L_return_exception_execute_handler
    mov      esi, eax
    lea      rdi, [store]
    lea      r9, [s_crash_log]
    lea      rbx, [rsp + 3056]
    mov      edx, 1024
    mov      rcx, rbx
    mov      r8, rdi
    call     path_join
    lea      r9, [s_crash_previous_log]
    lea      r14, [rsp + 1008]
    mov      edx, 1024
    mov      rcx, r14
    mov      r8, rdi
    call     path_join
    dec      esi
    mov      qword ptr [rsp + 32], 524288
    lea      r8, [rsp + 96]
    mov      rcx, rbx
    mov      rdx, r14
    mov      r9, rsi
    call     file_append_rotated
L_return_exception_execute_handler:
    mov      rax, qword ptr [rsp + 5104]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, 1
    add      rsp, 5112
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 5104]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
record_crash ENDP

; show_requested(void *context, BOOLEAN timed_out) -> void CALLBACK
show_requested PROC PRIVATE
    jmp      main_window_show
show_requested ENDP

END
