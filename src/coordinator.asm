; Run one scan at a time, enforce per-app preferences and persist the next scheduled run.
; The busy flag is acquired before copying monitored programs into a snapshot.
; Workers read only that copy. The next scheduled time is saved before a run starts.
include native.inc

EXTERN app_name:PROC
EXTERN check_stack_cookie:PROC
EXTERN copy_bytes:PROC
EXTERN dto_from_ticks:PROC
EXTERN dto_now:PROC
EXTERN fill_bytes:PROC
EXTERN probe_stack:PROC
EXTERN result_set:PROC
EXTERN store_log:PROC
EXTERN store_save:PROC
EXTERN str_copy:PROC
EXTERN str_fmt:PROC
EXTERN time_from_parts:PROC
EXTERN time_local_to_utc:PROC
EXTERN time_now:PROC
EXTERN time_to_local:PROC
EXTERN time_to_parts:PROC
EXTERN xalloc:PROC
EXTERN xfree:PROC
EXTERN __imp_CloseThreadpoolWork:QWORD
EXTERN __imp_CreateThreadpoolWork:QWORD
EXTERN __imp_GetTickCount64:QWORD
EXTERN __imp_SubmitThreadpoolWork:QWORD
EXTERN __imp_WaitForThreadpoolWorkCallbacks:QWORD
EXTERN stack_cookie:QWORD

CHECK_WORK       EQU 0
CHECK_PROVIDER   EQU 8
CHECK_PROGRAM    EQU 16
CHECK_STATUS     EQU 24
CHECK_RESULT     EQU 32
CHECK_BYTES      EQU CHECK_RESULT + RESULT_BYTES
CHECK_TIMEOUT    EQU 120000

.const
align 16
vec_00000017 LABEL BYTE
    dd       23
    dd       59
    db       4 dup(0)
    db       4 dup(0)
align 16
s_turn_on_monitoring_for_at_least_one_program LABEL BYTE
    wide     "Turn on monitoring for at least one program."
    dw       0
align 16
s_scan_and_automatic_updates_started LABEL BYTE
    wide     "Scan and automatic updates started."
    dw       0
align 16
s_update_check_started_no_updates_will_be_install LABEL BYTE
    wide     "Update check started. No updates will be installed during this check."
    dw       0
align 8
s_updater LABEL BYTE
    wide     "Updater"
    dw       0
align 8
s_checking_s LABEL BYTE
    wide     "Checking %s..."
    dw       0
align 8
s_checking_for_updates LABEL BYTE
    wide     "Checking for updates..."
    dw       0
align 4
s_empty LABEL BYTE
    db       2 dup(0)
align 16
s_could_not_check_whether_s_is_in_use_so_the_upda LABEL BYTE
    wide     "Could not check whether %s is in use, so the update was not installed."
    dw       0
align 16
s_update_waiting_s_it_will_be_installed_when_s_is LABEL BYTE
    wide     "Update waiting: %s It will be installed when %s is not in use."
    dw       0
align 8
s_update_waiting_s LABEL BYTE
    wide     "Update waiting: %s"
    dw       0
align 8
s_updating_s LABEL BYTE
    wide     "Updating %s..."
    dw       0
align 16
s_installing_update_keep_the_updater_running LABEL BYTE
    wide     "Installing update. Keep the updater running."
    dw       0
align 16
s_the_operation_timed_out_check_the_program_befor LABEL BYTE
    wide     "The operation timed out. Check the program before retrying."
    dw       0
align 16
s_the_operation_failed_check_the_connection_and_p LABEL BYTE
    wide     "The operation failed. Check the connection and program settings, then try again."
    dw       0
align 8
s_d_waiting LABEL BYTE
    wide     "%d waiting, "
    dw       0
align 16
s_finished_d_updated_d_updates_available_s_d_need LABEL BYTE
    wide     "Finished: %d updated, %d updates available, %s%d need attention."
    dw       0

.code

; coordinator_init(Coordinator *coordinator, AppSettings *settings, SettingsStore *store, UpdateProvider
; provider)
coordinator_init PROC FRAME
    frame_space 2088
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2080], rax
    xorps    xmm0, xmm0
    movups   xmmword ptr [rcx + 80], xmm0
    movups   xmmword ptr [rcx + 64], xmm0
    movups   xmmword ptr [rcx + 48], xmm0
    movups   xmmword ptr [rcx + 32], xmm0
    movups   xmmword ptr [rcx + 16], xmm0
    mov      qword ptr [rcx], rdx
    mov      qword ptr [rcx + 8], r8
    movups   xmm0, xmmword ptr [r9]
    movups   xmm1, xmmword ptr [r9 + 16]
    movups   xmmword ptr [rcx + 32], xmm1
    movups   xmmword ptr [rcx + 16], xmm0
    cmp      byte ptr [rdx + 38], 1
    jne      L_branch
    cmp      byte ptr [rdx + 88], 0
    jne      L_branch
    lea      rdx, [rsp + 32]
    mov      r8d, 1024
    call     coordinator_recalculate_schedule
L_branch:
    mov      rax, qword ptr [rsp + 2080]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2088
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2080]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
coordinator_init ENDP

; coordinator_recalculate_schedule(Coordinator *coordinator, wchar_t *error, size_t error_cap) -> bool
coordinator_recalculate_schedule PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 96
    .endprolog
    mov      rsi, r8
    mov      rdi, rdx
    mov      rbx, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 88], rax
    mov      r14, qword ptr [rcx]
    lea      r13, [r14 + 88]
    cmp      byte ptr [r14 + 38], 1
    jne      L_next
    lea      r15, [rsp + 40]
    mov      rcx, r15
    call     dto_now
    lea      rdx, [r14 + 40]
    lea      r12, [rsp + 64]
    mov      rcx, r12
    mov      r8, r15
    call     coordinator_compute_next_run
    mov      rax, qword ptr [r12 + 16]
    mov      qword ptr [r13 + 16], rax
    movups   xmm0, xmmword ptr [r12]
    movups   xmmword ptr [r13], xmm0
    jmp      L_do_store_save
L_next:
    mov      byte ptr [r13], 0
L_do_store_save:
    mov      rcx, qword ptr [rbx + 8]
    mov      rdx, r14
    mov      r8, rdi
    mov      r9, rsi
    call     store_save
    mov      rcx, qword ptr [rsp + 88]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 96
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 88]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
coordinator_recalculate_schedule ENDP

; coordinator_is_busy(const Coordinator *coordinator) -> bool
coordinator_is_busy PROC
    mov      eax, dword ptr [rcx + 88]
    test     eax, eax
    setne    al
    ret
coordinator_is_busy ENDP

; coordinator_compute_next_run(const ScheduleTiming *timing, DateTimeOffset now) -> DateTimeOffset
coordinator_compute_next_run PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 104
    .endprolog
    mov      r15, rdx
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 96], rax
    cmp      dword ptr [rdx], 0
    je       L_return_dto_from_ticks_now_ticks
    mov      qword ptr [rsp + 32], rsi
    mov      rbx, 0C92A69C000h
    mov      qword ptr [rsp + 40], r8
    mov      rcx, qword ptr [r8 + 8]
    lea      r14, [rsp + 64]
    mov      rdx, r14
    call     time_to_local
    mov      rcx, r14
    call     time_from_parts
    mov      r12, rax
    movq     xmm0, qword ptr [r15 + 12]
    pxor     xmm1, xmm1
    movdqa   xmm2, xmm0
    pcmpgtd  xmm2, xmm1
    pand     xmm2, xmm0
    movq     xmm0, qword ptr [vec_00000017]
    movdqa   xmm1, xmm0
    pcmpgtd  xmm1, xmm2
    pand     xmm2, xmm1
    pandn    xmm1, xmm0
    por      xmm1, xmm2
    pshuflw  xmm0, xmm1, 232
    movd     dword ptr [r14 + 8], xmm0
    mov      dword ptr [r14 + 12], 0
    mov      rcx, r14
    call     time_from_parts
    lea      r14, [rax + rbx]
    cmp      rax, r12
    cmovg    r14, rax
    mov      eax, dword ptr [r15 + 20]
    and      eax, 127
    mov      ebp, 127
    cmovne   ebp, eax
    xor      esi, esi
    lea      r15, [rsp + 48]
    lea      r12, [rsp + 80]
L_do_time_to_parts:
    mov      rcx, r14
    mov      rdx, r15
    call     time_to_parts
    movzx    eax, byte ptr [rsp + 52]
    bt       ebp, eax
    jae      L_loop_int_day_0_day_9_day_cand
    mov      r13, r14
    xor      edi, edi
L_do_time_to_parts_2:
    mov      rcx, r13
    mov      rdx, r15
    call     time_to_parts
    mov      rcx, r15
    mov      rdx, r12
    call     time_local_to_utc
    ; A time skipped by the spring-forward change runs at the next valid local minute.
    cmp      rdi, 1438
    ja       L_loop_int_i_0_i_count_i
    inc      rdi
    add      r13, 600000000
    test     eax, eax
    je       L_do_time_to_parts_2
L_loop_int_i_0_i_count_i:
    ; A repeated hour has two instants; take the first that is still ahead.
    test     eax, eax
    jle      L_loop_int_day_0_day_9_day_cand
    mov      rcx, qword ptr [rsp + 40]
    mov      rcx, qword ptr [rcx + 8]
    mov      eax, eax
    xor      r8d, r8d
L_test_instants_i_now_ticks:
    mov      rdx, qword ptr [rsp + 8*r8 + 80]
    cmp      rdx, rcx
    jg       L_test_instants_i_now_ticks_2
    inc      r8
    cmp      rax, r8
    jne      L_test_instants_i_now_ticks
L_loop_int_day_0_day_9_day_cand:
    ; Far enough ahead to reach a single chosen day a week away.
    inc      esi
    add      r14, rbx
    cmp      esi, 9
    jne      L_do_time_to_parts
    mov      rax, qword ptr [rsp + 40]
    add      rbx, qword ptr [rax + 8]
    mov      rsi, qword ptr [rsp + 32]
    mov      rcx, rsi
    mov      rdx, rbx
    jmp      L_do_dto_from_ticks
L_test_instants_i_now_ticks_2:
    mov      rsi, qword ptr [rsp + 32]
    jmp      L_next
L_return_dto_from_ticks_now_ticks:
    mov      eax, dword ptr [r15 + 4]
    cmp      eax, 16
    mov      ecx, 15
    cmovge   ecx, eax
    mov      eax, 43200
    cmp      ecx, eax
    cmovge   ecx, eax
    imul     rdx, rcx, 600000000
    add      rdx, qword ptr [r8 + 8]
L_next:
    mov      rcx, rsi
L_do_dto_from_ticks:
    call     dto_from_ticks
    mov      rax, qword ptr [rsp + 96]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      rax, rsi
    add      rsp, 104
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
    mov      rcx, qword ptr [rsp + 96]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
coordinator_compute_next_run ENDP

; coordinator_begin(Coordinator *coordinator, RunSnapshot *snapshot) -> bool
coordinator_begin PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rsi, rcx
    mov      ecx, 1
    xor      eax, eax
    lock     cmpxchg dword ptr [rsi + 88], ecx
    sete     bl
    jne      L_return
    mov      rdi, rdx
    mov      rax, qword ptr [rsi + 72]
    test     rax, rax
    je       L_set_snapshot_count
    mov      rcx, qword ptr [rsi + 48]
    mov      dl, 1
    call     rax
L_set_snapshot_count:
    mov      dword ptr [rdi + SNAPSHOT_COUNT], 0
    mov      rax, qword ptr [rsi]
    cmp      dword ptr [rax + SETTINGS_COUNT], 0
    jle      L_return
    xor      r14d, r14d
    xor      r15d, r15d
L_test_coordinator_settings_pro:
    cmp      byte ptr [rax + r14 + 172], 1
    jne      L_loop_int_i_0_i_coordinator_se
    movsxd   rax, dword ptr [rdi + SNAPSHOT_COUNT]
    lea      ecx, [rax + 1]
    mov      dword ptr [rdi + SNAPSHOT_COUNT], ecx
    imul     rcx, rax, PROGRAM_BYTES
    add      rcx, rdi
    mov      rax, qword ptr [rsi]
    lea      rdx, [rax + r14]
    add      rdx, 168
    mov      r8d, PROGRAM_BYTES
    call     copy_bytes
    mov      rax, qword ptr [rsi]
L_loop_int_i_0_i_coordinator_se:
    inc      r15
    movsxd   rcx, dword ptr [rax + SETTINGS_COUNT]
    add      r14, PROGRAM_BYTES
    cmp      r15, rcx
    jl       L_test_coordinator_settings_pro
L_return:
    mov      eax, ebx
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
coordinator_begin ENDP

; The run thread checks the first app. At most APP_COUNT - 1 other checks can
; overlap it. They only use their own result and the immutable run snapshot.
; All UI notifications, logging and counters stay on the run thread in order.
check_worker PROC PRIVATE FRAME
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rbx, rdx
    call     qword ptr [__imp_GetTickCount64]
    lea      r8, [rax + CHECK_TIMEOUT]
    mov      rax, qword ptr [rbx + CHECK_PROVIDER]
    mov      rcx, qword ptr [rax]
    mov      rdx, qword ptr [rbx + CHECK_PROGRAM]
    lea      r9, [rbx + CHECK_RESULT]
    call     qword ptr [rax + 8]
    mov      dword ptr [rbx + CHECK_STATUS], eax
    add      rsp, 32
    pop      rbx
    ret
check_worker ENDP

queue_checks PROC PRIVATE FRAME
    push_nv  r12
    push_nv  rdi
    push_nv  rsi
    push_nv  rbp
    push_nv  rbx
    frame_space 32
    .endprolog
    lea      rsi, [rcx + 16]              ; UpdateProvider
    mov      edi, dword ptr [rdx + SNAPSHOT_COUNT]
    dec      edi
    lea      rbp, [rdx + PROGRAM_BYTES]
    imul     ecx, edi, CHECK_BYTES
    call     xalloc
    mov      r12, rax
    mov      rbx, rax
next_check:
    mov      qword ptr [rbx + CHECK_PROVIDER], rsi
    mov      qword ptr [rbx + CHECK_PROGRAM], rbp
    lea      rcx, [check_worker]
    mov      rdx, rbx
    xor      r8d, r8d
    call     qword ptr [__imp_CreateThreadpoolWork]
    mov      qword ptr [rbx + CHECK_WORK], rax
    test     rax, rax
    je       check_inline                   ; let the run thread do this one
    mov      rcx, rax
    call     qword ptr [__imp_SubmitThreadpoolWork]
check_inline:
    add      rbp, PROGRAM_BYTES
    add      rbx, CHECK_BYTES
    dec      edi
    jne      next_check
    mov      rax, r12
    add      rsp, 32
    pop      rbx
    pop      rbp
    pop      rsi
    pop      rdi
    pop      r12
    ret
queue_checks ENDP

; coordinator_execute(Coordinator *coordinator, const RunSnapshot *snapshot, bool install_updates) -> int
coordinator_execute PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 4392
    .endprolog
    mov      ebp, r8d
    mov      r12, rdx
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 4368], rax
    mov      qword ptr [rsp + 4376], 0   ; work for snapshot entries 1 through count - 1
    mov      ecx, RESULT_BYTES
    call     xalloc
    mov      rdi, rax
    mov      ecx, RESULT_BYTES
    call     xalloc
    mov      rbx, rax
    cmp      dword ptr [r12 + SNAPSHOT_COUNT], 0
    je       L_test_coordinator_events_summa_2
    lea      rax, [s_scan_and_automatic_updates_started]
    lea      r8, [s_update_check_started_no_updates_will_be_install]
    test     bpl, bpl
    cmovne   r8, rax
    lea      rdx, [s_updater]
    xor      r14d, r14d
    mov      rcx, rsi
    xor      r9d, r9d
    call     write_activity
    cmp      dword ptr [r12 + SNAPSHOT_COUNT], 0
    jle      L_do_fill_bytes_3
    mov      byte ptr [rsp + 63], bpl
    ; Install runs must check usage and install serially. Never prefetch a
    ; result that could be stale by the time a preceding installer finishes.
    test     bpl, bpl
    jne      checks_ready
    cmp      byte ptr [rsi + COORD_PARALLEL], 1
    jne      checks_ready
    mov      eax, dword ptr [r12 + SNAPSHOT_COUNT]
    cmp      eax, 2
    jb       checks_ready
    cmp      eax, APP_COUNT
    ja       checks_ready
    mov      rcx, rsi
    mov      rdx, r12
    call     queue_checks
    mov      qword ptr [rsp + 4376], rax
checks_ready:
    mov      eax, 392
    mov      rcx, rdi
    add      rcx, rax
    mov      qword ptr [rsp + 88], rcx
    mov      rcx, rbx
    add      rcx, rax
    mov      qword ptr [rsp + 80], rcx
    lea      rbp, [rsp + 2320]
    mov      qword ptr [rsp + 96], r12
    xor      r15d, r15d
    mov      dword ptr [rsp + 68], 0
    mov      dword ptr [rsp + 76], 0
    mov      dword ptr [rsp + 64], 0
    mov      dword ptr [rsp + 72], 0
L_do_app_name:
    mov      ecx, dword ptr [r12]
    call     app_name
    mov      r14, rax
    mov      edx, 1024
    mov      rcx, rbp
    lea      r8, [s_checking_s]
    mov      r9, rax
    call     str_fmt
    mov      rax, qword ptr [rsi + 80]
    test     rax, rax
    je       L_do_result_set
    mov      rcx, qword ptr [rsi + 48]
    mov      rdx, rbp
    xor      r8d, r8d
    call     rax
L_do_result_set:
    mov      r13, rbp
    mov      edx, dword ptr [r12]
    lea      rax, [s_checking_for_updates]
    mov      qword ptr [rsp + 40], rax
    lea      r9, [s_empty]
    mov      qword ptr [rsp + 32], r9
    mov      rcx, rbx
    mov      r8d, 1
    call     result_set
    mov      rax, qword ptr [rsi + 56]
    test     rax, rax
    je       L_do_GetTickCount64
    mov      rcx, qword ptr [rsi + 48]
    mov      rdx, rbx
    call     rax
L_do_GetTickCount64:
    mov      rbp, qword ptr [rsp + 4376]
    test     rbp, rbp
    je       direct_check
    test     r15, r15
    je       direct_check
    lea      rax, [r15 - 1]
    imul     rax, CHECK_BYTES
    add      rbp, rax
    mov      rcx, qword ptr [rbp + CHECK_WORK]
    test     rcx, rcx
    je       direct_check
    xor      edx, edx
    call     qword ptr [__imp_WaitForThreadpoolWorkCallbacks]
    mov      rcx, qword ptr [rbp + CHECK_WORK]
    call     qword ptr [__imp_CloseThreadpoolWork]
    mov      eax, dword ptr [rbp + CHECK_STATUS]
    test     eax, eax
    jne      L_branch
    mov      rcx, rdi
    lea      rdx, [rbp + CHECK_RESULT]
    mov      r8d, RESULT_BYTES
    call     copy_bytes
    jmp      L_test_coordinator_events_resul
direct_check:
    mov      rbp, qword ptr [rsi + 24]
    call     qword ptr [__imp_GetTickCount64]
    lea      r8, [rax + CHECK_TIMEOUT]
    mov      rcx, qword ptr [rsi + 16]
    mov      rdx, r12
    mov      r9, rdi
    call     rbp
    test     eax, eax
    je       L_test_coordinator_events_resul
L_branch:
    ; Provider errors can contain endpoint credentials. Show a safe category only.
    lea      rbp, [s_the_operation_timed_out_check_the_program_befor]
    cmp      eax, 2
    je       L_do_result_set_2
    lea      rbp, [s_the_operation_failed_check_the_connection_and_p]
L_do_result_set_2:
    mov      edx, dword ptr [r12]
    mov      qword ptr [rsp + 40], rbp
    lea      r9, [s_empty]
    mov      qword ptr [rsp + 32], r9
    mov      rcx, rbx
    mov      r8d, 8
    call     result_set
    mov      rax, qword ptr [rsi + 56]
    test     rax, rax
    je       L_do_write_activity
    mov      rcx, qword ptr [rsi + 48]
    mov      rdx, rbx
    call     rax
L_do_write_activity:
    mov      rcx, rsi
    mov      rdx, r14
    mov      r8, rbp
    mov      r9b, 1
    call     write_activity
    inc      dword ptr [rsp + 64]
    mov      rbp, r13
    jmp      L_loop_int_i_0_i_snapshot_count
L_test_coordinator_events_resul:
    mov      rax, qword ptr [rsi + 56]
    test     rax, rax
    je       L_do_write_activity_2
    mov      rcx, qword ptr [rsi + 48]
    mov      rdx, rdi
    call     rax
L_do_write_activity_2:
    cmp      dword ptr [rdi + 4], 8
    sete     r9b
    mov      rcx, rsi
    mov      rdx, r14
    mov      r8, qword ptr [rsp + 88]
    call     write_activity
    mov      eax, dword ptr [rdi + 4]
    lea      ecx, [rax - 7]
    cmp      ecx, 2
    mov      rbp, r13
    jae      L_do_fill_bytes
L_test_usage_state_usage_in_use:
    inc      dword ptr [rsp + 64]
    jmp      L_loop_int_i_0_i_snapshot_count
L_do_fill_bytes:
    cmp      eax, 3
    jne      L_loop_int_i_0_i_snapshot_count
    mov      r8d, 2052
    lea      rcx, [rsp + 268]
    xor      edx, edx
    call     fill_bytes
    cmp      byte ptr [rsp + 63], 0
    je       L_next
    cmp      byte ptr [r12 + 5], 1
    jne      L_next
    cmp      byte ptr [r12 + PROGRAM_WAIT], 1
    jne      L_do_copy_bytes
    mov      rbp, qword ptr [rsi + 40]
    call     qword ptr [__imp_GetTickCount64]
    lea      r8, [rax + 30000]
    mov      rcx, qword ptr [rsi + 16]
    mov      rdx, r12
    lea      r9, [rsp + 268]
    call     rbp
    test     eax, eax
    je       L_do_copy_bytes
    ; Never install when the busy check itself failed; the user asked to wait.
    mov      dword ptr [rsp + 268], 2
    mov      edx, 1024
    lea      rcx, [rsp + 272]
    lea      r8, [s_could_not_check_whether_s_is_in_use_so_the_upda]
    mov      r9, r14
    call     str_fmt
L_do_copy_bytes:
    mov      ebp, dword ptr [rsp + 268]
    test     ebp, ebp
    je       L_do_str_fmt
    mov      r8d, RESULT_BYTES
    mov      rcx, rbx
    mov      rdx, rdi
    call     copy_bytes
    cmp      ebp, 1
    jne      L_next_2
    mov      qword ptr [rsp + 32], r14
    mov      edx, 1024
    mov      rcx, qword ptr [rsp + 80]
    lea      r8, [s_update_waiting_s_it_will_be_installed_when_s_is]
    jmp      L_do_str_fmt_2
L_do_str_fmt:
    cmp      byte ptr [r12 + 5], 1
    mov      rbp, r13
    jne      L_next
    mov      edx, 1024
    mov      rcx, rbp
    lea      r8, [s_updating_s]
    mov      r9, r14
    call     str_fmt
    mov      rax, qword ptr [rsi + 80]
    test     rax, rax
    je       L_do_copy_bytes_2
    mov      rcx, qword ptr [rsi + 48]
    mov      rdx, rbp
    xor      r8d, r8d
    call     rax
L_do_copy_bytes_2:
    mov      r8d, RESULT_BYTES
    mov      rcx, rbx
    mov      rdx, rdi
    call     copy_bytes
    mov      dword ptr [rbx + 4], 4
    mov      edx, 1024
    mov      rcx, qword ptr [rsp + 80]
    lea      r8, [s_installing_update_keep_the_updater_running]
    call     str_copy
    mov      rax, qword ptr [rsi + 56]
    test     rax, rax
    je       L_do_copy_bytes_3
    mov      rcx, qword ptr [rsi + 48]
    mov      rdx, rbx
    call     rax
L_do_copy_bytes_3:
    ; Do not cancel or terminate a running installer just because the user hides the window.
    mov      r8d, RESULT_BYTES
    mov      rcx, rbx
    mov      rdx, rdi
    call     copy_bytes
    mov      rbp, qword ptr [rsi + 32]
    call     qword ptr [__imp_GetTickCount64]
    lea      r9, [rax + 1800000]
    mov      rcx, qword ptr [rsi + 16]
    mov      qword ptr [rsp + 32], rdi
    mov      rdx, r12
    mov      r8, rbx
    call     rbp
    test     eax, eax
    jne      L_branch
    mov      rax, qword ptr [rsi + 56]
    test     rax, rax
    je       L_do_write_activity_3
    mov      rcx, qword ptr [rsi + 48]
    mov      rdx, rdi
    call     rax
L_do_write_activity_3:
    cmp      dword ptr [rdi + 4], 8
    sete     r9b
    mov      rcx, rsi
    mov      rdx, r14
    mov      r8, qword ptr [rsp + 88]
    call     write_activity
    mov      eax, dword ptr [rdi + 4]
    add      eax, -2
    cmp      eax, 7
    mov      rbp, r13
    ja       L_test_usage_state_usage_in_use
    lea      rcx, [coordinator_execute_dispatch]
    movsxd   rax, dword ptr [rcx + 4*rax]
    add      rax, rcx
    jmp      rax
L_test_result_state_state_updat:
    inc      dword ptr [rsp + 68]
    jmp      L_loop_int_i_0_i_snapshot_count
L_next:
    inc      dword ptr [rsp + 76]
L_loop_int_i_0_i_snapshot_count:
    inc      r15
    mov      rax, qword ptr [rsp + 96]
    movsxd   rax, dword ptr [rax + SNAPSHOT_COUNT]
    add      r12, PROGRAM_BYTES
    cmp      r15, rax
    jge      L_do_fill_bytes_2
    jmp      L_do_app_name
L_next_2:
    mov      edx, 1024
    mov      rcx, qword ptr [rsp + 80]
    lea      r8, [s_update_waiting_s]
L_do_str_fmt_2:
    lea      r9, [rsp + 272]
    call     str_fmt
    mov      rax, qword ptr [rsi + 56]
    test     rax, rax
    mov      rbp, r13
    je       L_do_write_activity_4
    mov      rcx, qword ptr [rsi + 48]
    mov      rdx, rbx
    call     rax
L_do_write_activity_4:
    cmp      dword ptr [rsp + 268], 2
    sete     r9b
    mov      rcx, rsi
    mov      rdx, r14
    mov      r8, qword ptr [rsp + 80]
    call     write_activity
    cmp      dword ptr [rsp + 268], 1
    jne      L_test_usage_state_usage_in_use
L_test_usage_state_usage_in_use_2:
    inc      dword ptr [rsp + 72]
    jmp      L_loop_int_i_0_i_snapshot_count
L_do_fill_bytes_2:
    lea      rcx, [rsp + 108]
    mov      r8d, 160
    xor      edx, edx
    call     fill_bytes
    mov      ebp, dword ptr [rsp + 72]
    test     ebp, ebp
    jle      L_test_coordinator_events_summa
    lea      r8, [s_d_waiting]
    lea      rcx, [rsp + 108]
    mov      edx, 80
    mov      r9d, ebp
    call     str_fmt
L_test_coordinator_events_summa:
    mov      r14d, dword ptr [rsp + 68]
    mov      ecx, dword ptr [rsp + 76]
    mov      eax, dword ptr [rsp + 64]
    jmp      L_do_str_fmt_3
L_test_coordinator_events_summa_2:
    mov      rax, qword ptr [rsi + 80]
    xor      ebp, ebp
    test     rax, rax
    je       L_do_xfree
    mov      rcx, qword ptr [rsi + 48]
    lea      rdx, [s_turn_on_monitoring_for_at_least_one_program]
    mov      r8b, 1
    call     rax
    jmp      L_do_xfree
L_do_fill_bytes_3:
    lea      rcx, [rsp + 108]
    mov      r8d, 160
    xor      edx, edx
    call     fill_bytes
    xor      ecx, ecx
    xor      eax, eax
    xor      ebp, ebp
L_do_str_fmt_3:
    mov      dword ptr [rsp + 48], eax
    lea      rax, [rsp + 108]
    mov      qword ptr [rsp + 40], rax
    mov      dword ptr [rsp + 32], ecx
    lea      r8, [s_finished_d_updated_d_updates_available_s_d_need]
    lea      rcx, [rsp + 2320]
    mov      edx, 1024
    mov      r9d, r14d
    call     str_fmt
    mov      rax, qword ptr [rsi + 80]
    test     rax, rax
    je       L_do_write_activity_5
    mov      rcx, qword ptr [rsi + 48]
    lea      rdx, [rsp + 2320]
    mov      r8b, 1
    call     rax
L_do_write_activity_5:
    lea      rdx, [s_updater]
    lea      r8, [rsp + 2320]
    mov      rcx, rsi
    xor      r9d, r9d
    call     write_activity
L_do_xfree:
    ; Every submitted callback has been joined before its result was reported.
    mov      rcx, qword ptr [rsp + 4376]
    call     xfree
    mov      rcx, rdi
    call     xfree
    mov      rcx, rbx
    call     xfree
    xor      eax, eax
    xchg     dword ptr [rsi + 88], eax
    mov      rax, qword ptr [rsi + 72]
    test     rax, rax
    je       L_return_waiting
    mov      rcx, qword ptr [rsi + 48]
    xor      edx, edx
    call     rax
L_return_waiting:
    mov      rax, qword ptr [rsp + 4368]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebp
    add      rsp, 4392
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
    mov      rcx, qword ptr [rsp + 4368]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
    align 4
coordinator_execute_dispatch LABEL DWORD
    dd       L_loop_int_i_0_i_snapshot_count-coordinator_execute_dispatch
    dd       L_test_usage_state_usage_in_use_2-coordinator_execute_dispatch
    dd       L_test_usage_state_usage_in_use-coordinator_execute_dispatch
    dd       L_test_result_state_state_updat-coordinator_execute_dispatch
    dd       L_test_usage_state_usage_in_use-coordinator_execute_dispatch
    dd       L_test_usage_state_usage_in_use-coordinator_execute_dispatch
    dd       L_test_usage_state_usage_in_use-coordinator_execute_dispatch
    dd       L_test_result_state_state_updat-coordinator_execute_dispatch
coordinator_execute ENDP

; write_activity(Coordinator *coordinator, const wchar_t *application, const wchar_t *message, bool error)
write_activity PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 72
    .endprolog
    mov      ebx, r9d
    mov      r14, r8
    mov      r15, rdx
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 64], rax
    mov      ecx, ACTIVITY_BYTES
    call     xalloc
    mov      rdi, rax
    lea      r12, [rsp + 40]
    mov      rcx, r12
    call     dto_now
    mov      rax, qword ptr [r12 + 16]
    mov      qword ptr [rdi + 16], rax
    movups   xmm0, xmmword ptr [r12]
    movups   xmmword ptr [rdi], xmm0
    lea      rcx, [rdi + 24]
    mov      edx, 64
    mov      r8, r15
    call     str_copy
    lea      rcx, [rdi + 152]
    mov      edx, 1024
    mov      r8, r14
    call     str_copy
    mov      byte ptr [rdi + ACTIVITY_ERROR], bl
    mov      rcx, qword ptr [rsi + 8]
    mov      rdx, rdi
    call     store_log
    mov      rax, qword ptr [rsi + 64]
    test     rax, rax
    je       L_do_xfree
    mov      rcx, qword ptr [rsi + 48]
    mov      rdx, rdi
    call     rax
L_do_xfree:
    mov      rcx, rdi
    call     xfree
    mov      rax, qword ptr [rsp + 64]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 72
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 64]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
write_activity ENDP

; coordinator_run(Coordinator *coordinator, bool install_updates) -> int
coordinator_run PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      ebx, edx
    mov      rdi, rcx
    mov      ecx, SNAPSHOT_BYTES
    call     xalloc
    mov      rsi, rax
    mov      rcx, rdi
    mov      rdx, rax
    call     coordinator_begin
    xor      ebp, ebp
    test     al, al
    je       L_do_xfree
    mov      rcx, rdi
    mov      rdx, rsi
    mov      r8d, ebx
    call     coordinator_execute
    mov      ebp, eax
L_do_xfree:
    mov      rcx, rsi
    call     xfree
    mov      eax, ebp
    add      rsp, 40
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    ret
coordinator_run ENDP

; coordinator_schedule_due(Coordinator *coordinator, wchar_t *error, size_t error_cap) -> ScheduleCheck
coordinator_schedule_due PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 168
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 160], rax
    mov      rsi, qword ptr [rcx]
    xor      eax, eax
    cmp      byte ptr [rsi + 38], 1
    jne      L_branch
    mov      r14, rcx
    mov      ecx, dword ptr [rcx + 88]
    test     ecx, ecx
    jne      L_branch
    mov      rdi, r8
    mov      rbx, rdx
    cmp      byte ptr [rsi + 88], 0
    je       L_do_coordinator_recalculate_schedule
    lea      r15, [rsp + 136]
    mov      rcx, r15
    call     dto_now
    mov      rcx, qword ptr [rsi + 96]
    xor      eax, eax
    cmp      rcx, qword ptr [r15 + 8]
    jg       L_branch
    ; Persist the next due time before running.
    lea      r12, [rsi + 88]
    mov      rax, qword ptr [rsi + 80]
    mov      qword ptr [rsp + 128], rax
    movups   xmm0, xmmword ptr [rsi + 64]
    movaps   xmmword ptr [rsp + 112], xmm0
    mov      rax, qword ptr [r12 + 16]
    mov      qword ptr [rsp + 96], rax
    movups   xmm0, xmmword ptr [r12]
    movaps   xmmword ptr [rsp + 80], xmm0
    mov      rax, qword ptr [rsp + 152]
    mov      qword ptr [rsi + 80], rax
    movups   xmm0, xmmword ptr [rsp + 136]
    movups   xmmword ptr [rsi + 64], xmm0
    lea      rdx, [rsi + 40]
    mov      rax, qword ptr [rsp + 152]
    lea      r8, [rsp + 32]
    mov      qword ptr [r8 + 16], rax
    movups   xmm0, xmmword ptr [rsp + 136]
    movaps   xmmword ptr [r8], xmm0
    lea      r15, [rsp + 56]
    mov      rcx, r15
    call     coordinator_compute_next_run
    mov      rax, qword ptr [r15 + 16]
    mov      qword ptr [r12 + 16], rax
    movups   xmm0, xmmword ptr [r15]
    movups   xmmword ptr [r12], xmm0
    mov      rcx, qword ptr [r14 + 8]
    mov      rdx, rsi
    mov      r8, rbx
    mov      r9, rdi
    call     store_save
    mov      ecx, eax
    mov      eax, 1
    test     cl, cl
    jne      L_branch
    ; Nothing ran. Keep the original due time so the next timer tick retries the save.
    add      rsi, 64
    mov      rax, qword ptr [rsp + 128]
    mov      qword ptr [rsi + 16], rax
    movaps   xmm0, xmmword ptr [rsp + 112]
    movups   xmmword ptr [rsi], xmm0
    mov      rax, qword ptr [rsp + 96]
    mov      qword ptr [r12 + 16], rax
    movaps   xmm0, xmmword ptr [rsp + 80]
    movups   xmmword ptr [r12], xmm0
    mov      eax, 2
    jmp      L_branch
L_do_coordinator_recalculate_schedule:
    mov      rcx, r14
    mov      rdx, rbx
    mov      r8, rdi
    call     coordinator_recalculate_schedule
    xor      al, 1
    movzx    eax, al
    add      eax, eax
L_branch:
    mov      rcx, qword ptr [rsp + 160]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 168
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 160]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
coordinator_schedule_due ENDP

; coordinator_schedule_finished(Coordinator *coordinator, int waiting)
coordinator_schedule_finished PROC FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 2120
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2112], rax
    test     edx, edx
    jle      L_branch
    mov      rsi, rcx
    mov      rdi, qword ptr [rcx]
    cmp      byte ptr [rdi + 38], 1
    jne      L_branch
    ; Try again soon instead of waiting a full interval or a whole day.
    call     time_now
    mov      rdx, 430E23400h
    add      rdx, rax
    lea      rcx, [rsp + 40]
    call     dto_from_ticks
    cmp      byte ptr [rdi + 88], 1
    jne      L_do_store_save
    mov      rax, qword ptr [rsp + 48]
    cmp      rax, qword ptr [rdi + 96]
    jge      L_branch
L_do_store_save:
    lea      rax, [rdi + 88]
    mov      rcx, qword ptr [rsp + 56]
    mov      qword ptr [rax + 16], rcx
    movups   xmm0, xmmword ptr [rsp + 40]
    movups   xmmword ptr [rax], xmm0
    mov      rcx, qword ptr [rsi + 8]
    lea      r8, [rsp + 64]
    mov      r9d, 1024
    mov      rdx, rdi
    call     store_save
L_branch:
    mov      rax, qword ptr [rsp + 2112]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2120
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2112]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
coordinator_schedule_finished ENDP

; coordinator_evaluate_schedule(Coordinator *coordinator)
coordinator_evaluate_schedule PROC FRAME
    push_nv  rsi
    frame_space 2096
    .endprolog
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2088], rax
    lea      rdx, [rsp + 40]
    mov      r8d, 1024
    call     coordinator_schedule_due
    cmp      eax, 1
    jne      L_branch
    mov      rcx, rsi
    mov      dl, 1
    call     coordinator_run
    mov      rcx, rsi
    mov      edx, eax
    call     coordinator_schedule_finished
L_branch:
    mov      rax, qword ptr [rsp + 2088]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2096
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2088]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
coordinator_evaluate_schedule ENDP

END
