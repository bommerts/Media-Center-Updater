; Buffers, paths, files, log retention, timestamps and local time conversion.
; Heap buffers come from runtime.asm. File times use 100 ns ticks from 1601 UTC.
; Keep only the requested newest logs in memory when pruning a directory.
include native.inc

EXTERN GetTimeZoneInformationForYear:PROC
EXTERN app_is_development:PROC
EXTERN byte_length:PROC
EXTERN check_stack_cookie:PROC
EXTERN copy_bytes:PROC
EXTERN fill_bytes:PROC
EXTERN move_bytes:PROC
EXTERN probe_stack:PROC
EXTERN str_copy:PROC
EXTERN str_copy_n:PROC
EXTERN str_fmt:PROC
EXTERN str_vfmt:PROC
EXTERN wide_class:PROC
EXTERN wide_find:PROC
EXTERN wide_find_last:PROC
EXTERN wide_length:PROC
EXTERN wide_nlength:PROC
EXTERN xfree:PROC
EXTERN xmalloc:PROC
EXTERN xrealloc:PROC
EXTERN __imp_CloseHandle:QWORD
EXTERN __imp_CompareStringOrdinal:QWORD
EXTERN __imp_CreateFileW:QWORD
EXTERN __imp_DeleteFileW:QWORD
EXTERN __imp_ExitProcess:QWORD
EXTERN __imp_FileTimeToSystemTime:QWORD
EXTERN __imp_FindClose:QWORD
EXTERN __imp_FindFirstFileW:QWORD
EXTERN __imp_FindNextFileW:QWORD
EXTERN __imp_GetDateFormatEx:QWORD
EXTERN __imp_GetEnvironmentVariableW:QWORD
EXTERN __imp_GetFileAttributesExW:QWORD
EXTERN __imp_GetFileAttributesW:QWORD
EXTERN __imp_GetFileSizeEx:QWORD
EXTERN __imp_GetFullPathNameW:QWORD
EXTERN __imp_GetLastError:QWORD
EXTERN __imp_GetModuleFileNameW:QWORD
EXTERN __imp_GetSystemTimeAsFileTime:QWORD
EXTERN __imp_GetTimeFormatEx:QWORD
EXTERN __imp_GetTimeZoneInformation:QWORD
EXTERN __imp_MoveFileExW:QWORD
EXTERN __imp_MultiByteToWideChar:QWORD
EXTERN __imp_ReadFile:QWORD
EXTERN __imp_SHCreateDirectoryExW:QWORD
EXTERN __imp_SHGetFolderPathW:QWORD
EXTERN __imp_SetLastError:QWORD
EXTERN __imp_SystemTimeToFileTime:QWORD
EXTERN __imp_SystemTimeToTzSpecificLocalTimeEx:QWORD
EXTERN __imp_WideCharToMultiByte:QWORD
EXTERN __imp_WriteFile:QWORD
EXTERN stack_cookie:QWORD

.const
align 4
s_backslash LABEL BYTE
    wide     "\"
    dw       0
align 8
s_mcu_dev_data LABEL BYTE
    wide     "MCU_DEV_DATA"
    dw       0
align 8
s_mediacenterupdater_dev LABEL BYTE
    wide     "MediaCenterUpdater.Dev"
    dw       0
align 8
s_mediacenterupdater LABEL BYTE
    wide     "MediaCenterUpdater"
    dw       0
align 16
s_04d_02d_02dt_02d_02d_02d_07d_c_02d_02d LABEL BYTE
    wide     "%04d-%02d-%02dT%02d:%02d:%02d.%07d%c%02d:%02d"
    dw       0
align 8
s_s_s_s LABEL BYTE
    wide     "%s%s%s"
    dw       0

.code

; xwcsdup(const wchar_t *text) -> wchar_t *
xwcsdup PROC FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    mov      rsi, rcx
    call     wide_length
    lea      rdi, [2*rax + 2]
    mov      rcx, rdi
    call     xmalloc
    mov      rcx, rax
    mov      rdx, rsi
    mov      r8, rdi
    add      rsp, 40
    pop      rdi
    pop      rsi
    jmp      copy_bytes
xwcsdup ENDP

; arena_alloc(Arena *arena, size_t size) -> void *
arena_alloc PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    cmp      rdx, -64
    jae      L_do_ExitProcess
    mov      rsi, rdx
    mov      rdi, rcx
    add      rsi, 15
    and      rsi, -16
    mov      rax, qword ptr [rcx]
    test     rax, rax
    je       L_next
    mov      rdx, qword ptr [rax + 8]
    mov      rbx, qword ptr [rax + 16]
    mov      rcx, rbx
    sub      rcx, rdx
    cmp      rcx, rsi
    jae      L_return
    ; Keep ordinary node blocks below 8 KiB, including the arena header.
    ; This fits 168 JSON nodes without repeated large heap allocations.
    ; Larger individual strings still get a block sized for that string.
    add      rbx, rbx
    mov      eax, 8 * 1024 - 128
    cmp      rbx, rax
    cmovae   rbx, rax
    jmp      L_do_xmalloc
L_next:
    mov      ebx, 4096
L_do_xmalloc:
    cmp      rsi, rbx
    cmova    rbx, rsi
    lea      rcx, [rbx + 32]
    call     xmalloc
    mov      qword ptr [rax + 8], 0
    mov      qword ptr [rax + 16], rbx
    mov      rcx, qword ptr [rdi]
    mov      qword ptr [rax], rcx
    mov      qword ptr [rdi], rax
    mov      rdx, qword ptr [rax + 8]
L_return:
    lea      rcx, [rax + rdx]
    add      rcx, 32
    add      rsi, rdx
    mov      qword ptr [rax + 8], rsi
    mov      rax, rcx
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_do_ExitProcess:
    mov      ecx, 3
    call     qword ptr [__imp_ExitProcess]
    int      3
arena_alloc ENDP

; arena_free(Arena *arena)
arena_free PROC FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    mov      rsi, rcx
    mov      rcx, qword ptr [rcx]
    test     rcx, rcx
    je       L_return
L_do_xfree:
    mov      rdi, qword ptr [rcx]
    call     xfree
    mov      rcx, rdi
    test     rdi, rdi
    jne      L_do_xfree
L_return:
    mov      qword ptr [rsi], 0
    add      rsp, 40
    pop      rdi
    pop      rsi
    ret
arena_free ENDP

; str_cat(wchar_t *dst, size_t cap, const wchar_t *src)
str_cat PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rsi, r8
    mov      rdi, rdx
    mov      rbx, rcx
    call     wide_nlength
    sub      rdi, rax
    jbe      L_return
    lea      rcx, [rbx + 2*rax]
    mov      rdx, rdi
    mov      r8, rsi
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    jmp      str_copy
L_return:
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    ret
str_cat ENDP

; str_trim_chars(wchar_t *text, const wchar_t *chars)
str_trim_chars PROC FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      rbx, rdx
    mov      rsi, rcx
    call     wide_length
    test     rax, rax
    je       L_loop_end_start_wcschr_chars_t
    mov      rdi, rax
    xor      r14d, r14d
L_do_wide_find:
    movzx    edx, word ptr [rsi + 2*r14]
    mov      rcx, rbx
    call     wide_find
    test     rax, rax
    je       L_loop_end_start_wcschr_chars_t_2
    inc      r14
    cmp      rdi, r14
    jne      L_do_wide_find
    mov      r14, rdi
    jmp      L_do_move_bytes
L_loop_end_start_wcschr_chars_t:
    xor      edi, edi
    jmp      L_return
L_loop_end_start_wcschr_chars_t_2:
    cmp      rdi, r14
    jbe      L_test_start
L_do_wide_find_2:
    movzx    edx, word ptr [rsi + 2*rdi - 2]
    mov      rcx, rbx
    call     wide_find
    test     rax, rax
    je       L_test_start
    dec      rdi
    cmp      rdi, r14
    ja       L_do_wide_find_2
    mov      rdi, r14
L_test_start:
    test     r14, r14
    je       L_return
L_do_move_bytes:
    lea      rdx, [rsi + 2*r14]
    sub      rdi, r14
    lea      r8, [rdi + rdi]
    mov      rcx, rsi
    call     move_bytes
L_return:
    mov      word ptr [rsi + 2*rdi], 0
    add      rsp, 40
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
str_trim_chars ENDP

; str_trim(wchar_t *text)
str_trim PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rsi, rcx
    call     wide_length
    test     rax, rax
    je       L_loop_end_start_iswspace_text
    mov      rdi, rax
    xor      ebx, ebx
L_do_wide_class:
    movzx    ecx, word ptr [rsi + 2*rbx]
    mov      dx, 8
    call     wide_class
    test     eax, eax
    je       L_loop_end_start_iswspace_text_2
    inc      rbx
    cmp      rdi, rbx
    jne      L_do_wide_class
    mov      rbx, rdi
    jmp      L_do_move_bytes
L_loop_end_start_iswspace_text:
    xor      edi, edi
    jmp      L_return
L_loop_end_start_iswspace_text_2:
    cmp      rdi, rbx
    jbe      L_test_start
L_do_wide_class_2:
    movzx    ecx, word ptr [rsi + 2*rdi - 2]
    mov      dx, 8
    call     wide_class
    test     eax, eax
    je       L_test_start
    dec      rdi
    cmp      rdi, rbx
    ja       L_do_wide_class_2
    mov      rdi, rbx
L_test_start:
    test     rbx, rbx
    je       L_return
L_do_move_bytes:
    lea      rdx, [rsi + 2*rbx]
    sub      rdi, rbx
    lea      r8, [rdi + rdi]
    mov      rcx, rsi
    call     move_bytes
L_return:
    mov      word ptr [rsi + 2*rdi], 0
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    ret
str_trim ENDP

; str_ieq(const wchar_t *a, const wchar_t *b) -> bool
str_ieq PROC FRAME
    frame_space 40
    .endprolog
    mov      r8, rdx
    mov      dword ptr [rsp + 32], 1
    mov      edx, -1
    mov      r9d, -1
    call     qword ptr [__imp_CompareStringOrdinal]
    cmp      eax, 2
    sete     al
    add      rsp, 40
    ret
str_ieq ENDP

; str_istarts(const wchar_t *text, const wchar_t *prefix) -> bool
str_istarts PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 48
    .endprolog
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rcx, rdx
    call     wide_length
    mov      rbx, rax
    mov      rcx, rdi
    mov      rdx, rax
    call     wide_nlength
    cmp      rax, rbx
    jne      L_next
    mov      dword ptr [rsp + 32], 1
    mov      rcx, rdi
    mov      edx, ebx
    mov      r8, rsi
    mov      r9d, ebx
    call     qword ptr [__imp_CompareStringOrdinal]
    cmp      eax, 2
    sete     al
    jmp      L_return
L_next:
    xor      eax, eax
L_return:
    add      rsp, 48
    pop      rbx
    pop      rdi
    pop      rsi
    ret
str_istarts ENDP

; str_iends(const wchar_t *text, const wchar_t *suffix) -> bool
str_iends PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 48
    .endprolog
    mov      rsi, rdx
    mov      rbx, rcx
    mov      rcx, rdx
    call     wide_length
    mov      rdi, rax
    mov      rcx, rbx
    call     wide_length
    cmp      rax, rdi
    jae      L_do_CompareStringOrdinal
    xor      eax, eax
    jmp      L_return
L_do_CompareStringOrdinal:
    lea      rcx, [rbx + 2*rax]
    mov      rax, rdi
    add      rax, rdi
    sub      rcx, rax
    mov      dword ptr [rsp + 32], 1
    mov      edx, edi
    mov      r8, rsi
    mov      r9d, edi
    call     qword ptr [__imp_CompareStringOrdinal]
    cmp      eax, 2
    sete     al
L_return:
    add      rsp, 48
    pop      rbx
    pop      rdi
    pop      rsi
    ret
str_iends ENDP

; str_blank(const wchar_t *text) -> bool
str_blank PROC FRAME
    push_nv  rsi
    frame_space 32
    .endprolog
    mov      rsi, rcx
    movzx    ecx, word ptr [rcx]
    test     cx, cx
    je       L_next
    add      rsi, 2
L_do_wide_class:
    mov      dx, 8
    call     wide_class
    test     eax, eax
    setne    al
    je       L_return
    movzx    ecx, word ptr [rsi]
    add      rsi, 2
    test     cx, cx
    je       L_return
    jmp      L_do_wide_class
L_next:
    mov      al, 1
L_return:
    add      rsp, 32
    pop      rsi
    ret
str_blank ENDP

; str_has_control(const wchar_t *text) -> bool
str_has_control PROC
L_loop_text_text:
    movzx    eax, word ptr [rcx]
    cmp      ax, 32
    jb       L_return
    mov      edx, eax
    add      edx, -127
    add      rcx, 2
    cmp      dx, 32
    ja       L_loop_text_text
L_return:
    test     ax, ax
    setne    al
    ret
str_has_control ENDP

; str_ifind(const wchar_t *text, const wchar_t *needle) -> const wchar_t *
str_ifind PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 48
    .endprolog
    mov      rdi, rdx
    mov      rsi, rcx
    mov      rcx, rdx
    call     wide_length
    test     rax, rax
    je       L_return
    mov      rbx, rax
    mov      rcx, rsi
    call     wide_length
    sub      rax, rbx
    jb       L_next
    lea      r14, [rsi + 2*rax]
    mov      r15, qword ptr [__imp_CompareStringOrdinal]
L_test_comparestringordinal_p_i:
    mov      dword ptr [rsp + 32], 1
    mov      rcx, rsi
    mov      edx, ebx
    mov      r8, rdi
    mov      r9d, ebx
    call     r15
    cmp      eax, 2
    je       L_return
    add      rsi, 2
    cmp      rsi, r14
    jbe      L_test_comparestringordinal_p_i
L_next:
    xor      esi, esi
L_return:
    mov      rax, rsi
    add      rsp, 48
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
str_ifind ENDP

; sb_init(StrBuf *sb)
sb_init PROC FRAME
    push_nv  rsi
    frame_space 32
    .endprolog
    mov      rsi, rcx
    mov      qword ptr [rcx + 16], 256
    mov      qword ptr [rcx + 8], 0
    mov      ecx, 512
    call     xmalloc
    mov      qword ptr [rsi], rax
    mov      word ptr [rax], 0
    add      rsp, 32
    pop      rsi
    ret
sb_init ENDP

; sb_free(StrBuf *sb)
sb_free PROC FRAME
    push_nv  rsi
    frame_space 32
    .endprolog
    mov      rsi, rcx
    mov      rcx, qword ptr [rcx]
    call     xfree
    xorps    xmm0, xmm0
    movups   xmmword ptr [rsi], xmm0
    mov      qword ptr [rsi + 16], 0
    add      rsp, 32
    pop      rsi
    ret
sb_free ENDP

; sb_reserve(StrBuf *sb, size_t extra)
sb_reserve PROC FRAME
    push_nv  rsi
    frame_space 32
    .endprolog
    mov      rsi, rcx
    mov      rcx, 3FFFFFFFFFFFFFFEh
    cmp      rdx, rcx
    ja       L_do_ExitProcess
    mov      rax, qword ptr [rsi + 8]
    sub      rcx, rdx
    cmp      rax, rcx
    ja       L_do_ExitProcess
    add      rax, rdx
    mov      rdx, qword ptr [rsi + 16]
    cmp      rax, rdx
    jb       L_return
    test     rdx, rdx
    jne      L_loop_sb_len_extra_1_sb_cap
    mov      qword ptr [rsi + 16], 256
    mov      edx, 256
L_loop_sb_len_extra_1_sb_cap:
    cmp      rax, rdx
    jb       L_do_xrealloc
L_set_sb_p:
    add      rdx, rdx
    cmp      rax, rdx
    jae      L_set_sb_p
    mov      qword ptr [rsi + 16], rdx
L_do_xrealloc:
    add      rdx, rdx
    mov      rcx, qword ptr [rsi]
    call     xrealloc
    mov      qword ptr [rsi], rax
L_return:
    add      rsp, 32
    pop      rsi
    ret
L_do_ExitProcess:
    mov      ecx, 3
    call     qword ptr [__imp_ExitProcess]
    int      3
sb_reserve ENDP

; sb_append_n(StrBuf *sb, const wchar_t *text, size_t count)
sb_append_n PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rsi, r8
    mov      rdi, rdx
    mov      rbx, rcx
    mov      rdx, r8
    call     sb_reserve
    mov      rcx, qword ptr [rbx + 8]
    add      rcx, rcx
    add      rcx, qword ptr [rbx]
    lea      r8, [rsi + rsi]
    mov      rdx, rdi
    call     copy_bytes
    add      rsi, qword ptr [rbx + 8]
    mov      qword ptr [rbx + 8], rsi
    mov      rax, qword ptr [rbx]
    mov      word ptr [rax + 2*rsi], 0
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    ret
sb_append_n ENDP

; sb_append(StrBuf *sb, const wchar_t *text)
sb_append PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rcx, rdx
    call     wide_length
    mov      rbx, rax
    mov      rcx, rdi
    mov      rdx, rax
    call     sb_reserve
    mov      rcx, qword ptr [rdi + 8]
    add      rcx, rcx
    add      rcx, qword ptr [rdi]
    lea      r8, [rbx + rbx]
    mov      rdx, rsi
    call     copy_bytes
    add      rbx, qword ptr [rdi + 8]
    mov      qword ptr [rdi + 8], rbx
    mov      rax, qword ptr [rdi]
    mov      word ptr [rax + 2*rbx], 0
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    ret
sb_append ENDP

; sb_append_ch(StrBuf *sb, wchar_t ch)
sb_append_ch PROC FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    mov      esi, edx
    mov      rdi, rcx
    mov      edx, 1
    call     sb_reserve
    mov      rax, qword ptr [rdi]
    mov      rcx, qword ptr [rdi + 8]
    mov      word ptr [rax + 2*rcx], si
    mov      rax, qword ptr [rdi]
    mov      rcx, qword ptr [rdi + 8]
    lea      rdx, [rcx + 1]
    mov      qword ptr [rdi + 8], rdx
    mov      word ptr [rax + 2*rcx + 2], 0
    add      rsp, 40
    pop      rdi
    pop      rsi
    ret
sb_append_ch ENDP

; utf8_to_wide(const char *text, int length) -> wchar_t *
utf8_to_wide PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 48
    .endprolog
    mov      edi, edx
    mov      rsi, rcx
    test     edx, edx
    jns      L_do_MultiByteToWideChar
    mov      rcx, rsi
    call     byte_length
    mov      rdi, rax
L_do_MultiByteToWideChar:
    test     edi, edi
    je       L_next
    mov      dword ptr [rsp + 40], 0
    mov      qword ptr [rsp + 32], 0
    mov      ecx, 65001
    xor      edx, edx
    mov      r8, rsi
    mov      r9d, edi
    call     qword ptr [__imp_MultiByteToWideChar]
    mov      ebx, eax
    jmp      L_do_xmalloc
L_next:
    xor      ebx, ebx
L_do_xmalloc:
    movsxd   r15, ebx
    lea      rcx, [2*r15 + 2]
    call     xmalloc
    mov      r14, rax
    test     r15d, r15d
    je       L_return
    mov      dword ptr [rsp + 40], ebx
    mov      qword ptr [rsp + 32], r14
    mov      ecx, 65001
    xor      edx, edx
    mov      r8, rsi
    mov      r9d, edi
    call     qword ptr [__imp_MultiByteToWideChar]
L_return:
    mov      word ptr [r14 + 2*r15], 0
    mov      rax, r14
    add      rsp, 48
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
utf8_to_wide ENDP

; wide_to_utf8(const wchar_t *text, size_t *length) -> char *
wide_to_utf8 PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 72
    .endprolog
    mov      rsi, rdx
    mov      rdi, rcx
    call     wide_length
    mov      rbx, rax
    test     ebx, ebx
    je       L_next
    xorps    xmm0, xmm0
    movups   xmmword ptr [rsp + 48], xmm0
    mov      dword ptr [rsp + 40], 0
    mov      qword ptr [rsp + 32], 0
    mov      ecx, 65001
    xor      edx, edx
    mov      r8, rdi
    mov      r9d, ebx
    call     qword ptr [__imp_WideCharToMultiByte]
    mov      ebp, eax
    jmp      L_do_xmalloc
L_next:
    xor      ebp, ebp
L_do_xmalloc:
    movsxd   r15, ebp
    lea      rcx, [r15 + 1]
    call     xmalloc
    mov      r14, rax
    test     r15d, r15d
    je       L_set_utf8_needed
    xorps    xmm0, xmm0
    movups   xmmword ptr [rsp + 48], xmm0
    mov      dword ptr [rsp + 40], ebp
    mov      qword ptr [rsp + 32], r14
    mov      ecx, 65001
    xor      edx, edx
    mov      r8, rdi
    mov      r9d, ebx
    call     qword ptr [__imp_WideCharToMultiByte]
L_set_utf8_needed:
    mov      byte ptr [r14 + r15], 0
    test     rsi, rsi
    je       L_return
    mov      qword ptr [rsi], r15
L_return:
    mov      rax, r14
    add      rsp, 72
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
wide_to_utf8 ENDP

; file_read_all(const wchar_t *path, size_t max_bytes, char **data, size_t *length) -> FileRead
file_read_all PROC FRAME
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
    mov      rsi, r9
    mov      rdi, r8
    mov      r14, rdx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 80], rax
    xor      eax, eax
    mov      qword ptr [r8], rax
    mov      qword ptr [r9], rax
    mov      qword ptr [rsp + 48], rax
    mov      dword ptr [rsp + 40], 128
    mov      dword ptr [rsp + 32], 3
    mov      edx, -2147483648
    mov      r8d, 7
    xor      r9d, r9d
    call     qword ptr [__imp_CreateFileW]
    cmp      rax, -1
    je       L_do_GetLastError
    mov      rbx, rax
    lea      rdx, [rsp + 72]
    mov      rcx, rax
    call     qword ptr [__imp_GetFileSizeEx]
    test     eax, eax
    je       L_do_CloseHandle_2
    mov      rcx, qword ptr [rsp + 72]
    cmp      rcx, r14
    jbe      L_do_xmalloc
    mov      rcx, rbx
    call     qword ptr [__imp_CloseHandle]
    mov      r14d, 2
    jmp      L_branch_2
L_do_GetLastError:
    call     qword ptr [__imp_GetLastError]
    and      eax, -2
    xor      ecx, ecx
    cmp      eax, 2
    setne    cl
    lea      r14d, [2*rcx + 1]
    jmp      L_branch_2
L_do_xmalloc:
    add      rcx, 2
    call     xmalloc
    mov      r15, rax
    mov      r8, qword ptr [rsp + 72]
    xor      r14d, r14d
    xor      r13d, r13d
    test     r8, r8
    je       L_do_CloseHandle
    lea      r12, [rsp + 68]
    mov      rbp, qword ptr [__imp_ReadFile]
L_branch:
    mov      dword ptr [rsp + 68], 0
    sub      r8d, r13d
    lea      rdx, [r15 + r13]
    mov      qword ptr [rsp + 32], 0
    mov      rcx, rbx
    mov      r9, r12
    call     rbp
    test     eax, eax
    je       L_do_xfree
    mov      eax, dword ptr [rsp + 68]
    test     rax, rax
    je       L_do_xfree
    add      r13, rax
    mov      r8, qword ptr [rsp + 72]
    cmp      r13, r8
    jb       L_branch
L_do_CloseHandle:
    mov      rcx, rbx
    call     qword ptr [__imp_CloseHandle]
    mov      word ptr [r15 + r13], 0
    mov      qword ptr [rdi], r15
    mov      qword ptr [rsi], r13
    jmp      L_branch_2
L_do_xfree:
    mov      rcx, r15
    call     xfree
L_do_CloseHandle_2:
    mov      rcx, rbx
    call     qword ptr [__imp_CloseHandle]
    mov      r14d, 3
L_branch_2:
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
file_read_all ENDP

; file_write_all(const wchar_t *path, const void *data, size_t length) -> bool
file_write_all PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 64
    .endprolog
    mov      rsi, r8
    mov      rdi, rdx
    mov      qword ptr [rsp + 48], 0
    mov      dword ptr [rsp + 40], 128
    mov      dword ptr [rsp + 32], 2
    mov      edx, 40000000h
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_CreateFileW]
    cmp      rax, -1
    je       L_next
    mov      rbx, rax
    mov      rcx, rax
    mov      rdx, rdi
    mov      r8, rsi
    call     write_handle
    mov      esi, eax
    call     qword ptr [__imp_GetLastError]
    mov      edi, eax
    mov      rcx, rbx
    call     qword ptr [__imp_CloseHandle]
    mov      ecx, edi
    call     qword ptr [__imp_SetLastError]
    mov      eax, esi
    jmp      L_return
L_next:
    xor      eax, eax
L_return:
    add      rsp, 64
    pop      rbx
    pop      rdi
    pop      rsi
    ret
file_write_all ENDP

; write_handle(HANDLE file, const void *data, size_t length) -> bool
write_handle PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 56
    .endprolog
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 48], rax
    mov      r14d, 1048576
    lea      rbx, [rsp + 44]
    mov      r15, qword ptr [__imp_WriteFile]
L_loop_length:
    mov      r12, r8
    test     r8, r8
    je       L_loop_length_2
    cmp      r12, r14
    mov      r8d, 1048576
    cmovb    r8, r12
    mov      dword ptr [rsp + 44], 0
    mov      qword ptr [rsp + 32], 0
    mov      rcx, rdi
    mov      rdx, rsi
    mov      r9, rbx
    call     r15
    test     eax, eax
    je       L_loop_length_2
    mov      eax, dword ptr [rsp + 44]
    add      rsi, rax
    mov      r8, r12
    sub      r8, rax
    test     eax, eax
    jne      L_loop_length
L_loop_length_2:
    test     r12, r12
    sete     al
    mov      rcx, qword ptr [rsp + 48]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 56
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 48]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
write_handle ENDP

; file_append(const wchar_t *path, const void *data, size_t length) -> bool
file_append PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 64
    .endprolog
    mov      rsi, r8
    mov      rdi, rdx
    mov      qword ptr [rsp + 48], 0
    mov      dword ptr [rsp + 40], 128
    mov      dword ptr [rsp + 32], 4
    mov      edx, 4
    mov      r8d, 1
    xor      r9d, r9d
    call     qword ptr [__imp_CreateFileW]
    cmp      rax, -1
    je       L_next
    mov      rbx, rax
    mov      rcx, rax
    mov      rdx, rdi
    mov      r8, rsi
    call     write_handle
    mov      esi, eax
    mov      rcx, rbx
    call     qword ptr [__imp_CloseHandle]
    mov      eax, esi
    jmp      L_return
L_next:
    xor      eax, eax
L_return:
    add      rsp, 64
    pop      rbx
    pop      rdi
    pop      rsi
    ret
file_append ENDP

; file_append_rotated(const wchar_t *path, const wchar_t *previous, const void *data, size_t length, uint64_t
; limit) -> bool
file_append_rotated PROC FRAME
    ; Keep one previous log. If it is locked, skip this entry instead of allowing an unlimited append to a file we
    ; cannot rotate. Also used in the crash filter.
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 80
    .endprolog
    mov      r15, qword ptr [rsp + 160]
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 72], rax
    sub      r15, r9
    jae      L_do_GetFileAttributesExW
L_test_getfileattributesexw_pat:
    xor      eax, eax
    jmp      L_branch
L_do_GetFileAttributesExW:
    mov      rsi, r9
    mov      rdi, r8
    mov      r14, rdx
    mov      rbx, rcx
    lea      r8, [rsp + 36]
    xor      edx, edx
    call     qword ptr [__imp_GetFileAttributesExW]
    test     eax, eax
    je       L_do_GetLastError
    mov      eax, dword ptr [rsp + 64]
    mov      ecx, dword ptr [rsp + 68]
    shl      rax, 32
    or       rcx, rax
    cmp      rcx, r15
    jbe      L_do_file_append
    mov      rcx, rbx
    mov      rdx, r14
    mov      r8d, 1
    call     qword ptr [__imp_MoveFileExW]
    test     eax, eax
    je       L_test_getfileattributesexw_pat
    jmp      L_do_file_append
L_do_GetLastError:
    call     qword ptr [__imp_GetLastError]
    cmp      eax, 2
    jne      L_test_getfileattributesexw_pat
L_do_file_append:
    mov      rcx, rbx
    mov      rdx, rdi
    mov      r8, rsi
    call     file_append
L_branch:
    mov      rcx, qword ptr [rsp + 72]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 80
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 72]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
file_append_rotated ENDP

; file_exists(const wchar_t *path) -> bool
file_exists PROC FRAME
    frame_space 40
    .endprolog
    call     qword ptr [__imp_GetFileAttributesW]
    test     al, 16
    sete     al
    add      rsp, 40
    ret
file_exists ENDP

; dir_exists(const wchar_t *path) -> bool
dir_exists PROC FRAME
    frame_space 40
    .endprolog
    call     qword ptr [__imp_GetFileAttributesW]
    cmp      eax, -1
    setne    cl
    and      eax, 16
    shr      eax, 4
    and      al, cl
    add      rsp, 40
    ret
dir_exists ENDP

; dir_create(const wchar_t *path) -> bool
dir_create PROC FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    mov      rdi, rcx
    call     qword ptr [__imp_GetFileAttributesW]
    cmp      eax, -1
    setne    cl
    and      eax, 16
    shr      eax, 4
    mov      sil, 1
    test     cl, al
    jne      L_return
    xor      ecx, ecx
    mov      rdx, rdi
    xor      r8d, r8d
    call     qword ptr [__imp_SHCreateDirectoryExW]
    test     eax, eax
    je       L_return
    mov      rcx, rdi
    call     qword ptr [__imp_GetFileAttributesW]
    mov      esi, eax
    cmp      eax, -1
    setne    al
    and      esi, 16
    shr      esi, 4
    and      sil, al
L_return:
    mov      eax, esi
    add      rsp, 40
    pop      rdi
    pop      rsi
    ret
dir_create ENDP

; files_prune(const wchar_t *folder, const wchar_t *pattern, int keep, int min_age_hours) -> int
files_prune PROC FRAME
    ; The only retained files are the newest installer logs. Memory is independent of the folder size.
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 3240
    .endprolog
    mov      ebp, r9d
    mov      edi, r8d
    mov      r12, rdx
    mov      r14, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 3232], rax
    xor      esi, esi
    test     r8d, r8d
    mov      ebx, 0
    cmovg    ebx, r8d
    call     wide_length
    cmp      edi, 100
    jg       L_branch_2
    mov      r15, rax
    inc      r15
    mov      rcx, r12
    call     wide_length
    add      rax, r15
    cmp      rax, 1023
    ja       L_branch_2
    xor      esi, esi
    test     edi, edi
    mov      qword ptr [rsp + 56], r15
    jle      L_next
    mov      eax, ebx
    imul     rcx, rax, 528
    call     xmalloc
    mov      r15, rax
    jmp      L_do_GetSystemTimeAsFileTime
L_next:
    xor      r15d, r15d
L_do_GetSystemTimeAsFileTime:
    lea      r13, [rsp + 1184]
    mov      rcx, r13
    call     qword ptr [__imp_GetSystemTimeAsFileTime]
    movsxd   rax, ebp
    mov      rcx, -36000000000
    imul     rcx, rax
    add      rcx, qword ptr [r13]
    mov      qword ptr [rsp + 64], rcx
    lea      r13, [rsp + 1184]
    mov      edx, 1024
    mov      rcx, r13
    mov      r8, r14
    mov      r9, r12
    call     path_join
    lea      rdx, [rsp + 592]
    mov      rcx, r13
    call     qword ptr [__imp_FindFirstFileW]
    cmp      rax, -1
    je       L_do_xfree
    mov      r12, rax
    mov      qword ptr [rsp + 48], r14
    mov      qword ptr [rsp + 40], 0
    lea      rsi, [rsp + 592]
    mov      r13, qword ptr [__imp_FindNextFileW]
    xor      r14d, r14d
L_test_found_dwfileattributes_f:
    movzx    eax, word ptr [rsp + 592]
    test     eax, 1040
    jne      L_branch
    mov      rbp, qword ptr [rsp + 612]
    test     edi, edi
    jle      L_test_written_cutoff_prefix_wc
    cmp      r14d, 2
    jl       L_test_count_keep
    mov      eax, r14d
    mov      rdx, qword ptr [r15 + 520]
    xor      ecx, ecx
    mov      r9d, 1
    lea      r8, [r15 + 1048]
L_loop_int_i_1_i_count_i:
    mov      r10, qword ptr [r8]
    cmp      r10, rdx
    cmovl    ecx, r9d
    cmovl    rdx, r10
    inc      r9
    add      r8, 528
    cmp      rax, r9
    jne      L_loop_int_i_1_i_count_i
    mov      eax, ecx
    jmp      L_do_str_copy
L_test_count_keep:
    xor      eax, eax
L_do_str_copy:
    cmp      r14d, ebx
    jge      L_do_str_copy_2
    movsxd   rax, r14d
    imul     rax, rax, 528
    lea      rcx, [r15 + rax]
    mov      qword ptr [r15 + rax + 520], rbp
    inc      r14d
    mov      edx, 260
    lea      r8, [rsp + 636]
    call     str_copy
    jmp      L_branch
L_do_str_copy_2:
    imul     r13, rax, 528
    mov      rsi, qword ptr [r15 + r13 + 520]
    cmp      rbp, rsi
    jle      L_test_written_cutoff_prefix_wc
    add      r13, r15
    mov      edx, 260
    lea      rcx, [rsp + 72]
    mov      r8, r13
    call     str_copy
    mov      qword ptr [r13 + 520], rbp
    mov      edx, 260
    mov      rcx, r13
    lea      r8, [rsp + 636]
    call     str_copy
    lea      r13, [rsp + 72]
    jmp      L_do_wide_length
L_test_written_cutoff_prefix_wc:
    mov      rsi, rbp
    lea      r13, [rsp + 636]
L_do_wide_length:
    cmp      rsi, qword ptr [rsp + 64]
    jg       L_next_2
    mov      rcx, r13
    call     wide_length
    add      rax, qword ptr [rsp + 56]
    cmp      rax, 1023
    ja       L_next_2
    mov      edx, 1024
    lea      rsi, [rsp + 1184]
    mov      rcx, rsi
    mov      r8, qword ptr [rsp + 48]
    mov      r9, r13
    call     path_join
    mov      rcx, rsi
    call     qword ptr [__imp_DeleteFileW]
    cmp      eax, 1
    mov      rax, qword ptr [rsp + 40]
    sbb      eax, -1
    mov      qword ptr [rsp + 40], rax
L_next_2:
    lea      rsi, [rsp + 592]
    mov      r13, qword ptr [__imp_FindNextFileW]
L_branch:
    mov      rcx, r12
    mov      rdx, rsi
    call     r13
    test     eax, eax
    jne      L_test_found_dwfileattributes_f
    mov      rcx, r12
    call     qword ptr [__imp_FindClose]
    mov      rsi, qword ptr [rsp + 40]
L_do_xfree:
    mov      rcx, r15
    call     xfree
L_branch_2:
    mov      rax, qword ptr [rsp + 3232]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, esi
    add      rsp, 3240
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
    mov      rcx, qword ptr [rsp + 3232]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
files_prune ENDP

; time_now(void) -> int64_t
time_now PROC FRAME
    push_nv  rsi
    frame_space 48
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 40], rax
    lea      rsi, [rsp + 32]
    mov      rcx, rsi
    call     qword ptr [__imp_GetSystemTimeAsFileTime]
    mov      rax, qword ptr [rsi]
    mov      rcx, qword ptr [rsp + 40]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 48
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 40]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
time_now ENDP

; path_join(wchar_t *dst, size_t cap, const wchar_t *a, const wchar_t *b)
path_join PROC FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 2088
    .endprolog
    mov      rbx, r9
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2080], rax
    lea      r14, [rsp + 32]
    mov      edx, 1024
    mov      rcx, r14
    call     str_copy
    mov      rcx, r14
    call     wide_length
    test     rax, rax
    je       L_do_str_cat
    movzx    eax, word ptr [rsp + 2*rax + 30]
    cmp      eax, 47
    je       L_do_str_cat
    cmp      eax, 92
    je       L_do_str_cat
    lea      r8, [s_backslash]
    lea      rcx, [rsp + 32]
    mov      edx, 1024
    call     str_cat
    jmp      L_do_str_cat
L_loop_b_l_b_l:
    add      rbx, 2
L_do_str_cat:
    movzx    eax, word ptr [rbx]
    cmp      eax, 92
    je       L_loop_b_l_b_l
    cmp      eax, 47
    je       L_loop_b_l_b_l
    lea      r14, [rsp + 32]
    mov      edx, 1024
    mov      rcx, r14
    mov      r8, rbx
    call     str_cat
    mov      rcx, rdi
    mov      rdx, rsi
    mov      r8, r14
    call     str_copy
    mov      rax, qword ptr [rsp + 2080]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2088
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2080]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
path_join ENDP

; path_filename(const wchar_t *path) -> const wchar_t *
path_filename PROC
    mov      rax, rcx
    add      rcx, 2
    mov      rdx, 200000000801h
L_loop_const_wchar_t_p_path_p_p:
    movzx    r8d, word ptr [rcx - 2]
    lea      r9d, [r8 - 47]
    cmp      r9d, 45
    ja       L_loop_const_wchar_t_p_path_p_p_2
    bt       rdx, r9
    jae      L_loop_const_wchar_t_p_path_p_p_2
    mov      rax, rcx
    jmp      L_loop_const_wchar_t_p_path_p_p_3
L_loop_const_wchar_t_p_path_p_p_2:
    test     r8d, r8d
    je       L_return
L_loop_const_wchar_t_p_path_p_p_3:
    add      rcx, 2
    jmp      L_loop_const_wchar_t_p_path_p_p
L_return:
    ret
path_filename ENDP

; path_dirname(wchar_t *dst, size_t cap, const wchar_t *path)
path_dirname PROC FRAME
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
    lea      rcx, [r8 + 2]
    mov      rdx, 200000000801h
    mov      rax, r8
L_loop_const_wchar_t_p_path_p_p:
    movzx    r9d, word ptr [rcx - 2]
    lea      r10d, [r9 - 47]
    cmp      r10d, 45
    ja       L_loop_const_wchar_t_p_path_p_p_2
    bt       rdx, r10
    jae      L_loop_const_wchar_t_p_path_p_p_2
    mov      rax, rcx
    jmp      L_loop_const_wchar_t_p_path_p_p_3
L_loop_const_wchar_t_p_path_p_p_2:
    test     r9d, r9d
    je       L_branch
L_loop_const_wchar_t_p_path_p_p_3:
    add      rcx, 2
    jmp      L_loop_const_wchar_t_p_path_p_p
L_branch:
    sub      rax, r8
    mov      r9, rax
    sar      r9, 1
    ; Keep the separator of a drive root ("C:\"), drop it otherwise.
    cmp      r9, 4
    jb       L_do_str_copy_n
    movzx    eax, word ptr [r8 + rax - 2]
    cmp      eax, 92
    je       L_test_length_3_path_length_1_l
    cmp      eax, 47
    jne      L_do_str_copy_n
L_test_length_3_path_length_1_l:
    dec      r9
L_do_str_copy_n:
    lea      rbx, [rsp + 40]
    mov      edx, 1024
    mov      rcx, rbx
    call     str_copy_n
    mov      rcx, rdi
    mov      rdx, rsi
    mov      r8, rbx
    call     str_copy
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
path_dirname ENDP

; path_change_extension(wchar_t *dst, size_t cap, const wchar_t *path, const wchar_t *extension)
path_change_extension PROC FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 2088
    .endprolog
    mov      rbx, r9
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2080], rax
    lea      r14, [rsp + 32]
    mov      edx, 1024
    mov      rcx, r14
    call     str_copy
    lea      rax, [rsp + 34]
    mov      rcx, 200000000801h
L_loop_const_wchar_t_p_path_p_p:
    movzx    edx, word ptr [rax - 2]
    lea      r8d, [rdx - 47]
    cmp      r8d, 45
    ja       L_loop_const_wchar_t_p_path_p_p_2
    bt       rcx, r8
    jae      L_loop_const_wchar_t_p_path_p_p_2
    mov      r14, rax
    jmp      L_loop_const_wchar_t_p_path_p_p_3
L_loop_const_wchar_t_p_path_p_p_2:
    test     edx, edx
    je       L_do_wide_find_last
L_loop_const_wchar_t_p_path_p_p_3:
    add      rax, 2
    jmp      L_loop_const_wchar_t_p_path_p_p
L_do_wide_find_last:
    mov      rcx, r14
    mov      dx, 46
    call     wide_find_last
    test     rax, rax
    je       L_do_str_cat
    mov      word ptr [rax], 0
L_do_str_cat:
    lea      r14, [rsp + 32]
    mov      edx, 1024
    mov      rcx, r14
    mov      r8, rbx
    call     str_cat
    mov      rcx, rdi
    mov      rdx, rsi
    mov      r8, r14
    call     str_copy
    mov      rax, qword ptr [rsp + 2080]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2088
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2080]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
path_change_extension ENDP

; path_is_absolute(const wchar_t *path) -> bool
path_is_absolute PROC FRAME
    push_nv  rsi
    frame_space 32
    .endprolog
    test     rcx, rcx
    je       L_next
    mov      rsi, rcx
    movzx    ecx, word ptr [rcx]
    test     ecx, ecx
    je       L_next
    mov      eax, 2
    cmp      ecx, 47
    je       L_branch
    cmp      ecx, 92
    jne      L_do_wide_class
L_branch:
    movzx    eax, word ptr [rsi + rax]
    cmp      ax, 92
    sete     cl
    cmp      ax, 47
    sete     al
    or       al, cl
    jmp      L_return
L_do_wide_class:
    mov      dx, 259
    call     wide_class
    test     eax, eax
    je       L_next
    cmp      word ptr [rsi], 127
    ja       L_next
    mov      eax, 4
    cmp      word ptr [rsi + 2], 58
    je       L_branch
L_next:
    xor      eax, eax
L_return:
    add      rsp, 32
    pop      rsi
    ret
path_is_absolute ENDP

; path_same(const wchar_t *a, const wchar_t *b) -> bool
path_same PROC FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 4152
    .endprolog
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 4144], rax
    call     path_is_absolute
    test     al, al
    je       L_next
    mov      rcx, rsi
    call     path_is_absolute
    test     al, al
    je       L_next
    lea      rdx, [rsp + 2096]
    mov      rcx, rdi
    call     full_path
    test     al, al
    je       L_next
    lea      rdx, [rsp + 48]
    mov      rcx, rsi
    call     full_path
    test     al, al
    je       L_next
    mov      dword ptr [rsp + 32], 1
    lea      rcx, [rsp + 2096]
    lea      r8, [rsp + 48]
    mov      edx, -1
    mov      r9d, -1
    call     qword ptr [__imp_CompareStringOrdinal]
    cmp      eax, 2
    sete     al
    jmp      L_branch
L_next:
    xor      eax, eax
L_branch:
    mov      rcx, qword ptr [rsp + 4144]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 4152
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 4144]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
path_same ENDP

; full_path(const wchar_t *path, wchar_t *dst, DWORD cap) -> bool
full_path PROC PRIVATE FRAME
    push_nv  rsi
    frame_space 32
    .endprolog
    mov      rsi, rdx
    mov      edx, 1024
    mov      r8, rsi
    xor      r9d, r9d
    call     qword ptr [__imp_GetFullPathNameW]
    lea      ecx, [rax - 4]
    cmp      ecx, 1019
    ja       L_return
    mov      ecx, eax
L_test_length_length_cap:
    movzx    edx, word ptr [rsi + 2*rcx - 2]
    cmp      edx, 92
    je       L_test_length_length_cap_2
    cmp      edx, 47
    jne      L_return
L_test_length_length_cap_2:
    mov      word ptr [rsi + 2*rcx - 2], 0
    dec      rcx
    cmp      rcx, 3
    ja       L_test_length_length_cap
L_return:
    dec      eax
    cmp      eax, 1023
    setb     al
    add      rsp, 32
    pop      rsi
    ret
full_path ENDP

; folder_local_app_data(wchar_t *dst, size_t cap)
folder_local_app_data PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 576
    .endprolog
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 568], rax
    lea      rbx, [rsp + 48]
    mov      r8d, 520
    mov      rcx, rbx
    xor      edx, edx
    call     fill_bytes
    mov      qword ptr [rsp + 32], rbx
    xor      ecx, ecx
    mov      edx, 28
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SHGetFolderPathW]
    mov      rcx, rdi
    mov      rdx, rsi
    mov      r8, rbx
    call     str_copy
    mov      rax, qword ptr [rsp + 568]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 576
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 568]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
folder_local_app_data ENDP

; folder_program_data(wchar_t *dst, size_t cap)
folder_program_data PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 576
    .endprolog
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 568], rax
    lea      rbx, [rsp + 48]
    mov      r8d, 520
    mov      rcx, rbx
    xor      edx, edx
    call     fill_bytes
    mov      qword ptr [rsp + 32], rbx
    xor      ecx, ecx
    mov      edx, 35
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SHGetFolderPathW]
    mov      rcx, rdi
    mov      rdx, rsi
    mov      r8, rbx
    call     str_copy
    mov      rax, qword ptr [rsp + 568]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 576
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 568]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
folder_program_data ENDP

; folder_system(wchar_t *dst, size_t cap)
folder_system PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 576
    .endprolog
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 568], rax
    lea      rbx, [rsp + 48]
    mov      r8d, 520
    mov      rcx, rbx
    xor      edx, edx
    call     fill_bytes
    mov      qword ptr [rsp + 32], rbx
    xor      ecx, ecx
    mov      edx, 37
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SHGetFolderPathW]
    mov      rcx, rdi
    mov      rdx, rsi
    mov      r8, rbx
    call     str_copy
    mov      rax, qword ptr [rsp + 568]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 576
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 568]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
folder_system ENDP

; app_data_directory(wchar_t *dst, size_t cap)
app_data_directory PROC FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 2616
    .endprolog
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2608], rax
    call     app_is_development
    test     al, al
    je       L_do_fill_bytes
    lea      rcx, [s_mcu_dev_data]
    lea      rdx, [rsp + 40]
    mov      r8d, 1024
    call     qword ptr [__imp_GetEnvironmentVariableW]
    add      eax, -1024
    cmp      eax, -1023
    jae      L_do_str_copy
L_do_fill_bytes:
    lea      rbx, [rsp + 2088]
    mov      r8d, 520
    mov      rcx, rbx
    xor      edx, edx
    call     fill_bytes
    mov      qword ptr [rsp + 32], rbx
    xor      ecx, ecx
    mov      edx, 28
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SHGetFolderPathW]
    lea      r14, [rsp + 40]
    mov      edx, 1024
    mov      rcx, r14
    mov      r8, rbx
    call     str_copy
    call     app_is_development
    lea      rcx, [s_mediacenterupdater_dev]
    lea      r9, [s_mediacenterupdater]
    test     al, al
    cmovne   r9, rcx
    mov      rcx, rdi
    mov      rdx, rsi
    mov      r8, r14
    call     path_join
    jmp      L_branch
L_do_str_copy:
    lea      r8, [rsp + 40]
    mov      rcx, rdi
    mov      rdx, rsi
    call     str_copy
L_branch:
    mov      rax, qword ptr [rsp + 2608]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2616
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2608]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
app_data_directory ENDP

; app_exe_path(wchar_t *dst, size_t cap)
app_exe_path PROC FRAME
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
    mov      r8d, 2048
    mov      rcx, rbx
    xor      edx, edx
    call     fill_bytes
    xor      ecx, ecx
    mov      rdx, rbx
    mov      r8d, 1024
    call     qword ptr [__imp_GetModuleFileNameW]
    mov      rcx, rdi
    mov      rdx, rsi
    mov      r8, rbx
    call     str_copy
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
app_exe_path ENDP

; app_exe_directory(wchar_t *dst, size_t cap)
app_exe_directory PROC FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 4136
    .endprolog
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 4128], rax
    lea      rbx, [rsp + 2080]
    mov      r8d, 2048
    mov      rcx, rbx
    xor      edx, edx
    call     fill_bytes
    xor      ecx, ecx
    mov      rdx, rbx
    mov      r8d, 1024
    call     qword ptr [__imp_GetModuleFileNameW]
    lea      r14, [rsp + 32]
    mov      edx, 1024
    mov      rcx, r14
    mov      r8, rbx
    call     str_copy
    mov      rcx, rdi
    mov      rdx, rsi
    mov      r8, r14
    call     path_dirname
    mov      rax, qword ptr [rsp + 4128]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 4136
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 4128]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
app_exe_directory ENDP

; time_from_parts(const SYSTEMTIME *parts) -> int64_t
time_from_parts PROC FRAME
    frame_space 56
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 48], rax
    lea      rdx, [rsp + 40]
    call     qword ptr [__imp_SystemTimeToFileTime]
    test     eax, eax
    je       L_next
    mov      rax, qword ptr [rsp + 40]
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
time_from_parts ENDP

; time_to_parts(int64_t ticks, SYSTEMTIME *parts)
time_to_parts PROC FRAME
    push_nv  rsi
    frame_space 48
    .endprolog
    mov      rsi, rdx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 40], rax
    lea      rax, [rsp + 32]
    mov      qword ptr [rax], rcx
    mov      rcx, rax
    call     qword ptr [__imp_FileTimeToSystemTime]
    test     eax, eax
    jne      L_branch
    xorps    xmm0, xmm0
    movups   xmmword ptr [rsi], xmm0
L_branch:
    mov      rax, qword ptr [rsp + 40]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 48
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 40]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
time_to_parts ENDP

; time_to_local(int64_t ticks, SYSTEMTIME *local)
time_to_local PROC FRAME
    push_nv  rsi
    frame_space 64
    .endprolog
    mov      rsi, rdx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 56], rax
    lea      rax, [rsp + 48]
    mov      qword ptr [rax], rcx
    lea      rdx, [rsp + 32]
    mov      rcx, rax
    call     qword ptr [__imp_FileTimeToSystemTime]
    test     eax, eax
    jne      L_do_SystemTimeToTzSpecificLocalTimeEx
    xorps    xmm0, xmm0
    movaps   xmmword ptr [rsp + 32], xmm0
L_do_SystemTimeToTzSpecificLocalTimeEx:
    lea      rdx, [rsp + 32]
    xor      ecx, ecx
    mov      r8, rsi
    call     qword ptr [__imp_SystemTimeToTzSpecificLocalTimeEx]
    test     eax, eax
    jne      L_branch
    movaps   xmm0, xmmword ptr [rsp + 32]
    movups   xmmword ptr [rsi], xmm0
L_branch:
    mov      rax, qword ptr [rsp + 56]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 64
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 56]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
time_to_local ENDP

; time_local_to_utc(const SYSTEMTIME *local, int64_t out[2]) -> int
time_local_to_utc PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 264
    .endprolog
    mov      qword ptr [rsp + 40], rdx
    mov      rbx, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 256], rax
    movzx    ecx, word ptr [rcx]
    xor      esi, esi
    lea      r8, [rsp + 84]
    xor      edx, edx
    call     GetTimeZoneInformationForYear
    test     eax, eax
    jne      L_next
    lea      rcx, [rsp + 84]
    call     qword ptr [__imp_GetTimeZoneInformation]
L_next:
    mov      ebp, dword ptr [rsp + 84]
    mov      r14d, dword ptr [rsp + 168]
    mov      r15d, dword ptr [rsp + 252]
    cmp      word ptr [rsp + 154], 0
    setne    r12b
    cmp      r15d, r14d
    setne    dil
    mov      eax, dword ptr [rbx + 8]
    lea      rcx, [rsp + 64]
    mov      dword ptr [rcx + 8], eax
    mov      rax, qword ptr [rbx]
    mov      qword ptr [rcx], rax
    mov      dword ptr [rcx + 12], 0
    lea      rdx, [rsp + 48]
    call     qword ptr [__imp_SystemTimeToFileTime]
    test     eax, eax
    je       L_next_2
    mov      r13, qword ptr [rsp + 48]
    jmp      L_next_3
L_next_2:
    xor      r13d, r13d
L_next_3:
    and      r12b, dil
    lea      rbx, [rsp + 48]
    mov      rdi, qword ptr [rsp + 40]
L_do_time_to_local:
    add      r14d, ebp
    neg      r14d
    movsxd   rax, r14d
    imul     r14, rax, -600000000
    add      r14, r13
    mov      rcx, r14
    mov      rdx, rbx
    call     time_to_local
    movzx    eax, word ptr [rsp + 48]
    cmp      ax, word ptr [rsp + 64]
    jne      L_loop_int_i_0_i_candidates_i
    movzx    eax, word ptr [rsp + 50]
    cmp      ax, word ptr [rsp + 66]
    jne      L_loop_int_i_0_i_candidates_i
    movzx    eax, word ptr [rsp + 54]
    cmp      ax, word ptr [rsp + 70]
    jne      L_loop_int_i_0_i_candidates_i
    movzx    eax, word ptr [rsp + 56]
    cmp      ax, word ptr [rsp + 72]
    jne      L_loop_int_i_0_i_candidates_i
    movzx    eax, word ptr [rsp + 58]
    cmp      ax, word ptr [rsp + 74]
    jne      L_loop_int_i_0_i_candidates_i
    movsxd   rax, esi
    inc      esi
    mov      qword ptr [rdi + 8*rax], r14
L_loop_int_i_0_i_candidates_i:
    mov      r14d, r15d
    test     r12b, 1
    mov      r12d, 0
    jne      L_do_time_to_local
    cmp      esi, 2
    jne      L_return_count
    mov      rax, qword ptr [rdi]
    mov      rcx, qword ptr [rdi + 8]
    cmp      rax, rcx
    jle      L_return_count
    mov      qword ptr [rdi], rcx
    mov      qword ptr [rdi + 8], rax
L_return_count:
    mov      rax, qword ptr [rsp + 256]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, esi
    add      rsp, 264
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
    mov      rcx, qword ptr [rsp + 256]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
time_local_to_utc ENDP

; dto_from_ticks(int64_t ticks) -> DateTimeOffset
dto_from_ticks PROC FRAME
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
    lea      rbx, [rsp + 32]
    mov      rcx, rdx
    mov      rdx, rbx
    call     time_to_local
    lea      rdx, [rsp + 48]
    mov      rcx, rbx
    call     qword ptr [__imp_SystemTimeToFileTime]
    xor      ecx, ecx
    test     eax, eax
    je       L_next
    mov      rdx, qword ptr [rsp + 48]
    jmp      L_next_2
L_next:
    xor      edx, edx
L_next_2:
    sub      rdx, rdi
    mov      byte ptr [rsi], 1
    mov      dword ptr [rsi + 1], ecx
    mov      dword ptr [rsi + 4], ecx
    lea      rax, [rdx - 300000000]
    test     rdx, rdx
    lea      rdx, [rdx + 300000000]
    cmovns   rax, rdx
    mov      rdx, 1CA213D840BAF7D5h
    imul     rdx
    mov      qword ptr [rsi + 8], rdi
    mov      rax, rdx
    shr      rax, 63
    shr      rdx, 26
    add      edx, eax
    mov      dword ptr [rsi + 16], edx
    mov      dword ptr [rsi + 20], ecx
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
dto_from_ticks ENDP

; dto_now(void) -> DateTimeOffset
dto_now PROC FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 56
    .endprolog
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 48], rax
    lea      rdi, [rsp + 40]
    mov      rcx, rdi
    call     qword ptr [__imp_GetSystemTimeAsFileTime]
    mov      rdx, qword ptr [rdi]
    mov      rcx, rsi
    call     dto_from_ticks
    mov      rax, qword ptr [rsp + 48]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      rax, rsi
    add      rsp, 56
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 48]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
dto_now ENDP

; dto_parse(const wchar_t *text, DateTimeOffset *out) -> bool
dto_parse PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 88
    .endprolog
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 80], rax
    xor      ecx, ecx
    xor      eax, eax
L_branch:
    movzx    edx, word ptr [rdi + 2*rcx]
    lea      r8d, [rdx - 48]
    cmp      r8w, 9
    ja       L_next_4
    add      eax, eax
    lea      eax, [rax + 4*rax]
    add      eax, edx
    add      eax, -48
    inc      rcx
    cmp      rcx, 4
    jne      L_branch
    cmp      word ptr [rdi + 8], 45
    jne      L_next_4
    xor      ecx, ecx
    xor      r8d, r8d
    xor      edx, edx
L_branch_2:
    movzx    r8d, word ptr [rdi + 2*r8 + 10]
    lea      r9d, [r8 - 48]
    cmp      r9w, 9
    ja       L_next_4
    add      edx, edx
    lea      edx, [rdx + 4*rdx]
    add      edx, r8d
    add      edx, -48
    mov      r8d, 1
    test     cl, 1
    mov      cl, 1
    je       L_branch_2
    cmp      word ptr [rdi + 14], 45
    jne      L_next_4
    xor      ecx, ecx
    xor      r9d, r9d
    xor      r8d, r8d
L_branch_3:
    movzx    r9d, word ptr [rdi + 2*r9 + 16]
    lea      r10d, [r9 - 48]
    cmp      r10w, 9
    ja       L_next_4
    add      r8d, r8d
    lea      r8d, [r8 + 4*r8]
    add      r8d, r9d
    add      r8d, -48
    mov      r9d, 1
    test     cl, 1
    mov      cl, 1
    je       L_branch_3
    movzx    ecx, word ptr [rdi + 20]
    or       ecx, 32
    cmp      ecx, 116
    jne      L_next_4
    xor      ecx, ecx
    xor      r10d, r10d
    xor      r9d, r9d
L_branch_4:
    movzx    r10d, word ptr [rdi + 2*r10 + 22]
    lea      r11d, [r10 - 48]
    cmp      r11w, 9
    ja       L_next_4
    add      r9d, r9d
    lea      r9d, [r9 + 4*r9]
    add      r9d, r10d
    add      r9d, -48
    mov      r10d, 1
    test     cl, 1
    mov      cl, 1
    je       L_branch_4
    cmp      word ptr [rdi + 26], 58
    jne      L_next_4
    xor      ecx, ecx
    xor      r11d, r11d
    xor      r10d, r10d
L_branch_5:
    movzx    r11d, word ptr [rdi + 2*r11 + 28]
    lea      ebx, [r11 - 48]
    cmp      bx, 9
    ja       L_next_4
    add      r10d, r10d
    lea      r10d, [r10 + 4*r10]
    add      r10d, r11d
    add      r10d, -48
    mov      r11d, 1
    test     cl, 1
    mov      cl, 1
    je       L_branch_5
    movzx    ecx, word ptr [rdi + 32]
    cmp      cx, 58
    jne      L_test_p_l
    xor      ecx, ecx
    xor      ebx, ebx
    xor      r11d, r11d
L_branch_6:
    movzx    ebx, word ptr [rdi + 2*rbx + 34]
    lea      ebp, [rbx - 48]
    cmp      bp, 9
    ja       L_next_4
    add      r11d, r11d
    lea      r11d, [r11 + 4*r11]
    add      r11d, ebx
    add      r11d, -48
    mov      ebx, 1
    test     cl, 1
    mov      cl, 1
    je       L_branch_6
    movzx    ecx, word ptr [rdi + 38]
    add      rdi, 38
    jmp      L_test_p_l_2
L_test_p_l:
    add      rdi, 32
    xor      r11d, r11d
L_test_p_l_2:
    cmp      cx, 46
    jne      L_next
    movzx    ecx, word ptr [rdi + 2]
    lea      ebp, [rcx - 48]
    xor      ebx, ebx
    cmp      bp, 9
    ja       L_branch_9
    add      rdi, 2
    xor      r14d, r14d
L_test_digits_7:
    cmp      ebx, 6
    jg       L_loop_p_l_0_p_l_9
    lea      r14, [r14 + 4*r14]
    and      ecx, 15
    lea      r14, [rcx + 2*r14]
    inc      ebx
L_loop_p_l_0_p_l_9:
    movzx    ecx, word ptr [rdi + 2]
    add      rdi, 2
    mov      ebp, ecx
    add      ebp, -48
    cmp      bp, 10
    jb       L_test_digits_7
    test     ebx, ebx
    je       L_next_4
    cmp      ebx, 6
    jg       L_next_2
    add      ebx, -7
L_loop_digits_7_digits:
    add      r14, r14
    lea      r14, [r14 + 4*r14]
    inc      ebx
    jne      L_loop_digits_7_digits
    jmp      L_next_2
L_next:
    xor      r14d, r14d
L_next_2:
    lea      rcx, [rsp + 48]
    mov      word ptr [rcx], ax
    mov      word ptr [rcx + 2], dx
    xor      ebx, ebx
    mov      word ptr [rcx + 4], bx
    mov      word ptr [rcx + 6], r8w
    mov      word ptr [rcx + 8], r9w
    mov      word ptr [rcx + 10], r10w
    mov      word ptr [rcx + 12], r11w
    mov      word ptr [rcx + 14], bx
    lea      rdx, [rsp + 40]
    call     qword ptr [__imp_SystemTimeToFileTime]
    test     eax, eax
    je       L_branch_9
    mov      r15, qword ptr [rsp + 40]
    movzx    eax, word ptr [rdi]
    movzx    ecx, ax
    cmp      ecx, 89
    jg       L_test_p_l_z_p_l_z
    cmp      ecx, 43
    je       L_next_3
    cmp      ecx, 45
    jne      L_do_time_local_to_utc
L_next_3:
    xor      ecx, ecx
    xor      edx, edx
    xor      r8d, r8d
L_branch_7:
    movzx    r8d, word ptr [rdi + 2*r8 + 2]
    lea      r9d, [r8 - 48]
    cmp      r9w, 9
    ja       L_next_4
    lea      ecx, [rcx + 4*rcx]
    lea      ecx, [r8 + 2*rcx]
    add      ecx, -48
    mov      r8d, 1
    test     dl, 1
    mov      dl, 1
    je       L_branch_7
    xor      r8d, r8d
    cmp      word ptr [rdi + 6], 58
    mov      ebx, 0
    jne      L_branch_9
    xor      edx, edx
    xor      r9d, r9d
L_branch_8:
    movzx    r9d, word ptr [rdi + 2*r9 + 8]
    lea      r10d, [r9 - 48]
    cmp      r10w, 9
    ja       L_next_4
    lea      r8d, [r8 + 4*r8]
    lea      r8d, [r9 + 2*r8]
    add      r8d, -48
    mov      r9d, 1
    test     dl, 1
    mov      dl, 1
    je       L_branch_8
    xor      ebx, ebx
    cmp      ecx, 14
    jg       L_branch_9
    cmp      r8d, 59
    jg       L_branch_9
    cmp      ecx, 14
    jne      L_set_offset
    test     r8d, r8d
    jne      L_next_4
L_set_offset:
    add      rdi, 12
    imul     ecx, ecx, 60
    add      r8d, ecx
    mov      edx, r8d
    neg      edx
    cmp      ax, 45
    cmovne   edx, r8d
    jmp      L_test_p
L_test_p_l_z_p_l_z:
    cmp      ecx, 122
    je       L_test_p_l_z_p_l_z_2
    cmp      ecx, 90
    jne      L_do_time_local_to_utc
L_test_p_l_z_p_l_z_2:
    add      rdi, 2
    xor      edx, edx
    jmp      L_test_p
L_do_time_local_to_utc:
    ; No offset means local time.
    lea      rcx, [rsp + 48]
    lea      rdx, [rsp + 64]
    call     time_local_to_utc
    test     eax, eax
    je       L_next_4
    mov      rax, r15
    sub      rax, qword ptr [rsp + 64]
    mov      rcx, 1CA213D840BAF7D5h
    imul     rcx
    mov      rax, rdx
    shr      rax, 63
    shr      rdx, 26
    add      edx, eax
L_test_p:
    cmp      word ptr [rdi], 0
    je       L_set_out_has
L_next_4:
    xor      ebx, ebx
L_branch_9:
    mov      rax, qword ptr [rsp + 80]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebx
    add      rsp, 88
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_set_out_has:
    add      r15, r14
    mov      byte ptr [rsi], 1
    movsxd   rax, edx
    imul     rcx, rax, -600000000
    add      rcx, r15
    mov      qword ptr [rsi + 8], rcx
    mov      dword ptr [rsi + 16], eax
    mov      bl, 1
    jmp      L_branch_9
L_cookie_error:
    mov      rcx, qword ptr [rsp + 80]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
dto_parse ENDP

; dto_format(const DateTimeOffset *value, wchar_t *dst, size_t cap)
dto_format PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 144
    .endprolog
    mov      rsi, r8
    mov      rdi, rdx
    mov      r14, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 136], rax
    movsxd   rax, dword ptr [rcx + 16]
    imul     rbx, rax, 600000000
    add      rbx, qword ptr [rcx + 8]
    lea      rcx, [rsp + 128]
    mov      qword ptr [rcx], rbx
    lea      rdx, [rsp + 112]
    call     qword ptr [__imp_FileTimeToSystemTime]
    test     eax, eax
    je       L_test_filetimetosystemtime_tim
    movzx    ebp, word ptr [rsp + 124]
    movzx    r11d, word ptr [rsp + 122]
    movzx    r10d, word ptr [rsp + 120]
    movzx    r8d, word ptr [rsp + 118]
    movzx    ecx, word ptr [rsp + 114]
    movzx    r9d, word ptr [rsp + 112]
    jmp      L_next
L_test_filetimetosystemtime_tim:
    xorps    xmm0, xmm0
    movaps   xmmword ptr [rsp + 112], xmm0
    xor      r9d, r9d
    xor      ecx, ecx
    xor      r8d, r8d
    xor      r10d, r10d
    xor      r11d, r11d
    xor      ebp, ebp
L_next:
    mov      eax, dword ptr [r14 + 16]
    mov      edx, eax
    neg      edx
    cmovs    edx, eax
    movsxd   r14, edx
    imul     r15, r14, -2004318071
    shr      r15, 32
    add      r15d, r14d
    mov      edx, r15d
    shr      edx, 31
    sar      r15d, 5
    add      r15d, edx
    imul     edx, r15d, 60
    sub      r14d, edx
    shr      eax, 31
    lea      r12d, [2*rax + 43]
    mov      rdx, -2972493582642298179
    mov      rax, rbx
    imul     rdx
    add      rdx, rbx
    mov      rax, rdx
    shr      rax, 63
    shr      rdx, 23
    add      edx, eax
    imul     eax, edx, 10000000
    sub      ebx, eax
    mov      dword ptr [rsp + 64], ebp
    mov      dword ptr [rsp + 56], r11d
    mov      dword ptr [rsp + 48], r10d
    mov      dword ptr [rsp + 40], r8d
    mov      dword ptr [rsp + 32], ecx
    mov      dword ptr [rsp + 80], r12d
    mov      dword ptr [rsp + 72], ebx
    mov      dword ptr [rsp + 88], r15d
    mov      dword ptr [rsp + 96], r14d
    lea      r8, [s_04d_02d_02dt_02d_02d_02d_07d_c_02d_02d]
    mov      rcx, rdi
    mov      rdx, rsi
    call     str_fmt
    mov      rax, qword ptr [rsp + 136]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 144
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 136]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
dto_format ENDP

; time_format_local(int64_t ticks, const wchar_t *date_format, const wchar_t *joiner, const wchar_t
; *time_format, wchar_t *dst, size_t cap)
time_format_local PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 408
    .endprolog
    mov      r14, r9
    mov      rsi, r8
    mov      r12, rdx
    mov      rbx, qword ptr [rsp + 520]
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 400], rax
    lea      r13, [rsp + 64]
    mov      rdx, r13
    call     time_to_local
    lea      r15, [rsp + 240]
    mov      r8d, 160
    mov      rcx, r15
    xor      edx, edx
    call     fill_bytes
    lea      rbp, [rsp + 80]
    mov      r8d, 160
    mov      rcx, rbp
    xor      edx, edx
    call     fill_bytes
    mov      edi, 80
    mov      dword ptr [rsp + 40], edi
    mov      qword ptr [rsp + 32], r15
    mov      qword ptr [rsp + 48], 0
    xor      ecx, ecx
    xor      edx, edx
    mov      r8, r13
    mov      r9, r12
    call     qword ptr [__imp_GetDateFormatEx]
    mov      dword ptr [rsp + 40], edi
    mov      qword ptr [rsp + 32], rbp
    xor      ecx, ecx
    xor      edx, edx
    mov      r8, r13
    mov      r9, r14
    call     qword ptr [__imp_GetTimeFormatEx]
    mov      qword ptr [rsp + 40], rbp
    mov      qword ptr [rsp + 32], rsi
    lea      r8, [s_s_s_s]
    mov      rcx, qword ptr [rsp + 512]
    mov      rdx, rbx
    mov      r9, r15
    call     str_fmt
    mov      rax, qword ptr [rsp + 400]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 408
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
    mov      rcx, qword ptr [rsp + 400]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
time_format_local ENDP

; err_set(Err *err, ErrKind kind, const wchar_t *format, ...) -> bool
err_set PROC FRAME
    frame_space 56
    .endprolog
    mov      qword ptr [rsp + 88], r9
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 48], rax
    test     rcx, rcx
    je       L_branch
    mov      dword ptr [rcx], edx
    lea      r9, [rsp + 88]
    mov      qword ptr [rsp + 40], r9
    add      rcx, 4
    mov      edx, 1024
    call     str_vfmt
L_branch:
    mov      rax, qword ptr [rsp + 48]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    xor      eax, eax
    add      rsp, 56
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 48]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
err_set ENDP

END
