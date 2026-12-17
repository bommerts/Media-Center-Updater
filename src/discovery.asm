; Read local media app settings and check installation details.
; Local discovery reads only matching installations. Keep configuration text and
; connection details out of user-facing error messages.
include native.inc

EXTERN app_name:PROC
EXTERN check_stack_cookie:PROC
EXTERN dir_exists:PROC
EXTERN file_exists:PROC
EXTERN file_read_all:PROC
EXTERN fill_bytes:PROC
EXTERN folder_program_data:PROC
EXTERN path_dirname:PROC
EXTERN path_is_absolute:PROC
EXTERN path_join:PROC
EXTERN path_same:PROC
EXTERN probe_stack:PROC
EXTERN reg_key_exists:PROC
EXTERN reg_read_string:PROC
EXTERN str_copy:PROC
EXTERN str_copy_n:PROC
EXTERN str_fmt:PROC
EXTERN str_has_control:PROC
EXTERN str_ieq:PROC
EXTERN str_ifind:PROC
EXTERN str_trim:PROC
EXTERN str_trim_chars:PROC
EXTERN str_vfmt:PROC
EXTERN url_is_http:PROC
EXTERN url_is_loopback:PROC
EXTERN url_parse:PROC
EXTERN utf8_to_wide:PROC
EXTERN wide_class:PROC
EXTERN wide_compare:PROC
EXTERN wide_find:PROC
EXTERN wide_length:PROC
EXTERN wide_to_utf8:PROC
EXTERN wide_token:PROC
EXTERN xalloc:PROC
EXTERN xfree:PROC
EXTERN xml_child:PROC
EXTERN xml_free:PROC
EXTERN xml_parse:PROC
EXTERN __imp_FreeLibrary:QWORD
EXTERN __imp_GetComputerNameW:QWORD
EXTERN __imp_GetProcAddress:QWORD
EXTERN __imp_LoadLibraryExW:QWORD
EXTERN stack_cookie:QWORD

.const
align 16
s_automatic_key_retrieval_is_available_for_radarr LABEL BYTE
    wide     "Automatic key retrieval is available for Radarr and Sonarr."
    dw       0
align 16
s_enter_a_valid_http_or_https_address_for_s_then LABEL BYTE
    wide     "Enter a valid HTTP or HTTPS address for %s, then try retrieving its key again."
    dw       0
align 16
s_s_uses_another_computer_s_address_automatic_ret LABEL BYTE
    wide     "%s uses another computer's address. Automatic retrieval only reads keys on this PC; enter that application's k"
    wide     "ey yourself."
    dw       0
align 8
s_config_xml LABEL BYTE
    wide     "config.xml"
    dw       0
align 16
s_s_s_settings_were_not_found_in_the_usual_locati LABEL BYTE
    wide     "%s's settings were not found in the usual location on this PC. Start %s and try again, or enter its key yourse"
    wide     "lf."
    dw       0
align 16
s_s_s_settings_file_could_not_be_read_safely_ente LABEL BYTE
    wide     "%s's settings file could not be read safely. Enter its key yourself."
    dw       0
align 16
s_could_not_read_s_s_settings_on_this_pc_try_retr LABEL BYTE
    wide     "Could not read %s's settings on this PC. Try retrieving its key again, or copy it from Settings "
    dw       gt_ch
    wide     " General "
    dw       gt_ch
    wide     " Security."
    dw       0
align 16
s_the_s_address_does_not_match_the_copy_installed LABEL BYTE
    wide     "The %s address does not match the copy installed on this PC. Check its address or enter its key yourself."
    dw       0
align 8
s_apikey LABEL BYTE
    wide     "ApiKey"
    dw       0
align 16
s_s_s_settings_were_found_but_they_do_not_contain LABEL BYTE
    wide     "%s's settings were found, but they do not contain an API key. Start %s and try again, or copy its key from Set"
    wide     "tings "
    dw       gt_ch
    wide     " General "
    dw       gt_ch
    wide     " Security."
    dw       0
align 16
s_s_s_saved_api_key_could_not_be_read_safely_copy LABEL BYTE
    wide     "%s's saved API key could not be read safely. Copy its key from Settings "
    dw       gt_ch
    wide     " General "
    dw       gt_ch
    wide     " Security."
    dw       0
align 16
s_s_s_api_key_was_found_in_its_settings_on_this_p LABEL BYTE
    wide     "%s's API key was found in its settings on this PC."
    dw       0
align 8
s_pulsarr LABEL BYTE
    wide     "Pulsarr"
    dw       0
align 8
s_env LABEL BYTE
    wide     ".env"
    dw       0
align 4
s_newline LABEL BYTE
    dw       cr_ch, lf_ch, 0
align 4
s_punctuation LABEL BYTE
    dw       quote_ch
    wide     "'"
    dw       0
align 8
s_authenticationmethod LABEL BYTE
    wide     "authenticationMethod"
    dw       0
align 8
s_disabled LABEL BYTE
    wide     "disabled"
    dw       0
align 8
s_requiredexceptlocal LABEL BYTE
    wide     "requiredExceptLocal"
    dw       0
align 16
s_pulsarr_s_data_folder_was_not_found_on_this_pc LABEL BYTE
    wide     "Pulsarr's data folder was not found on this PC. Start Pulsarr and try again, or paste a key from Utilities "
    dw       8594
    wide     " API Keys."
    dw       0
align 8
s_dbtype LABEL BYTE
    wide     "dbType"
    dw       0
align 8
s_dbpath LABEL BYTE
    wide     "dbPath"
    dw       0
align 8
s_postgres LABEL BYTE
    wide     "postgres"
    dw       0
align 16
s_pulsarr_keeps_its_settings_in_postgresql_so_its LABEL BYTE
    wide     "Pulsarr keeps its settings in PostgreSQL, so its key cannot be read automatically. Paste a key from Pulsarr's "
    wide     "Utilities "
    dw       8594
    wide     " API Keys."
    dw       0
align 4
s_db LABEL BYTE
    wide     "db"
    dw       0
align 8
s_pulsarr_db LABEL BYTE
    wide     "pulsarr.db"
    dw       0
align 16
s_could_not_read_pulsarr_s_database_on_this_pc_tr LABEL BYTE
    wide     "Could not read Pulsarr's database on this PC. Try Find key again, or paste a key from Utilities "
    dw       8594
    wide     " API Keys."
    dw       0
align 16
s_pulsarr_s_database_was_not_found_on_this_pc_sta LABEL BYTE
    wide     "Pulsarr's database was not found on this PC. Start Pulsarr and try again, or paste a key from Utilities "
    dw       8594
    wide     " API Keys."
    dw       0
align 16
s_pulsarr_does_not_have_an_api_key_yet_in_pulsarr LABEL BYTE
    wide     "Pulsarr does not have an API key yet. In Pulsarr, open Utilities "
    dw       8594
    wide     " API Keys and generate a key, then choose Find key again."
    dw       0
align 16
s_pulsarr_s_saved_api_key_could_not_be_read_safel LABEL BYTE
    wide     "Pulsarr's saved API key could not be read safely. Paste a key from Utilities "
    dw       8594
    wide     " API Keys."
    dw       0
align 16
s_pulsarr_s_api_key_was_found_on_this_pc_and_save LABEL BYTE
    wide     "Pulsarr's API key was found on this PC and saved securely."
    dw       0
align 4
s_empty LABEL BYTE
    db       2 dup(0)
align 16
s_pulsarr_s_official_windows_installation_was_not LABEL BYTE
    wide     "Pulsarr's official Windows installation was not found on this PC. Automatic updates require its Windows instal"
    wide     "ler with the service option selected. Copies started by hand or through Docker need a different update method."
    dw       0
align 16
s_pulsarr_s_windows_installation_was_found_but_it LABEL BYTE
    wide     "Pulsarr's Windows installation was found, but its background service program is missing. Run its official Wind"
    wide     "ows installer with the service option selected before using automatic updates."
    dw       0
align 16
s_pulsarr_is_installed_but_its_windows_service_wa LABEL BYTE
    wide     "Pulsarr is installed, but its Windows service was not found. Run its official Windows installer with the servi"
    wide     "ce option selected before using automatic updates."
    dw       0
align 16
s_pulsarr_s_windows_service_points_to_a_different LABEL BYTE
    wide     "Pulsarr's Windows service points to a different or unrecognized copy. Its setup needs to be corrected with the"
    wide     " official Windows installer before automatic updates can be used."
    dw       0
align 16
s_pulsarr_s_windows_service_was_found_but_its_sav LABEL BYTE
    wide     "Pulsarr's Windows service was found, but its saved installation choices could not be read. Run its official Wi"
    wide     "ndows installer once to save those choices before using automatic updates."
    dw       0
align 16
s_this_pc_already_meets_the_requirement_pulsarr_i LABEL BYTE
    wide     "This PC already meets the requirement: Pulsarr is installed using its official Windows installer and is set up"
    wide     " as a Windows service. Its saved installation choices were found, so no reinstall is needed for automatic upda"
    wide     "tes."
    dw       0
align 8
check_pulsarr_setup_hives LABEL BYTE
    dq       -7FFFFFFEh
    dq       -7FFFFFFFh
align 8
check_pulsarr_setup_views LABEL BYTE
    dd       256
    dd       512
align 16
s_software_microsoft_windows_currentversion_unins LABEL BYTE
    wide     "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\{B8A42C5E-7D91-4F8C-B5E3-9A7C6D8E2F10}_is1"
    dw       0
align 8
s_installlocation LABEL BYTE
    wide     "InstallLocation"
    dw       0
align 4
s_quote LABEL BYTE
    dw       quote_ch, 0
align 8
s_uninstallstring LABEL BYTE
    wide     "UninstallString"
    dw       0
align 8
s_pulsarr_service_exe LABEL BYTE
    wide     "pulsarr-service.exe"
    dw       0
align 16
s_system_currentcontrolset_services_pulsarr LABEL BYTE
    wide     "SYSTEM\CurrentControlSet\Services\pulsarr"
    dw       0
align 8
s_imagepath LABEL BYTE
    wide     "ImagePath"
    dw       0
align 8
s_inno_setup_selected_tasks LABEL BYTE
    wide     "Inno Setup: Selected Tasks"
    dw       0
align 8
s_https LABEL BYTE
    wide     "https"
    dw       0
align 8
s_enablessl LABEL BYTE
    wide     "EnableSsl"
    dw       0
align 8
s_true LABEL BYTE
    wide     "true"
    dw       0
align 8
s_sslport LABEL BYTE
    wide     "SslPort"
    dw       0
align 8
s_port LABEL BYTE
    wide     "Port"
    dw       0
align 8
s_urlbase LABEL BYTE
    wide     "UrlBase"
    dw       0
align 4
s_slash LABEL BYTE
    wide     "/"
    dw       0
align 16
read_active_api_key_query LABEL BYTE
    db       'SELECT k.key FROM api_keys k JOIN admin_users u ON u.id = k.user_id WHERE k.is_active = 1 ORDER BY k.created_at DESC, k.id DESC LIMIT 1', 0
align 8
s_winsqlite3_dll LABEL BYTE
    wide     "winsqlite3.dll"
    dw       0
align 8
a_sqlite3_open_v2 LABEL BYTE
    db       'sqlite3_open_v2', 0
align 8
a_sqlite3_busy_timeout LABEL BYTE
    db       'sqlite3_busy_timeout', 0
align 8
a_sqlite3_prepare_v2 LABEL BYTE
    db       'sqlite3_prepare_v2', 0
align 8
a_sqlite3_step LABEL BYTE
    db       'sqlite3_step', 0
align 8
a_sqlite3_column_text LABEL BYTE
    db       'sqlite3_column_text', 0
align 8
a_sqlite3_column_bytes LABEL BYTE
    db       'sqlite3_column_bytes', 0
align 8
a_sqlite3_finalize LABEL BYTE
    db       'sqlite3_finalize', 0
align 8
a_sqlite3_close_v2 LABEL BYTE
    db       'sqlite3_close_v2', 0
align 8
s_exe LABEL BYTE
    wide     ".exe"
    dw       0

.code

; discover_api_key(ApplicationId id, const wchar_t *server_url, const wchar_t *data_root, KeyDiscovery *out)
discover_api_key PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 12480
    .endprolog
    mov      rdi, r9
    mov      r15, r8
    mov      r12, rdx
    mov      r14d, ecx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 12472], rax
    mov      r8d, 4250
    mov      rcx, r9
    xor      edx, edx
    call     fill_bytes
    lea      eax, [r14 - 4]
    cmp      eax, -3
    ja       L_do_app_name
    lea      rdx, [s_automatic_key_retrieval_is_available_for_radarr]
    mov      rcx, rdi
    call     missing_key
    jmp      L_branch
L_do_app_name:
    mov      ecx, r14d
    call     app_name
    mov      rbx, rax
    xorps    xmm0, xmm0
    movaps   xmmword ptr [rsp + 8288], xmm0
    movaps   xmmword ptr [rsp + 8272], xmm0
    mov      dword ptr [rsp + 60], 16
    mov      ecx, URL_BYTES
    call     xalloc
    mov      rsi, rax
    lea      r13, [rsp + 8304]
    mov      edx, URL_CHARS
    mov      rcx, r13
    mov      r8, r12
    call     str_copy
    mov      rcx, r13
    call     str_trim
    mov      rcx, r13
    mov      rdx, rsi
    call     url_parse
    test     al, al
    je       L_next
    mov      rcx, rsi
    call     url_is_http
    test     al, al
    je       L_next
    cmp      word ptr [rsi + 32], 0
    jne      L_next
    cmp      word ptr [rsi + 5228], 0
    jne      L_next
    cmp      word ptr [rsi + 9396], 0
    je       L_do_GetComputerNameW
L_next:
    lea      rdx, [s_enter_a_valid_http_or_https_address_for_s_then]
L_do_missing_key:
    mov      rcx, rdi
    mov      r8, rbx
    call     missing_key
L_do_xfree:
    mov      rcx, rsi
    call     xfree
L_branch:
    mov      rax, qword ptr [rsp + 12472]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 12480
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_do_GetComputerNameW:
    lea      rcx, [rsp + 8272]
    lea      rdx, [rsp + 60]
    call     qword ptr [__imp_GetComputerNameW]
    mov      rcx, rsi
    call     url_is_loopback
    test     al, al
    jne      L_do_str_copy
    mov      rcx, rsi
    add      rcx, 544
    lea      rdx, [rsp + 8272]
    call     str_ieq
    test     al, al
    je       L_branch_2
L_do_str_copy:
    lea      rcx, [rsp + 6224]
    mov      edx, 1024
    test     r15, r15
    je       L_do_folder_program_data
    mov      r8, r15
    call     str_copy
    jmp      L_do_path_join
L_do_folder_program_data:
    call     folder_program_data
L_do_path_join:
    lea      r15, [rsp + 4176]
    lea      r8, [rsp + 6224]
    mov      edx, 1024
    mov      rcx, r15
    mov      r9, rbx
    call     path_join
    lea      r9, [s_config_xml]
    lea      r12, [rsp + 2128]
    mov      edx, 1024
    mov      rcx, r12
    mov      r8, r15
    call     path_join
    lea      r8, [rsp + 48]
    lea      r9, [rsp + 40]
    mov      edx, 1000000
    mov      rcx, r12
    call     file_read_all
    test     eax, eax
    je       L_do_xml_parse
    cmp      eax, 1
    je       L_do_missing_key_2
    cmp      eax, 2
    jne      L_do_fill_bytes
    lea      rdx, [s_s_s_settings_file_could_not_be_read_safely_ente]
    mov      rcx, rdi
    mov      r8, rbx
    call     missing_key
    jmp      L_do_xfree_2
L_branch_2:
    lea      rdx, [s_s_uses_another_computer_s_address_automatic_ret]
    jmp      L_do_missing_key
L_do_missing_key_2:
    lea      rdx, [s_s_s_settings_were_not_found_in_the_usual_locati]
    mov      rcx, rdi
    mov      r8, rbx
    mov      r9, rbx
    call     missing_key
    jmp      L_do_xfree_2
L_do_xml_parse:
    ; File and XML problems are reported without detail: the text may hold configuration values or private paths.
    mov      rdx, qword ptr [rsp + 40]
    mov      rcx, qword ptr [rsp + 48]
    call     xml_parse
    mov      r15, rax
    lea      rcx, [rsp + 64]
    ; Only need enough room to tell whether the key exceeds the 1024-character limit.
    mov      r8d, 2064
    xor      edx, edx
    call     fill_bytes
    test     r15, r15
    je       L_do_missing_key_3
    mov      r8, qword ptr [r15]
    mov      ecx, r14d
    mov      rdx, rsi
    call     endpoint_matches
    test     al, al
    je       L_next_2
    mov      rcx, qword ptr [r15]
    lea      rdx, [s_apikey]
    lea      r14, [rsp + 64]
    mov      r9d, 1032
    mov      r8, r14
    call     child_text
    cmp      word ptr [r14], 0
    je       L_do_missing_key_5
    lea      rcx, [rsp + 64]
    call     wide_length
    cmp      rax, 1024
    ja       L_branch_3
    lea      rcx, [rsp + 64]
    call     str_has_control
    test     al, al
    je       L_do_str_copy_2
L_branch_3:
    lea      rdx, [s_s_s_saved_api_key_could_not_be_read_safely_copy]
    jmp      L_do_missing_key_4
L_do_fill_bytes:
    lea      rcx, [rsp + 64]
    mov      r8d, 2064
    xor      edx, edx
    call     fill_bytes
L_do_missing_key_3:
    lea      rdx, [s_could_not_read_s_s_settings_on_this_pc_try_retr]
    mov      rcx, rdi
    mov      r8, rbx
    call     missing_key
    xor      r15d, r15d
    jmp      L_do_fill_bytes_2
L_next_2:
    lea      rdx, [s_the_s_address_does_not_match_the_copy_installed]
L_do_missing_key_4:
    mov      rcx, rdi
    mov      r8, rbx
    call     missing_key
    jmp      L_do_fill_bytes_2
L_do_missing_key_5:
    lea      rdx, [s_s_s_settings_were_found_but_they_do_not_contain]
    mov      rcx, rdi
    mov      r8, rbx
    mov      r9, rbx
    call     missing_key
    jmp      L_do_fill_bytes_2
L_do_str_copy_2:
    mov      byte ptr [rdi], 1
    lea      rcx, [rdi + 2]
    lea      r8, [rsp + 64]
    mov      edx, KEY_CHARS
    call     str_copy
    add      rdi, 2202
    lea      r8, [s_s_s_api_key_was_found_in_its_settings_on_this_p]
    mov      edx, 1024
    mov      rcx, rdi
    mov      r9, rbx
    call     str_fmt
L_do_fill_bytes_2:
    lea      rcx, [rsp + 64]
    mov      r8d, 2064
    xor      edx, edx
    call     fill_bytes
    mov      rcx, r15
    call     xml_free
L_do_xfree_2:
    mov      rcx, qword ptr [rsp + 48]
    call     xfree
    jmp      L_do_xfree
L_cookie_error:
    mov      rcx, qword ptr [rsp + 12472]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
discover_api_key ENDP

; missing_key(KeyDiscovery *out, const wchar_t *format, ...)
missing_key PROC PRIVATE FRAME
    frame_space 56
    .endprolog
    mov      rax, rdx
    lea      r10, [rsp + 80]
    mov      qword ptr [r10], r8
    mov      qword ptr [r10 + 8], r9
    mov      rdx, qword ptr [stack_cookie]
    xor      rdx, rsp
    mov      qword ptr [rsp + 48], rdx
    mov      byte ptr [rcx], 0
    mov      word ptr [rcx + 2], 0
    mov      qword ptr [rsp + 40], r10
    add      rcx, 2202
    mov      edx, 1024
    mov      r8, rax
    mov      r9, r10
    call     str_vfmt
    mov      rax, qword ptr [rsp + 48]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 56
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 48]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
missing_key ENDP

; endpoint_matches(ApplicationId id, const Url *address, const XmlNode *config) -> bool
endpoint_matches PROC PRIVATE FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 8376
    .endprolog
    mov      rdi, r8
    mov      rsi, rdx
    mov      ebx, ecx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 8368], rax
    lea      rdx, [s_https]
    mov      rcx, rsi
    call     wide_compare
    test     eax, eax
    je       L_do_child_text_3
    mov      eax, 7878
    mov      r14d, 8989
    lea      rdx, [s_port]
L_do_child_text:
    cmp      ebx, 2
    cmove    r14d, eax
    lea      rbx, [rsp + 4200]
    mov      r9d, URL_CHARS
    mov      rcx, rdi
    mov      r8, rbx
    call     child_text
    test     rax, rax
    setne    al
    movzx    ecx, word ptr [rbx]
    test     cx, cx
    setne    dl
    and      dl, al
    cmp      dl, 1
    jne      L_do_child_text_2
    xor      r14d, r14d
    lea      rdx, [rsp + 4202]
L_test_p_l_0_p_l_9_port_65535:
    cmp      cx, 48
    jb       L_next
    xor      eax, eax
    cmp      cx, 57
    ja       L_branch
    cmp      r14d, 65535
    jg       L_branch
    movzx    eax, cx
    lea      ecx, [r14 + 4*r14]
    lea      r14d, [rax + 2*rcx]
    add      r14d, -48
    movzx    ecx, word ptr [rdx]
    add      rdx, 2
    test     cx, cx
    jne      L_test_p_l_0_p_l_9_port_65535
    lea      eax, [r14 - 65536]
    cmp      eax, -65535
    jb       L_next
L_do_child_text_2:
    lea      rdx, [s_urlbase]
    lea      rbx, [rsp + 4200]
    mov      r9d, URL_CHARS
    mov      rcx, rdi
    mov      r8, rbx
    call     child_text
    lea      rdi, [s_slash]
    mov      rcx, rbx
    mov      rdx, rdi
    call     str_trim_chars
    lea      r8, [rsi + 1060]
    lea      rbx, [rsp + 32]
    mov      edx, URL_CHARS
    mov      rcx, rbx
    call     str_copy
    mov      rcx, rbx
    mov      rdx, rdi
    call     str_trim_chars
    cmp      dword ptr [rsi + 1056], r14d
    jne      L_next
    lea      rcx, [rsp + 32]
    lea      rdx, [rsp + 4200]
    call     wide_compare
    test     eax, eax
    sete     al
    jmp      L_branch
L_do_child_text_3:
    lea      rdx, [s_enablessl]
    lea      r8, [rsp + 4200]
    mov      r9d, URL_CHARS
    mov      rcx, rdi
    call     child_text
    test     rax, rax
    je       L_next
    lea      rdx, [s_true]
    lea      rcx, [rsp + 4200]
    call     str_ieq
    test     al, al
    je       L_next
    mov      r14d, 9898
    lea      rdx, [s_sslport]
    mov      eax, 9898
    jmp      L_do_child_text
L_next:
    xor      eax, eax
L_branch:
    mov      rcx, qword ptr [rsp + 8368]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 8376
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 8368]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
endpoint_matches ENDP

; child_text(const XmlNode *config, const wchar_t *name, wchar_t *dst, size_t cap) -> const wchar_t *
child_text PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rdi, r9
    mov      rsi, r8
    call     xml_child
    test     rax, rax
    je       L_next
    mov      r8, qword ptr [rax + 16]
    mov      rbx, rsi
    jmp      L_do_str_copy
L_next:
    lea      r8, [s_empty]
    xor      ebx, ebx
L_do_str_copy:
    mov      rcx, rsi
    mov      rdx, rdi
    call     str_copy
    mov      rcx, rsi
    call     str_trim
    mov      rax, rbx
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    ret
child_text ENDP

; pulsarr_data_directory(wchar_t *dst, size_t cap)
pulsarr_data_directory PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 2096
    .endprolog
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2088], rax
    lea      rbx, [rsp + 40]
    mov      edx, 1024
    mov      rcx, rbx
    call     folder_program_data
    lea      r9, [s_pulsarr]
    mov      rcx, rdi
    mov      rdx, rsi
    mov      r8, rbx
    call     path_join
    mov      rax, qword ptr [rsp + 2088]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2096
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2088]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
pulsarr_data_directory ENDP

; pulsarr_env_values(const wchar_t *data_directory, EnvLookup *items, size_t count, bool *failed) -> bool
pulsarr_env_values PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 2136
    .endprolog
    mov      rbx, r9
    mov      rsi, r8
    mov      rdi, rdx
    mov      r8, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2128], rax
    test     r9, r9
    je       L_loop_size_t_i_0_i_count_i
    mov      byte ptr [rbx], 0
L_loop_size_t_i_0_i_count_i:
    test     rsi, rsi
    je       L_do_path_join
    lea      rax, [rdi + 24]
    mov      rcx, rsi
L_set_items_i_found:
    mov      byte ptr [rax], 0
    cmp      qword ptr [rax - 8], 0
    je       L_loop_size_t_i_0_i_count_i_2
    mov      rdx, qword ptr [rax - 16]
    mov      word ptr [rdx], 0
L_loop_size_t_i_0_i_count_i_2:
    add      rax, 32
    dec      rcx
    jne      L_set_items_i_found
L_do_path_join:
    lea      r9, [s_env]
    lea      r14, [rsp + 80]
    mov      edx, 1024
    mov      rcx, r14
    call     path_join
    lea      r8, [rsp + 72]
    lea      r9, [rsp + 64]
    mov      edx, 4194304
    mov      rcx, r14
    call     file_read_all
    test     eax, eax
    je       L_do_utf8_to_wide
    test     rbx, rbx
    je       L_test_failed
    cmp      eax, 1
    setne    byte ptr [rbx]
L_test_failed:
    xor      r14d, r14d
    jmp      L_branch
L_do_utf8_to_wide:
    mov      edx, dword ptr [rsp + 64]
    mov      rcx, qword ptr [rsp + 72]
    call     utf8_to_wide
    mov      rbx, rax
    lea      r14, [rsp + 56]
    mov      qword ptr [r14], 0
    mov      rcx, qword ptr [rsp + 72]
    call     xfree
    lea      rdx, [s_newline]
    mov      qword ptr [rsp + 40], rbx
    mov      rcx, rbx
    mov      r8, r14
    call     wide_token
    test     rax, rax
    je       L_next
    mov      r13, rax
    mov      qword ptr [rsp + 48], rsi
    add      rdi, 24
    xor      r14d, r14d
    lea      r15, [s_newline]
    lea      r12, [rsp + 56]
L_do_str_trim:
    mov      rcx, r13
    call     str_trim
    xor      eax, eax
    cmp      word ptr [r13], -257
    sete     al
    cmp      word ptr [r13 + 2*rax], 35
    je       L_do_wide_token
    lea      r13, [r13 + 2*rax]
    mov      rcx, r13
    mov      dx, 61
    call     wide_find
    test     rax, rax
    je       L_do_wide_token
    mov      rbp, rax
    cmp      rax, r13
    je       L_do_wide_token
    mov      word ptr [rbp], 0
    mov      rcx, r13
    call     str_trim
    mov      rbx, rdi
    mov      rax, qword ptr [rsp + 48]
    mov      rsi, rax
    test     rax, rax
    je       L_loop_wchar_t_line_wcstok_s_te
L_do_str_ieq:
    mov      rdx, qword ptr [rdi - 24]
    mov      rcx, r13
    call     str_ieq
    test     al, al
    jne      L_do_str_trim_2
    add      rdi, 32
    dec      rsi
    je       L_loop_wchar_t_line_wcstok_s_te
    jmp      L_do_str_ieq
L_do_str_trim_2:
    add      rbp, 2
    mov      rcx, rbp
    call     str_trim
    mov      rcx, rbp
    lea      rdx, [s_punctuation]
    call     str_trim_chars
    mov      rcx, qword ptr [rdi - 16]
    mov      rdx, qword ptr [rdi - 8]
    mov      r8, rbp
    call     str_copy
    mov      byte ptr [rdi], 1
    mov      r14b, 1
L_loop_wchar_t_line_wcstok_s_te:
    mov      rdi, rbx
L_do_wide_token:
    xor      ecx, ecx
    mov      rdx, r15
    mov      r8, r12
    call     wide_token
    mov      r13, rax
    test     rax, rax
    je       L_do_xfree
    jmp      L_do_str_trim
L_next:
    xor      r14d, r14d
L_do_xfree:
    mov      rcx, qword ptr [rsp + 40]
    call     xfree
L_branch:
    mov      rax, qword ptr [rsp + 2128]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    and      r14b, 1
    mov      eax, r14d
    add      rsp, 2136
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
    mov      rcx, qword ptr [rsp + 2128]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
pulsarr_env_values ENDP

; pulsarr_env_value(const wchar_t *data_directory, const wchar_t *key, wchar_t *value, size_t cap, bool
; *failed) -> bool
pulsarr_env_value PROC FRAME
    frame_space 72
    .endprolog
    mov      rax, qword ptr [rsp + 112]
    mov      r10, qword ptr [stack_cookie]
    xor      r10, rsp
    mov      qword ptr [rsp + 64], r10
    lea      r10, [rsp + 32]
    mov      qword ptr [r10], rdx
    mov      qword ptr [r10 + 8], r8
    mov      qword ptr [r10 + 16], r9
    mov      qword ptr [r10 + 24], 0
    mov      r8d, 1
    mov      rdx, r10
    mov      r9, rax
    call     pulsarr_env_values
    mov      rcx, qword ptr [rsp + 64]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 72
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 64]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
pulsarr_env_value ENDP

; pulsarr_requires_api_key(const wchar_t *data_directory) -> bool
pulsarr_requires_api_key PROC FRAME
    push_nv  rsi
    frame_space 4176
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 4168], rax
    test     rcx, rcx
    je       L_do_folder_program_data
    mov      r8, rcx
    lea      rcx, [rsp + 72]
    mov      edx, 1024
    call     str_copy
    jmp      L_next
L_do_folder_program_data:
    lea      rsi, [rsp + 2120]
    mov      edx, 1024
    mov      rcx, rsi
    call     folder_program_data
    lea      r9, [s_pulsarr]
    lea      rcx, [rsp + 72]
    mov      edx, 1024
    mov      r8, rsi
    call     path_join
L_next:
    lea      rax, [s_authenticationmethod]
    lea      rdx, [rsp + 40]
    mov      qword ptr [rdx], rax
    lea      rax, [rsp + 2120]
    mov      qword ptr [rdx + 8], rax
    mov      qword ptr [rdx + 16], 64
    mov      qword ptr [rdx + 24], 0
    lea      rcx, [rsp + 72]
    lea      rsi, [rsp + 39]
    mov      r8d, 1
    mov      r9, rsi
    call     pulsarr_env_values
    mov      al, 1
    ; Pulsarr requires sign-in unless its .env says otherwise.
    cmp      byte ptr [rsi], 0
    jne      L_branch
    lea      rdx, [s_disabled]
    lea      rcx, [rsp + 2120]
    call     wide_compare
    test     eax, eax
    je       L_next_2
    lea      rdx, [s_requiredexceptlocal]
    lea      rcx, [rsp + 2120]
    call     wide_compare
    test     eax, eax
    setne    al
    jmp      L_branch
L_next_2:
    xor      eax, eax
L_branch:
    mov      rcx, qword ptr [rsp + 4168]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 4176
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 4168]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
pulsarr_requires_api_key ENDP

; discover_pulsarr_api_key(const wchar_t *data_directory, KeyDiscovery *out)
discover_pulsarr_api_key PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 10656
    .endprolog
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 10648], rax
    mov      r8d, 4250
    mov      rcx, rdx
    xor      edx, edx
    call     fill_bytes
    test     rdi, rdi
    je       L_do_folder_program_data
    lea      rcx, [rsp + 8600]
    mov      edx, 1024
    mov      r8, rdi
    call     str_copy
    jmp      L_do_dir_exists
L_do_folder_program_data:
    lea      rdi, [rsp + 40]
    mov      edx, 1024
    mov      rcx, rdi
    call     folder_program_data
    lea      r9, [s_pulsarr]
    lea      rcx, [rsp + 8600]
    mov      edx, 1024
    mov      r8, rdi
    call     path_join
L_do_dir_exists:
    lea      rcx, [rsp + 8600]
    call     dir_exists
    test     al, al
    je       L_branch
    xorps    xmm0, xmm0
    lea      r14, [rsp + 4368]
    movaps   xmmword ptr [r14 + 112], xmm0
    movaps   xmmword ptr [r14 + 96], xmm0
    movaps   xmmword ptr [r14 + 80], xmm0
    movaps   xmmword ptr [r14 + 64], xmm0
    movaps   xmmword ptr [r14 + 48], xmm0
    movaps   xmmword ptr [r14 + 32], xmm0
    movaps   xmmword ptr [r14 + 16], xmm0
    movaps   xmmword ptr [r14], xmm0
    xor      r15d, r15d
    lea      rdi, [rsp + 2320]
    mov      r8d, 2048
    mov      rcx, rdi
    xor      edx, edx
    call     fill_bytes
    lea      rax, [s_dbtype]
    lea      rbx, [rsp + 2256]
    mov      qword ptr [rbx], rax
    mov      qword ptr [rbx + 8], r14
    mov      qword ptr [rbx + 16], 64
    mov      qword ptr [rbx + 24], r15
    lea      rax, [s_dbpath]
    mov      qword ptr [rbx + 32], rax
    mov      qword ptr [rbx + 40], rdi
    mov      qword ptr [rbx + 48], 1024
    mov      qword ptr [rbx + 56], r15
    lea      rcx, [rsp + 8600]
    lea      r9, [rsp + 39]
    mov      r8d, 2
    mov      rdx, rbx
    call     pulsarr_env_values
    cmp      byte ptr [rbx + 24], 1
    jne      L_do_path_is_absolute
    lea      rdx, [s_postgres]
    lea      rcx, [rsp + 4368]
    call     str_ieq
    test     al, al
    je       L_do_path_is_absolute
    lea      rdx, [s_pulsarr_keeps_its_settings_in_postgresql_so_its]
    jmp      L_do_missing_key
L_branch:
    lea      rdx, [s_pulsarr_s_data_folder_was_not_found_on_this_pc]
    jmp      L_do_missing_key
L_do_path_is_absolute:
    mov      bl, byte ptr [rsp + 39]
    test     bl, bl
    jne      L_do_path_join
    cmp      byte ptr [rsp + 2312], 0
    je       L_do_path_join
    lea      rcx, [rsp + 2320]
    call     path_is_absolute
    test     al, al
    je       L_do_path_join
    lea      rcx, [rsp + 6552]
    lea      r8, [rsp + 2320]
    mov      edx, 1024
    call     str_copy
    jmp      L_do_file_exists
L_do_path_join:
    lea      r9, [s_db]
    lea      rdi, [rsp + 4504]
    lea      r8, [rsp + 8600]
    mov      edx, 1024
    mov      rcx, rdi
    call     path_join
    lea      r9, [s_pulsarr_db]
    lea      rcx, [rsp + 6552]
    mov      edx, 1024
    mov      r8, rdi
    call     path_join
    test     bl, bl
    je       L_do_file_exists
    ; Database and file errors can include paths, so only a general message is shown.
    lea      rdx, [s_could_not_read_pulsarr_s_database_on_this_pc_tr]
    jmp      L_do_missing_key
L_do_file_exists:
    lea      rcx, [rsp + 6552]
    call     file_exists
    test     al, al
    je       L_next
    lea      rdi, [rsp + 40]
    mov      r8d, 2216
    mov      rcx, rdi
    xor      edx, edx
    call     fill_bytes
    lea      rcx, [rsp + 6552]
    mov      rdx, rdi
    call     read_active_api_key
    mov      ebx, eax
    mov      rcx, rdi
    call     str_trim
    test     ebx, ebx
    js       L_branch_4
    je       L_next_2
    cmp      word ptr [rsp + 40], 0
    je       L_next_2
    lea      rcx, [rsp + 40]
    call     wide_length
    cmp      rax, 1024
    ja       L_branch_2
    lea      rcx, [rsp + 40]
    call     str_has_control
    test     al, al
    je       L_do_str_copy
L_branch_2:
    lea      rdx, [s_pulsarr_s_saved_api_key_could_not_be_read_safel]
    jmp      L_do_missing_key_2
L_next:
    lea      rdx, [s_pulsarr_s_database_was_not_found_on_this_pc_sta]
L_do_missing_key:
    mov      rcx, rsi
    call     missing_key
L_branch_3:
    mov      rax, qword ptr [rsp + 10648]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 10656
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_branch_4:
    lea      rdx, [s_could_not_read_pulsarr_s_database_on_this_pc_tr]
    jmp      L_do_missing_key_2
L_next_2:
    lea      rdx, [s_pulsarr_does_not_have_an_api_key_yet_in_pulsarr]
L_do_missing_key_2:
    mov      rcx, rsi
    call     missing_key
L_do_fill_bytes:
    lea      rcx, [rsp + 40]
    mov      r8d, 2216
    xor      edx, edx
    call     fill_bytes
    jmp      L_branch_3
L_do_str_copy:
    mov      byte ptr [rsi], 1
    lea      rcx, [rsi + 2]
    lea      r8, [rsp + 40]
    mov      edx, KEY_CHARS
    call     str_copy
    add      rsi, 2202
    lea      r8, [s_pulsarr_s_api_key_was_found_on_this_pc_and_save]
    mov      edx, 1024
    mov      rcx, rsi
    call     str_copy
    jmp      L_do_fill_bytes
L_cookie_error:
    mov      rcx, qword ptr [rsp + 10648]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
discover_pulsarr_api_key ENDP

; read_active_api_key(const wchar_t *database_path, wchar_t *key, size_t cap) -> int
read_active_api_key PROC PRIVATE FRAME
    ; Read-only access to Pulsarr's SQLite database through the SQLite library built into Windows. Returns 1 with
    ; the key, 0 when there is no key, -1 when the database cannot be read.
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
    mov      rdi, rdx
    mov      rbx, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 112], rax
    lea      rcx, [s_winsqlite3_dll]
    xor      edx, edx
    mov      r8d, 2048
    call     qword ptr [__imp_LoadLibraryExW]
    test     rax, rax
    je       L_next
    mov      rsi, rax
    mov      qword ptr [rsp + 80], rbx
    mov      qword ptr [rsp + 56], rdi
    lea      rdx, [a_sqlite3_open_v2]
    mov      r12, qword ptr [__imp_GetProcAddress]
    mov      rcx, rax
    call     r12
    mov      r14, rax
    lea      rdx, [a_sqlite3_busy_timeout]
    mov      rcx, rsi
    call     r12
    mov      qword ptr [rsp + 88], rax
    lea      rdx, [a_sqlite3_prepare_v2]
    mov      rcx, rsi
    call     r12
    mov      rbx, rax
    lea      rdx, [a_sqlite3_step]
    mov      rcx, rsi
    call     r12
    mov      rdi, rax
    lea      rdx, [a_sqlite3_column_text]
    mov      rcx, rsi
    call     r12
    mov      rbp, rax
    lea      rdx, [a_sqlite3_column_bytes]
    mov      rcx, rsi
    call     r12
    mov      r15, rax
    lea      rdx, [a_sqlite3_finalize]
    mov      rcx, rsi
    call     r12
    mov      r13, rax
    lea      rdx, [a_sqlite3_close_v2]
    mov      rcx, rsi
    call     r12
    mov      rdx, qword ptr [rsp + 88]
    mov      qword ptr [rsp + 64], r13
    movq     xmm0, r13
    movq     xmm1, rax
    punpcklqdq xmm0, xmm1
    movq     xmm1, rbp
    movq     xmm2, r15
    punpcklqdq xmm1, xmm2
    movq     xmm2, rbx
    movq     xmm3, rdi
    punpcklqdq xmm2, xmm3
    mov      qword ptr [rsp + 72], r14
    movq     xmm3, r14
    movq     xmm4, rdx
    punpcklqdq xmm3, xmm4
    pxor     xmm4, xmm4
    pcmpeqd  xmm3, xmm4
    pshufd   xmm5, xmm3, 177
    pand     xmm5, xmm3
    pcmpeqd  xmm2, xmm4
    pshufd   xmm3, xmm2, 177
    pand     xmm3, xmm2
    packssdw xmm5, xmm3
    pcmpeqd  xmm1, xmm4
    pshufd   xmm2, xmm1, 177
    pand     xmm2, xmm1
    pcmpeqd  xmm0, xmm4
    pshufd   xmm1, xmm0, 177
    pand     xmm1, xmm0
    packssdw xmm2, xmm1
    packssdw xmm5, xmm2
    pmovmskb ecx, xmm5
    mov      r12d, -1
    test     ecx, 43690
    jne      L_do_FreeLibrary
    mov      r14, rdx
    mov      qword ptr [rsp + 40], r15
    mov      qword ptr [rsp + 48], rax
    xor      eax, eax
    lea      r12, [rsp + 104]
    mov      qword ptr [r12], rax
    mov      qword ptr [rsp + 96], rax
    mov      rcx, qword ptr [rsp + 80]
    xor      edx, edx
    call     wide_to_utf8
    mov      r15, rax
    mov      rcx, rax
    mov      rdx, r12
    mov      r8d, 1
    xor      r9d, r9d
    call     qword ptr [rsp + 72]
    mov      r12d, -1
    test     eax, eax
    mov      r13, qword ptr [rsp + 64]
    jne      L_test_statement
    mov      rcx, qword ptr [rsp + 104]
    mov      edx, 3000
    call     r14
    mov      rcx, qword ptr [rsp + 104]
    mov      qword ptr [rsp + 32], 0
    lea      rdx, [read_active_api_key_query]
    mov      r12d, -1
    lea      r9, [rsp + 96]
    mov      r8d, -1
    call     rbx
    test     eax, eax
    je       L_branch_2
L_test_statement:
    mov      rcx, qword ptr [rsp + 96]
    test     rcx, rcx
    je       L_test_database
    call     r13
L_test_database:
    mov      rcx, qword ptr [rsp + 104]
    test     rcx, rcx
    je       L_do_xfree
    call     qword ptr [rsp + 48]
L_do_xfree:
    mov      rcx, r15
    call     xfree
L_do_FreeLibrary:
    mov      rcx, rsi
    call     qword ptr [__imp_FreeLibrary]
    jmp      L_branch
L_next:
    mov      r12d, -1
L_branch:
    mov      rax, qword ptr [rsp + 112]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, r12d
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
L_branch_2:
    mov      rcx, qword ptr [rsp + 96]
    call     rdi
    cmp      eax, 101
    je       L_test_stepped_done
    cmp      eax, 100
    jne      L_test_statement
    mov      rcx, qword ptr [rsp + 96]
    xor      r12d, r12d
    xor      edx, edx
    call     rbp
    test     rax, rax
    je       L_test_statement
    mov      rdi, rax
    mov      rcx, qword ptr [rsp + 96]
    xor      edx, edx
    call     qword ptr [rsp + 40]
    mov      rcx, rdi
    mov      edx, eax
    call     utf8_to_wide
    mov      rdi, rax
    mov      rcx, rax
    call     wide_length
    mov      rbx, rax
    mov      edx, 1108
    mov      r14, qword ptr [rsp + 56]
    mov      rcx, r14
    mov      r8, rdi
    call     str_copy
    ; A key too long for the buffer is reported as unreadable by the caller.
    cmp      rbx, 1108
    jb       L_do_fill_bytes
    xor      eax, eax
L_branch_3:
    mov      word ptr [r14 + 2*rax], 120
    inc      rax
    cmp      rax, 1107
    jne      L_branch_3
L_do_fill_bytes:
    add      rbx, rbx
    mov      rcx, rdi
    xor      edx, edx
    mov      r8, rbx
    call     fill_bytes
    mov      rcx, rdi
    call     xfree
    mov      r12d, 1
    jmp      L_test_statement
L_test_stepped_done:
    xor      r12d, r12d
    jmp      L_test_statement
L_cookie_error:
    mov      rcx, qword ptr [rsp + 112]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
read_active_api_key ENDP

; evaluate_pulsarr_setup(bool registered, const wchar_t *expected_executable, bool executable_exists, bool
; service_exists, const wchar_t *service_command, const wchar_t *selected_tasks, PulsarrSetup *out)
evaluate_pulsarr_setup PROC FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 2096
    .endprolog
    mov      ebx, r9d
    mov      ebp, r8d
    mov      rdi, rdx
    mov      r14d, ecx
    mov      rsi, qword ptr [rsp + 2192]
    mov      rax, qword ptr [rsp + 2176]
    mov      rcx, qword ptr [stack_cookie]
    xor      rcx, rsp
    mov      qword ptr [rsp + 2088], rcx
    mov      byte ptr [rsi], 0
    test     rax, rax
    lea      rcx, [s_empty]
    cmovne   rcx, rax
    lea      rdx, [rsp + 40]
    call     executable_from_command
    and      bl, bpl
    and      bl, r14b
    lea      rax, [s_pulsarr_is_installed_but_its_windows_service_wa]
    lea      rcx, [s_pulsarr_s_windows_installation_was_found_but_it]
    test     bpl, bpl
    cmovne   rcx, rax
    lea      r8, [s_pulsarr_s_official_windows_installation_was_not]
    test     r14b, r14b
    cmovne   r8, rcx
    cmp      bl, 1
    jne      L_do_str_copy
    lea      rdx, [rsp + 40]
    mov      rcx, rdi
    call     path_same
    test     al, al
    je       L_branch
    cmp      qword ptr [rsp + 2184], 0
    je       L_next
    mov      byte ptr [rsi], 1
    lea      r8, [s_this_pc_already_meets_the_requirement_pulsarr_i]
    jmp      L_do_str_copy
L_branch:
    lea      r8, [s_pulsarr_s_windows_service_points_to_a_different]
    jmp      L_do_str_copy
L_next:
    lea      r8, [s_pulsarr_s_windows_service_was_found_but_its_sav]
L_do_str_copy:
    add      rsi, 2
    mov      edx, 1024
    mov      rcx, rsi
    call     str_copy
    mov      rax, qword ptr [rsp + 2088]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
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
evaluate_pulsarr_setup ENDP

; executable_from_command(const wchar_t *command, wchar_t *dst, size_t cap)
executable_from_command PROC PRIVATE FRAME
    ; The program path at the start of a command line, or "" when it cannot be told.
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 4144
    .endprolog
    mov      rsi, rdx
    mov      r8, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 4136], rax
    lea      rdi, [rsp + 40]
    mov      edx, 2048
    mov      rcx, rdi
    call     str_copy
    mov      rcx, rdi
    call     str_trim
    mov      word ptr [rsi], 0
    cmp      word ptr [rdi], 34
    jne      L_do_str_ifind
    lea      rbx, [rsp + 42]
    mov      rcx, rbx
    mov      dx, 34
    call     wide_find
    cmp      rax, rbx
    jbe      L_branch
    mov      r14, rax
    mov      r15, -1
    jmp      L_do_str_copy_n
L_do_str_ifind:
    lea      rdx, [s_exe]
    lea      rbx, [rsp + 40]
    mov      rcx, rbx
    call     str_ifind
    test     rax, rax
    je       L_branch
    mov      r14, rax
    movzx    ecx, word ptr [rax + 8]
    mov      r15d, 4
    test     cx, cx
    je       L_do_str_copy_n
    mov      dx, 8
    call     wide_class
    test     eax, eax
    je       L_branch
L_do_str_copy_n:
    sub      r14, rdi
    sar      r14, 1
    add      r14, r15
    mov      edx, 1024
    mov      rcx, rsi
    mov      r8, rbx
    mov      r9, r14
    call     str_copy_n
L_branch:
    mov      rax, qword ptr [rsp + 4136]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 4144
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 4136]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
executable_from_command ENDP

; check_pulsarr_setup(PulsarrSetup *out)
check_pulsarr_setup PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 14408
    .endprolog
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 14400], rax
    mov      bpl, 1
    xor      eax, eax
    lea      r15, [check_pulsarr_setup_hives]
    lea      r12, [check_pulsarr_setup_views]
    lea      r14, [s_software_microsoft_windows_currentversion_unins]
L_test_reg_key_exists_hives_h_p:
    mov      rdi, qword ptr [r15 + 8*rax]
    mov      r13b, 1
    xor      eax, eax
L_do_reg_key_exists:
    mov      ebx, dword ptr [r12 + 4*rax]
    mov      rcx, rdi
    mov      rdx, r14
    mov      r8d, ebx
    call     reg_key_exists
    test     al, al
    jne      L_do_fill_bytes
    mov      eax, 1
    test     r13b, 1
    mov      r13d, 0
    jne      L_do_reg_key_exists
    test     bpl, 1
    mov      ebp, 0
    jne      L_test_reg_key_exists_hives_h_p
    mov      qword ptr [rsp + 48], rsi
    xorps    xmm0, xmm0
    movups   xmmword ptr [rsp + 32], xmm0
    lea      rdx, [s_empty]
    xor      ecx, ecx
    xor      r8d, r8d
    xor      r9d, r9d
    jmp      L_do_evaluate_pulsarr_setup
L_do_fill_bytes:
    lea      rcx, [rsp + 6208]
    mov      r8d, 2048
    xor      edx, edx
    call     fill_bytes
    lea      r14, [rsp + 12352]
    mov      qword ptr [rsp + 32], r14
    mov      qword ptr [rsp + 40], 1024
    lea      rdx, [s_software_microsoft_windows_currentversion_unins]
    lea      r9, [s_installlocation]
    mov      rcx, rdi
    mov      r8d, ebx
    call     reg_read_string
    lea      rdx, [s_quote]
    mov      rcx, r14
    call     str_trim_chars
    cmp      word ptr [r14], 0
    jne      L_do_path_is_absolute
    lea      r14, [rsp + 8256]
    mov      qword ptr [rsp + 32], r14
    mov      qword ptr [rsp + 40], 2048
    lea      rdx, [s_software_microsoft_windows_currentversion_unins]
    lea      r9, [s_uninstallstring]
    mov      rcx, rdi
    mov      r8d, ebx
    call     reg_read_string
    lea      r15, [rsp + 2112]
    mov      rcx, r14
    mov      rdx, r15
    call     executable_from_command
    cmp      word ptr [r15], 0
    je       L_do_path_is_absolute
    lea      rcx, [rsp + 12352]
    lea      r8, [rsp + 2112]
    mov      edx, 1024
    call     path_dirname
L_do_path_is_absolute:
    lea      rcx, [rsp + 12352]
    call     path_is_absolute
    test     al, al
    je       L_do_reg_key_exists_2
    lea      r9, [s_pulsarr_service_exe]
    lea      rcx, [rsp + 6208]
    lea      r8, [rsp + 12352]
    mov      edx, 1024
    call     path_join
L_do_reg_key_exists_2:
    lea      rdx, [s_system_currentcontrolset_services_pulsarr]
    xor      r14d, r14d
    mov      rcx, -2147483646
    xor      r8d, r8d
    call     reg_key_exists
    mov      ebp, eax
    test     al, al
    je       L_do_reg_read_string
    lea      r15, [rsp + 2112]
    mov      qword ptr [rsp + 32], r15
    mov      qword ptr [rsp + 40], 2048
    lea      rdx, [s_system_currentcontrolset_services_pulsarr]
    lea      r9, [s_imagepath]
    xor      r14d, r14d
    mov      rcx, -2147483646
    xor      r8d, r8d
    call     reg_read_string
    test     al, al
    cmovne   r14, r15
L_do_reg_read_string:
    lea      r15, [rsp + 64]
    mov      qword ptr [rsp + 32], r15
    mov      qword ptr [rsp + 40], 1024
    lea      rdx, [s_software_microsoft_windows_currentversion_unins]
    lea      r9, [s_inno_setup_selected_tasks]
    mov      rcx, rdi
    mov      r8d, ebx
    call     reg_read_string
    xor      r8d, r8d
    test     al, al
    cmove    r15, r8
    cmp      word ptr [rsp + 6208], 0
    je       L_next
    lea      rcx, [rsp + 6208]
    call     file_exists
    mov      r8d, eax
L_next:
    mov      qword ptr [rsp + 48], rsi
    mov      qword ptr [rsp + 40], r15
    mov      qword ptr [rsp + 32], r14
    lea      rdx, [rsp + 6208]
    mov      cl, 1
    mov      r9d, ebp
L_do_evaluate_pulsarr_setup:
    call     evaluate_pulsarr_setup
    mov      rax, qword ptr [rsp + 14400]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 14408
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
    mov      rcx, qword ptr [rsp + 14400]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
check_pulsarr_setup ENDP

END
