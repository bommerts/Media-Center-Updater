; Encrypted settings, atomic writes, recovery and activity history.
; Read settings into defaults, keeping the saved program order. Failed loads pause
; scheduling until an explicit save. Read the activity log from its tail.
include native.inc

EXTERN BCryptHash:PROC
EXTERN CryptProtectData:PROC
EXTERN CryptUnprotectData:PROC
EXTERN app_data_directory:PROC
EXTERN app_name:PROC
EXTERN check_stack_cookie:PROC
EXTERN compare_bytes:PROC
EXTERN decode_utf8_strict:PROC
EXTERN dir_create:PROC
EXTERN dto_format:PROC
EXTERN dto_parse:PROC
EXTERN file_append_rotated:PROC
EXTERN file_read_all:PROC
EXTERN file_write_all:PROC
EXTERN fill_bytes:PROC
EXTERN json_free:PROC
EXTERN json_get:PROC
EXTERN json_int:PROC
EXTERN json_is_true:PROC
EXTERN json_parse_utf8:PROC
EXTERN json_string:PROC
EXTERN json_write_string:PROC
EXTERN path_join:PROC
EXTERN probe_stack:PROC
EXTERN program_defaults:PROC
EXTERN sb_append:PROC
EXTERN sb_appendf:PROC
EXTERN sb_free:PROC
EXTERN sb_init:PROC
EXTERN settings_defaults:PROC
EXTERN settings_program:PROC
EXTERN str_copy:PROC
EXTERN str_fmt:PROC
EXTERN str_has_control:PROC
EXTERN timing_normalize:PROC
EXTERN url_is_http:PROC
EXTERN url_parse:PROC
EXTERN wide_compare:PROC
EXTERN wide_length:PROC
EXTERN wide_ncompare:PROC
EXTERN wide_nlength:PROC
EXTERN wide_to_utf8:PROC
EXTERN win_error_text:PROC
EXTERN xalloc:PROC
EXTERN xfree:PROC
EXTERN xmalloc:PROC
EXTERN xrealloc:PROC
EXTERN __imp_CloseHandle:QWORD
EXTERN __imp_CreateFileW:QWORD
EXTERN __imp_CryptBinaryToStringW:QWORD
EXTERN __imp_CryptStringToBinaryW:QWORD
EXTERN __imp_DeleteCriticalSection:QWORD
EXTERN __imp_DeleteFileW:QWORD
EXTERN __imp_EnterCriticalSection:QWORD
EXTERN __imp_GetFileSizeEx:QWORD
EXTERN __imp_GetLastError:QWORD
EXTERN __imp_InitializeCriticalSection:QWORD
EXTERN __imp_LeaveCriticalSection:QWORD
EXTERN __imp_LocalFree:QWORD
EXTERN __imp_MoveFileExW:QWORD
EXTERN __imp_ReadFile:QWORD
EXTERN __imp_ReplaceFileW:QWORD
EXTERN __imp_SetFilePointerEx:QWORD
EXTERN stack_cookie:QWORD

.const
align 8
s_settings_json LABEL BYTE
    wide     "settings.json"
    dw       0
align 16
s_settings_could_not_be_loaded_the_schedule_is_of LABEL BYTE
    wide     "Settings could not be loaded. The schedule is off. Review Settings and choose Save connections to back up and "
    wide     "replace the original file."
    dw       0
align 16
s_a_saved_api_key_could_not_be_read_review_the_ke LABEL BYTE
    wide     "A saved API key could not be read. Review the keys, choose Save connections, then enable the schedule again."
    dw       0
align 8
s_time LABEL BYTE
    wide     "{"
    dw       quote_ch
    wide     "Time"
    dw       quote_ch
    wide     ":"
    dw       0
align 8
s_application LABEL BYTE
    wide     ","
    dw       quote_ch
    wide     "Application"
    dw       quote_ch
    wide     ":"
    dw       0
align 8
s_message LABEL BYTE
    wide     ","
    dw       quote_ch
    wide     "Message"
    dw       quote_ch
    wide     ":"
    dw       0
align 8
s_iserror_s LABEL BYTE
    wide     ","
    dw       quote_ch
    wide     "IsError"
    dw       quote_ch
    wide     ":%s}"
    dw       cr_ch, lf_ch, 0
align 8
s_activity_jsonl LABEL BYTE
    wide     "activity.jsonl"
    dw       0
align 8
s_activity_previous_jsonl LABEL BYTE
    wide     "activity.previous.jsonl"
    dw       0
align 8
s_time_2 LABEL BYTE
    wide     "Time"
    dw       0
align 8
s_application_2 LABEL BYTE
    wide     "Application"
    dw       0
align 8
s_message_2 LABEL BYTE
    wide     "Message"
    dw       0
align 8
s_iserror LABEL BYTE
    wide     "IsError"
    dw       0
align 8
s_settingsversion LABEL BYTE
    wide     "SettingsVersion"
    dw       0
align 8
s_theme LABEL BYTE
    wide     "Theme"
    dw       0
align 8
s_minimizetotray LABEL BYTE
    wide     "MinimizeToTray"
    dw       0
align 8
s_startminimized LABEL BYTE
    wide     "StartMinimized"
    dw       0
align 8
s_scheduleenabled LABEL BYTE
    wide     "ScheduleEnabled"
    dw       0
align 8
s_schedulemode LABEL BYTE
    wide     "ScheduleMode"
    dw       0
align 8
s_intervalminutes LABEL BYTE
    wide     "IntervalMinutes"
    dw       0
align 8
s_intervalunit LABEL BYTE
    wide     "IntervalUnit"
    dw       0
align 8
s_intervalhours LABEL BYTE
    wide     "IntervalHours"
    dw       0
align 8
s_dailyhour LABEL BYTE
    wide     "DailyHour"
    dw       0
align 8
s_dailyminute LABEL BYTE
    wide     "DailyMinute"
    dw       0
align 8
s_dailydays LABEL BYTE
    wide     "DailyDays"
    dw       0
align 8
s_lastscheduledrun LABEL BYTE
    wide     "LastScheduledRun"
    dw       0
align 8
s_nextrun LABEL BYTE
    wide     "NextRun"
    dw       0
align 8
s_appupdatecheck LABEL BYTE
    wide     "AppUpdateCheck"
    dw       0
align 8
s_appupdateinstall LABEL BYTE
    wide     "AppUpdateInstall"
    dw       0
align 8
s_appupdatemode LABEL BYTE
    wide     "AppUpdateMode"
    dw       0
align 8
s_appupdateintervalminutes LABEL BYTE
    wide     "AppUpdateIntervalMinutes"
    dw       0
align 8
s_appupdateintervalunit LABEL BYTE
    wide     "AppUpdateIntervalUnit"
    dw       0
align 8
s_appupdatehour LABEL BYTE
    wide     "AppUpdateHour"
    dw       0
align 8
s_appupdateminute LABEL BYTE
    wide     "AppUpdateMinute"
    dw       0
align 8
s_appupdatedays LABEL BYTE
    wide     "AppUpdateDays"
    dw       0
align 8
s_lastappupdatecheck LABEL BYTE
    wide     "LastAppUpdateCheck"
    dw       0
align 8
s_programs LABEL BYTE
    wide     "Programs"
    dw       0
align 4
s_id LABEL BYTE
    wide     "Id"
    dw       0
align 8
s_enabled LABEL BYTE
    wide     "Enabled"
    dw       0
align 8
s_autoinstall LABEL BYTE
    wide     "AutoInstall"
    dw       0
align 8
s_serverurl LABEL BYTE
    wide     "ServerUrl"
    dw       0
align 8
s_apikey LABEL BYTE
    wide     "ApiKey"
    dw       0
align 8
s_waitwhileinuse LABEL BYTE
    wide     "WaitWhileInUse"
    dw       0
align 8
s_dark LABEL BYTE
    wide     "Dark"
    dw       0
align 8
s_light LABEL BYTE
    wide     "Light"
    dw       0
align 8
s_system LABEL BYTE
    wide     "System"
    dw       0
align 8
s_dpapi2 LABEL BYTE
    wide     "dpapi2:"
    dw       0
align 8
s_dpapi LABEL BYTE
    wide     "dpapi:"
    dw       0
align 8
s_d_s LABEL BYTE
    wide     "%d:%s"
    dw       0
align 16
s_enter_an_api_key_of_up_to_1024_characters_witho LABEL BYTE
    wide     "Enter an API key of up to 1024 characters without control characters."
    dw       0
align 16
s_use_an_http_or_https_address_for_s_without_cred LABEL BYTE
    wide     "Use an HTTP or HTTPS address for %s without credentials, a query or a fragment."
    dw       0
align 16
s_settingsversion_d_theme LABEL BYTE
    wide     "{"
    dw       lf_ch
    wide     "  "
    dw       quote_ch
    wide     "SettingsVersion"
    dw       quote_ch
    wide     ": %d,"
    dw       lf_ch
    wide     "  "
    dw       quote_ch
    wide     "Theme"
    dw       quote_ch
    wide     ": "
    dw       0
align 16
s_minimizetotray_s_startminimized_s_scheduleenabl LABEL BYTE
    wide     ","
    dw       lf_ch
    wide     "  "
    dw       quote_ch
    wide     "MinimizeToTray"
    dw       quote_ch
    wide     ": %s,"
    dw       lf_ch
    wide     "  "
    dw       quote_ch
    wide     "StartMinimized"
    dw       quote_ch
    wide     ": %s,"
    dw       lf_ch
    wide     "  "
    dw       quote_ch
    wide     "ScheduleEnabled"
    dw       quote_ch
    wide     ": %s,"
    dw       lf_ch
    wide     "  "
    dw       quote_ch
    wide     "ScheduleMode"
    dw       quote_ch
    wide     ": %d,"
    dw       lf_ch
    wide     "  "
    dw       quote_ch
    wide     "IntervalMinutes"
    dw       quote_ch
    wide     ": %d,"
    dw       lf_ch
    wide     "  "
    dw       quote_ch
    wide     "IntervalUnit"
    dw       quote_ch
    wide     ": %d,"
    dw       lf_ch
    wide     "  "
    dw       quote_ch
    wide     "DailyHour"
    dw       quote_ch
    wide     ": %d,"
    dw       lf_ch
    wide     "  "
    dw       quote_ch
    wide     "DailyMinute"
    dw       quote_ch
    wide     ": %d,"
    dw       lf_ch
    wide     "  "
    dw       quote_ch
    wide     "DailyDays"
    dw       quote_ch
    wide     ": %d,"
    dw       lf_ch, 0
align 16
s_appupdatecheck_s_appupdateinstall_s_appupdatemo LABEL BYTE
    wide     "  "
    dw       quote_ch
    wide     "AppUpdateCheck"
    dw       quote_ch
    wide     ": %s,"
    dw       lf_ch
    wide     "  "
    dw       quote_ch
    wide     "AppUpdateInstall"
    dw       quote_ch
    wide     ": %s,"
    dw       lf_ch
    wide     "  "
    dw       quote_ch
    wide     "AppUpdateMode"
    dw       quote_ch
    wide     ": %d,"
    dw       lf_ch
    wide     "  "
    dw       quote_ch
    wide     "AppUpdateIntervalMinutes"
    dw       quote_ch
    wide     ": %d,"
    dw       lf_ch
    wide     "  "
    dw       quote_ch
    wide     "AppUpdateIntervalUnit"
    dw       quote_ch
    wide     ": %d,"
    dw       lf_ch
    wide     "  "
    dw       quote_ch
    wide     "AppUpdateHour"
    dw       quote_ch
    wide     ": %d,"
    dw       lf_ch
    wide     "  "
    dw       quote_ch
    wide     "AppUpdateMinute"
    dw       quote_ch
    wide     ": %d,"
    dw       lf_ch
    wide     "  "
    dw       quote_ch
    wide     "AppUpdateDays"
    dw       quote_ch
    wide     ": %d,"
    dw       lf_ch, 0
align 8
s_programs_2 LABEL BYTE
    wide     "  "
    dw       quote_ch
    wide     "Programs"
    dw       quote_ch
    wide     ": ["
    dw       0
align 4
s_comma LABEL BYTE
    wide     ","
    dw       0
align 4
s_empty LABEL BYTE
    db       2 dup(0)
align 16
s_s_id_d_enabled_s_autoinstall_s_serverurl LABEL BYTE
    wide     "%s"
    dw       lf_ch
    wide     "    {"
    dw       lf_ch
    wide     "      "
    dw       quote_ch
    wide     "Id"
    dw       quote_ch
    wide     ": %d,"
    dw       lf_ch
    wide     "      "
    dw       quote_ch
    wide     "Enabled"
    dw       quote_ch
    wide     ": %s,"
    dw       lf_ch
    wide     "      "
    dw       quote_ch
    wide     "AutoInstall"
    dw       quote_ch
    wide     ": %s,"
    dw       lf_ch
    wide     "      "
    dw       quote_ch
    wide     "ServerUrl"
    dw       quote_ch
    wide     ": "
    dw       0
align 8
s_apikey_2 LABEL BYTE
    wide     ","
    dw       lf_ch
    wide     "      "
    dw       quote_ch
    wide     "ApiKey"
    dw       quote_ch
    wide     ": "
    dw       quote_ch, 0
align 16
s_waitwhileinuse_s LABEL BYTE
    dw       quote_ch
    wide     ","
    dw       lf_ch
    wide     "      "
    dw       quote_ch
    wide     "WaitWhileInUse"
    dw       quote_ch
    wide     ": %s"
    dw       lf_ch
    wide     "    }"
    dw       0
align 8
s_punctuation LABEL BYTE
    dw       lf_ch
    wide     "  ]"
    dw       lf_ch
    wide     "}"
    dw       0
align 16
s_windows_could_not_encrypt_an_api_key LABEL BYTE
    wide     "Windows could not encrypt an API key."
    dw       0
align 8
s_s_tmp LABEL BYTE
    wide     "%s.tmp"
    dw       0
align 8
s_settings_previous_json LABEL BYTE
    wide     "settings.previous.json"
    dw       0
align 16
s_the_settings_file_could_not_be_written_s LABEL BYTE
    wide     "The settings file could not be written. %s"
    dw       0
align 8
s_s LABEL BYTE
    wide     "  "
    dw       quote_ch
    wide     "%s"
    dw       quote_ch
    wide     ": "
    dw       0
align 8
s_null LABEL BYTE
    wide     "null"
    dw       0
align 4
s_punctuation_2 LABEL BYTE
    wide     ","
    dw       lf_ch, 0
align 8
s_true LABEL BYTE
    wide     "true"
    dw       0
align 8
s_false LABEL BYTE
    wide     "false"
    dw       0

.code

; store_init(SettingsStore *store, const wchar_t *data_directory)
store_init PROC FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    mov      rdi, rdx
    mov      rsi, rcx
    mov      r8d, STORE_BYTES
    xor      edx, edx
    call     fill_bytes
    mov      edx, 1024
    mov      rcx, rsi
    test     rdi, rdi
    je       L_do_app_data_directory
    mov      r8, rdi
    call     str_copy
    jmp      L_do_dir_create
L_do_app_data_directory:
    call     app_data_directory
L_do_dir_create:
    mov      rcx, rsi
    call     dir_create
    add      rsi, STORE_LOCK
    mov      rcx, rsi
    add      rsp, 40
    pop      rdi
    pop      rsi
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_InitializeCriticalSection]
store_init ENDP

; store_destroy(SettingsStore *store)
store_destroy PROC
    add      rcx, STORE_LOCK
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_DeleteCriticalSection]
store_destroy ENDP

; store_load(SettingsStore *store, AppSettings *settings)
store_load PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 2120
    .endprolog
    mov      rdi, rdx
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2112], rax
    mov      word ptr [rcx + STORE_WARNING], 0
    mov      qword ptr [rcx + STORE_SAVED_SIZE], 0
    mov      rcx, rdx
    call     settings_defaults
    lea      r9, [s_settings_json]
    lea      rbx, [rsp + 64]
    mov      edx, 1024
    mov      rcx, rbx
    mov      r8, rsi
    call     path_join
    lea      r8, [rsp + 56]
    lea      r9, [rsp + 48]
    mov      edx, 16777216
    mov      rcx, rbx
    call     file_read_all
    cmp      eax, 1
    je       L_branch
    test     eax, eax
    jne      L_next
    mov      rdx, qword ptr [rsp + 48]
    mov      rcx, qword ptr [rsp + 56]
    call     json_parse_utf8
    mov      rbx, rax
    jmp      L_do_xfree
L_next:
    xor      ebx, ebx
L_do_xfree:
    mov      rcx, qword ptr [rsp + 56]
    call     xfree
    mov      byte ptr [rsp + 47], 0
    test     rbx, rbx
    je       L_do_json_free
    mov      rcx, qword ptr [rbx]
    lea      r8, [rsp + 47]
    mov      rdx, rdi
    call     parse_settings
    mov      ebp, eax
    mov      rcx, rbx
    call     json_free
    test     bpl, bpl
    je       L_do_settings_defaults
    cmp      byte ptr [rsp + 47], 1
    jne      L_branch
    mov      byte ptr [rdi + 38], 0
    lea      r8, [s_a_saved_api_key_could_not_be_read_review_the_ke]
    jmp      L_do_str_copy
L_do_json_free:
    xor      ecx, ecx
    call     json_free
L_do_settings_defaults:
    ; Keep the original file for diagnosis; never silently resume an unknown schedule.
    mov      rcx, rdi
    call     settings_defaults
    lea      r8, [s_settings_could_not_be_loaded_the_schedule_is_of]
L_do_str_copy:
    add      rsi, STORE_WARNING
    mov      edx, 256
    mov      rcx, rsi
    call     str_copy
L_branch:
    mov      rax, qword ptr [rsp + 2112]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2120
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2112]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
store_load ENDP

; parse_settings(const JsonValue *root, AppSettings *settings, bool *key_failed) -> bool
parse_settings PROC PRIVATE FRAME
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
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 80], rax
    test     rcx, rcx
    je       L_next_2
    mov      r15, rcx
    xor      eax, eax
    cmp      dword ptr [rcx], 6
    jne      L_branch
    mov      rdi, r8
    mov      rsi, rdx
    lea      r14, [rsp + 79]
    mov      byte ptr [r14], 0
    lea      r12, [rsp + 72]
    mov      dword ptr [r12], eax
    mov      dword ptr [rsp + 68], 1
    mov      dword ptr [rsp + 64], eax
    mov      dword ptr [rsp + 60], eax
    mov      dword ptr [rsp + 56], 2
    lea      rdx, [s_settingsversion]
    mov      rcx, r15
    mov      r8, rsi
    mov      r9, r14
    call     read_int
    lea      r13, [rsi + 4]
    mov      qword ptr [rsp + 32], r14
    lea      rdx, [s_theme]
    mov      r9d, 16
    mov      rcx, r15
    mov      r8, r13
    call     read_string
    lea      r8, [rsi + 36]
    lea      rdx, [s_minimizetotray]
    mov      rcx, r15
    mov      r9, r14
    call     read_bool
    lea      r8, [rsi + 37]
    lea      rdx, [s_startminimized]
    mov      rcx, r15
    mov      r9, r14
    call     read_bool
    lea      r8, [rsi + 38]
    lea      rdx, [s_scheduleenabled]
    mov      rcx, r15
    mov      r9, r14
    call     read_bool
    lea      rdx, [s_schedulemode]
    mov      rcx, r15
    mov      r8, r12
    mov      r9, r14
    call     read_int
    ; Earlier versions saved the interval as whole hours, from 1 to 168.
    lea      rdx, [s_intervalminutes]
    mov      rcx, r15
    call     json_get
    test     rax, rax
    je       L_do_json_get
    lea      r8, [rsi + 44]
    lea      rdx, [s_intervalminutes]
    lea      r14, [rsp + 79]
    mov      rcx, r15
    mov      r9, r14
    call     read_int
    lea      rdx, [s_intervalunit]
    lea      r8, [rsp + 68]
    mov      rcx, r15
    mov      r9, r14
    call     read_int
    jmp      L_do_read_int
L_do_json_get:
    lea      rdx, [s_intervalhours]
    mov      rcx, r15
    call     json_get
    test     rax, rax
    je       L_do_read_int
    lea      rdx, [s_intervalhours]
    lea      r14, [rsp + 64]
    lea      r9, [rsp + 79]
    mov      rcx, r15
    mov      r8, r14
    call     read_int
    mov      eax, dword ptr [r14]
    cmp      eax, 2
    mov      ecx, 1
    cmovge   ecx, eax
    mov      eax, 168
    cmp      ecx, eax
    cmovge   ecx, eax
    imul     eax, ecx, 60
    mov      dword ptr [rsi + 44], eax
L_do_read_int:
    lea      r8, [rsi + 52]
    lea      rdx, [s_dailyhour]
    lea      r14, [rsp + 79]
    mov      rcx, r15
    mov      r9, r14
    call     read_int
    lea      r8, [rsi + 56]
    lea      rdx, [s_dailyminute]
    mov      rcx, r15
    mov      r9, r14
    call     read_int
    lea      r8, [rsi + 60]
    lea      rdx, [s_dailydays]
    mov      rcx, r15
    mov      r9, r14
    call     read_int
    lea      r8, [rsi + 64]
    lea      rdx, [s_lastscheduledrun]
    mov      rcx, r15
    mov      r9, r14
    call     read_time
    lea      r8, [rsi + 88]
    lea      rdx, [s_nextrun]
    mov      rcx, r15
    mov      r9, r14
    call     read_time
    lea      r8, [rsi + 112]
    lea      rdx, [s_appupdatecheck]
    mov      rcx, r15
    mov      r9, r14
    call     read_bool
    lea      r8, [rsi + 113]
    lea      rdx, [s_appupdateinstall]
    mov      rcx, r15
    mov      r9, r14
    call     read_bool
    ; Versions before 0.4.3 always checked once a day, which is still the default.
    lea      rdx, [s_appupdatemode]
    lea      r8, [rsp + 60]
    mov      rcx, r15
    mov      r9, r14
    call     read_int
    lea      r8, [rsi + 120]
    lea      rdx, [s_appupdateintervalminutes]
    mov      rcx, r15
    mov      r9, r14
    call     read_int
    lea      rdx, [s_appupdateintervalunit]
    lea      r8, [rsp + 56]
    mov      rcx, r15
    mov      r9, r14
    call     read_int
    lea      r8, [rsi + 128]
    lea      rdx, [s_appupdatehour]
    mov      rcx, r15
    mov      r9, r14
    call     read_int
    lea      r8, [rsi + 132]
    lea      rdx, [s_appupdateminute]
    mov      rcx, r15
    mov      r9, r14
    call     read_int
    lea      r8, [rsi + 136]
    lea      rdx, [s_appupdatedays]
    mov      rcx, r15
    mov      r9, r14
    call     read_int
    lea      r8, [rsi + 144]
    lea      rdx, [s_lastappupdatecheck]
    mov      rcx, r15
    mov      r9, r14
    call     read_time
    ; Keep the saved order, drop unknown or repeated apps, then add any that are missing.
    lea      rdx, [s_programs]
    mov      rcx, r15
    call     json_get
    test     rax, rax
    je       L_test_bad
    mov      ecx, dword ptr [rax]
    cmp      ecx, 5
    je       L_set_settings_program_count
    test     ecx, ecx
    jne      L_next_2
L_set_settings_program_count:
    mov      dword ptr [rsi + SETTINGS_COUNT], 0
    mov      r15, qword ptr [rax + 24]
    test     r15, r15
    je       L_test_settings_program_setting
    lea      r12, [rsi + 168]
    lea      rbx, [s_id]
    lea      r13, [rsp + 52]
L_test_item_kind_json_null:
    mov      eax, dword ptr [r15]
    test     eax, eax
    je       L_loop_const_jsonvalue_item_pro
    cmp      eax, 6
    jne      L_next_2
    mov      dword ptr [rsp + 52], 0
    mov      rcx, r15
    mov      rdx, rbx
    mov      r8, r13
    mov      r9, r14
    call     read_int
    mov      edx, dword ptr [rsp + 52]
    cmp      edx, 4
    ja       L_loop_const_jsonvalue_item_pro
    mov      rcx, rsi
    call     settings_program
    test     rax, rax
    jne      L_loop_const_jsonvalue_item_pro
    ; The default records have already been cleared. Reuse the next slot directly.
    movsxd   rax, dword ptr [rsi + SETTINGS_COUNT]
    lea      ecx, [rax + 1]
    mov      dword ptr [rsi + SETTINGS_COUNT], ecx
    imul     rbx, rax, PROGRAM_BYTES
    mov      eax, dword ptr [rsp + 52]
    lea      rbp, [r12 + rbx]
    add      rbp, 5
    mov      dword ptr [rbp - 5], eax
    mov      byte ptr [rbp + 6369], 1
    lea      r8, [r12 + rbx + 4]
    mov      dword ptr [r8], 257
    mov      word ptr [r8 + 4170], 0
    lea      r13, [r12 + rbx + 6]
    mov      rcx, r15
    lea      rdx, [s_enabled]
    mov      r9, r14
    call     read_bool
    mov      rcx, r15
    lea      rdx, [s_autoinstall]
    mov      r8, rbp
    mov      r9, r14
    call     read_bool
    mov      qword ptr [rsp + 32], r14
    mov      r9d, URL_CHARS
    mov      rcx, r15
    lea      rdx, [s_serverurl]
    mov      r8, r13
    call     read_string
    mov      rcx, r15
    lea      rdx, [s_apikey]
    call     json_get
    test     rax, rax
    je       L_do_read_bool
    mov      edx, dword ptr [rax]
    test     edx, edx
    je       L_do_read_bool
    mov      rcx, r14
    cmp      edx, 4
    jne      L_next
    mov      rcx, qword ptr [rax + 16]
    cmp      word ptr [rcx], 0
    je       L_do_read_bool
    lea      rdx, [r12 + rbx]
    call     unprotect_key
    mov      rcx, rdi
    test     al, al
    jne      L_do_read_bool
L_next:
    mov      byte ptr [rcx], 1
L_do_read_bool:
    lea      r8, [r12 + rbx]
    add      r8, PROGRAM_WAIT
    mov      rcx, r15
    lea      rdx, [s_waitwhileinuse]
    mov      r9, r14
    call     read_bool
    lea      rbx, [s_id]
    lea      r13, [rsp + 52]
L_loop_const_jsonvalue_item_pro:
    mov      r15, qword ptr [r15 + 32]
    test     r15, r15
    jne      L_test_item_kind_json_null
L_test_settings_program_setting:
    lea      rdi, [rsi + 168]
    xor      ebx, ebx
    lea      r13, [rsi + 4]
L_do_settings_program:
    mov      rcx, rsi
    mov      edx, ebx
    call     settings_program
    test     rax, rax
    jne      L_loop_int_id_0_id_app_count_id
    movsxd   rax, dword ptr [rsi + SETTINGS_COUNT]
    lea      ecx, [rax + 1]
    mov      dword ptr [rsi + SETTINGS_COUNT], ecx
    imul     rcx, rax, PROGRAM_BYTES
    add      rcx, rdi
    mov      edx, ebx
    call     program_defaults
L_loop_int_id_0_id_app_count_id:
    inc      ebx
    cmp      ebx, 5
    jne      L_do_settings_program
L_test_bad:
    cmp      byte ptr [rsp + 79], 0
    je       L_set_schedule_mode
L_next_2:
    xor      eax, eax
L_branch:
    mov      rcx, qword ptr [rsp + 80]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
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
L_set_schedule_mode:
    lea      rcx, [rsi + 40]
    mov      ebx, 1
    xor      eax, eax
    cmp      dword ptr [rsp + 72], ebx
    lea      rdi, [rsi + 116]
    sete     al
    mov      dword ptr [rsi + 40], eax
    mov      eax, dword ptr [rsp + 68]
    cmp      eax, 3
    cmovae   eax, ebx
    mov      dword ptr [rsi + 48], eax
    call     timing_normalize
    xor      eax, eax
    cmp      dword ptr [rsp + 60], 1
    sete     al
    mov      dword ptr [rsi + 116], eax
    mov      eax, dword ptr [rsp + 56]
    cmp      eax, 3
    cmovb    ebx, eax
    mov      dword ptr [rsi + 124], ebx
    mov      rcx, rdi
    call     timing_normalize
    lea      rdx, [s_dark]
    mov      rcx, r13
    call     wide_compare
    test     eax, eax
    je       L_test_settings_settings_versio
    lea      rdx, [s_light]
    mov      rcx, r13
    call     wide_compare
    test     eax, eax
    je       L_test_settings_settings_versio
    lea      rdx, [s_system]
    mov      rcx, r13
    call     wide_compare
    test     eax, eax
    je       L_test_settings_settings_versio
    lea      r8, [s_dark]
    mov      edx, 16
    mov      rcx, r13
    call     str_copy
L_test_settings_settings_versio:
    ; Version 0.3.0 saved "wait while in use" as off. It is now on by default so updates never interrupt an app.
    cmp      dword ptr [rsi], 0
    jg       L_set_settings_settings_version
    movsxd   rax, dword ptr [rsi + SETTINGS_COUNT]
    test     rax, rax
    jle      L_set_settings_settings_version
    imul     rax, rax, PROGRAM_BYTES
    xor      ecx, ecx
L_loop_int_i_0_i_settings_progr:
    mov      byte ptr [rsi + rcx + 6542], 1
    add      rcx, PROGRAM_BYTES
    cmp      rax, rcx
    jne      L_loop_int_i_0_i_settings_progr
L_set_settings_settings_version:
    mov      dword ptr [rsi], 1
    mov      al, 1
    jmp      L_branch
L_cookie_error:
    mov      rcx, qword ptr [rsp + 80]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
parse_settings ENDP

; settings_hash(data, byte_count, digest) -> NTSTATUS
settings_hash PROC PRIVATE FRAME
    frame_space 56
    .endprolog
    mov      dword ptr [rsp + 48], 32
    mov      qword ptr [rsp + 40], r8
    mov      dword ptr [rsp + 32], edx
    mov      r9, rcx
    xor      r8d, r8d
    xor      edx, edx
    mov      ecx, 41h                     ; BCRYPT_SHA256_ALG_HANDLE
    call     BCryptHash
    add      rsp, 56
    ret
settings_hash ENDP

; Called under the store lock, after the atomic replacement succeeds. Keep
; no second plaintext copy of the keys. A zero size disables the shortcut.
remember_save PROC PRIVATE FRAME
    push_nv  rbx
    push_nv  rsi
    push_nv  rdi
    frame_space 32
    .endprolog
    mov      rbx, rcx
    mov      rsi, r8
    mov      rdi, r9
    mov      qword ptr [rbx + STORE_SAVED_SIZE], 0
    cmp      rdi, 16777216                ; same bound as store_load
    ja       finished
    mov      rcx, rdx
    mov      edx, SETTINGS_BYTES
    lea      r8, [rbx + STORE_INPUT_HASH]
    call     settings_hash
    test     eax, eax
    js       finished
    mov      rcx, rsi
    mov      rdx, rdi
    lea      r8, [rbx + STORE_FILE_HASH]
    call     settings_hash
    test     eax, eax
    js       finished
    mov      qword ptr [rbx + STORE_SAVED_SIZE], rdi
finished:
    add      rsp, 32
    pop      rdi
    pop      rsi
    pop      rbx
    ret
remember_save ENDP

; Automatic UI saves may reuse a successful write only if both the settings
; and the encrypted JSON still match. Any uncertainty takes the normal save
; path. Explicit saves, recovery and scheduled writes always use that path.
store_save_if_changed PROC FRAME
    push_nv  r12
    push_nv  rdi
    push_nv  rsi
    push_nv  rbp
    push_nv  rbx
    frame_space 2144
    .endprolog
    mov      rbx, rcx
    mov      rsi, rdx
    mov      rdi, r8
    mov      rbp, r9
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2128], rax
    xor      r12d, r12d
    lea      rcx, [rbx + STORE_LOCK]
    call     qword ptr [__imp_EnterCriticalSection]
    cmp      word ptr [rbx + STORE_WARNING], 0
    jne      unlock
    cmp      qword ptr [rbx + STORE_SAVED_SIZE], 0
    je       unlock
    mov      rcx, rsi
    mov      edx, SETTINGS_BYTES
    lea      r8, [rsp + 48]
    call     settings_hash
    test     eax, eax
    js       unlock
    lea      rcx, [rsp + 48]
    lea      rdx, [rbx + STORE_INPUT_HASH]
    mov      r8d, 32
    call     compare_bytes
    test     eax, eax
    jne      unlock
    lea      rcx, [rsp + 80]
    mov      edx, 1024
    mov      r8, rbx
    lea      r9, [s_settings_json]
    call     path_join
    lea      rcx, [rsp + 80]
    mov      rdx, qword ptr [rbx + STORE_SAVED_SIZE]
    lea      r8, [rsp + 32]
    lea      r9, [rsp + 40]
    call     file_read_all
    test     eax, eax
    jne      free_json
    mov      rdx, qword ptr [rsp + 40]
    cmp      rdx, qword ptr [rbx + STORE_SAVED_SIZE]
    jne      free_json
    mov      rcx, qword ptr [rsp + 32]
    lea      r8, [rsp + 48]
    call     settings_hash
    test     eax, eax
    js       free_json
    lea      rcx, [rsp + 48]
    lea      rdx, [rbx + STORE_FILE_HASH]
    mov      r8d, 32
    call     compare_bytes
    test     eax, eax
    sete     r12b
free_json:
    mov      rcx, qword ptr [rsp + 32]
    call     xfree
unlock:
    lea      rcx, [rbx + STORE_LOCK]
    call     qword ptr [__imp_LeaveCriticalSection]
    test     r12b, r12b
    jne      saved
    mov      rcx, rbx
    mov      rdx, rsi
    mov      r8, rdi
    mov      r9, rbp
    call     store_save
    mov      r12b, al
saved:
    mov      rcx, qword ptr [rsp + 2128]
    xor      rcx, rsp
    call     check_stack_cookie
    mov      eax, r12d
    add      rsp, 2144
    pop      rbx
    pop      rbp
    pop      rsi
    pop      rdi
    pop      r12
    ret
store_save_if_changed ENDP

; store_save(SettingsStore *store, const AppSettings *settings, wchar_t *error, size_t error_cap) -> bool
store_save PROC FRAME
    frame_space 40
    .endprolog
    mov      rax, r8
    mov      qword ptr [rsp + 32], r9
    xor      r8d, r8d
    mov      r9, rax
    call     save_settings_file
    nop
    add      rsp, 40
    ret
store_save ENDP

; save_settings_file(SettingsStore *store, const AppSettings *settings, bool reviewed, wchar_t *error, size_t error_cap) ->
; bool
save_settings_file PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 17832
    .endprolog
    mov      r13, r9
    mov      rbp, rcx
    mov      r14, qword ptr [rsp + 17936]
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 17824], rax
    lea      rbx, [rcx + STORE_WARNING]
    movzx    ecx, word ptr [rcx + STORE_WARNING]
    test     cx, cx
    sete     al
    or       al, r8b
    cmp      al, 1
    jne      L_branch
    mov      r15, rdx
    mov      word ptr [rsp + 102], cx
    cmp      dword ptr [rdx + SETTINGS_COUNT], 0
    jle      L_do_sb_init
    lea      r12, [r15 + 4342]
    xor      edi, edi
    lea      rsi, [rsp + 4260]
L_do_wide_nlength:
    mov      edx, KEY_CHARS
    mov      rcx, r12
    call     wide_nlength
    cmp      rax, 1024
    ja       L_next_3
    mov      rcx, r12
    call     str_has_control
    test     al, al
    jne      L_next_3
    mov      eax, dword ptr [r12 - PROGRAM_KEY]
    and      eax, -2
    cmp      eax, 2
    jne      L_loop_int_i_0_i_settings_progr
    cmp      word ptr [r12 - 4168], 0
    je       L_loop_int_i_0_i_settings_progr
    lea      rcx, [r12 - 4168]
    mov      rdx, rsi
    call     url_parse
    test     al, al
    je       L_do_app_name
    mov      rcx, rsi
    call     url_is_http
    test     al, al
    je       L_do_app_name
    cmp      word ptr [rsp + 4292], 0
    jne      L_do_app_name
    cmp      word ptr [rsp + 9488], 0
    jne      L_do_app_name
    cmp      word ptr [rsp + 13656], 0
    jne      L_do_app_name
L_loop_int_i_0_i_settings_progr:
    inc      rdi
    movsxd   rax, dword ptr [r15 + SETTINGS_COUNT]
    add      r12, PROGRAM_BYTES
    cmp      rdi, rax
    jl       L_do_wide_nlength
L_do_sb_init:
    mov      qword ptr [rsp + 104], rbx
    lea      r12, [rsp + 136]
    mov      rcx, r12
    call     sb_init
    lea      rdx, [s_settingsversion_d_theme]
    mov      rcx, r12
    mov      r8d, 1
    call     sb_appendf
    lea      rdx, [r15 + 4]
    mov      rcx, r12
    call     json_write_string
    mov      eax, dword ptr [r15 + 60]
    mov      ecx, dword ptr [r15 + 56]
    mov      edx, dword ptr [r15 + 52]
    mov      r10d, dword ptr [r15 + 48]
    lea      r14, [s_true]
    cmp      byte ptr [r15 + 38], 0
    lea      rbx, [s_false]
    mov      r11, rbx
    cmovne   r11, r14
    mov      esi, dword ptr [r15 + 40]
    cmp      byte ptr [r15 + 37], 0
    mov      r9, rbx
    cmovne   r9, r14
    cmp      byte ptr [r15 + 36], 0
    mov      edi, dword ptr [r15 + 44]
    mov      r8, rbx
    cmovne   r8, r14
    mov      dword ptr [rsp + 80], eax
    mov      dword ptr [rsp + 72], ecx
    mov      dword ptr [rsp + 64], edx
    mov      dword ptr [rsp + 56], r10d
    mov      dword ptr [rsp + 48], edi
    mov      dword ptr [rsp + 40], esi
    mov      qword ptr [rsp + 32], r11
    lea      rdx, [s_minimizetotray_s_startminimized_s_scheduleenabl]
    mov      rcx, r12
    call     sb_appendf
    lea      r8, [r15 + 64]
    lea      rdx, [s_lastscheduledrun]
    mov      rcx, r12
    call     write_time
    lea      r8, [r15 + 88]
    lea      rdx, [s_nextrun]
    mov      rcx, r12
    call     write_time
    mov      eax, dword ptr [r15 + 136]
    mov      ecx, dword ptr [r15 + 132]
    mov      edx, dword ptr [r15 + 128]
    mov      r10d, dword ptr [r15 + 124]
    mov      r11d, dword ptr [r15 + 116]
    cmp      byte ptr [r15 + 113], 0
    mov      r9, rbx
    cmovne   r9, r14
    cmp      byte ptr [r15 + 112], 0
    mov      esi, dword ptr [r15 + 120]
    mov      r8, rbx
    cmovne   r8, r14
    mov      dword ptr [rsp + 72], eax
    mov      dword ptr [rsp + 64], ecx
    mov      dword ptr [rsp + 56], edx
    mov      dword ptr [rsp + 48], r10d
    mov      dword ptr [rsp + 40], esi
    mov      dword ptr [rsp + 32], r11d
    lea      rdx, [s_appupdatecheck_s_appupdateinstall_s_appupdatemo]
    mov      rcx, r12
    call     sb_appendf
    lea      r8, [r15 + 144]
    lea      rdx, [s_lastappupdatecheck]
    mov      rcx, r12
    call     write_time
    lea      rdx, [s_programs_2]
    mov      rcx, r12
    call     sb_append
    cmp      dword ptr [r15 + SETTINGS_COUNT], 0
    jle      L_do_sb_append_2
    mov      qword ptr [rsp + 112], rbp
    mov      qword ptr [rsp + 120], r13
    lea      r12, [r15 + 168]
    lea      r13, [r15 + 174]
    mov      edi, 1
    lea      rsi, [rsp + 136]
    mov      ebp, PROGRAM_BYTES
L_next:
    cmp      byte ptr [r12 + 5], 0
    mov      rax, rbx
    lea      rdx, [s_true]
    cmovne   rax, rdx
    cmp      byte ptr [r12 + 4], 0
    mov      rcx, rbx
    cmovne   rcx, rdx
    mov      r9d, dword ptr [r12]
    cmp      rdi, 1
    lea      r8, [s_comma]
    lea      rdx, [s_empty]
    cmove    r8, rdx
    mov      qword ptr [rsp + 40], rax
    mov      qword ptr [rsp + 32], rcx
    mov      rcx, rsi
    lea      rdx, [s_s_id_d_enabled_s_autoinstall_s_serverurl]
    call     sb_appendf
    mov      rcx, rsi
    mov      rdx, r13
    call     json_write_string
    mov      rcx, rsi
    lea      rdx, [s_apikey_2]
    call     sb_append
    cmp      word ptr [r12 + PROGRAM_KEY], 0
    je       L_next_2
    mov      rcx, r12
    mov      rdx, rsi
    call     protect_key
    mov      r14d, eax
    jmp      L_do_sb_appendf
L_next_2:
    mov      r14b, 1
L_do_sb_appendf:
    cmp      byte ptr [r12 + PROGRAM_WAIT], 0
    mov      r8, rbx
    lea      rax, [s_true]
    cmovne   r8, rax
    mov      rcx, rsi
    lea      rdx, [s_waitwhileinuse_s]
    call     sb_appendf
    test     r14b, r14b
    je       L_do_sb_append
    movsxd   rax, dword ptr [r15 + SETTINGS_COUNT]
    add      r12, rbp
    add      r13, rbp
    cmp      rdi, rax
    lea      rdi, [rdi + 1]
    jl       L_next
L_do_sb_append:
    lea      rdx, [s_punctuation]
    lea      rcx, [rsp + 136]
    call     sb_append
    test     r14b, r14b
    mov      r14, qword ptr [rsp + 17936]
    mov      r13, qword ptr [rsp + 120]
    mov      rbp, qword ptr [rsp + 112]
    jne      L_do_wide_to_utf8
    lea      r8, [s_windows_could_not_encrypt_an_api_key]
    mov      rcx, r13
    mov      rdx, r14
    call     str_copy
    xor      esi, esi
    jmp      L_do_fill_bytes
L_branch:
    mov      rcx, r13
    mov      rdx, r14
    mov      r8, rbx
    jmp      L_do_str_copy
L_next_3:
    lea      r8, [s_enter_an_api_key_of_up_to_1024_characters_witho]
    mov      rcx, r13
    mov      rdx, r14
L_do_str_copy:
    call     str_copy
L_branch_2:
    xor      esi, esi
    jmp      L_branch_3
L_do_sb_append_2:
    lea      rdx, [s_punctuation]
    lea      rcx, [rsp + 136]
    call     sb_append
    mov      r14, qword ptr [rsp + 17936]
L_do_wide_to_utf8:
    mov      qword ptr [rsp + 112], r15    ; validated settings for this write
    mov      rcx, qword ptr [rsp + 136]
    lea      rsi, [rsp + 128]
    mov      rdx, rsi
    call     wide_to_utf8
    mov      r15, rax
    lea      r9, [s_settings_json]
    lea      rdi, [rsp + 4260]
    mov      edx, 1024
    mov      rcx, rdi
    mov      r8, rbp
    call     path_join
    lea      r8, [s_s_tmp]
    lea      rbx, [rsp + 2212]
    mov      edx, 1024
    mov      rcx, rbx
    mov      r9, rdi
    call     str_fmt
    lea      r12, [rbp + STORE_LOCK]
    mov      rcx, r12
    call     qword ptr [__imp_EnterCriticalSection]
    mov      r8, qword ptr [rsi]
    mov      rcx, rbx
    mov      rdx, r15
    call     file_write_all
    cmp      word ptr [rsp + 102], 0
    je       L_do_MoveFileExW
    test     al, al
    je       L_do_MoveFileExW
    lea      r9, [s_settings_previous_json]
    lea      rsi, [rsp + 164]
    mov      edx, 1024
    mov      rcx, rsi
    mov      r8, rbp
    call     path_join
    xorps    xmm0, xmm0
    movups   xmmword ptr [rsp + 32], xmm0
    lea      rcx, [rsp + 4260]
    lea      rdx, [rsp + 2212]
    mov      r8, rsi
    xor      r9d, r9d
    call     qword ptr [__imp_ReplaceFileW]
    test     eax, eax
    je       L_do_GetLastError
    mov      rax, qword ptr [rsp + 104]
    mov      word ptr [rax], 0
    call     qword ptr [__imp_GetLastError]
    jmp      L_do_LeaveCriticalSection
L_do_MoveFileExW:
    test     al, al
    je       L_do_GetLastError
    lea      rcx, [rsp + 2212]
    lea      rdx, [rsp + 4260]
    mov      r8d, 1
    call     qword ptr [__imp_MoveFileExW]
    mov      esi, eax
    call     qword ptr [__imp_GetLastError]
    test     esi, esi
    je       L_do_DeleteFileW
L_do_LeaveCriticalSection:
    mov      rcx, rbp
    mov      rdx, qword ptr [rsp + 112]
    mov      r8, r15
    mov      r9, qword ptr [rsp + 128]
    call     remember_save
    mov      rcx, r12
    call     qword ptr [__imp_LeaveCriticalSection]
    mov      rcx, r15
    call     xfree
    mov      sil, 1
    jmp      L_do_fill_bytes
L_do_GetLastError:
    call     qword ptr [__imp_GetLastError]
L_do_DeleteFileW:
    mov      edi, eax
    lea      rcx, [rsp + 2212]
    call     qword ptr [__imp_DeleteFileW]
    mov      rcx, r12
    call     qword ptr [__imp_LeaveCriticalSection]
    mov      rcx, r15
    call     xfree
    xor      esi, esi
    lea      rbx, [rsp + 164]
    mov      r8d, 600
    mov      rcx, rbx
    xor      edx, edx
    call     fill_bytes
    mov      r8d, 300
    mov      ecx, edi
    mov      rdx, rbx
    call     win_error_text
    lea      r8, [s_the_settings_file_could_not_be_written_s]
    mov      rcx, r13
    mov      rdx, r14
    mov      r9, rbx
    call     str_fmt
L_do_fill_bytes:
    lea      rdi, [rsp + 136]
    mov      rcx, qword ptr [rdi]
    mov      r8, qword ptr [rdi + 8]
    add      r8, r8
    xor      edx, edx
    call     fill_bytes
    mov      rcx, rdi
    call     sb_free
L_branch_3:
    mov      rax, qword ptr [rsp + 17824]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, esi
    add      rsp, 17832
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_do_app_name:
    mov      ecx, dword ptr [r12 - PROGRAM_KEY]
    call     app_name
    lea      r8, [s_use_an_http_or_https_address_for_s_without_cred]
    mov      rcx, r13
    mov      rdx, r14
    mov      r9, rax
    call     str_fmt
    jmp      L_branch_2
L_cookie_error:
    mov      rcx, qword ptr [rsp + 17824]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
save_settings_file ENDP

; store_save_reviewed(SettingsStore *store, const AppSettings *settings, wchar_t *error, size_t error_cap) ->
; bool
store_save_reviewed PROC FRAME
    frame_space 40
    .endprolog
    mov      rax, r8
    mov      qword ptr [rsp + 32], r9
    mov      r8b, 1
    mov      r9, rax
    call     save_settings_file
    nop
    add      rsp, 40
    ret
store_save_reviewed ENDP

; store_log(SettingsStore *store, const ActivityEntry *entry) -> bool
store_log PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 4304
    .endprolog
    mov      rbx, rdx
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 4296], rax
    lea      rdi, [rsp + 48]
    mov      rcx, rdi
    call     sb_init
    lea      r14, [rsp + 72]
    mov      r8d, 64
    mov      rcx, rbx
    mov      rdx, r14
    call     dto_format
    lea      rdx, [s_time]
    mov      rcx, rdi
    call     sb_append
    mov      rcx, rdi
    mov      rdx, r14
    call     json_write_string
    lea      rdx, [s_application]
    mov      rcx, rdi
    call     sb_append
    lea      rdx, [rbx + 24]
    mov      rcx, rdi
    call     json_write_string
    lea      rdx, [s_message]
    mov      rcx, rdi
    call     sb_append
    lea      rdx, [rbx + 152]
    mov      rcx, rdi
    call     json_write_string
    lea      rax, [s_true]
    lea      r8, [s_false]
    cmp      byte ptr [rbx + ACTIVITY_ERROR], 0
    cmovne   r8, rax
    lea      rdx, [s_iserror_s]
    mov      rcx, rdi
    call     sb_appendf
    mov      rcx, qword ptr [rdi]
    lea      r14, [rsp + 40]
    mov      rdx, r14
    call     wide_to_utf8
    mov      rbx, rax
    mov      rcx, rdi
    call     sb_free
    lea      r9, [s_activity_jsonl]
    lea      rdi, [rsp + 2248]
    mov      edx, 1024
    mov      rcx, rdi
    mov      r8, rsi
    call     path_join
    lea      r9, [s_activity_previous_jsonl]
    lea      r15, [rsp + 200]
    mov      edx, 1024
    mov      rcx, r15
    mov      r8, rsi
    call     path_join
    add      rsi, STORE_LOCK
    mov      rcx, rsi
    call     qword ptr [__imp_EnterCriticalSection]
    mov      r9, qword ptr [r14]
    mov      qword ptr [rsp + 32], 2000000
    mov      rcx, rdi
    mov      rdx, r15
    mov      r8, rbx
    call     file_append_rotated
    mov      edi, eax
    mov      rcx, rsi
    call     qword ptr [__imp_LeaveCriticalSection]
    mov      rcx, rbx
    call     xfree
    mov      rax, qword ptr [rsp + 4296]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, edi
    add      rsp, 4304
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 4296]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
store_log ENDP

; The last 100 physical lines form the history window, including damaged lines.
; Each span is two DWORDs (byte offset, byte length), newest line first.
HISTORY_LINES   EQU 100
HISTORY_WINDOW  EQU 16 * 1024
HISTORY_LIMIT   EQU 64 * 1024 * 1024
HISTORY_SPANS   EQU 72
HISTORY_PATH    EQU HISTORY_SPANS + HISTORY_LINES * 8
HISTORY_COOKIE  EQU HISTORY_PATH + 2 * 1024
HISTORY_FRAME   EQU HISTORY_COOKIE + 8

; store_read_recent_activity(SettingsStore *store, ActivityEntry *entries, int max_entries) -> int
store_read_recent_activity PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    push_nv  rbp
    push_nv  r12
    push_nv  r13
    push_nv  r14
    frame_space HISTORY_FRAME
    .endprolog
    mov      rax, stack_cookie
    xor      rax, rsp
    mov      [rsp+HISTORY_COOKIE], rax
    xor      ebp, ebp
    test     rdx, rdx
    jz       done
    test     r8d, r8d
    jle      done
    mov      rdi, rdx                  ; caller's rows
    mov      esi, HISTORY_LINES
    cmp      r8d, esi
    cmovb    esi, r8d                   ; maximum rows to return
    mov      r8, rcx
    lea      r9, s_activity_jsonl
    lea      rcx, [rsp+HISTORY_PATH]
    mov      edx, 1024
    call     path_join

    lea      rcx, [rsp+HISTORY_PATH]
    mov      edx, 80000000h            ; GENERIC_READ
    mov      r8d, 7                    ; allow logging and rotation while reading
    xor      r9d, r9d
    mov      dword ptr [rsp+32], 3     ; OPEN_EXISTING
    mov      dword ptr [rsp+40], 128
    mov      qword ptr [rsp+48], 0
    call     qword ptr [__imp_CreateFileW]
    cmp      rax, -1
    je       done
    mov      r14, rax
    xor      ebx, ebx                  ; tail buffer
    mov      rcx, r14
    lea      rdx, [rsp+64]
    call     qword ptr [__imp_GetFileSizeEx]
    test     eax, eax
    jz       read_failed
    mov      rax, [rsp+64]
    dec      rax
    cmp      rax, HISTORY_LIMIT-1
    ja       read_failed
    mov      r12d, HISTORY_WINDOW

    ; Grow only when the requested records span more than the current window.
read_tail:
    mov      rdx, [rsp+64]
    cmp      r12, rdx
    cmova    r12, rdx
    sub      rdx, r12
    mov      rcx, r14
    xor      r8d, r8d
    xor      r9d, r9d                  ; FILE_BEGIN
    call     qword ptr [__imp_SetFilePointerEx]
    test     eax, eax
    jz       read_failed
    mov      rcx, rbx
    mov      rdx, r12
    call     xrealloc
    mov      rbx, rax
    xor      r13d, r13d
read_more:
    mov      rcx, r14
    lea      rdx, [rbx+r13]
    mov      r8d, r12d
    sub      r8d, r13d
    lea      r9, [rsp+56]
    mov      qword ptr [rsp+32], 0
    call     qword ptr [__imp_ReadFile]
    test     eax, eax
    jz       read_failed
    mov      eax, [rsp+56]
    test     eax, eax
    jz       read_failed
    add      r13d, eax
    cmp      r13d, r12d
    jb       read_more

    mov      rcx, rbx
    mov      edx, r13d
    lea      r8, [rsp+HISTORY_SPANS]
    call     index_activity
    cmp      eax, HISTORY_LINES
    je       indexed
    cmp      r12, [rsp+64]
    je       at_start
    add      r12d, r12d
    jmp      read_tail
at_start:
    inc      eax                       ; the prefix is a complete first line
indexed:
    mov      r13d, eax
    mov      rcx, r14
    call     qword ptr [__imp_CloseHandle]
    mov      rcx, rdi
    mov      edx, esi
    mov      r8, rbx
    lea      r9, [rsp+HISTORY_SPANS]
    mov      [rsp+32], r13d
    call     read_activity_rows
    mov      ebp, eax
    jmp      release_buffer
read_failed:
    mov      rcx, r14
    call     qword ptr [__imp_CloseHandle]
release_buffer:
    mov      rcx, rbx
    call     xfree
done:
    mov      rcx, [rsp+HISTORY_COOKIE]
    xor      rcx, rsp
    cmp      rcx, stack_cookie
    jne      corrupt
    mov      eax, ebp
    add      rsp, HISTORY_FRAME
    pop      r14
    pop      r13
    pop      r12
    pop      rbp
    pop      rbx
    pop      rdi
    pop      rsi
    ret
corrupt:
    call     check_stack_cookie
    int      3
store_read_recent_activity ENDP

; RCX = bytes, EDX = nonzero length, R8 = spans. Only count lines preceded
; by LF. The caller can use the extra prefix span at the start of the file.
index_activity PROC PRIVATE
    cmp      byte ptr [rcx+rdx-1], 10
    jne      scan
    dec      edx                       ; a trailing LF creates no extra line
scan:
    mov      eax, 0a0a0a0ah
    movd     xmm0, eax
    pshufd   xmm0, xmm0, 0
    mov      r9d, edx                  ; exclusive end of this line
    xor      eax, eax
next_block:
    cmp      edx, 16
    jb       prefix
    sub      edx, 16
    movdqu   xmm1, [rcx+rdx]
    pcmpeqb  xmm1, xmm0
    pmovmskb r10d, xmm1
    test     r10d, r10d
    jz       next_block
separator:
    bsr      r11d, r10d
    btr      r10d, r11d
    add      r11d, edx
save_span:
    inc      r11d
    sub      r9d, r11d
    mov      [r8+rax*8], r11d
    mov      [r8+rax*8+4], r9d
    lea      r9d, [r11-1]
    inc      eax
    cmp      eax, HISTORY_LINES
    je       done
    test     r10d, r10d
    jnz      separator
    jmp      next_block
prefix:
    test     edx, edx
    jz       first_line
    dec      edx
    cmp      byte ptr [rcx+rdx], 10
    jne      prefix
    mov      r11d, edx
    xor      r10d, r10d
    jmp      save_span
first_line:
    mov      dword ptr [r8+rax*8], 0
    mov      [r8+rax*8+4], r9d
done:
    ret
index_activity ENDP

; Keep the best rows directly in the caller's array. Sort 32-bit slot
; numbers, so a late event never shifts a whole page of text per row.
ROW_TIME     EQU 32
ROW_ORDER    EQU ROW_TIME + 24
ROW_COOKIE   EQU ROW_ORDER + 4 * HISTORY_LINES
ROW_FRAME    EQU ROW_COOKIE + 16

; read_activity_rows(entries, maximum, data, spans, span_count) -> rows written
read_activity_rows PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    push_nv  rbp
    push_nv  r12
    push_nv  r13
    push_nv  r14
    push_nv  r15
    frame_space ROW_FRAME
    .endprolog
    mov      rax, stack_cookie
    xor      rax, rsp
    mov      [rsp+ROW_COOKIE], rax
    mov      r12, rcx
    mov      r13d, edx
    mov      rdi, r8
    mov      rsi, r9
    mov      eax, [rsp+ROW_FRAME+64+40]
    lea      r15, [rsi+rax*8]          ; one past the last span
    xor      r14d, r14d                ; number of retained rows
next_line:
    mov      ecx, [rsi]
    mov      edx, [rsi+4]
    add      rsi, 8
    add      rcx, rdi
    call     json_parse_utf8
    test     rax, rax
    jz       advance
    mov      rbx, rax
    mov      rcx, [rbx]
    lea      rdx, s_time_2
    call     json_string
    pxor     xmm0, xmm0
    lea      rdx, [rsp+ROW_TIME]
    movdqu   [rdx], xmm0
    mov      qword ptr [rdx+16], 0
    mov      rcx, rax
    call     dto_parse
    test     al, al
    jz       release_doc

    ; Newest lines are visited first, so equal timestamps keep their order.
    mov      r9, [rsp+ROW_TIME+8]
    mov      eax, r14d
    cmp      eax, r13d
    jb       append
    dec      eax
    mov      ebp, [rsp+ROW_ORDER+rax*4]
    imul     r8d, ebp, ACTIVITY_BYTES
    cmp      r9, [r12+r8+8]
    jle      release_doc              ; this line is older than all retained rows
    jmp      find_position             ; reuse the oldest slot
append:
    mov      ebp, eax
    inc      r14d
find_position:
    test     eax, eax
    jz       insert
    mov      edx, [rsp+ROW_ORDER+rax*4-4]
    imul     r8d, edx, ACTIVITY_BYTES
    cmp      r9, [r12+r8+8]
    jle      insert
    mov      [rsp+ROW_ORDER+rax*4], edx
    dec      eax
    jmp      find_position
insert:
    mov      [rsp+ROW_ORDER+rax*4], ebp
    imul     ebp, ebp, ACTIVITY_BYTES
    add      rbp, r12
    mov      rcx, rbp
    xor      edx, edx
    mov      r8d, ACTIVITY_BYTES
    call     fill_bytes
    movdqu   xmm0, [rsp+ROW_TIME]
    movdqu   [rbp], xmm0
    mov      rax, [rsp+ROW_TIME+16]
    mov      [rbp+16], rax
    mov      rcx, [rbx]
    lea      rdx, s_application_2
    call     json_string
    lea      rcx, [rbp+ACTIVITY_APP]
    mov      edx, 64
    mov      r8, rax
    call     str_copy
    mov      rcx, [rbx]
    lea      rdx, s_message_2
    call     json_string
    lea      rcx, [rbp+ACTIVITY_MESSAGE]
    mov      edx, MESSAGE_CHARS
    mov      r8, rax
    call     str_copy
    mov      rcx, [rbx]
    lea      rdx, s_iserror
    call     json_is_true
    mov      [rbp+ACTIVITY_ERROR], al
release_doc:
    mov      rcx, rbx
    call     json_free
advance:
    cmp      rsi, r15
    jb       next_line
    mov      rcx, r12
    lea      rdx, [rsp+ROW_ORDER]
    mov      r8d, r14d
    call     order_activity
    mov      rcx, [rsp+ROW_COOKIE]
    xor      rcx, rsp
    cmp      rcx, stack_cookie
    jne      corrupt
    mov      eax, r14d
    add      rsp, ROW_FRAME
    pop      r15
    pop      r14
    pop      r13
    pop      r12
    pop      rbp
    pop      rbx
    pop      rdi
    pop      rsi
    ret
corrupt:
    call     check_stack_cookie
    int      3
read_activity_rows ENDP

; Apply the permutation once using one temporary row. The usual chronological
; file already has identity order, so no row moves are necessary.
order_activity PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space ACTIVITY_BYTES + 8
    .endprolog
    mov      r9, rcx
    xor      r10d, r10d
next_slot:
    cmp      r10d, r8d
    jae      done
    cmp      [rdx+r10*4], r10d
    je       advance
    imul     esi, r10d, ACTIVITY_BYTES
    add      rsi, r9
    mov      rdi, rsp
    mov      ecx, ACTIVITY_BYTES / 8
    rep movsq
    mov      eax, r10d
cycle:
    mov      r11d, [rdx+rax*4]
    mov      [rdx+rax*4], eax
    imul     edi, eax, ACTIVITY_BYTES
    add      rdi, r9
    mov      ecx, ACTIVITY_BYTES / 8
    cmp      r11d, r10d
    je       restore
    imul     esi, r11d, ACTIVITY_BYTES
    add      rsi, r9
    rep movsq
    mov      eax, r11d
    jmp      cycle
restore:
    mov      rsi, rsp
    rep movsq
advance:
    inc      r10d
    jmp      next_slot
done:
    add      rsp, ACTIVITY_BYTES + 8
    pop      rdi
    pop      rsi
    ret
order_activity ENDP

; read_int(const JsonValue *object, const wchar_t *name, int *value, bool *bad)
read_int PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    mov      rsi, r9
    mov      rdi, r8
    call     json_get
    test     rax, rax
    je       L_return
    mov      rcx, rax
    mov      rdx, rdi
    call     json_int
    test     al, al
    jne      L_return
    mov      byte ptr [rsi], 1
L_return:
    add      rsp, 40
    pop      rdi
    pop      rsi
    ret
read_int ENDP

; read_string(const JsonValue *object, const wchar_t *name, wchar_t *value, size_t cap, bool *bad)
read_string PROC PRIVATE FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      rdi, r9
    mov      rsi, r8
    mov      r14, qword ptr [rsp + 112]
    call     json_get
    test     rax, rax
    je       L_return
    mov      rbx, rax
    mov      eax, dword ptr [rax]
    cmp      eax, 4
    jne      L_branch
    mov      rcx, qword ptr [rbx + 16]
    mov      rdx, rdi
    call     wide_nlength
    cmp      rax, rdi
    jae      L_test_member_kind_json_null
    mov      r8, qword ptr [rbx + 16]
    mov      rcx, rsi
    mov      rdx, rdi
    add      rsp, 40
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    jmp      str_copy
L_test_member_kind_json_null:
    mov      eax, dword ptr [rbx]
L_branch:
    test     eax, eax
    je       L_test_member_kind_json_null_2
    mov      byte ptr [r14], 1
    jmp      L_return
L_test_member_kind_json_null_2:
    mov      word ptr [rsi], 0
L_return:
    add      rsp, 40
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
read_string ENDP

; read_bool(const JsonValue *object, const wchar_t *name, bool *value, bool *bad)
read_bool PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    mov      rdi, r9
    mov      rsi, r8
    call     json_get
    test     rax, rax
    je       L_return
    mov      eax, dword ptr [rax]
    cmp      eax, 1
    je       L_test_member_kind_json_false
    cmp      eax, 2
    jne      L_next
    mov      byte ptr [rsi], 1
    jmp      L_return
L_test_member_kind_json_false:
    mov      byte ptr [rsi], 0
    jmp      L_return
L_next:
    mov      byte ptr [rdi], 1
L_return:
    add      rsp, 40
    pop      rdi
    pop      rsi
    ret
read_bool ENDP

; read_time(const JsonValue *object, const wchar_t *name, DateTimeOffset *value, bool *bad)
read_time PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    mov      rsi, r9
    mov      rdi, r8
    call     json_get
    test     rax, rax
    je       L_return
    mov      ecx, dword ptr [rax]
    cmp      ecx, 4
    je       L_do_dto_parse
    test     ecx, ecx
    jne      L_test_member_kind_json_string
    mov      byte ptr [rdi], 0
    jmp      L_return
L_do_dto_parse:
    mov      rcx, qword ptr [rax + 16]
    mov      rdx, rdi
    call     dto_parse
    test     al, al
    jne      L_return
L_test_member_kind_json_string:
    mov      byte ptr [rsi], 1
L_return:
    add      rsp, 40
    pop      rdi
    pop      rsi
    ret
read_time ENDP

; unprotect_key(const wchar_t *stored, ProgramSettings *program) -> bool
unprotect_key PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 12552
    movaps   xmmword ptr [rsp + 12528], xmm6
    .savexmm128 xmm6, 12528
    .endprolog
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 12520], rax
    lea      rdx, [s_dpapi2]
    mov      ebx, 7
    mov      r8d, 7
    call     wide_ncompare
    mov      ebp, eax
    test     eax, eax
    je       L_do_str_fmt
    lea      rdx, [s_dpapi]
    mov      ebx, 6
    mov      r8d, 6
    mov      rcx, rdi
    call     wide_ncompare
    test     eax, eax
    je       L_do_str_fmt
    xor      ebx, ebx
    jmp      L_branch
L_do_str_fmt:
    lea      r14, [rdi + 2*rbx]
    lea      rax, [rsi + 6]
    mov      r9d, dword ptr [rsi]
    mov      qword ptr [rsp + 32], rax
    lea      r8, [s_d_s]
    lea      rdi, [rsp + 8320]
    mov      edx, 2100
    mov      rcx, rdi
    call     str_fmt
    mov      rcx, rdi
    call     wide_length
    add      eax, eax
    mov      dword ptr [rsp + 104], eax
    xor      ebx, ebx
    mov      dword ptr [rsp + 108], ebx
    mov      qword ptr [rsp + 112], rdi
    mov      dword ptr [rsp + 100], ebx
    mov      edx, 16384
    mov      rcx, r14
    call     wide_nlength
    cmp      rax, 16383
    ja       L_branch
    xorps    xmm6, xmm6
    movups   xmmword ptr [rsp + 40], xmm6
    lea      r15, [rsp + 100]
    mov      qword ptr [rsp + 32], r15
    xor      ebx, ebx
    mov      rcx, r14
    xor      edx, edx
    mov      r8d, 1
    xor      r9d, r9d
    call     qword ptr [__imp_CryptStringToBinaryW]
    test     eax, eax
    setne    al
    mov      ecx, dword ptr [r15]
    test     rcx, rcx
    setne    dl
    and      dl, al
    cmp      dl, 1
    jne      L_branch
    call     xalloc
    mov      rdi, rax
    movups   xmmword ptr [rsp + 40], xmm6
    mov      qword ptr [rsp + 32], r15
    xor      ebx, ebx
    mov      rcx, r14
    xor      edx, edx
    mov      r8d, 1
    mov      r9, rax
    call     qword ptr [__imp_CryptStringToBinaryW]
    mov      ecx, dword ptr [rsp + 100]
    mov      dword ptr [rsp + 80], ecx
    mov      dword ptr [rsp + 84], 0
    mov      qword ptr [rsp + 88], rdi
    movaps   xmmword ptr [rsp + 64], xmm6
    test     eax, eax
    je       L_do_xfree
    xor      ebx, ebx
    test     ebp, ebp
    lea      r8, [rsp + 104]
    cmovne   r8, rbx
    lea      rax, [rsp + 64]
    mov      qword ptr [rsp + 48], rax
    mov      dword ptr [rsp + 40], 1
    mov      qword ptr [rsp + 32], 0
    lea      rcx, [rsp + 80]
    xor      edx, edx
    xor      r9d, r9d
    call     CryptUnprotectData
    test     eax, eax
    je       L_do_xfree
    ; Do not silently truncate damaged or oversized protected settings.
    mov      edx, dword ptr [rsp + 64]
    lea      eax, [rdx - 1]
    cmp      eax, 4095
    ja       L_next
    mov      rcx, qword ptr [rsp + 72]
    lea      r8, [rsp + 126]
    call     decode_utf8_strict
    test     al, al
    je       L_next
    lea      rcx, [rsp + 126]
    call     wide_length
    cmp      rax, 1024
    ja       L_next
    lea      rcx, [rsp + 126]
    call     str_has_control
    test     al, al
    je       L_do_str_copy
L_next:
    xor      ebx, ebx
L_do_fill_bytes:
    lea      rcx, [rsp + 126]
    mov      r8d, 8194
    xor      edx, edx
    call     fill_bytes
    mov      r8d, dword ptr [rsp + 64]
    mov      rcx, qword ptr [rsp + 72]
    xor      edx, edx
    call     fill_bytes
    mov      rcx, qword ptr [rsp + 72]
    call     qword ptr [__imp_LocalFree]
L_do_xfree:
    mov      rcx, rdi
    call     xfree
L_branch:
    mov      rax, qword ptr [rsp + 12520]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebx
    movaps   xmm6, xmmword ptr [rsp + 12528]
    add      rsp, 12552
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_do_str_copy:
    add      rsi, PROGRAM_KEY
    lea      r8, [rsp + 126]
    mov      edx, KEY_CHARS
    mov      rcx, rsi
    call     str_copy
    mov      bl, 1
    jmp      L_do_fill_bytes
L_cookie_error:
    mov      rcx, qword ptr [rsp + 12520]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
unprotect_key ENDP

; write_time(StrBuf *sb, const wchar_t *name, const DateTimeOffset *value)
write_time PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 176
    .endprolog
    mov      rdi, r8
    mov      r8, rdx
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 168], rax
    lea      rdx, [s_s]
    call     sb_appendf
    cmp      byte ptr [rdi], 1
    jne      L_do_sb_append
    lea      rbx, [rsp + 40]
    mov      r8d, 64
    mov      rcx, rdi
    mov      rdx, rbx
    call     dto_format
    mov      rcx, rsi
    mov      rdx, rbx
    call     json_write_string
    jmp      L_do_sb_append_2
L_do_sb_append:
    lea      rdx, [s_null]
    mov      rcx, rsi
    call     sb_append
L_do_sb_append_2:
    lea      rdx, [s_punctuation_2]
    mov      rcx, rsi
    call     sb_append
    mov      rax, qword ptr [rsp + 168]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 176
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 168]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
write_time ENDP

; protect_key(const ProgramSettings *program, StrBuf *out) -> bool
protect_key PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 4328
    .endprolog
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 4320], rax
    lea      rax, [rcx + 6]
    mov      r9d, dword ptr [rcx]
    mov      qword ptr [rsp + 32], rax
    lea      r8, [s_d_s]
    lea      r15, [rsp + 120]
    mov      edx, 2100
    mov      rcx, r15
    call     str_fmt
    mov      rcx, r15
    call     wide_length
    add      eax, eax
    lea      r14, [rsp + 104]
    mov      dword ptr [r14], eax
    xor      ebx, ebx
    mov      dword ptr [r14 + 4], ebx
    mov      qword ptr [r14 + 8], r15
    mov      ebp, dword ptr [rdi]
    and      ebp, -2
    add      rdi, PROGRAM_KEY
    lea      r15, [rsp + 96]
    mov      rcx, rdi
    mov      rdx, r15
    call     wide_to_utf8
    mov      rdi, rax
    cmp      ebp, 2
    mov      eax, dword ptr [r15]
    lea      rcx, [rsp + 80]
    mov      dword ptr [rcx], eax
    mov      dword ptr [rcx + 4], ebx
    mov      qword ptr [rcx + 8], rdi
    xorps    xmm0, xmm0
    lea      rax, [rsp + 64]
    movaps   xmmword ptr [rax], xmm0
    cmovne   r14, rbx
    mov      qword ptr [rsp + 48], rax
    mov      dword ptr [rsp + 40], 1
    mov      qword ptr [rsp + 32], 0
    xor      edx, edx
    mov      r8, r14
    xor      r9d, r9d
    call     CryptProtectData
    test     eax, eax
    je       L_do_fill_bytes
    lea      rbx, [rsp + 60]
    mov      dword ptr [rbx], 0
    mov      edx, dword ptr [rsp + 64]
    mov      rcx, qword ptr [rsp + 72]
    mov      qword ptr [rsp + 32], rbx
    mov      r15, qword ptr [__imp_CryptBinaryToStringW]
    mov      r8d, 40000001h
    xor      r9d, r9d
    call     r15
    mov      eax, dword ptr [rbx]
    lea      rcx, [2*rax + 2]
    call     xalloc
    mov      r14, rax
    mov      edx, dword ptr [rsp + 64]
    mov      rcx, qword ptr [rsp + 72]
    mov      qword ptr [rsp + 32], rbx
    mov      r8d, 40000001h
    mov      r9, rax
    call     r15
    test     eax, eax
    setne    bl
    je       L_do_xfree
    cmp      ebp, 2
    lea      rax, [s_dpapi2]
    lea      rdx, [s_dpapi]
    cmove    rdx, rax
    mov      rcx, rsi
    call     sb_append
    mov      rcx, rsi
    mov      rdx, r14
    call     sb_append
L_do_xfree:
    mov      rcx, r14
    call     xfree
    mov      rcx, qword ptr [rsp + 72]
    call     qword ptr [__imp_LocalFree]
L_do_fill_bytes:
    mov      r8, qword ptr [rsp + 96]
    mov      rcx, rdi
    xor      edx, edx
    call     fill_bytes
    mov      rcx, rdi
    call     xfree
    mov      rax, qword ptr [rsp + 4320]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebx
    add      rsp, 4328
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 4320]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
protect_key ENDP

END
