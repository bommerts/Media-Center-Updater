; JSON reader and writer. A document owns its decoded strings and nodes.
include native.inc

EXTERN arena_alloc:PROC
EXTERN copy_bytes:PROC
EXTERN decode_utf8_strict:PROC
EXTERN sb_append:PROC
EXTERN sb_append_ch:PROC
EXTERN sb_append_n:PROC
EXTERN sb_appendf:PROC
EXTERN wide_length:PROC
EXTERN xmalloc:PROC
EXTERN xfree:PROC

.const
align 4
s_empty LABEL BYTE
    db       2 dup(0)
align 8
s_true LABEL BYTE
    wide     "True"
    dw       0
align 8
s_false LABEL BYTE
    wide     "False"
    dw       0
align 4
escaped_quote LABEL BYTE
    wide     "\"
    dw       quote_ch, 0
align 4
escaped_backslash LABEL BYTE
    wide     "\\"
    dw       0
align 4
s_n LABEL BYTE
    wide     "\n"
    dw       0
align 4
s_r LABEL BYTE
    wide     "\r"
    dw       0
align 4
s_t LABEL BYTE
    wide     "\t"
    dw       0
align 8
s_u_04x LABEL BYTE
    wide     "\u%04X"
    dw       0
align 8
token_true LABEL BYTE
    wide     "true"
    dw       0
align 8
token_false LABEL BYTE
    wide     "false"
    dw       0
align 8
token_null LABEL BYTE
    wide     "null"
    dw       0

; The document owns all nodes and text. The first arena block shares its heap
; allocation with the document. Extra blocks follow the ordinary arena layout.
DOC_ROOT       EQU 0
DOC_HEAD       EQU 8
DOC_BLOCK      EQU 16
DOC_INPUT      EQU 64
BLOCK_USED     EQU 8
BLOCK_CAPACITY EQU 16
BLOCK_DATA     EQU 32
INPUT_LIMIT    EQU 32 * 1024 * 1024
NODE_LIMIT     EQU 524288
DEPTH_LIMIT    EQU 64

; Parser on the stack in finish_json. Its cursor always points into DOC_INPUT.
CURSOR         EQU 0
ARENA_PTR      EQU 8
NESTING        EQU 16
NODE_COUNT     EQU 20

; JsonValue layout and kind tags. The tests check this interface independently.
VALUE_KIND     EQU 0
VALUE_NAME     EQU 8
VALUE_TEXT     EQU 16
VALUE_FIRST    EQU 24
VALUE_NEXT     EQU 32
VALUE_COUNT    EQU 40
VALUE_BYTES    EQU 48
K_NULL         EQU 0
K_FALSE        EQU 1
K_TRUE         EQU 2
K_NUMBER       EQU 3
K_STRING       EQU 4
K_ARRAY        EQU 5
K_OBJECT       EQU 6

.code

; RCX = upper bound in UTF-16 units. RAX = new document.
; Leave a 16-byte prefix for parse_number and eight zero words for vector scans.
new_document PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rbx, rcx
    lea      rsi, [rcx*2+16+16+15]
    and      rsi, -16
    mov      edi, 4096
    cmp      rsi, rdi
    cmova    rdi, rsi
    lea      rcx, [rdi+DOC_BLOCK+BLOCK_DATA]
    call     xmalloc
    lea      rdx, [rax+DOC_BLOCK]
    mov      qword ptr [rax+DOC_ROOT], 0
    mov      [rax+DOC_HEAD], rdx
    mov      qword ptr [rdx], 0
    mov      [rdx+BLOCK_USED], rsi
    mov      [rdx+BLOCK_CAPACITY], rdi
    pxor     xmm0, xmm0
    movdqu   [rax+DOC_INPUT+rbx*2], xmm0
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    ret
new_document ENDP

; json_parse(const wchar_t *text). Never change the caller's string.
json_parse PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    test     rcx, rcx
    jz       invalid
    mov      rsi, rcx
    call     wide_length
    test     rax, rax
    jz       invalid
    cmp      rax, INPUT_LIMIT
    ja       invalid
    lea      rbx, [rax*2]
    mov      rcx, rax
    call     new_document
    mov      rdi, rax
    lea      rcx, [rax+DOC_INPUT]
    mov      rdx, rsi
    mov      r8, rbx
    call     copy_bytes
    mov      rcx, rdi
    lea      rdx, [rdi+DOC_INPUT]
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    jmp      finish_json
invalid:
    xor      eax, eax
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    ret
json_parse ENDP

; json_parse_utf8(const char *data, size_t length). Decode directly into the arena.
json_parse_utf8 PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    test     rcx, rcx
    jz       invalid
    test     rdx, rdx
    jz       invalid
    cmp      rdx, INPUT_LIMIT
    ja       invalid
    mov      rsi, rcx
    mov      rdi, rdx
    mov      rcx, rdx
    call     new_document
    mov      rbx, rax
    mov      rcx, rsi
    mov      rdx, rdi
    lea      r8, [rbx+DOC_INPUT]
    call     decode_utf8_strict
    mov      rcx, rbx
    test     al, al
    jz       decoding_failed
    lea      rdx, [rbx+DOC_INPUT]
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    jmp      finish_json
decoding_failed:
    call     xfree                 ; no extra blocks exist before parsing
invalid:
    xor      eax, eax
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    ret
json_parse_utf8 ENDP

; Only a single JSON value, optional leading BOM and whitespace may appear.
finish_json PROC PRIVATE FRAME
    push_nv  rbx
    frame_space 64
    .endprolog
    mov      rbx, rcx
    cmp      word ptr [rdx], 0feffh
    jne      initialize
    add      rdx, 2
initialize:
    lea      rax, [rbx+DOC_HEAD]
    lea      rcx, [rsp+32]
    mov      [rcx+CURSOR], rdx
    mov      [rcx+ARENA_PTR], rax
    mov      qword ptr [rcx+NESTING], 0   ; depth and node count
    call     parse_value
    mov      [rbx+DOC_ROOT], rax
    test     rax, rax
    jz       invalid
    lea      rcx, [rsp+32]
    call     skip_space
    cmp      word ptr [rax], 0
    jne      invalid
    mov      rax, rbx
    jmp      done
invalid:
    mov      rcx, rbx
    call     json_free
    xor      eax, eax
done:
    add      rsp, 64
    pop      rbx
    ret
finish_json ENDP

; json_free(JsonDoc *doc). Free extra blocks, then the document and its first block.
json_free PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    test     rcx, rcx
    jz       done
    mov      rsi, rcx
    lea      rdi, [rcx+DOC_BLOCK]
    mov      rbx, [rcx+DOC_HEAD]
next_block:
    cmp      rbx, rdi
    je       first_block
    mov      rcx, rbx
    mov      rbx, [rbx]
    call     xfree
    jmp      next_block
first_block:
    mov      rcx, rsi
    call     xfree
done:
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    ret
json_free ENDP

; json_get(const JsonValue *object, const wchar_t *name). Last duplicate wins.
; Skip other first letters before comparing the rest of a key.
json_get PROC
    xor      eax, eax
    test     rcx, rcx
    jz       done
    test     rdx, rdx
    jz       done
    cmp      dword ptr [rcx+VALUE_KIND], K_OBJECT
    jne      done
    movzx    r8d, word ptr [rdx]
    mov      rcx, [rcx+VALUE_FIRST]
member:
    test     rcx, rcx
    jz       done
    mov      r9, [rcx+VALUE_NAME]
    test     r9, r9
    jz       advance
    cmp      r8w, [r9]
    jne      advance
    test     r8d, r8d
    jz       matched
    mov      r10d, 2
compare_key:
    movzx    r11d, word ptr [r9+r10]
    cmp      r11w, [rdx+r10]
    jne      advance
    add      r10, 2
    test     r11d, r11d
    jnz      compare_key
matched:
    mov      rax, rcx
advance:
    mov      rcx, [rcx+VALUE_NEXT]
    jmp      member
done:
    ret
json_get ENDP


; json_text(const JsonValue *object, const wchar_t *name) -> const wchar_t *
json_text PROC FRAME
    frame_space 40
    .endprolog
    call     json_get
    mov      rcx, rax
    lea      rax, [s_empty]
    test     rcx, rcx
    je       L_return
    mov      edx, dword ptr [rcx]
    lea      r8d, [rdx - 3]
    cmp      r8d, 2
    jb       L_case_json_string
    cmp      edx, 1
    je       L_next
    cmp      edx, 2
    jne      L_return
    lea      rax, [s_true]
    jmp      L_return
L_case_json_string:
    mov      rax, qword ptr [rcx + 16]
    jmp      L_return
L_next:
    lea      rax, [s_false]
L_return:
    add      rsp, 40
    ret
json_text ENDP

; json_string(const JsonValue *object, const wchar_t *name) -> const wchar_t *
json_string PROC FRAME
    frame_space 40
    .endprolog
    call     json_get
    mov      rcx, rax
    lea      rax, [s_empty]
    test     rcx, rcx
    je       L_return
    cmp      dword ptr [rcx], 4
    jne      L_return
    mov      rax, qword ptr [rcx + 16]
L_return:
    add      rsp, 40
    ret
json_string ENDP

; json_is_true(const JsonValue *object, const wchar_t *name) -> bool
json_is_true PROC FRAME
    frame_space 40
    .endprolog
    call     json_get
    test     rax, rax
    je       L_next
    cmp      dword ptr [rax], 2
    sete     al
    jmp      L_return
L_next:
    xor      eax, eax
L_return:
    add      rsp, 40
    ret
json_is_true ENDP

; json_int(const JsonValue *value, int *out) -> bool
json_int PROC
    test     rcx, rcx
    je       L_return
    cmp      dword ptr [rcx], 3
    jne      L_return
    mov      rcx, qword ptr [rcx + 16]
    movzx    eax, word ptr [rcx]
    xor      r8d, r8d
    cmp      ax, 45
    sete     r8b
    add      r8d, r8d
    movzx    r9d, word ptr [rcx + r8]
    test     r9w, r9w
    je       L_return
    add      r8, rcx
    add      r8, 2
    xor      ecx, ecx
    mov      r10d, 80000000h
L_branch:
    lea      r11d, [r9 - 48]
    cmp      r11w, 9
    ja       L_return
    lea      rcx, [rcx + 4*rcx]
    movzx    r9d, r9w
    lea      rcx, [r9 + 2*rcx]
    add      rcx, -48
    cmp      rcx, r10
    jg       L_return
    movzx    r9d, word ptr [r8]
    add      r8, 2
    test     r9w, r9w
    jne      L_branch
    mov      r8, rcx
    neg      r8
    cmp      ax, 45
    cmovne   r8, rcx
    movsxd   rax, r8d
    cmp      rax, r8
    je       L_return_2
L_return:
    xor      eax, eax
    ret
L_return_2:
    mov      dword ptr [rdx], r8d
    mov      al, 1
    ret
json_int ENDP

; json_write_string(StrBuf *sb, const wchar_t *text)
json_write_string PROC FRAME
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
    mov      rdi, rdx
    mov      rsi, rcx
    mov      dx, 34
    call     sb_append_ch
    movzx    eax, word ptr [rdi]
    test     ax, ax
    je       L_branch
    lea      rbx, [s_u_04x]
    lea      r15, [s_r]
    lea      r12, [escaped_backslash]
    mov      rdx, rdi
L_test_ch_l:
    movzx    ebp, ax
    cmp      ebp, 12
    jle      L_test_ch_l_2
    cmp      ebp, 13
    je       L_test_ch_l_r
    cmp      ebp, 34
    je       L_test_ch_l_t
    cmp      ebp, 92
    jne      L_test_ch_0xd800_ch_0xdbff_text_2
    xor      r13d, r13d
    mov      r14, r12
    jmp      L_do_sb_append_n
L_test_ch_l_2:
    cmp      ebp, 9
    je       L_test_ch_0xd800_ch_0xdbff_text
    cmp      ebp, 10
    jne      L_test_ch_0xd800_ch_0xdbff_text_2
    xor      r13d, r13d
    lea      r14, [s_n]
    jmp      L_do_sb_append_n
L_test_ch_l_r:
    xor      r13d, r13d
    mov      r14, r15
    jmp      L_do_sb_append_n
L_test_ch_l_t:
    xor      r13d, r13d
    lea      r14, [escaped_quote]
    jmp      L_do_sb_append_n
L_test_ch_0xd800_ch_0xdbff_text:
    xor      r13d, r13d
    lea      r14, [s_t]
    jmp      L_do_sb_append_n
L_test_ch_0xd800_ch_0xdbff_text_2:
    mov      eax, ebp
    and      eax, 64512
    cmp      eax, 55296
    jne      L_test_ch_0x20_ch_0xd800_ch_0xd
    movzx    eax, word ptr [rdi + 2]
    and      eax, 64512
    cmp      eax, 56320
    jne      L_test_text_run
    add      rdi, 2
    jmp      L_loop_text_text
L_test_ch_0x20_ch_0xd800_ch_0xd:
    cmp      bp, 32
    setae    al
    mov      ecx, ebp
    add      ecx, 8192
    movzx    ecx, cx
    cmp      ecx, 63488
    setb     cl
    test     al, cl
    jne      L_loop_text_text
L_test_text_run:
    mov      r13b, 1
    xor      r14d, r14d
L_do_sb_append_n:
    mov      r8, rdi
    sub      r8, rdx
    jbe      L_do_sb_appendf
    sar      r8, 1
    mov      rcx, rsi
    call     sb_append_n
L_do_sb_appendf:
    mov      rcx, rsi
    test     r13b, r13b
    je       L_do_sb_append
    ; Escape control characters and lone surrogates so the file is always valid UTF-8.
    mov      rdx, rbx
    mov      r8d, ebp
    call     sb_appendf
    jmp      L_set_run
L_do_sb_append:
    mov      rdx, r14
    call     sb_append
L_set_run:
    lea      rdx, [rdi + 2]
L_loop_text_text:
    movzx    eax, word ptr [rdi + 2]
    add      rdi, 2
    test     ax, ax
    jne      L_test_ch_l
    sub      rdi, rdx
    jbe      L_branch
    sar      rdi, 1
    mov      rcx, rsi
    mov      r8, rdi
    call     sb_append_n
L_branch:
    mov      rcx, rsi
    mov      dx, 34
    add      rsp, 40
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    jmp      sb_append_ch
json_write_string ENDP

; Return the first non-whitespace position in RAX. The JSON alphabet
; permits only tab, line feed, carriage return and space as separators.
skip_space PROC PRIVATE
    mov      rax, [rcx+CURSOR]
    mov      rdx, 100002600h
scan:
    movzx    r8d, word ptr [rax]
    cmp      r8d, 32
    ja       done
    bt       rdx, r8
    jnc      done
    add      rax, 2
    jmp      scan
done:
    mov      [rcx+CURSOR], rax
    ret
skip_space ENDP

; Compact JSON usually has no whitespace between tokens.
read_cursor MACRO parser
    LOCAL ready
    mov      rax, [parser+CURSOR]
    cmp      word ptr [rax], 32
    ja       ready
    mov      rcx, parser
    call     skip_space
ready:
ENDM

; parse_value(Parser *parser). Reserve one aligned node from the current
; block. Only the slow path calls the arena to obtain a larger block.
parse_value PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    mov      rsi, rcx
    inc      dword ptr [rsi+NESTING]
    cmp      dword ptr [rsi+NESTING], DEPTH_LIMIT
    ja       invalid
    inc      dword ptr [rsi+NODE_COUNT]
    cmp      dword ptr [rsi+NODE_COUNT], NODE_LIMIT
    ja       invalid
    mov      rcx, [rsi+ARENA_PTR]
    mov      rax, [rcx]
    mov      rdx, [rax+BLOCK_USED]
    lea      r8, [rdx+VALUE_BYTES]
    cmp      r8, [rax+BLOCK_CAPACITY]
    ja       grow
    mov      [rax+BLOCK_USED], r8
    lea      rdi, [rax+rdx+BLOCK_DATA]
    jmp      initialize
grow:
    mov      edx, VALUE_BYTES
    call     arena_alloc
    mov      rdi, rax
initialize:
    pxor     xmm0, xmm0
    movdqu   [rdi], xmm0
    movdqu   [rdi+16], xmm0
    movdqu   [rdi+32], xmm0
    read_cursor rsi
    movzx    edx, word ptr [rax]
    cmp      edx, quote_ch
    je       string_value
    cmp      edx, '{'
    je       object_value
    cmp      edx, '['
    je       array_value
    lea      ecx, [rdx-'0']
    cmp      ecx, 9
    jbe      number_value
    cmp      edx, '-'
    je       number_value

    ; The padded input permits a four-character comparison at the final token.
    mov      rcx, qword ptr [rax]
    cmp      rcx, qword ptr [token_true]
    je       true_value
    cmp      rcx, qword ptr [token_null]
    je       four_chars
    cmp      rcx, qword ptr [token_false]
    jne      invalid
    cmp      word ptr [rax+8], 'e'
    jne      invalid
    mov      dword ptr [rdi+VALUE_KIND], K_FALSE
    add      rax, 2
    jmp      four_chars
true_value:
    mov      dword ptr [rdi+VALUE_KIND], K_TRUE
four_chars:
    add      rax, 8
    mov      [rsi+CURSOR], rax
    jmp      done

object_value:
    mov      dword ptr [rdi+VALUE_KIND], K_OBJECT
    mov      r8d, '}'
    jmp      container
array_value:
    mov      dword ptr [rdi+VALUE_KIND], K_ARRAY
    mov      r8d, ']'
container:
    mov      rcx, rsi
    mov      rdx, rdi
    call     parse_container
    test     eax, eax
    jz       invalid
    jmp      done
string_value:
    mov      dword ptr [rdi+VALUE_KIND], K_STRING
    mov      rcx, rsi
    call     json_decode_string
    jmp      set_text
number_value:
    mov      dword ptr [rdi+VALUE_KIND], K_NUMBER
    mov      rcx, rsi
    call     parse_number
set_text:
    test     rax, rax
    jz       invalid
    mov      [rdi+VALUE_TEXT], rax
    jmp      done
invalid:
    xor      edi, edi
done:
    dec      dword ptr [rsi+NESTING]
    mov      rax, rdi
    add      rsp, 40
    pop      rdi
    pop      rsi
    ret
parse_value ENDP

; RSI = parser, RDI = parent, RBX = link to the next node, R12 = closing
; delimiter, R14 = decoded name or NULL for arrays. Return 1 on success.
parse_container PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    push_nv  r12
    push_nv  r14
    frame_space 32
    .endprolog
    mov      rsi, rcx
    mov      rdi, rdx
    lea      rbx, [rdx+VALUE_FIRST]
    mov      r12d, r8d
    add      qword ptr [rsi+CURSOR], 2
    read_cursor rsi
    cmp      [rax], r12w
    je       closed
member:
    xor      r14d, r14d
    cmp      r12d, ']'
    je       read_value
    cmp      word ptr [rax], quote_ch
    jne      invalid
    mov      rcx, rsi
    call     json_decode_string
    test     rax, rax
    jz       invalid
    mov      r14, rax
    read_cursor rsi
    cmp      word ptr [rax], ':'
    jne      invalid
    add      rax, 2
    mov      [rsi+CURSOR], rax
read_value:
    mov      rcx, rsi
    call     parse_value
    test     rax, rax
    jz       invalid
    mov      [rax+VALUE_NAME], r14
    mov      [rbx], rax
    lea      rbx, [rax+VALUE_NEXT]
    inc      dword ptr [rdi+VALUE_COUNT]
    read_cursor rsi
    cmp      [rax], r12w
    je       closed
    cmp      word ptr [rax], ','
    jne      invalid
    add      rax, 2
    mov      [rsi+CURSOR], rax
    read_cursor rsi
    jmp      member                 ; no trailing comma
closed:
    add      rax, 2
    mov      [rsi+CURSOR], rax
    mov      eax, 1
    jmp      done
invalid:
    xor      eax, eax
done:
    add      rsp, 32
    pop      r14
    pop      r12
    pop      rbx
    pop      rdi
    pop      rsi
    ret
parse_container ENDP

; Numbers have to keep their spelling, including fractions and exponents.
; Move each unit one word left into the already consumed delimiter or the
; document prefix. This leaves room for NUL without losing the next token.
take_unit MACRO
    mov      [rdx-2], r8w
    add      rdx, 2
    movzx    r8d, word ptr [rdx]
ENDM

parse_number PROC PRIVATE
    mov      rdx, [rcx+CURSOR]
    lea      rax, [rdx-2]
    movzx    r8d, word ptr [rdx]
    cmp      r8d, '-'
    jne      integer_part
    take_unit
integer_part:
    cmp      r8d, '0'
    jne      first_digit
    take_unit
    jmp      fraction
first_digit:
    lea      r9d, [r8-'1']
    cmp      r9d, 8
    ja       invalid
digits:
    take_unit
    lea      r9d, [r8-'0']
    cmp      r9d, 9
    jbe      digits
fraction:
    cmp      r8d, '.'
    jne      exponent
    take_unit
    lea      r9d, [r8-'0']
    cmp      r9d, 9
    ja       invalid
fraction_digits:
    take_unit
    lea      r9d, [r8-'0']
    cmp      r9d, 9
    jbe      fraction_digits
exponent:
    mov      r9d, r8d
    or       r9d, 32
    cmp      r9d, 'e'
    jne      finish
    take_unit
    cmp      r8d, '+'
    je       sign
    cmp      r8d, '-'
    jne      exponent_start
sign:
    take_unit
exponent_start:
    lea      r9d, [r8-'0']
    cmp      r9d, 9
    ja       invalid
exponent_digits:
    take_unit
    lea      r9d, [r8-'0']
    cmp      r9d, 9
    jbe      exponent_digits
finish:
    mov      word ptr [rdx-2], 0
    mov      [rcx+CURSOR], rdx
    ret
invalid:
    xor      eax, eax
    ret
parse_number ENDP


; Decode in the document's UTF-16 buffer. Both entry points reserve seven
; extra words beyond the terminator so the last SSE2 load stays in bounds.
.const
align 16
quote_words      dw 8 dup(34)
slash_words      dw 8 dup(92)
control_limit    dw 8 dup(31)

.code
json_decode_string PROC PRIVATE
    mov      r8, [rcx+CURSOR]
    add      r8, 2
    mov      rdx, r8                ; return address of the decoded string
    pxor     xmm5, xmm5
scan_run:
    movdqu   xmm0, [r8]
    movdqa   xmm1, xmm0
    movdqa   xmm2, xmm0
    pcmpeqw  xmm1, quote_words
    pcmpeqw  xmm2, slash_words
    psubusw  xmm0, control_limit
    pcmpeqw  xmm0, xmm5
    por      xmm1, xmm2
    por      xmm0, xmm1
    pmovmskb eax, xmm0
    test     eax, eax
    jnz      special
    add      r8, 16
    jmp      scan_run
special:
    bsf      eax, eax
    add      r8, rax
    mov      r9, r8                 ; first output position that needs changing
next_unit:
    movzx    eax, word ptr [r8]
    add      r8, 2
    cmp      eax, 34
    je       finish
    cmp      eax, 32
    jb       invalid
    cmp      eax, 92
    jne      write_unit
    movzx    eax, word ptr [r8]
    add      r8, 2
    cmp      eax, 34
    je       write_unit
    cmp      eax, 92
    je       write_unit
    cmp      eax, '/'
    je       write_unit
    cmp      eax, 'u'
    je       unicode
    cmp      eax, 'b'
    je       backspace
    cmp      eax, 'f'
    je       form_feed
    cmp      eax, 'n'
    je       newline
    cmp      eax, 'r'
    je       carriage
    cmp      eax, 't'
    jne      invalid
    mov      eax, 9
    jmp      write_unit
backspace:
    mov      eax, 8
    jmp      write_unit
form_feed:
    mov      eax, 12
    jmp      write_unit
newline:
    mov      eax, 10
    jmp      write_unit
carriage:
    mov      eax, 13
    jmp      write_unit
unicode:
    pxor     xmm4, xmm4            ; pending high surrogate, if any
read_hex:
    xor      r10d, r10d
    mov      r11d, 4
hex_digit:
    movzx    eax, word ptr [r8]
    add      r8, 2
    sub      eax, '0'
    cmp      eax, 9
    jbe      accumulate
    add      eax, '0'
    or       eax, 32
    sub      eax, 'a'
    cmp      eax, 5
    ja       invalid
    add      eax, 10
accumulate:
    shl      r10d, 4
    or       r10d, eax
    dec      r11d
    jnz      hex_digit
    ; A decoded NUL would hide the rest of a value or an object key.
    mov      eax, r10d
    test     eax, eax
    jz       invalid
    movd     r11d, xmm4
    test     r11d, r11d
    jnz      second_half
    cmp      eax, 0d800h
    jb       write_unit
    cmp      eax, 0dfffh
    ja       write_unit
    cmp      eax, 0dc00h
    jae      invalid
    cmp      dword ptr [r8], 0075005ch   ; another \u escape must follow
    jne      invalid
    add      r8, 4
    movd     xmm4, eax
    jmp      read_hex
second_half:
    cmp      eax, 0dc00h
    jb       invalid
    cmp      eax, 0dfffh
    ja       invalid
    mov      [r9], r11w
    add      r9, 2
write_unit:
    mov      [r9], ax
    add      r9, 2
    jmp      next_unit
finish:
    mov      word ptr [r9], 0
    mov      [rcx+CURSOR], r8
    mov      rax, rdx
    ret
invalid:
    xor      eax, eax
    ret
json_decode_string ENDP

END
