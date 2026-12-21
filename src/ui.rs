//! Native controls, themes, DPI scaling and painting.
use crate::*;
const TAG_MASK: isize = 0xF0000000;
const TAG_LABEL: isize = 0x10000000;
const TAG_BUTTON: isize = 0x20000000;
const TAG_EDIT: isize = 0x30000000;
const TAG_COMBO: isize = 0x40000000;
const TAG_SPINNER: isize = 0x50000000;
const FLAG_SELECTED: isize = 0x08000000;

// Window user data records the control class, font, role and background.
fn control_data(tag: isize, font: i32, detail: i32, surface: i32) -> isize {
    tag | ((font as isize) << 16) | ((detail as isize) << 8) | surface as isize
}
fn data_font(v: isize) -> i32 {
    ((v >> 16) & 255) as i32
}
fn data_detail(v: isize) -> i32 {
    ((v >> 8) & 255) as i32
}
fn data_surface(v: isize) -> i32 {
    (v & 255) as i32
}
fn red(c: u32) -> i32 {
    (c & 255) as i32
}
fn green(c: u32) -> i32 {
    ((c >> 8) & 255) as i32
}
fn blue(c: u32) -> i32 {
    ((c >> 16) & 255) as i32
}
pub(crate) const fn rgb(r: i32, g: i32, b: i32) -> u32 {
    r as u32 | ((g as u32) << 8) | ((b as u32) << 16)
}

const SMOOTHING_ANTIALIAS: i32 = 4;
const PIXEL_OFFSET_HALF: i32 = 4;
const UNIT_PIXEL: i32 = 2;
const CAP_ROUND: i32 = 2;
const JOIN_ROUND: i32 = 2;
static mut DPI: u32 = 96;
static mut INSTANCE: *mut void = null_mut();
// Small margins, icon sizes and line spacing account for most layout calls.
// Recompute them once per monitor change, before creating or resizing controls.
const SMALL_SIZES: usize = 65;
static mut PIXELS: [i32; SMALL_SIZES] = [0; SMALL_SIZES];
static mut THEME: Theme = unsafe { zeroed() };
static mut FONTS: [*mut void; FONT_COUNT as usize] = [null_mut(); FONT_COUNT as usize];
static mut LINE_HEIGHTS: [i32; FONT_COUNT as usize] = [0; FONT_COUNT as usize];
static mut SURFACE_BRUSHES: [*mut void; SURFACE_COUNT as usize] = [null_mut(); SURFACE_COUNT as usize];
static mut FIELD_BRUSH: *mut void = null_mut();
static mut STROKE_BRUSH: *mut void = null_mut();
static mut GDIPLUS_TOKEN: usize = 0;
// Shared only by the window thread. DT_CALCRECT needs font metrics, not a
// control's clipping region. Select the previous font back after each call.
static mut MEASURE_DC: *mut void = null_mut();
static mut TOOLTIPS: *mut void = null_mut();
#[repr(C)]
#[derive(Clone, Copy)]
struct SwitchImage {
    dc: *mut void,
    bitmap: *mut void,
    previous: *mut void,
    width: i32,
    height: i32,
}

static mut SWITCH_IMAGES: [[SwitchImage; 2]; 2] = unsafe { zeroed() };
unsafe fn clear_switch_images() {
    for i in 0..2 {
        for j in 0..2 {
            let image: *mut SwitchImage = &raw mut SWITCH_IMAGES[i as usize][j as usize];
            if (*image).dc.is_null() {
                continue;
            }
            SelectObject((*image).dc, (*image).previous);
            DeleteObject((*image).bitmap);
            DeleteDC((*image).dc);
            (*image).dc = null_mut();
        }
    }
}

type SetPreferredAppModeFn = Option<unsafe extern "system" fn(i32) -> i32>;

type AllowDarkModeForWindowFn = Option<unsafe extern "system" fn(*mut void, i32) -> i32>;

type FlushMenuThemesFn = Option<unsafe extern "system" fn()>;

static mut SET_PREFERRED_APP_MODE: SetPreferredAppModeFn = None;
static mut ALLOW_DARK_MODE_FOR_WINDOW: AllowDarkModeForWindowFn = None;
static mut FLUSH_MENU_THEMES: FlushMenuThemesFn = None;
#[inline(always)]
pub(crate) unsafe fn ui_px(value: i32) -> i32 {
    if (value as usize) < SMALL_SIZES {
        PIXELS[value as usize]
    } else {
        MulDiv(value, DPI as i32, 96)
    }
}

pub(crate) unsafe fn ui_theme() -> *const Theme {
    &raw mut THEME
}

pub(crate) unsafe fn ui_line_height(id: i32) -> i32 {
    LINE_HEIGHTS[id as usize]
}

pub(crate) unsafe fn ui_surface_brush(surface: i32) -> *mut void {
    SURFACE_BRUSHES[surface as usize]
}

pub(crate) unsafe fn ui_stroke_brush() -> *mut void {
    STROKE_BRUSH
}

pub(crate) unsafe fn ui_init(instance: *mut void) {
    INSTANCE = instance;
    MEASURE_DC = CreateCompatibleDC(null_mut());
    let mut controls: INITCOMMONCONTROLSEX = INITCOMMONCONTROLSEX {
        dwSize: size_of::<INITCOMMONCONTROLSEX>() as u32,
        dwICC: (ICC_STANDARD_CLASSES | ICC_WIN95_CLASSES),
    };
    InitCommonControlsEx(&raw mut controls);
    let mut input: GdiplusStartupInput = GdiplusStartupInput {
        GdiplusVersion: 1,
        DebugEventCallback: 0,
        SuppressBackgroundThread: FALSE,
        SuppressExternalCodecs: FALSE,
    };
    GdiplusStartup(&raw mut GDIPLUS_TOKEN, &raw mut input, null_mut());
    let mut spinner: WNDCLASSW = zeroed();
    spinner.lpfnWndProc = Some(spinner_proc);
    spinner.hInstance = INSTANCE;
    spinner.lpszClassName = w!("McuSpinner");
    spinner.cbWndExtra = (size_of::<isize>() * 2) as i32;
    RegisterClassW(&raw mut spinner);
    // Windows has no public way to give classic controls, menus and scroll bars their dark appearance.
    // These uxtheme entry points have been stable since Windows 10 version 1903, the oldest version this
    // app supports is newer, and the app still works (with light menus and scroll bars) without them.
    type GetVersionFn = Option<unsafe extern "system" fn(*mut OSVERSIONINFOW) -> i32>;
    let ntdll: *mut void = GetModuleHandleW(w!("ntdll.dll"));
    let get_version: GetVersionFn = if !ntdll.is_null() {
        core::mem::transmute::<FARPROC, GetVersionFn>(GetProcAddress(ntdll, s!("RtlGetVersion")))
    } else {
        None
    };
    let mut version: OSVERSIONINFOW =
        OSVERSIONINFOW { dwOSVersionInfoSize: size_of::<OSVERSIONINFOW>() as u32, ..zeroed() };
    let uxtheme: *mut void = LoadLibraryExW(w!("uxtheme.dll"), null_mut(), LOAD_LIBRARY_SEARCH_SYSTEM32);
    if !uxtheme.is_null()
        && get_version.is_some_and(|version_fn| version_fn(&raw mut version) == 0)
        && (version.dwBuildNumber >= 18362)
    {
        ALLOW_DARK_MODE_FOR_WINDOW =
            core::mem::transmute::<FARPROC, AllowDarkModeForWindowFn>(GetProcAddress(uxtheme, 133 as *const u8));
        SET_PREFERRED_APP_MODE =
            core::mem::transmute::<FARPROC, SetPreferredAppModeFn>(GetProcAddress(uxtheme, 135 as *const u8));
        FLUSH_MENU_THEMES =
            core::mem::transmute::<FARPROC, FlushMenuThemesFn>(GetProcAddress(uxtheme, 136 as *const u8));
    }
}

pub(crate) unsafe fn ui_shutdown() {
    clear_switch_images();
    if !MEASURE_DC.is_null() {
        DeleteDC(MEASURE_DC);
        MEASURE_DC = null_mut();
    }
    for i in 0..FONT_COUNT {
        if !FONTS[i as usize].is_null() {
            DeleteObject(FONTS[i as usize]);
            FONTS[i as usize] = null_mut();
        }
    }
    for i in 0..SURFACE_COUNT {
        if !SURFACE_BRUSHES[i as usize].is_null() {
            DeleteObject(SURFACE_BRUSHES[i as usize]);
            SURFACE_BRUSHES[i as usize] = null_mut();
        }
    }
    if !FIELD_BRUSH.is_null() {
        DeleteObject(FIELD_BRUSH);
        FIELD_BRUSH = null_mut();
    }
    if !STROKE_BRUSH.is_null() {
        DeleteObject(STROKE_BRUSH);
        STROKE_BRUSH = null_mut();
    }
    if GDIPLUS_TOKEN != 0 {
        GdiplusShutdown(GDIPLUS_TOKEN);
        GDIPLUS_TOKEN = 0;
    }
}

pub(crate) unsafe fn ui_set_dpi(value: u32) {
    #[repr(C)]
    #[derive(Clone, Copy)]
    struct FontSpec {
        size: i32,
        weight: i32,
    }
    const SPECS: [FontSpec; FONT_COUNT as usize] = [
        FontSpec { size: 14, weight: 400 },
        FontSpec { size: 14, weight: 600 },
        FontSpec { size: 12, weight: 400 },
        FontSpec { size: 12, weight: 600 },
        FontSpec { size: 16, weight: 600 },
        FontSpec { size: 18, weight: 600 },
        FontSpec { size: 23, weight: 600 },
        FontSpec { size: 15, weight: 600 },
        FontSpec { size: 16, weight: 400 },
        FontSpec { size: 21, weight: 400 },
    ];
    DPI = if value != 0 { value } else { 96 };
    for i in 0..SMALL_SIZES as i32 {
        PIXELS[i as usize] = MulDiv(i, DPI as i32, 96);
    }
    let dc: *mut void = GetDC(null_mut());
    for i in 0..FONT_COUNT {
        if !FONTS[i as usize].is_null() {
            DeleteObject(FONTS[i as usize]);
        }
        FONTS[i as usize] = CreateFontW(
            -ui_px(SPECS[i as usize].size),
            0,
            0,
            0,
            SPECS[i as usize].weight,
            FALSE as u32,
            FALSE as u32,
            FALSE as u32,
            DEFAULT_CHARSET as u32,
            OUT_DEFAULT_PRECIS as u32,
            CLIP_DEFAULT_PRECIS as u32,
            CLEARTYPE_QUALITY as u32,
            (DEFAULT_PITCH as i32 | FF_DONTCARE as i32) as u32,
            if matches!(i, FONT_SYMBOL | FONT_PROGRAM_SYMBOL) { w!("Segoe MDL2 Assets") } else { w!("Segoe UI") },
        );
        let mut metrics: TEXTMETRICW = zeroed();
        let previous: *mut void = SelectObject(dc, FONTS[i as usize]);
        GetTextMetricsW(dc, &raw mut metrics);
        SelectObject(dc, previous);
        LINE_HEIGHTS[i as usize] = metrics.tmHeight;
    }
    ReleaseDC(null_mut(), dc);
    if !TOOLTIPS.is_null() {
        SendMessageW(TOOLTIPS, TTM_SETMAXTIPWIDTH, 0, ui_px(340) as isize);
    }
}

pub(crate) unsafe fn ui_system_uses_dark() -> bool {
    let mut light: u32 = 1;
    let mut size: u32 = size_of::<u32>() as u32;
    RegGetValueW(
        HKEY_CURRENT_USER,
        w!("Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize"),
        w!("AppsUseLightTheme"),
        RRF_RT_REG_DWORD,
        null_mut(),
        (&raw mut light).cast::<void>(),
        &raw mut size,
    );
    light == 0
}

pub(crate) unsafe fn ui_set_theme(dark: bool) {
    THEME.dark = dark;
    if dark {
        THEME.surface[SURFACE_TABS as usize] = rgb(28, 32, 42);
        THEME.surface[SURFACE_COLUMNS as usize] = rgb(32, 37, 48);
        THEME.surface[SURFACE_PAGE as usize] = rgb(17, 20, 27);
        THEME.surface[SURFACE_CARD as usize] = rgb(26, 30, 39);
        THEME.surface[SURFACE_INFO as usize] = rgb(30, 44, 67);
        THEME.surface[SURFACE_SUCCESS as usize] = rgb(23, 52, 46);
        THEME.surface[SURFACE_WARNING as usize] = rgb(61, 47, 29);
        THEME.surface[SURFACE_ERROR as usize] = rgb(64, 35, 43);
        THEME.severity[NOTICE_INFO as usize] = rgb(130, 176, 255);
        THEME.severity[NOTICE_SUCCESS as usize] = rgb(77, 210, 157);
        THEME.severity[NOTICE_WARNING as usize] = rgb(252, 194, 90);
        THEME.severity[NOTICE_ERROR as usize] = rgb(255, 145, 160);
        THEME.card_stroke = rgb(45, 51, 64);
        THEME.text = rgb(242, 244, 250);
        THEME.text_secondary = rgb(166, 177, 197);
        THEME.text_disabled = rgb(131, 142, 163);
        THEME.accent = rgb(59, 105, 225);
        THEME.accent_hot = rgb(68, 115, 234);
        THEME.accent_text = rgb(255, 255, 255);
        THEME.control = rgb(35, 41, 53);
        THEME.control_hot = rgb(48, 55, 71);
        THEME.control_pressed = rgb(32, 37, 48);
        THEME.control_stroke = rgb(62, 70, 87);
        THEME.field = rgb(19, 23, 31);
        THEME.field_stroke = rgb(76, 87, 108);
    } else {
        THEME.surface[SURFACE_TABS as usize] = rgb(230, 235, 244);
        THEME.surface[SURFACE_COLUMNS as usize] = rgb(236, 240, 248);
        THEME.surface[SURFACE_PAGE as usize] = rgb(245, 247, 251);
        THEME.surface[SURFACE_CARD as usize] = rgb(255, 255, 255);
        THEME.surface[SURFACE_INFO as usize] = rgb(228, 241, 255);
        THEME.surface[SURFACE_SUCCESS as usize] = rgb(223, 246, 221);
        THEME.surface[SURFACE_WARNING as usize] = rgb(255, 244, 206);
        THEME.surface[SURFACE_ERROR as usize] = rgb(253, 231, 233);
        THEME.severity[NOTICE_INFO as usize] = rgb(0, 95, 184);
        THEME.severity[NOTICE_SUCCESS as usize] = rgb(15, 123, 15);
        THEME.severity[NOTICE_WARNING as usize] = rgb(157, 93, 0);
        THEME.severity[NOTICE_ERROR as usize] = rgb(196, 43, 28);
        THEME.card_stroke = rgb(211, 220, 231);
        THEME.text = rgb(25, 35, 50);
        THEME.text_secondary = rgb(76, 91, 111);
        THEME.text_disabled = rgb(160, 160, 160);
        THEME.accent = rgb(41, 91, 213);
        THEME.accent_hot = rgb(30, 75, 192);
        THEME.accent_text = rgb(255, 255, 255);
        THEME.control = rgb(253, 253, 253);
        THEME.control_hot = rgb(246, 246, 246);
        THEME.control_pressed = rgb(240, 240, 240);
        THEME.control_stroke = rgb(208, 208, 208);
        THEME.field = rgb(255, 255, 255);
        THEME.field_stroke = rgb(160, 160, 160);
    }
    for i in 0..SURFACE_COUNT {
        if !SURFACE_BRUSHES[i as usize].is_null() {
            DeleteObject(SURFACE_BRUSHES[i as usize]);
        }
        SURFACE_BRUSHES[i as usize] = CreateSolidBrush(THEME.surface[i as usize]);
    }
    if !FIELD_BRUSH.is_null() {
        DeleteObject(FIELD_BRUSH);
    }
    FIELD_BRUSH = CreateSolidBrush(THEME.field);
    if !STROKE_BRUSH.is_null() {
        DeleteObject(STROKE_BRUSH);
    }
    STROKE_BRUSH = CreateSolidBrush(THEME.card_stroke);
    if let Some(set_mode) = SET_PREFERRED_APP_MODE {
        set_mode(if dark { 2 } else { 3 });
    }
    if let Some(flush) = FLUSH_MENU_THEMES {
        flush();
    }
}

pub(crate) unsafe fn ui_theme_scrollbars(window: *mut void) {
    let allow_dark = ALLOW_DARK_MODE_FOR_WINDOW;
    if let Some(allow) = allow_dark {
        allow(window, THEME.dark as i32);
    }
    SetWindowTheme(
        window,
        if THEME.dark && allow_dark.is_some() { w!("DarkMode_Explorer") } else { w!("Explorer") },
        null(),
    );
}

#[inline(never)]
unsafe fn create_control(
    class_name: *const u16,
    text: *const u16,
    style: u32,
    parent: *mut void,
    id: i32,
    font: i32,
    data: isize,
) -> *mut void {
    let control: *mut void = CreateWindowExW(
        0,
        class_name,
        text,
        (WS_CHILD | WS_VISIBLE) | style,
        0,
        0,
        0,
        0,
        parent,
        (id as isize) as *mut void,
        INSTANCE,
        null(),
    );
    SetWindowLongPtrW(control, GWLP_USERDATA, data);
    SendMessageW(control, WM_SETFONT, FONTS[font as usize] as usize, FALSE as isize);
    control
}

#[inline(never)]
pub(crate) unsafe fn ui_label(
    parent: *mut void,
    text: *const u16,
    font: i32,
    role: i32,
    surface: i32,
) -> *mut void {
    create_control(
        w!("STATIC"),
        text,
        (SS_LEFT | SS_NOPREFIX) | SS_EDITCONTROL,
        parent,
        0,
        font,
        control_data(TAG_LABEL, font, role, surface),
    )
}

#[inline(never)]
pub(crate) unsafe fn ui_button(parent: *mut void, id: i32, text: *const u16, kind: i32, surface: i32) -> *mut void {
    let style = WS_TABSTOP
        | (if matches!(kind, BUTTON_SWITCH | BUTTON_TABLE_SWITCH | BUTTON_CHECK) {
            BS_AUTOCHECKBOX
        } else {
            BS_PUSHBUTTON
        }) as u32;
    let font = match kind {
        BUTTON_UPDATES_TAB | BUTTON_SETTINGS_TAB => FONT_TAB,
        BUTTON_SCAN | BUTTON_INSTALL => FONT_STRONG,
        _ => FONT_BODY,
    };
    create_control(w!("BUTTON"), text, style, parent, id, font, control_data(TAG_BUTTON, font, kind, surface))
}

#[inline(never)]
pub(crate) unsafe fn ui_edit(parent: *mut void, id: i32, password: bool, placeholder: *const u16) -> *mut void {
    let edit: *mut void = create_control(
        w!("EDIT"),
        w!(""),
        (WS_TABSTOP | ES_AUTOHSCROLL as u32) | (if password { ES_PASSWORD } else { 0 }) as u32,
        parent,
        id,
        FONT_BODY,
        control_data(TAG_EDIT, FONT_BODY, 0, SURFACE_CARD),
    );
    SendMessageW(edit, EM_SETLIMITTEXT, if password { KEYN } else { URLN } - 1, 0);
    if !placeholder.is_null() {
        SendMessageW(edit, EM_SETCUEBANNER, TRUE as usize, placeholder as isize);
    }
    edit
}

unsafe fn theme_combo(combo: *mut void) {
    let mut info: COMBOBOXINFO = COMBOBOXINFO { cbSize: size_of::<COMBOBOXINFO>() as u32, ..zeroed() };
    let allow_dark = ALLOW_DARK_MODE_FOR_WINDOW;
    if let Some(allow) = allow_dark {
        allow(combo, THEME.dark as i32);
    }
    SetWindowTheme(combo, if THEME.dark && allow_dark.is_some() { w!("DarkMode_CFD") } else { w!("CFD") }, null());
    if (GetComboBoxInfo(combo, &raw mut info) != 0) && !info.hwndList.is_null() {
        ui_theme_scrollbars(info.hwndList);
    }
    SendMessageW(combo, CB_SETITEMHEIGHT, usize::MAX, ui_px(24) as isize);
    SendMessageW(combo, CB_SETITEMHEIGHT, 0, ui_px(26) as isize);
}

// The rows are drawn by ui_on_draw_item. Windows would paint the selected row of a dark list in the system
// highlight colours, which on some versions is white text on white.
#[inline(never)]
pub(crate) unsafe fn ui_combo(parent: *mut void, id: i32) -> *mut void {
    let combo: *mut void = create_control(
        w!("COMBOBOX"),
        w!(""),
        (((WS_TABSTOP | WS_VSCROLL) | CBS_DROPDOWNLIST as u32) | CBS_HASSTRINGS as u32) | CBS_OWNERDRAWFIXED as u32,
        parent,
        id,
        FONT_BODY,
        control_data(TAG_COMBO, FONT_BODY, 0, SURFACE_CARD),
    );
    theme_combo(combo);
    combo
}

pub(crate) unsafe fn ui_spinner(parent: *mut void, surface: i32) -> *mut void {
    let spinner: *mut void =
        create_control(w!("McuSpinner"), w!(""), 0, parent, 0, FONT_BODY, control_data(TAG_SPINNER, 0, 0, surface));
    ShowWindow(spinner, SW_HIDE);
    spinner
}

#[inline(never)]
pub(crate) unsafe fn ui_spinner_set(spinner: *mut void, active: bool) {
    let was_active: bool = GetWindowLongPtrW(spinner, size_of::<isize>() as i32) != 0;
    if was_active == active {
        return;
    }
    SetWindowLongPtrW(spinner, size_of::<isize>() as i32, active as isize);
    if active {
        SetTimer(spinner, 1, 30, None);
    } else {
        KillTimer(spinner, 1);
    }
    ShowWindow(spinner, if active { SW_SHOWNA } else { SW_HIDE });
}

#[inline(never)]
pub(crate) unsafe fn ui_set_surface(control: *mut void, surface: i32) {
    let data: isize = GetWindowLongPtrW(control, GWLP_USERDATA);
    if data_surface(data) == surface {
        return;
    }
    SetWindowLongPtrW(control, GWLP_USERDATA, (data & !0xFFisize) | surface as isize);
    InvalidateRect(control, null(), TRUE);
}

#[inline(never)]
pub(crate) unsafe fn ui_set_selected(tab: *mut void, selected: bool) {
    let data: isize = GetWindowLongPtrW(tab, GWLP_USERDATA);
    SetWindowLongPtrW(tab, GWLP_USERDATA, if selected { data | FLAG_SELECTED } else { data & !FLAG_SELECTED });
    InvalidateRect(tab, null(), TRUE);
}

// The low 32 bits hold the control tags. Pack the last text measurement into
// the unused high half, so it disappears with the label or button.
unsafe fn forget_measurement(control: *mut void, data: isize) {
    if ((data as usize) >> 32) != 0 {
        SetWindowLongPtrW(control, GWLP_USERDATA, (data as u32) as isize);
    }
}

// Most labels fit in one GetWindowTextW call. Ask for the exact size only
// when the buffer filled up, so a long status message is never truncated.
unsafe fn control_text(control: *mut void, stack: &mut [u16; 512]) -> (*mut u16, i32) {
    let n = GetWindowTextW(control, stack.as_mut_ptr(), stack.len() as i32);
    if n < stack.len() as i32 - 1 {
        return (stack.as_mut_ptr(), n);
    }
    let n = GetWindowTextLengthW(control);
    if n < stack.len() as i32 {
        return (stack.as_mut_ptr(), stack.len() as i32 - 1);
    }
    let text = xmalloc::<u16>((n as usize + 1) * size_of::<u16>());
    (text, GetWindowTextW(control, text, n.saturating_add(1)))
}

#[inline(never)]
pub(crate) unsafe fn ui_set_text(control: *mut void, text: *const u16) -> bool {
    let mut stack = [0; 512];
    let (current, _) = control_text(control, &mut stack);
    let changed = wide_cmp(current, text) != 0;
    if current != stack.as_mut_ptr() {
        release(current);
    }
    if changed {
        forget_measurement(control, GetWindowLongPtrW(control, GWLP_USERDATA));
        SetWindowTextW(control, text);
    }
    changed
}

#[inline(never)]
pub(crate) unsafe fn ui_add_tooltip(control: *mut void, text: *const u16) {
    if TOOLTIPS.is_null() {
        TOOLTIPS = CreateWindowExW(
            WS_EX_TOPMOST,
            TOOLTIPS_CLASSW,
            null(),
            (WS_POPUP | TTS_NOPREFIX) | TTS_ALWAYSTIP,
            CW_USEDEFAULT,
            CW_USEDEFAULT,
            CW_USEDEFAULT,
            CW_USEDEFAULT,
            GetAncestor(control, GA_ROOT),
            null_mut(),
            INSTANCE,
            null(),
        );
        SendMessageW(TOOLTIPS, TTM_SETMAXTIPWIDTH, 0, ui_px(340) as isize);
        ui_theme_scrollbars(TOOLTIPS);
        SendMessageW(TOOLTIPS, TTM_SETDELAYTIME, TTDT_AUTOPOP as usize, 20000);
    }
    let mut tool: TTTOOLINFOW = TTTOOLINFOW { cbSize: size_of::<TTTOOLINFOW>() as u32, ..zeroed() };
    tool.uFlags = TTF_IDISHWND | TTF_SUBCLASS;
    tool.hwnd = GetParent(control);
    tool.uId = control as usize;
    tool.lpszText = text as *mut u16;
    SendMessageW(TOOLTIPS, TTM_ADDTOOLW, 0, (&raw mut tool) as isize);
}

unsafe extern "system" fn refresh_control(control: *mut void, _unused: isize) -> i32 {
    let data: isize = GetWindowLongPtrW(control, GWLP_USERDATA);
    match data & TAG_MASK {
        TAG_LABEL | TAG_BUTTON | TAG_EDIT => {
            forget_measurement(control, data);
            SendMessageW(control, WM_SETFONT, FONTS[data_font(data) as usize] as usize, FALSE as isize);
        }
        TAG_COMBO => {
            SendMessageW(control, WM_SETFONT, FONTS[FONT_BODY as usize] as usize, FALSE as isize);
            theme_combo(control);
        }
        _ => {}
    }
    TRUE
}

pub(crate) unsafe fn ui_refresh_controls(root: *mut void) {
    clear_switch_images();
    EnumChildWindows(root, Some(refresh_control), 0);
    if !TOOLTIPS.is_null() {
        ui_theme_scrollbars(TOOLTIPS);
    }
    RedrawWindow(root, null(), null_mut(), ((RDW_INVALIDATE | RDW_ERASE) | RDW_ALLCHILDREN) | RDW_FRAME);
}

// A zero constraint means a single line. For wrapped labels we cache the
// requested width and the resulting height. Large sizes use GDI every time.
unsafe fn measure_text(control: *mut void, width: i32) -> SIZE {
    let data: usize = GetWindowLongPtrW(control, GWLP_USERDATA) as usize;
    let cacheable: bool =
        ((data & TAG_MASK as usize) == TAG_LABEL as usize) || ((data & TAG_MASK as usize) == TAG_BUTTON as usize);
    let mut packed: u32 = (data >> 32) as u32;
    if (cacheable && (packed != 0))
        && if (packed >> 31) != 0 { width == 0 } else { low_word(packed as usize) == width }
    {
        let size: SIZE = SIZE { cx: low_word(packed as usize), cy: (high_word(packed as usize) & 0x7fff) };
        return size;
    }
    let mut stack = [0; 512];
    let (text, length) = control_text(control, &mut stack);
    let mut rect: RECT = RECT { left: 0, top: 0, right: width, bottom: 0 };
    let mut height: i32 = 0;
    if (length != 0) || (width == 0) {
        let dc = if MEASURE_DC.is_null() { GetDC(control) } else { MEASURE_DC };
        let font = if cacheable {
            FONTS[data_font(data as isize) as usize]
        } else {
            SendMessageW(control, WM_GETFONT, 0, 0) as *mut void
        };
        let previous = SelectObject(dc, font);
        height = DrawTextW(
            dc,
            if length != 0 { text } else { w!(" ") },
            if length != 0 { length } else { 1 },
            &raw mut rect,
            (DT_CALCRECT | DT_NOPREFIX) | if width != 0 { DT_WORDBREAK | DT_EDITCONTROL } else { DT_SINGLELINE },
        );
        SelectObject(dc, previous);
        if MEASURE_DC.is_null() {
            ReleaseDC(control, dc);
        }
    }
    if text != stack.as_mut_ptr() {
        release(text);
    }
    let size: SIZE = SIZE {
        cx: if width != 0 {
            width
        } else {
            if length != 0 {
                rect.right
            } else {
                0
            }
        },
        cy: rect.bottom,
    };
    if ((((cacheable && ((height != 0) || ((length == 0) && (width != 0)))) && (size.cx >= 0))
        && (size.cx <= 65535))
        && (size.cy >= 0))
        && (size.cy <= 32767)
    {
        packed = (make_long(size.cx, size.cy) | (if width != 0 { 0 } else { 0x8000_0000u32 }) as isize) as u32;
        SetWindowLongPtrW(control, GWLP_USERDATA, ((data as u32) as usize | ((packed as usize) << 32)) as isize);
    }
    size
}

pub(crate) unsafe fn ui_text_height(control: *mut void, width: i32) -> i32 {
    measure_text(control, if width > 1 { width } else { 1 }).cy
}

pub(crate) unsafe fn ui_text_size(control: *mut void) -> SIZE {
    measure_text(control, 0)
}

unsafe fn argb(color: u32) -> u32 {
    ((0xFF000000 | ((red(color) as u32) << 16)) | ((green(color) as u32) << 8)) | blue(color) as u32
}

unsafe fn begin_shapes(dc: *mut void) -> *mut GpGraphics {
    let mut graphics: *mut GpGraphics = null_mut();
    if GdipCreateFromHDC(dc, &raw mut graphics) != 0 {
        return null_mut();
    }
    GdipSetSmoothingMode(graphics, SMOOTHING_ANTIALIAS);
    GdipSetPixelOffsetMode(graphics, PIXEL_OFFSET_HALF);
    graphics
}

unsafe fn round_pen(color: u32, width: f32) -> *mut GpPen {
    let mut pen: *mut GpPen = null_mut();
    GdipCreatePen1(argb(color), width, UNIT_PIXEL, &raw mut pen);
    GdipSetPenStartCap(pen, CAP_ROUND);
    GdipSetPenEndCap(pen, CAP_ROUND);
    GdipSetPenLineJoin(pen, JOIN_ROUND);
    pen
}

unsafe fn round_path(x: f32, y: f32, width: f32, height: f32, radius: f32) -> *mut GpPath {
    let mut path: *mut GpPath = null_mut();
    let mut d: f32 = radius * 2.0;
    if d > width {
        d = width;
    }
    if d > height {
        d = height;
    }
    if d < 1.0 {
        d = 1.0;
    }
    GdipCreatePath(0, &raw mut path);
    GdipAddPathArc(path, x, y, d, d, 180.0, 90.0);
    GdipAddPathArc(path, (x + width) - d, y, d, d, 270.0, 90.0);
    GdipAddPathArc(path, (x + width) - d, (y + height) - d, d, d, 0.0, 90.0);
    GdipAddPathArc(path, x, (y + height) - d, d, d, 90.0, 90.0);
    GdipClosePathFigure(path);
    path
}

pub(crate) unsafe fn ui_round_rect(
    dc: *mut void,
    rect: *const RECT,
    radius: i32,
    fill: u32,
    stroke: u32,
    has_stroke: bool,
) {
    let graphics: *mut GpGraphics = begin_shapes(dc);
    if graphics.is_null() {
        return;
    }
    let inset: f32 = if has_stroke { 0.5 } else { 0.0 };
    let path: *mut GpPath = round_path(
        (*rect).left as f32 + inset,
        (*rect).top as f32 + inset,
        ((*rect).right - (*rect).left) as f32 - (inset * 2.0),
        ((*rect).bottom - (*rect).top) as f32 - (inset * 2.0),
        radius as f32,
    );
    let mut brush: *mut GpBrush = null_mut();
    GdipCreateSolidFill(argb(fill), (&raw mut brush).cast::<*mut GpSolidFill>());
    GdipFillPath(graphics, brush, path);
    GdipDeleteBrush(brush);
    if has_stroke {
        let mut pen: *mut GpPen = null_mut();
        GdipCreatePen1(argb(stroke), 1.0, UNIT_PIXEL, &raw mut pen);
        GdipDrawPath(graphics, pen, path);
        GdipDeletePen(pen);
    }
    GdipDeletePath(path);
    GdipDeleteGraphics(graphics);
}

pub(crate) unsafe fn ui_circle(dc: *mut void, x: i32, y: i32, diameter: i32, color: u32) {
    let graphics: *mut GpGraphics = begin_shapes(dc);
    let mut brush: *mut GpBrush = null_mut();
    if graphics.is_null() {
        return;
    }
    GdipCreateSolidFill(argb(color), (&raw mut brush).cast::<*mut GpSolidFill>());
    GdipFillEllipse(graphics, brush, x as f32, y as f32, diameter as f32, diameter as f32);
    GdipDeleteBrush(brush);
    GdipDeleteGraphics(graphics);
}

unsafe fn draw_lines(
    graphics: *mut GpGraphics,
    pen: *mut GpPen,
    x: f32,
    y: f32,
    scale: f32,
    points: *const f32,
    count: i32,
) {
    let mut scaled: [PointF; 8] = zeroed();
    {
        let mut i: i32 = 0;
        while (i < count) && (i < 8) {
            scaled[i as usize].X = x + (*points.add((i * 2) as usize) * scale);
            scaled[i as usize].Y = y + (*points.add(((i * 2) + 1) as usize) * scale);
            i += 1;
        }
    }
    GdipDrawLines(graphics, pen, scaled.as_ptr(), count);
}

pub(crate) unsafe fn ui_severity_icon(dc: *mut void, x: i32, y: i32, size: i32, severity: i32) {
    const INFO_LINE: [f32; 4] = [0.5, 0.46, 0.5, 0.72];
    const INFO_DOT: [f32; 4] = [0.5, 0.29, 0.5, 0.30];
    const WARNING_LINE: [f32; 4] = [0.5, 0.27, 0.5, 0.55];
    const WARNING_DOT: [f32; 4] = [0.5, 0.72, 0.5, 0.73];
    const CHECK: [f32; 6] = [0.29, 0.52, 0.44, 0.67, 0.72, 0.36];
    const CROSS_A: [f32; 4] = [0.34, 0.34, 0.66, 0.66];
    const CROSS_B: [f32; 4] = [0.66, 0.34, 0.34, 0.66];
    let graphics: *mut GpGraphics = begin_shapes(dc);
    if graphics.is_null() {
        return;
    }
    let mut brush: *mut GpBrush = null_mut();
    GdipCreateSolidFill(argb(THEME.severity[severity as usize]), (&raw mut brush).cast::<*mut GpSolidFill>());
    GdipFillEllipse(graphics, brush, x as f32, y as f32, size as f32, size as f32);
    GdipDeleteBrush(brush);
    let pen: *mut GpPen = round_pen(if THEME.dark { rgb(0, 0, 0) } else { rgb(255, 255, 255) }, size as f32 * 0.11);
    let fx: f32 = x as f32;
    let fy: f32 = y as f32;
    let scale: f32 = size as f32;
    match severity {
        NOTICE_INFO => {
            draw_lines(graphics, pen, fx, fy, scale, INFO_LINE.as_ptr(), 2);
            draw_lines(graphics, pen, fx, fy, scale, INFO_DOT.as_ptr(), 2);
        }
        NOTICE_WARNING => {
            draw_lines(graphics, pen, fx, fy, scale, WARNING_LINE.as_ptr(), 2);
            draw_lines(graphics, pen, fx, fy, scale, WARNING_DOT.as_ptr(), 2);
        }
        NOTICE_SUCCESS => {
            draw_lines(graphics, pen, fx, fy, scale, CHECK.as_ptr(), 3);
        }
        _ => {
            draw_lines(graphics, pen, fx, fy, scale, CROSS_A.as_ptr(), 2);
            draw_lines(graphics, pen, fx, fy, scale, CROSS_B.as_ptr(), 2);
        }
    }
    GdipDeletePen(pen);
    GdipDeleteGraphics(graphics);
}

// The app logo, drawn as shapes on a 100x100 grid (same design as Assets\Logo.svg).
pub(crate) unsafe fn ui_logo(dc: *mut void, x: i32, y: i32, size: i32) {
    const SHAFT: [f32; 4] = [74.0, 84.0, 74.0, 64.0];
    const HEAD: [f32; 6] = [66.0, 72.0, 74.0, 64.0, 82.0, 72.0];
    let graphics: *mut GpGraphics = begin_shapes(dc);
    if graphics.is_null() {
        return;
    }
    let fx: f32 = x as f32;
    let fy: f32 = y as f32;
    let scale: f32 = size as f32 / 100.0;
    let mut brush: *mut GpBrush = null_mut();
    let mut pen: *mut GpPen;
    let path: *mut GpPath = round_path(fx, fy, size as f32, size as f32, 22.0 * scale);
    GdipCreateSolidFill(argb(rgb(0x1E, 0x29, 0x3B)), (&raw mut brush).cast::<*mut GpSolidFill>());
    GdipFillPath(graphics, brush, path);
    GdipDeleteBrush(brush);
    GdipDeletePath(path);
    let triangle: [PointF; 3] = [
        PointF { X: (fx + (30.0 * scale)), Y: (fy + (24.0 * scale)) },
        PointF { X: (fx + (30.0 * scale)), Y: (fy + (72.0 * scale)) },
        PointF { X: (fx + (70.0 * scale)), Y: (fy + (48.0 * scale)) },
    ];
    GdipCreateSolidFill(argb(rgb(0xF5, 0x9E, 0x0B)), (&raw mut brush).cast::<*mut GpSolidFill>());
    GdipFillPolygon(graphics, brush, triangle.as_ptr(), 3, 0);
    GdipDeleteBrush(brush);
    pen = round_pen(rgb(0xF5, 0x9E, 0x0B), 8.0 * scale);
    GdipDrawPolygon(graphics, pen, triangle.as_ptr(), 3);
    GdipDeletePen(pen);
    GdipCreateSolidFill(argb(rgb(0x22, 0xC5, 0x5E)), (&raw mut brush).cast::<*mut GpSolidFill>());
    GdipFillEllipse(graphics, brush, fx + (54.0 * scale), fy + (54.0 * scale), 40.0 * scale, 40.0 * scale);
    GdipDeleteBrush(brush);
    pen = round_pen(rgb(0x1E, 0x29, 0x3B), 5.0 * scale);
    GdipDrawEllipse(graphics, pen, fx + (54.0 * scale), fy + (54.0 * scale), 40.0 * scale, 40.0 * scale);
    GdipDeletePen(pen);
    pen = round_pen(rgb(255, 255, 255), 5.0 * scale);
    draw_lines(graphics, pen, fx, fy, scale, SHAFT.as_ptr(), 2);
    draw_lines(graphics, pen, fx, fy, scale, HEAD.as_ptr(), 3);
    GdipDeletePen(pen);
    GdipDeleteGraphics(graphics);
}

pub(crate) unsafe fn ui_on_ctlcolor(message: u32, dc: *mut void, control: *mut void) -> isize {
    let data: isize = GetWindowLongPtrW(control, GWLP_USERDATA);
    let tag: isize = data & TAG_MASK;
    if (message == WM_CTLCOLORSTATIC) && (tag == TAG_LABEL) {
        let surface: i32 = data_surface(data);
        SetTextColor(dc, if data_detail(data) == TEXT_SECONDARY { THEME.text_secondary } else { THEME.text });
        SetBkColor(dc, THEME.surface[surface as usize]);
        return SURFACE_BRUSHES[surface as usize] as isize;
    }
    if ((message == WM_CTLCOLOREDIT) || (message == WM_CTLCOLORLISTBOX)) || (tag == TAG_EDIT) {
        // A disabled edit box asks with WM_CTLCOLORSTATIC, and Windows greys its text by itself.
        SetTextColor(dc, THEME.text);
        SetBkColor(dc, THEME.field);
        return FIELD_BRUSH as isize;
    }
    SetTextColor(dc, THEME.text);
    SetBkColor(dc, THEME.surface[SURFACE_PAGE as usize]);
    SURFACE_BRUSHES[SURFACE_PAGE as usize] as isize
}

unsafe fn blend(from: u32, to: u32, percent: i32) -> u32 {
    rgb(
        red(from) + (((red(to) - red(from)) * percent) / 100),
        green(from) + (((green(to) - green(from)) * percent) / 100),
        blue(from) + (((blue(to) - blue(from)) * percent) / 100),
    )
}

// Draws one row of a drop-down list, or the chosen item shown in the closed box.
pub(crate) unsafe fn ui_on_draw_item(item: *const DRAWITEMSTRUCT) -> bool {
    if ((*item).CtlType != ODT_COMBOBOX)
        || ((GetWindowLongPtrW((*item).hwndItem, GWLP_USERDATA) & TAG_MASK) != TAG_COMBO)
    {
        return false;
    }
    let mut text: [u16; 128] = [0; 128];
    let mut rect: RECT = (*item).rcItem;
    let in_box: bool = ((*item).itemState & ODS_COMBOBOXEDIT) != 0;
    let selected: bool = ((*item).itemState & ODS_SELECTED) != 0;
    if ((*item).itemID != u32::MAX)
        && ((SendMessageW((*item).hwndItem, CB_GETLBTEXTLEN, (*item).itemID as usize, 0)) < 128isize)
    {
        SendMessageW((*item).hwndItem, CB_GETLBTEXT, (*item).itemID as usize, text.as_mut_ptr() as isize);
    }
    let previous: *mut void = SelectObject((*item).hDC, FONTS[FONT_BODY as usize]);
    SetBkMode((*item).hDC, TRANSPARENT as i32);
    if in_box {
        // The themed box has already painted its own background, which changes as it is pointed at or pressed.
        rect.left += ui_px(3);
        SetTextColor(
            (*item).hDC,
            if ((*item).itemState & ODS_DISABLED) != 0 { THEME.text_disabled } else { THEME.text },
        );
    } else {
        FillRect((*item).hDC, &raw mut rect, FIELD_BRUSH);
        if selected {
            let mut highlight: RECT = RECT {
                left: (rect.left + ui_px(3)),
                top: (rect.top + ui_px(1)),
                right: (rect.right - ui_px(3)),
                bottom: (rect.bottom - ui_px(1)),
            };
            let mut mark: RECT = RECT {
                left: highlight.left,
                top: (rect.top + ui_px(6)),
                right: (highlight.left + ui_px(3)),
                bottom: (rect.bottom - ui_px(6)),
            };
            ui_round_rect((*item).hDC, &raw mut highlight, ui_px(4), blend(THEME.field, THEME.text, 14), 0, false);
            ui_round_rect((*item).hDC, &raw mut mark, ui_px(2), THEME.accent, 0, false);
        }
        rect.left += ui_px(12);
        SetTextColor((*item).hDC, THEME.text);
    }
    DrawTextW(
        (*item).hDC,
        text.as_ptr(),
        -1,
        &raw mut rect,
        (((DT_LEFT | DT_VCENTER) | DT_SINGLELINE) | DT_NOPREFIX) | DT_END_ELLIPSIS,
    );
    SelectObject((*item).hDC, previous);
    true
}

pub(crate) unsafe fn draw_symbol(dc: *mut void, mut rect: RECT, symbol: *const u16, color: u32, font: i32) {
    let old = SelectObject(dc, FONTS[font as usize]);
    SetBkMode(dc, TRANSPARENT as i32);
    SetTextColor(dc, color);
    DrawTextW(dc, symbol, 1, &raw mut rect, DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);
    SelectObject(dc, old);
}

pub(crate) unsafe fn ui_program_icon(dc: *mut void, rect: RECT, id: i32) {
    // Windows media symbols, in the same order as the monitored applications.
    let (symbol, tint) = match id {
        APP_PLEX => (w!("\u{E768}"), rgb(246, 166, 36)),
        APP_SABNZBD => (w!("\u{E896}"), rgb(52, 201, 156)),
        APP_RADARR => (w!("\u{E8B2}"), rgb(250, 202, 76)),
        APP_SONARR => (w!("\u{E7F4}"), rgb(77, 193, 255)),
        _ => (w!("\u{E734}"), rgb(185, 149, 255)),
    };
    let fill = blend(THEME.surface[SURFACE_CARD as usize], tint, 14);
    ui_round_rect(dc, &rect, ui_px(9), fill, 0, false);
    draw_symbol(dc, rect, symbol, if THEME.dark { tint } else { blend(tint, THEME.text, 46) }, FONT_PROGRAM_SYMBOL);
}

unsafe fn draw_icon_button(dc: *mut void, rect: RECT, text: *const u16, kind: i32, color: u32) {
    let symbol = match kind {
        BUTTON_UPDATES_TAB => w!("\u{E895}"),
        BUTTON_SETTINGS_TAB => w!("\u{E713}"),
        BUTTON_SCAN => w!("\u{E721}"),
        BUTTON_INSTALL => w!("\u{E896}"),
        _ => w!("\u{E838}"),
    };
    let mut extent: SIZE = zeroed();
    GetTextExtentPoint32W(dc, text, wide_len(text) as i32, &raw mut extent);
    let icon = ui_px(18);
    let gap = ui_px(8);
    let left = (rect.right - extent.cx - icon - gap) / 2;
    draw_symbol(dc, RECT { left, right: left + icon, ..rect }, symbol, color, FONT_SYMBOL);
    let mut label = RECT { left: left + icon + gap, ..rect };
    SetTextColor(dc, color);
    DrawTextW(dc, text, -1, &raw mut label, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);
}

unsafe fn draw_button(button: *mut void, target: *mut void, state: u32, data: isize) {
    const CHECK: [f32; 6] = [0.26, 0.52, 0.42, 0.68, 0.75, 0.32];
    let mut rect: RECT = zeroed();
    let mut text: [u16; 256] = [0; 256];
    GetClientRect(button, &raw mut rect);
    let width: i32 = rect.right;
    let height: i32 = rect.bottom;
    if (width <= 0) || (height <= 0) {
        return;
    }
    let kind: i32 = data_detail(data);
    let disabled: bool = ((state & CDIS_DISABLED) != 0) || (IsWindowEnabled(button) == 0);
    let hot: bool = ((state & CDIS_HOT) != 0) && !disabled;
    let pressed: bool = ((state & CDIS_SELECTED) != 0) && !disabled;
    let checked: bool = SendMessageW(button, BM_GETCHECK, 0, 0) == BST_CHECKED as isize;
    let focused: bool = ((state & CDIS_FOCUS) != 0)
        && ((SendMessageW(button, WM_QUERYUISTATE, 0, 0) & UISF_HIDEFOCUS as isize) == 0);
    let mut image: *mut SwitchImage = null_mut();
    if kind == BUTTON_TABLE_SWITCH
        && state & (CDIS_HOT | CDIS_FOCUS | CDIS_SELECTED) == 0
        && width <= 512
        && height <= 128
    {
        image = &raw mut SWITCH_IMAGES[disabled as usize][checked as usize];
        if ((!(*image).dc.is_null() && ((*image).width == width)) && ((*image).height == height))
            && (BitBlt(target, 0, 0, width, height, (*image).dc, 0, 0, SRCCOPY) != 0)
        {
            return;
        }
    }
    let dc: *mut void = CreateCompatibleDC(target);
    if dc.is_null() {
        return;
    }
    let bitmap: *mut void = CreateCompatibleBitmap(target, width, height);
    let old_bitmap: *mut void = if !bitmap.is_null() { SelectObject(dc, bitmap) } else { null_mut() };
    if old_bitmap.is_null() {
        if !bitmap.is_null() {
            DeleteObject(bitmap);
        }
        DeleteDC(dc);
        return;
    }
    let old_font: *mut void = SelectObject(dc, FONTS[data_font(data) as usize]);
    let text_color: u32 = if disabled { THEME.text_disabled } else { THEME.text };
    GetWindowTextW(button, text.as_mut_ptr(), 256);
    FillRect(dc, &raw mut rect, SURFACE_BRUSHES[data_surface(data) as usize]);
    SetBkMode(dc, TRANSPARENT as i32);
    'case1: {
        match kind {
            BUTTON_STANDARD | BUTTON_ACCENT | BUTTON_SCAN | BUTTON_INSTALL | BUTTON_LOGS => {
                let primary = matches!(kind, BUTTON_ACCENT | BUTTON_INSTALL) && !disabled;
                let fill = if primary {
                    if pressed || hot {
                        THEME.accent_hot
                    } else {
                        THEME.accent
                    }
                } else if pressed {
                    THEME.control_pressed
                } else if hot {
                    THEME.control_hot
                } else {
                    THEME.control
                };
                let color = if primary { THEME.accent_text } else { text_color };
                if kind != BUTTON_LOGS || hot || pressed {
                    ui_round_rect(dc, &rect, ui_px(7), fill, THEME.control_stroke, !primary && kind != BUTTON_LOGS);
                }
                if matches!(kind, BUTTON_SCAN | BUTTON_INSTALL | BUTTON_LOGS) {
                    draw_icon_button(
                        dc,
                        rect,
                        text.as_ptr(),
                        kind,
                        if kind == BUTTON_LOGS { THEME.severity[NOTICE_INFO as usize] } else { color },
                    );
                } else {
                    SetTextColor(dc, color);
                    DrawTextW(
                        dc,
                        text.as_ptr(),
                        -1,
                        &raw mut rect,
                        DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX,
                    );
                }
            }
            BUTTON_SWITCH | BUTTON_TABLE_SWITCH => {
                let compact = kind == BUTTON_TABLE_SWITCH;
                let w = ui_px(38);
                let h = ui_px(21);
                let left = if compact { (width - w) / 2 } else { 0 };
                let top = (height - h) / 2;
                let track = RECT { left, top, right: left + w, bottom: top + h };
                let surface = THEME.surface[data_surface(data) as usize];
                let fill = if checked {
                    if hot || pressed {
                        THEME.accent_hot
                    } else {
                        THEME.accent
                    }
                } else {
                    blend(surface, THEME.text_secondary, if hot || pressed { 62 } else { 43 })
                };
                let knob = h - 2 * ui_px(if pressed { 2 } else { 3 });
                let inset = (h - knob) / 2;
                let knob_x = if checked { track.right - inset - knob } else { left + inset };
                ui_round_rect(dc, &track, h / 2, if disabled { blend(surface, fill, 58) } else { fill }, 0, false);
                ui_circle(
                    dc,
                    knob_x,
                    top + inset,
                    knob,
                    if disabled { THEME.text_disabled } else { THEME.accent_text },
                );
                if !compact {
                    let mut label = RECT { left: track.right + ui_px(10), ..rect };
                    SetTextColor(dc, text_color);
                    DrawTextW(
                        dc,
                        if checked { w!("On") } else { w!("Off") },
                        -1,
                        &raw mut label,
                        DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX,
                    );
                }
            }
            BUTTON_CHECK => {
                let size = ui_px(20);
                let mut box_value: RECT = RECT {
                    left: 0,
                    top: ((height - size) / 2),
                    right: size,
                    bottom: (((height - size) / 2) + size),
                };
                if checked {
                    ui_round_rect(
                        dc,
                        &raw mut box_value,
                        ui_px(4),
                        if disabled {
                            THEME.text_disabled
                        } else {
                            if hot {
                                THEME.accent_hot
                            } else {
                                THEME.accent
                            }
                        },
                        0,
                        false,
                    );
                    let graphics: *mut GpGraphics = begin_shapes(dc);
                    if !graphics.is_null() {
                        let pen: *mut GpPen = round_pen(THEME.accent_text, size as f32 * 0.1);
                        draw_lines(
                            graphics,
                            pen,
                            box_value.left as f32,
                            box_value.top as f32,
                            size as f32,
                            CHECK.as_ptr(),
                            3,
                        );
                        GdipDeletePen(pen);
                        GdipDeleteGraphics(graphics);
                    }
                } else {
                    ui_round_rect(
                        dc,
                        &raw mut box_value,
                        ui_px(4),
                        if hot { THEME.control_hot } else { THEME.field },
                        if disabled { THEME.text_disabled } else { THEME.text_secondary },
                        true,
                    );
                }
                let mut label: RECT =
                    RECT { left: (box_value.right + ui_px(8)), top: 0, right: width, bottom: height };
                SetTextColor(dc, text_color);
                DrawTextW(
                    dc,
                    text.as_ptr(),
                    -1,
                    &raw mut label,
                    (((DT_LEFT | DT_VCENTER) | DT_SINGLELINE) | DT_NOPREFIX) | DT_END_ELLIPSIS,
                );
                break 'case1;
            }
            BUTTON_UPDATES_TAB | BUTTON_SETTINGS_TAB => {
                let selected = data & FLAG_SELECTED != 0;
                if selected || hot || pressed {
                    let fill = if selected {
                        if pressed || hot {
                            THEME.accent_hot
                        } else {
                            THEME.accent
                        }
                    } else {
                        THEME.control_hot
                    };
                    ui_round_rect(dc, &rect, ui_px(8), fill, 0, false);
                }
                let color = if selected {
                    THEME.accent_text
                } else if hot {
                    THEME.text
                } else {
                    THEME.text_secondary
                };
                draw_icon_button(dc, rect, text.as_ptr(), kind, color);
            }
            _ => {}
        }
    }
    if focused {
        let graphics: *mut GpGraphics = begin_shapes(dc);
        if !graphics.is_null() {
            let is_tab = matches!(kind, BUTTON_UPDATES_TAB | BUTTON_SETTINGS_TAB);
            let inset = if is_tab { ui_px(4) as f32 } else { 1.0 };
            let path =
                round_path(inset, inset, width as f32 - 2.0 * inset, height as f32 - 2.0 * inset, ui_px(5) as f32);
            let pen: *mut GpPen = round_pen(THEME.text, if ui_px(2) as f32 > 2.0 { 2.0 } else { ui_px(2) as f32 });
            GdipDrawPath(graphics, pen, path);
            GdipDeletePen(pen);
            GdipDeletePath(path);
            GdipDeleteGraphics(graphics);
        }
    }
    let drawn: i32 = BitBlt(target, 0, 0, width, height, dc, 0, 0, SRCCOPY);
    SelectObject(dc, old_font);
    if (((drawn != 0) && !image.is_null()) && (*image).dc.is_null()) && !old_font.is_null() {
        *image = SwitchImage { dc, bitmap, previous: old_bitmap, width, height };
        return;
    }
    SelectObject(dc, old_bitmap);
    DeleteObject(bitmap);
    DeleteDC(dc);
}

pub(crate) unsafe fn ui_on_notify(header: *const NMHDR, result: *mut isize) -> bool {
    if (*header).code != NM_CUSTOMDRAW {
        return false;
    }
    let data: isize = GetWindowLongPtrW((*header).hwndFrom, GWLP_USERDATA);
    if (data & TAG_MASK) != TAG_BUTTON {
        return false;
    }
    let draw: *const NMCUSTOMDRAW = header.cast::<NMCUSTOMDRAW>();
    if ((*draw).dwDrawStage != CDDS_PREERASE) && ((*draw).dwDrawStage != CDDS_PREPAINT) {
        return false;
    }
    // Returning CDRF_SKIPDEFAULT from CDDS_PREERASE ends button painting here, so draw the whole button now.
    draw_button((*header).hwndFrom, (*draw).hdc, (*draw).uItemState, data);
    *result = CDRF_SKIPDEFAULT as isize;
    true
}

unsafe extern "system" fn spinner_proc(window: *mut void, message: u32, wparam: usize, lparam: isize) -> isize {
    match message {
        WM_TIMER => {
            SetWindowLongPtrW(window, 0, (GetWindowLongPtrW(window, 0) + 14) % 360);
            InvalidateRect(window, null(), FALSE);
            return 0;
        }
        WM_ERASEBKGND => {
            return 1;
        }
        WM_PAINT => {
            let mut paint: PAINTSTRUCT = zeroed();
            let mut rect: RECT = zeroed();
            let target: *mut void = BeginPaint(window, &raw mut paint);
            GetClientRect(window, &raw mut rect);
            let dc: *mut void = CreateCompatibleDC(target);
            let bitmap: *mut void = CreateCompatibleBitmap(target, rect.right, rect.bottom);
            let previous: *mut void = SelectObject(dc, bitmap);
            FillRect(
                dc,
                &raw mut rect,
                SURFACE_BRUSHES[data_surface(GetWindowLongPtrW(window, GWLP_USERDATA)) as usize],
            );
            let graphics: *mut GpGraphics = begin_shapes(dc);
            if !graphics.is_null() {
                let stroke: f32 = rect.right as f32 * 0.14;
                let pen: *mut GpPen = round_pen(THEME.accent, stroke);
                GdipDrawArc(
                    graphics,
                    pen,
                    stroke,
                    stroke,
                    rect.right as f32 - (stroke * 2.0),
                    rect.bottom as f32 - (stroke * 2.0),
                    GetWindowLongPtrW(window, 0) as f32,
                    260.0,
                );
                GdipDeletePen(pen);
                GdipDeleteGraphics(graphics);
            }
            BitBlt(target, 0, 0, rect.right, rect.bottom, dc, 0, 0, SRCCOPY);
            SelectObject(dc, previous);
            DeleteObject(bitmap);
            DeleteDC(dc);
            EndPaint(window, &raw mut paint);
            return 0;
        }
        _ => {}
    }
    DefWindowProcW(window, message, wparam, lparam)
}
