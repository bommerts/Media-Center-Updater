; XML configuration reader. External entities and document type declarations are refused.
; Reject invalid input and cap nesting, total decoded text and node count.
; The document arena owns all node strings, including the combined text of children.
include native.inc

EXTERN arena_alloc:PROC
EXTERN arena_free:PROC
EXTERN check_stack_cookie:PROC
EXTERN copy_bytes:PROC
EXTERN decode_utf8_strict:PROC
EXTERN sb_append:PROC
EXTERN sb_append_ch:PROC
EXTERN sb_append_n:PROC
EXTERN sb_free:PROC
EXTERN sb_init:PROC
EXTERN wide_compare:PROC
EXTERN wide_length:PROC
EXTERN wide_ncompare:PROC
EXTERN wide_search:PROC
EXTERN xalloc:PROC
EXTERN xfree:PROC
EXTERN xmalloc:PROC
EXTERN stack_cookie:QWORD

.const
align 16
vec_003a003a LABEL BYTE
    dw       58
    dw       58
    dw       58
    dw       58
    dw       58
    dw       58
    dw       58
    dw       58
align 8
s_punctuation LABEL BYTE
    dw       lt_ch, 33
    wide     "--"
    dw       0
align 8
s_lt LABEL BYTE
    wide     "&lt;"
    dw       0
align 8
s_gt LABEL BYTE
    wide     "&gt;"
    dw       0
align 8
s_amp LABEL BYTE
    wide     "&amp;"
    dw       0
align 8
s_quot LABEL BYTE
    wide     "&quot;"
    dw       0
align 8
s_punctuation_2 LABEL BYTE
    wide     "--"
    dw       gt_ch, 0
align 4
s_punctuation_3 LABEL BYTE
    dw       lt_ch
    wide     "?"
    dw       0
align 4
s_punctuation_4 LABEL BYTE
    wide     "?"
    dw       gt_ch, 0
align 8
s_xmlns LABEL BYTE
    wide     "xmlns"
    dw       0
align 4
s_empty LABEL BYTE
    db       2 dup(0)
align 8
s_cdata LABEL BYTE
    dw       lt_ch, 33
    wide     "[CDATA["
    dw       0
align 8
s_punctuation_5 LABEL BYTE
    wide     "]]"
    dw       gt_ch, 0
align 16
decode_reference_named LABEL BYTE
    dq       s_lt
    dw       60
    db       6 dup(0)
    dq       s_gt
    dw       62
    db       6 dup(0)
    dq       s_amp
    dw       38
    db       6 dup(0)
    dq       s_quot
    dw       34
    db       6 dup(0)
    dq       s_apos
    dw       39
    db       6 dup(0)
align 8
s_apos LABEL BYTE
    wide     "&apos;"
    dw       0

.code

; xml_parse_text(const wchar_t *text) -> XmlDoc *
xml_parse_text PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 80
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 72], rax
    test     rcx, rcx
    je       L_next_3
    mov      rbx, rcx
    cmp      word ptr [rcx], 0
    je       L_next_3
    mov      ecx, 16
    call     xalloc
    mov      rsi, rax
    mov      qword ptr [rsp + 40], rbx
    lea      rdi, [rax + 8]
    mov      qword ptr [rsp + 48], rdi
    mov      qword ptr [rsp + 56], 0
    mov      qword ptr [rsp + 64], 16777216
    cmp      word ptr [rbx], -257
    jne      L_next
    add      rbx, 2
    mov      qword ptr [rsp + 40], rbx
L_next:
    lea      rbx, [rsp + 40]
    lea      r14, [s_punctuation]
    mov      r15, 100002600h
L_next_2:
    mov      rcx, qword ptr [rsp + 40]
L_branch:
    movzx    eax, word ptr [rcx]
    cmp      rax, 32
    ja       L_do_wide_ncompare
    bt       r15, rax
    jae      L_do_wide_ncompare
    add      rcx, 2
    jmp      L_branch
L_do_wide_ncompare:
    mov      qword ptr [rsp + 40], rcx
    cmp      ax, 60
    jne      L_do_parse_element
    cmp      word ptr [rcx + 2], 63
    je       L_do_skip_comment_or_instruction
    mov      r8d, 4
    mov      rdx, r14
    call     wide_ncompare
    test     eax, eax
    jne      L_do_parse_element
L_do_skip_comment_or_instruction:
    mov      rcx, rbx
    call     skip_comment_or_instruction
    test     al, al
    jne      L_next_2
    jmp      L_loop_doc_root
L_do_parse_element:
    lea      rcx, [rsp + 40]
    call     parse_element
    mov      qword ptr [rsi], rax
L_loop_doc_root:
    lea      rbx, [rsp + 40]
L_loop_doc_root_2:
    cmp      qword ptr [rsi], 0
    je       L_do_arena_free
    mov      rax, qword ptr [rsp + 40]
L_branch_2:
    movzx    ecx, word ptr [rax]
    cmp      rcx, 32
    ja       L_do_skip_comment_or_instruction_2
    bt       r15, rcx
    jae      L_do_skip_comment_or_instruction_2
    add      rax, 2
    jmp      L_branch_2
L_do_skip_comment_or_instruction_2:
    mov      qword ptr [rsp + 40], rax
    test     cx, cx
    je       L_branch_3
    mov      rcx, rbx
    call     skip_comment_or_instruction
    test     al, al
    jne      L_loop_doc_root_2
    mov      qword ptr [rsi], 0
L_do_arena_free:
    mov      rcx, rdi
    call     arena_free
    mov      rcx, rsi
    call     xfree
L_next_3:
    xor      esi, esi
L_branch_3:
    mov      rax, qword ptr [rsp + 72]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      rax, rsi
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
xml_parse_text ENDP

; skip_comment_or_instruction(Parser *parser) -> bool
skip_comment_or_instruction PROC PRIVATE FRAME
    ; Skips "<!-- -->" and "<? ?>". Returns false for anything malformed.
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    mov      rsi, rcx
    mov      rdi, qword ptr [rcx]
    lea      rdx, [s_punctuation]
    mov      r8d, 4
    mov      rcx, rdi
    call     wide_ncompare
    test     eax, eax
    je       L_do_wide_search
    lea      rdx, [s_punctuation_3]
    mov      r8d, 2
    mov      rcx, rdi
    call     wide_ncompare
    test     eax, eax
    jne      L_next
    add      rdi, 4
    lea      rdx, [s_punctuation_4]
    mov      rcx, rdi
    call     wide_search
    test     rax, rax
    je       L_next
    add      rax, 4
    jmp      L_branch
L_do_wide_search:
    add      rdi, 8
    lea      rdx, [s_punctuation_2]
    mov      rcx, rdi
    call     wide_search
    test     rax, rax
    je       L_next
    add      rax, 6
L_branch:
    mov      qword ptr [rsi], rax
    mov      al, 1
    jmp      L_return
L_next:
    xor      eax, eax
L_return:
    add      rsp, 40
    pop      rdi
    pop      rsi
    ret
skip_comment_or_instruction ENDP

; parse_element(Parser *parser) -> XmlNode *
parse_element PROC PRIVATE FRAME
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
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 96], rax
    mov      rbx, qword ptr [rcx]
    cmp      word ptr [rbx], 60
    jne      L_next_6
    mov      rsi, rcx
    mov      eax, dword ptr [rcx + 16]
    inc      eax
    mov      dword ptr [rcx + 16], eax
    cmp      eax, 64
    jg       L_next_6
    mov      eax, dword ptr [rsi + 20]
    inc      eax
    mov      dword ptr [rsi + 20], eax
    cmp      eax, 262144
    ja       L_next_6
    lea      r13, [rbx + 2]
    mov      qword ptr [rsi], r13
    mov      rcx, r13
    call     xml_name_end
    mov      r14, rax
    mov      r15, rax
    sub      r15, r13
    mov      qword ptr [rsi], rax
    sub      r14, r13
    je       L_next_6
    sar      r15, 1
    mov      rcx, qword ptr [rsi + 8]
    mov      edx, 40
    call     arena_alloc
    mov      rbp, rax
    pxor     xmm0, xmm0
    movdqu   xmmword ptr [rax], xmm0
    movdqu   xmmword ptr [rax + 16], xmm0
    mov      qword ptr [rax + 32], 0
    cmp      r15, 4
    mov      qword ptr [rsp + 48], r14
    mov      qword ptr [rsp + 56], r13
    jb       L_branch_2
    xor      eax, eax
    movdqa   xmm0, xmmword ptr [vec_003a003a]
    mov      rdi, r13
L_branch:
    lea      rcx, [rax + 8]
    cmp      rcx, r15
    ja       L_branch_3
    movdqu   xmm1, xmmword ptr [rdi]
    pcmpeqw  xmm1, xmm0
    pmovmskb edx, xmm1
    add      rdi, 16
    mov      rax, rcx
    test     edx, edx
    je       L_branch
    bsf      eax, edx
    and      eax, 30
    add      rdi, rax
    add      rdi, -16
    jmp      L_set_node_name
L_branch_2:
    xor      eax, eax
    jmp      L_branch_4
L_branch_3:
    lea      rcx, [rax + 4]
    cmp      rcx, r15
    ja       L_branch_4
    movq     xmm0, qword ptr [rdi]
    pcmpeqw  xmm0, xmmword ptr [vec_003a003a]
    pmovmskb eax, xmm0
    movzx    edx, al
    mov      rax, rcx
    test     edx, edx
    je       L_branch_4
    bsf      eax, edx
    and      eax, 30
    add      rdi, rax
L_set_node_name:
    test     rdi, rdi
    je       L_do_arena_alloc_2
L_do_arena_alloc:
    add      rdi, 2
    mov      rax, rdi
    sub      rax, r13
    shr      rax, 1
    mov      rbx, r15
    sub      rbx, rax
    mov      rcx, qword ptr [rsi + 8]
    lea      r13, [rbx + rbx]
    lea      rdx, [2*rbx + 2]
    call     arena_alloc
    mov      r12, rax
    mov      rcx, rax
    mov      rdx, rdi
    mov      r8, r13
    call     copy_bytes
    mov      word ptr [r12 + 2*rbx], 0
    jmp      L_set_node_name_2
L_branch_4:
    mov      rcx, r15
    sub      rcx, rax
    jbe      L_do_arena_alloc_2
    lea      rdi, [rbx + 2*rax]
    add      rdi, 2
L_branch_5:
    cmp      word ptr [rdi], 58
    je       L_do_arena_alloc
    add      rdi, 2
    dec      rcx
    jne      L_branch_5
L_do_arena_alloc_2:
    mov      rcx, qword ptr [rsi + 8]
    lea      rdx, [r14 + 2]
    call     arena_alloc
    mov      r12, rax
    mov      rcx, rax
    mov      rdx, r13
    mov      r8, r14
    call     copy_bytes
    mov      word ptr [r12 + r14], 0
L_set_node_name_2:
    mov      qword ptr [rbp], r12
    mov      r14, 100002600h
    xor      r12d, r12d
    mov      rbx, 1000004000000001h
L_next:
    mov      r8, 4000800000000000h
L_next_2:
    mov      r13, qword ptr [rsi]
    movzx    ecx, word ptr [r13]
    cmp      cx, 33
    setb     dl
    mov      rax, r14
    shr      rax, cl
    and      al, dl
L_branch_6:
    cmp      cx, 62
    ja       L_do_xml_name_end
    movzx    edx, cx
    bt       r14, rdx
    jae      L_test_spaced
    lea      rdx, [r13 + 2]
    mov      qword ptr [rsi], rdx
    movzx    ecx, word ptr [r13 + 2]
    mov      r13, rdx
    jmp      L_branch_6
L_test_spaced:
    bt       r8, rdx
    jb       L_test_parser_p_l_2
L_do_xml_name_end:
    test     al, al
    je       L_branch_14
    mov      qword ptr [rsp + 32], rbp
    mov      rcx, r13
    call     xml_name_end
    mov      rbp, rax
    mov      qword ptr [rsi], rax
    sub      rax, r13
    je       L_branch_14
    lea      rcx, [rbp + 2]
    add      rbp, 4
L_branch_7:
    movzx    edx, word ptr [rcx - 2]
    mov      qword ptr [rsi], rcx
    cmp      rdx, 32
    ja       L_test_parser_p_l
    bt       r14, rdx
    jae      L_test_parser_p_l
    add      rcx, 2
    add      rbp, 2
    jmp      L_branch_7
L_test_parser_p_l:
    cmp      word ptr [rcx - 2], 61
    jne      L_branch_14
L_branch_8:
    movzx    ecx, word ptr [rbp - 2]
    mov      qword ptr [rsi], rbp
    cmp      rcx, 32
    ja       L_branch_9
    bt       r14, rcx
    jae      L_branch_9
    add      rbp, 2
    jmp      L_branch_8
L_branch_9:
    movzx    edi, word ptr [rbp - 2]
    cmp      edi, 39
    je       L_do_wide_ncompare
    cmp      edi, 34
    jne      L_branch_14
L_do_wide_ncompare:
    cmp      rax, 10
    jne      L_loop_parser_p_parser_p_quote
    mov      r8d, 5
    mov      rcx, r13
    lea      rdx, [s_xmlns]
    call     wide_ncompare
    test     eax, eax
    je       L_do_sb_init
L_loop_parser_p_parser_p_quote:
    movzx    eax, word ptr [rbp]
    test     ax, ax
    je       L_test_parser_p_quote
    cmp      ax, di
    je       L_test_parser_p_quote
    cmp      ax, 38
    je       L_do_decode_reference
    movzx    eax, ax
    cmp      eax, 60
    je       L_branch_14
    add      rbp, 2
    mov      qword ptr [rsi], rbp
    jmp      L_loop_parser_p_parser_p_quote
L_do_decode_reference:
    mov      rcx, rsi
    xor      edx, edx
    call     decode_reference
    test     al, al
    je       L_branch_14
    mov      rbp, qword ptr [rsi]
    jmp      L_loop_parser_p_parser_p_quote
L_test_parser_p_quote:
    lea      rax, [rbp + 2]
    mov      qword ptr [rsi], rax
    cmp      word ptr [rbp], di
    mov      rbp, qword ptr [rsp + 32]
    mov      r8, 4000800000000000h
    je       L_next_2
    jmp      L_branch_14
L_do_sb_init:
    lea      r13, [rsp + 64]
    mov      rcx, r13
    call     sb_init
L_loop_parser_p_parser_p_quote_2:
    mov      rdx, qword ptr [rsi]
    movzx    eax, word ptr [rdx]
    test     ax, ax
    je       L_do_arena_alloc_3
    cmp      ax, di
    je       L_do_arena_alloc_3
    cmp      ax, 38
    je       L_do_decode_reference_2
    movzx    ecx, ax
    cmp      ecx, 60
    je       L_do_sb_free_2
    mov      r8, rdx
    cmp      ax, di
    je       L_do_sb_append_n
    lea      r8, [rdx + 2]
L_branch_10:
    cmp      ax, 60
    ja       L_branch_11
    movzx    eax, ax
    bt       rbx, rax
    jb       L_next_3
L_branch_11:
    mov      qword ptr [rsi], r8
    movzx    eax, word ptr [r8]
    add      r8, 2
    cmp      ax, di
    jne      L_branch_10
L_next_3:
    add      r8, -2
L_do_sb_append_n:
    sub      r8, rdx
    sar      r8, 1
    mov      rcx, r13
    call     sb_append_n
    jmp      L_loop_parser_p_parser_p_quote_2
L_do_decode_reference_2:
    mov      rcx, rsi
    mov      rdx, r13
    call     decode_reference
    test     al, al
    jne      L_loop_parser_p_parser_p_quote_2
    jmp      L_do_sb_free_2
L_do_arena_alloc_3:
    lea      rax, [rdx + 2]
    mov      qword ptr [rsi], rax
    cmp      word ptr [rdx], di
    jne      L_do_sb_free_2
    mov      r13, qword ptr [rsp + 64]
    mov      rdi, qword ptr [rsp + 72]
    mov      rcx, qword ptr [rsi + 8]
    lea      rdx, [2*rdi + 2]
    call     arena_alloc
    mov      rbp, rax
    mov      rcx, rax
    mov      rdx, r13
    lea      r8, [rdi + rdi]
    call     copy_bytes
    mov      word ptr [rbp + 2*rdi], 0
    mov      rax, qword ptr [rsp + 32]
    mov      qword ptr [rax + 8], rbp
    mov      rbp, rax
    lea      rcx, [rsp + 64]
    call     sb_free
    jmp      L_next
L_test_parser_p_l_2:
    lea      rdi, [r13 + 2]
    cmp      cx, 47
    jne      L_loop_parser_p_parser_p_l_pars
    cmp      word ptr [rdi], 62
    jne      L_next_6
    add      r13, 4
    mov      qword ptr [rsi], r13
    lea      rax, [s_empty]
    mov      qword ptr [rbp + 16], rax
    dec      dword ptr [rsi + 16]
    mov      r12, rbp
    jmp      L_branch_14
L_loop_parser_p_parser_p_l_pars:
    mov      r12d, 2
L_loop_parser_p_parser_p_l_pars_2:
    ; A plain leaf needs one copy, without a separate growing buffer.
    lea      rax, [r12 + r13]
    mov      qword ptr [rsi], rax
    movzx    eax, word ptr [r13 + r12]
    test     eax, eax
    je       L_branch_12
    cmp      eax, 38
    je       L_branch_12
    cmp      eax, 60
    je       L_test_parser_p_0_l_parser_p_1
    add      r12, 2
    jmp      L_loop_parser_p_parser_p_l_pars_2
L_test_parser_p_0_l_parser_p_1:
    cmp      word ptr [r13 + r12 + 2], 47
    jne      L_branch_12
    lea      r13, [r12 - 2]
    mov      rcx, r13
    sar      rcx, 1
    mov      rax, qword ptr [rsi + 24]
    sub      rax, rcx
    jb       L_next_6
    mov      rbx, rbp
    mov      qword ptr [rsi + 24], rax
    cmp      r12, 2
    jne      L_do_arena_alloc_4
    lea      rbp, [s_empty]
    jmp      L_do_wide_ncompare_4
L_branch_12:
    pxor     xmm0, xmm0
    movdqa   xmmword ptr [rsp + 64], xmm0
    mov      qword ptr [rsp + 80], 0
    cmp      r12, 2
    je       L_next_4
    add      r12, -2
    sar      r12, 1
    lea      rcx, [rsp + 64]
    mov      rdx, rdi
    mov      r8, r12
    call     sb_append_n
L_next_4:
    mov      qword ptr [rsp + 32], rbp
    mov      rax, rbp
    add      rax, 24
    xor      r12d, r12d
    lea      r13, [rsp + 64]
    lea      rbp, [s_cdata]
L_test_parser_p:
    mov      qword ptr [rsp + 40], rax
L_test_parser_p_2:
    mov      rdi, qword ptr [rsi]
    movzx    eax, word ptr [rdi]
    cmp      eax, 38
    je       L_do_decode_reference_3
    cmp      eax, 60
    je       L_do_wide_ncompare_2
    test     eax, eax
    je       L_do_sb_free
    lea      rcx, [rdi + 2]
    xor      r8d, r8d
L_test_wcsncmp_parser_p_l_cdata:
    cmp      ax, 60
    ja       L_test_wcsncmp_parser_p_l_cdata_2
    movzx    eax, ax
    bt       rbx, rax
    jb       L_do_sb_append_n_2
L_test_wcsncmp_parser_p_l_cdata_2:
    lea      rax, [rcx + r8]
    mov      qword ptr [rsi], rax
    movzx    eax, word ptr [rcx + r8]
    add      r8, 2
    jmp      L_test_wcsncmp_parser_p_l_cdata
L_do_wide_ncompare_2:
    mov      r8d, 9
    mov      rcx, rdi
    mov      rdx, rbp
    call     wide_ncompare
    test     eax, eax
    je       L_do_wide_search
    movzx    eax, word ptr [rdi + 2]
    cmp      eax, 33
    je       L_do_skip_comment_or_instruction
    cmp      eax, 63
    jne      L_do_parse_element
L_do_skip_comment_or_instruction:
    mov      rcx, rsi
    call     skip_comment_or_instruction
    jmp      L_branch_13
L_do_sb_append_n_2:
    sar      r8, 1
    mov      rcx, r13
    mov      rdx, rdi
    call     sb_append_n
    jmp      L_test_parser_p_2
L_do_decode_reference_3:
    mov      rcx, rsi
    mov      rdx, r13
    call     decode_reference
L_branch_13:
    test     al, al
    jne      L_test_parser_p_2
    jmp      L_do_sb_free
L_do_wide_search:
    add      rdi, 18
    mov      rcx, rdi
    lea      rdx, [s_punctuation_5]
    call     wide_search
    test     rax, rax
    je       L_do_sb_free
    mov      rdi, rax
    mov      rdx, qword ptr [rsi]
    mov      r8, rax
    sub      r8, rdx
    sar      r8, 1
    add      r8, -9
    add      rdx, 18
    mov      rcx, r13
    call     sb_append_n
    add      rdi, 6
    mov      qword ptr [rsi], rdi
    jmp      L_test_parser_p_2
L_do_parse_element:
    cmp      eax, 47
    je       L_do_wide_ncompare_3
    mov      rcx, rsi
    call     parse_element
    test     rax, rax
    je       L_do_sb_free
    mov      rdi, rax
    mov      rcx, qword ptr [rsp + 40]
    mov      qword ptr [rcx], rdi
    add      rdi, 32
    ; Bound the cumulative size of all parent copies, even in deeply nested input.
    mov      rcx, qword ptr [rax + 16]
    cmp      word ptr [rcx], 0
    mov      rax, rdi
    je       L_test_parser_p
    mov      qword ptr [rsp + 40], rcx
    call     wide_length
    mov      rcx, qword ptr [rsi + 24]
    sub      rcx, qword ptr [rsp + 72]
    jb       L_do_sb_free
    cmp      rax, rcx
    ja       L_do_sb_free
    mov      rcx, r13
    mov      rdx, qword ptr [rsp + 40]
    mov      r8, rax
    call     sb_append_n
    mov      rax, rdi
    jmp      L_test_parser_p
L_do_wide_ncompare_3:
    add      rdi, 4
    mov      qword ptr [rsi], rdi
    mov      rcx, rdi
    mov      rdx, qword ptr [rsp + 56]
    mov      r8, r15
    call     wide_ncompare
    test     eax, eax
    je       L_next_8
L_next_5:
    xor      r12d, r12d
L_do_sb_free:
    lea      rcx, [rsp + 64]
    call     sb_free
L_set_node_text:
    dec      dword ptr [rsi + 16]
    jmp      L_branch_14
L_do_sb_free_2:
    lea      rcx, [rsp + 64]
    call     sb_free
    jmp      L_next_6
L_do_arena_alloc_4:
    mov      rcx, qword ptr [rsi + 8]
    mov      rdx, r12
    call     arena_alloc
    mov      rbp, rax
    mov      rcx, rax
    mov      rdx, rdi
    mov      r8, r13
    call     copy_bytes
    mov      word ptr [rbp + r12 - 2], 0
L_do_wide_ncompare_4:
    mov      r12, rbx
    mov      qword ptr [rbx + 16], rbp
    mov      rdi, qword ptr [rsi]
    add      rdi, 4
    mov      qword ptr [rsi], rdi
    mov      rcx, rdi
    mov      rdx, qword ptr [rsp + 56]
    mov      r8, r15
    call     wide_ncompare
    test     eax, eax
    je       L_next_7
L_next_6:
    xor      r12d, r12d
L_branch_14:
    mov      rax, qword ptr [rsp + 96]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      rax, r12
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
L_next_7:
    add      rdi, qword ptr [rsp + 48]
L_branch_15:
    mov      qword ptr [rsi], rdi
    movzx    eax, word ptr [rdi]
    cmp      rax, 62
    ja       L_next_6
    bt       r14, rax
    jae      L_branch_17
    add      rdi, 2
    jmp      L_branch_15
L_next_8:
    add      rdi, qword ptr [rsp + 48]
    mov      r12, qword ptr [rsp + 32]
L_branch_16:
    mov      qword ptr [rsi], rdi
    movzx    eax, word ptr [rdi]
    cmp      rax, 62
    ja       L_next_5
    bt       r14, rax
    jae      L_branch_18
    add      rdi, 2
    jmp      L_branch_16
L_branch_17:
    cmp      rax, 62
    jne      L_next_6
    add      rdi, 2
    mov      qword ptr [rsi], rdi
    jmp      L_set_node_text
L_branch_18:
    cmp      rax, 62
    jne      L_next_5
    add      rdi, 2
    mov      qword ptr [rsi], rdi
    mov      r15, qword ptr [rsp + 72]
    mov      rax, qword ptr [rsi + 24]
    sub      rax, r15
    jb       L_next_5
    mov      qword ptr [rsi + 24], rax
    test     r15, r15
    je       L_set_node_text_2
    mov      rbx, qword ptr [rsp + 64]
    mov      rcx, qword ptr [rsi + 8]
    lea      r14, [r15 + r15]
    lea      rdx, [2*r15 + 2]
    call     arena_alloc
    mov      rdi, rax
    mov      rcx, rax
    mov      rdx, rbx
    mov      r8, r14
    call     copy_bytes
    mov      word ptr [rdi + 2*r15], 0
    jmp      L_set_node_text_3
L_set_node_text_2:
    lea      rdi, [s_empty]
L_set_node_text_3:
    mov      qword ptr [r12 + 16], rdi
    jmp      L_do_sb_free
L_cookie_error:
    mov      rcx, qword ptr [rsp + 96]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
parse_element ENDP

; xml_free(XmlDoc *doc)
xml_free PROC FRAME
    push_nv  rsi
    frame_space 32
    .endprolog
    test     rcx, rcx
    je       L_return
    mov      rsi, rcx
    add      rcx, 8
    call     arena_free
    mov      rcx, rsi
    add      rsp, 32
    pop      rsi
    jmp      xfree
L_return:
    add      rsp, 32
    pop      rsi
    ret
xml_free ENDP

; xml_parse(const char *data, size_t length) -> XmlDoc *
xml_parse PROC FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    test     rcx, rcx
    sete     al
    lea      r8, [rdx - 33554433]
    cmp      r8, -33554432
    setb     r8b
    or       r8b, al
    jne      L_next
    call     decode_document
    test     rax, rax
    je       L_next
    mov      rsi, rax
    mov      rcx, rax
    call     xml_parse_text
    mov      rdi, rax
    mov      rcx, rsi
    call     xfree
    mov      rax, rdi
    jmp      L_return
L_next:
    xor      eax, eax
L_return:
    add      rsp, 40
    pop      rdi
    pop      rsi
    ret
xml_parse ENDP

; decode_document(const char *data, size_t length) -> wchar_t *
decode_document PROC PRIVATE FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rbx, rdx
    mov      rdi, rcx
    cmp      rdx, 2
    jb       L_test_length_length_0x7ffffff0
    movzx    ebp, byte ptr [rdi]
    cmp      ebp, 254
    je       L_test_length_2_bytes_0_0xff_by
    cmp      ebp, 255
    jne      L_test_length_3_bytes_0_0xef_by
    cmp      byte ptr [rdi + 1], -2
    jne      L_test_length_3_bytes_0_0xef_by
L_do_xalloc:
    test     bl, 1
    jne      L_next
    lea      r14, [rbx - 2]
    mov      rcx, rbx
    call     xalloc
    mov      rsi, rax
    test     r14, r14
    je       L_return
    shr      r14, 1
    xor      eax, eax
L_set_wide_i:
    movzx    ecx, word ptr [rdi + 2*rax + 2]
    mov      edx, ecx
    rol      dx, 8
    cmp      bpl, -2
    cmovne   edx, ecx
    mov      word ptr [rsi + 2*rax], dx
    inc      rax
    cmp      r14, rax
    jne      L_set_wide_i
    xor      eax, eax
L_branch:
    movzx    edx, word ptr [rsi + 2*rax]
    mov      ecx, edx
    and      ecx, 64512
    cmp      ecx, 55296
    jne      L_test_ch_ch_0xdc00_ch_0xdfff
    lea      rcx, [rax + 1]
    cmp      rcx, r14
    je       L_do_xfree
    movzx    eax, word ptr [rsi + 2*rax + 2]
    add      eax, 8192
    movzx    eax, ax
    cmp      eax, 64512
    jb       L_do_xfree
    jmp      L_loop_size_t_i_0_i_count_i
L_test_ch_ch_0xdc00_ch_0xdfff:
    test     dx, dx
    je       L_do_xfree
    movzx    edx, cx
    mov      rcx, rax
    cmp      edx, 56320
    je       L_do_xfree
L_loop_size_t_i_0_i_count_i:
    inc      rcx
    mov      rax, rcx
    cmp      rcx, r14
    jb       L_branch
    jmp      L_return
L_test_length_2_bytes_0_0xff_by:
    cmp      byte ptr [rdi + 1], -1
    je       L_do_xalloc
L_test_length_3_bytes_0_0xef_by:
    cmp      rbx, 2
    jne      L_test_length_3_bytes_0_0xef_by_2
    mov      ebx, 2
    jmp      L_do_xmalloc
L_test_length_3_bytes_0_0xef_by_2:
    cmp      bpl, -17
    jne      L_do_xmalloc
    cmp      byte ptr [rdi + 1], -69
    jne      L_do_xmalloc
    cmp      byte ptr [rdi + 2], -65
    jne      L_do_xmalloc
    add      rdi, 3
    add      rbx, -3
L_test_length_length_0x7ffffff0:
    test     rbx, rbx
    je       L_next
L_do_xmalloc:
    lea      rcx, [2*rbx + 2]
    call     xmalloc
    mov      rsi, rax
    mov      rcx, rdi
    mov      rdx, rbx
    mov      r8, rax
    call     decode_utf8_strict
    test     al, al
    jne      L_return
L_do_xfree:
    mov      rcx, rsi
    call     xfree
L_next:
    xor      esi, esi
L_return:
    mov      rax, rsi
    add      rsp, 32
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    ret
decode_document ENDP

; xml_child(const XmlNode *node, const wchar_t *name) -> const XmlNode *
xml_child PROC FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    test     rcx, rcx
    je       L_next
    mov      rsi, qword ptr [rcx + 24]
    test     rsi, rsi
    je       L_next
    mov      rdi, rdx
L_do_wide_compare:
    mov      rcx, qword ptr [rsi]
    mov      rdx, rdi
    call     wide_compare
    test     eax, eax
    je       L_return
    mov      rsi, qword ptr [rsi + 32]
    test     rsi, rsi
    jne      L_do_wide_compare
L_next:
    xor      esi, esi
L_return:
    mov      rax, rsi
    add      rsp, 40
    pop      rdi
    pop      rsi
    ret
xml_child ENDP

; xml_escape(StrBuf *sb, const wchar_t *text)
xml_escape PROC FRAME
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
    mov      rdi, rcx
    lea      r14, [s_lt]
    lea      r15, [s_quot]
    lea      r12, [s_amp]
    lea      r13, [s_gt]
    mov      rbp, rdx
L_loop_text_text:
    movzx    eax, word ptr [rbp]
    cmp      eax, 59
    jg       L_loop_text_text_2
    cmp      eax, 34
    je       L_test_text_run
    cmp      eax, 38
    jne      L_loop_text_text_4
    mov      rbx, r12
    jmp      L_do_sb_append_n
L_loop_text_text_2:
    mov      rbx, r14
    cmp      eax, 60
    je       L_do_sb_append_n
    cmp      eax, 62
    jne      L_loop_text_text_3
    mov      rbx, r13
    jmp      L_do_sb_append_n
L_test_text_run:
    mov      rbx, r15
L_do_sb_append_n:
    cmp      rbp, rdx
    jbe      L_do_sb_append
    mov      r8, rsi
    sub      r8, rdx
    sar      r8, 1
    mov      rcx, rdi
    call     sb_append_n
L_do_sb_append:
    mov      rcx, rdi
    mov      rdx, rbx
    call     sb_append
    lea      rdx, [rbp + 2]
L_loop_text_text_3:
    add      rbp, 2
    add      rsi, 2
    jmp      L_loop_text_text
L_loop_text_text_4:
    test     eax, eax
    jne      L_loop_text_text_3
    cmp      rbp, rdx
    jbe      L_return
    sub      rsi, rdx
    sar      rsi, 1
    mov      rcx, rdi
    mov      r8, rsi
    add      rsp, 40
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    jmp      sb_append_n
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
xml_escape ENDP

; decode_reference(Parser *parser, StrBuf *out) -> bool
decode_reference PROC PRIVATE FRAME
    ; Decodes one "&...;" reference at the cursor. When `out` is NULL, validates and skips it without writing.
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rbx, rdx
    mov      rsi, rcx
    mov      rdi, qword ptr [rcx]
    mov      r12d, 8
    lea      r13, [decode_reference_named]
L_do_wide_length:
    mov      r15, qword ptr [r12 + r13 - 8]
    mov      rcx, r15
    call     wide_length
    mov      r14, rax
    mov      rcx, rdi
    mov      rdx, r15
    mov      r8, rax
    call     wide_ncompare
    test     eax, eax
    je       L_do_sb_append_ch
    add      r12, 16
    cmp      r12, 88
    jne      L_do_wide_length
    xor      r14d, r14d
    cmp      word ptr [rdi + 2], 35
    mov      eax, 0
    jne      L_return
    lea      rax, [rdi + 4]
    movzx    ecx, word ptr [rdi + 4]
    add      rdi, 6
    cmp      cx, 120
    cmovne   rdi, rax
    mov      eax, 16
    mov      edx, 10
    cmove    edx, eax
    add      rdi, 2
    mov      r9d, -1
    xor      r8d, r8d
L_loop_p_p_l_p_digits:
    movzx    r10d, word ptr [rdi - 2]
    test     r10d, r10d
    je       L_test_p_l_digits_code_code_0x1
    cmp      r10d, 59
    je       L_test_p_l_digits_code_code_0x1
    lea      r11d, [r10 - 48]
    cmp      r11w, 9
    jbe      L_test_digit_0_digits_7_3
    cmp      cx, 120
    jne      L_branch
    lea      eax, [r10 - 97]
    cmp      ax, 5
    ja       L_test_digit_0_digits_7
    add      r10d, -87
    jmp      L_test_digit_0_digits_7_2
L_test_digit_0_digits_7:
    lea      eax, [r10 - 65]
    add      r10d, -55
    cmp      ax, 6
    cmovae   r10d, r9d
L_test_digit_0_digits_7_2:
    mov      r11d, r10d
L_test_digit_0_digits_7_3:
    xor      eax, eax
    test     r11d, r11d
    js       L_return
    cmp      r8d, 7
    ja       L_return
    imul     r14d, edx
    add      r11d, r14d
    inc      r8d
    add      rdi, 2
    mov      r14d, r11d
    jmp      L_loop_p_p_l_p_digits
L_do_sb_append_ch:
    test     rbx, rbx
    je       L_next
    movzx    edx, word ptr [r12 + r13]
    mov      rcx, rbx
    call     sb_append_ch
    mov      rdi, qword ptr [rsi]
L_next:
    lea      rdi, [rdi + 2*r14]
L_next_2:
    mov      qword ptr [rsi], rdi
    mov      al, 1
L_return:
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_test_p_l_digits_code_code_0x1:
    xor      eax, eax
    cmp      r10d, 59
    jne      L_return
    test     r8d, r8d
    je       L_return
    lea      ecx, [r14 - 1114112]
    cmp      ecx, -1114111
    jb       L_return
    mov      ecx, r14d
    and      ecx, 2095104
    cmp      ecx, 55296
    je       L_return
    test     rbx, rbx
    je       L_next_2
    cmp      r14d, 65536
    jb       L_do_sb_append_ch_2
    mov      edx, r14d
    shr      edx, 10
    add      edx, -10304
    mov      rcx, rbx
    call     sb_append_ch
    and      r14d, 1023
    or       r14d, 56320
L_do_sb_append_ch_2:
    mov      rcx, rbx
    mov      edx, r14d
    call     sb_append_ch
    jmp      L_next_2
L_branch:
    xor      eax, eax
    jmp      L_return
decode_reference ENDP

; Stop before whitespace, a name delimiter or NUL. The common ASCII
; letters and digits need no delimiter lookup.
xml_name_end PROC
    mov      rax, rcx
scan:
    movzx    edx, word ptr [rax]
    cmp      edx, 32
    jbe      done
    cmp      edx, 63
    ja       advance
    mov      rcx, 0f00080c600000000h  ; ! " ' & / < = > ?
    bt       rcx, rdx
    jc       done
advance:
    add      rax, 2
    jmp      scan
done:
    ret
xml_name_end ENDP

END
