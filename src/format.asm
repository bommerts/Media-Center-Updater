; Bounded Unicode formatting for the app's own format strings. The Windows
; x64 calling convention gives each variable argument an eight-byte slot.
include native.inc

EXTERN sb_reserve:PROC

.code

; str_fmt(destination, capacity, format, ...)
str_fmt PROC
    mov      [rsp+32], r9
    lea      r9, [rsp+32]
    jmp      str_vfmt
str_fmt ENDP

; Append directly to free space. Only a growth operation needs a second pass.
; StrBuf holds a pointer at 0, its character count at 8 and capacity at 16.
sb_appendf PROC FRAME
    push_nv  rbx
    push_nv  rsi
    push_nv  rdi
    frame_space 32
    .endprolog
    mov      [rsp+80], r8
    mov      [rsp+88], r9
    mov      rbx, rcx
    mov      rsi, rdx
write:
    mov      rax, [rbx+8]
    mov      rdi, [rbx+16]
    sub      rdi, rax
    mov      rcx, [rbx]
    lea      rcx, [rcx+rax*2]
    mov      rdx, rdi
    mov      r8, rsi
    lea      r9, [rsp+80]
    call     str_vfmt
    cmp      rax, rdi
    jb       complete
    mov      rcx, rbx
    mov      rdx, rax
    call     sb_reserve
    jmp      write
complete:
    add      [rbx+8], rax
    add      rsp, 32
    pop      rdi
    pop      rsi
    pop      rbx
    ret
sb_appendf ENDP

; RCX = destination, RDX = capacity, R8 = format, R9 = argument slots.
; Return the required character count, excluding the terminating zero.
; R10 always counts the full output even when the caller's buffer fills.
str_vfmt PROC FRAME
    push_nv  rdi
    push_nv  rsi
    push_nv  rbx
    push_nv  r12
    frame_space 72
    .endprolog
    mov      rdi, rcx
    mov      r12, rdx
    mov      rsi, r8
    mov      rbx, r9
    xor      r10d, r10d
    test     r12, r12
    jnz      reserve_nul
    xor      edi, edi
    jmp      next_unit
reserve_nul:
    dec      r12
next_unit:
    movzx    eax, word ptr [rsi]
    add      rsi, 2
    test     eax, eax
    jz       finish
    cmp      eax, '%'
    je       directive
emit_unit:
    cmp      r10, r12
    jae      count_unit
    mov      [rdi+r10*2], ax
count_unit:
    inc      r10
    jmp      next_unit

directive:
    xor      r8d, r8d               ; zero-filled field width
    xor      ecx, ecx               ; number of 'l' modifiers
read_spec:
    movzx    eax, word ptr [rsi]
    add      rsi, 2
    test     eax, eax
    jz       finish
    cmp      eax, '%'
    je       emit_unit
    cmp      eax, 'l'
    je       size_modifier
    lea      edx, [rax-'0']
    cmp      edx, 9
    ja       dispatch
    imul     r8d, r8d, 10
    add      r8d, edx
    cmp      r8d, 32
    jbe      read_spec
    mov      r8d, 32
    jmp      read_spec
size_modifier:
    inc      ecx
    jmp      read_spec
dispatch:
    mov      r9d, eax
    cmp      eax, 's'
    je       string_arg
    cmp      eax, 'c'
    je       char_arg
    cmp      eax, 'p'
    je       pointer_arg
    cmp      eax, 'd'
    je       number_arg
    cmp      eax, 'u'
    je       number_arg
    cmp      eax, 'X'
    jne      emit_unit
number_arg:
    mov      eax, [rbx]
    cmp      ecx, 2
    jb       got_number
    mov      rax, [rbx]
got_number:
    add      rbx, 8
    cmp      r9d, 'X'
    je       hex_number
    cmp      r9d, 'd'
    jne      decimal
    cmp      ecx, 2
    jae      signed64
    movsxd   rax, eax
signed64:
    test     rax, rax
    jns      decimal
    neg      rax
    cmp      r10, r12
    jae      count_sign
    mov      word ptr [rdi+r10*2], '-'
count_sign:
    inc      r10
    test     r8d, r8d
    jz       decimal
    dec      r8d
decimal:
    mov      ecx, 10
    jmp      digits
pointer_arg:
    mov      rax, [rbx]
    add      rbx, 8
    mov      r8d, 16
hex_number:
    mov      ecx, 16
digits:
    ; Build digits from right to left in the bounded 32-word scratch area.
    lea      r11, [rsp+64]
next_digit:
    xor      edx, edx
    div      rcx
    cmp      edx, 10
    jb       numeric
    add      edx, 'A'-'0'-10
numeric:
    add      edx, '0'
    sub      r11, 2
    mov      [r11], dx
    dec      r8d
    test     rax, rax
    jnz      next_digit
    test     r8d, r8d
    jg       next_digit
    lea      rcx, [rsp+64]
emit_number:
    movzx    eax, word ptr [r11]
    add      r11, 2
    cmp      r10, r12
    jae      count_digit
    mov      [rdi+r10*2], ax
count_digit:
    inc      r10
    cmp      r11, rcx
    jb       emit_number
    jmp      next_unit

char_arg:
    movzx    eax, word ptr [rbx]
    add      rbx, 8
    jmp      emit_unit
string_arg:
    mov      rcx, [rbx]
    add      rbx, 8
    test     rcx, rcx
    jz       next_unit
emit_string:
    movzx    eax, word ptr [rcx]
    test     eax, eax
    jz       next_unit
    add      rcx, 2
    cmp      r10, r12
    jae      count_string
    mov      [rdi+r10*2], ax
count_string:
    inc      r10
    jmp      emit_string

finish:
    test     rdi, rdi
    jz       done
    cmp      r10, r12
    cmovb    r12, r10
    mov      word ptr [rdi+r12*2], 0
done:
    mov      rax, r10
    add      rsp, 72
    pop      r12
    pop      rbx
    pop      rsi
    pop      rdi
    ret
str_vfmt ENDP

END
