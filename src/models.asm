; Application defaults, program descriptions, timing limits and update results.
include native.inc

EXTERN fill_bytes:PROC
EXTERN str_copy:PROC

.const
align 16
clock_max LABEL BYTE
    dd       23
    dd       59
    db       4 dup(0)
    db       4 dup(0)
align 8
s_http_localhost_7878 LABEL BYTE
    wide     "http://localhost:7878"
    dw       0
align 8
s_http_localhost_8989 LABEL BYTE
    wide     "http://localhost:8989"
    dw       0
align 8
s_dark LABEL BYTE
    wide     "Dark"
    dw       0
align 8
s_plex_media_server LABEL BYTE
    wide     "Plex Media Server"
    dw       0
align 8
s_sabnzbd LABEL BYTE
    wide     "SABnzbd"
    dw       0
align 8
s_radarr LABEL BYTE
    wide     "Radarr"
    dw       0
align 8
s_sonarr LABEL BYTE
    wide     "Sonarr"
    dw       0
align 8
s_pulsarr LABEL BYTE
    wide     "Pulsarr"
    dw       0
align 8
s_plex LABEL BYTE
    wide     "Plex"
    dw       0
align 8
s_sabnzbd_2 LABEL BYTE
    wide     "Sabnzbd"
    dw       0
align 16
s_your_media_library_always_ready LABEL BYTE
    wide     "Your media library, always ready."
    dw       0
align 16
s_keep_your_download_manager_current LABEL BYTE
    wide     "Keep your download manager current."
    dw       0
align 8
s_movie_collection_management LABEL BYTE
    wide     "Movie collection management."
    dw       0
align 16
s_tv_series_collection_management LABEL BYTE
    wide     "TV series collection management."
    dw       0
align 8
s_plex_watchlist_automation LABEL BYTE
    wide     "Plex watchlist automation."
    dw       0
align 16
s_someone_is_watching_or_listening LABEL BYTE
    wide     "Someone is watching or listening."
    dw       0
align 16
s_a_download_is_in_progress_or_being_unpacked LABEL BYTE
    wide     "A download is in progress or being unpacked."
    dw       0
align 16
s_a_search_import_rename_or_other_task_is_running LABEL BYTE
    wide     "A search, import, rename, or other task is running."
    dw       0
align 16
s_pulsarr_is_starting_up_or_syncing_watchlists LABEL BYTE
    wide     "Pulsarr is starting up or syncing watchlists."
    dw       0
align 8
table_app_name LABEL BYTE
    dq       s_plex_media_server
    dq       s_sabnzbd
    dq       s_radarr
    dq       s_sonarr
    dq       s_pulsarr
align 8
table_app_key LABEL BYTE
    dq       s_plex
    dq       s_sabnzbd_2
    dq       s_radarr
    dq       s_sonarr
    dq       s_pulsarr
align 8
table_app_description LABEL BYTE
    dq       s_your_media_library_always_ready
    dq       s_keep_your_download_manager_current
    dq       s_movie_collection_management
    dq       s_tv_series_collection_management
    dq       s_plex_watchlist_automation
align 8
table_app_usage_description LABEL BYTE
    dq       s_someone_is_watching_or_listening
    dq       s_a_download_is_in_progress_or_being_unpacked
    dq       s_a_search_import_rename_or_other_task_is_running
    dq       s_a_search_import_rename_or_other_task_is_running
    dq       s_pulsarr_is_starting_up_or_syncing_watchlists

.code

; program_defaults(ProgramSettings *program, ApplicationId id)
program_defaults PROC FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    mov      edi, edx
    mov      rsi, rcx
    mov      r8d, PROGRAM_BYTES
    xor      edx, edx
    call     fill_bytes
    mov      rcx, rsi
    mov      edx, edi
    add      rsp, 40
    pop      rdi
    pop      rsi
    jmp      init_program
program_defaults ENDP

; Initialize an already cleared record. Radarr and Sonarr have default URLs.
init_program PROC PRIVATE
    mov      [rcx+PROGRAM_ID], edx
    mov      byte ptr [rcx+PROGRAM_ENABLED], 1
    mov      byte ptr [rcx+PROGRAM_AUTO], 1
    mov      byte ptr [rcx+PROGRAM_WAIT], 1
    cmp      edx, APP_RADARR
    je       radarr
    cmp      edx, APP_SONARR
    jne      done
    lea      r8, s_http_localhost_8989
    jmp      set_url
radarr:
    lea      r8, s_http_localhost_7878
set_url:
    add      rcx, PROGRAM_URL
    mov      edx, URL_CHARS
    jmp      str_copy
done:
    ret
init_program ENDP

; settings_defaults(AppSettings *settings). Clear the five records in one pass.
settings_defaults PROC FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    mov      rsi, rcx
    mov      r8d, SETTINGS_BYTES
    xor      edx, edx
    call     fill_bytes
    lea      rcx, [rsi+SETTINGS_THEME]
    mov      edx, 16
    lea      r8, s_dark
    call     str_copy
    mov      byte ptr [rsi+SETTINGS_TRAY], 1
    mov      byte ptr [rsi+SETTINGS_CHECK], 1
    ; Media apps default to six hours, the updater itself to one day.
    mov      dword ptr [rsi+SETTINGS_TIMING+TIMING_MINUTES], 6*60
    mov      dword ptr [rsi+SETTINGS_TIMING+TIMING_UNIT], UNIT_HOURS
    mov      dword ptr [rsi+SETTINGS_TIMING+TIMING_HOUR], 3
    mov      dword ptr [rsi+SETTINGS_TIMING+TIMING_DAYS], ALL_DAYS
    mov      dword ptr [rsi+SETTINGS_RECHECK+TIMING_MINUTES], 24*60
    mov      dword ptr [rsi+SETTINGS_RECHECK+TIMING_UNIT], UNIT_DAYS
    mov      dword ptr [rsi+SETTINGS_RECHECK+TIMING_HOUR], 3
    mov      dword ptr [rsi+SETTINGS_RECHECK+TIMING_DAYS], ALL_DAYS
    mov      dword ptr [rsi+SETTINGS_COUNT], APP_COUNT
    add      rsi, SETTINGS_APPS
    xor      edi, edi
next_program:
    mov      rcx, rsi
    mov      edx, edi
    call     init_program
    inc      edi
    add      rsi, PROGRAM_BYTES
    cmp      edi, APP_COUNT
    jb       next_program
    add      rsp, 40
    pop      rdi
    pop      rsi
    ret
settings_defaults ENDP

; Saved program order can differ from ID order. Return NULL for a missing ID.
settings_program PROC
    mov      r8d, [rcx+SETTINGS_COUNT]
    lea      rax, [rcx+SETTINGS_APPS]
    test     r8d, r8d
    jle      missing
next_program:
    cmp      [rax+PROGRAM_ID], edx
    je       found
    add      rax, PROGRAM_BYTES
    dec      r8d
    jnz      next_program
missing:
    xor      eax, eax
found:
    ret
settings_program ENDP

interval_unit_minutes PROC
    mov      eax, 1
    mov      edx, 60
    cmp      ecx, UNIT_HOURS
    cmove    eax, edx
    mov      edx, 1440
    cmp      ecx, UNIT_DAYS
    cmove    eax, edx
    ret
interval_unit_minutes ENDP

; Clamp before multiplying to prevent overflow even for arbitrary user input.
; Days and hours have a minimum of one full unit.
interval_from_unit PROC
    mov      eax, 15
    mov      r8d, 43200
    mov      r9d, 1
    cmp      edx, UNIT_HOURS
    je       hours
    cmp      edx, UNIT_DAYS
    jne      clamp_count
    mov      eax, 1
    mov      r8d, 30
    mov      r9d, 1440
    jmp      clamp_count
hours:
    mov      eax, 1
    mov      r8d, 720
    mov      r9d, 60
clamp_count:
    cmp      ecx, eax
    cmovl    ecx, eax
    cmp      ecx, r8d
    cmovg    ecx, r8d
    imul     ecx, r9d
    mov      eax, ecx
    ret
interval_from_unit ENDP

; timing_normalize(ScheduleTiming *timing)
timing_normalize PROC
    xor      eax, eax
    cmp      dword ptr [rcx+TIMING_MODE], 1
    sete     al
    mov      [rcx+TIMING_MODE], eax
    mov      r8d, [rcx+TIMING_MINUTES]
    mov      eax, 15
    mov      edx, 43200
    cmp      r8d, eax
    cmovl    r8d, eax
    cmp      r8d, edx
    cmovg    r8d, edx
    mov      [rcx+TIMING_MINUTES], r8d

    ; Retain the requested unit when the interval is a whole number of units.
    mov      r9d, [rcx+TIMING_UNIT]
    test     r9d, r9d
    jz       clock_fields
    cmp      r9d, UNIT_DAYS
    jne      try_hours
    mov      eax, r8d
    xor      edx, edx
    mov      r10d, 1440
    div      r10d
    test     edx, edx
    jz       clock_fields
try_hours:
    mov      eax, r8d
    xor      edx, edx
    mov      r10d, 60
    div      r10d
    xor      eax, eax
    test     edx, edx
    sete     al
    mov      [rcx+TIMING_UNIT], eax
clock_fields:
    ; Clamp the hour and minute simultaneously to [0, 23] and [0, 59].
    movq     xmm0, qword ptr [rcx+TIMING_HOUR]
    pxor     xmm1, xmm1
    movdqa   xmm2, xmm0
    pcmpgtd  xmm2, xmm1
    pand     xmm2, xmm0
    movq     xmm0, qword ptr [clock_max]
    movdqa   xmm1, xmm0
    pcmpgtd  xmm1, xmm2
    pand     xmm2, xmm1
    pandn    xmm1, xmm0
    por      xmm1, xmm2
    movq     qword ptr [rcx+TIMING_HOUR], xmm1
    mov      eax, [rcx+TIMING_DAYS]
    mov      edx, ALL_DAYS
    and      eax, edx
    cmovz    eax, edx
    mov      [rcx+TIMING_DAYS], eax
    ret
timing_normalize ENDP

; Preserve the existing fallback for unknown application IDs.
app_label MACRO symbol, table_name
symbol PROC
    mov      eax, APP_PULSARR
    cmp      ecx, APP_COUNT
    cmovb    eax, ecx
    lea      rcx, table_name
    mov      rax, [rcx+rax*8]
    ret
symbol ENDP
ENDM

app_label app_name, table_app_name
app_label app_key, table_app_key
app_label app_description, table_app_description
app_label app_usage_description, table_app_usage_description

; RCX = result, EDX = app, R8D = state, R9 = installed version.
; The remaining two arguments are the available version and status message.
result_set PROC FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    mov      rdi, rcx
    mov      rsi, r9
    mov      [rdi+RESULT_ID], edx
    mov      [rdi+RESULT_STATE], r8d
    add      rcx, RESULT_INSTALLED
    mov      r8d, RESULT_BYTES - RESULT_INSTALLED
    xor      edx, edx
    call     fill_bytes
    lea      rcx, [rdi+RESULT_INSTALLED]
    mov      edx, VERSION_CHARS
    mov      r8, rsi
    call     str_copy
    lea      rcx, [rdi+RESULT_AVAILABLE]
    mov      edx, VERSION_CHARS
    mov      r8, [rsp+96]
    call     str_copy
    lea      rcx, [rdi+RESULT_MESSAGE]
    mov      edx, MESSAGE_CHARS
    mov      r8, [rsp+104]
    add      rsp, 40
    pop      rdi
    pop      rsi
    jmp      str_copy
result_set ENDP

END
