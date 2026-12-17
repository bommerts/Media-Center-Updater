; NUL-terminated UTF-16 strings and strict UTF-8 input. Capacities include
; the terminator and are in UTF-16 code units unless explicitly marked bytes.
include native.inc

EXTERN __imp_CompareStringOrdinal:QWORD
EXTERN __imp_GetStringTypeW:QWORD
EXTERN __imp_MultiByteToWideChar:QWORD

.code

byte_length PROC
    xor      eax, eax
scan:
    cmp      byte ptr [rcx+rax], 0
    je       done
    inc      rax
    jmp      scan
done:
    ret
byte_length ENDP

; Each aligned load stays on a single page even at the end of a mapped buffer.
wide_length PROC
    mov      rdx, rcx
    test     cl, 1
    jnz      unaligned
    pxor     xmm0, xmm0
    and      rdx, -16
    movdqa   xmm1, [rdx]
    pcmpeqw  xmm1, xmm0
    pmovmskb eax, xmm1
    mov      r8, rcx
    and      ecx, 15
    shr      eax, cl
    test     eax, eax
    jnz      first_block
scan:
    add      rdx, 16
    movdqa   xmm1, [rdx]
    pcmpeqw  xmm1, xmm0
    pmovmskb eax, xmm1
    test     eax, eax
    jz       scan
    bsf      eax, eax
    sub      rdx, r8
    add      rax, rdx
    shr      rax, 1
    ret
first_block:
    bsf      eax, eax
    shr      eax, 1
    ret
unaligned:
    xor      eax, eax
odd_scan:
    cmp      word ptr [rcx+rax*2], 0
    je       done
    inc      rax
    jmp      odd_scan
done:
    ret
wide_length ENDP

wide_nlength PROC
    xor      eax, eax
scan:
    cmp      rax, rdx
    jae      done
    cmp      word ptr [rcx+rax*2], 0
    je       done
    inc      rax
    jmp      scan
done:
    ret
wide_nlength ENDP

; Bounded copy. A zero capacity is a no-op and a null source means empty.
str_copy PROC
    mov      r9, -1
    jmp      str_copy_n
str_copy ENDP

str_copy_n PROC
    test     rdx, rdx
    jz       done
    dec      rdx
    cmp      rdx, r9
    cmova    rdx, r9
    xor      eax, eax
    test     r8, r8
    jz       terminate
    test     rdx, rdx
    jz       terminate
copy_unit:
    movzx    r10d, word ptr [r8+rax*2]
    mov      [rcx+rax*2], r10w
    test     r10w, r10w
    jz       done
    inc      rax
    cmp      rax, rdx
    jb       copy_unit
terminate:
    mov      word ptr [rcx+rax*2], 0
done:
    ret
str_copy_n ENDP

wide_compare PROC
    sub      rdx, rcx
next_unit:
    movzx    eax, word ptr [rcx]
    movzx    r8d, word ptr [rdx+rcx]
    cmp      eax, r8d
    jne      different
    add      rcx, 2
    test     eax, eax
    jnz      next_unit
    ret
different:
    sub      eax, r8d
    ret
wide_compare ENDP

wide_ncompare PROC
    xor      eax, eax
    test     r8, r8
    jz       done
    sub      rdx, rcx
next_unit:
    movzx    eax, word ptr [rcx]
    movzx    r9d, word ptr [rcx+rdx]
    cmp      eax, r9d
    jne      different
    test     eax, eax
    jz       done
    add      rcx, 2
    dec      r8
    jnz      next_unit
    xor      eax, eax
done:
    ret
different:
    sub      eax, r9d
    ret
wide_ncompare ENDP

wide_icompare PROC FRAME
    frame_space 40
    .endprolog
    mov      r8, rdx
    mov      edx, -1
    mov      r9d, -1
    mov      dword ptr [rsp+32], 1
    call     qword ptr [__imp_CompareStringOrdinal]
    sub      eax, 2                 ; CSTR_EQUAL
    add      rsp, 40
    ret
wide_icompare ENDP

wide_find PROC
    mov      rax, rcx
scan:
    movzx    r8d, word ptr [rax]
    cmp      r8w, dx
    je       done
    add      rax, 2
    test     r8d, r8d
    jnz      scan
    xor      eax, eax
done:
    ret
wide_find ENDP

wide_find_last PROC
    xor      eax, eax
scan:
    movzx    r8d, word ptr [rcx]
    cmp      r8w, dx
    cmove    rax, rcx
    add      rcx, 2
    test     r8d, r8d
    jnz      scan
    ret
wide_find_last ENDP

; Return the count before the first member of a delimiter set.
wide_span_until PROC
    xor      eax, eax
next_unit:
    movzx    r8d, word ptr [rcx+rax*2]
    test     r8d, r8d
    jz       done
    mov      r9, rdx
next_delimiter:
    movzx    r10d, word ptr [r9]
    cmp      r10w, r8w
    je       done
    add      r9, 2
    test     r10d, r10d
    jnz      next_delimiter
    inc      rax
    jmp      next_unit
done:
    ret
wide_span_until ENDP

wide_find_any PROC FRAME
    frame_space 40
    .endprolog
    mov      [rsp+32], rcx
    call     wide_span_until
    mov      rcx, [rsp+32]
    lea      rax, [rcx+rax*2]
    xor      edx, edx
    cmp      word ptr [rax], 0
    cmove    rax, rdx
    add      rsp, 40
    ret
wide_find_any ENDP

; Split a writable string on delimiters. The caller owns the cursor at R8.
wide_token PROC
    test     rcx, rcx
    jnz      start_token
    mov      rcx, [r8]
    test     rcx, rcx
    jz       empty
start_token:
    xor      eax, eax
next_unit:
    movzx    r9d, word ptr [rcx]
    test     r9d, r9d
    jz       finish
    mov      r10, rdx
delimiter:
    movzx    r11d, word ptr [r10]
    cmp      r11w, r9w
    je       split_here
    add      r10, 2
    test     r11d, r11d
    jnz      delimiter
    test     rax, rax
    cmovz    rax, rcx
    add      rcx, 2
    jmp      next_unit
split_here:
    mov      word ptr [rcx], 0
    add      rcx, 2
    test     rax, rax
    jz       next_unit
finish:
    mov      [r8], rcx
    ret
empty:
    xor      eax, eax
    ret
wide_token ENDP

wide_search PROC
    mov      rax, rcx
    movzx    r8d, word ptr [rdx]
    test     r8d, r8d
    jz       done
candidate:
    movzx    r9d, word ptr [rax]
    test     r9d, r9d
    jz       missing
    cmp      r8w, r9w
    jne      advance
    mov      ecx, 2
check_suffix:
    movzx    r10d, word ptr [rdx+rcx]
    test     r10d, r10d
    jz       done
    cmp      [rax+rcx], r10w
    jne      advance
    add      rcx, 2
    jmp      check_suffix
advance:
    add      rax, 2
    jmp      candidate
missing:
    xor      eax, eax
done:
    ret
wide_search ENDP

; Test space (C1_SPACE) or an ASCII drive letter. Windows classifies other whitespace.
wide_class PROC
    movzx    ecx, cx
    cmp      dx, 8
    jne      alphabetic
    cmp      ecx, 127
    ja       unicode_space
    xor      eax, eax
    cmp      ecx, 32
    je       yes
    sub      ecx, 9
    cmp      ecx, 4
    setbe    al
    ret
yes:
    mov      eax, 1
    ret
alphabetic:
    or       ecx, 32
    sub      ecx, 'a'
    xor      eax, eax
    cmp      ecx, 25
    setbe    al
    ret
wide_class ENDP

unicode_space PROC PRIVATE FRAME
    frame_space 40
    .endprolog
    mov      [rsp+32], cx
    mov      word ptr [rsp+34], 0
    mov      ecx, 1                 ; CT_CTYPE1
    lea      rdx, [rsp+32]
    mov      r8d, 1
    lea      r9, [rsp+34]
    call     qword ptr [__imp_GetStringTypeW]
    movzx    eax, word ptr [rsp+34]
    and      eax, 8
    add      rsp, 40
    ret
unicode_space ENDP

; Parse a decimal HTTP Content-Length. An invalid or overflowing header
; becomes UINT64_MAX and fails the caller's size check.
parse_length PROC
    xor      eax, eax
    mov      r9d, 10
    cmp      word ptr [rcx], 0
    je       invalid
digit:
    movzx    r8d, word ptr [rcx]
    sub      r8d, '0'
    cmp      r8d, 9
    ja       invalid
    mul      r9
    jc       invalid
    add      rax, r8
    jc       invalid
    add      rcx, 2
    cmp      word ptr [rcx], 0
    jne      digit
    ret
invalid:
    mov      rax, -1
    ret
parse_length ENDP

; RCX = bytes, RDX = exact byte count, R8 = output with room for count+1 words.
; Expand ASCII 16 bytes at a time. Stop at the first non-ASCII block and let
; Windows validate the remaining UTF-8. NUL is invalid anywhere in a document.
decode_utf8_strict PROC
    pxor     xmm0, xmm0
    cmp      rdx, 16
    jb       tail
block_loop:
    movdqu   xmm1, [rcx]
    pmovmskb eax, xmm1
    test     eax, eax
    jnz      non_ascii
    movdqa   xmm2, xmm1
    pcmpeqb  xmm2, xmm0
    pmovmskb eax, xmm2
    test     eax, eax
    jnz      invalid
    movdqa   xmm2, xmm1
    punpcklbw xmm1, xmm0
    punpckhbw xmm2, xmm0
    movdqu   [r8], xmm1
    movdqu   [r8+16], xmm2
    add      rcx, 16
    add      r8, 32
    sub      rdx, 16
    cmp      rdx, 16
    jae      block_loop
tail:
    test     rdx, rdx
    jz       finish
tail_loop:
    movzx    eax, byte ptr [rcx]
    test     al, al
    js       non_ascii
    jz       invalid
    mov      [r8], ax
    inc      rcx
    add      r8, 2
    dec      rdx
    jnz      tail_loop
finish:
    mov      word ptr [r8], 0
    mov      eax, 1
    ret
non_ascii:
    mov      r9, rdx
check_nul:
    dec      r9
    cmp      byte ptr [rcx+r9], 0
    je       invalid
    test     r9, r9
    jnz      check_nul
    jmp      decode_suffix
invalid:
    xor      eax, eax
    ret
decode_utf8_strict ENDP

decode_suffix PROC PRIVATE FRAME
    frame_space 56
    .endprolog
    mov      [rsp+48], r8
    mov      [rsp+32], r8
    mov      [rsp+40], edx
    mov      r9d, edx
    mov      r8, rcx
    mov      edx, 8                 ; MB_ERR_INVALID_CHARS
    mov      ecx, 65001             ; CP_UTF8
    call     qword ptr [__imp_MultiByteToWideChar]
    test     eax, eax
    jz       done
    mov      r8, [rsp+48]
    mov      word ptr [r8+rax*2], 0
    mov      eax, 1
done:
    add      rsp, 56
    ret
decode_suffix ENDP

END
