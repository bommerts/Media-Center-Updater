; Microsoft x64 ABI. The caller reserves 32 bytes of home space and keeps RSP
; 16-byte aligned at calls. Describe every change to RSP for the Windows unwinder.
OPTION CASEMAP:NONE

; Shared record layouts use byte offsets. String capacities count UTF-16 units
; including NUL. Tests/updater.h checks sizes against the external test callers.
APP_PLEX         EQU 0
APP_SABNZBD      EQU 1
APP_RADARR       EQU 2
APP_SONARR       EQU 3
APP_PULSARR      EQU 4
APP_COUNT        EQU 5
URL_CHARS        EQU 2084
KEY_CHARS        EQU 1100
VERSION_CHARS    EQU 96
MESSAGE_CHARS    EQU 1024
URL_BYTES        EQU 13564          ; parsed URL including its path, query and fragment

PROGRAM_ID       EQU 0
PROGRAM_ENABLED  EQU 4
PROGRAM_AUTO     EQU 5
PROGRAM_URL      EQU 6
PROGRAM_KEY      EQU PROGRAM_URL + 2 * URL_CHARS
PROGRAM_WAIT     EQU PROGRAM_KEY + 2 * KEY_CHARS
PROGRAM_BYTES    EQU PROGRAM_WAIT + 2
SNAPSHOT_COUNT   EQU APP_COUNT * PROGRAM_BYTES
SNAPSHOT_BYTES   EQU SNAPSHOT_COUNT + 4
COORD_PARALLEL   EQU 92              ; built-in provider permits concurrent checks

TIMING_MODE      EQU 0
TIMING_MINUTES   EQU 4
TIMING_UNIT      EQU 8
TIMING_HOUR      EQU 12
TIMING_MINUTE    EQU 16
TIMING_DAYS      EQU 20
UNIT_MINUTES     EQU 0
UNIT_HOURS       EQU 1
UNIT_DAYS        EQU 2
ALL_DAYS         EQU 7fh

SETTINGS_THEME   EQU 4
SETTINGS_TRAY    EQU 36
SETTINGS_TIMING  EQU 40
SETTINGS_CHECK   EQU 112
SETTINGS_RECHECK EQU 116
SETTINGS_APPS    EQU 168
SETTINGS_COUNT   EQU SETTINGS_APPS + APP_COUNT * PROGRAM_BYTES
SETTINGS_BYTES   EQU SETTINGS_COUNT + 8

; SettingsStore retains only the fingerprints of the last successful write.
STORE_WARNING    EQU 2048
STORE_LOCK       EQU 2560
STORE_INPUT_HASH EQU STORE_LOCK + 40
STORE_FILE_HASH  EQU STORE_INPUT_HASH + 32
STORE_SAVED_SIZE EQU STORE_FILE_HASH + 32
STORE_BYTES      EQU STORE_SAVED_SIZE + 8

RESULT_ID        EQU 0
RESULT_STATE     EQU 4
RESULT_INSTALLED EQU 8
RESULT_AVAILABLE EQU RESULT_INSTALLED + 2 * VERSION_CHARS
RESULT_MESSAGE   EQU RESULT_AVAILABLE + 2 * VERSION_CHARS
RESULT_URL       EQU RESULT_MESSAGE + 2 * MESSAGE_CHARS
RESULT_HASH      EQU RESULT_URL + 2 * URL_CHARS
RESULT_BYTES     EQU RESULT_HASH + 2 * 80

ACTIVITY_APP     EQU 24
ACTIVITY_MESSAGE EQU ACTIVITY_APP + 2 * 64
ACTIVITY_ERROR   EQU ACTIVITY_MESSAGE + 2 * MESSAGE_CHARS
ACTIVITY_BYTES   EQU ACTIVITY_ERROR + 8

push_nv MACRO reg
    push     reg
    .pushreg reg
ENDM

frame_space MACRO amount
    IF amount GE 4096
        mov      eax, amount
        call     probe_stack
        sub      rsp, rax
    ELSE
        sub      rsp, amount
    ENDIF
    .allocstack amount
ENDM

; Quoted ASCII runs become UTF-16 words. Encode punctuation special to MASM,
; non-ASCII code units and the terminating zero with DW between runs.
quote_ch EQU 34
lt_ch    EQU 60
gt_ch    EQU 62
cr_ch    EQU 13
lf_ch    EQU 10
wide MACRO literal:REQ
    FORC ch, <literal>
        IFDIF <&ch>, <">
            dw "&ch"
        ENDIF
    ENDM
ENDM
