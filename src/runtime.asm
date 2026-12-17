; Native process support. No C runtime or compiler startup code is linked into the app.
include native.inc

EXTERN __imp_ExitProcess:QWORD
EXTERN __imp_FatalAppExitW:QWORD
EXTERN __imp_GetProcessHeap:QWORD
EXTERN __imp_HeapAlloc:QWORD
EXTERN __imp_HeapReAlloc:QWORD
EXTERN __imp_HeapFree:QWORD
EXTERN BCryptGenRandom:PROC

.const
memory_error LABEL WORD
    wide "Media Center Updater ran out of memory and has to close."
    dw 0

.data?
PUBLIC stack_cookie
stack_cookie dq ?

.code

; Called before any protected frame is entered, once per process.
init_stack_cookie PROC FRAME
    frame_space 40
    .endprolog
    xor      ecx, ecx
    lea      rdx, stack_cookie
    mov      r8d, 8
    mov      r9d, 2                ; BCRYPT_USE_SYSTEM_PREFERRED_RNG
    call     BCryptGenRandom
    test     eax, eax
    js       unavailable
    cmp      stack_cookie, 0
    je       unavailable
    add      rsp, 40
    ret
unavailable:
    mov      ecx, 3
    call     qword ptr [__imp_ExitProcess]
    int      3
init_stack_cookie ENDP

; On a mismatch there is no safe stack to return through.
check_stack_cookie PROC
    cmp      rcx, stack_cookie
    jne      corrupt
    ret
corrupt:
    mov      ecx, 2                ; FAST_FAIL_STACK_COOKIE_CHECK_FAILURE
    int      29h
check_stack_cookie ENDP

; The caller has not allocated its frame yet. Touch each intervening guard page
; without using the stack or changing RAX, argument registers or nonvolatile state.
probe_stack PROC
    lea      r10, [rsp+8]
    mov      r11, rax
next_page:
    cmp      r11, 4096
    jb       last_page
    sub      r10, 4096
    test     byte ptr [r10], 0
    sub      r11, 4096
    jmp      next_page
last_page:
    sub      r10, r11
    test     byte ptr [r10], 0
    ret
probe_stack ENDP

app_is_development PROC
IFDEF MCU_DEV
    mov      eax, 1
ELSE
    xor      eax, eax
ENDIF
    ret
app_is_development ENDP

; All public allocations use the process heap. Callers release them with xfree.
; A zero-byte request receives one usable byte.
xalloc PROC
    mov      edx, 8                ; HEAP_ZERO_MEMORY
    jmp      allocate
xalloc ENDP

xmalloc PROC
    xor      edx, edx
    jmp      allocate
xmalloc ENDP

allocate PROC PRIVATE FRAME
    frame_space 56
    .endprolog
    cmp      rcx, 1
    adc      rcx, 0
    mov      [rsp+32], rcx
    mov      [rsp+40], edx
    call     qword ptr [__imp_GetProcessHeap]
    mov      rcx, rax
    mov      edx, [rsp+40]
    mov      r8, [rsp+32]
    call     qword ptr [__imp_HeapAlloc]
    test     rax, rax
    jz       failed
    add      rsp, 56
    ret
failed:
    call     out_of_memory
    int      3
allocate ENDP

xrealloc PROC FRAME
    frame_space 56
    .endprolog
    test     rcx, rcx
    jz       fresh
    cmp      rdx, 1
    adc      rdx, 0
    mov      [rsp+32], rcx
    mov      [rsp+40], rdx
    call     qword ptr [__imp_GetProcessHeap]
    mov      rcx, rax
    xor      edx, edx
    mov      r8, [rsp+32]
    mov      r9, [rsp+40]
    call     qword ptr [__imp_HeapReAlloc]
    test     rax, rax
    jz       failed
    add      rsp, 56
    ret
fresh:
    mov      rcx, rdx
    add      rsp, 56
    jmp      xmalloc
failed:
    call     out_of_memory
    int      3
xrealloc ENDP

xfree PROC FRAME
    frame_space 40
    .endprolog
    test     rcx, rcx
    jz       done
    mov      [rsp+32], rcx
    call     qword ptr [__imp_GetProcessHeap]
    mov      rcx, rax
    xor      edx, edx
    mov      r8, [rsp+32]
    call     qword ptr [__imp_HeapFree]
done:
    add      rsp, 40
    ret
xfree ENDP

out_of_memory PROC PRIVATE FRAME
    frame_space 40
    .endprolog
    xor      ecx, ecx
    lea      rdx, memory_error
    call     qword ptr [__imp_FatalAppExitW]
    mov      ecx, 3
    call     qword ptr [__imp_ExitProcess]
    int      3
out_of_memory ENDP

; Buffer operations take destination, source (or fill byte) and byte count.
; Return the original destination. The short cases never cross an object edge.
fill_bytes PROC
    mov      rax, rcx
    movzx    edx, dl
    imul     edx, edx, 01010101h
    cmp      r8, 16
    jb       short_fill
    movd     xmm0, edx
    pshufd   xmm0, xmm0, 0
    cmp      r8, 128
    jae      bulk_fill
next_vector:
    movdqu   [rcx], xmm0
    add      rcx, 16
    sub      r8, 16
    cmp      r8, 16
    jae      next_vector
    movdqu   [rcx+r8-16], xmm0
    ret
short_fill:
    cmp      r8, 8
    jb       four
    mov      [rcx], edx
    mov      [rcx+4], edx
    mov      [rcx+r8-8], edx
    mov      [rcx+r8-4], edx
    ret
four:
    cmp      r8, 4
    jb       tiny
    mov      [rcx], edx
    mov      [rcx+r8-4], edx
    ret
tiny:
    test     r8, r8
    jz       done
    mov      [rcx], dl
    cmp      r8, 1
    je       done
    mov      [rcx+r8-2], dx
done:
    ret
fill_bytes ENDP

bulk_fill PROC PRIVATE FRAME
    push_nv  rdi
    .endprolog
    mov      rdi, rcx
    mov      r9, rcx
    mov      rcx, r8
    shr      rcx, 3
    movq     rax, xmm0
    rep stosq
    mov      [r9+r8-8], rax
    mov      rax, r9
    pop      rdi
    ret
bulk_fill ENDP

move_bytes PROC
    mov      rax, rcx
    sub      rax, rdx
    cmp      rax, r8
    jae      copy_bytes
    mov      rax, rcx
    ; Back-to-front for overlapping higher destinations. Leave DF clear.
    cmp      r8, 16
    jb       tail_bytes
next_vector:
    sub      r8, 16
    movdqu   xmm0, [rdx+r8]
    movdqu   [rcx+r8], xmm0
    cmp      r8, 16
    jae      next_vector
tail_bytes:
    test     r8, r8
    jz       done
next_byte:
    dec      r8
    mov      r9b, [rdx+r8]
    mov      [rcx+r8], r9b
    jnz      next_byte
done:
    ret
move_bytes ENDP

copy_bytes PROC
    mov      rax, rcx
    cmp      r8, 16
    jb       short_copy
    cmp      r8, 32
    ja       bulk_copy
    movdqu   xmm0, [rdx]
    movdqu   xmm1, [rdx+r8-16]
    movdqu   [rcx], xmm0
    movdqu   [rcx+r8-16], xmm1
    ret
short_copy:
    cmp      r8, 8
    jb       four
    mov      r9, [rdx]
    mov      r10, [rdx+r8-8]
    mov      [rcx], r9
    mov      [rcx+r8-8], r10
    ret
four:
    cmp      r8, 4
    jb       tiny
    mov      r9d, [rdx]
    mov      r10d, [rdx+r8-4]
    mov      [rcx], r9d
    mov      [rcx+r8-4], r10d
    ret
tiny:
    test     r8, r8
    jz       done
    mov      r9b, [rdx]
    cmp      r8, 1
    je       single
    mov      r10w, [rdx+r8-2]
    mov      [rcx+r8-2], r10w
single:
    mov      [rcx], r9b
done:
    ret
copy_bytes ENDP

bulk_copy PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    .endprolog
    mov      rdi, rcx
    mov      rsi, rdx
    mov      rcx, r8
    rep movsb
    pop      rdi
    pop      rsi
    ret
bulk_copy ENDP

; Only equality is needed to decide whether the window background changed.
compare_bytes PROC
    xor      eax, eax
    cmp      r8, 16
    jb       trailing
next_vector:
    movdqu   xmm0, [rcx]
    movdqu   xmm1, [rdx]
    pcmpeqb  xmm0, xmm1
    pmovmskb r9d, xmm0
    cmp      r9d, 0ffffh
    jne      different
    add      rcx, 16
    add      rdx, 16
    sub      r8, 16
    cmp      r8, 16
    jae      next_vector
trailing:
    test     r8, r8
    jz       done
next_byte:
    dec      r8
    mov      r9b, [rcx+r8]
    cmp      r9b, [rdx+r8]
    jne      different
    test     r8, r8
    jnz      next_byte
done:
    ret
different:
    mov      eax, 1
    ret
compare_bytes ENDP

END
