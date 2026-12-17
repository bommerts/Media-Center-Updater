; Windows controls, fonts, themes, DPI scaling and GDI+ drawing.
; Control tags live in the low 32 bits of GWLP_USERDATA. The high half caches
; one text measurement. Both font and caption changes invalidate the cache.
include native.inc

EXTERN GdipAddPathArc:PROC
EXTERN GdipClosePathFigure:PROC
EXTERN GdipCreateFromHDC:PROC
EXTERN GdipCreatePath:PROC
EXTERN GdipCreatePen1:PROC
EXTERN GdipCreateSolidFill:PROC
EXTERN GdipDeleteBrush:PROC
EXTERN GdipDeleteGraphics:PROC
EXTERN GdipDeletePath:PROC
EXTERN GdipDeletePen:PROC
EXTERN GdipDrawArc:PROC
EXTERN GdipDrawEllipse:PROC
EXTERN GdipDrawLines:PROC
EXTERN GdipDrawPath:PROC
EXTERN GdipDrawPolygon:PROC
EXTERN GdipFillEllipse:PROC
EXTERN GdipFillPath:PROC
EXTERN GdipFillPolygon:PROC
EXTERN GdipSetPenEndCap:PROC
EXTERN GdipSetPenLineJoin:PROC
EXTERN GdipSetPenStartCap:PROC
EXTERN GdipSetPixelOffsetMode:PROC
EXTERN GdipSetSmoothingMode:PROC
EXTERN GdiplusShutdown:PROC
EXTERN GdiplusStartup:PROC
EXTERN check_stack_cookie:PROC
EXTERN fill_bytes:PROC
EXTERN wide_compare:PROC
EXTERN wide_length:PROC
EXTERN xfree:PROC
EXTERN xmalloc:PROC
EXTERN __imp_BeginPaint:QWORD
EXTERN __imp_BitBlt:QWORD
EXTERN __imp_CreateCompatibleBitmap:QWORD
EXTERN __imp_CreateCompatibleDC:QWORD
EXTERN __imp_CreateFontW:QWORD
EXTERN __imp_CreateSolidBrush:QWORD
EXTERN __imp_CreateWindowExW:QWORD
EXTERN __imp_DefWindowProcW:QWORD
EXTERN __imp_DeleteDC:QWORD
EXTERN __imp_DeleteObject:QWORD
EXTERN __imp_DrawTextW:QWORD
EXTERN __imp_EndPaint:QWORD
EXTERN __imp_EnumChildWindows:QWORD
EXTERN __imp_FillRect:QWORD
EXTERN __imp_GetAncestor:QWORD
EXTERN __imp_GetClientRect:QWORD
EXTERN __imp_GetComboBoxInfo:QWORD
EXTERN __imp_GetDC:QWORD
EXTERN __imp_GetModuleHandleW:QWORD
EXTERN __imp_GetParent:QWORD
EXTERN __imp_GetProcAddress:QWORD
EXTERN __imp_GetTextExtentPoint32W:QWORD
EXTERN __imp_GetTextMetricsW:QWORD
EXTERN __imp_GetWindowLongPtrW:QWORD
EXTERN __imp_GetWindowTextLengthW:QWORD
EXTERN __imp_GetWindowTextW:QWORD
EXTERN __imp_InitCommonControlsEx:QWORD
EXTERN __imp_InvalidateRect:QWORD
EXTERN __imp_IsWindowEnabled:QWORD
EXTERN __imp_KillTimer:QWORD
EXTERN __imp_LoadLibraryExW:QWORD
EXTERN __imp_MulDiv:QWORD
EXTERN __imp_RedrawWindow:QWORD
EXTERN __imp_RegGetValueW:QWORD
EXTERN __imp_RegisterClassW:QWORD
EXTERN __imp_ReleaseDC:QWORD
EXTERN __imp_SelectObject:QWORD
EXTERN __imp_SendMessageW:QWORD
EXTERN __imp_SetBkColor:QWORD
EXTERN __imp_SetBkMode:QWORD
EXTERN __imp_SetTextColor:QWORD
EXTERN __imp_SetTimer:QWORD
EXTERN __imp_SetWindowLongPtrW:QWORD
EXTERN __imp_SetWindowTextW:QWORD
EXTERN __imp_SetWindowTheme:QWORD
EXTERN __imp_ShowWindow:QWORD
EXTERN stack_cookie:QWORD

.const
align 4
f_0_14 LABEL BYTE
    dd       3E0F5C29h
align 16
vec_00f3f3f3 LABEL BYTE
    dd       0F3F3F3h
    dd       0FBFBFBh
    dd       0F9F9F9h
    dd       0DDF6DFh
align 16
vec_00202020 LABEL BYTE
    dd       202020h
    dd       2B2B2Bh
    dd       272727h
    dd       1B3D39h
align 16
vec_00cef4ff LABEL BYTE
    dd       0CEF4FFh
    dd       0E9E7FDh
    dd       0B85F00h
    dd       0F7B0Fh
align 16
vec_00193543 LABEL BYTE
    dd       193543h
    dd       262744h
    dd       0FFCD60h
    dd       5FCB6Ch
align 16
vec_00005d9d LABEL BYTE
    dd       5D9Dh
    dd       1C2BC4h
    dd       0E2E2E2h
    dd       1A1A1Ah
align 16
vec_0000e1fc LABEL BYTE
    dd       0E1FCh
    dd       0A499FFh
    dd       3A3A3Ah
    dd       0FFFFFFh
align 16
vec_00606060 LABEL BYTE
    dd       606060h
    dd       0A0A0A0h
    dd       0B85F00h
    dd       0BF6F1Ah
align 16
vec_00c8c8c8 LABEL BYTE
    dd       0C8C8C8h
    dd       787878h
    dd       0FFCD60h
    dd       0E9BD5Ah
align 16
vec_00ffffff LABEL BYTE
    dd       0FFFFFFh
    dd       0FDFDFDh
    dd       0F6F6F6h
    dd       0F0F0F0h
align 16
vec_00000000 LABEL BYTE
    dd       0
    dd       373737h
    dd       3E3E3Eh
    dd       303030h
align 4
f_0_5 LABEL BYTE
    dd       3F000000h
align 4
f_1 LABEL BYTE
    dd       3F800000h
align 4
f_0_11 LABEL BYTE
    dd       3DE147AEh
align 4
f_100 LABEL BYTE
    dd       42C80000h
align 4
f_22 LABEL BYTE
    dd       41B00000h
align 16
vec_41f00000 LABEL BYTE
    dd       41F00000h
    dd       41C00000h
    dd       41F00000h
    dd       42900000h
align 16
vec_428c0000 LABEL BYTE
    dd       428C0000h
    dd       42400000h
    db       4 dup(0)
    db       4 dup(0)
align 4
f_8 LABEL BYTE
    dd       41000000h
align 4
f_40 LABEL BYTE
    dd       42200000h
align 4
f_54 LABEL BYTE
    dd       42580000h
align 4
f_5 LABEL BYTE
    dd       40A00000h
align 4
f_0_1 LABEL BYTE
    dd       3DCCCCCDh
align 4
f_neg2 LABEL BYTE
    dd       0C0000000h
align 4
f_2 LABEL BYTE
    dd       40000000h
align 8
k_ui_init_input LABEL BYTE
    dd       1
    db       4 dup(0)
    dq       0
    dd       0
    dd       0
align 8
s_mcuspinner LABEL BYTE
    wide     "McuSpinner"
    dw       0
align 8
s_ntdll_dll LABEL BYTE
    wide     "ntdll.dll"
    dw       0
align 8
a_rtlgetversion LABEL BYTE
    db       'RtlGetVersion', 0
align 8
s_uxtheme_dll LABEL BYTE
    wide     "uxtheme.dll"
    dw       0
align 8
ui_set_dpi_specs LABEL BYTE
    dd       14
    dd       400
    dd       14
    dd       600
    dd       12
    dd       400
    dd       12
    dd       600
    dd       17
    dd       600
    dd       20
    dd       600
    dd       26
    dd       600
align 8
s_segoe_ui LABEL BYTE
    wide     "Segoe UI"
    dw       0
align 8
s_appsuselighttheme LABEL BYTE
    wide     "AppsUseLightTheme"
    dw       0
align 16
s_software_microsoft_windows_currentversion_theme LABEL BYTE
    wide     "Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
    dw       0
align 8
s_darkmode_explorer LABEL BYTE
    wide     "DarkMode_Explorer"
    dw       0
align 8
s_explorer LABEL BYTE
    wide     "Explorer"
    dw       0
align 8
s_static LABEL BYTE
    wide     "STATIC"
    dw       0
align 8
s_button LABEL BYTE
    wide     "BUTTON"
    dw       0
align 4
s_empty LABEL BYTE
    db       2 dup(0)
align 8
s_edit LABEL BYTE
    wide     "EDIT"
    dw       0
align 8
s_combobox LABEL BYTE
    wide     "COMBOBOX"
    dw       0
align 8
s_tooltips_class32 LABEL BYTE
    wide     "tooltips_class32"
    dw       0
align 4
s_space LABEL BYTE
    wide     " "
    dw       0
align 8
ui_severity_icon_info_line LABEL BYTE
    dd       3F000000h
    dd       3EEB851Fh
    dd       3F000000h
    dd       3F3851ECh
align 8
ui_severity_icon_info_dot LABEL BYTE
    dd       3F000000h
    dd       3E947AE1h
    dd       3F000000h
    dd       3E99999Ah
align 8
ui_severity_icon_warning_line LABEL BYTE
    dd       3F000000h
    dd       3E8A3D71h
    dd       3F000000h
    dd       3F0CCCCDh
align 8
ui_severity_icon_warning_dot LABEL BYTE
    dd       3F000000h
    dd       3F3851ECh
    dd       3F000000h
    dd       3F3AE148h
align 8
ui_severity_icon_check LABEL BYTE
    dd       3E947AE1h
    dd       3F051EB8h
    dd       3EE147AEh
    dd       3F2B851Fh
    dd       3F3851ECh
    dd       3EB851ECh
align 8
ui_severity_icon_cross_a LABEL BYTE
    dd       3EAE147Bh
    dd       3EAE147Bh
    dd       3F28F5C3h
    dd       3F28F5C3h
align 8
ui_severity_icon_cross_b LABEL BYTE
    dd       3F28F5C3h
    dd       3EAE147Bh
    dd       3EAE147Bh
    dd       3F28F5C3h
align 8
ui_logo_shaft LABEL BYTE
    dd       42940000h
    dd       42A80000h
    dd       42940000h
    dd       42800000h
align 8
ui_logo_head LABEL BYTE
    dd       42840000h
    dd       42900000h
    dd       42940000h
    dd       42800000h
    dd       42A40000h
    dd       42900000h
align 8
s_darkmode_cfd LABEL BYTE
    wide     "DarkMode_CFD"
    dw       0
align 8
s_cfd LABEL BYTE
    wide     "CFD"
    dw       0
align 8
draw_button_check LABEL BYTE
    dd       3E851EB8h
    dd       3F051EB8h
    dd       3ED70A3Dh
    dd       3F2E147Bh
    dd       3F400000h
    dd       3EA3D70Ah
align 4
s_on LABEL BYTE
    wide     "On"
    dw       0
align 8
s_off LABEL BYTE
    wide     "Off"
    dw       0

.data
align 4
dpi LABEL BYTE
    dd       96

.data?
align 16
theme db 96 dup(?)
align 8
fonts db 56 dup(?)
align 8
line_heights db 28 dup(?)
align 8
surface_brushes db 48 dup(?)
align 8
stroke_brush db 8 dup(?)
align 8
gdiplus_token db 8 dup(?)
align 8
allow_dark_mode_for_window db 8 dup(?)
align 8
set_preferred_app_mode db 8 dup(?)
align 8
flush_menu_themes db 8 dup(?)
align 8
field_brush db 8 dup(?)
align 8
tooltips db 8 dup(?)

; Four normal card switches (off/on, enabled/disabled). Each slot holds the
; drawing DC, selected bitmap, previous bitmap and width/height in pixels.
switch_images db 4 * 32 dup(?)

.code

; ui_px(int value) -> int
ui_px PROC
    mov      edx, dword ptr [dpi]
    cmp      edx, 96
    jne      L_next
    mov      eax, ecx
    ret
L_next:
    mov      r8d, 96
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_MulDiv]
ui_px ENDP

; ui_theme(void) -> const Theme *
ui_theme PROC
    lea      rax, [theme]
    ret
ui_theme ENDP

; ui_font(FontId id) -> HFONT
ui_font PROC
    movsxd   rax, ecx
    lea      rcx, [fonts]
    mov      rax, qword ptr [rcx + 8*rax]
    ret
ui_font ENDP

; ui_line_height(FontId id) -> int
ui_line_height PROC
    movsxd   rax, ecx
    lea      rcx, [line_heights]
    mov      eax, dword ptr [rcx + 4*rax]
    ret
ui_line_height ENDP

; ui_surface_brush(Surface surface) -> HBRUSH
ui_surface_brush PROC
    movsxd   rax, ecx
    lea      rcx, [surface_brushes]
    mov      rax, qword ptr [rcx + 8*rax]
    ret
ui_surface_brush ENDP

; ui_stroke_brush(void) -> HBRUSH
ui_stroke_brush PROC
    mov      rax, qword ptr [stroke_brush]
    ret
ui_stroke_brush ENDP

; ui_init(void)
ui_init PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 432
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 424], rax
    mov      rax, 40FF00000008h
    lea      rcx, [rsp + 136]
    mov      qword ptr [rcx], rax
    call     qword ptr [__imp_InitCommonControlsEx]
    mov      rax, qword ptr [k_ui_init_input+16]
    lea      rdx, [rsp + 112]
    mov      qword ptr [rdx + 16], rax
    movups   xmm0, xmmword ptr [k_ui_init_input]
    movaps   xmmword ptr [rdx], xmm0
    lea      rcx, [gdiplus_token]
    xor      esi, esi
    xor      r8d, r8d
    call     GdiplusStartup
    xorps    xmm0, xmm0
    lea      rdi, [rsp + 32]
    movaps   xmmword ptr [rdi], xmm0
    movaps   xmmword ptr [rdi + 48], xmm0
    movaps   xmmword ptr [rdi + 32], xmm0
    movaps   xmmword ptr [rdi + 16], xmm0
    lea      rax, [spinner_proc]
    mov      qword ptr [rdi + 8], rax
    mov      rbx, qword ptr [__imp_GetModuleHandleW]
    xor      ecx, ecx
    call     rbx
    mov      qword ptr [rdi + 24], rax
    lea      rax, [s_mcuspinner]
    mov      qword ptr [rdi + 64], rax
    mov      dword ptr [rdi + 20], 16
    mov      rcx, rdi
    call     qword ptr [__imp_RegisterClassW]
    ; Windows has no public way to give classic controls, menus and scroll bars their dark appearance. These
    ; uxtheme entry points have been stable since Windows 10 version 1903, the oldest version this app supports is
    ; newer, and the app still works (with light menus and scroll bars) without them.
    lea      rcx, [s_ntdll_dll]
    call     rbx
    test     rax, rax
    je       L_do_fill_bytes
    lea      rdx, [a_rtlgetversion]
    mov      rcx, rax
    call     qword ptr [__imp_GetProcAddress]
    mov      rsi, rax
L_do_fill_bytes:
    lea      rdi, [rsp + 152]
    mov      r8d, 272
    mov      rcx, rdi
    xor      edx, edx
    call     fill_bytes
    mov      dword ptr [rdi - 4], 276
    lea      rcx, [s_uxtheme_dll]
    xor      edx, edx
    mov      r8d, 2048
    call     qword ptr [__imp_LoadLibraryExW]
    mov      rdi, rax
    test     rax, rax
    setne    al
    test     rsi, rsi
    setne    cl
    and      cl, al
    cmp      cl, 1
    jne      L_do_ui_set_theme
    lea      rcx, [rsp + 148]
    call     rsi
    test     eax, eax
    jne      L_do_ui_set_theme
    cmp      dword ptr [rsp + 160], 18362
    jb       L_do_ui_set_theme
    mov      rsi, qword ptr [__imp_GetProcAddress]
    mov      edx, 133
    mov      rcx, rdi
    call     rsi
    mov      qword ptr [allow_dark_mode_for_window], rax
    mov      edx, 135
    mov      rcx, rdi
    call     rsi
    mov      qword ptr [set_preferred_app_mode], rax
    mov      edx, 136
    mov      rcx, rdi
    call     rsi
    mov      qword ptr [flush_menu_themes], rax
L_do_ui_set_theme:
    mov      cl, 1
    call     ui_set_theme
    mov      rax, qword ptr [rsp + 424]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 432
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 424]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
ui_init ENDP

; spinner_proc(HWND window, UINT message, WPARAM wparam, LPARAM lparam) -> LRESULT CALLBACK
spinner_proc PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 192
    movaps   xmmword ptr [rsp + 176], xmm6
    .savexmm128 xmm6, 176
    .endprolog
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 168], rax
    cmp      edx, 15
    je       L_do_BeginPaint
    cmp      edx, 20
    je       L_branch
    cmp      edx, 275
    jne      L_return_defwindowprocw_window_message_wparam_l
    xor      r12d, r12d
    mov      rcx, rsi
    xor      edx, edx
    call     qword ptr [__imp_GetWindowLongPtrW]
    mov      rcx, rax
    add      rax, 14
    mov      rdx, 2D82D82D82D82D83h
    imul     rdx
    mov      rax, rdx
    shr      rax, 63
    sar      rdx, 6
    add      rdx, rax
    imul     rax, rdx, 360
    neg      rax
    lea      r8, [rcx + rax]
    add      r8, 14
    mov      rcx, rsi
    xor      edx, edx
    call     qword ptr [__imp_SetWindowLongPtrW]
    mov      rcx, rsi
    xor      edx, edx
    xor      r8d, r8d
    call     qword ptr [__imp_InvalidateRect]
    jmp      L_branch_2
L_branch:
    mov      r12d, 1
    jmp      L_branch_2
L_do_BeginPaint:
    lea      rdx, [rsp + 96]
    mov      rcx, rsi
    call     qword ptr [__imp_BeginPaint]
    mov      rbx, rax
    lea      r12, [rsp + 80]
    mov      rcx, rsi
    mov      rdx, r12
    call     qword ptr [__imp_GetClientRect]
    mov      rcx, rbx
    call     qword ptr [__imp_CreateCompatibleDC]
    mov      rdi, rax
    mov      edx, dword ptr [r12 + 8]
    mov      r8d, dword ptr [r12 + 12]
    mov      rcx, rbx
    call     qword ptr [__imp_CreateCompatibleBitmap]
    mov      r14, rax
    mov      rcx, rdi
    mov      rdx, rax
    call     qword ptr [__imp_SelectObject]
    mov      r15, rax
    mov      rcx, rsi
    mov      edx, -21
    call     qword ptr [__imp_GetWindowLongPtrW]
    movzx    eax, al
    lea      rcx, [surface_brushes]
    mov      r8, qword ptr [rcx + 8*rax]
    mov      rcx, rdi
    mov      rdx, r12
    call     qword ptr [__imp_FillRect]
    mov      rcx, rdi
    call     begin_shapes
    test     rax, rax
    je       L_do_BitBlt
    mov      r12, rax
    xorps    xmm6, xmm6
    cvtsi2ss xmm6, dword ptr [rsp + 88]
    mulss    xmm6, dword ptr [f_0_14]
    mov      ecx, dword ptr [theme+60]
    movaps   xmm1, xmm6
    call     round_pen
    mov      r13, rax
    mov      rcx, rsi
    xor      edx, edx
    call     qword ptr [__imp_GetWindowLongPtrW]
    cvtsi2ss xmm0, rax
    movsd    xmm1, qword ptr [rsp + 88]
    cvtdq2ps xmm1, xmm1
    movaps   xmm2, xmm6
    addss    xmm2, xmm6
    shufps   xmm2, xmm2, 0
    subps    xmm1, xmm2
    movaps   xmm2, xmm1
    shufps   xmm1, xmm1, 85
    movss    dword ptr [rsp + 48], xmm0
    movss    dword ptr [rsp + 32], xmm2
    movss    dword ptr [rsp + 40], xmm1
    mov      dword ptr [rsp + 56], 43820000h
    mov      rcx, r12
    mov      rdx, r13
    movaps   xmm2, xmm6
    movaps   xmm3, xmm6
    call     GdipDrawArc
    mov      rcx, r13
    call     GdipDeletePen
    mov      rcx, r12
    call     GdipDeleteGraphics
L_do_BitBlt:
    mov      r9d, dword ptr [rsp + 88]
    mov      eax, dword ptr [rsp + 92]
    xor      r12d, r12d
    mov      dword ptr [rsp + 56], r12d
    mov      dword ptr [rsp + 48], r12d
    mov      qword ptr [rsp + 40], rdi
    mov      dword ptr [rsp + 32], eax
    mov      dword ptr [rsp + 64], 13369376
    mov      rcx, rbx
    xor      edx, edx
    xor      r8d, r8d
    call     qword ptr [__imp_BitBlt]
    mov      rcx, rdi
    mov      rdx, r15
    call     qword ptr [__imp_SelectObject]
    mov      rcx, r14
    call     qword ptr [__imp_DeleteObject]
    mov      rcx, rdi
    call     qword ptr [__imp_DeleteDC]
    lea      rdx, [rsp + 96]
    mov      rcx, rsi
    call     qword ptr [__imp_EndPaint]
L_branch_2:
    mov      rax, qword ptr [rsp + 168]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      rax, r12
    movaps   xmm6, xmmword ptr [rsp + 176]
    add      rsp, 192
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_return_defwindowprocw_window_message_wparam_l:
    mov      rax, qword ptr [rsp + 168]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      rcx, rsi
    movaps   xmm6, xmmword ptr [rsp + 176]
    add      rsp, 192
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_DefWindowProcW]
L_cookie_error:
    mov      rcx, qword ptr [rsp + 168]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
spinner_proc ENDP

; ui_set_theme(bool dark)
ui_set_theme PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 40
    .endprolog
    cmp      byte ptr [theme], cl
    jne      L_set_theme_dark
    cmp      qword ptr [surface_brushes], 0
    je       L_set_theme_dark
    cmp      qword ptr [field_brush], 0
    je       L_set_theme_dark
    cmp      qword ptr [stroke_brush], 0
    jne      L_return
L_set_theme_dark:
    movzx    esi, cl
    movd     xmm0, esi
    pshufd   xmm0, xmm0, 0
    pslld    xmm0, 31
    psrad    xmm0, 31
    movdqa   xmm2, xmm0
    pandn    xmm2, xmmword ptr [vec_00f3f3f3]
    movdqa   xmm1, xmmword ptr [vec_00202020]
    pand     xmm1, xmm0
    por      xmm1, xmm2
    movdqa   xmm3, xmm0
    pandn    xmm3, xmmword ptr [vec_00cef4ff]
    movdqa   xmm2, xmmword ptr [vec_00193543]
    pand     xmm2, xmm0
    por      xmm2, xmm3
    movdqa   xmm4, xmm0
    pandn    xmm4, xmmword ptr [vec_00005d9d]
    movdqa   xmm3, xmmword ptr [vec_0000e1fc]
    pand     xmm3, xmm0
    por      xmm3, xmm4
    movdqa   xmm4, xmm0
    pandn    xmm4, xmmword ptr [vec_00606060]
    movdqa   xmm5, xmmword ptr [vec_00c8c8c8]
    pand     xmm5, xmm0
    por      xmm5, xmm4
    movdqa   xmm4, xmm0
    pandn    xmm4, xmmword ptr [vec_00ffffff]
    pand     xmm0, xmmword ptr [vec_00000000]
    mov      byte ptr [theme], cl
    por      xmm0, xmm4
    test     sil, sil
    mov      eax, 4737096
    mov      ecx, 13684944
    cmovne   ecx, eax
    mov      eax, 2039583
    mov      edx, 16777215
    cmovne   edx, eax
    mov      eax, 6316128
    mov      r8d, 10526880
    cmovne   r8d, eax
    movdqu   xmmword ptr [theme+4], xmm1
    lea      rdi, [theme+4]
    movdqu   xmmword ptr [theme+20], xmm2
    movdqu   xmmword ptr [theme+36], xmm3
    movdqu   xmmword ptr [theme+52], xmm5
    movdqu   xmmword ptr [theme+68], xmm0
    mov      dword ptr [theme+84], ecx
    mov      dword ptr [theme+88], edx
    mov      dword ptr [theme+92], r8d
    xor      ebx, ebx
    lea      r14, [surface_brushes]
    mov      r15, qword ptr [__imp_CreateSolidBrush]
    mov      r12, qword ptr [__imp_DeleteObject]
L_test_surface_brushes_i:
    mov      rcx, qword ptr [rbx + r14]
    test     rcx, rcx
    je       L_set_surface_brushes_i
    call     r12
L_set_surface_brushes_i:
    mov      ecx, dword ptr [rdi]
    call     r15
    mov      qword ptr [rbx + r14], rax
    add      rbx, 8
    add      rdi, 4
    cmp      rbx, 48
    jne      L_test_surface_brushes_i
    mov      rcx, qword ptr [field_brush]
    test     rcx, rcx
    je       L_do_CreateSolidBrush
    call     qword ptr [__imp_DeleteObject]
L_do_CreateSolidBrush:
    mov      ecx, dword ptr [theme+88]
    call     qword ptr [__imp_CreateSolidBrush]
    mov      qword ptr [field_brush], rax
    mov      rcx, qword ptr [stroke_brush]
    test     rcx, rcx
    je       L_do_CreateSolidBrush_2
    call     qword ptr [__imp_DeleteObject]
L_do_CreateSolidBrush_2:
    mov      ecx, dword ptr [theme+44]
    call     qword ptr [__imp_CreateSolidBrush]
    mov      qword ptr [stroke_brush], rax
    mov      rax, qword ptr [set_preferred_app_mode]
    test     rax, rax
    je       L_test_flush_menu_themes
    xor      esi, 3
    mov      ecx, esi
    call     rax
L_test_flush_menu_themes:
    mov      rax, qword ptr [flush_menu_themes]
    test     rax, rax
    je       L_return
    add      rsp, 40
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      rax
L_return:
    add      rsp, 40
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    ret
ui_set_theme ENDP

clear_switch_images PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    lea      rsi, [switch_images]
    mov      edi, 4
next_image:
    mov      rcx, qword ptr [rsi]
    test     rcx, rcx
    je       skip_image
    mov      rdx, qword ptr [rsi + 16]
    call     qword ptr [__imp_SelectObject]
    mov      rcx, qword ptr [rsi + 8]
    call     qword ptr [__imp_DeleteObject]
    mov      rcx, qword ptr [rsi]
    call     qword ptr [__imp_DeleteDC]
    mov      qword ptr [rsi], 0
skip_image:
    add      rsi, 32
    dec      edi
    jne      next_image
    add      rsp, 40
    pop      rdi
    pop      rsi
    ret
clear_switch_images ENDP

; ui_shutdown(void)
ui_shutdown PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    call     clear_switch_images
    xor      edi, edi
    lea      rbx, [fonts]
    mov      rsi, qword ptr [__imp_DeleteObject]
L_loop_int_i_0_i_font_count_i:
    mov      rcx, qword ptr [rdi + rbx]
    test     rcx, rcx
    je       L_loop_int_i_0_i_font_count_i_2
    call     rsi
    mov      qword ptr [rdi + rbx], 0
L_loop_int_i_0_i_font_count_i_2:
    add      rdi, 8
    cmp      rdi, 56
    jne      L_loop_int_i_0_i_font_count_i
    xor      edi, edi
    lea      rbx, [surface_brushes]
L_loop_int_i_0_i_surface_count:
    mov      rcx, qword ptr [rdi + rbx]
    test     rcx, rcx
    je       L_do_DeleteObject
    call     rsi
    mov      qword ptr [rdi + rbx], 0
L_do_DeleteObject:
    add      rdi, 8
    cmp      rdi, 48
    jne      L_loop_int_i_0_i_surface_count
    mov      rcx, qword ptr [field_brush]
    test     rcx, rcx
    je       L_do_DeleteObject_2
    call     qword ptr [__imp_DeleteObject]
    mov      qword ptr [field_brush], 0
L_do_DeleteObject_2:
    mov      rcx, qword ptr [stroke_brush]
    test     rcx, rcx
    je       L_do_GdiplusShutdown
    call     qword ptr [__imp_DeleteObject]
    mov      qword ptr [stroke_brush], 0
L_do_GdiplusShutdown:
    mov      rcx, qword ptr [gdiplus_token]
    test     rcx, rcx
    je       L_return
    call     GdiplusShutdown
    mov      qword ptr [gdiplus_token], 0
L_return:
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    ret
ui_shutdown ENDP

; ui_set_dpi(UINT value)
ui_set_dpi PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 184
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 176], rax
    cmp      ecx, dword ptr [dpi]
    jne      L_do_GetDC
    cmp      qword ptr [fonts], 0
    jne      L_branch
L_do_GetDC:
    test     ecx, ecx
    mov      eax, 96
    cmove    ecx, eax
    mov      dword ptr [dpi], ecx
    xor      r14d, r14d
    xor      ecx, ecx
    call     qword ptr [__imp_GetDC]
    mov      rsi, rax
    lea      r15, [fonts]
    lea      r12, [ui_set_dpi_specs]
    mov      r13, qword ptr [__imp_SelectObject]
    lea      rbp, [line_heights]
    xor      edi, edi
L_do_DeleteObject:
    mov      rcx, qword ptr [r15]
    test     rcx, rcx
    je       L_do_MulDiv
    call     qword ptr [__imp_DeleteObject]
L_do_MulDiv:
    mov      ecx, dword ptr [r12 + 2*rdi]
    mov      ebx, dword ptr [r12 + 2*rdi + 4]
    mov      edx, dword ptr [dpi]
    cmp      edx, 96
    je       L_set_fonts_i
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      ecx, eax
L_set_fonts_i:
    neg      ecx
    lea      rax, [s_segoe_ui]
    mov      qword ptr [rsp + 104], rax
    mov      dword ptr [rsp + 96], r14d
    mov      dword ptr [rsp + 80], r14d
    mov      dword ptr [rsp + 72], r14d
    mov      dword ptr [rsp + 56], r14d
    mov      dword ptr [rsp + 48], r14d
    mov      dword ptr [rsp + 40], r14d
    mov      dword ptr [rsp + 32], ebx
    mov      dword ptr [rsp + 88], 5
    mov      dword ptr [rsp + 64], 1
    xor      edx, edx
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_CreateFontW]
    mov      qword ptr [r15], rax
    mov      rcx, rsi
    mov      rdx, rax
    call     r13
    mov      rbx, rax
    mov      rcx, rsi
    lea      rdx, [rsp + 116]
    call     qword ptr [__imp_GetTextMetricsW]
    mov      rcx, rsi
    mov      rdx, rbx
    call     r13
    mov      eax, dword ptr [rsp + 116]
    mov      dword ptr [rdi + rbp], eax
    add      r15, 8
    add      rdi, 4
    cmp      rdi, 28
    jne      L_do_DeleteObject
    xor      ecx, ecx
    mov      rdx, rsi
    call     qword ptr [__imp_ReleaseDC]
    mov      rcx, qword ptr [tooltips]
    test     rcx, rcx
    je       L_branch
    mov      edx, dword ptr [dpi]
    mov      r9d, 340
    cmp      edx, 96
    je       L_do_SendMessageW
    mov      ecx, 340
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    movsxd   r9, eax
    mov      rcx, qword ptr [tooltips]
L_do_SendMessageW:
    mov      edx, 1048
    xor      r8d, r8d
    call     qword ptr [__imp_SendMessageW]
L_branch:
    mov      rax, qword ptr [rsp + 176]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 184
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
    mov      rcx, qword ptr [rsp + 176]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
ui_set_dpi ENDP

; ui_system_uses_dark(void) -> bool
ui_system_uses_dark PROC FRAME
    push_nv  rsi
    frame_space 80
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 72], rax
    lea      rsi, [rsp + 68]
    mov      dword ptr [rsi], 1
    lea      rax, [rsp + 64]
    mov      dword ptr [rax], 4
    mov      qword ptr [rsp + 48], rax
    mov      qword ptr [rsp + 40], rsi
    mov      qword ptr [rsp + 32], 0
    lea      rdx, [s_software_microsoft_windows_currentversion_theme]
    lea      r8, [s_appsuselighttheme]
    mov      rcx, -2147483647
    mov      r9d, 16
    call     qword ptr [__imp_RegGetValueW]
    cmp      dword ptr [rsi], 0
    sete     al
    mov      rcx, qword ptr [rsp + 72]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 80
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 72]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
ui_system_uses_dark ENDP

; ui_theme_scrollbars(HWND window)
ui_theme_scrollbars PROC FRAME
    push_nv  rsi
    frame_space 32
    .endprolog
    mov      rsi, rcx
    mov      rax, qword ptr [allow_dark_mode_for_window]
    test     rax, rax
    je       L_next
    movzx    edx, byte ptr [theme]
    mov      rcx, rsi
    call     rax
    cmp      qword ptr [allow_dark_mode_for_window], 0
    setne    al
    jmp      L_return
L_next:
    xor      eax, eax
L_return:
    lea      rcx, [s_darkmode_explorer]
    lea      rdx, [s_explorer]
    test     byte ptr [theme], al
    cmovne   rdx, rcx
    mov      rcx, rsi
    xor      r8d, r8d
    add      rsp, 32
    pop      rsi
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_SetWindowTheme]
ui_theme_scrollbars ENDP

; ui_label(HWND parent, const wchar_t *text, FontId font, TextRole role, Surface surface) -> HWND
ui_label PROC FRAME
    frame_space 56
    .endprolog
    mov      rax, rcx
    mov      ecx, r8d
    shl      ecx, 16
    shl      r9d, 8
    or       r9d, ecx
    or       r9d, dword ptr [rsp + 96]
    or       r9d, 268435456
    movsxd   rcx, r9d
    mov      dword ptr [rsp + 40], r8d
    mov      qword ptr [rsp + 48], rcx
    mov      dword ptr [rsp + 32], 0
    lea      rcx, [s_static]
    mov      r8d, 8320
    mov      r9, rax
    call     create_control
    nop
    add      rsp, 56
    ret
ui_label ENDP

; create_control(const wchar_t *class_name, const wchar_t *text, DWORD style, HWND parent, int id, FontId
; font, LONG_PTR data) -> HWND
create_control PROC PRIVATE FRAME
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
    mov      rdi, r9
    mov      ebx, r8d
    mov      r14, rdx
    mov      r15, rcx
    movsxd   r12, dword ptr [rsp + 216]
    mov      rsi, qword ptr [rsp + 224]
    movsxd   r13, dword ptr [rsp + 208]
    xor      ebp, ebp
    xor      ecx, ecx
    call     qword ptr [__imp_GetModuleHandleW]
    or       ebx, 50000000h
    mov      qword ptr [rsp + 80], rax
    mov      qword ptr [rsp + 72], r13
    mov      qword ptr [rsp + 64], rdi
    mov      dword ptr [rsp + 56], ebp
    mov      dword ptr [rsp + 48], ebp
    mov      dword ptr [rsp + 40], ebp
    mov      dword ptr [rsp + 32], ebp
    mov      qword ptr [rsp + 88], 0
    xor      ecx, ecx
    mov      rdx, r15
    mov      r8, r14
    mov      r9d, ebx
    call     qword ptr [__imp_CreateWindowExW]
    mov      rdi, rax
    mov      rcx, rax
    mov      edx, -21
    mov      r8, rsi
    call     qword ptr [__imp_SetWindowLongPtrW]
    lea      rax, [fonts]
    mov      r8, qword ptr [rax + 8*r12]
    mov      rcx, rdi
    mov      edx, 48
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    mov      rax, rdi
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
create_control ENDP

; ui_button(HWND parent, int id, const wchar_t *text, ButtonKind kind, Surface surface) -> HWND
ui_button PROC FRAME
    frame_space 56
    .endprolog
    mov      r10, r8
    mov      rax, rcx
    mov      ecx, r9d
    and      ecx, -2
    xor      r8d, r8d
    cmp      ecx, 2
    sete     r8b
    lea      r8d, [r8 + 2*r8]
    add      r8d, 65536
    xor      ecx, ecx
    cmp      r9d, 4
    sete     cl
    mov      r11d, ecx
    shl      r9d, 8
    or       r9d, dword ptr [rsp + 96]
    shl      r11d, 16
    or       r9d, r11d
    or       r9d, 536870912
    movsxd   r9, r9d
    mov      dword ptr [rsp + 32], edx
    mov      dword ptr [rsp + 40], ecx
    mov      qword ptr [rsp + 48], r9
    lea      rcx, [s_button]
    mov      rdx, r10
    mov      r9, rax
    call     create_control
    nop
    add      rsp, 56
    ret
ui_button ENDP

; ui_edit(HWND parent, int id, bool password, const wchar_t *placeholder) -> HWND
ui_edit PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 64
    .endprolog
    mov      rsi, r9
    mov      r9, rcx
    movzx    ebx, r8b
    mov      r8d, ebx
    shl      r8d, 5
    or       r8d, 65664
    mov      dword ptr [rsp + 32], edx
    mov      qword ptr [rsp + 48], 805306369
    mov      dword ptr [rsp + 40], 0
    lea      rcx, [s_edit]
    lea      rdx, [s_empty]
    call     create_control
    mov      rdi, rax
    test     bl, bl
    mov      eax, 1024
    mov      r8d, 2083
    cmovne   r8, rax
    mov      rcx, rdi
    mov      edx, 197
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    test     rsi, rsi
    je       L_return
    mov      r8d, 1
    mov      rcx, rdi
    mov      edx, 5377
    mov      r9, rsi
    call     qword ptr [__imp_SendMessageW]
L_return:
    mov      rax, rdi
    add      rsp, 64
    pop      rbx
    pop      rdi
    pop      rsi
    ret
ui_edit ENDP

; ui_combo(HWND parent, int id) -> HWND
ui_combo PROC FRAME
    ; The rows are drawn by ui_on_draw_item. Windows would paint the selected row of a dark list in the system
    ; highlight colours, which on some versions is white text on white.
    push_nv  rsi
    frame_space 64
    .endprolog
    mov      r9, rcx
    mov      dword ptr [rsp + 32], edx
    mov      qword ptr [rsp + 48], 40000001h
    mov      dword ptr [rsp + 40], 0
    lea      rcx, [s_combobox]
    lea      rdx, [s_empty]
    mov      r8d, 2163219
    call     create_control
    mov      rsi, rax
    mov      rcx, rax
    call     theme_combo
    mov      rax, rsi
    add      rsp, 64
    pop      rsi
    ret
ui_combo ENDP

; theme_combo(HWND combo)
theme_combo PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 104
    .endprolog
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 96], rax
    xorps    xmm0, xmm0
    movaps   xmmword ptr [rsp + 32], xmm0
    movaps   xmmword ptr [rsp + 80], xmm0
    movaps   xmmword ptr [rsp + 64], xmm0
    movaps   xmmword ptr [rsp + 48], xmm0
    mov      dword ptr [rsp + 32], 64
    mov      rax, qword ptr [allow_dark_mode_for_window]
    test     rax, rax
    je       L_test_getcomboboxinfo_combo_in
    movzx    edx, byte ptr [theme]
    mov      rcx, rsi
    call     rax
    cmp      qword ptr [allow_dark_mode_for_window], 0
    setne    al
    jmp      L_do_SetWindowTheme
L_test_getcomboboxinfo_combo_in:
    xor      eax, eax
L_do_SetWindowTheme:
    lea      rcx, [s_darkmode_cfd]
    lea      rdx, [s_cfd]
    test     byte ptr [theme], al
    cmovne   rdx, rcx
    mov      rcx, rsi
    xor      r8d, r8d
    call     qword ptr [__imp_SetWindowTheme]
    lea      rdi, [rsp + 32]
    mov      rcx, rsi
    mov      rdx, rdi
    call     qword ptr [__imp_GetComboBoxInfo]
    test     eax, eax
    setne    al
    mov      rcx, qword ptr [rdi + 56]
    test     rcx, rcx
    setne    dl
    and      dl, al
    cmp      dl, 1
    jne      L_do_MulDiv
    call     ui_theme_scrollbars
L_do_MulDiv:
    mov      edx, dword ptr [dpi]
    mov      r9d, 24
    cmp      edx, 96
    je       L_do_SendMessageW
    mov      ecx, 24
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    movsxd   r9, eax
L_do_SendMessageW:
    mov      rcx, rsi
    mov      edx, 339
    mov      r8, -1
    call     qword ptr [__imp_SendMessageW]
    mov      edx, dword ptr [dpi]
    mov      r9d, 26
    cmp      edx, 96
    je       L_do_SendMessageW_2
    mov      ecx, 26
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    movsxd   r9, eax
L_do_SendMessageW_2:
    mov      rcx, rsi
    mov      edx, 339
    xor      r8d, r8d
    call     qword ptr [__imp_SendMessageW]
    mov      rax, qword ptr [rsp + 96]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 104
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 96]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
theme_combo ENDP

; ui_spinner(HWND parent, Surface surface) -> HWND
ui_spinner PROC FRAME
    push_nv  rsi
    frame_space 64
    .endprolog
    mov      r9, rcx
    or       edx, 50000000h
    movsxd   rax, edx
    xor      ecx, ecx
    mov      dword ptr [rsp + 40], ecx
    mov      dword ptr [rsp + 32], ecx
    mov      qword ptr [rsp + 48], rax
    lea      rcx, [s_mcuspinner]
    lea      rdx, [s_empty]
    xor      r8d, r8d
    call     create_control
    mov      rsi, rax
    mov      rcx, rax
    xor      edx, edx
    call     qword ptr [__imp_ShowWindow]
    mov      rax, rsi
    add      rsp, 64
    pop      rsi
    ret
ui_spinner ENDP

; ui_spinner_set(HWND spinner, bool active)
ui_spinner_set PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      ebx, edx
    mov      rsi, rcx
    mov      edx, 8
    call     qword ptr [__imp_GetWindowLongPtrW]
    test     rax, rax
    sete     al
    xor      al, bl
    je       L_do_SetWindowLongPtrW
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_do_SetWindowLongPtrW:
    movzx    r8d, bl
    mov      edi, 8
    mov      rcx, rsi
    mov      edx, 8
    call     qword ptr [__imp_SetWindowLongPtrW]
    mov      edx, 1
    mov      rcx, rsi
    test     bl, bl
    je       L_do_KillTimer
    mov      r8d, 30
    xor      r9d, r9d
    call     qword ptr [__imp_SetTimer]
    jmp      L_return
L_do_KillTimer:
    call     qword ptr [__imp_KillTimer]
    xor      edi, edi
L_return:
    mov      rcx, rsi
    mov      edx, edi
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_ShowWindow]
ui_spinner_set ENDP

; ui_set_surface(HWND control, Surface surface)
ui_set_surface PROC FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    mov      edi, edx
    mov      rsi, rcx
    mov      edx, -21
    call     qword ptr [__imp_GetWindowLongPtrW]
    movzx    ecx, al
    cmp      ecx, edi
    jne      L_do_SetWindowLongPtrW
    add      rsp, 40
    pop      rdi
    pop      rsi
    ret
L_do_SetWindowLongPtrW:
    and      rax, -256
    movsxd   r8, edi
    or       r8, rax
    mov      rcx, rsi
    mov      edx, -21
    call     qword ptr [__imp_SetWindowLongPtrW]
    mov      rcx, rsi
    xor      edx, edx
    mov      r8d, 1
    add      rsp, 40
    pop      rdi
    pop      rsi
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_InvalidateRect]
ui_set_surface ENDP

; ui_set_selected(HWND tab, bool selected)
ui_set_selected PROC FRAME
    push_nv  rsi
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      ebx, edx
    mov      rsi, rcx
    mov      edx, -21
    call     qword ptr [__imp_GetWindowLongPtrW]
    and      rax, -134217729
    movzx    r8d, bl
    shl      r8d, 27
    or       r8, rax
    mov      rcx, rsi
    mov      edx, -21
    call     qword ptr [__imp_SetWindowLongPtrW]
    mov      rcx, rsi
    xor      edx, edx
    mov      r8d, 1
    add      rsp, 40
    pop      rbx
    pop      rsi
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_InvalidateRect]
ui_set_selected ENDP

; ui_set_text(HWND control, const wchar_t *text) -> bool
ui_set_text PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 1064
    .endprolog
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 1056], rax
    call     qword ptr [__imp_GetWindowTextLengthW]
    mov      ebp, eax
    cmp      eax, 512
    jge      L_do_xmalloc
    lea      rbx, [rsp + 32]
    jmp      L_do_GetWindowTextW
L_do_xmalloc:
    mov      eax, ebp
    lea      rcx, [2*rax + 4]
    call     xmalloc
    mov      rbx, rax
L_do_GetWindowTextW:
    inc      ebp
    mov      rcx, rdi
    mov      rdx, rbx
    mov      r8d, ebp
    call     qword ptr [__imp_GetWindowTextW]
    mov      rcx, rbx
    mov      rdx, rsi
    call     wide_compare
    mov      ebp, eax
    test     eax, eax
    je       L_do_xfree
    mov      rcx, rdi
    call     clear_measurement
    mov      rcx, rdi
    mov      rdx, rsi
    call     qword ptr [__imp_SetWindowTextW]
L_do_xfree:
    lea      rax, [rsp + 32]
    cmp      rbx, rax
    je       L_branch
    mov      rcx, rbx
    call     xfree
L_branch:
    test     ebp, ebp
    setne    al
    mov      rcx, qword ptr [rsp + 1056]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 1064
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 1056]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
ui_set_text ENDP

; ui_add_tooltip(HWND control, const wchar_t *text)
ui_add_tooltip PROC FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 184
    .endprolog
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 176], rax
    cmp      qword ptr [tooltips], 0
    jne      L_do_GetParent
    xor      r14d, r14d
    xor      ecx, ecx
    call     qword ptr [__imp_GetModuleHandleW]
    mov      rbx, rax
    mov      rcx, rdi
    mov      edx, 2
    call     qword ptr [__imp_GetAncestor]
    mov      qword ptr [rsp + 88], r14
    mov      qword ptr [rsp + 80], rbx
    mov      qword ptr [rsp + 72], r14
    mov      qword ptr [rsp + 64], rax
    mov      eax, -2147483648
    mov      dword ptr [rsp + 56], eax
    mov      dword ptr [rsp + 48], eax
    mov      dword ptr [rsp + 40], eax
    mov      dword ptr [rsp + 32], eax
    lea      rdx, [s_tooltips_class32]
    mov      ecx, 8
    xor      r8d, r8d
    mov      r9d, -2147483645
    call     qword ptr [__imp_CreateWindowExW]
    mov      qword ptr [tooltips], rax
    cmp      qword ptr [allow_dark_mode_for_window], 0
    lea      rdx, [s_darkmode_explorer]
    lea      rcx, [s_explorer]
    cmove    rdx, rcx
    cmp      byte ptr [theme], 0
    cmove    rdx, rcx
    mov      rcx, rax
    xor      r8d, r8d
    call     qword ptr [__imp_SetWindowTheme]
    mov      edx, dword ptr [dpi]
    mov      r9d, 340
    cmp      edx, 96
    je       L_next
    mov      ecx, 340
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    movsxd   r9, eax
L_next:
    mov      rcx, qword ptr [tooltips]
    mov      rbx, qword ptr [__imp_SendMessageW]
    mov      edx, 1048
    xor      r8d, r8d
    call     rbx
    mov      rcx, qword ptr [tooltips]
    mov      r8d, 2
    mov      r9d, 20000
    mov      edx, 1027
    call     rbx
L_do_GetParent:
    xorps    xmm0, xmm0
    lea      rbx, [rsp + 104]
    movups   xmmword ptr [rbx + 56], xmm0
    movups   xmmword ptr [rbx + 40], xmm0
    movups   xmmword ptr [rbx + 24], xmm0
    mov      rax, 1100000048h
    mov      qword ptr [rbx], rax
    mov      rcx, rdi
    call     qword ptr [__imp_GetParent]
    mov      qword ptr [rbx + 8], rax
    mov      qword ptr [rbx + 16], rdi
    mov      qword ptr [rbx + 48], rsi
    mov      rcx, qword ptr [tooltips]
    mov      edx, 1074
    xor      r8d, r8d
    mov      r9, rbx
    call     qword ptr [__imp_SendMessageW]
    mov      rax, qword ptr [rsp + 176]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 184
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 176]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
ui_add_tooltip ENDP

; ui_refresh_controls(HWND root)
ui_refresh_controls PROC FRAME
    push_nv  rsi
    frame_space 32
    .endprolog
    mov      rsi, rcx
    ; Both font scaling and theme changes refresh all controls here.
    call     clear_switch_images
    mov      rcx, rsi
    lea      rdx, [refresh_control]
    xor      r8d, r8d
    call     qword ptr [__imp_EnumChildWindows]
    mov      rcx, qword ptr [tooltips]
    test     rcx, rcx
    je       L_return
    cmp      qword ptr [allow_dark_mode_for_window], 0
    lea      rdx, [s_darkmode_explorer]
    lea      rax, [s_explorer]
    cmove    rdx, rax
    cmp      byte ptr [theme], 0
    cmove    rdx, rax
    xor      r8d, r8d
    call     qword ptr [__imp_SetWindowTheme]
L_return:
    mov      rcx, rsi
    xor      edx, edx
    xor      r8d, r8d
    mov      r9d, 1157
    add      rsp, 32
    pop      rsi
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_RedrawWindow]
ui_refresh_controls ENDP

; refresh_control(HWND control, LPARAM unused) -> BOOL CALLBACK
refresh_control PROC PRIVATE FRAME
    push_nv  rsi
    frame_space 32
    .endprolog
    mov      rsi, rcx
    call     clear_measurement
    mov      rcx, rsi
    mov      edx, -21
    call     qword ptr [__imp_GetWindowLongPtrW]
    mov      ecx, eax
    shr      ecx, 28
    lea      edx, [rcx - 1]
    cmp      edx, 3
    jae      L_do_SendMessageW
    shr      eax, 13
    and      eax, 2040
    lea      rcx, [fonts]
    mov      r8, qword ptr [rax + rcx]
    mov      rcx, rsi
    mov      edx, 48
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    jmp      L_return
L_do_SendMessageW:
    cmp      ecx, 4
    jne      L_return
    mov      r8, qword ptr [fonts]
    mov      rcx, rsi
    mov      edx, 48
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    mov      rcx, rsi
    call     theme_combo
L_return:
    mov      eax, 1
    add      rsp, 32
    pop      rsi
    ret
refresh_control ENDP

; Each app-owned label or button keeps its last measurement in the high
; 32 bits of GWLP_USERDATA. Bits 0..31 still hold the drawing and font tags.
; No heap allocations or window references outlive the control.
; Bits 32..47 = height, 48..62 = width, 63 = single line (natural width).
; For wrapped text, width is the constraint used to measure the label.
GWLP_DATA EQU -21
TAG_LABEL EQU 1
TAG_BUTTON EQU 2

; Called before changing a caption or refreshing a font, including DPI changes.
clear_measurement PROC PRIVATE FRAME
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rbx, rcx
    mov      edx, GWLP_DATA
    call     qword ptr [__imp_GetWindowLongPtrW]
    mov      r8d, eax
    shr      rax, 32
    jz       done
    mov      edx, r8d
    shr      edx, 28
    sub      edx, TAG_LABEL
    cmp      edx, TAG_BUTTON-TAG_LABEL
    ja       done
    mov      rcx, rbx
    mov      edx, GWLP_DATA
    call     qword ptr [__imp_SetWindowLongPtrW]
done:
    add      rsp, 32
    pop      rbx
    ret
clear_measurement ENDP

; A width of zero selects single-line SIZE. Wrapped widths are at least one.
ui_text_size PROC
    xor      edx, edx
    jmp      measured_size
ui_text_size ENDP

ui_text_height PROC
    mov      eax, 1
    cmp      edx, eax
    cmovl    edx, eax
    jmp      measured_size
ui_text_height ENDP

measured_size PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    push_nv  rbp
    frame_space 40
    .endprolog
    mov      rbx, rcx
    mov      esi, edx
    mov      edx, GWLP_DATA
    call     qword ptr [__imp_GetWindowLongPtrW]
    mov      edi, eax
    shr      rax, 32
    test     esi, esi
    jz       single_line
    cmp      esi, 7fffh
    ja       measure_wrapped
    mov      edx, eax
    shr      edx, 16
    cmp      edx, esi
    jne      measure_wrapped
    movzx    eax, ax
    jmp      done
single_line:
    test     eax, eax
    jns      measure_single
    movzx    edx, ax
    shl      rdx, 32
    shr      eax, 16
    and      eax, 7fffh
    or       rax, rdx
    jmp      done
measure_wrapped:
    mov      rcx, rbx
    mov      edx, esi
    call     measure_text_height
    mov      ebp, eax
    mov      edx, eax
    mov      r8d, esi
    jmp      pack
measure_single:
    mov      rcx, rbx
    call     measure_text_size
    mov      rbp, rax
    mov      r8d, eax
    mov      rdx, rax
    shr      rdx, 32
pack:
    ; Never truncate large measurements or store a failed GDI measurement.
    cmp      r8d, 7fffh
    ja       uncached
    lea      eax, [rdx-1]
    cmp      eax, 0fffeh
    ja       uncached
    mov      eax, edi
    shr      eax, 28
    sub      eax, TAG_LABEL
    cmp      eax, TAG_BUTTON-TAG_LABEL
    ja       uncached
    test     esi, esi
    jnz      store_size
    or       r8d, 8000h
store_size:
    shl      r8d, 16
    or       r8d, edx
    shl      r8, 32
    or       r8, rdi
    mov      edx, GWLP_DATA
    mov      rcx, rbx
    call     qword ptr [__imp_SetWindowLongPtrW]
uncached:
    mov      rax, rbp
done:
    add      rsp, 40
    pop      rbp
    pop      rbx
    pop      rdi
    pop      rsi
    ret
measured_size ENDP


; GDI fallback on a new caption, font or width.
measure_text_height PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 1104
    .endprolog
    mov      ebp, edx
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 1096], rax
    lea      rdi, [rsp + 72]
    lea      r14, [rsp + 68]
    mov      rdx, rdi
    mov      r8, r14
    call     control_text
    mov      rbx, rax
    mov      qword ptr [rsp + 52], 0
    cmp      ebp, 2
    mov      eax, 1
    cmovge   eax, ebp
    mov      dword ptr [rsp + 60], eax
    mov      dword ptr [rsp + 64], 0
    mov      ebp, dword ptr [r14]
    test     ebp, ebp
    je       L_do_xfree
    mov      rcx, rsi
    call     qword ptr [__imp_GetDC]
    mov      r14, rax
    mov      rcx, rsi
    mov      edx, 49
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    mov      r12, qword ptr [__imp_SelectObject]
    mov      rcx, r14
    mov      rdx, rax
    call     r12
    mov      r15, rax
    mov      dword ptr [rsp + 32], 11280
    lea      r9, [rsp + 52]
    mov      rcx, r14
    mov      rdx, rbx
    mov      r8d, ebp
    call     qword ptr [__imp_DrawTextW]
    mov      rcx, r14
    mov      rdx, r15
    call     r12
    mov      rcx, rsi
    mov      rdx, r14
    call     qword ptr [__imp_ReleaseDC]
L_do_xfree:
    cmp      rbx, rdi
    je       L_return_rect_bottom
    mov      rcx, rbx
    call     xfree
L_return_rect_bottom:
    mov      eax, dword ptr [rsp + 64]
    mov      rcx, qword ptr [rsp + 1096]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 1104
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 1096]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
measure_text_height ENDP

; control_text(HWND control, wchar_t *stack, size_t stack_cap, int *length) -> wchar_t *
control_text PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rsi, r8
    mov      rbx, rdx
    mov      rdi, rcx
    call     qword ptr [__imp_GetWindowTextLengthW]
    mov      dword ptr [rsi], eax
    cmp      eax, 512
    jl       L_do_GetWindowTextW
    mov      eax, eax
    lea      rcx, [2*rax + 4]
    call     xmalloc
    mov      rbx, rax
    mov      eax, dword ptr [rsi]
L_do_GetWindowTextW:
    inc      eax
    mov      rcx, rdi
    mov      rdx, rbx
    mov      r8d, eax
    call     qword ptr [__imp_GetWindowTextW]
    mov      dword ptr [rsi], eax
    mov      rax, rbx
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    ret
control_text ENDP

; ui_text_size(HWND control) -> SIZE
measure_text_size PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 1112
    .endprolog
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 1104], rax
    lea      rdi, [rsp + 80]
    lea      r14, [rsp + 76]
    mov      rdx, rdi
    mov      r8, r14
    call     control_text
    mov      rbx, rax
    xorps    xmm0, xmm0
    lea      r12, [rsp + 48]
    movaps   xmmword ptr [r12], xmm0
    mov      rcx, rsi
    call     qword ptr [__imp_GetDC]
    mov      r15, rax
    mov      rcx, rsi
    mov      edx, 49
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    mov      rbp, qword ptr [__imp_SelectObject]
    mov      rcx, r15
    mov      rdx, rax
    call     rbp
    mov      r13, rax
    mov      r14d, dword ptr [r14]
    cmp      r14d, 1
    mov      r8d, r14d
    adc      r8d, 0
    test     r14d, r14d
    lea      rdx, [s_space]
    cmovne   rdx, rbx
    mov      dword ptr [rsp + 32], 3104
    mov      rcx, r15
    mov      r9, r12
    call     qword ptr [__imp_DrawTextW]
    mov      rcx, r15
    mov      rdx, r13
    call     rbp
    mov      rcx, rsi
    mov      rdx, r15
    call     qword ptr [__imp_ReleaseDC]
    cmp      rbx, rdi
    je       L_branch
    mov      rcx, rbx
    call     xfree
L_branch:
    test     r14d, r14d
    cmovne   r14d, dword ptr [rsp + 56]
    mov      eax, dword ptr [rsp + 60]
    mov      rcx, qword ptr [rsp + 1104]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    shl      rax, 32
    or       r14, rax
    mov      rax, r14
    add      rsp, 1112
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
    mov      rcx, qword ptr [rsp + 1104]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
measure_text_size ENDP

; ui_round_rect(HDC dc, const RECT *rect, int radius, COLORREF fill, COLORREF stroke, bool has_stroke)
ui_round_rect PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 72
    .endprolog
    mov      ebx, r9d
    mov      ebp, r8d
    mov      rdi, rdx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 64], rax
    call     begin_shapes
    test     rax, rax
    je       L_branch
    mov      rsi, rax
    mov      r15b, byte ptr [rsp + 168]
    test     r15b, r15b
    jne      L_next
    xorps    xmm3, xmm3
    jmp      L_next_2
L_next:
    movss    xmm3, dword ptr [f_0_5]
L_next_2:
    cvtsi2ss xmm4, ebp
    movq     xmm0, qword ptr [rdi + 8]
    movq     xmm5, qword ptr [rdi]
    psubd    xmm0, xmm5
    cvtdq2ps xmm2, xmm0
    movaps   xmm0, xmm3
    addss    xmm0, xmm3
    shufps   xmm0, xmm0, 0
    subps    xmm2, xmm0
    pshufd   xmm0, xmm5, 85
    cvtdq2ps xmm1, xmm0
    addss    xmm1, xmm3
    cvtdq2ps xmm0, xmm5
    addss    xmm0, xmm3
    movaps   xmm3, xmm2
    shufps   xmm3, xmm2, 85
    movss    dword ptr [rsp + 32], xmm4
    call     round_path
    mov      rdi, rax
    lea      r14, [rsp + 56]
    mov      qword ptr [r14], 0
    mov      eax, ebx
    shl      eax, 16
    mov      edx, ebx
    and      edx, 65280
    or       edx, eax
    shr      ebx, 16
    movzx    ecx, bl
    or       ecx, edx
    or       ecx, -16777216
    mov      rdx, r14
    call     GdipCreateSolidFill
    mov      rdx, qword ptr [r14]
    mov      rcx, rsi
    mov      r8, rdi
    call     GdipFillPath
    mov      rcx, qword ptr [r14]
    call     GdipDeleteBrush
    test     r15b, r15b
    je       L_do_GdipDeletePath
    mov      eax, dword ptr [rsp + 160]
    lea      rbx, [rsp + 48]
    mov      qword ptr [rbx], 0
    mov      ecx, eax
    shl      ecx, 16
    mov      edx, eax
    and      edx, 65280
    or       edx, ecx
    shr      eax, 16
    movzx    ecx, al
    or       ecx, edx
    or       ecx, -16777216
    movss    xmm1, dword ptr [f_1]
    mov      r8d, 2
    mov      r9, rbx
    call     GdipCreatePen1
    mov      rdx, qword ptr [rbx]
    mov      rcx, rsi
    mov      r8, rdi
    call     GdipDrawPath
    mov      rcx, qword ptr [rbx]
    call     GdipDeletePen
L_do_GdipDeletePath:
    mov      rcx, rdi
    call     GdipDeletePath
    mov      rcx, rsi
    call     GdipDeleteGraphics
L_branch:
    mov      rax, qword ptr [rsp + 64]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 72
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 64]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
ui_round_rect ENDP

; begin_shapes(HDC dc) -> GpGraphics *
begin_shapes PROC PRIVATE FRAME
    frame_space 56
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 48], rax
    lea      rdx, [rsp + 40]
    mov      qword ptr [rdx], 0
    call     GdipCreateFromHDC
    test     eax, eax
    je       L_do_GdipSetSmoothingMode
    xor      eax, eax
    jmp      L_branch
L_do_GdipSetSmoothingMode:
    mov      rcx, qword ptr [rsp + 40]
    mov      edx, 4
    call     GdipSetSmoothingMode
    mov      rcx, qword ptr [rsp + 40]
    mov      edx, 4
    call     GdipSetPixelOffsetMode
    mov      rax, qword ptr [rsp + 40]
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
begin_shapes ENDP

; round_path(float x, float y, float width, float height, float radius) -> GpPath *
round_path PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 168
    movaps   xmmword ptr [rsp + 144], xmm10
    .savexmm128 xmm10, 144
    movaps   xmmword ptr [rsp + 128], xmm9
    .savexmm128 xmm9, 128
    movaps   xmmword ptr [rsp + 112], xmm8
    .savexmm128 xmm8, 112
    movaps   xmmword ptr [rsp + 96], xmm7
    .savexmm128 xmm7, 96
    movaps   xmmword ptr [rsp + 80], xmm6
    .savexmm128 xmm6, 80
    .endprolog
    movaps   xmm10, xmm3
    movaps   xmm8, xmm2
    movaps   xmm6, xmm1
    movaps   xmm7, xmm0
    movss    xmm0, dword ptr [rsp + 224]
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 72], rax
    lea      rsi, [rsp + 64]
    mov      qword ptr [rsi], 0
    addss    xmm0, xmm0
    movaps   xmm1, xmm2
    minss    xmm1, xmm0
    movaps   xmm0, xmm3
    minss    xmm0, xmm1
    movss    xmm9, dword ptr [f_1]
    maxss    xmm9, xmm0
    xor      ecx, ecx
    mov      rdx, rsi
    call     GdipCreatePath
    mov      rcx, qword ptr [rsi]
    mov      edi, 42B40000h
    mov      dword ptr [rsp + 48], edi
    movss    dword ptr [rsp + 32], xmm9
    mov      dword ptr [rsp + 40], 43340000h
    movaps   xmm1, xmm7
    movaps   xmm2, xmm6
    movaps   xmm3, xmm9
    call     GdipAddPathArc
    addss    xmm8, xmm7
    subss    xmm8, xmm9
    mov      rcx, qword ptr [rsi]
    mov      dword ptr [rsp + 48], edi
    movss    dword ptr [rsp + 32], xmm9
    mov      dword ptr [rsp + 40], 43870000h
    movaps   xmm1, xmm8
    movaps   xmm2, xmm6
    movaps   xmm3, xmm9
    call     GdipAddPathArc
    addss    xmm6, xmm10
    subss    xmm6, xmm9
    mov      rcx, qword ptr [rsi]
    mov      dword ptr [rsp + 48], edi
    movss    dword ptr [rsp + 32], xmm9
    mov      dword ptr [rsp + 40], 0
    movaps   xmm1, xmm8
    movaps   xmm2, xmm6
    movaps   xmm3, xmm9
    call     GdipAddPathArc
    mov      rcx, qword ptr [rsi]
    mov      dword ptr [rsp + 48], edi
    mov      dword ptr [rsp + 40], edi
    movss    dword ptr [rsp + 32], xmm9
    movaps   xmm1, xmm7
    movaps   xmm2, xmm6
    movaps   xmm3, xmm9
    call     GdipAddPathArc
    mov      rcx, qword ptr [rsi]
    call     GdipClosePathFigure
    mov      rax, qword ptr [rsi]
    mov      rcx, qword ptr [rsp + 72]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    movaps   xmm6, xmmword ptr [rsp + 80]
    movaps   xmm7, xmmword ptr [rsp + 96]
    movaps   xmm8, xmmword ptr [rsp + 112]
    movaps   xmm9, xmmword ptr [rsp + 128]
    movaps   xmm10, xmmword ptr [rsp + 144]
    add      rsp, 168
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 72]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
round_path ENDP

; ui_circle(HDC dc, int x, int y, int diameter, COLORREF color)
ui_circle PROC FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 64
    .endprolog
    mov      ebp, r9d
    mov      ebx, r8d
    mov      edi, edx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 56], rax
    call     begin_shapes
    mov      qword ptr [rsp + 48], 0
    test     rax, rax
    je       L_branch
    mov      rsi, rax
    mov      eax, dword ptr [rsp + 144]
    mov      ecx, eax
    shl      ecx, 16
    mov      edx, eax
    and      edx, 65280
    or       edx, ecx
    shr      eax, 16
    movzx    ecx, al
    or       ecx, edx
    or       ecx, -16777216
    lea      r14, [rsp + 48]
    mov      rdx, r14
    call     GdipCreateSolidFill
    cvtsi2ss xmm0, ebp
    cvtsi2ss xmm3, ebx
    cvtsi2ss xmm2, edi
    mov      rdx, qword ptr [r14]
    movss    dword ptr [rsp + 40], xmm0
    movss    dword ptr [rsp + 32], xmm0
    mov      rcx, rsi
    call     GdipFillEllipse
    mov      rcx, qword ptr [r14]
    call     GdipDeleteBrush
    mov      rcx, rsi
    call     GdipDeleteGraphics
L_branch:
    mov      rax, qword ptr [rsp + 56]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 64
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 56]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
ui_circle ENDP

; ui_severity_icon(HDC dc, int x, int y, int size, Severity severity)
ui_severity_icon PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 128
    movaps   xmmword ptr [rsp + 112], xmm8
    .savexmm128 xmm8, 112
    movaps   xmmword ptr [rsp + 96], xmm7
    .savexmm128 xmm7, 96
    movaps   xmmword ptr [rsp + 80], xmm6
    .savexmm128 xmm6, 80
    .endprolog
    mov      ebp, r9d
    mov      ebx, r8d
    mov      edi, edx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 72], rax
    call     begin_shapes
    test     rax, rax
    je       L_branch
    mov      rsi, rax
    mov      r15d, dword ptr [rsp + 224]
    lea      r14, [rsp + 64]
    mov      qword ptr [r14], 0
    movsxd   r12, r15d
    lea      rax, [theme]
    mov      eax, dword ptr [rax + 4*r12 + 28]
    mov      ecx, eax
    shl      ecx, 16
    mov      edx, eax
    and      edx, 65280
    or       edx, ecx
    shr      eax, 16
    movzx    ecx, al
    or       ecx, edx
    or       ecx, -16777216
    mov      rdx, r14
    call     GdipCreateSolidFill
    xorps    xmm8, xmm8
    cvtsi2ss xmm8, ebp
    xorps    xmm6, xmm6
    cvtsi2ss xmm6, ebx
    xorps    xmm7, xmm7
    cvtsi2ss xmm7, edi
    mov      rdx, qword ptr [r14]
    movss    dword ptr [rsp + 40], xmm8
    movss    dword ptr [rsp + 32], xmm8
    mov      rcx, rsi
    movaps   xmm2, xmm7
    movaps   xmm3, xmm6
    call     GdipFillEllipse
    mov      rcx, qword ptr [r14]
    call     GdipDeleteBrush
    movss    xmm1, dword ptr [f_0_11]
    xor      eax, eax
    cmp      byte ptr [theme], 0
    mulss    xmm1, xmm8
    mov      ecx, 16777215
    cmovne   ecx, eax
    call     round_pen
    mov      rdi, rax
    cmp      r12d, 2
    je       L_case_notice_warning
    cmp      r15d, 1
    je       L_case_notice_success
    mov      ebx, 2
    test     r15d, r15d
    jne      L_default
    mov      dword ptr [rsp + 48], ebx
    lea      rax, [ui_severity_icon_info_line]
    mov      qword ptr [rsp + 40], rax
    movss    dword ptr [rsp + 32], xmm8
    mov      rcx, rsi
    mov      rdx, rdi
    movaps   xmm2, xmm7
    movaps   xmm3, xmm6
    call     draw_lines
    mov      dword ptr [rsp + 48], ebx
    lea      rax, [ui_severity_icon_info_dot]
    jmp      L_next
L_case_notice_success:
    lea      rax, [ui_severity_icon_check]
    mov      qword ptr [rsp + 40], rax
    movss    dword ptr [rsp + 32], xmm8
    mov      dword ptr [rsp + 48], 3
    jmp      L_do_draw_lines
L_case_notice_warning:
    mov      ebx, 2
    mov      dword ptr [rsp + 48], ebx
    lea      rax, [ui_severity_icon_warning_line]
    mov      qword ptr [rsp + 40], rax
    movss    dword ptr [rsp + 32], xmm8
    mov      rcx, rsi
    mov      rdx, rdi
    movaps   xmm2, xmm7
    movaps   xmm3, xmm6
    call     draw_lines
    mov      dword ptr [rsp + 48], ebx
    lea      rax, [ui_severity_icon_warning_dot]
    jmp      L_next
L_default:
    mov      dword ptr [rsp + 48], ebx
    lea      rax, [ui_severity_icon_cross_a]
    mov      qword ptr [rsp + 40], rax
    movss    dword ptr [rsp + 32], xmm8
    mov      rcx, rsi
    mov      rdx, rdi
    movaps   xmm2, xmm7
    movaps   xmm3, xmm6
    call     draw_lines
    mov      dword ptr [rsp + 48], ebx
    lea      rax, [ui_severity_icon_cross_b]
L_next:
    mov      qword ptr [rsp + 40], rax
    movss    dword ptr [rsp + 32], xmm8
L_do_draw_lines:
    mov      rcx, rsi
    mov      rdx, rdi
    movaps   xmm2, xmm7
    movaps   xmm3, xmm6
    call     draw_lines
    mov      rcx, rdi
    call     GdipDeletePen
    mov      rcx, rsi
    call     GdipDeleteGraphics
L_branch:
    mov      rax, qword ptr [rsp + 72]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    movaps   xmm6, xmmword ptr [rsp + 80]
    movaps   xmm7, xmmword ptr [rsp + 96]
    movaps   xmm8, xmmword ptr [rsp + 112]
    add      rsp, 128
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 72]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
ui_severity_icon ENDP

; round_pen(COLORREF color, float width) -> GpPen *
round_pen PROC PRIVATE FRAME
    push_nv  rsi
    frame_space 48
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 40], rax
    lea      rsi, [rsp + 32]
    mov      qword ptr [rsi], 0
    mov      eax, ecx
    shl      eax, 16
    mov      edx, ecx
    and      edx, 65280
    or       edx, eax
    shr      ecx, 16
    movzx    ecx, cl
    or       ecx, edx
    or       ecx, -16777216
    mov      r8d, 2
    mov      r9, rsi
    call     GdipCreatePen1
    mov      rcx, qword ptr [rsi]
    mov      edx, 2
    call     GdipSetPenStartCap
    mov      rcx, qword ptr [rsi]
    mov      edx, 2
    call     GdipSetPenEndCap
    mov      rcx, qword ptr [rsi]
    mov      edx, 2
    call     GdipSetPenLineJoin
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
round_pen ENDP

; draw_lines(GpGraphics *graphics, GpPen *pen, float x, float y, float scale, const float *points, int count)
draw_lines PROC PRIVATE FRAME
    frame_space 104
    .endprolog
    mov      r9d, dword ptr [rsp + 160]
    mov      rax, qword ptr [rsp + 152]
    mov      r8, qword ptr [stack_cookie]
    xor      r8, rsp
    mov      qword ptr [rsp + 96], r8
    movaps   xmm0, xmmword ptr [rsp + 144]
    shufps   xmm0, xmm0, 0
    unpcklps xmm2, xmm3
    xor      r8d, r8d
L_do_GdipDrawLines:
    movsd    xmm1, qword ptr [rax + 8*r8]
    mulps    xmm1, xmm0
    addps    xmm1, xmm2
    movlps   qword ptr [rsp + 8*r8 + 32], xmm1
    inc      r8
    cmp      r9, r8
    jne      L_do_GdipDrawLines
    lea      r8, [rsp + 32]
    call     GdipDrawLines
    mov      rax, qword ptr [rsp + 96]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 104
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 96]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
draw_lines ENDP

; ui_logo(HDC dc, int x, int y, int size)
ui_logo PROC FRAME
    ; The app logo, drawn as shapes on a 100x100 grid (same design as Assets\Logo.svg).
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 208
    movaps   xmmword ptr [rsp + 192], xmm12
    .savexmm128 xmm12, 192
    movaps   xmmword ptr [rsp + 176], xmm11
    .savexmm128 xmm11, 176
    movaps   xmmword ptr [rsp + 160], xmm10
    .savexmm128 xmm10, 160
    movaps   xmmword ptr [rsp + 144], xmm9
    .savexmm128 xmm9, 144
    movaps   xmmword ptr [rsp + 128], xmm8
    .savexmm128 xmm8, 128
    movaps   xmmword ptr [rsp + 112], xmm7
    .savexmm128 xmm7, 112
    movaps   xmmword ptr [rsp + 96], xmm6
    .savexmm128 xmm6, 96
    .endprolog
    mov      edi, r9d
    mov      ebp, r8d
    mov      ebx, edx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 88], rax
    call     begin_shapes
    test     rax, rax
    je       L_branch
    mov      rsi, rax
    movd     xmm0, ebp
    movd     xmm1, ebx
    punpckldq xmm1, xmm0
    cvtdq2ps xmm6, xmm1
    movaps   xmm8, xmm6
    movlhps  xmm8, xmm6
    movaps   xmm7, xmm6
    cvtsi2ss xmm2, edi
    shufps   xmm7, xmm6, 85
    movaps   xmm11, xmm2
    divss    xmm11, dword ptr [f_100]
    lea      rdi, [rsp + 56]
    mov      qword ptr [rdi], 0
    movss    xmm0, dword ptr [f_22]
    mulss    xmm0, xmm11
    movss    dword ptr [rsp + 32], xmm0
    movaps   xmm0, xmm6
    movaps   xmm1, xmm7
    movaps   xmm3, xmm2
    call     round_path
    mov      rbx, rax
    mov      ecx, -14800581
    mov      rdx, rdi
    call     GdipCreateSolidFill
    mov      rdx, qword ptr [rdi]
    mov      rcx, rsi
    mov      r8, rbx
    call     GdipFillPath
    mov      rcx, qword ptr [rdi]
    call     GdipDeleteBrush
    mov      rcx, rbx
    call     GdipDeletePath
    movaps   xmm0, xmm11
    shufps   xmm0, xmm11, 0
    movaps   xmm1, xmmword ptr [vec_41f00000]
    mulps    xmm1, xmm0
    addps    xmm1, xmm8
    lea      rbx, [rsp + 64]
    movaps   xmmword ptr [rbx], xmm1
    mulps    xmm0, xmmword ptr [vec_428c0000]
    addps    xmm0, xmm6
    movlps   qword ptr [rbx + 16], xmm0
    mov      ecx, -680437
    mov      rdx, rdi
    call     GdipCreateSolidFill
    mov      rdx, qword ptr [rdi]
    mov      dword ptr [rsp + 32], 0
    mov      rcx, rsi
    mov      r8, rbx
    mov      r9d, 3
    call     GdipFillPolygon
    mov      rcx, qword ptr [rdi]
    call     GdipDeleteBrush
    movss    xmm1, dword ptr [f_8]
    mulss    xmm1, xmm11
    mov      ecx, 761589
    call     round_pen
    mov      r14, rax
    mov      rcx, rsi
    mov      rdx, rax
    mov      r8, rbx
    mov      r9d, 3
    call     GdipDrawPolygon
    mov      rcx, r14
    call     GdipDeletePen
    mov      ecx, -14498466
    mov      rdx, rdi
    call     GdipCreateSolidFill
    movss    xmm12, dword ptr [f_40]
    mulss    xmm12, xmm11
    movss    xmm8, dword ptr [f_54]
    mulss    xmm8, xmm11
    shufps   xmm8, xmm8, 0
    addps    xmm8, xmm6
    mov      rdx, qword ptr [rdi]
    movaps   xmm9, xmm8
    shufps   xmm9, xmm8, 85
    movss    dword ptr [rsp + 40], xmm12
    movss    dword ptr [rsp + 32], xmm12
    mov      rcx, rsi
    movaps   xmm2, xmm8
    movaps   xmm3, xmm9
    call     GdipFillEllipse
    mov      rcx, qword ptr [rdi]
    call     GdipDeleteBrush
    movss    xmm10, dword ptr [f_5]
    mulss    xmm10, xmm11
    mov      ecx, 3877150
    movaps   xmm1, xmm10
    call     round_pen
    mov      rdi, rax
    movss    dword ptr [rsp + 40], xmm12
    movss    dword ptr [rsp + 32], xmm12
    mov      rcx, rsi
    mov      rdx, rax
    movaps   xmm2, xmm8
    movaps   xmm3, xmm9
    call     GdipDrawEllipse
    mov      rcx, rdi
    call     GdipDeletePen
    mov      ecx, 16777215
    movaps   xmm1, xmm10
    call     round_pen
    mov      rdi, rax
    lea      rax, [ui_logo_shaft]
    mov      qword ptr [rsp + 40], rax
    movss    dword ptr [rsp + 32], xmm11
    mov      dword ptr [rsp + 48], 2
    mov      rcx, rsi
    mov      rdx, rdi
    movaps   xmm2, xmm6
    movaps   xmm3, xmm7
    call     draw_lines
    lea      rax, [ui_logo_head]
    mov      qword ptr [rsp + 40], rax
    movss    dword ptr [rsp + 32], xmm11
    mov      dword ptr [rsp + 48], 3
    mov      rcx, rsi
    mov      rdx, rdi
    movaps   xmm2, xmm6
    movaps   xmm3, xmm7
    call     draw_lines
    mov      rcx, rdi
    call     GdipDeletePen
    mov      rcx, rsi
    call     GdipDeleteGraphics
L_branch:
    mov      rax, qword ptr [rsp + 88]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    movaps   xmm6, xmmword ptr [rsp + 96]
    movaps   xmm7, xmmword ptr [rsp + 112]
    movaps   xmm8, xmmword ptr [rsp + 128]
    movaps   xmm9, xmmword ptr [rsp + 144]
    movaps   xmm10, xmmword ptr [rsp + 160]
    movaps   xmm11, xmmword ptr [rsp + 176]
    movaps   xmm12, xmmword ptr [rsp + 192]
    add      rsp, 208
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 88]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
ui_logo ENDP

; ui_on_ctlcolor(UINT message, HDC dc, HWND control) -> LRESULT
ui_on_ctlcolor PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rsi, rdx
    mov      edi, ecx
    mov      rcx, r8
    mov      edx, -21
    call     qword ptr [__imp_GetWindowLongPtrW]
    mov      ecx, eax
    and      ecx, -268435456
    cmp      edi, 312
    sete     dl
    cmp      rcx, 268435456
    sete     r8b
    and      r8b, dl
    mov      edx, dword ptr [theme+48]
    cmp      r8b, 1
    jne      L_do_SetTextColor_2
    movzx    edi, al
    and      eax, 65280
    lea      rbx, [theme]
    cmp      eax, 256
    jne      L_do_SetTextColor
    mov      edx, dword ptr [theme+52]
L_do_SetTextColor:
    mov      rcx, rsi
    call     qword ptr [__imp_SetTextColor]
    mov      edx, dword ptr [rbx + 4*rdi + 4]
    mov      rcx, rsi
    call     qword ptr [__imp_SetBkColor]
    lea      rax, [surface_brushes]
    lea      rax, [rax + 8*rdi]
    jmp      L_return
L_do_SetTextColor_2:
    add      edi, -307
    cmp      edi, 2
    setb     al
    cmp      rcx, 805306368
    sete     bl
    or       bl, al
    mov      rcx, rsi
    call     qword ptr [__imp_SetTextColor]
    cmp      bl, 1
    jne      L_do_SetBkColor
    ; A disabled edit box asks with WM_CTLCOLORSTATIC, and Windows greys its text by itself.
    mov      edx, dword ptr [theme+88]
    mov      rcx, rsi
    call     qword ptr [__imp_SetBkColor]
    lea      rax, [field_brush]
    jmp      L_return
L_do_SetBkColor:
    mov      edx, dword ptr [theme+4]
    mov      rcx, rsi
    call     qword ptr [__imp_SetBkColor]
    lea      rax, [surface_brushes]
L_return:
    mov      rax, qword ptr [rax]
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    ret
ui_on_ctlcolor ENDP

; ui_on_draw_item(const DRAWITEMSTRUCT *item) -> bool
ui_on_draw_item PROC FRAME
    ; Draws one row of a drop-down list, or the chosen item shown in the closed box.
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 360
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 352], rax
    cmp      dword ptr [rcx], 3
    jne      L_test_item_ctltype_odt_combobo
    mov      rsi, rcx
    mov      rcx, qword ptr [rcx + 24]
    mov      edx, -21
    call     qword ptr [__imp_GetWindowLongPtrW]
    and      eax, -268435456
    cmp      eax, 40000000h
    jne      L_test_item_ctltype_odt_combobo
    lea      rcx, [rsp + 96]
    mov      r8d, 256
    xor      edx, edx
    call     fill_bytes
    movups   xmm0, xmmword ptr [rsi + 40]
    movaps   xmmword ptr [rsp + 80], xmm0
    mov      r8d, dword ptr [rsi + 8]
    mov      ebx, dword ptr [rsi + 16]
    mov      eax, 0FFFFFFFFh
    cmp      r8, rax
    je       L_do_SelectObject
    mov      rcx, qword ptr [rsi + 24]
    mov      edx, 329
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    cmp      rax, 127
    jg       L_do_SelectObject
    mov      r8d, dword ptr [rsi + 8]
    mov      rcx, qword ptr [rsi + 24]
    lea      r9, [rsp + 96]
    mov      edx, 328
    call     qword ptr [__imp_SendMessageW]
L_do_SelectObject:
    mov      rdx, qword ptr [fonts]
    mov      rcx, qword ptr [rsi + 32]
    call     qword ptr [__imp_SelectObject]
    mov      rdi, rax
    mov      rcx, qword ptr [rsi + 32]
    mov      edx, 1
    call     qword ptr [__imp_SetBkMode]
    bt       ebx, 12
    jb       L_do_MulDiv
    mov      r8, qword ptr [field_brush]
    mov      rcx, qword ptr [rsi + 32]
    lea      rdx, [rsp + 80]
    call     qword ptr [__imp_FillRect]
    test     bl, 1
    je       L_do_MulDiv_3
    mov      r14d, dword ptr [rsp + 80]
    mov      edx, dword ptr [dpi]
    cmp      edx, 96
    jne      L_do_MulDiv_2
    add      r14d, 3
    mov      dword ptr [rsp + 64], r14d
    mov      ebx, dword ptr [rsp + 84]
    mov      ebp, r14d
    jmp      L_next
L_test_item_ctltype_odt_combobo:
    xor      eax, eax
    jmp      L_branch_2
L_do_MulDiv:
    mov      edx, dword ptr [dpi]
    mov      eax, 3
    cmp      edx, 96
    je       L_branch
    mov      ecx, 3
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
L_branch:
    ; The themed box has already painted its own background, which changes as it is pointed at or pressed.
    add      dword ptr [rsp + 80], eax
    mov      eax, dword ptr [rsi + 16]
    and      eax, 4
    lea      rcx, [theme]
    mov      edx, dword ptr [rcx + 2*rax + 48]
    jmp      L_do_SetTextColor
L_do_MulDiv_2:
    mov      ecx, 3
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      ebp, eax
    mov      edx, dword ptr [dpi]
    add      ebp, r14d
    mov      dword ptr [rsp + 64], ebp
    mov      ebx, dword ptr [rsp + 84]
    cmp      edx, 96
    jne      L_do_MulDiv_4
L_next:
    inc      ebx
    mov      dword ptr [rsp + 68], ebx
    mov      ebx, dword ptr [rsp + 88]
L_next_2:
    add      ebx, -3
    mov      dword ptr [rsp + 72], ebx
    mov      ebx, dword ptr [rsp + 92]
L_next_3:
    dec      ebx
    mov      dword ptr [rsp + 76], ebx
    mov      dword ptr [rsp + 48], ebp
    mov      r15d, dword ptr [rsp + 84]
L_next_4:
    add      r15d, 6
    mov      dword ptr [rsp + 52], r15d
    add      ebp, 3
    mov      dword ptr [rsp + 56], ebp
    mov      r14d, 6
    mov      ebx, 96
L_next_5:
    mov      ebp, dword ptr [rsp + 92]
L_next_6:
    sub      ebp, r14d
    mov      dword ptr [rsp + 60], ebp
    mov      edx, dword ptr [theme+48]
    mov      ecx, dword ptr [theme+88]
    mov      eax, 255
    mov      r8d, ecx
    and      r8d, eax
    mov      r9d, edx
    and      r9d, eax
    sub      r9d, r8d
    lea      r8d, [r9 + r9]
    shl      r9d, 4
    sub      r9d, r8d
    imul     r8d, r9d, 5243
    mov      r9d, r8d
    shr      r9d, 31
    shr      r8d, 19
    add      r8d, r9d
    add      r8d, ecx
    and      r8d, eax
    mov      r9d, ecx
    shr      r9d, 8
    mov      r10d, r9d
    and      r10d, eax
    mov      r11d, edx
    shr      r11d, 8
    and      r11d, eax
    sub      r11d, r10d
    lea      r10d, [r11 + r11]
    shl      r11d, 4
    sub      r11d, r10d
    imul     r10d, r11d, 5243
    mov      r11d, r10d
    shr      r11d, 31
    shr      r10d, 19
    add      r10d, r11d
    add      r10d, r9d
    shl      r10d, 8
    movzx    r9d, r10w
    or       r9d, r8d
    shr      ecx, 16
    mov      r8d, ecx
    and      r8d, eax
    shr      edx, 16
    and      edx, eax
    sub      edx, r8d
    lea      r8d, [rdx + rdx]
    shl      edx, 4
    sub      edx, r8d
    imul     ebp, edx, 5243
    mov      edx, ebp
    shr      edx, 31
    shr      ebp, 19
    add      ebp, edx
    add      ebp, ecx
    and      ebp, eax
    shl      ebp, 16
    or       ebp, r9d
    mov      r8d, 4
    cmp      ebx, 96
    je       L_do_ui_round_rect
    mov      ecx, 4
    mov      edx, ebx
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      r8d, eax
L_do_ui_round_rect:
    mov      rcx, qword ptr [rsi + 32]
    mov      byte ptr [rsp + 40], 0
    mov      dword ptr [rsp + 32], 0
    lea      rdx, [rsp + 64]
    mov      r9d, ebp
    call     ui_round_rect
    mov      ebx, dword ptr [theme+60]
    mov      edx, dword ptr [dpi]
    mov      r8d, 2
    cmp      edx, 96
    je       L_do_ui_round_rect_2
    mov      ecx, 2
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      r8d, eax
L_do_ui_round_rect_2:
    mov      rcx, qword ptr [rsi + 32]
    mov      byte ptr [rsp + 40], 0
    mov      dword ptr [rsp + 32], 0
    lea      rdx, [rsp + 48]
    mov      r9d, ebx
    call     ui_round_rect
L_do_MulDiv_3:
    mov      edx, dword ptr [dpi]
    mov      eax, 12
    cmp      edx, 96
    je       L_next_7
    mov      ecx, 12
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
L_next_7:
    add      dword ptr [rsp + 80], eax
    mov      edx, dword ptr [theme+48]
L_do_SetTextColor:
    mov      rcx, qword ptr [rsi + 32]
    call     qword ptr [__imp_SetTextColor]
    mov      rcx, qword ptr [rsi + 32]
    mov      dword ptr [rsp + 32], 34852
    lea      rdx, [rsp + 96]
    lea      r9, [rsp + 80]
    mov      r8d, -1
    call     qword ptr [__imp_DrawTextW]
    mov      rcx, qword ptr [rsi + 32]
    mov      rdx, rdi
    call     qword ptr [__imp_SelectObject]
    mov      al, 1
L_branch_2:
    mov      rcx, qword ptr [rsp + 352]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 360
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_do_MulDiv_4:
    mov      ecx, 1
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      edx, dword ptr [dpi]
    add      eax, ebx
    mov      dword ptr [rsp + 68], eax
    mov      ebx, dword ptr [rsp + 88]
    cmp      edx, 96
    je       L_next_2
    mov      ecx, 3
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      edx, dword ptr [dpi]
    sub      ebx, eax
    mov      dword ptr [rsp + 72], ebx
    mov      ebx, dword ptr [rsp + 92]
    cmp      edx, 96
    je       L_next_3
    mov      ecx, 1
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      edx, dword ptr [dpi]
    sub      ebx, eax
    mov      dword ptr [rsp + 76], ebx
    mov      dword ptr [rsp + 48], ebp
    mov      r15d, dword ptr [rsp + 84]
    cmp      edx, 96
    je       L_next_4
    mov      r14d, 6
    mov      ebx, 96
    mov      ecx, 6
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      edx, dword ptr [dpi]
    add      eax, r15d
    mov      dword ptr [rsp + 52], eax
    cmp      edx, 96
    jne      L_do_MulDiv_5
    add      ebp, 3
    mov      dword ptr [rsp + 56], ebp
    jmp      L_next_5
L_do_MulDiv_5:
    mov      ecx, 3
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      edx, dword ptr [dpi]
    add      eax, ebp
    mov      dword ptr [rsp + 56], eax
    mov      ebp, dword ptr [rsp + 92]
    cmp      edx, 96
    je       L_next_6
    mov      ecx, 6
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      r14d, eax
    mov      ebx, dword ptr [dpi]
    jmp      L_next_6
L_cookie_error:
    mov      rcx, qword ptr [rsp + 352]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
ui_on_draw_item ENDP

; ui_on_notify(const NMHDR *header, LRESULT *result) -> bool
ui_on_notify PROC FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    cmp      dword ptr [rcx + 16], -12
    jne      L_next
    mov      rsi, rdx
    mov      rdi, rcx
    mov      rcx, qword ptr [rcx]
    mov      edx, -21
    call     qword ptr [__imp_GetWindowLongPtrW]
    mov      ecx, eax
    and      ecx, -268435456
    cmp      ecx, 536870912
    jne      L_next
    mov      ecx, dword ptr [rdi + 24]
    or       ecx, 2
    cmp      ecx, 3
    jne      L_next
    ; Returning CDRF_SKIPDEFAULT from CDDS_PREERASE ends button painting here, so draw the whole button now.
    mov      r8d, dword ptr [rdi + 64]
    mov      rcx, qword ptr [rdi]
    mov      rdx, qword ptr [rdi + 32]
    mov      r9, rax
    call     draw_button
    mov      qword ptr [rsi], 4
    mov      al, 1
    jmp      L_return
L_next:
    xor      eax, eax
L_return:
    add      rsp, 40
    pop      rdi
    pop      rsi
    ret
ui_on_notify ENDP

; draw_button(HWND button, HDC target, UINT state, LONG_PTR data)
draw_button PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 760
    movaps   xmmword ptr [rsp + 736], xmm6
    .savexmm128 xmm6, 736
    .endprolog
    mov      rbp, r9
    mov      r13d, r8d
    mov      rbx, rdx
    mov      r15, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 728], rax
    lea      rdi, [rsp + 200]
    mov      rdx, rdi
    call     qword ptr [__imp_GetClientRect]
    mov      r12d, dword ptr [rdi + 8]
    mov      esi, dword ptr [rdi + 12]
    test     r12d, r12d
    setle    al
    test     esi, esi
    setle    cl
    or       cl, al
    jne      L_branch_6
    mov      r14, rbx
    mov      dword ptr [rsp + 84], r12d
    mov      al, 1
    test     r13b, 4
    jne      L_do_SendMessageW
    mov      rcx, r15
    call     qword ptr [__imp_IsWindowEnabled]
    test     eax, eax
    sete     al
L_do_SendMessageW:
    mov      byte ptr [rsp + 83], al
    mov      qword ptr [rsp + 120], rsi
    xor      ebx, ebx
    mov      rcx, r15
    mov      edx, 240
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    mov      qword ptr [rsp + 136], rax
    test     r13b, 16
    je       L_do_GetWindowTextW
    mov      rcx, r15
    mov      edx, 297
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    test     al, 1
    sete     bl
L_do_GetWindowTextW:
    ; Only the common, unfocused card switches have interchangeable pixels.
    ; Keep the normal drawing path for hover, press, focus and other surfaces.
    mov      qword ptr [rsp + 752], 0
    mov      eax, ebp
    and      eax, 0ffffffh
    cmp      eax, 0201h                    ; BUTTON_SWITCH, SURFACE_CARD, FONT_BODY
    jne      render_button
    test     r13b, 51h                     ; CDIS_HOT | CDIS_FOCUS | CDIS_SELECTED
    jne      render_button
    cmp      r12d, 512
    ja       render_button
    cmp      esi, 128
    ja       render_button
    movzx    eax, byte ptr [rsp + 83]
    xor      edx, edx
    cmp      qword ptr [rsp + 136], 1
    sete     dl
    lea      eax, [rdx + 2*rax]
    shl      eax, 5
    lea      rdi, [switch_images]
    add      rdi, rax
    mov      rax, qword ptr [rdi]
    test     rax, rax
    jne      try_switch_image
    mov      qword ptr [rsp + 752], rdi
    jmp      render_button
try_switch_image:
    cmp      r12d, dword ptr [rdi + 24]
    jne      render_button
    cmp      esi, dword ptr [rdi + 28]
    jne      render_button
    mov      dword ptr [rsp + 64], 00cc0020h
    mov      dword ptr [rsp + 56], 0
    mov      dword ptr [rsp + 48], 0
    mov      qword ptr [rsp + 40], rax
    mov      dword ptr [rsp + 32], esi
    mov      r9d, r12d
    xor      r8d, r8d
    xor      edx, edx
    mov      rcx, r14
    call     qword ptr [__imp_BitBlt]
    test     eax, eax
    jne      L_branch_6
render_button:
    mov      rcx, r14
    call     qword ptr [__imp_CreateCompatibleDC]
    mov      rdi, rax
    mov      rcx, r14
    mov      edx, r12d
    mov      r8d, esi
    call     qword ptr [__imp_CreateCompatibleBitmap]
    mov      r12, qword ptr [__imp_SelectObject]
    mov      rcx, rdi
    mov      qword ptr [rsp + 160], rax
    mov      rdx, rax
    call     r12
    mov      qword ptr [rsp + 152], rax
    mov      eax, ebp
    shr      eax, 13
    and      eax, 2040
    lea      rcx, [fonts]
    mov      rdx, qword ptr [rax + rcx]
    mov      rcx, rdi
    call     r12
    mov      qword ptr [rsp + 144], rax
    lea      rcx, [theme]
    mov      r12b, byte ptr [rsp + 83]
    movzx    eax, r12b
    and      eax, 1
    mov      eax, dword ptr [rcx + 8*rax + 48]
    mov      dword ptr [rsp + 116], eax
    lea      rdx, [rsp + 216]
    mov      rcx, r15
    mov      r8d, 256
    call     qword ptr [__imp_GetWindowTextW]
    mov      esi, 255
    mov      r15, rbp
    and      r15, rsi
    mov      eax, r15d
    lea      rcx, [surface_brushes]
    mov      r8, qword ptr [rcx + 8*rax]
    lea      rdx, [rsp + 200]
    mov      rcx, rdi
    call     qword ptr [__imp_FillRect]
    mov      rcx, rdi
    mov      edx, 1
    call     qword ptr [__imp_SetBkMode]
    mov      rax, rbp
    shr      rax, 8
    cmp      al, 4
    ja       L_do_begin_shapes
    mov      qword ptr [rsp + 104], rbx
    mov      qword ptr [rsp + 88], rdi
    mov      qword ptr [rsp + 96], r14
    mov      edi, r13d
    and      edi, 64
    mov      r14d, edi
    shr      r14d, 6
    mov      ebx, r12d
    xor      bl, 1
    and      r14b, bl
    mov      r9d, r13d
    and      r9b, bl
    and      rax, rsi
    lea      rcx, [draw_button_dispatch]
    movsxd   rax, dword ptr [rcx + 4*rax]
    add      rax, rcx
    mov      r8d, r12d
    jmp      rax
L_next:
    mov      esi, dword ptr [theme+84]
    lea      rax, [theme+80]
    movzx    ecx, r14b
    and      ecx, 1
    lea      rdx, [theme]
    lea      rcx, [rdx + 4*rcx]
    add      rcx, 72
    test     r9b, 1
    cmovne   rcx, rax
    mov      ebp, dword ptr [rcx]
    mov      edx, dword ptr [dpi]
    mov      r8d, 4
    cmp      edx, 96
    je       L_do_ui_round_rect
    mov      ecx, 4
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      r8d, eax
L_do_ui_round_rect:
    mov      dword ptr [rsp + 32], esi
    mov      byte ptr [rsp + 40], 1
    lea      r15, [rsp + 200]
    mov      rdi, qword ptr [rsp + 88]
    mov      rcx, rdi
    mov      rdx, r15
    mov      r9d, ebp
    call     ui_round_rect
    mov      rcx, rdi
    mov      edx, dword ptr [rsp + 116]
    call     qword ptr [__imp_SetTextColor]
    mov      dword ptr [rsp + 32], 2085
    lea      rdx, [rsp + 216]
    mov      rcx, rdi
    mov      r8d, -1
    mov      r9, r15
    call     qword ptr [__imp_DrawTextW]
    mov      r14, qword ptr [rsp + 96]
    jmp      L_branch_4
L_do_wide_length:
    bt       ebp, 27
    setae    bl
    lea      r15, [rsp + 216]
    mov      rcx, r15
    call     wide_length
    lea      r9, [rsp + 168]
    mov      rdi, qword ptr [rsp + 88]
    mov      rcx, rdi
    mov      rdx, r15
    mov      r8d, eax
    call     qword ptr [__imp_GetTextExtentPoint32W]
    xor      r14b, 1
    and      r14b, bl
    movzx    eax, r14b
    lea      rcx, [theme]
    mov      edx, dword ptr [rcx + 4*rax + 48]
    mov      rcx, rdi
    call     qword ptr [__imp_SetTextColor]
    mov      dword ptr [rsp + 32], 2085
    lea      r9, [rsp + 200]
    mov      rcx, rdi
    mov      rdx, r15
    mov      r8d, -1
    call     qword ptr [__imp_DrawTextW]
    bt       ebp, 27
    mov      r14, qword ptr [rsp + 96]
    mov      r12d, dword ptr [rsp + 84]
    mov      rbx, qword ptr [rsp + 104]
    jae      L_do_begin_shapes
    mov      eax, dword ptr [rsp + 168]
    mov      ecx, r12d
    sub      ecx, eax
    mov      edx, ecx
    shr      edx, 31
    add      edx, ecx
    sar      edx, 1
    mov      dword ptr [rsp + 184], edx
    mov      edx, dword ptr [dpi]
    cmp      edx, 96
    mov      rsi, qword ptr [rsp + 120]
    jne      L_do_MulDiv_11
    lea      ecx, [rsi - 4]
    mov      dword ptr [rsp + 188], ecx
    add      eax, r12d
    mov      ecx, eax
    shr      ecx, 31
    add      ecx, eax
    sar      ecx, 1
    mov      dword ptr [rsp + 192], ecx
    jmp      L_next_11
L_branch:
    mov      dword ptr [rsp + 184], 0
    mov      edx, dword ptr [dpi]
    cmp      edx, 96
    jne      L_do_MulDiv_3
    mov      rdi, qword ptr [rsp + 120]
    lea      eax, [rdi - 20]
    shr      eax, 31
    add      eax, edi
    add      eax, -20
    sar      eax, 1
    mov      dword ptr [rsp + 132], eax
    mov      dword ptr [rsp + 188], eax
    jmp      L_next_3
L_do_MulDiv:
    mov      edx, dword ptr [dpi]
    mov      r13d, 20
    cmp      edx, 96
    je       L_next_2
    mov      ecx, 20
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      r8b, byte ptr [rsp + 83]
    mov      r13d, eax
L_next_2:
    mov      rsi, qword ptr [rsp + 120]
    mov      eax, esi
    sub      eax, r13d
    mov      ebx, eax
    shr      ebx, 31
    add      ebx, eax
    sar      ebx, 1
    lea      eax, [rbx + r13]
    mov      dword ptr [rsp + 184], 0
    mov      dword ptr [rsp + 188], ebx
    mov      dword ptr [rsp + 192], r13d
    mov      dword ptr [rsp + 196], eax
    mov      ebp, dword ptr [theme+56]
    cmp      qword ptr [rsp + 136], 1
    mov      r12, qword ptr [rsp + 104]
    jne      L_branch_5
    test     r8b, r8b
    jne      L_do_MulDiv_2
    shr      edi, 4
    lea      rax, [theme]
    mov      ebp, dword ptr [rdi + rax + 60]
L_do_MulDiv_2:
    mov      edx, dword ptr [dpi]
    mov      r8d, 4
    cmp      edx, 96
    je       L_do_ui_round_rect_2
    mov      ecx, 4
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      r8d, eax
L_do_ui_round_rect_2:
    mov      byte ptr [rsp + 40], 0
    mov      dword ptr [rsp + 32], 0
    lea      rdx, [rsp + 184]
    mov      rdi, qword ptr [rsp + 88]
    mov      rcx, rdi
    mov      r9d, ebp
    call     ui_round_rect
    mov      rcx, rdi
    call     begin_shapes
    test     rax, rax
    je       L_do_MulDiv_10
    mov      r15, rax
    cvtsi2ss xmm6, r13d
    movss    xmm1, dword ptr [f_0_1]
    mulss    xmm1, xmm6
    mov      ecx, dword ptr [theme+68]
    call     round_pen
    mov      r12, rax
    cvtsi2ss xmm3, ebx
    lea      rax, [draw_button_check]
    mov      qword ptr [rsp + 40], rax
    movss    dword ptr [rsp + 32], xmm6
    mov      dword ptr [rsp + 48], 3
    xorps    xmm2, xmm2
    mov      rcx, r15
    mov      rdx, r12
    call     draw_lines
    mov      rcx, r12
    mov      r12, qword ptr [rsp + 104]
    call     GdipDeletePen
    mov      rcx, r15
    call     GdipDeleteGraphics
    jmp      L_do_MulDiv_10
L_test_disabled:
    test     r8b, r8b
    je       L_next_10
    mov      esi, dword ptr [theme+84]
    mov      ebp, dword ptr [theme+72]
    mov      edx, dword ptr [dpi]
    mov      r8d, 4
    cmp      edx, 96
    mov      r14, qword ptr [rsp + 96]
    mov      rdi, qword ptr [rsp + 88]
    mov      rbx, qword ptr [rsp + 104]
    je       L_do_ui_round_rect_3
    mov      ecx, 4
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      r8d, eax
L_do_ui_round_rect_3:
    mov      dword ptr [rsp + 32], esi
    mov      byte ptr [rsp + 40], 1
    lea      rdx, [rsp + 200]
    mov      rcx, rdi
    mov      r9d, ebp
    call     ui_round_rect
    jmp      L_do_SetTextColor_3
L_do_MulDiv_3:
    mov      esi, r9d
    mov      ecx, 20
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      edx, dword ptr [dpi]
    mov      rdi, qword ptr [rsp + 120]
    mov      ecx, edi
    sub      ecx, eax
    mov      eax, ecx
    shr      eax, 31
    add      eax, ecx
    sar      eax, 1
    mov      dword ptr [rsp + 188], eax
    cmp      edx, 96
    mov      dword ptr [rsp + 132], eax
    jne      L_do_MulDiv_13
    mov      r8b, byte ptr [rsp + 83]
    mov      r9d, esi
L_next_3:
    mov      dword ptr [rsp + 192], 40
    mov      dword ptr [rsp + 112], 40
L_next_4:
    add      edi, -20
    mov      ebp, 20
L_next_5:
    mov      edx, 96
L_next_6:
    mov      eax, edi
    shr      eax, 31
    add      eax, edi
    sar      eax, 1
    add      eax, ebp
    mov      dword ptr [rsp + 196], eax
    lea      rax, [theme+64]
    lea      rcx, [theme+60]
    test     r13b, 64
    cmovne   rcx, rax
    movzx    r10d, bl
    movzx    eax, r9b
    cmovne   eax, r10d
    test     r8b, r8b
    jne      L_next_7
    mov      r13d, dword ptr [rcx]
    mov      esi, dword ptr [theme+52]
    jmp      L_do_MulDiv_4
L_next_7:
    mov      r13d, dword ptr [theme+56]
    mov      esi, r13d
L_do_MulDiv_4:
    mov      r14, qword ptr [rsp + 96]
    mov      rdi, qword ptr [rsp + 88]
    mov      r12, qword ptr [rsp + 136]
    mov      ebx, dword ptr [rsp + 112]
    and      eax, 1
    lea      ebp, [2*rax + 12]
    cmp      edx, 96
    je       L_do_MulDiv_5
    mov      ecx, ebp
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      ebp, eax
L_do_MulDiv_5:
    cmp      r12, 1
    jne      L_do_MulDiv_6
    mov      edx, dword ptr [dpi]
    mov      r8d, 10
    cmp      edx, 96
    je       L_test_checked
    mov      ecx, 10
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      r8d, eax
L_test_checked:
    mov      byte ptr [rsp + 40], 0
    mov      dword ptr [rsp + 32], 0
    lea      rdx, [rsp + 184]
    mov      rcx, rdi
    mov      r9d, r13d
    jmp      L_do_ui_round_rect_4
L_do_MulDiv_6:
    lea      rax, [theme]
    mov      r15d, dword ptr [rax + 4*r15 + 4]
    mov      edx, dword ptr [dpi]
    mov      r8d, 10
    cmp      edx, 96
    je       L_next_8
    mov      ecx, 10
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      r8d, eax
L_next_8:
    mov      dword ptr [rsp + 32], esi
    mov      byte ptr [rsp + 40], 1
    lea      rdx, [rsp + 184]
    mov      rcx, rdi
    mov      r9d, r15d
L_do_ui_round_rect_4:
    call     ui_round_rect
    cmp      r12, 1
    jne      L_do_MulDiv_7
    mov      esi, dword ptr [theme+68]
L_do_MulDiv_7:
    mov      edx, dword ptr [dpi]
    mov      eax, 20
    cmp      edx, 96
    je       L_branch_2
    mov      ecx, 20
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
L_branch_2:
    sub      eax, ebp
    mov      r15d, eax
    shr      r15d, 31
    add      r15d, eax
    sar      r15d, 1
    add      r15d, dword ptr [rsp + 132]
    mov      r8d, dword ptr [dpi]
    cmp      r12, 1
    jne      L_do_MulDiv_8
    mov      eax, 10
    cmp      r8d, 96
    je       L_branch_3
    mov      ecx, 10
    mov      edx, r8d
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
L_branch_3:
    mov      ecx, ebp
    shr      ecx, 31
    add      ecx, ebp
    sar      ecx, 1
    mov      edx, ebx
    sub      edx, ecx
    sub      edx, eax
    lea      r12, [s_on]
    jmp      L_do_ui_circle
L_do_MulDiv_8:
    mov      edx, 10
    cmp      r8d, 96
    je       L_next_9
    mov      ecx, 10
    mov      edx, r8d
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      edx, eax
L_next_9:
    mov      eax, ebp
    shr      eax, 31
    add      eax, ebp
    sar      eax, 1
    sub      edx, eax
    lea      r12, [s_off]
L_do_ui_circle:
    mov      dword ptr [rsp + 32], esi
    mov      rcx, rdi
    mov      r8d, r15d
    mov      r9d, ebp
    call     ui_circle
    mov      edx, dword ptr [dpi]
    mov      eax, 12
    cmp      edx, 96
    je       L_do_SetTextColor
    mov      ecx, 12
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
L_do_SetTextColor:
    add      eax, ebx
    lea      r15, [rsp + 168]
    mov      dword ptr [r15], eax
    mov      dword ptr [r15 + 4], 0
    mov      eax, dword ptr [rsp + 84]
    mov      dword ptr [r15 + 8], eax
    mov      rax, qword ptr [rsp + 120]
    mov      dword ptr [r15 + 12], eax
    mov      rcx, rdi
    mov      edx, dword ptr [rsp + 116]
    call     qword ptr [__imp_SetTextColor]
    mov      dword ptr [rsp + 32], 2084
    mov      rcx, rdi
    mov      rdx, r12
    mov      r8d, -1
    mov      r9, r15
    call     qword ptr [__imp_DrawTextW]
L_branch_4:
    mov      rbx, qword ptr [rsp + 104]
    jmp      L_do_begin_shapes
L_branch_5:
    test     r8b, r8b
    mov      rdi, qword ptr [rsp + 88]
    jne      L_do_MulDiv_9
    mov      ebp, dword ptr [theme+52]
L_do_MulDiv_9:
    lea      rax, [theme+76]
    lea      rcx, [theme+88]
    test     r14b, 1
    cmovne   rcx, rax
    mov      r15d, dword ptr [rcx]
    mov      edx, dword ptr [dpi]
    mov      r8d, 4
    cmp      edx, 96
    je       L_do_ui_round_rect_5
    mov      ecx, 4
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      r8d, eax
L_do_ui_round_rect_5:
    mov      dword ptr [rsp + 32], ebp
    mov      byte ptr [rsp + 40], 1
    lea      rdx, [rsp + 184]
    mov      rcx, rdi
    mov      r9d, r15d
    call     ui_round_rect
L_do_MulDiv_10:
    mov      edx, dword ptr [dpi]
    mov      eax, 8
    cmp      edx, 96
    je       L_do_SetTextColor_2
    mov      ecx, 8
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
L_do_SetTextColor_2:
    add      eax, r13d
    lea      r15, [rsp + 168]
    mov      dword ptr [r15], eax
    mov      dword ptr [r15 + 4], 0
    mov      eax, dword ptr [rsp + 84]
    mov      dword ptr [r15 + 8], eax
    mov      dword ptr [r15 + 12], esi
    mov      rcx, rdi
    mov      edx, dword ptr [rsp + 116]
    call     qword ptr [__imp_SetTextColor]
    mov      dword ptr [rsp + 32], 34852
    lea      rdx, [rsp + 216]
    mov      rcx, rdi
    mov      r8d, -1
    mov      r9, r15
    call     qword ptr [__imp_DrawTextW]
    mov      r14, qword ptr [rsp + 96]
    mov      rbx, r12
    jmp      L_do_begin_shapes
L_next_10:
    movzx    eax, bl
    movzx    ecx, r14b
    test     r13b, 1
    cmovne   ecx, eax
    and      ecx, 1
    lea      rax, [theme]
    mov      ebp, dword ptr [rax + 4*rcx + 60]
    mov      edx, dword ptr [dpi]
    mov      r8d, 4
    cmp      edx, 96
    mov      r14, qword ptr [rsp + 96]
    mov      rdi, qword ptr [rsp + 88]
    je       L_do_ui_round_rect_6
    mov      ecx, 4
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      r8d, eax
L_do_ui_round_rect_6:
    mov      byte ptr [rsp + 40], 0
    mov      dword ptr [rsp + 32], 0
    lea      rdx, [rsp + 200]
    mov      rcx, rdi
    mov      r9d, ebp
    call     ui_round_rect
    mov      rbx, qword ptr [rsp + 104]
L_do_SetTextColor_3:
    lea      rax, [theme+56]
    lea      rcx, [theme+68]
    test     byte ptr [rsp + 83], 1
    cmovne   rcx, rax
    mov      edx, dword ptr [rcx]
    mov      rcx, rdi
    call     qword ptr [__imp_SetTextColor]
    mov      dword ptr [rsp + 32], 2085
    lea      rdx, [rsp + 216]
    lea      r9, [rsp + 200]
    mov      rcx, rdi
    mov      r8d, -1
    call     qword ptr [__imp_DrawTextW]
    jmp      L_do_begin_shapes
L_do_MulDiv_11:
    mov      ecx, 4
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      edx, dword ptr [dpi]
    mov      ecx, esi
    sub      ecx, eax
    mov      dword ptr [rsp + 188], ecx
    mov      eax, dword ptr [rsp + 168]
    add      eax, r12d
    mov      ecx, eax
    shr      ecx, 31
    add      ecx, eax
    sar      ecx, 1
    mov      dword ptr [rsp + 192], ecx
    cmp      edx, 96
    jne      L_do_MulDiv_14
L_next_11:
    lea      eax, [rsi - 1]
    mov      dword ptr [rsp + 196], eax
    mov      r8d, 2
    mov      ebp, dword ptr [theme+60]
L_do_ui_round_rect_7:
    mov      byte ptr [rsp + 40], 0
    mov      dword ptr [rsp + 32], 0
    lea      rdx, [rsp + 184]
    mov      rcx, rdi
    mov      r9d, ebp
    call     ui_round_rect
L_do_begin_shapes:
    test     bl, bl
    mov      rsi, qword ptr [rsp + 120]
    je       L_do_BitBlt
    mov      rcx, rdi
    call     begin_shapes
    test     rax, rax
    je       L_do_BitBlt
    mov      r15, rax
    mov      edx, dword ptr [dpi]
    cmp      edx, 96
    mov      ebp, dword ptr [rsp + 84]
    jne      L_do_MulDiv_12
    movss    xmm0, dword ptr [f_5]
    jmp      L_do_round_path
L_do_MulDiv_12:
    mov      ecx, 5
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    cvtsi2ss xmm0, eax
L_do_round_path:
    xorps    xmm3, xmm3
    cvtsi2ss xmm3, esi
    movss    xmm1, dword ptr [f_neg2]
    addss    xmm3, xmm1
    xorps    xmm2, xmm2
    cvtsi2ss xmm2, ebp
    addss    xmm2, xmm1
    movss    dword ptr [rsp + 32], xmm0
    movss    xmm0, dword ptr [f_1]
    movaps   xmm1, xmm0
    call     round_path
    mov      r12, rax
    mov      edx, dword ptr [dpi]
    movss    xmm6, dword ptr [f_2]
    cmp      edx, 96
    je       L_do_round_pen
    mov      ecx, 2
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    cmp      eax, 2
    jg       L_do_round_pen
    mov      edx, dword ptr [dpi]
    cmp      edx, 96
    je       L_do_round_pen
    mov      ecx, 2
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    xorps    xmm6, xmm6
    cvtsi2ss xmm6, eax
L_do_round_pen:
    mov      ecx, dword ptr [theme+48]
    movaps   xmm1, xmm6
    call     round_pen
    mov      r13, rax
    mov      rcx, r15
    mov      rdx, rax
    mov      r8, r12
    call     GdipDrawPath
    mov      rcx, r13
    call     GdipDeletePen
    mov      rcx, r12
    call     GdipDeletePath
    mov      rcx, r15
    call     GdipDeleteGraphics
L_do_BitBlt:
    xor      eax, eax
    mov      dword ptr [rsp + 56], eax
    mov      dword ptr [rsp + 48], eax
    mov      qword ptr [rsp + 40], rdi
    mov      dword ptr [rsp + 32], esi
    mov      dword ptr [rsp + 64], 13369376
    mov      rcx, r14
    xor      edx, edx
    xor      r8d, r8d
    mov      r9d, dword ptr [rsp + 84]
    call     qword ptr [__imp_BitBlt]
    mov      ebx, eax
    mov      rcx, rdi
    mov      rdx, qword ptr [rsp + 144]
    mov      rsi, qword ptr [__imp_SelectObject]
    call     rsi
    test     ebx, ebx
    je       free_button
    mov      rdx, qword ptr [rsp + 752]
    test     rdx, rdx
    je       free_button
    cmp      qword ptr [rdx], 0
    jne      free_button
    mov      rcx, qword ptr [rsp + 152]
    test     rcx, rcx
    je       free_button
    mov      qword ptr [rdx + 16], rcx
    mov      rax, qword ptr [rsp + 160]
    mov      qword ptr [rdx + 8], rax
    mov      eax, dword ptr [rsp + 84]
    mov      dword ptr [rdx + 24], eax
    mov      eax, dword ptr [rsp + 120]
    mov      dword ptr [rdx + 28], eax
    mov      qword ptr [rdx], rdi
    jmp      L_branch_6
free_button:
    mov      rcx, rdi
    mov      rdx, qword ptr [rsp + 152]
    call     rsi
    mov      rcx, qword ptr [rsp + 160]
    call     qword ptr [__imp_DeleteObject]
    mov      rcx, rdi
    call     qword ptr [__imp_DeleteDC]
L_branch_6:
    mov      rax, qword ptr [rsp + 728]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    movaps   xmm6, xmmword ptr [rsp + 736]
    add      rsp, 760
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_do_MulDiv_13:
    mov      ecx, 40
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      edx, dword ptr [dpi]
    mov      dword ptr [rsp + 112], eax
    mov      dword ptr [rsp + 192], eax
    cmp      edx, 96
    jne      L_do_MulDiv_15
    mov      r8b, byte ptr [rsp + 83]
    mov      r9d, esi
    jmp      L_next_4
L_do_MulDiv_14:
    mov      ecx, 1
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      edx, dword ptr [dpi]
    mov      ecx, esi
    sub      ecx, eax
    mov      dword ptr [rsp + 196], ecx
    mov      ebp, dword ptr [theme+60]
    mov      r8d, 2
    cmp      edx, 96
    je       L_do_ui_round_rect_7
    mov      ecx, 2
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      r8d, eax
    jmp      L_do_ui_round_rect_7
L_do_MulDiv_15:
    mov      ebp, 20
    mov      ecx, 20
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      edx, dword ptr [dpi]
    sub      edi, eax
    cmp      edx, 96
    jne      L_do_MulDiv_16
    mov      r8b, byte ptr [rsp + 83]
    mov      r9d, esi
    jmp      L_next_5
L_do_MulDiv_16:
    mov      ecx, 20
    mov      r8d, 96
    call     qword ptr [__imp_MulDiv]
    mov      ebp, eax
    mov      edx, dword ptr [dpi]
    mov      r8b, byte ptr [rsp + 83]
    mov      r9d, esi
    jmp      L_next_6
L_cookie_error:
    mov      rcx, qword ptr [rsp + 728]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
    align 4
draw_button_dispatch LABEL DWORD
    dd       L_next-draw_button_dispatch
    dd       L_test_disabled-draw_button_dispatch
    dd       L_branch-draw_button_dispatch
    dd       L_do_MulDiv-draw_button_dispatch
    dd       L_do_wide_length-draw_button_dispatch
draw_button ENDP

END
