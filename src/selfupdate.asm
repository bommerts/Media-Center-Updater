; Find and verify a published updater and hand off to setup.
; Accept a stable release with the expected asset name, host and checksum.
; The final verification keeps setup open for read only through the process launch.
include native.inc

EXTERN app_exe_directory:PROC
EXTERN app_is_development:PROC
EXTERN check_stack_cookie:PROC
EXTERN dir_create:PROC
EXTERN file_hash:PROC
EXTERN files_prune:PROC
EXTERN fill_bytes:PROC
EXTERN http_response_free:PROC
EXTERN http_send:PROC
EXTERN installer_lock:PROC
EXTERN json_free:PROC
EXTERN json_get:PROC
EXTERN json_parse_utf8:PROC
EXTERN json_string:PROC
EXTERN path_change_extension:PROC
EXTERN path_dirname:PROC
EXTERN path_is_absolute:PROC
EXTERN path_join:PROC
EXTERN path_same:PROC
EXTERN probe_stack:PROC
EXTERN proc_install:PROC
EXTERN reg_read_string:PROC
EXTERN str_copy:PROC
EXTERN str_fmt:PROC
EXTERN str_iends:PROC
EXTERN str_ieq:PROC
EXTERN str_istarts:PROC
EXTERN str_trim:PROC
EXTERN str_vfmt:PROC
EXTERN url_format:PROC
EXTERN url_parse:PROC
EXTERN url_resolve:PROC
EXTERN version_compare:PROC
EXTERN version_parse:PROC
EXTERN wide_compare:PROC
EXTERN wide_find:PROC
EXTERN wide_length:PROC
EXTERN wide_ncompare:PROC
EXTERN wide_nlength:PROC
EXTERN wide_search:PROC
EXTERN xalloc:PROC
EXTERN xfree:PROC
EXTERN __imp_CharUpperW:QWORD
EXTERN __imp_CloseHandle:QWORD
EXTERN __imp_CreateFileW:QWORD
EXTERN __imp_DeleteFileW:QWORD
EXTERN __imp_GetTickCount64:QWORD
EXTERN stack_cookie:QWORD

.const
align 8
s_installlocation LABEL BYTE
    wide     "InstallLocation"
    dw       0
align 16
s_software_microsoft_windows_currentversion_unins LABEL BYTE
    wide     "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\{6F1B8C2E-4A3D-4E8B-9C71-2D5A0E7F3B94}_is1"
    dw       0
align 8
s_https LABEL BYTE
    wide     "https"
    dw       0
align 16
s_https_github_com_bommerts_media_center_updater LABEL BYTE
    wide     "https://github.com/bommerts/Media-Center-Updater/releases/download/"
    dw       0
align 8
s_setup_exe LABEL BYTE
    wide     "-Setup.exe"
    dw       0
align 4
s_punctuation LABEL BYTE
    wide     "/."
    dw       0
align 16
s_this_app_s_own_version_could_not_be_read LABEL BYTE
    wide     "This app's own version could not be read."
    dw       0
align 8
s_prerelease LABEL BYTE
    wide     "prerelease"
    dw       0
align 8
s_draft LABEL BYTE
    wide     "draft"
    dw       0
align 16
s_github_did_not_return_a_stable_release LABEL BYTE
    wide     "GitHub did not return a stable release."
    dw       0
align 8
s_tag_name LABEL BYTE
    wide     "tag_name"
    dw       0
align 8
s_the_release_tag_is_too_long LABEL BYTE
    wide     "The release tag is too long."
    dw       0
align 16
s_the_latest_release_has_a_version_that_could_not LABEL BYTE
    wide     "The latest release has a version that could not be compared."
    dw       0
align 16
s_mediacenterupdater_s_setup_exe LABEL BYTE
    wide     "MediaCenterUpdater-%s-Setup.exe"
    dw       0
align 8
s_assets LABEL BYTE
    wide     "assets"
    dw       0
align 16
s_the_latest_release_has_no_setup_program LABEL BYTE
    wide     "The latest release has no setup program."
    dw       0
align 8
s_name LABEL BYTE
    wide     "name"
    dw       0
align 8
s_digest LABEL BYTE
    wide     "digest"
    dw       0
align 8
s_browser_download_url LABEL BYTE
    wide     "browser_download_url"
    dw       0
align 8
s_sha256 LABEL BYTE
    wide     "sha256:"
    dw       0
align 16
s_the_release_did_not_include_a_sha_256_checksum LABEL BYTE
    wide     "The release did not include a SHA-256 checksum, so it cannot be installed automatically."
    dw       0
align 16
s_the_release_s_setup_program_has_an_unexpected_d LABEL BYTE
    wide     "The release's setup program has an unexpected download address."
    dw       0
align 16
s_the_latest_release_version_s_has_no_s LABEL BYTE
    wide     "The latest release (version %s) has no %s."
    dw       0
align 16
s_https_api_github_com_repos_bommerts_media_cente LABEL BYTE
    wide     "https://api.github.com/repos/bommerts/Media-Center-Updater/releases/latest"
    dw       0
align 16
s_accept_application_vnd_github_json LABEL BYTE
    wide     "Accept: application/vnd.github+json"
    dw       cr_ch, lf_ch, 0
align 16
s_github_did_not_respond_in_time LABEL BYTE
    wide     "GitHub did not respond in time."
    dw       0
align 4
s_s LABEL BYTE
    wide     "%s"
    dw       0
align 16
s_github_returned_http_d_while_checking_for_a_new LABEL BYTE
    wide     "GitHub returned HTTP %d while checking for a new version."
    dw       0
align 16
s_github_s_answer_could_not_be_read LABEL BYTE
    wide     "GitHub's answer could not be read."
    dw       0
align 8
s_appupdates LABEL BYTE
    wide     "AppUpdates"
    dw       0
align 16
s_the_download_folder_could_not_be_created LABEL BYTE
    wide     "The download folder could not be created."
    dw       0
align 8
s_exe LABEL BYTE
    wide     "*.exe"
    dw       0
align 16
s_the_setup_program_is_larger_than_expected LABEL BYTE
    wide     "The setup program is larger than expected."
    dw       0
align 16
s_the_setup_program_could_not_be_saved LABEL BYTE
    wide     "The setup program could not be saved."
    dw       0
align 8
s_the_download_took_too_long LABEL BYTE
    wide     "The download took too long."
    dw       0
align 16
s_the_download_redirect_had_no_destination LABEL BYTE
    wide     "The download redirect had no destination."
    dw       0
align 8
s_githubusercontent_com LABEL BYTE
    wide     ".githubusercontent.com"
    dw       0
align 16
s_github_redirected_the_download_to_an_unexpected LABEL BYTE
    wide     "GitHub redirected the download to an unexpected address."
    dw       0
align 16
s_the_download_failed_with_http_d LABEL BYTE
    wide     "The download failed with HTTP %d."
    dw       0
align 16
s_the_download_redirected_too_many_times LABEL BYTE
    wide     "The download redirected too many times."
    dw       0
align 16
s_the_downloaded_setup_program_could_not_be_read LABEL BYTE
    wide     "The downloaded setup program could not be read."
    dw       0
align 16
s_the_downloaded_setup_program_did_not_match_the LABEL BYTE
    wide     "The downloaded setup program did not match the release checksum. It was not run."
    dw       0
align 8
s_log LABEL BYTE
    wide     "*.log"
    dw       0
align 16
s_development_copies_cannot_install_updates LABEL BYTE
    wide     "Development copies cannot install updates."
    dw       0
align 16
s_invalid_setup_path_or_checksum LABEL BYTE
    wide     "Invalid setup path or checksum."
    dw       0
align 16
s_another_installation_may_still_be_running_try_a LABEL BYTE
    wide     "Another installation may still be running. Try again later."
    dw       0
align 16
s_the_setup_program_could_not_be_verified_again_i LABEL BYTE
    wide     "The setup program could not be verified again. It was not run."
    dw       0
align 8
s_log_2 LABEL BYTE
    wide     ".log"
    dw       0
align 8
s_log_s LABEL BYTE
    wide     "/LOG=%s"
    dw       0
align 8
s_verysilent LABEL BYTE
    wide     "/VERYSILENT"
    dw       0
align 8
s_silent LABEL BYTE
    wide     "/SILENT"
    dw       0
align 8
s_suppressmsgboxes LABEL BYTE
    wide     "/SUPPRESSMSGBOXES"
    dw       0
align 8
s_norestart LABEL BYTE
    wide     "/NORESTART"
    dw       0
align 8
s_sp LABEL BYTE
    wide     "/SP-"
    dw       0
align 8
s_relaunch_tray LABEL BYTE
    wide     "/RELAUNCH=tray"
    dw       0
align 8
s_relaunch_window LABEL BYTE
    wide     "/RELAUNCH=window"
    dw       0
align 16
s_github_could_not_be_reached_check_the_network_c LABEL BYTE
    wide     "GitHub could not be reached. Check the network connection."
    dw       0

.data
align 4
self_update_is_installed_copy_cached LABEL BYTE
    dd       0FFFFFFFFh

.data?
align 8
setup_lock db 8 dup(?)
align 8
setup_file db 8 dup(?)
align 16
setup_path db 2048 dup(?)
align 1
setup_in_tray db 1 dup(?)

.code

; self_update_may_install(const AppSettings *settings, bool automatic) -> bool
self_update_may_install PROC FRAME
    push_nv  rsi
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      ebx, edx
    mov      rsi, rcx
    call     app_is_development
    xor      bl, 1
    or       bl, al
    je       L_branch
    xor      al, 1
    jmp      L_return
L_branch:
    cmp      byte ptr [rsi + 112], 1
    jne      L_next
    mov      al, byte ptr [rsi + 113]
    jmp      L_return
L_next:
    xor      eax, eax
L_return:
    add      rsp, 40
    pop      rbx
    pop      rsi
    ret
self_update_may_install ENDP

; self_update_is_installed_copy(void) -> bool
self_update_is_installed_copy PROC FRAME
    frame_space 4152
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 4144], rax
    call     app_is_development
    test     al, al
    je       L_do_app_exe_directory
    xor      eax, eax
    jmp      L_branch
L_do_app_exe_directory:
    mov      eax, dword ptr [self_update_is_installed_copy_cached]
    test     eax, eax
    jns      L_return_cached_1_2
    lea      rcx, [rsp + 48]
    mov      edx, 1024
    call     app_exe_directory
    lea      rax, [rsp + 2096]
    mov      qword ptr [rsp + 32], rax
    mov      qword ptr [rsp + 40], 1024
    lea      rdx, [s_software_microsoft_windows_currentversion_unins]
    lea      r9, [s_installlocation]
    mov      rcx, -2147483646
    mov      r8d, 256
    call     reg_read_string
    xor      ecx, ecx
    test     al, al
    je       L_return_cached_1
    cmp      word ptr [rsp + 2096], 0
    je       L_return_cached_1
    lea      rcx, [rsp + 2096]
    lea      rdx, [rsp + 48]
    call     path_same
    movzx    ecx, al
L_return_cached_1:
    xchg     dword ptr [self_update_is_installed_copy_cached], ecx
L_return_cached_1_2:
    mov      eax, dword ptr [self_update_is_installed_copy_cached]
    cmp      eax, 1
    sete     al
L_branch:
    mov      rcx, qword ptr [rsp + 4144]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 4152
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 4144]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
self_update_is_installed_copy ENDP

; self_update_is_allowed_download(const wchar_t *text) -> bool
self_update_is_allowed_download PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rbx, rcx
    mov      ecx, URL_BYTES
    call     xalloc
    mov      rdi, rax
    mov      rsi, rax
    mov      rcx, rbx
    mov      rdx, rax
    call     url_parse
    test     al, al
    je       L_next
    lea      rdx, [s_https]
    mov      rcx, rsi
    call     wide_compare
    test     eax, eax
    jne      L_next
    cmp      word ptr [rsi + 32], 0
    jne      L_next
    lea      rdx, [s_https_github_com_bommerts_media_center_updater]
    mov      rcx, rbx
    call     str_istarts
    test     al, al
    je       L_next
    add      rdi, 1060
    lea      rdx, [s_setup_exe]
    mov      rcx, rdi
    call     str_iends
    test     al, al
    je       L_next
    lea      rdx, [s_punctuation]
    mov      rcx, rdi
    call     wide_search
    test     rax, rax
    je       L_do_wide_find
L_next:
    xor      edi, edi
L_do_xfree:
    mov      rcx, rsi
    call     xfree
    mov      eax, edi
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_do_wide_find:
    mov      rcx, rdi
    mov      dx, 37
    call     wide_find
    test     rax, rax
    sete     dil
    jmp      L_do_xfree
self_update_is_allowed_download ENDP

; self_update_parse_release(const JsonValue *release, const wchar_t *current_version, SelfUpdateInfo *info,
; wchar_t *error, size_t error_cap) -> SelfUpdateCheck
self_update_parse_release PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 600
    .endprolog
    mov      rbx, r9
    mov      rsi, r8
    mov      rax, rdx
    mov      r15, rcx
    mov      rdi, qword ptr [rsp + 704]
    mov      rcx, qword ptr [stack_cookie]
    xor      rcx, rsp
    mov      qword ptr [rsp + 592], rcx
    lea      rdx, [rsp + 576]
    mov      rcx, rax
    call     version_parse
    test     al, al
    je       L_test_version_parse_current_ve
    lea      rdx, [s_prerelease]
    mov      rcx, r15
    call     json_get
    mov      r14, rax
    lea      rdx, [s_draft]
    mov      rcx, r15
    call     json_get
    test     r14, r14
    setne    cl
    test     rax, rax
    setne    dl
    and      dl, cl
    cmp      dl, 1
    jne      L_next
    cmp      dword ptr [r14], 1
    jne      L_next
    cmp      dword ptr [rax], 1
    jne      L_next
    lea      rdx, [s_tag_name]
    mov      rcx, r15
    call     json_string
    mov      r14, rax
    mov      edx, 96
    mov      rcx, rax
    call     wide_nlength
    cmp      rax, 96
    jne      L_do_str_copy
    lea      r8, [s_the_release_tag_is_too_long]
    jmp      L_do_release_error
L_test_version_parse_current_ve:
    lea      r8, [s_this_app_s_own_version_could_not_be_read]
    jmp      L_do_release_error
L_next:
    lea      r8, [s_github_did_not_return_a_stable_release]
L_do_release_error:
    mov      rcx, rbx
    mov      rdx, rdi
    call     release_error
L_next_2:
    mov      eax, 2
L_branch:
    mov      rcx, qword ptr [rsp + 592]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 600
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_do_str_copy:
    lea      r12, [rsp + 368]
    mov      edx, 96
    mov      rcx, r12
    mov      r8, r14
    call     str_copy
    mov      rcx, r12
    call     str_trim
    lea      r14, [rsp + 366]
L_do_version_parse:
    cmp      word ptr [r14 + 2], 118
    lea      r14, [r14 + 2]
    je       L_do_version_parse
    lea      rdx, [rsp + 560]
    mov      rcx, r14
    call     version_parse
    test     al, al
    je       L_test_version_parse_version_la
    lea      rcx, [rsp + 560]
    lea      rdx, [rsp + 576]
    call     version_compare
    test     eax, eax
    jle      L_test_version_compare_latest_c
    lea      r8, [s_mediacenterupdater_s_setup_exe]
    lea      r12, [rsp + 48]
    mov      edx, 160
    mov      rcx, r12
    mov      r9, r14
    call     str_fmt
    lea      rdx, [s_assets]
    mov      rcx, r15
    call     json_get
    test     rax, rax
    je       L_test_assets_assets_kind_json
    cmp      dword ptr [rax], 5
    jne      L_test_assets_assets_kind_json
    mov      r13, qword ptr [rax + 24]
    test     r13, r13
    je       L_do_release_error_2
    lea      r15, [s_name]
    lea      rbp, [rsp + 48]
L_do_json_string:
    mov      rcx, r13
    mov      rdx, r15
    call     json_string
    mov      rcx, rax
    mov      rdx, rbp
    call     wide_compare
    test     eax, eax
    je       L_do_json_string_2
    mov      r13, qword ptr [r13 + 32]
    test     r13, r13
    jne      L_do_json_string
L_do_release_error_2:
    mov      qword ptr [rsp + 32], r12
    lea      r8, [s_the_latest_release_version_s_has_no_s]
    mov      rcx, rbx
    mov      rdx, rdi
    mov      r9, r14
    call     release_error
    jmp      L_next_2
L_test_version_parse_version_la:
    lea      r8, [s_the_latest_release_has_a_version_that_could_not]
    jmp      L_do_release_error
L_test_assets_assets_kind_json:
    lea      r8, [s_the_latest_release_has_no_setup_program]
    jmp      L_do_release_error
L_test_version_compare_latest_c:
    xor      eax, eax
    jmp      L_branch
L_do_json_string_2:
    lea      rdx, [s_digest]
    mov      rcx, r13
    call     json_string
    mov      r15, rax
    lea      rdx, [s_browser_download_url]
    mov      rcx, r13
    call     json_string
    mov      r12, rax
    lea      rdx, [s_sha256]
    mov      r8d, 7
    mov      rcx, r15
    call     wide_ncompare
    test     eax, eax
    jne      L_branch_2
    add      r15, 14
    mov      rcx, r15
    call     is_hex64
    test     al, al
    je       L_branch_2
    mov      edx, URL_CHARS
    mov      rcx, r12
    call     wide_nlength
    cmp      rax, URL_CHARS
    je       L_branch_3
    mov      rcx, r12
    call     self_update_is_allowed_download
    test     al, al
    je       L_branch_3
    mov      r8d, 4520
    mov      rcx, rsi
    xor      edx, edx
    call     fill_bytes
    mov      edx, 96
    mov      rcx, rsi
    mov      r8, r14
    call     str_copy
    lea      rcx, [rsi + 192]
    mov      edx, URL_CHARS
    mov      r8, r12
    call     str_copy
    add      rsi, 4360
    mov      edx, 80
    mov      rcx, rsi
    mov      r8, r15
    call     str_copy
    mov      rcx, rsi
    call     qword ptr [__imp_CharUpperW]
    mov      eax, 1
    jmp      L_branch
L_branch_2:
    lea      r8, [s_the_release_did_not_include_a_sha_256_checksum]
    jmp      L_do_release_error
L_branch_3:
    lea      r8, [s_the_release_s_setup_program_has_an_unexpected_d]
    jmp      L_do_release_error
L_cookie_error:
    mov      rcx, qword ptr [rsp + 592]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
self_update_parse_release ENDP

; release_error(wchar_t *error, size_t cap, const wchar_t *format, ...) -> SelfUpdateCheck
release_error PROC PRIVATE FRAME
    frame_space 56
    .endprolog
    lea      rax, [rsp + 88]
    mov      qword ptr [rax], r9
    mov      r9, qword ptr [stack_cookie]
    xor      r9, rsp
    mov      qword ptr [rsp + 48], r9
    mov      qword ptr [rsp + 40], rax
    mov      r9, rax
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
release_error ENDP

; is_hex64(const wchar_t *text) -> bool
is_hex64 PROC PRIVATE FRAME
    push_nv  rsi
    frame_space 32
    .endprolog
    mov      rsi, rcx
    call     wide_length
    cmp      rax, 64
    jne      L_next
    movzx    eax, word ptr [rsi]
    test     ax, ax
    je       L_branch
    add      rsi, 2
    mov      rcx, 3F0000003Fh
L_test_text_l_0_text_l_9:
    lea      edx, [rax - 48]
    cmp      dx, 10
    jb       L_loop_text_text
    movzx    edx, ax
    xor      eax, eax
    add      edx, -65
    cmp      edx, 37
    ja       L_return
    bt       rcx, rdx
    jae      L_return
L_loop_text_text:
    movzx    eax, word ptr [rsi]
    add      rsi, 2
    test     ax, ax
    jne      L_test_text_l_0_text_l_9
L_branch:
    mov      al, 1
    jmp      L_return
L_next:
    xor      eax, eax
L_return:
    add      rsp, 32
    pop      rsi
    ret
is_hex64 ENDP

; self_update_check(HttpSendFn send, void *send_context, const wchar_t *current_version, SelfUpdateInfo *info,
; wchar_t *error, size_t error_cap) -> SelfUpdateCheck
self_update_check PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 4336
    .endprolog
    mov      rbx, r9
    mov      r14, r8
    mov      rax, rdx
    mov      rdi, qword ptr [rsp + 4424]
    mov      rsi, qword ptr [rsp + 4416]
    mov      rdx, qword ptr [stack_cookie]
    xor      rdx, rsp
    mov      qword ptr [rsp + 4328], rdx
    xorps    xmm0, xmm0
    lea      rdx, [rsp + 48]
    movaps   xmmword ptr [rdx + 64], xmm0
    movaps   xmmword ptr [rdx + 48], xmm0
    movaps   xmmword ptr [rdx + 32], xmm0
    movaps   xmmword ptr [rdx + 16], xmm0
    movaps   xmmword ptr [rdx], xmm0
    lea      r8, [s_https_api_github_com_repos_bommerts_media_cente]
    mov      qword ptr [rdx + 8], r8
    lea      r8, [s_accept_application_vnd_github_json]
    mov      qword ptr [rdx + 16], r8
    mov      dword ptr [rdx + 40], 60000
    test     rcx, rcx
    lea      r9, [http_send]
    cmovne   r9, rcx
    lea      r8, [rsp + 128]
    mov      rcx, rax
    call     r9
    test     eax, eax
    je       L_do_release_error
    cmp      eax, 2
    lea      rax, [s_github_did_not_respond_in_time]
    lea      r9, [s_github_could_not_be_reached_check_the_network_c]
    cmove    r9, rax
    lea      r8, [s_s]
    mov      rcx, rsi
    mov      rdx, rdi
    call     release_error
    mov      esi, 2
    jmp      L_branch
L_do_release_error:
    mov      r9d, dword ptr [rsp + 128]
    lea      eax, [r9 - 300]
    cmp      eax, -101
    ja       L_do_json_parse_utf8
    lea      r8, [s_github_returned_http_d_while_checking_for_a_new]
    mov      rcx, rsi
    mov      rdx, rdi
    call     release_error
    mov      esi, 2
    jmp      L_do_http_response_free
L_do_json_parse_utf8:
    mov      rcx, qword ptr [rsp + 4304]
    mov      rdx, qword ptr [rsp + 4312]
    call     json_parse_utf8
    mov      r15, rax
    test     rax, rax
    je       L_do_release_error_2
    mov      rcx, qword ptr [r15]
    mov      qword ptr [rsp + 32], rdi
    mov      rdx, r14
    mov      r8, rbx
    mov      r9, rsi
    call     self_update_parse_release
    mov      esi, eax
    jmp      L_do_json_free
L_do_release_error_2:
    lea      r8, [s_github_s_answer_could_not_be_read]
    mov      rcx, rsi
    mov      rdx, rdi
    call     release_error
    mov      esi, 2
L_do_json_free:
    mov      rcx, r15
    call     json_free
L_do_http_response_free:
    lea      rcx, [rsp + 128]
    call     http_response_free
L_branch:
    mov      rax, qword ptr [rsp + 4328]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, esi
    add      rsp, 4336
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 4328]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
self_update_check ENDP

; self_update_download(HttpSendFn send, void *send_context, const SelfUpdateInfo *info, const wchar_t
; *data_directory, wchar_t *file, size_t file_cap, wchar_t *error, size_t error_cap) -> bool
self_update_download PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 8808
    movaps   xmmword ptr [rsp + 8784], xmm6
    .savexmm128 xmm6, 8784
    .endprolog
    mov      rax, r9
    mov      r13, r8
    mov      r12, rdx
    mov      rdi, rcx
    mov      rbx, qword ptr [rsp + 8936]
    mov      r15, qword ptr [rsp + 8928]
    mov      rcx, qword ptr [stack_cookie]
    xor      rcx, rsp
    mov      qword ptr [rsp + 8776], rcx
    lea      r9, [s_appupdates]
    lea      rsi, [rsp + 6728]
    mov      edx, 1024
    mov      rcx, rsi
    mov      r8, rax
    call     path_join
    mov      rcx, rsi
    call     dir_create
    test     al, al
    je       L_do_str_copy_2
    ; Only keep the setup program for this attempt.
    lea      rdx, [s_exe]
    lea      rsi, [rsp + 6728]
    xor      ebp, ebp
    mov      rcx, rsi
    xor      r8d, r8d
    xor      r9d, r9d
    call     files_prune
    lea      r8, [s_mediacenterupdater_s_setup_exe]
    lea      rbx, [rsp + 6408]
    mov      edx, 160
    mov      rcx, rbx
    mov      r9, r13
    call     str_fmt
    lea      rcx, [rsp + 4360]
    mov      edx, 1024
    mov      r8, rsi
    mov      r9, rbx
    call     path_join
    mov      ecx, URL_BYTES
    call     xalloc
    mov      qword ptr [rsp + 64], rax
    mov      ecx, URL_BYTES
    call     xalloc
    mov      rbx, rax
    mov      ecx, 4168
    call     xalloc
    mov      r14, rax
    call     qword ptr [__imp_GetTickCount64]
    mov      rsi, rax
    add      rsi, 600000
    mov      qword ptr [rsp + 56], r13
    lea      r8, [r13 + 192]
    mov      edx, URL_CHARS
    mov      rcx, r14
    call     str_copy
    mov      word ptr [r15], 0
    test     rdi, rdi
    lea      r13, [http_send]
    cmovne   r13, rdi
    mov      qword ptr [rsp + 48], rbx
    add      rbx, 544
    mov      qword ptr [rsp + 72], rbx
    xorps    xmm6, xmm6
    lea      rdi, [rsp + 80]
    lea      rbx, [rsp + 160]
    mov      qword ptr [rsp + 40], 0
L_next:
    movaps   xmmword ptr [rsp + 128], xmm6
    movaps   xmmword ptr [rsp + 112], xmm6
    movaps   xmmword ptr [rsp + 96], xmm6
    movaps   xmmword ptr [rsp + 80], xmm6
    mov      qword ptr [rsp + 88], r14
    mov      dword ptr [rsp + 120], 60000
    lea      rax, [rsp + 4360]
    mov      qword ptr [rsp + 128], rax
    mov      qword ptr [rsp + 144], 500000000
    mov      qword ptr [rsp + 152], rsi
    mov      rcx, r12
    mov      rdx, rdi
    mov      r8, rbx
    call     r13
    test     eax, eax
    jne      L_test_status_http_e_too_large
    mov      r9d, dword ptr [rsp + 160]
    lea      eax, [r9 - 300]
    cmp      eax, 99
    ja       L_do_str_fmt
    ; GitHub serves release files from its own content host.
    cmp      word ptr [rsp + 164], 0
    je       L_test_response_location_0
    mov      rcx, r14
    mov      rdx, qword ptr [rsp + 64]
    call     url_parse
    test     al, al
    je       L_branch
    mov      rcx, qword ptr [rsp + 64]
    lea      rdx, [rsp + 164]
    mov      r8, qword ptr [rsp + 48]
    call     url_resolve
    test     al, al
    je       L_branch
    mov      rcx, qword ptr [rsp + 48]
    lea      rdx, [s_https]
    call     wide_compare
    test     eax, eax
    jne      L_branch
    mov      rax, qword ptr [rsp + 48]
    cmp      word ptr [rax + 32], 0
    jne      L_branch
    mov      rcx, qword ptr [rsp + 72]
    lea      rdx, [s_githubusercontent_com]
    call     str_iends
    test     al, al
    je       L_branch
    mov      r8d, URL_CHARS
    mov      rcx, qword ptr [rsp + 48]
    mov      rdx, r14
    call     url_format
    xor      r15d, r15d
    jmp      L_do_http_response_free
L_do_str_fmt:
    mov      r15b, 1
    cmp      eax, -101
    ja       L_test_response_status_200_resp
    mov      rcx, qword ptr [rsp + 8928]
    mov      rdx, qword ptr [rsp + 8936]
    lea      r8, [s_the_download_failed_with_http_d]
    call     str_fmt
    jmp      L_do_http_response_free
L_branch:
    mov      rcx, qword ptr [rsp + 8928]
    mov      rdx, qword ptr [rsp + 8936]
    lea      r8, [s_github_redirected_the_download_to_an_unexpected]
    jmp      L_do_str_copy
L_test_response_status_200_resp:
    mov      al, 1
    mov      qword ptr [rsp + 40], rax
    jmp      L_do_http_response_free
L_test_response_location_0:
    mov      rcx, qword ptr [rsp + 8928]
    mov      rdx, qword ptr [rsp + 8936]
    lea      r8, [s_the_download_redirect_had_no_destination]
L_do_str_copy:
    call     str_copy
    mov      r15b, 1
L_do_http_response_free:
    mov      rcx, rbx
    call     http_response_free
    test     r15b, r15b
    jne      L_test_finished
    cmp      ebp, 4
    lea      eax, [rbp + 1]
    mov      ebp, eax
    jbe      L_next
L_test_finished:
    test     r15b, r15b
    je       L_do_str_copy_5
    mov      rsi, qword ptr [rsp + 8936]
    mov      rdi, qword ptr [rsp + 8928]
    jmp      L_branch_6
L_do_str_copy_2:
    lea      r8, [s_the_download_folder_could_not_be_created]
    mov      rcx, r15
    mov      rdx, rbx
    call     str_copy
    jmp      L_next_5
L_test_status_http_e_too_large:
    cmp      eax, 2
    je       L_branch_2
    cmp      eax, 3
    mov      rsi, qword ptr [rsp + 8936]
    mov      rdi, qword ptr [rsp + 8928]
    mov      rbx, qword ptr [rsp + 56]
    je       L_next_2
    cmp      eax, 5
    mov      r15, qword ptr [rsp + 40]
    jne      L_next_3
    lea      r8, [s_the_setup_program_could_not_be_saved]
    jmp      L_do_str_copy_3
L_branch_2:
    lea      r8, [s_the_download_took_too_long]
    mov      rsi, qword ptr [rsp + 8936]
    mov      rdi, qword ptr [rsp + 8928]
    mov      rbx, qword ptr [rsp + 56]
    jmp      L_branch_3
L_next_2:
    lea      r8, [s_the_setup_program_is_larger_than_expected]
L_branch_3:
    mov      r15, qword ptr [rsp + 40]
    jmp      L_do_str_copy_3
L_next_3:
    lea      r8, [s_github_could_not_be_reached_check_the_network_c]
L_do_str_copy_3:
    mov      rcx, rdi
    mov      rdx, rsi
    call     str_copy
L_do_xfree:
    mov      rcx, r14
    call     xfree
    mov      rcx, qword ptr [rsp + 64]
    call     xfree
    mov      rcx, qword ptr [rsp + 48]
    call     xfree
    test     r15b, 1
    je       L_do_DeleteFileW
    lea      rcx, [rsp + 4360]
    lea      r8, [rsp + 160]
    mov      r9d, 80
    mov      edx, 1
    call     file_hash
    test     al, al
    je       L_branch_4
    add      rbx, 4360
    lea      rcx, [rsp + 160]
    mov      rdx, rbx
    call     str_ieq
    test     al, al
    je       L_next_4
    lea      r8, [rsp + 4360]
    mov      rcx, qword ptr [rsp + 8912]
    mov      rdx, qword ptr [rsp + 8920]
    call     str_copy
    mov      al, 1
    jmp      L_branch_5
L_branch_4:
    lea      r8, [s_the_downloaded_setup_program_could_not_be_read]
    jmp      L_do_str_copy_4
L_next_4:
    lea      r8, [s_the_downloaded_setup_program_did_not_match_the]
L_do_str_copy_4:
    mov      rcx, rdi
    mov      rdx, rsi
    call     str_copy
L_do_DeleteFileW:
    lea      rcx, [rsp + 4360]
    call     qword ptr [__imp_DeleteFileW]
L_next_5:
    xor      eax, eax
L_branch_5:
    mov      rcx, qword ptr [rsp + 8776]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    movaps   xmm6, xmmword ptr [rsp + 8784]
    add      rsp, 8808
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_do_str_copy_5:
    lea      r8, [s_the_download_redirected_too_many_times]
    mov      rdi, qword ptr [rsp + 8928]
    mov      rcx, rdi
    mov      rsi, qword ptr [rsp + 8936]
    mov      rdx, rsi
    call     str_copy
L_branch_6:
    mov      rbx, qword ptr [rsp + 56]
    mov      r15, qword ptr [rsp + 40]
    jmp      L_do_xfree
L_cookie_error:
    mov      rcx, qword ptr [rsp + 8776]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
self_update_download ENDP

; self_update_prune(const wchar_t *data_directory)
self_update_prune PROC FRAME
    push_nv  rsi
    frame_space 2096
    .endprolog
    mov      r8, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2088], rax
    lea      r9, [s_appupdates]
    lea      rsi, [rsp + 40]
    mov      edx, 1024
    mov      rcx, rsi
    call     path_join
    ; The setup program that installed this version is still needed for a moment after the app reopens.
    lea      rdx, [s_exe]
    mov      rcx, rsi
    xor      r8d, r8d
    mov      r9d, 24
    call     files_prune
    lea      rdx, [s_log]
    mov      rcx, rsi
    mov      r8d, 3
    xor      r9d, r9d
    call     files_prune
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
self_update_prune ENDP

; self_update_prepare(const wchar_t *path, const wchar_t *sha256, bool tray, const wchar_t *lock_name, wchar_t
; *error, size_t cap) -> bool
self_update_prepare PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 200
    .endprolog
    mov      r12, r9
    mov      ebx, r8d
    mov      r15, rdx
    mov      r14, rcx
    mov      rsi, qword ptr [rsp + 296]
    mov      rdi, qword ptr [rsp + 288]
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 192], rax
    call     app_is_development
    test     al, al
    je       L_do_is_hex64
    lea      r8, [s_development_copies_cannot_install_updates]
    jmp      L_do_str_copy
L_do_is_hex64:
    mov      rcx, r15
    call     is_hex64
    test     al, al
    je       L_next
    mov      edx, 1024
    mov      rcx, r14
    call     wide_nlength
    cmp      rax, 1024
    je       L_next
    mov      rcx, r14
    call     path_is_absolute
    test     al, al
    je       L_next
    cmp      qword ptr [setup_lock], 0
    je       L_do_installer_lock
L_branch:
    lea      r8, [s_another_installation_may_still_be_running_try_a]
    jmp      L_do_str_copy
L_next:
    lea      r8, [s_invalid_setup_path_or_checksum]
L_do_str_copy:
    mov      rcx, rdi
    mov      rdx, rsi
    call     str_copy
    xor      eax, eax
L_branch_2:
    mov      rcx, qword ptr [rsp + 192]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 200
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    ret
L_do_installer_lock:
    mov      rcx, r12
    call     installer_lock
    mov      qword ptr [setup_lock], rax
    test     rax, rax
    je       L_branch
    mov      qword ptr [rsp + 48], 0
    mov      dword ptr [rsp + 40], 128
    mov      dword ptr [rsp + 32], 3
    mov      rcx, r14
    mov      edx, -2147483648
    mov      r8d, 1
    xor      r9d, r9d
    call     qword ptr [__imp_CreateFileW]
    mov      qword ptr [setup_file], rax
    cmp      rax, -1
    je       L_do_CloseHandle_2
    lea      r8, [rsp + 62]
    mov      r9d, 65
    mov      rcx, r14
    mov      edx, 1
    call     file_hash
    test     al, al
    je       L_do_CloseHandle
    lea      rcx, [rsp + 62]
    mov      rdx, r15
    call     str_ieq
    test     al, al
    je       L_do_CloseHandle
    lea      rcx, [setup_path]
    mov      edx, 1024
    mov      r8, r14
    call     str_copy
    mov      byte ptr [setup_in_tray], bl
    mov      al, 1
    jmp      L_branch_2
L_do_CloseHandle:
    mov      rcx, qword ptr [setup_file]
    cmp      rcx, -1
    je       L_do_CloseHandle_2
    call     qword ptr [__imp_CloseHandle]
L_do_CloseHandle_2:
    mov      rcx, qword ptr [setup_lock]
    call     qword ptr [__imp_CloseHandle]
    mov      qword ptr [setup_lock], 0
    lea      r8, [s_the_setup_program_could_not_be_verified_again_i]
    jmp      L_do_str_copy
L_cookie_error:
    mov      rcx, qword ptr [rsp + 192]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
self_update_prepare ENDP

; self_update_launch(void) -> bool
self_update_launch PROC FRAME
    ; Call only after the window, tray and instance mutex have been released. Setup inherits the installation
    ; lock. Its exit releases the last handle.
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 6280
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 6272], rax
    cmp      qword ptr [setup_lock], 0
    je       L_next
    lea      rsi, [setup_path]
    lea      rdi, [rsp + 2176]
    mov      edx, 1024
    mov      rcx, rdi
    mov      r8, rsi
    call     path_dirname
    lea      r9, [s_log_2]
    lea      rbx, [rsp + 4224]
    mov      edx, 1024
    mov      rcx, rbx
    mov      r8, rsi
    call     path_change_extension
    lea      r8, [s_log_s]
    lea      r14, [rsp + 112]
    mov      edx, 1032
    mov      rcx, r14
    mov      r9, rbx
    call     str_fmt
    lea      rax, [s_verysilent]
    lea      rcx, [s_silent]
    cmp      byte ptr [setup_in_tray], 0
    cmovne   rcx, rax
    lea      r8, [rsp + 64]
    mov      qword ptr [r8], rcx
    lea      rax, [s_suppressmsgboxes]
    mov      qword ptr [r8 + 8], rax
    lea      rax, [s_norestart]
    mov      qword ptr [r8 + 16], rax
    lea      rax, [s_relaunch_tray]
    lea      rcx, [s_relaunch_window]
    cmovne   rcx, rax
    lea      rax, [s_sp]
    mov      qword ptr [r8 + 24], rax
    mov      qword ptr [r8 + 32], rcx
    mov      qword ptr [r8 + 40], r14
    mov      rcx, qword ptr [setup_lock]
    xor      ebx, ebx
    mov      qword ptr [rsp + 48], rbx
    mov      qword ptr [rsp + 32], rdi
    mov      dword ptr [rsp + 40], 0
    mov      rdx, rsi
    mov      r9d, 6
    call     proc_install
    mov      esi, eax
    mov      rcx, qword ptr [setup_file]
    mov      rdi, qword ptr [__imp_CloseHandle]
    call     rdi
    mov      rcx, qword ptr [setup_lock]
    call     rdi
    mov      qword ptr [setup_lock], rbx
    test     esi, esi
    sete     al
    jmp      L_branch
L_next:
    mov      al, 1
L_branch:
    mov      rcx, qword ptr [rsp + 6272]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 6280
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 6272]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
self_update_launch ENDP

END
