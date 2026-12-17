; URL handling and synchronous WinHTTP requests with bounded responses.
; A request returns redirects to the provider for validation. Only successful
; file responses are opened for writing. Streaming and in-memory limits are separate.
include native.inc

EXTERN check_stack_cookie:PROC
EXTERN copy_bytes:PROC
EXTERN err_set:PROC
EXTERN fill_bytes:PROC
EXTERN parse_length:PROC
EXTERN probe_stack:PROC
EXTERN str_copy:PROC
EXTERN str_fmt:PROC
EXTERN str_ieq:PROC
EXTERN wide_compare:PROC
EXTERN wide_find_last:PROC
EXTERN wide_length:PROC
EXTERN wide_search:PROC
EXTERN wide_span_until:PROC
EXTERN wide_to_utf8:PROC
EXTERN xalloc:PROC
EXTERN xfree:PROC
EXTERN xmalloc:PROC
EXTERN xrealloc:PROC
EXTERN __imp_AcquireSRWLockExclusive:QWORD
EXTERN __imp_CloseHandle:QWORD
EXTERN __imp_CreateFileW:QWORD
EXTERN __imp_DeleteFileW:QWORD
EXTERN __imp_GetLastError:QWORD
EXTERN __imp_GetTickCount64:QWORD
EXTERN __imp_ReleaseSRWLockExclusive:QWORD
EXTERN __imp_WinHttpCloseHandle:QWORD
EXTERN __imp_WinHttpConnect:QWORD
EXTERN __imp_WinHttpOpen:QWORD
EXTERN __imp_WinHttpOpenRequest:QWORD
EXTERN __imp_WinHttpQueryHeaders:QWORD
EXTERN __imp_WinHttpReadData:QWORD
EXTERN __imp_WinHttpReceiveResponse:QWORD
EXTERN __imp_WinHttpSendRequest:QWORD
EXTERN __imp_WinHttpSetOption:QWORD
EXTERN __imp_WinHttpSetTimeouts:QWORD
EXTERN __imp_WriteFile:QWORD
EXTERN stack_cookie:QWORD

.const
align 8
s_scheme_separator LABEL BYTE
    wide     "://"
    dw       0
align 8
s_path_start LABEL BYTE
    wide     "/?#"
    dw       0
align 8
s_https LABEL BYTE
    wide     "https"
    dw       0
align 8
s_http LABEL BYTE
    wide     "http"
    dw       0
align 4
s_query_start LABEL BYTE
    wide     "?#"
    dw       0
align 4
s_slash LABEL BYTE
    wide     "/"
    dw       0
align 4
s_fragment LABEL BYTE
    wide     "#"
    dw       0
align 8
s_localhost LABEL BYTE
    wide     "localhost"
    dw       0
align 8
s_loopback LABEL BYTE
    wide     "loopback"
    dw       0
align 8
s_1 LABEL BYTE
    wide     "[::1]"
    dw       0
align 8
s_s_s_s_s_s LABEL BYTE
    wide     "%s://%s%s%s%s"
    dw       0
align 8
s_s_s_d_s_s_s LABEL BYTE
    wide     "%s://%s:%d%s%s%s"
    dw       0
align 8
s_s_s LABEL BYTE
    wide     "%s:%s"
    dw       0
align 8
s_s_s_2 LABEL BYTE
    wide     "%s%s"
    dw       0
align 8
s_s_s_s LABEL BYTE
    wide     "%s%s%s"
    dw       0
align 8
url_escape_data_hex LABEL BYTE
    wide     "0123456789ABCDEF"
    dw       0
align 8
s_get LABEL BYTE
    wide     "GET"
    dw       0
align 8
s_head LABEL BYTE
    wide     "HEAD"
    dw       0
align 16
s_the_server_could_not_be_reached LABEL BYTE
    wide     "The server could not be reached."
    dw       0
align 8
s_the_request_timed_out LABEL BYTE
    wide     "The request timed out."
    dw       0
align 16
s_the_response_could_not_be_saved LABEL BYTE
    wide     "The response could not be saved."
    dw       0
align 8
s_mediacenterupdater_1_0 LABEL BYTE
    wide     "MediaCenterUpdater/1.0"
    dw       0

.data?
align 8
session_for_lock db 8 dup(?)
align 8
session_for_direct_session db 8 dup(?)
align 8
session_for_proxy_session db 8 dup(?)

.code

; url_parse(const wchar_t *text, Url *out) -> bool
url_parse PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      rsi, rdx
    mov      rbx, rcx
    mov      r8d, URL_BYTES
    mov      rcx, rdx
    xor      edx, edx
    call     fill_bytes
    movzx    edx, word ptr [rbx]
    test     dx, dx
    je       L_do_wide_search
    lea      rcx, [rbx + 2]
L_test_p_0x20_p_0x7f_p_l:
    cmp      dx, 33
    jb       L_next_2
    xor      eax, eax
    cmp      dx, 92
    je       L_return
    movzx    edx, dx
    cmp      edx, 127
    je       L_return
    movzx    edx, word ptr [rcx]
    add      rcx, 2
    test     dx, dx
    jne      L_test_p_0x20_p_0x7f_p_l
L_do_wide_search:
    lea      rdx, [s_scheme_separator]
    mov      rcx, rbx
    call     wide_search
    mov      rdi, rax
    xor      eax, eax
    test     rdi, rdi
    je       L_return
    mov      r14, rdi
    sub      r14, rbx
    je       L_return
    cmp      r14, 31
    ja       L_next_2
    mov      rcx, rsi
    mov      rdx, rbx
    mov      r8, r14
    call     copy_bytes
    mov      word ptr [rsi + r14], 0
    movzx    ecx, word ptr [rsi]
    test     cx, cx
    je       L_do_wide_span_until
    mov      rdx, 680000000000h
    mov      r9d, ecx
    mov      r8, rsi
L_test_p_l_a_p_l_z:
    mov      eax, r9d
    and      eax, -33
    add      eax, -65
    cmp      ax, 26
    jb       L_loop_const_wchar_t_p_out_sche
    cmp      r8, rsi
    jbe      L_next_2
    lea      eax, [r9 - 48]
    cmp      ax, 10
    jb       L_loop_const_wchar_t_p_out_sche
    xor      eax, eax
    cmp      r9w, 46
    ja       L_return
    movzx    r9d, r9w
    bt       rdx, r9
    jae      L_return
L_loop_const_wchar_t_p_out_sche:
    movzx    r9d, word ptr [r8 + 2]
    add      r8, 2
    test     r9w, r9w
    jne      L_test_p_l_a_p_l_z
    lea      rax, [rsi + 2]
L_loop_text_text:
    lea      edx, [rcx - 65]
    cmp      dx, 25
    ja       L_loop_text_text_2
    or       ecx, 32
    mov      word ptr [rax - 2], cx
L_loop_text_text_2:
    movzx    ecx, word ptr [rax]
    add      rax, 2
    test     cx, cx
    jne      L_loop_text_text
L_do_wide_span_until:
    lea      rbx, [rdi + 6]
    lea      rdx, [s_path_start]
    mov      rcx, rbx
    call     wide_span_until
    mov      r14, rax
    lea      r12, [2*rax + 6]
    test     rax, rax
    je       L_test_host_l_2
    mov      eax, 6
    mov      r13d, 6
L_loop_const_wchar_t_p_authorit:
    cmp      word ptr [rdi + rax], 64
    lea      rax, [rax + 2]
    cmove    r13, rax
    cmp      rax, r12
    jb       L_loop_const_wchar_t_p_authorit
    lea      rbp, [rdi + r13]
    cmp      r13, 6
    je       L_test_host_l
    cmp      r13, 8
    je       L_next_2
    lea      r15, [r13 - 8]
    cmp      r15, 511
    ja       L_next_2
    lea      rcx, [rsi + 32]
    mov      rdx, rbx
    mov      r8, r15
    call     copy_bytes
    mov      word ptr [rsi + r15 + 32], 0
L_test_host_l:
    mov      rbx, rbp
    jmp      L_test_host_l_3
L_test_host_l_2:
    mov      r13d, 6
L_test_host_l_3:
    lea      rdi, [rdi + 2*r14]
    add      rdi, 6
    movzx    eax, word ptr [rbx]
    cmp      ax, 91
    jne      L_loop_host_end_authority_end_h
    mov      r15, rbx
    cmp      r13, r12
    jae      L_test_host_end_authority_end_2
    lea      rax, [rbx + 2]
L_test_host_end_authority_end:
    mov      r15, rax
    cmp      rax, rdi
    jae      L_test_host_end_authority_end_2
    lea      rax, [r15 + 2]
    cmp      word ptr [r15], 93
    jne      L_test_host_end_authority_end
L_test_host_end_authority_end_2:
    cmp      r15, rdi
    je       L_next_2
    lea      r14, [r15 + 2]
    cmp      r14, rdi
    jae      L_test_host_end_host_copy_part_3
    cmp      word ptr [r14], 58
    jne      L_next_2
    add      r15, 4
    jmp      L_test_host_end_host_copy_part_4
L_loop_host_end_authority_end_h:
    cmp      r13, r12
    jae      L_next_2
    mov      r14, rbx
    cmp      ax, 58
    je       L_test_host_end_host_copy_part_2
    lea      r14, [rbx + 2]
    xor      r15d, r15d
L_test_host_end_host_copy_part:
    cmp      r14, rdi
    jae      L_do_copy_bytes
    lea      rax, [r14 + 2]
    cmp      word ptr [r14], 58
    mov      r14, rax
    jne      L_test_host_end_host_copy_part
    add      rax, -2
    mov      r14, rax
L_test_host_end_host_copy_part_2:
    lea      r15, [r14 + 2]
    jmp      L_test_host_end_host_copy_part_4
L_test_host_end_host_copy_part_3:
    xor      r15d, r15d
L_test_host_end_host_copy_part_4:
    cmp      r14, rbx
    je       L_next_2
L_do_copy_bytes:
    sub      r14, rbx
    cmp      r14, 511
    ja       L_next_2
    lea      rcx, [rsi + 544]
    mov      rdx, rbx
    mov      r8, r14
    call     copy_bytes
    mov      word ptr [rsi + r14 + 544], 0
    movzx    eax, word ptr [rsi + 544]
    test     ax, ax
    je       L_test_port
    lea      rcx, [rsi + 546]
L_loop_text_text_3:
    lea      edx, [rax - 65]
    cmp      dx, 25
    ja       L_loop_text_text_4
    or       eax, 32
    mov      word ptr [rcx - 2], ax
L_loop_text_text_4:
    movzx    eax, word ptr [rcx]
    add      rcx, 2
    test     ax, ax
    jne      L_loop_text_text_3
L_test_port:
    test     r15, r15
    je       L_do_wide_compare
    xor      eax, eax
    mov      rcx, rdi
    sub      rcx, r15
    jbe      L_return
    cmp      rcx, 10
    jg       L_return
    xor      eax, eax
L_test_p_l_0_p_l_9:
    movzx    ecx, word ptr [r15]
    lea      edx, [rcx - 58]
    cmp      dx, -10
    jb       L_next_2
    lea      eax, [rax + 4*rax]
    lea      eax, [rcx + 2*rax]
    add      eax, -48
    add      r15, 2
    cmp      r15, rdi
    jb       L_test_p_l_0_p_l_9
    lea      ecx, [rax - 65536]
    cmp      ecx, -65535
    jae      L_do_wide_span_until_2
    jmp      L_next_2
L_do_wide_compare:
    lea      rdx, [s_https]
    mov      rcx, rsi
    call     wide_compare
    test     eax, eax
    je       L_next
    lea      rdx, [s_http]
    mov      rcx, rsi
    call     wide_compare
    xor      ecx, ecx
    test     eax, eax
    mov      eax, 80
    cmovne   eax, ecx
    jmp      L_do_wide_span_until_2
L_next:
    mov      eax, 443
L_do_wide_span_until_2:
    mov      dword ptr [rsi + 1056], eax
    lea      rdx, [s_query_start]
    mov      rcx, rdi
    call     wide_span_until
    mov      rbx, rax
    test     rax, rax
    je       L_do_str_copy
    cmp      rbx, 2083
    ja       L_next_2
    lea      r14, [rbx + rbx]
    lea      rcx, [rsi + 1060]
    mov      rdx, rdi
    mov      r8, r14
    call     copy_bytes
    mov      word ptr [rsi + r14 + 1060], 0
    jmp      L_do_wide_span_until_3
L_do_str_copy:
    lea      rcx, [rsi + 1060]
    lea      r8, [s_slash]
    mov      edx, URL_CHARS
    call     str_copy
L_do_wide_span_until_3:
    lea      rbx, [rdi + 2*rbx]
    lea      rdx, [s_fragment]
    mov      rcx, rbx
    call     wide_span_until
    cmp      rax, 2083
    ja       L_next_2
    mov      r14, rax
    lea      rdi, [rbx + 2*rax]
    add      rax, rax
    lea      rcx, [rsi + 5228]
    mov      rdx, rbx
    mov      r8, rax
    call     copy_bytes
    mov      word ptr [rsi + 2*r14 + 5228], 0
    mov      rcx, rdi
    call     wide_length
    cmp      rax, 2083
    ja       L_next_2
    mov      rbx, rax
    add      rax, rax
    lea      rcx, [rsi + 9396]
    mov      rdx, rdi
    mov      r8, rax
    call     copy_bytes
    mov      word ptr [rsi + 2*rbx + 9396], 0
    mov      al, 1
    jmp      L_return
L_next_2:
    xor      eax, eax
L_return:
    add      rsp, 40
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
url_parse ENDP

; url_is_http(const Url *url) -> bool
url_is_http PROC FRAME
    push_nv  rsi
    frame_space 32
    .endprolog
    mov      rsi, rcx
    lea      rdx, [s_http]
    call     wide_compare
    test     eax, eax
    je       L_next
    lea      rdx, [s_https]
    mov      rcx, rsi
    call     wide_compare
    test     eax, eax
    sete     al
    jmp      L_return
L_next:
    mov      al, 1
L_return:
    add      rsp, 32
    pop      rsi
    ret
url_is_http ENDP

; url_is_loopback(const Url *url) -> bool
url_is_loopback PROC FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    mov      rsi, rcx
    add      rsi, 544
    lea      rdx, [s_localhost]
    mov      rcx, rsi
    call     wide_compare
    mov      dil, 1
    test     eax, eax
    je       L_return
    lea      rdx, [s_loopback]
    mov      rcx, rsi
    call     wide_compare
    test     eax, eax
    je       L_return
    lea      rdx, [s_1]
    mov      rcx, rsi
    call     wide_compare
    test     eax, eax
    je       L_return
    mov      ecx, -1
    xor      eax, eax
L_test_p_l_0_p_l_9:
    movzx    edx, word ptr [rsi]
    lea      r8d, [rdx - 48]
    cmp      r8w, 9
    ja       L_test_p_l_p
    xor      edi, edi
    test     ecx, ecx
    cmovle   ecx, edi
    lea      ecx, [rcx + 4*rcx]
    lea      ecx, [rdx + 2*rcx]
    add      ecx, -48
    cmp      ecx, 255
    ja       L_return
    jmp      L_loop_const_wchar_t_p_url_host
L_test_p_l_p:
    cmp      edx, 46
    je       L_test_value_0_parts_0_value_12
    test     edx, edx
    jne      L_test_p_l_p_2
L_test_value_0_parts_0_value_12:
    test     ecx, ecx
    js       L_test_p_l_p_2
    test     eax, eax
    jne      L_branch
    cmp      ecx, 127
    jne      L_test_p_l_p_2
L_branch:
    inc      eax
    mov      ecx, -1
    test     edx, edx
    je       L_return_parts_4
L_loop_const_wchar_t_p_url_host:
    ; 127.0.0.0/8 written as four decimal parts.
    add      rsi, 2
    jmp      L_test_p_l_0_p_l_9
L_test_p_l_p_2:
    xor      edi, edi
    jmp      L_return
L_return_parts_4:
    cmp      eax, 4
    sete     dil
L_return:
    mov      eax, edi
    add      rsp, 40
    pop      rdi
    pop      rsi
    ret
url_is_loopback ENDP

; url_format(const Url *url, wchar_t *dst, size_t cap)
url_format PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 80
    .endprolog
    mov      rdi, r8
    mov      rbx, rdx
    mov      rsi, rcx
    lea      rdx, [s_https]
    call     wide_compare
    test     eax, eax
    jne      L_do_wide_compare
    cmp      dword ptr [rsi + 1056], 443
    je       L_test_default_port
L_do_wide_compare:
    lea      rdx, [s_http]
    mov      rcx, rsi
    call     wide_compare
    mov      ecx, dword ptr [rsi + 1056]
    mov      edx, ecx
    xor      edx, 80
    or       edx, eax
    sete     al
    test     ecx, ecx
    sete     dl
    or       dl, al
    cmp      dl, 1
    jne      L_next
L_test_default_port:
    lea      rax, [rsi + 9396]
    lea      rcx, [rsi + 5228]
    lea      rdx, [rsi + 1060]
    lea      r8, [rsi + 544]
    mov      qword ptr [rsp + 56], rax
    mov      qword ptr [rsp + 48], rcx
    mov      qword ptr [rsp + 40], rdx
    mov      qword ptr [rsp + 32], r8
    lea      r8, [s_s_s_s_s_s]
    jmp      L_do_str_fmt
L_next:
    lea      rax, [rsi + 9396]
    lea      rdx, [rsi + 5228]
    lea      r8, [rsi + 1060]
    lea      r9, [rsi + 544]
    mov      qword ptr [rsp + 64], rax
    mov      qword ptr [rsp + 56], rdx
    mov      qword ptr [rsp + 48], r8
    mov      dword ptr [rsp + 40], ecx
    mov      qword ptr [rsp + 32], r9
    lea      r8, [s_s_s_d_s_s_s]
L_do_str_fmt:
    mov      rcx, rbx
    mov      rdx, rdi
    mov      r9, rsi
    call     str_fmt
    nop
    add      rsp, 80
    pop      rbx
    pop      rdi
    pop      rsi
    ret
url_format ENDP

; url_resolve(const Url *base, const wchar_t *reference, Url *out) -> bool
url_resolve PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 18592
    .endprolog
    mov      rdi, r8
    mov      rbx, rdx
    mov      r14, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 18584], rax
    mov      ecx, 12504
    call     xalloc
    mov      rsi, rax
    lea      r15, [rsp + 4220]
    mov      r8d, URL_BYTES
    mov      rcx, r15
    mov      rdx, r14
    call     copy_bytes
    xor      eax, eax
    mov      word ptr [r15 + 9396], ax
    mov      word ptr [r15 + 5228], ax
    mov      word ptr [r15 + 1060], ax
    lea      rdx, [rsp + 17784]
    mov      r8d, 400
    mov      rcx, r15
    call     url_format
    lea      rdx, [s_scheme_separator]
    mov      rcx, rbx
    call     wide_search
    test     rax, rax
    je       L_test_reference_0_l_reference
    mov      r15, rax
    sub      r15, rbx
    sar      r15, 1
    cmp      r15, 15
    jg       L_test_reference_0_l_reference
    lea      rdx, [s_path_start]
    mov      rcx, rbx
    call     wide_span_until
    cmp      rax, r15
    jbe      L_test_reference_0_l_reference
    mov      edx, 6252
    mov      rcx, rsi
    mov      r8, rbx
    call     str_copy
    jmp      L_do_wide_length
L_test_reference_0_l_reference:
    movzx    eax, word ptr [rbx]
    cmp      eax, 46
    jg       L_test_reference_0_l_reference_2
    test     eax, eax
    je       L_branch
    cmp      eax, 35
    je       L_branch
    jmp      L_do_str_copy
L_test_reference_0_l_reference_2:
    cmp      eax, 63
    je       L_branch
    cmp      eax, 47
    jne      L_do_str_copy
    cmp      word ptr [rbx + 2], 47
    jne      L_test_reference_0_l
    mov      qword ptr [rsp + 32], rbx
    lea      r8, [s_s_s]
    mov      edx, 6252
    mov      rcx, rsi
    mov      r9, r14
    jmp      L_do_str_fmt
L_branch:
    add      r14, 1060
    mov      qword ptr [rsp + 40], rbx
    mov      qword ptr [rsp + 32], r14
    jmp      L_next_2
L_do_str_copy:
    add      r14, 1060
    lea      r15, [rsp + 52]
    mov      edx, URL_CHARS
    mov      rcx, r15
    mov      r8, r14
    call     str_copy
    mov      rcx, r15
    mov      dx, 47
    call     wide_find_last
    test     rax, rax
    je       L_next
    mov      word ptr [rax + 2], 0
L_next:
    mov      qword ptr [rsp + 40], rbx
    mov      qword ptr [rsp + 32], r15
L_next_2:
    lea      r8, [s_s_s_s]
L_next_3:
    lea      r9, [rsp + 17784]
    mov      edx, 6252
    mov      rcx, rsi
L_do_str_fmt:
    call     str_fmt
L_do_wide_length:
    mov      rcx, rsi
    call     wide_length
    cmp      rax, 2083
    ja       L_next_4
    mov      rcx, rsi
    mov      rdx, rdi
    call     url_parse
    mov      edi, eax
    jmp      L_do_xfree
L_next_4:
    xor      edi, edi
L_do_xfree:
    mov      rcx, rsi
    call     xfree
    mov      rax, qword ptr [rsp + 18584]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, edi
    add      rsp, 18592
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_test_reference_0_l:
    mov      qword ptr [rsp + 32], rbx
    lea      r8, [s_s_s_2]
    jmp      L_next_3
L_cookie_error:
    mov      rcx, qword ptr [rsp + 18584]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
url_resolve ENDP

; url_escape_data(const wchar_t *text, wchar_t *dst, size_t cap)
url_escape_data PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rsi, r8
    mov      rdi, rdx
    xor      edx, edx
    call     wide_to_utf8
    test     rsi, rsi
    je       L_branch
    mov      word ptr [rdi], 0
    mov      r10b, byte ptr [rax]
    test     r10b, r10b
    sete     cl
    cmp      rsi, 1
    sete     dl
    or       dl, cl
    jne      L_branch
    mov      r9d, 1
    xor      r8d, r8d
    lea      rcx, [url_escape_data_hex]
    mov      rdx, rax
L_test_p_a_p_z:
    lea      ebx, [r10 - 48]
    movzx    r11d, r10b
    cmp      bl, 10
    jb       L_next
    and      r10b, -33
    add      r10b, -65
    cmp      r10b, 26
    jb       L_next
    lea      r10d, [r11 - 45]
    cmp      r10d, 2
    jb       L_next
    cmp      r11d, 126
    je       L_next
    cmp      r11d, 95
    jne      L_test_n_3_cap
L_next:
    mov      word ptr [rdi + 2*r8], r11w
L_set_dst_n:
    mov      r8, r9
    mov      word ptr [rdi + 2*r9], 0
    inc      r9
    cmp      r9, rsi
    jae      L_branch
    mov      r10b, byte ptr [rdx + 1]
    inc      rdx
    test     r10b, r10b
    jne      L_test_p_a_p_z
    jmp      L_branch
L_test_n_3_cap:
    lea      r10, [r8 + 3]
    cmp      r10, rsi
    jae      L_branch
    mov      word ptr [rdi + 2*r8], 37
    movzx    r11d, byte ptr [rdx]
    shr      r11d, 4
    movzx    r11d, word ptr [rcx + 2*r11]
    mov      word ptr [rdi + 2*r9], r11w
    movzx    r9d, byte ptr [rdx]
    and      r9d, 15
    movzx    r9d, word ptr [rcx + 2*r9]
    mov      word ptr [rdi + 2*r8 + 4], r9w
    mov      r9, r10
    jmp      L_set_dst_n
L_branch:
    mov      rcx, rax
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    jmp      xfree
url_escape_data ENDP

; http_send(void *context, const HttpRequest *request, HttpResponse *response) -> HttpStatus
http_send PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 232
    .endprolog
    mov      rsi, r8
    mov      r15, rdx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 224], rax
    mov      r8d, 4200
    mov      rcx, rsi
    xor      edx, edx
    call     fill_bytes
    mov      ecx, URL_BYTES
    call     xalloc
    mov      rdi, rax
    call     qword ptr [__imp_GetTickCount64]
    mov      rbp, rax
    mov      eax, dword ptr [r15 + 40]
    test     eax, eax
    mov      r14d, 30000
    cmovne   r14d, eax
    mov      rax, qword ptr [r15 + 72]
    test     rax, rax
    je       L_do_url_parse
    sub      rax, rbp
    jbe      L_next
    mov      r14d, r14d
    cmp      rax, r14
    cmovb    r14, rax
L_do_url_parse:
    mov      rcx, qword ptr [r15 + 8]
    mov      rdx, rdi
    call     url_parse
    mov      r12d, 4
    test     al, al
    je       L_next_2
    mov      rcx, rdi
    call     url_is_http
    test     al, al
    je       L_next_2
    cmp      word ptr [rdi + 32], 0
    jne      L_next_2
    mov      rcx, rdi
    call     url_is_loopback
    mov      ecx, eax
    call     session_for
    test     rax, rax
    je       L_next_2
    movzx    r8d, word ptr [rdi + 1056]
    lea      rdx, [rdi + 544]
    mov      rcx, rax
    xor      r9d, r9d
    call     qword ptr [__imp_WinHttpConnect]
    test     rax, rax
    je       L_do_GetLastError
    mov      r12, rax
    lea      rcx, [rdi + 1060]
    call     wide_length
    mov      rbx, rax
    mov      qword ptr [rsp + 112], r12
    mov      r13, rdi
    add      r13, 5228
    mov      rcx, r13
    call     wide_length
    lea      rcx, [rbx + rax]
    lea      r12, [rbx + rax]
    inc      r12
    lea      rcx, [2*rcx + 2]
    call     xmalloc
    mov      rbx, rax
    mov      qword ptr [rsp + 32], r13
    mov      r13, qword ptr [rsp + 112]
    lea      r8, [s_s_s_2]
    mov      rcx, rax
    mov      rdx, r12
    lea      r9, [rdi + 1060]
    call     str_fmt
    lea      rdx, [s_https]
    mov      rcx, rdi
    call     wide_compare
    xor      ecx, ecx
    test     eax, eax
    sete     cl
    shl      ecx, 23
    mov      rax, qword ptr [r15]
    test     rax, rax
    lea      rdx, [s_get]
    cmovne   rdx, rax
    xorps    xmm0, xmm0
    movups   xmmword ptr [rsp + 32], xmm0
    mov      dword ptr [rsp + 48], ecx
    mov      rcx, r13
    mov      qword ptr [rsp + 104], rbx
    mov      r8, rbx
    xor      r9d, r9d
    call     qword ptr [__imp_WinHttpOpenRequest]
    test     rax, rax
    je       L_do_GetLastError_2
    lea      r8, [rsp + 156]
    mov      dword ptr [r8], 7
    mov      r12d, 4
    ; Abort before sending any headers if Windows cannot disable automatic redirects.
    mov      rcx, rax
    mov      edx, 63
    mov      r9d, 4
    mov      r13, rax
    call     qword ptr [__imp_WinHttpSetOption]
    xor      ebx, ebx
    test     eax, eax
    mov      qword ptr [rsp + 72], r13
    je       L_test_handle
    mov      dword ptr [rsp + 32], r14d
    mov      rcx, r13
    mov      edx, r14d
    mov      r8d, r14d
    mov      r9d, r14d
    call     qword ptr [__imp_WinHttpSetTimeouts]
    xor      r13d, r13d
    test     eax, eax
    je       L_test_handle_2
    mov      eax, dword ptr [r15 + 32]
    mov      rdx, qword ptr [r15 + 16]
    mov      r9, qword ptr [r15 + 24]
    mov      rcx, rdx
    neg      rcx
    sbb      r13d, r13d
    mov      dword ptr [rsp + 40], eax
    mov      dword ptr [rsp + 32], eax
    mov      qword ptr [rsp + 48], 0
    mov      rcx, qword ptr [rsp + 72]
    mov      r8d, r13d
    mov      r13, rcx
    call     qword ptr [__imp_WinHttpSendRequest]
    test     eax, eax
    je       L_do_GetLastError_3
    mov      rcx, r13
    xor      edx, edx
    call     qword ptr [__imp_WinHttpReceiveResponse]
    test     eax, eax
    je       L_do_GetLastError_3
    lea      r9, [rsp + 152]
    mov      dword ptr [r9], 0
    lea      rax, [rsp + 148]
    mov      dword ptr [rax], 4
    mov      qword ptr [rsp + 32], rax
    mov      qword ptr [rsp + 40], 0
    mov      rcx, r13
    xor      r13d, r13d
    mov      edx, 536870931
    xor      r8d, r8d
    call     qword ptr [__imp_WinHttpQueryHeaders]
    test     eax, eax
    je       L_test_handle_2
    mov      eax, dword ptr [rsp + 152]
    mov      dword ptr [rsi], eax
    mov      dword ptr [rsp + 148], 4168
    lea      r13, [rsi + 4]
    lea      rax, [rsp + 148]
    mov      qword ptr [rsp + 32], rax
    mov      qword ptr [rsp + 40], 0
    xor      r12d, r12d
    mov      rcx, qword ptr [rsp + 72]
    mov      edx, 33
    xor      r8d, r8d
    mov      r9, r13
    call     qword ptr [__imp_WinHttpQueryHeaders]
    test     eax, eax
    jne      L_branch
    mov      word ptr [r13], 0
L_branch:
    mov      eax, dword ptr [rsp + 152]
    add      eax, -200
    cmp      eax, 100
    setb     al
    cmp      qword ptr [r15 + 48], 0
    setne    dl
    ; A redirected or failed file request only needs the status and Location.
    sete     cl
    or       cl, al
    cmp      cl, 1
    jne      L_test_handle
    and      dl, al
    mov      rax, qword ptr [r15 + 64]
    mov      byte ptr [rsp + 63], dl
    movzx    ecx, dl
    mov      rdx, rcx
    neg      rdx
    mov      r8d, 33554432
    or       rdx, r8
    test     rax, rax
    cmovne   rdx, rax
    cmp      rdx, 33554433
    cmovb    r8, rdx
    test     cl, cl
    cmovne   r8, rdx
    mov      qword ptr [rsp + 88], r8
    mov      dword ptr [rsp + 148], 64
    lea      rax, [rsp + 148]
    mov      qword ptr [rsp + 32], rax
    mov      qword ptr [rsp + 40], 0
    lea      r9, [rsp + 160]
    mov      rcx, qword ptr [rsp + 72]
    mov      edx, 5
    xor      r8d, r8d
    call     qword ptr [__imp_WinHttpQueryHeaders]
    mov      dword ptr [rsp + 84], eax
    test     eax, eax
    mov      eax, 0
    je       L_do_xmalloc
    xor      r13d, r13d
    lea      rcx, [rsp + 160]
    xor      edx, edx
    mov      r8d, 10
    call     parse_length
    mov      r12d, 3
    cmp      rax, qword ptr [rsp + 88]
    ja       L_test_handle_2
L_do_xmalloc:
    mov      qword ptr [rsp + 96], rax
    cmp      byte ptr [rsp + 63], 0
    je       L_set_capacity
    mov      ecx, 65536
    call     xmalloc
    mov      r13, rax
    movzx    eax, byte ptr [r15 + 56]
    mov      edx, 2
    sub      edx, eax
    mov      rcx, qword ptr [r15 + 48]
    mov      dword ptr [rsp + 32], edx
    mov      qword ptr [rsp + 48], 0
    mov      dword ptr [rsp + 40], 128
    xor      r12d, r12d
    mov      edx, 40000000h
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_CreateFileW]
    cmp      rax, -1
    je       L_test_file_invalid_handle_valu_2
    mov      qword ptr [rsp + 64], rax
    jmp      L_do_GetTickCount64
L_next:
    mov      r12d, 2
L_next_2:
    xor      r13d, r13d
    xor      r14d, r14d
L_do_xfree:
    mov      rcx, qword ptr [rsi + 4176]
    call     xfree
    xorps    xmm0, xmm0
    movups   xmmword ptr [rsi + 4176], xmm0
    mov      ebx, r12d
L_do_xfree_2:
    mov      rcx, r13
    call     xfree
    mov      rcx, r14
    call     xfree
    mov      rcx, rdi
    call     xfree
    mov      rax, qword ptr [rsp + 224]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebx
    add      rsp, 232
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_do_GetLastError:
    call     qword ptr [__imp_GetLastError]
    xor      ecx, ecx
    cmp      eax, 12029
    setne    cl
    lea      ecx, [rcx + 2*rcx]
    inc      ecx
    cmp      eax, 12002
    mov      r12d, 2
    cmovne   r12d, ecx
    jmp      L_next_2
L_do_GetLastError_2:
    call     qword ptr [__imp_GetLastError]
    xor      ecx, ecx
    cmp      eax, 12029
    setne    cl
    lea      ecx, [rcx + 2*rcx]
    inc      ecx
    cmp      eax, 12002
    mov      r12d, 2
    cmovne   r12d, ecx
    mov      rcx, r13
    call     qword ptr [__imp_WinHttpCloseHandle]
    xor      r13d, r13d
    mov      r14, qword ptr [rsp + 104]
    jmp      L_do_xfree
L_do_GetLastError_3:
    call     qword ptr [__imp_GetLastError]
    xor      ecx, ecx
    cmp      eax, 12029
    setne    cl
    lea      ecx, [rcx + 2*rcx]
    inc      ecx
    cmp      eax, 12002
    mov      r12d, 2
    cmovne   r12d, ecx
L_test_handle:
    xor      r13d, r13d
L_test_handle_2:
    mov      r14, qword ptr [__imp_WinHttpCloseHandle]
    mov      rcx, qword ptr [rsp + 72]
    call     r14
    mov      rcx, qword ptr [rsp + 112]
    call     r14
    test     r12d, r12d
    mov      r14, qword ptr [rsp + 104]
    jne      L_do_xfree
    jmp      L_do_xfree_2
L_set_capacity:
    mov      rax, qword ptr [rsp + 96]
    lea      rcx, [rax + 1]
    cmp      rax, 8388609
    mov      eax, 16384
    cmovae   rcx, rax
    cmp      dword ptr [rsp + 84], 0
    cmove    rcx, rax
    mov      rax, qword ptr [rsp + 88]
    inc      rax
    cmp      rcx, rax
    cmovae   rcx, rax
    mov      r12, rcx
    call     xmalloc
    mov      qword ptr [rsi + 4176], rax
    mov      qword ptr [rsp + 64], -1
    xor      r13d, r13d
L_do_GetTickCount64:
    call     qword ptr [__imp_GetTickCount64]
    mov      rcx, qword ptr [r15 + 72]
    dec      rcx
    cmp      rcx, rax
    mov      cl, byte ptr [rsp + 63]
    jae      L_test_request_deadline_now_req
L_test_file_invalid_handle_valu:
    mov      r12d, 2
L_do_CloseHandle:
    mov      rcx, qword ptr [rsp + 64]
    cmp      rcx, -1
    je       L_test_handle_2
    call     qword ptr [__imp_CloseHandle]
    mov      rcx, qword ptr [r15 + 48]
    test     rcx, rcx
    je       L_test_handle_2
    call     qword ptr [__imp_DeleteFileW]
    jmp      L_test_handle_2
L_test_request_deadline_now_req:
    mov      edx, r14d
    mov      qword ptr [rsp + 128], rdx
    mov      rdx, qword ptr [rsp + 88]
    inc      rdx
    mov      qword ptr [rsp + 120], rdx
    xor      r14d, r14d
L_test_request_deadline_now_req_2:
    sub      rax, rbp
    cmp      rax, qword ptr [rsp + 128]
    setbe    al
    or       al, cl
    cmp      al, 1
    jne      L_test_file_invalid_handle_valu
    mov      dword ptr [rsp + 144], 0
    mov      r8d, 65536
    test     cl, cl
    je       L_set_dest
    mov      rdx, r13
    jmp      L_do_WinHttpReadData
L_set_dest:
    mov      rdx, qword ptr [rsi + 4176]
    mov      rax, qword ptr [rsi + 4184]
    mov      r8, r12
    cmp      rax, r12
    jne      L_test_available_chunk
    add      r8, r8
    mov      rax, qword ptr [rsp + 120]
    cmp      r8, rax
    cmovae   r8, rax
    mov      rcx, rdx
    mov      rdx, r8
    mov      r12, r8
    call     xrealloc
    mov      r8, r12
    mov      rdx, rax
    mov      qword ptr [rsi + 4176], rax
    mov      rax, qword ptr [rsi + 4184]
L_test_available_chunk:
    mov      r12, r8
    sub      r8, rax
    mov      ecx, 65536
    cmp      r8, rcx
    cmovae   r8, rcx
    add      rdx, rax
L_do_WinHttpReadData:
    mov      rcx, qword ptr [rsp + 72]
    lea      r9, [rsp + 144]
    call     qword ptr [__imp_WinHttpReadData]
    test     eax, eax
    je       L_do_GetLastError_4
    mov      r8d, dword ptr [rsp + 144]
    test     r8, r8
    mov      al, byte ptr [rsp + 63]
    mov      rcx, qword ptr [rsp + 88]
    je       L_branch_2
    add      r14, r8
    cmp      r14, rcx
    ja       L_test_total_limit
    test     al, al
    je       L_next_3
    mov      dword ptr [rsp + 140], 0
    mov      qword ptr [rsp + 32], 0
    mov      rcx, qword ptr [rsp + 64]
    mov      rdx, r13
    lea      r9, [rsp + 140]
    call     qword ptr [__imp_WriteFile]
    test     eax, eax
    je       L_branch_3
    mov      eax, dword ptr [rsp + 140]
    cmp      eax, dword ptr [rsp + 144]
    jne      L_branch_3
    jmp      L_do_GetTickCount64_2
L_next_3:
    add      qword ptr [rsi + 4184], r8
L_do_GetTickCount64_2:
    call     qword ptr [__imp_GetTickCount64]
    mov      rcx, qword ptr [r15 + 72]
    dec      rcx
    cmp      rcx, rax
    mov      cl, byte ptr [rsp + 63]
    jae      L_test_request_deadline_now_req_2
    jmp      L_test_file_invalid_handle_valu
L_test_file_invalid_handle_valu_2:
    mov      r12d, 5
    jmp      L_test_handle_2
L_do_GetLastError_4:
    call     qword ptr [__imp_GetLastError]
    xor      ecx, ecx
    cmp      eax, 12029
    setne    cl
    lea      ecx, [rcx + 2*rcx]
    inc      ecx
    cmp      eax, 12002
    mov      r12d, 2
    cmovne   r12d, ecx
    jmp      L_do_CloseHandle
L_branch_2:
    cmp      dword ptr [rsp + 84], 0
    ; WinHTTP can return success at early EOF. A response with an advertised body must be complete before a file
    ; or in-memory result can be used.
    je       L_test_save
    cmp      r14, qword ptr [rsp + 96]
    je       L_test_save
    mov      eax, dword ptr [rsp + 152]
    cmp      eax, 204
    je       L_test_save
    cmp      eax, 304
    je       L_test_save
    mov      rcx, qword ptr [r15]
    mov      r12d, 4
    test     rcx, rcx
    je       L_do_CloseHandle
    lea      rdx, [s_head]
    call     str_ieq
    test     al, al
    je       L_do_CloseHandle
L_test_save:
    cmp      byte ptr [rsp + 63], 0
    jne      L_do_CloseHandle_2
    mov      rax, qword ptr [rsi + 4176]
    mov      rcx, qword ptr [rsi + 4184]
    mov      byte ptr [rax + rcx], 0
    xor      r14d, r14d
L_do_CloseHandle_2:
    mov      qword ptr [rsi + 4192], r14
    xor      r12d, r12d
    cmp      qword ptr [rsp + 64], -1
    je       L_test_handle_2
    mov      rcx, qword ptr [rsp + 64]
    call     qword ptr [__imp_CloseHandle]
    jmp      L_test_handle_2
L_test_total_limit:
    mov      r12d, 3
    jmp      L_do_CloseHandle
L_branch_3:
    mov      r12d, 5
    jmp      L_do_CloseHandle
L_cookie_error:
    mov      rcx, qword ptr [rsp + 224]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
http_send ENDP

; session_for(bool direct) -> HINTERNET
session_for PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 64
    .endprolog
    mov      ebx, ecx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 56], rax
    lea      rcx, [session_for_lock]
    call     qword ptr [__imp_AcquireSRWLockExclusive]
    lea      rax, [session_for_direct_session]
    lea      rdi, [session_for_proxy_session]
    test     bl, bl
    cmovne   rdi, rax
    ; Addresses on this PC never go through a proxy. Everything else follows the Windows proxy settings.
    mov      rsi, qword ptr [rdi]
    test     rsi, rsi
    jne      L_do_ReleaseSRWLockExclusive
    xor      bl, 1
    movzx    eax, bl
    lea      edx, [rax + 2*rax]
    inc      edx
    mov      dword ptr [rsp + 32], 0
    lea      rcx, [s_mediacenterupdater_1_0]
    xor      esi, esi
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_WinHttpOpen]
    mov      qword ptr [rdi], rax
    test     rax, rax
    je       L_do_ReleaseSRWLockExclusive
    lea      r8, [rsp + 52]
    mov      dword ptr [r8], 3
    mov      rcx, rax
    mov      edx, 118
    mov      r9d, 4
    call     qword ptr [__imp_WinHttpSetOption]
    mov      rsi, qword ptr [rdi]
L_do_ReleaseSRWLockExclusive:
    lea      rcx, [session_for_lock]
    call     qword ptr [__imp_ReleaseSRWLockExclusive]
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
session_for ENDP

; http_response_free(HttpResponse *response)
http_response_free PROC FRAME
    push_nv  rsi
    frame_space 32
    .endprolog
    mov      rsi, rcx
    mov      rcx, qword ptr [rcx + 4176]
    call     xfree
    xorps    xmm0, xmm0
    movups   xmmword ptr [rsi + 4176], xmm0
    add      rsp, 32
    pop      rsi
    ret
http_response_free ENDP

; http_check(HttpStatus status, Err *err) -> bool
http_check PROC FRAME
    frame_space 40
    .endprolog
    cmp      ecx, 4
    ja       L_default
    mov      eax, ecx
    lea      rcx, [http_check_dispatch]
    movsxd   rax, dword ptr [rcx + 4*rax]
    add      rax, rcx
    jmp      rax
L_branch:
    mov      al, 1
    jmp      L_return
L_case_http_e_timeout:
    lea      r8, [s_the_request_timed_out]
    mov      rcx, rdx
    mov      edx, 2
    jmp      L_do_err_set
L_case_http_e_connect:
    lea      r8, [s_the_server_could_not_be_reached]
    mov      rcx, rdx
    mov      edx, 4
    jmp      L_do_err_set
L_case_http_e_network:
    lea      r8, [s_the_server_could_not_be_reached]
    mov      rcx, rdx
    mov      edx, 3
    jmp      L_do_err_set
L_default:
    lea      r8, [s_the_response_could_not_be_saved]
    mov      rcx, rdx
    mov      edx, 6
L_do_err_set:
    call     err_set
    nop
L_return:
    add      rsp, 40
    ret
    align 4
http_check_dispatch LABEL DWORD
    dd       L_branch-http_check_dispatch
    dd       L_case_http_e_connect-http_check_dispatch
    dd       L_case_http_e_timeout-http_check_dispatch
    dd       L_default-http_check_dispatch
    dd       L_case_http_e_network-http_check_dispatch
http_check ENDP

END
