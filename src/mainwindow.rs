//! Updates and Settings tabs, their background jobs and window messages.
use crate::*;

const WM_APP_RESULT: u32 = WM_APP + 1;
const WM_APP_ACTIVITY: u32 = WM_APP_RESULT + 1;
const WM_APP_BUSY: u32 = WM_APP_ACTIVITY + 1;
const WM_APP_SUMMARY: u32 = WM_APP_BUSY + 1;
const WM_APP_RUN_DONE: u32 = WM_APP_SUMMARY + 1;
const WM_APP_DISCOVERY: u32 = WM_APP_RUN_DONE + 1;
const WM_APP_PULSARR_KEY: u32 = WM_APP_DISCOVERY + 1;
const WM_APP_UPDATE_CHECKED: u32 = WM_APP_PULSARR_KEY + 1;
const WM_APP_UPDATE_DOWNLOADED: u32 = WM_APP_UPDATE_CHECKED + 1;
const WM_APP_TRAY: u32 = WM_APP_UPDATE_DOWNLOADED + 1;
const WM_APP_SHOW: u32 = WM_APP_TRAY + 1;
const WM_APP_LAYOUT: u32 = WM_APP_SHOW + 1;
const TIMER_SCHEDULE: i32 = 1;
const TIMER_INSTALL: i32 = 2;
const ID_CHECK: i32 = 100;
const ID_INSTALL: i32 = 101;
const ID_TAB_UPDATES: i32 = 102;
const ID_TAB_SETTINGS: i32 = 103;
const ID_OPEN_LOGS: i32 = 104;
const ID_SCHEDULE_TOGGLE: i32 = 105;
const ID_SCHEDULE_CHECK_NOW: i32 = 106;
const ID_PULSARR_KEY: i32 = 107;
const ID_PULSARR_KEY_SHOW: i32 = 108;
const ID_FIND_PULSARR_KEY: i32 = 109;
const ID_THEME: i32 = 110;
const ID_TRAY: i32 = 111;
const ID_START_MINIMIZED: i32 = 112;
const ID_STARTUP: i32 = 113;
const ID_APP_UPDATE_CHECK_TOGGLE: i32 = 114;
const ID_APP_UPDATE_INSTALL_TOGGLE: i32 = 115;
const ID_APP_UPDATE_CHECK: i32 = 116;
const ID_APP_UPDATE_INSTALL: i32 = 117;
const ID_RADARR_URL: i32 = 118;
const ID_RADARR_KEY: i32 = 119;
const ID_RADARR_KEY_SHOW: i32 = 120;
const ID_SONARR_URL: i32 = 121;
const ID_SONARR_KEY: i32 = 122;
const ID_SONARR_KEY_SHOW: i32 = 123;
const ID_FIND_KEYS: i32 = 124;
const ID_SAVE_CONNECTIONS: i32 = 125;
const ID_ELEVATE: i32 = 126;
const ID_EXIT: i32 = 127;
const ID_TRAY_OPEN: i32 = 128;
const ID_TRAY_CHECK: i32 = 129;
const ID_TRAY_EXIT: i32 = 130;
const ID_MONITOR: i32 = 200;
const ID_AUTO_INSTALL: i32 = 210;
const ID_USAGE: i32 = 220;
const ID_SCHEDULE_TIMING: i32 = 240;
const ID_APP_UPDATE_TIMING: i32 = 270;
// The controls in a set of timing controls, counted from the set's first id.
const TIMING_MODE: i32 = 0;
const TIMING_INTERVAL: i32 = 1;
const TIMING_INTERVAL_DOWN: i32 = 2;
const TIMING_INTERVAL_UP: i32 = 3;
const TIMING_INTERVAL_UNIT: i32 = 4;
const TIMING_HOUR: i32 = 5;
const TIMING_MINUTE: i32 = 6;
const TIMING_DAY: i32 = 7;
const TIMING_ID_COUNT: i32 = TIMING_DAY + 7;
// Decoration is a background layer. Text and interactive elements remain
// native child controls for keyboard navigation and accessibility.
#[repr(u8)]
#[derive(Clone, Copy, Eq, PartialEq)]
enum Decoration {
    Card,
    ProgramIcon(i32),
    ColumnHeader,
    Separator,
    History,
    Notice(i32),
    Dot(u32),
    Field(*mut void),
}

#[derive(Clone, Copy)]
struct Decor {
    kind: Decoration,
    rect: RECT,
}

// Each panel has at most a few cards, fields, notices and five icon/dot pairs.
// The activity entries share a card regardless of the number of rows.
const DECOR_CAPACITY: usize = 32;

#[repr(C)]
#[derive(Clone, Copy)]
struct Panel {
    window: *mut void,
    scroll: i32,
    content_height: i32,
    dirty: bool,
    scroll_range: (i32, i32, i32),
    decor: [Decor; DECOR_CAPACITY],
    previous: [Decor; DECOR_CAPACITY],
    decor_count: i32,
    previous_count: i32,
}

#[repr(C)]
#[derive(Clone, Copy)]
struct LayoutBatch {
    panel: *mut Panel,
    origin: POINT,
    height: i32,
    moves: *mut void,
    failed: bool,
}

#[repr(C)]
#[derive(Clone, Copy)]
struct InfoBar {
    title: *mut void,
    message: *mut void,
    action: *mut void,
    severity: i32,
    open: bool,
}

#[repr(C)]
#[derive(Clone, Copy)]
struct ProgramRow {
    settings: *mut ProgramSettings,
    editable: bool,
    text_changed: bool,
    state: i32,
    installed: [u16; VERN],
    available: [u16; VERN],
    message: [u16; MSGN],
    name: *mut void,
    description: *mut void,
    state_text: *mut void,
    version: *mut void,
    message_text: *mut void,
    monitor: *mut void,
    auto_install: *mut void,
    usage: *mut void,
    usage_description: *mut void,
}

#[repr(C)]
#[derive(Clone, Copy)]
struct ActivityRow {
    time: *mut void,
    application: *mut void,
    message: *mut void,
}

#[repr(C)]
#[derive(Clone, Copy)]
struct TimingControls {
    timing: *mut ScheduleTiming,
    mode_label: *mut void,
    mode: *mut void,
    interval_label: *mut void,
    interval: *mut void,
    interval_down: *mut void,
    interval_up: *mut void,
    interval_unit: *mut void,
    time_label: *mut void,
    hour: *mut void,
    minute: *mut void,
    days_label: *mut void,
    days: [*mut void; 7],
}

#[repr(C)]
#[derive(Clone, Copy)]
struct WindowState {
    instance: *mut void,
    window: *mut void,
    icon_large: *mut void,
    icon_small: *mut void,
    settings: *mut AppSettings,
    store: *mut SettingsStore,
    coordinator: *mut Coordinator,
    tray: TrayIcon,
    taskbar_created: u32,
    initializing: bool,
    exiting: bool,
    dialog_open: bool,
    retrieving_keys: bool,
    hidden_to_tray: bool,
    layout_pending: bool,
    layout_size: SIZE,
    pulsarr_needs_key: bool,
    tab: i32,
    has_app_update: bool,
    app_update_busy: bool,
    install_in_tray: bool,
    install_automatic: bool,
    install_canceled: bool,
    app_update: SelfUpdateInfo,
    next_app_update_attempt: i64,
    installer_path: [u16; PATHN],
    title: *mut void,
    busy_ring: *mut void,
    check: *mut void,
    install: *mut void,
    tabs: [*mut void; 2],
    next_run_text: *mut void,
    background_text: *mut void,
    panels: [Panel; 2],
    batch: *mut LayoutBatch,
    summary: InfoBar,
    column_headers: [*mut void; 4],
    monitored_text: *mut void,
    activity_title: *mut void,
    open_logs: *mut void,
    empty_activity: *mut void,
    rows: [ProgramRow; APP_COUNT as usize],
    activity_rows: [ActivityRow; ACTIVITY_ROWS as usize],
    activity_count: i32,
    settings_intro: *mut void,
    schedule_title: *mut void,
    schedule_description: *mut void,
    schedule_toggle: *mut void,
    schedule_detail: *mut void,
    schedule_check_now: *mut void,
    schedule_note: *mut void,
    schedule_timing: TimingControls,
    app_update_timing: TimingControls,
    first_day: i32,
    usage_title: *mut void,
    usage_description: *mut void,
    pulsarr_key_title: *mut void,
    pulsarr_key_description: *mut void,
    pulsarr_key: *mut void,
    pulsarr_key_show: *mut void,
    find_pulsarr_key: *mut void,
    pulsarr_key_status: *mut void,
    appearance_title: *mut void,
    theme_label: *mut void,
    theme: *mut void,
    tray_label: *mut void,
    tray_toggle: *mut void,
    tray_note: *mut void,
    start_minimized: *mut void,
    startup: *mut void,
    app_update_title: *mut void,
    app_update_description: *mut void,
    app_update_check_label: *mut void,
    app_update_check_toggle: *mut void,
    app_update_check_note: *mut void,
    app_update_install_label: *mut void,
    app_update_install_toggle: *mut void,
    app_update_install_note: *mut void,
    app_update_next: *mut void,
    app_update_check: *mut void,
    app_update_install: *mut void,
    app_update_ring: *mut void,
    app_update_status: *mut void,
    app_update_unavailable: InfoBar,
    connections_title: *mut void,
    connections_intro: *mut void,
    connections_help: *mut void,
    radarr_url_label: *mut void,
    radarr_url: *mut void,
    radarr_key_label: *mut void,
    radarr_key: *mut void,
    radarr_key_show: *mut void,
    radarr_key_status: *mut void,
    sonarr_url_label: *mut void,
    sonarr_url: *mut void,
    sonarr_key_label: *mut void,
    sonarr_key: *mut void,
    sonarr_key_show: *mut void,
    sonarr_key_status: *mut void,
    find_keys: *mut void,
    save_connections: *mut void,
    key_search_ring: *mut void,
    key_search_status: *mut void,
    pulsarr_title: *mut void,
    pulsarr_description: *mut void,
    pulsarr_setup: InfoBar,
    administrator: InfoBar,
    settings_status: *mut void,
    exit_button: *mut void,
    version_text: *mut void,
}
static mut W: WindowState = unsafe { zeroed() };
unsafe fn busy() -> bool {
    coordinator_is_busy(W.coordinator)
}

unsafe fn is_checked(button: *mut void) -> bool {
    SendMessageW(button, BM_GETCHECK, 0, 0) == BST_CHECKED as isize
}

#[inline(never)]
unsafe fn set_checked(button: *mut void, checked: bool) {
    SendMessageW(button, BM_SETCHECK, if checked { BST_CHECKED as usize } else { BST_UNCHECKED as usize }, 0);
}

unsafe fn is_shown(control: *mut void) -> bool {
    !control.is_null() && (GetWindowLongW(control, GWL_STYLE) as u32 & WS_VISIBLE) != 0
}

unsafe fn maximum(a: i32, b: i32) -> i32 {
    if a > b {
        a
    } else {
        b
    }
}

#[inline(never)]
unsafe fn show(control: *mut void, visible: bool) {
    if is_shown(control) == visible {
        return;
    }
    ShowWindow(control, if visible { SW_SHOWNA } else { SW_HIDE });
    request_layout(control);
}

#[inline(never)]
unsafe fn enable(control: *mut void, enabled: bool) {
    if (IsWindowEnabled(control) != 0) != enabled {
        EnableWindow(control, enabled as i32);
    }
}

// SetWindowTextW copies the string before returning.
#[inline(never)]
unsafe fn set_message(control: *mut void, value: &str) {
    let mut buffer = core::mem::MaybeUninit::<[u16; MSGN]>::uninit();
    let text = buffer.as_mut_ptr().cast();
    write_message(text, MSGN, value);
    set_text(control, text);
}

// Sets a label's text and lays the tab out again only when the text actually changed.
#[inline(never)]
unsafe fn set_text(control: *mut void, text: *const u16) {
    if ui_set_text(control, text) {
        request_layout(control);
    }
}

#[inline(never)]
unsafe fn get_text(control: *mut void, dst: *mut u16, cap: i32, trim: bool) {
    *dst = 0;
    GetWindowTextW(control, dst, cap);
    if trim {
        str_trim(dst);
    }
}

unsafe fn program(id: i32) -> *mut ProgramSettings {
    settings_program(W.settings, id)
}

unsafe fn format_time(ticks: i64, dst: *mut u16, cap: usize) {
    time_format_local(ticks, w!("MMM d"), w!(" at "), w!("h:mm tt"), dst, cap);
}

// The worker owns the job on success. Erase any saved keys on failure.
unsafe fn start_thread<T>(routine: LPTHREAD_START_ROUTINE, job: *mut T) -> bool {
    let thread: *mut void = CreateThread(null(), 0, routine, job.cast(), 0, null_mut());
    if thread.is_null() {
        job.drop_in_place();
        erase(job, size_of::<T>());
        release(job);
        return false;
    }
    CloseHandle(thread);
    true
}

unsafe fn info_set(bar: *mut InfoBar, title: *const u16, message: *const u16, severity: i32) {
    (*bar).severity = severity;
    ui_set_surface((*bar).title, SURFACE_INFO + severity);
    ui_set_surface((*bar).message, SURFACE_INFO + severity);
    if !(*bar).action.is_null() {
        ui_set_surface((*bar).action, SURFACE_INFO + severity);
    }
    set_text((*bar).title, title);
    set_text((*bar).message, message);
}

#[inline(never)]
unsafe fn show_summary(title: *const u16, message: *const u16, severity: i32) {
    W.summary.open = true;
    info_set(&raw mut W.summary, title, message, severity);
}

unsafe fn show_notice(title: *const u16, message: *const u16) {
    if W.dialog_open {
        return;
    }
    W.dialog_open = true;
    TaskDialog(
        W.window,
        null_mut(),
        w!("Media Center Updater"),
        title,
        message,
        TDCBF_OK_BUTTON,
        TD_INFORMATION_ICON,
        null_mut(),
    );
    W.dialog_open = false;
}

unsafe fn state_label(row: *const ProgramRow) -> *const u16 {
    if !(*(*row).settings).enabled {
        return w!("Monitoring off");
    }
    match (*row).state {
        STATE_CHECKING => {
            w!("Checking for updates")
        }
        STATE_UP_TO_DATE => {
            w!("Up to date")
        }
        STATE_UPDATE_AVAILABLE => {
            w!("Update available")
        }
        STATE_INSTALLING => {
            w!("Installing update")
        }
        STATE_UPDATED => {
            w!("Updated successfully")
        }
        STATE_NOT_INSTALLED => {
            w!("Not detected")
        }
        STATE_NEEDS_SETUP => {
            w!("Setup needed")
        }
        STATE_ERROR => {
            w!("Needs attention")
        }
        STATE_RESTART_REQUIRED => {
            w!("Restart required")
        }
        _ => {
            w!("Not checked")
        }
    }
}

unsafe fn state_color(row: *const ProgramRow) -> u32 {
    if !(*(*row).settings).enabled {
        return rgb(128, 128, 128);
    }
    match (*row).state {
        STATE_UP_TO_DATE | STATE_UPDATED => rgb(36, 157, 100),
        STATE_ERROR => rgb(219, 75, 75),
        STATE_NEEDS_SETUP | STATE_RESTART_REQUIRED | STATE_UPDATE_AVAILABLE => rgb(210, 140, 31),
        STATE_CHECKING | STATE_INSTALLING => rgb(67, 129, 244),
        _ => rgb(128, 128, 128),
    }
}

unsafe fn enable_row(row: *mut ProgramRow) {
    enable((*row).monitor, (*row).editable);
    enable((*row).auto_install, (!app_is_development() && (*(*row).settings).enabled) && (*row).editable);
}

// Worker messages may arrive faster than Windows can paint the rows.
// Keep every model change, but measure and draw only the latest text.
unsafe fn refresh_row(row: *mut ProgramRow) {
    if !(*row).text_changed {
        (*row).text_changed = true;
        request_layout((*row).state_text);
    }
}

unsafe fn update_row_text(row: *mut ProgramRow) {
    (*row).text_changed = false;
    let mut version: [u16; VERN * 2 + 48] = [0; VERN * 2 + 48];
    wide_format(
        version.as_mut_ptr(),
        VERN * 2 + 48,
        &[
            Text(w!("Installed: ")),
            Text((&raw const (*row).installed).cast::<u16>()),
            Text(w!("   •   Latest: ")),
            Text((&raw const (*row).available).cast::<u16>()),
        ],
    );
    ui_set_text((*row).state_text, state_label(row));
    ui_set_text((*row).version, if (*row).installed[0] == 0 { w!("") } else { version.as_ptr() });
    ui_set_text((*row).message_text, (&raw const (*row).message).cast::<u16>());
}

// A queued row needs only the text the window can display. Keep installer
// URLs and checksums with the worker.
struct RowUpdate {
    id: i32,
    state: i32,
    installed_version: [u16; VERN],
    available_version: [u16; VERN],
    message: [u16; MSGN],
}

unsafe fn update_versions(row: &mut ProgramRow, result: &RowUpdate) {
    // Keep the last values while checking, then show only what this check established.
    if result.state == STATE_CHECKING {
        return;
    }
    row.installed = if !str_blank(result.installed_version.as_ptr()) {
        result.installed_version
    } else if result.state == STATE_NOT_INSTALLED {
        wide_array(w!("Not detected"))
    } else {
        wide_array(w!("Unknown"))
    };
    row.available = if str_blank(result.available_version.as_ptr()) {
        wide_array(w!("Unknown"))
    } else {
        result.available_version
    };
}

unsafe fn apply_result(result: *const RowUpdate) {
    let row = &raw mut W.rows[(*result).id as usize];
    (*row).state = (*result).state;
    update_versions(&mut *row, &*result);
    (*row).message = (*result).message;
    refresh_row(row);
}

// Only populated rows need controls. Reuse the oldest row once the list is full.
unsafe fn display_activity(row: *mut ActivityRow, entry: *const ActivityEntry) {
    let mut time: [u16; 80] = [0; 80];
    time_format_local((*entry).time.ticks, w!("MMM d"), w!(", "), w!("h:mm tt"), time.as_mut_ptr(), 80);
    if (*row).time.is_null() {
        let parent: *mut void = W.panels[0].window;
        (*row).time = ui_label(parent, time.as_ptr(), FONT_CAPTION, TEXT_SECONDARY, SURFACE_CARD);
        (*row).application = ui_label(
            parent,
            (&raw const (*entry).application).cast::<u16>(),
            FONT_CAPTION_STRONG,
            TEXT_PRIMARY,
            SURFACE_CARD,
        );
        (*row).message =
            ui_label(parent, (&raw const (*entry).message).cast::<u16>(), FONT_CAPTION, TEXT_PRIMARY, SURFACE_CARD);
    } else {
        ui_set_text((*row).time, time.as_ptr());
        ui_set_text((*row).application, (&raw const (*entry).application).cast::<u16>());
        ui_set_text((*row).message, (&raw const (*entry).message).cast::<u16>());
    }
}

unsafe fn add_activity(entry: *const ActivityEntry) {
    let keep: i32 = if W.activity_count < ACTIVITY_ROWS { W.activity_count } else { ACTIVITY_ROWS - 1 };
    let row: ActivityRow = W.activity_rows[keep as usize];
    move_bytes(&raw mut W.activity_rows[1], &raw mut W.activity_rows[0], size_of::<ActivityRow>() * keep as usize);
    W.activity_rows[0] = row;
    W.activity_count = keep + 1;
    display_activity(&raw mut W.activity_rows[0], entry);
    show(W.empty_activity, false);
    request_layout(W.empty_activity);
}

unsafe fn log_app_activity(message: *const u16, error: bool) {
    let entry: *mut ActivityEntry = xalloc::<ActivityEntry>(size_of::<ActivityEntry>());
    (*entry).time = dto_now();
    str_copy((&raw mut (*entry).application).cast::<u16>(), 64, w!("Media Center Updater"));
    str_copy((&raw mut (*entry).message).cast::<u16>(), MSGN, message);
    (*entry).is_error = error;
    store_log(W.store, entry);
    add_activity(entry);
    release(entry);
}

// A negative height means Windows chooses the closed height of a combo box.
#[inline(never)]
unsafe fn place(panel: *mut Panel, control: *mut void, x: i32, mut y: i32, width: i32, mut height: i32) {
    let batch: *mut LayoutBatch =
        if !W.batch.is_null() && ((*W.batch).panel == panel) { W.batch } else { null_mut() };
    if !batch.is_null() && (*batch).failed {
        return;
    }
    let mut current: RECT = zeroed();
    let mut origin: POINT = POINT { x: 0, y: 0 };
    if !batch.is_null() {
        origin = (*batch).origin;
    } else {
        ClientToScreen(if !panel.is_null() { (*panel).window } else { W.window }, &raw mut origin);
    }
    y -= if !panel.is_null() { (*panel).scroll } else { 0 };
    let combo: bool = height < 0;
    let measured = GetWindowRect(control, &raw mut current) != 0;
    if measured {
        let actual: i32 = current.bottom - current.top;
        if combo {
            y += (ui_px(32) - actual) / 2;
        }
        if (((combo || (actual == height)) && ((current.left - origin.x) == x)) && ((current.top - origin.y) == y))
            && ((current.right - current.left) == width)
        {
            return;
        }
    }
    if combo {
        height = ui_px(400);
    }
    // Avoid copying pixels that overlap another control being moved.
    let mut flags = SWP_NOZORDER | SWP_NOACTIVATE | SWP_NOCOPYBITS;
    // Positions must remain correct for scrolling and accessibility. A
    // child outside the viewport before and after a move needs no redraw.
    let below = !batch.is_null() && measured && y >= (*batch).height && current.top - origin.y >= (*batch).height;
    if below || (!panel.is_null() && (*panel).window != W.panels[W.tab as usize].window) {
        flags |= SWP_NOREDRAW;
    }
    if batch.is_null() {
        SetWindowPos(control, null_mut(), x, y, width, height, flags);
    } else {
        if (*batch).moves.is_null() {
            (*batch).moves = BeginDeferWindowPos(160);
        }
        if !(*batch).moves.is_null() {
            (*batch).moves = DeferWindowPos((*batch).moves, control, null_mut(), x, y, width, height, flags);
        }
        if (*batch).moves.is_null() {
            (*batch).failed = true;
        }
    }
}

#[inline(never)]
unsafe fn place_combo(panel: *mut Panel, combo: *mut void, x: i32, y: i32, width: i32) {
    place(panel, combo, x, y, width, -1);
}

// Places a label wrapped to a width. Returns the height used, which is 0 for a hidden or empty label.
#[inline(never)]
unsafe fn place_text(panel: *mut Panel, label: *mut void, x: i32, y: i32, width: i32) -> i32 {
    if !is_shown(label) {
        return 0;
    }
    let height: i32 = ui_text_height(label, width);
    place(panel, label, x, y, width, height);
    height
}

#[inline(never)]
unsafe fn add_decor(panel: *mut Panel, kind: Decoration, x: i32, y: i32, width: i32, height: i32) -> i32 {
    let index = (*panel).decor_count;
    debug_assert!((index as usize) < DECOR_CAPACITY);
    if index as usize >= DECOR_CAPACITY {
        return 0;
    }
    let rect = RECT { left: x, top: y, right: x + width, bottom: y + height };
    (*panel).decor[index as usize] = Decor { kind, rect };
    (*panel).decor_count += 1;
    index
}

// A text box: a frame painted by the tab, with the borderless edit control inside it.
#[inline(never)]
unsafe fn place_field(panel: *mut Panel, edit: *mut void, x: i32, y: i32, width: i32) {
    let line: i32 = ui_line_height(FONT_BODY);
    add_decor(panel, Decoration::Field(edit), x, y, width, ui_px(32));
    place(panel, edit, x + ui_px(10), y + ((ui_px(32) - line) / 2), width - ui_px(20), line);
}

#[inline(never)]
unsafe fn button_width(button: *mut void) -> i32 {
    ui_text_size(button).cx + ui_px(24)
}

unsafe fn layout_info(panel: *mut Panel, bar: *mut InfoBar, x: i32, y: i32, width: i32) -> i32 {
    if !(*bar).open {
        return 0;
    }
    let pad: i32 = ui_px(13);
    let text_x: i32 = ((x + ui_px(16)) + ui_px(18)) + ui_px(12);
    let action_width: i32 = if !(*bar).action.is_null() { button_width((*bar).action) } else { 0 };
    let text_width: i32 =
        (((x + width) - ui_px(16)) - text_x) - if action_width != 0 { action_width + ui_px(16) } else { 0 };
    let title_height: i32 = ui_text_height((*bar).title, text_width);
    let message_height: i32 = ui_text_height((*bar).message, text_width);
    let mut height: i32 = (((pad + title_height)
        + if (title_height != 0) && (message_height != 0) { ui_px(2) } else { 0 })
        + message_height)
        + pad;
    if (action_width != 0) && (height < (ui_px(32) + ui_px(16))) {
        height = ui_px(32) + ui_px(16);
    }
    add_decor(panel, Decoration::Notice((*bar).severity), x, y, width, height);
    place(panel, (*bar).title, text_x, y + pad, text_width, title_height);
    place(
        panel,
        (*bar).message,
        text_x,
        ((y + pad) + title_height) + if title_height != 0 { ui_px(2) } else { 0 },
        text_width,
        message_height,
    );
    if action_width != 0 {
        place(
            panel,
            (*bar).action,
            ((x + width) - ui_px(16)) - action_width,
            y + ((height - ui_px(32)) / 2),
            action_width,
            ui_px(32),
        );
    }
    height
}

// Column positions are shared by the heading and every application row.
struct AppColumns {
    icon: i32,
    name: i32,
    status: i32,
    monitor: i32,
    install: i32,
}

unsafe fn layout_program(panel: *mut Panel, row: *mut ProgramRow, columns: &AppColumns, y: i32) -> i32 {
    if (*row).text_changed {
        update_row_text(row);
    }
    let pad_y = ui_px(15);
    let icon = ui_px(40);
    let x1 = columns.name;
    let x2 = columns.status;
    let c1 = x2 - x1 - ui_px(16);
    let c2 = columns.monitor - ui_px(58) - x2;
    let name_height: i32 = ui_text_height((*row).name, c1);
    let description_height: i32 = ui_text_height((*row).description, c1);
    let h1 = name_height + ui_px(3) + description_height;
    let dot = ui_px(8);
    let state_width = c2 - dot - ui_px(8);
    let state_height = ui_text_height((*row).state_text, state_width);
    let version_height: i32 = ui_text_height((*row).version, c2);
    let message_height: i32 = ui_text_height((*row).message_text, c2);
    let versions = if version_height > 0 { ui_px(4) + version_height } else { 0 };
    let h2 = state_height + versions + if message_height > 0 { ui_px(4) + message_height } else { 0 };
    let content = h1.max(h2).max(icon);
    let mut top;
    add_decor(
        panel,
        Decoration::ProgramIcon((*(*row).settings).id),
        columns.icon,
        y + pad_y + (content - icon) / 2,
        icon,
        icon,
    );
    top = (y + pad_y) + ((content - h1) / 2);
    place(panel, (*row).name, x1, top, c1, name_height);
    place(panel, (*row).description, x1, top + name_height + ui_px(3), c1, description_height);
    top = (y + pad_y) + ((content - h2) / 2);
    add_decor(panel, Decoration::Dot(state_color(row)), x2, top + (ui_line_height(FONT_BODY) - dot) / 2, dot, dot);
    place(panel, (*row).state_text, x2 + dot + ui_px(8), top, state_width, state_height);
    place(panel, (*row).version, x2, top + state_height + ui_px(4), c2, version_height);
    place(panel, (*row).message_text, x2, top + state_height + versions + ui_px(4), c2, message_height);
    let switch_height = ui_px(32);
    let switch_width = ui_px(56);
    top = y + pad_y + (content - switch_height) / 2;
    place(panel, (*row).monitor, columns.monitor - switch_width / 2, top, switch_width, switch_height);
    place(panel, (*row).auto_install, columns.install - switch_width / 2, top, switch_width, switch_height);
    content + pad_y * 2
}

unsafe fn layout_updates(panel: *mut Panel, width: i32) {
    let x = ui_px(32);
    let w = (width - x * 2).max(ui_px(700));
    let mut y = ui_px(16);
    let title_height = ui_line_height(FONT_TITLE);
    let button_height = ui_px(32);
    if W.summary.open {
        y += layout_info(panel, &raw mut W.summary, x, y, w) + ui_px(16);
    }
    let card = add_decor(panel, Decoration::Card, x, y, w, 0);
    let pad = ui_px(20);
    let columns = AppColumns {
        icon: x + pad,
        name: x + pad + ui_px(54),
        status: x + (w / 3).clamp(ui_px(260), ui_px(400)),
        monitor: x + w - ui_px(213),
        install: x + w - ui_px(84),
    };
    let headings = [columns.icon, columns.status, columns.monitor, columns.install];
    let header = ui_px(42);
    add_decor(panel, Decoration::ColumnHeader, x + 1, y + 1, w - 2, header - 1);
    for (i, origin) in headings.into_iter().enumerate() {
        let label = W.column_headers[i];
        let size = ui_text_size(label);
        let left = if i < 2 { origin } else { origin - size.cx / 2 };
        place(panel, label, left, y + (header - size.cy) / 2, size.cx, size.cy);
    }
    y += header;
    for i in 0..APP_COUNT {
        let inset = if i == 0 { 1 } else { pad };
        add_decor(panel, Decoration::Separator, x + inset, y, w - inset * 2, 1);
        y += layout_program(panel, &raw mut W.rows[i as usize], &columns, y + 1) + 1;
    }
    (*panel).decor[card as usize].rect.bottom = y;
    y += ui_px(22);
    let logs_width = button_width(W.open_logs) + ui_px(24);
    place(
        panel,
        W.activity_title,
        x,
        y + ((button_height - title_height) / 2),
        (w - logs_width) - ui_px(20),
        title_height,
    );
    place(panel, W.open_logs, (x + w) - logs_width, y, logs_width, button_height);
    y += button_height + ui_px(12);
    let card = add_decor(panel, Decoration::Card, x, y, w, 0);
    let cx = x + pad;
    let cw = w - pad * 2;
    y += ui_px(16);
    if W.activity_count == 0 {
        let size = ui_text_size(W.empty_activity);
        let icon = ui_px(24);
        let gap = ui_px(10);
        let left = x + (w - size.cx - icon - gap) / 2;
        let height = ui_px(48);
        add_decor(panel, Decoration::History, left, y + (height - icon) / 2, icon, icon);
        place(panel, W.empty_activity, left + icon + gap, y + (height - size.cy) / 2, size.cx, size.cy);
        y += height;
    }
    for i in 0..W.activity_count {
        let row: *mut ActivityRow = &raw mut W.activity_rows[i as usize];
        let c1: i32 = ui_px(120);
        let c2: i32 = ui_px(140);
        let gap: i32 = ui_px(16);
        let c3: i32 = ((cw - c1) - c2) - (gap * 2);
        let h1: i32 = ui_text_height((*row).time, c1);
        let h2: i32 = ui_text_height((*row).application, c2);
        let h3: i32 = ui_text_height((*row).message, c3);
        y += ui_px(5);
        place(panel, (*row).time, cx, y, c1, h1);
        place(panel, (*row).application, (cx + c1) + gap, y, c2, h2);
        place(panel, (*row).message, ((cx + c1) + c2) + (gap * 2), y, c3, h3);
        y += maximum(h1, maximum(h2, h3)) + ui_px(5);
    }
    y += ui_px(16);
    ((*panel).decor[card as usize].rect).bottom = y;
    (*panel).content_height = y + ui_px(24);
}

// Places a set of timing controls. Returns the y below them.
unsafe fn layout_timing(panel: *mut Panel, controls: *const TimingControls, cx: i32, mut y: i32, cw: i32) -> i32 {
    let header_height: i32 = ui_line_height(FONT_BODY);
    let check_height: i32 = ui_px(24);
    let bx: i32 = (cx + ui_px(195)) + ui_px(20);
    place(panel, (*controls).mode_label, cx, y, ui_px(195), header_height);
    place_combo(panel, (*controls).mode, cx, (y + header_height) + ui_px(6), ui_px(195));
    if is_shown((*controls).interval) {
        place(panel, (*controls).interval_label, bx, y, ui_px(220), header_height);
        place_field(panel, (*controls).interval, bx, (y + header_height) + ui_px(6), ui_px(100));
        place(
            panel,
            (*controls).interval_down,
            bx + ui_px(106),
            (y + header_height) + ui_px(6),
            ui_px(36),
            ui_px(32),
        );
        place(
            panel,
            (*controls).interval_up,
            bx + ui_px(148),
            (y + header_height) + ui_px(6),
            ui_px(36),
            ui_px(32),
        );
        place_combo(panel, (*controls).interval_unit, bx + ui_px(192), (y + header_height) + ui_px(6), ui_px(120));
    } else {
        place(panel, (*controls).time_label, bx, y, ui_px(220), header_height);
        place_combo(panel, (*controls).hour, bx, (y + header_height) + ui_px(6), ui_px(110));
        place_combo(panel, (*controls).minute, bx + ui_px(118), (y + header_height) + ui_px(6), ui_px(80));
    }
    y += ((header_height + ui_px(6)) + ui_px(32)) + ui_px(16);
    if is_shown((*controls).days_label) {
        let mut day_x: i32 = cx;
        place(panel, (*controls).days_label, cx, y, cw, header_height);
        y += header_height + ui_px(6);
        for i in 0..7 {
            let day: *mut void = (*controls).days[((W.first_day + i) % 7) as usize];
            let day_width: i32 = (ui_px(28) + ui_text_size(day).cx) + ui_px(18);
            // Day names are long in some languages, so the row wraps.
            if (day_x > cx) && ((day_x + day_width) > (cx + cw)) {
                day_x = cx;
                y += check_height + ui_px(6);
            }
            place(panel, day, day_x, y, day_width, check_height);
            day_x += day_width;
        }
        y += check_height + ui_px(16);
    }
    y
}

unsafe fn layout_settings(panel: *mut Panel, width: i32) {
    let margin: i32 = ui_px(32);
    let w = (width - margin * 2).clamp(ui_px(700), ui_px(1100));
    let x: i32 = maximum((width - w) / 2, margin);
    let mut y = ui_px(16);
    let pad: i32 = ui_px(22);
    let cx: i32 = x + pad;
    let cw: i32 = w - (pad * 2);
    let button_height: i32 = ui_px(32);
    let header_height: i32 = ui_line_height(FONT_BODY);
    let switch_width: i32 = ui_px(96);
    let switch_height: i32 = ui_px(24);
    let check_height: i32 = ui_px(24);
    let mut card: i32;
    let mut h: i32;
    let mut bx: i32;
    y += place_text(panel, W.settings_intro, x, y, w) + ui_px(16);
    // Scheduled updates.
    card = add_decor(panel, Decoration::Card, x, y, w, 0);
    y += pad;
    h = place_text(panel, W.schedule_title, cx, y, cw - ui_px(130));
    h += ui_px(5) + place_text(panel, W.schedule_description, cx, (y + h) + ui_px(5), cw - ui_px(130));
    place(
        panel,
        W.schedule_toggle,
        (cx + cw) - switch_width,
        y + ((h - switch_height) / 2),
        switch_width,
        switch_height,
    );
    y += h + ui_px(16);
    y = layout_timing(panel, &raw mut W.schedule_timing, cx, y, cw);
    bx = button_width(W.schedule_check_now);
    let detail_width: i32 = (cw - bx) - ui_px(12);
    let detail_height: i32 = ui_text_height(W.schedule_detail, detail_width);
    h = maximum(detail_height, button_height);
    place(panel, W.schedule_detail, cx, y + ((h - detail_height) / 2), detail_width, detail_height);
    place(panel, W.schedule_check_now, (cx + cw) - bx, y + ((h - button_height) / 2), bx, button_height);
    y += h + ui_px(16);
    y += place_text(panel, W.schedule_note, cx, y, cw) + pad;
    ((*panel).decor[card as usize].rect).bottom = y;
    y += ui_px(18);
    // Wait while apps are in use.
    card = add_decor(panel, Decoration::Card, x, y, w, 0);
    y += pad;
    y += place_text(panel, W.usage_title, cx, y, cw) + ui_px(5);
    y += place_text(panel, W.usage_description, cx, y, cw) + ui_px(16);
    for i in 0..APP_COUNT {
        let usage = W.rows[i as usize].usage;
        let description = W.rows[i as usize].usage_description;
        let label_width = ui_px(215);
        let detail_width = cw - label_width;
        let detail_height = ui_text_height(description, detail_width);
        let height = detail_height.max(check_height) + ui_px(14);
        add_decor(panel, Decoration::Separator, cx, y, cw, 1);
        place(panel, usage, cx, y + (height - check_height) / 2, label_width, check_height);
        place(panel, description, cx + label_width, y + (height - detail_height) / 2, detail_width, detail_height);
        y += height;
    }
    y += ui_px(8);
    if is_shown(W.pulsarr_key) {
        let key_width: i32 = if cw < ui_px(560) { cw } else { ui_px(560) };
        let find_width: i32 = button_width(W.find_pulsarr_key);
        let show_width: i32 = button_width(W.pulsarr_key_show);
        y += ui_px(8);
        y += place_text(panel, W.pulsarr_key_title, cx, y, key_width) + ui_px(6);
        y += place_text(panel, W.pulsarr_key_description, cx, y, key_width) + ui_px(6);
        place_field(panel, W.pulsarr_key, cx, y, ((key_width - find_width) - show_width) - ui_px(16));
        place(
            panel,
            W.pulsarr_key_show,
            (((cx + key_width) - find_width) - show_width) - ui_px(8),
            y,
            show_width,
            button_height,
        );
        place(panel, W.find_pulsarr_key, (cx + key_width) - find_width, y, find_width, button_height);
        y += button_height;
        h = place_text(panel, W.pulsarr_key_status, cx, y + ui_px(6), key_width);
        if h != 0 {
            y += ui_px(6) + h;
        }
    } else {
        y -= ui_px(8);
    }
    y += pad;
    ((*panel).decor[card as usize].rect).bottom = y;
    y += ui_px(18);
    // Appearance and background behavior.
    card = add_decor(panel, Decoration::Card, x, y, w, 0);
    y += pad;
    y += place_text(panel, W.appearance_title, cx, y, cw) + ui_px(16);
    {
        let x2: i32 = (cx + ui_px(230)) + ui_px(36);
        let w2: i32 = (cw - ui_px(230)) - ui_px(36);
        let mut right: i32 = y;
        place(panel, W.theme_label, cx, y, ui_px(210), header_height);
        place_combo(panel, W.theme, cx, (y + header_height) + ui_px(6), ui_px(210));
        place(panel, W.tray_label, x2, right, w2, header_height);
        right += header_height + ui_px(6);
        place(panel, W.tray_toggle, x2, right, switch_width, switch_height);
        right += switch_height + ui_px(8);
        right += place_text(panel, W.tray_note, x2, right, w2) + ui_px(8);
        place(panel, W.start_minimized, x2, right, w2, check_height);
        right += check_height + ui_px(8);
        place(panel, W.startup, x2, right, w2, check_height);
        right += check_height;
        y = maximum(right, ((y + header_height) + ui_px(6)) + ui_px(32));
    }
    y += pad;
    ((*panel).decor[card as usize].rect).bottom = y;
    y += ui_px(18);
    // Auto-update.
    card = add_decor(panel, Decoration::Card, x, y, w, 0);
    y += pad;
    y += place_text(panel, W.app_update_title, cx, y, cw) + ui_px(5);
    y += place_text(panel, W.app_update_description, cx, y, cw) + ui_px(16);
    h = layout_info(panel, &raw mut W.app_update_unavailable, cx, y, cw);
    if h != 0 {
        y += h + ui_px(16);
    }
    {
        let column: i32 = (cw - ui_px(36)) / 2;
        let x2: i32 = (cx + column) + ui_px(36);
        let mut left: i32 = y;
        let mut right: i32 = y;
        place(panel, W.app_update_check_label, cx, left, column, header_height);
        left += header_height + ui_px(6);
        place(panel, W.app_update_check_toggle, cx, left, switch_width, switch_height);
        left += switch_height + ui_px(4);
        left += place_text(panel, W.app_update_check_note, cx, left, column);
        place(panel, W.app_update_install_label, x2, right, column, header_height);
        right += header_height + ui_px(6);
        place(panel, W.app_update_install_toggle, x2, right, switch_width, switch_height);
        right += switch_height + ui_px(4);
        right += place_text(panel, W.app_update_install_note, x2, right, column);
        y = maximum(left, right) + ui_px(16);
    }
    y = layout_timing(panel, &raw mut W.app_update_timing, cx, y, cw);
    h = place_text(panel, W.app_update_next, cx, y, cw);
    if h != 0 {
        y += h + ui_px(16);
    }
    bx = cx;
    let check_btn_w: i32 = button_width(W.app_update_check);
    place(panel, W.app_update_check, bx, y, check_btn_w, button_height);
    bx += check_btn_w + ui_px(12);
    if is_shown(W.app_update_install) {
        let install_btn_w: i32 = button_width(W.app_update_install);
        place(panel, W.app_update_install, bx, y, install_btn_w, button_height);
        bx += install_btn_w + ui_px(12);
    }
    place(panel, W.app_update_ring, bx, y + ((button_height - ui_px(22)) / 2), ui_px(22), ui_px(22));
    y += button_height;
    h = place_text(panel, W.app_update_status, cx, y + ui_px(16), cw);
    if h != 0 {
        y += ui_px(16) + h;
    }
    y += pad;
    ((*panel).decor[card as usize].rect).bottom = y;
    y += ui_px(18);
    // Radarr and Sonarr connections.
    card = add_decor(panel, Decoration::Card, x, y, w, 0);
    y += pad;
    y += place_text(panel, W.connections_title, cx, y, cw) + ui_px(16);
    y += place_text(panel, W.connections_intro, cx, y, cw) + ui_px(16);
    y += place_text(panel, W.connections_help, cx, y, cw) + ui_px(16);
    {
        let column: i32 = (cw - ui_px(20)) / 2;
        let x2: i32 = (cx + column) + ui_px(20);
        let show_width: i32 = button_width(W.radarr_key_show);
        let labels: [[*mut void; 2]; 2] =
            [[W.radarr_url_label, W.radarr_key_label], [W.sonarr_url_label, W.sonarr_key_label]];
        let boxes: [[*mut void; 3]; 2] =
            [[W.radarr_url, W.radarr_key, W.radarr_key_show], [W.sonarr_url, W.sonarr_key, W.sonarr_key_show]];
        let status: [*mut void; 2] = [W.radarr_key_status, W.sonarr_key_status];
        for i in 0..2 {
            place(panel, labels[i as usize][0], cx, y, column, header_height);
            place(panel, labels[i as usize][1], x2, y, column, header_height);
            y += header_height + ui_px(6);
            place_field(panel, boxes[i as usize][0], cx, y, column);
            place_field(panel, boxes[i as usize][1], x2, y, (column - show_width) - ui_px(8));
            place(panel, boxes[i as usize][2], (x2 + column) - show_width, y, show_width, button_height);
            y += ui_px(32) + ui_px(12);
            h = place_text(panel, status[i as usize], cx, y, cw);
            if h != 0 {
                y += h + ui_px(16);
            }
        }
    }
    bx = cx;
    let find_keys_w: i32 = button_width(W.find_keys);
    let save_conn_w: i32 = button_width(W.save_connections);
    place(panel, W.find_keys, bx, y, find_keys_w, button_height);
    bx += find_keys_w + ui_px(12);
    place(panel, W.save_connections, bx, y, save_conn_w, button_height);
    bx += save_conn_w + ui_px(12);
    place(panel, W.key_search_ring, bx, y + ((button_height - ui_px(22)) / 2), ui_px(22), ui_px(22));
    y += button_height;
    h = place_text(panel, W.key_search_status, cx, y + ui_px(16), cw);
    if h != 0 {
        y += ui_px(16) + h;
    }
    y += pad;
    ((*panel).decor[card as usize].rect).bottom = y;
    y += ui_px(18);
    // Pulsarr installation.
    card = add_decor(panel, Decoration::Card, x, y, w, 0);
    y += pad;
    y += place_text(panel, W.pulsarr_title, cx, y, cw) + ui_px(16);
    y += place_text(panel, W.pulsarr_description, cx, y, cw) + ui_px(16);
    y += layout_info(panel, &raw mut W.pulsarr_setup, cx, y, cw) + pad;
    ((*panel).decor[card as usize].rect).bottom = y;
    y += ui_px(18);
    h = layout_info(panel, &raw mut W.administrator, x, y, w);
    if h != 0 {
        y += h + ui_px(18);
    }
    h = place_text(panel, W.settings_status, x, y, w);
    if h != 0 {
        y += h + ui_px(18);
    }
    place(panel, W.exit_button, x, y, button_width(W.exit_button), button_height);
    y += button_height + ui_px(18);
    y += place_text(panel, W.version_text, x, y, w);
    (*panel).content_height = y + ui_px(24);
}

unsafe fn update_scroll_bar(panel: *mut Panel) {
    let mut client: RECT = zeroed();
    GetClientRect((*panel).window, &raw mut client);
    let range = ((*panel).content_height, client.bottom, (*panel).scroll);
    if (*panel).scroll_range == range {
        return;
    }
    (*panel).scroll_range = range;
    let mut info: SCROLLINFO = SCROLLINFO {
        cbSize: size_of::<SCROLLINFO>() as u32,
        fMask: SIF_RANGE | SIF_PAGE | SIF_POS,
        nMin: 0,
        nMax: maximum((*panel).content_height - 1, 0),
        nPage: client.bottom as u32,
        nPos: (*panel).scroll,
        nTrackPos: 0,
    };
    SetScrollInfo((*panel).window, SB_VERT, &raw mut info, TRUE);
}

// Batch sibling moves for this panel only. Nested layouts restore their parent
// batch. If Windows discards the batch, repeat once using SetWindowPos.
unsafe fn layout_children(panel: *mut Panel, width: i32, height: i32, index: i32) {
    let mut batch: LayoutBatch = LayoutBatch { panel, height, ..zeroed() };
    let previous: *mut LayoutBatch = W.batch;
    W.batch = if ClientToScreen((*panel).window, &raw mut batch.origin) != 0 { &raw mut batch } else { null_mut() };
    loop {
        (*panel).decor_count = 0;
        if index == 0 {
            layout_updates(panel, width);
        } else {
            layout_settings(panel, width);
        }
        W.batch = null_mut();
        if !batch.failed && (batch.moves.is_null() || (EndDeferWindowPos(batch.moves) != 0)) {
            break;
        }
        batch.failed = false;
        batch.moves = null_mut();
    }
    W.batch = previous;
}

unsafe fn layout_panel(index: i32) {
    let panel: *mut Panel = &raw mut W.panels[index as usize];
    let mut client: RECT = zeroed();
    GetClientRect((*panel).window, &raw mut client);
    if client.right <= 0 {
        return;
    }
    (*panel).dirty = false;
    let scroll_before: i32 = (*panel).scroll;
    for _pass in 0..2 {
        // The scrollbar fits in the right margin. Keep columns aligned as it appears and disappears.
        layout_children(panel, W.layout_size.cx, client.bottom, index);
        let limit: i32 = maximum((*panel).content_height - client.bottom, 0);
        if (*panel).scroll <= limit {
            break;
        }
        (*panel).scroll = limit;
    }
    // The cards are drawn at their place minus the scroll position, so a changed position moves them too.
    if ((*panel).scroll != scroll_before) || ((*panel).decor_count != (*panel).previous_count) {
        copy_bytes(
            (&raw mut (*panel).previous).cast::<Decor>(),
            (&raw const (*panel).decor).cast::<Decor>(),
            size_of::<Decor>() * (*panel).decor_count as usize,
        );
        (*panel).previous_count = (*panel).decor_count;
        InvalidateRect((*panel).window, null(), TRUE);
    } else {
        // A new status dot only needs the old and new bounds, plus antialiasing.
        for i in 0..(*panel).decor_count {
            let old: *mut Decor = &raw mut (*panel).previous[i as usize];
            let now: *mut Decor = &raw mut (*panel).decor[i as usize];
            if (*now).kind == (*old).kind
                && (*now).rect.left == (*old).rect.left
                && (*now).rect.right == (*old).rect.right
                && (*now).rect.top == (*old).rect.top
                && (*now).rect.bottom == (*old).rect.bottom
            {
                continue;
            }
            let mut bounds: RECT = zeroed();
            UnionRect(&raw mut bounds, &raw mut (*old).rect, &raw mut (*now).rect);
            OffsetRect(&raw mut bounds, 0, -(*panel).scroll);
            InflateRect(&raw mut bounds, 1, 1);
            *old = *now;
            InvalidateRect((*panel).window, &raw mut bounds, TRUE);
        }
    }
    update_scroll_bar(panel);
}

const HEADER_TOP: i32 = 22;
const LOGO_SIZE: i32 = 40;
const TAB_HEIGHT: i32 = 38;
const TAB_INSET: i32 = 4;

unsafe fn tab_group() -> RECT {
    let left = ui_px(32);
    let top = ui_px(HEADER_TOP) + ui_px(LOGO_SIZE) + ui_px(23);
    let inset = ui_px(TAB_INSET);
    let width = ui_text_size(W.tabs[0]).cx.max(ui_text_size(W.tabs[1]).cx) + ui_px(72);
    RECT { left, top, right: left + width * 2 + inset * 3, bottom: top + ui_px(TAB_HEIGHT) + inset * 2 }
}

unsafe fn layout_window() {
    let mut client: RECT = zeroed();
    GetClientRect(W.window, &raw mut client);
    W.layout_size = SIZE { cx: client.right, cy: client.bottom };
    let margin = ui_px(32);
    let logo = ui_px(LOGO_SIZE);
    let top = ui_px(HEADER_TOP);
    let title_height = ui_line_height(FONT_HEADER);
    let text_x = margin + logo + ui_px(12);
    let right = client.right - margin;
    let count = ui_text_size(W.monitored_text);
    place(
        null_mut(),
        W.title,
        text_x,
        top + (logo - title_height) / 2,
        right - count.cx - ui_px(52) - text_x,
        title_height,
    );
    place(null_mut(), W.monitored_text, right - count.cx, top + (logo - count.cy) / 2, count.cx, count.cy);
    let group = tab_group();
    let inset = ui_px(TAB_INSET);
    let tab_width = (group.right - group.left - 3 * inset) / 2;
    let row_y = group.top + inset;
    let height = ui_px(TAB_HEIGHT);
    for i in 0..2 {
        let x = group.left + inset + i * (tab_width + inset);
        place(null_mut(), W.tabs[i as usize], x, row_y, tab_width, height);
    }
    let install_width = button_width(W.install) + ui_px(32);
    let check_width = button_width(W.check) + ui_px(32);
    let check_x = right - install_width - ui_px(10) - check_width;
    place(null_mut(), W.install, right - install_width, row_y, install_width, height);
    place(null_mut(), W.check, check_x, row_y, check_width, height);
    let ring = ui_px(20);
    place(null_mut(), W.busy_ring, check_x - ui_px(32), row_y + (height - ring) / 2, ring, ring);
    let footer_height: i32 = (ui_px(12) * 2) + ui_line_height(FONT_CAPTION);
    let panel_top = group.bottom;
    let panel_height: i32 = maximum((client.bottom - footer_height) - panel_top, 0);
    // The tabs only change size, so their pictures stay where they are and can be kept.
    for i in 0..2 {
        SetWindowPos(
            W.panels[i as usize].window,
            null_mut(),
            0,
            panel_top,
            client.right,
            panel_height,
            SWP_NOZORDER | SWP_NOACTIVATE,
        );
    }
    layout_footer();
}

unsafe fn layout_footer() {
    let client = W.layout_size;
    let margin = ui_px(32);
    let footer_height = ui_px(12) * 2 + ui_line_height(FONT_CAPTION);
    let background = ui_text_size(W.background_text);
    let footer_y: i32 = (client.cy - footer_height) + ui_px(12);
    place(
        null_mut(),
        W.next_run_text,
        margin + ui_px(24),
        footer_y,
        maximum(((client.cx - (margin * 2)) - background.cx) - ui_px(44), ui_px(50)),
        ui_line_height(FONT_CAPTION),
    );
    place(
        null_mut(),
        W.background_text,
        (client.cx - margin) - background.cx,
        footer_y,
        background.cx,
        background.cy,
    );
}

unsafe fn layout_all() {
    W.layout_pending = false;
    W.panels[0].dirty = true;
    W.panels[1].dirty = true;
    layout_window();
    // SetWindowPos can synchronously send WM_SIZE and lay out the active panel.
    if W.panels[W.tab as usize].dirty {
        layout_panel(W.tab);
    }
}

// Changing a row should not reposition the tabs, toolbar and footer. Keep
// hidden panels dirty until selected, and coalesce changes to the visible one.
unsafe fn request_layout(control: *mut void) {
    if W.initializing || W.window.is_null() {
        return;
    }
    if control == W.monitored_text {
        layout_window();
        return;
    }
    if control == W.background_text {
        layout_footer();
        return;
    }
    if control == W.next_run_text {
        return; // This label always takes the remaining footer width.
    }
    let parent = GetParent(control);
    let index = usize::from(parent == W.panels[1].window);
    W.panels[index].dirty = true;
    if index == W.tab as usize && !W.layout_pending {
        W.layout_pending = PostMessageW(W.window, WM_APP_LAYOUT, 0, 0) != 0;
    }
}

unsafe fn scroll_panel(panel: *mut Panel, mut position: i32) {
    let mut client: RECT = zeroed();
    GetClientRect((*panel).window, &raw mut client);
    let limit: i32 = maximum((*panel).content_height - client.bottom, 0);
    if position > limit {
        position = limit;
    }
    if position < 0 {
        position = 0;
    }
    let delta: i32 = (*panel).scroll - position;
    if delta == 0 {
        return;
    }
    (*panel).scroll = position;
    ScrollWindowEx(
        (*panel).window,
        0,
        delta,
        null(),
        null(),
        null_mut(),
        null_mut(),
        (SW_SCROLLCHILDREN | SW_INVALIDATE) | SW_ERASE,
    );
    update_scroll_bar(panel);
    UpdateWindow((*panel).window);
}

// Scrolls the tab so the control with the keyboard focus can be seen.
unsafe fn ensure_visible(control: *mut void) {
    for i in 0..2 {
        let panel: *mut Panel = &raw mut W.panels[i as usize];
        if control.is_null() || (GetParent(control) != (*panel).window) {
            continue;
        }
        let mut rect: RECT = zeroed();
        let mut client: RECT = zeroed();
        GetWindowRect(control, &raw mut rect);
        MapWindowPoints(null_mut(), (*panel).window, (&raw mut rect).cast::<POINT>(), 2);
        GetClientRect((*panel).window, &raw mut client);
        if rect.top < ui_px(16) {
            scroll_panel(panel, ((*panel).scroll + rect.top) - ui_px(16));
        } else if rect.bottom > (client.bottom - ui_px(16)) {
            scroll_panel(panel, (((*panel).scroll + rect.bottom) - client.bottom) + ui_px(16));
        }
    }
}

unsafe fn paint_panel(panel: *mut Panel) {
    let mut paint: PAINTSTRUCT = zeroed();
    let theme: *const Theme = ui_theme();
    let target: *mut void = BeginPaint((*panel).window, &raw mut paint);
    let pw: i32 = paint.rcPaint.right - paint.rcPaint.left;
    let ph: i32 = paint.rcPaint.bottom - paint.rcPaint.top;
    if (pw <= 0) || (ph <= 0) {
        EndPaint((*panel).window, &raw mut paint);
        return;
    }
    let dc: *mut void = CreateCompatibleDC(target);
    let bitmap: *mut void = CreateCompatibleBitmap(target, pw, ph);
    let previous: *mut void = SelectObject(dc, bitmap);
    SetViewportOrgEx(dc, -paint.rcPaint.left, -paint.rcPaint.top, null_mut());
    FillRect(dc, &raw mut paint.rcPaint, ui_surface_brush(SURFACE_PAGE));
    for i in 0..(*panel).decor_count {
        let decor: *const Decor = &raw mut (*panel).decor[i as usize];
        let mut rect: RECT = (*decor).rect;
        OffsetRect(&raw mut rect, 0, -(*panel).scroll);
        if (((rect.bottom < paint.rcPaint.top) || (rect.top > paint.rcPaint.bottom))
            || (rect.right < paint.rcPaint.left))
            || (rect.left > paint.rcPaint.right)
            || windows_sys::Win32::Graphics::Gdi::RectVisible(target, &raw const rect) == 0
        {
            continue;
        }
        match (*decor).kind {
            Decoration::Card => {
                ui_round_rect(
                    dc,
                    &raw mut rect,
                    ui_px(8),
                    (*theme).surface[SURFACE_CARD as usize],
                    (*theme).card_stroke,
                    true,
                );
            }
            Decoration::Notice(severity) => {
                ui_round_rect(
                    dc,
                    &raw mut rect,
                    ui_px(6),
                    (*theme).surface[(SURFACE_INFO + severity) as usize],
                    (*theme).card_stroke,
                    true,
                );
                ui_severity_icon(
                    dc,
                    rect.left + ui_px(16),
                    (rect.top + ui_px(13)) + ((ui_line_height(FONT_STRONG) - ui_px(18)) / 2),
                    ui_px(18),
                    severity,
                );
            }
            Decoration::ProgramIcon(id) => ui_program_icon(dc, rect, id),
            Decoration::ColumnHeader => {
                ui_round_rect(dc, &rect, ui_px(7), (*theme).surface[SURFACE_COLUMNS as usize], 0, false);
                rect.top += ui_px(8);
                FillRect(dc, &rect, ui_surface_brush(SURFACE_COLUMNS));
            }
            Decoration::History => draw_symbol(dc, rect, w!("\u{E81C}"), (*theme).text_secondary, FONT_SYMBOL),
            Decoration::Separator => {
                FillRect(dc, &rect, ui_stroke_brush());
            }
            Decoration::Dot(color) => {
                ui_circle(dc, rect.left, rect.top, rect.right - rect.left, color);
            }
            Decoration::Field(field) => {
                ui_round_rect(
                    dc,
                    &raw mut rect,
                    ui_px(4),
                    (*theme).field,
                    if GetFocus() == field {
                        (*theme).accent
                    } else {
                        if IsWindowEnabled(field) != 0 {
                            (*theme).field_stroke
                        } else {
                            (*theme).control_stroke
                        }
                    },
                    true,
                );
            }
        }
    }
    SetViewportOrgEx(dc, 0, 0, null_mut());
    BitBlt(target, paint.rcPaint.left, paint.rcPaint.top, pw, ph, dc, 0, 0, SRCCOPY);
    SelectObject(dc, previous);
    DeleteObject(bitmap);
    DeleteDC(dc);
    EndPaint((*panel).window, &raw mut paint);
}

unsafe extern "system" fn panel_proc(window: *mut void, message: u32, wparam: usize, lparam: isize) -> isize {
    let panel: *mut Panel = &raw mut W.panels[GetWindowLongPtrW(window, GWLP_USERDATA) as usize];
    match message {
        WM_SIZE => {
            if !(*panel).window.is_null() {
                let index: i32 = panel.offset_from((&raw mut W.panels).cast::<Panel>()) as i32;
                if index == W.tab {
                    layout_panel(index);
                } else {
                    (*panel).dirty = true;
                }
            }
            return 0;
        }
        WM_ERASEBKGND => {
            return 1;
        }
        WM_PAINT => {
            paint_panel(panel);
            return 0;
        }
        WM_VSCROLL => {
            let mut client: RECT = zeroed();
            let mut info: SCROLLINFO =
                SCROLLINFO { cbSize: size_of::<SCROLLINFO>() as u32, fMask: SIF_TRACKPOS, ..zeroed() };
            GetClientRect(window, &raw mut client);
            GetScrollInfo(window, SB_VERT, &raw mut info);
            match low_word(wparam) {
                SB_LINEUP => {
                    scroll_panel(panel, (*panel).scroll - ui_px(48));
                }
                SB_LINEDOWN => {
                    scroll_panel(panel, (*panel).scroll + ui_px(48));
                }
                SB_PAGEUP => {
                    scroll_panel(panel, (*panel).scroll - client.bottom);
                }
                SB_PAGEDOWN => {
                    scroll_panel(panel, (*panel).scroll + client.bottom);
                }
                SB_THUMBTRACK | SB_THUMBPOSITION => {
                    scroll_panel(panel, info.nTrackPos);
                }
                SB_TOP => {
                    scroll_panel(panel, 0);
                }
                SB_BOTTOM => {
                    scroll_panel(panel, (*panel).content_height);
                }
                _ => {}
            }
            return 0;
        }
        WM_MOUSEWHEEL => {
            let mut lines: u32 = 3;
            SystemParametersInfoW(SPI_GETWHEELSCROLLLINES, 0, (&raw mut lines).cast::<void>(), 0);
            if (lines == u32::MAX) || (lines > 20) {
                lines = 10;
            }
            scroll_panel(
                panel,
                (*panel).scroll - MulDiv(wheel_delta(wparam), lines as i32 * ui_px(28), WHEEL_DELTA as i32),
            );
            return 0;
        }
        WM_CTLCOLORSTATIC | WM_CTLCOLOREDIT | WM_CTLCOLORLISTBOX | WM_CTLCOLORBTN => {
            return ui_on_ctlcolor(message, wparam as *mut void, lparam as *mut void);
        }
        WM_DRAWITEM => {
            if ui_on_draw_item(lparam as *const DRAWITEMSTRUCT) {
                return TRUE as isize;
            }
        }
        WM_COMMAND | WM_NOTIFY => {
            return SendMessageW(GetParent(window), message, wparam, lparam);
        }
        _ => {}
    }
    DefWindowProcW(window, message, wparam, lparam)
}

unsafe fn selected_unit(controls: *const TimingControls) -> i32 {
    let unit: i32 = SendMessageW((*controls).interval_unit, CB_GETCURSEL, 0, 0) as i32;
    if !(0..INTERVAL_UNIT_COUNT).contains(&unit) {
        (*(*controls).timing).interval_unit
    } else {
        unit
    }
}

// The saved interval, counted in its unit.
unsafe fn interval_count(controls: *const TimingControls) -> i32 {
    (*(*controls).timing).interval_minutes / interval_unit_minutes((*(*controls).timing).interval_unit)
}

// The interval the boxes describe, in minutes and within the allowed range. A box that is empty or holds
// something other than a number (it can be pasted in) keeps the saved number.
unsafe fn read_interval(controls: *const TimingControls) -> i32 {
    let mut text: [u16; 16] = [0; 16];
    let mut count: i32 = 0;
    get_text((*controls).interval, text.as_mut_ptr(), 16, true);
    {
        let mut p: *const u16 = text.as_ptr();
        while *p != 0 {
            if ((*p < b'0' as u16) || (*p > b'9' as u16)) || (count > 100000) {
                text[0] = 0;
                break;
            }
            count = (count * 10) + ((*p) as i32 - b'0' as i32);
            p = p.add(1);
        }
    }
    interval_from_unit(if text[0] != 0 { count } else { interval_count(controls) }, selected_unit(controls))
}

unsafe fn show_interval(controls: *const TimingControls) {
    let mut text: [u16; 16] = [0; 16];
    wide_format(text.as_mut_ptr(), 16, &[Number(interval_count(controls))]);
    ui_set_text((*controls).interval, text.as_ptr());
}

unsafe fn selected_days(controls: *const TimingControls) -> i32 {
    let mut days: i32 = 0;
    for i in 0..7 {
        if is_checked((*controls).days[i as usize]) {
            days |= 1 << i;
        }
    }
    days
}

// Keep the other mode's values from the settings model until its controls
// exist. In particular, CB_GETCURSEL on a null handle would reset a saved time.
unsafe fn read_timing(controls: *const TimingControls) -> ScheduleTiming {
    let mut timing = *(*controls).timing;
    timing.mode =
        if SendMessageW((*controls).mode, CB_GETCURSEL, 0, 0) == 1 { SCHEDULE_DAILY } else { SCHEDULE_INTERVAL };
    if !(*controls).interval.is_null() {
        timing.interval_minutes = read_interval(controls);
        timing.interval_unit = selected_unit(controls);
    }
    if !(*controls).hour.is_null() && !(*controls).minute.is_null() {
        let hour = SendMessageW((*controls).hour, CB_GETCURSEL, 0, 0) as i32;
        let minute = SendMessageW((*controls).minute, CB_GETCURSEL, 0, 0) as i32;
        let days = selected_days(controls);
        if (0..24).contains(&hour) {
            timing.daily_hour = hour;
        }
        if (0..60).contains(&minute) {
            timing.daily_minute = minute;
        }
        if days != 0 {
            timing.daily_days = days;
        }
    }
    timing
}

unsafe fn enable_timing(controls: *const TimingControls, enabled: bool) {
    let controls = &*controls;
    enable(controls.mode, enabled);
    if !controls.interval.is_null() {
        for h in [controls.interval, controls.interval_down, controls.interval_up, controls.interval_unit] {
            enable(h, enabled);
        }
    }
    if !controls.hour.is_null() {
        enable(controls.hour, enabled);
        enable(controls.minute, enabled);
        for day in controls.days {
            enable(day, enabled);
        }
    }
}

// The list has its own themed scrollbar. Fill it once while closed, without
// repainting for every insertion. An incomplete list retries on the next refresh.
unsafe fn fill_time_choices(combo: *mut void, count: i32, saved: i32) {
    if SendMessageW(combo, CB_GETCOUNT, 0, 0) != 0 {
        return;
    }
    let mut info: COMBOBOXINFO = COMBOBOXINFO { cbSize: size_of::<COMBOBOXINFO>() as u32, ..zeroed() };
    let list: *mut void = if GetComboBoxInfo(combo, &raw mut info) != 0 { info.hwndList } else { null_mut() };
    if !list.is_null() {
        SetWindowTheme(list, w!(""), w!(""));
        SendMessageW(list, WM_SETREDRAW, FALSE as usize, 0);
    }
    SendMessageW(combo, CB_INITSTORAGE, count as usize, 512);
    let mut i: i32;
    i = 0;
    while i < count {
        let mut item: [u16; 32] = [0; 32];
        if count == 24 {
            wide_format(
                item.as_mut_ptr(),
                32,
                &[
                    Number(if (i % 12) != 0 { i % 12 } else { 12 }),
                    Text(w!(" ")),
                    Text(if i < 12 { w!("AM") } else { w!("PM") }),
                ],
            );
        } else {
            wide_format(item.as_mut_ptr(), 32, &[Text(w!(":")), Padded(i as u32, 2)]);
        }
        if SendMessageW(combo, CB_ADDSTRING, 0, item.as_mut_ptr() as isize) != i as isize {
            break;
        }
        i += 1;
    }
    if i == count {
        SendMessageW(combo, CB_SETCURSEL, saved as usize, 0);
    } else {
        SendMessageW(combo, CB_RESETCONTENT, 0, 0);
    }
    if !list.is_null() {
        SendMessageW(list, WM_SETREDRAW, TRUE as usize, 0);
        ui_theme_scrollbars(list);
    }
}

// The hidden set of time controls can be expensive to create, especially
// its themed drop-down lists. Build it only when the user first chooses it.
unsafe fn show_timing_mode(controls: *mut TimingControls) {
    let daily = SendMessageW((*controls).mode, CB_GETCURSEL, 0, 0) == 1;
    let needs_controls =
        if daily { (*controls).time_label.is_null() } else { (*controls).interval_label.is_null() };
    if needs_controls {
        let initializing = W.initializing;
        W.initializing = true;
        create_time_fields(controls, daily, true);
        W.initializing = initializing;
        request_layout((*controls).mode);
    }
    let fields = *controls;
    if daily {
        fill_time_choices(fields.hour, 24, (*fields.timing).daily_hour);
        fill_time_choices(fields.minute, 60, (*fields.timing).daily_minute);
    }
    if !fields.interval_label.is_null() {
        for h in
            [fields.interval_label, fields.interval, fields.interval_down, fields.interval_up, fields.interval_unit]
        {
            show(h, !daily);
        }
    }
    if !fields.time_label.is_null() {
        for h in [fields.time_label, fields.hour, fields.minute, fields.days_label] {
            show(h, daily);
        }
        for day in fields.days {
            show(day, daily);
        }
    }
}

unsafe fn refresh_schedule_text() {
    let mut text: [u16; 200] = [0; 200];
    let mut when: [u16; 120] = [0; 120];
    if !(*W.settings).schedule_enabled {
        write_message(text.as_mut_ptr(), 200, "Scheduled checks are off");
    } else if (*W.settings).next_run.has {
        time_format_local(
            (*W.settings).next_run.ticks,
            w!("ddd, MMM d"),
            w!(" at "),
            w!("h:mm tt"),
            when.as_mut_ptr(),
            120,
        );
        wide_format(text.as_mut_ptr(), 200, &[Text(w!("Next scheduled check: ")), Text(when.as_ptr())]);
    } else {
        write_message(text.as_mut_ptr(), 200, "Scheduled checks are enabled.");
    }

    set_text(W.schedule_detail, text.as_ptr());
    set_text(W.next_run_text, if busy() { w!("Update check in progress") } else { text.as_mut_ptr() });
}

// The key is only used to ask Pulsarr whether it is busy before an automatic install.
// A saved key keeps the panel visible so it can be changed or cleared.
unsafe fn refresh_pulsarr_key_panel() {
    if W.pulsarr_key.is_null() {
        return;
    }
    let pulsarr: *const ProgramSettings = program(APP_PULSARR);
    let visible: bool = (((*pulsarr).enabled && (*pulsarr).auto_install) && (*pulsarr).wait_while_in_use)
        && (W.pulsarr_needs_key || ((*pulsarr).api_key[0] != 0));
    show(W.pulsarr_key_title, visible);
    show(W.pulsarr_key_description, visible);
    show(W.pulsarr_key, visible);
    show(W.pulsarr_key_show, visible);
    show(W.find_pulsarr_key, visible);
    show(W.pulsarr_key_status, visible);
}

unsafe fn refresh_preferences() {
    let mut text: [u16; 80] = [0; 80];
    let mut count: i32 = 0;
    show_timing_mode(&raw mut W.schedule_timing);
    enable_timing(&raw mut W.schedule_timing, is_checked(W.schedule_toggle) && !busy());
    show_timing_mode(&raw mut W.app_update_timing);
    enable(W.start_minimized, is_checked(W.tray_toggle));
    set_text(
        W.background_text,
        if is_checked(W.tray_toggle) {
            w!("Close to tray enabled")
        } else {
            w!("Closing the window exits the app")
        },
    );
    for i in 0..APP_COUNT {
        if (*(W.rows[i as usize].settings)).enabled {
            count += 1;
        }
        refresh_row(&raw mut W.rows[i as usize]);
        enable_row(&raw mut W.rows[i as usize]);
    }
    wide_format(
        text.as_mut_ptr(),
        80,
        &[Number(count), Text(w!(" of ")), Number(APP_COUNT), Text(w!(" apps monitored"))],
    );
    set_text(W.monitored_text, text.as_ptr());
    refresh_pulsarr_key_panel();
    refresh_schedule_text();
    refresh_app_update_controls();
    InvalidateRect(W.panels[1].window, null(), FALSE);
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum Save {
    Preferences,
    Connections,
    BeforeCheck,
    Reviewed,
}

unsafe fn save_settings(mode: Save) -> bool {
    const THEMES: [*const u16; 3] = [w!("Dark"), w!("Light"), w!("System")];
    if W.initializing {
        return true;
    }
    let settings: *mut AppSettings = W.settings;
    let mut error: [u16; MSGN] = [0; MSGN];
    let mut text: [u16; MSGN] = [0; MSGN];
    let mut timing: ScheduleTiming = read_timing(&raw mut W.schedule_timing);
    let schedule: bool = is_checked(W.schedule_toggle);
    let theme: i32 = SendMessageW(W.theme, CB_GETCURSEL, 0, 0) as i32;
    let schedule_changed: bool = ((((((*settings).schedule_enabled != schedule)
        || ((*settings).schedule.mode != timing.mode))
        || ((*settings).schedule.interval_minutes != timing.interval_minutes))
        || ((*settings).schedule.daily_hour != timing.daily_hour))
        || ((*settings).schedule.daily_minute != timing.daily_minute))
        || ((*settings).schedule.daily_days != timing.daily_days);
    str_copy(
        (&raw mut (*settings).theme).cast::<u16>(),
        16,
        THEMES[(if !(0..=2).contains(&theme) { 0 } else { theme }) as usize],
    );
    (*settings).schedule_enabled = schedule;
    (*settings).schedule = timing;
    (*settings).minimize_to_tray = is_checked(W.tray_toggle);
    (*settings).start_minimized = is_checked(W.start_minimized);
    (*settings).app_update_check = is_checked(W.app_update_check_toggle);
    (*settings).app_update_install = is_checked(W.app_update_install_toggle);
    (*settings).app_update_timing = read_timing(&raw mut W.app_update_timing);
    if mode != Save::Preferences {
        get_text(W.radarr_url, (&raw mut (*program(APP_RADARR)).server_url).cast::<u16>(), URLN as i32, true);
        get_text(W.radarr_key, (&raw mut (*program(APP_RADARR)).api_key).cast::<u16>(), KEYN as i32, true);
        get_text(W.sonarr_url, (&raw mut (*program(APP_SONARR)).server_url).cast::<u16>(), URLN as i32, true);
        get_text(W.sonarr_key, (&raw mut (*program(APP_SONARR)).api_key).cast::<u16>(), KEYN as i32, true);
    }
    if mode == Save::BeforeCheck {
        prepare_http(&*settings);
    }
    if schedule_changed {
        if schedule {
            (*settings).next_run = coordinator_compute_next_run(&raw mut timing, dto_now());
        } else {
            (*settings).next_run.has = false;
        }
    }
    let ok: bool = if mode == Save::Reviewed {
        store_save_reviewed(W.store, settings, error.as_mut_ptr(), MSGN)
    } else {
        store_save_if_changed(W.store, settings, error.as_mut_ptr(), MSGN)
    };
    if ok {
        set_message(W.settings_status, "Preferences saved.");
    } else {
        wide_format(text.as_mut_ptr(), MSGN, &[Text(w!("Could not save preferences: ")), Text(error.as_ptr())]);
        set_text(W.settings_status, text.as_ptr());
        show_summary(w!("Preferences could not be saved"), error.as_ptr(), NOTICE_ERROR);
    }
    ok
}

unsafe fn preference_changed() {
    if W.initializing {
        return;
    }
    save_settings(Save::Preferences);
    refresh_preferences();
}

#[inline(never)]
unsafe fn apply_theme() {
    let dark: bool = if wide_cmp((&raw const (*W.settings).theme).cast::<u16>(), w!("Light")) == 0 {
        false
    } else {
        if wide_cmp((&raw const (*W.settings).theme).cast::<u16>(), w!("System")) == 0 {
            ui_system_uses_dark()
        } else {
            true
        }
    };
    let mut value: i32 = dark as i32;
    ui_set_theme(dark);
    DwmSetWindowAttribute(W.window, 20, (&raw mut value).cast::<void>(), size_of::<i32>() as u32);
    for i in 0..2 {
        ui_theme_scrollbars(W.panels[i as usize].window);
    }
    ui_refresh_controls(W.window);
}

// Synchronize hidden settings just before showing them. Most checks
// start and finish on Updates without changing any lasting preference.
unsafe fn set_settings_busy(is_busy: bool) {
    let connection_controls = !is_busy && !W.retrieving_keys;
    let schedule = !is_busy && (*W.settings).schedule_enabled;
    enable(W.schedule_check_now, connection_controls);
    enable(W.save_connections, connection_controls);
    enable(W.find_keys, connection_controls);
    enable(W.radarr_url, connection_controls);
    enable(W.radarr_key, connection_controls);
    enable(W.sonarr_url, connection_controls);
    enable(W.sonarr_key, connection_controls);
    if !W.pulsarr_key.is_null() {
        enable(W.pulsarr_key, connection_controls);
        enable(W.find_pulsarr_key, connection_controls);
    }
    enable(W.schedule_toggle, !is_busy && ((*W.store).load_warning[0] == 0));
    enable_timing(&raw mut W.schedule_timing, schedule);
    if !W.administrator.action.is_null() {
        enable(W.administrator.action, connection_controls);
    }
    enable(W.startup, !app_is_development() && connection_controls);
    for i in 0..APP_COUNT {
        enable(W.rows[i as usize].usage, !is_busy);
    }
    refresh_app_update_controls();
    InvalidateRect(W.panels[1].window, null(), FALSE);
}

unsafe fn set_busy(is_busy: bool) {
    // Make the final text available to accessibility clients before the
    // next check can start, even if the layout message is still queued.
    if !is_busy {
        for i in 0..APP_COUNT {
            let row = &raw mut W.rows[i as usize];
            if (*row).text_changed {
                update_row_text(row);
            }
        }
    }
    let connection_controls = !is_busy && !W.retrieving_keys;
    enable(W.check, connection_controls);
    enable(W.install, !app_is_development() && connection_controls);
    ui_spinner_set(W.busy_ring, is_busy);
    for i in 0..APP_COUNT {
        W.rows[i as usize].editable = !is_busy;
        enable_row(&raw mut W.rows[i as usize]);
    }
    refresh_schedule_text();
    if W.tab == 1 {
        set_settings_busy(is_busy);
    }
}

struct RunJob {
    snapshot: RunSnapshot,
    install: bool,
    scheduled: bool,
}

unsafe fn post_copy(message: u32, wparam: usize, data: *const void, size: usize) {
    let copy: *mut void = xmalloc(size);
    copy_bytes(copy, data, size);
    post_owned(message, wparam, copy);
}

unsafe fn post_owned(message: u32, wparam: usize, copy: *mut void) {
    if PostMessageW(W.window, message, wparam, copy as isize) == 0 {
        release(copy);
    }
}

unsafe extern "system" fn on_result(_context: *mut void, result: *const UpdateResult) {
    let update = xmalloc::<RowUpdate>(size_of::<RowUpdate>());
    update.write(RowUpdate {
        id: (*result).id,
        state: (*result).state,
        installed_version: (*result).installed_version,
        available_version: (*result).available_version,
        message: (*result).message,
    });
    post_owned(WM_APP_RESULT, 0, update.cast());
}

unsafe extern "system" fn on_activity(_context: *mut void, entry: *const ActivityEntry) {
    post_copy(WM_APP_ACTIVITY, 0, entry.cast::<void>(), size_of::<ActivityEntry>());
}

unsafe extern "system" fn on_busy(_context: *mut void, is_busy: bool) {
    // start_run disables the controls before the next window message.
    if !is_busy {
        PostMessageW(W.window, WM_APP_BUSY, 0, 0);
    }
}

unsafe fn sync_busy() {
    // Completion can arrive from both the worker and the coordinator.
    let current: bool = busy();
    if current == W.rows[0].editable {
        set_busy(current);
    }
}

unsafe extern "system" fn on_summary(_context: *mut void, summary: *const u16, finished: bool) {
    post_copy(
        WM_APP_SUMMARY,
        finished as usize,
        summary.cast::<void>(),
        (wide_len(summary) + 1) * size_of::<u16>(),
    );
}

unsafe extern "system" fn run_thread(parameter: *mut void) -> u32 {
    let RunJob { snapshot, install, scheduled } = parameter.cast::<RunJob>().read();
    release(parameter);
    let waiting = coordinator_execute(W.coordinator, snapshot, install);
    PostMessageW(W.window, WM_APP_RUN_DONE, waiting as usize, scheduled as isize);
    0
}

// Check-only runs own their snapshot and may reuse a Windows worker.
// Tell the pool about network waits. Installers keep their dedicated thread.
unsafe extern "system" fn check_callback(instance: isize, job: *mut void) {
    windows_sys::Win32::System::Threading::CallbackMayRunLong(instance);
    run_thread(job);
}

unsafe fn start_run(install: bool, scheduled: bool) {
    use windows_sys::Win32::System::Threading::TrySubmitThreadpoolCallback;
    let Some(snapshot) = coordinator_begin(W.coordinator) else { return };
    let job = xmalloc::<RunJob>(size_of::<RunJob>());
    job.write(RunJob { snapshot, install: install && !app_is_development(), scheduled });
    // The job has its own snapshot. Let I/O overlap the control updates.
    let queued = !(*job).install && TrySubmitThreadpoolCallback(Some(check_callback), job.cast(), null()) != 0;
    if queued || start_thread(Some(run_thread), job) {
        set_busy(true);
    } else {
        atomic_set(&raw mut (*W.coordinator).busy, 0);
        set_busy(false);
        if scheduled {
            coordinator_schedule_finished(W.coordinator, 1);
        }
        show_summary(
            w!("Check could not start"),
            w!("Windows could not start the update check. Try again."),
            NOTICE_ERROR,
        );
    }
}

unsafe fn run_updates(install: bool) {
    if (busy() || W.retrieving_keys) || W.exiting {
        return;
    }
    if W.app_update_busy {
        show_summary(w!("Please wait"), w!("Media Center Updater is checking for or installing a new version of itself. Try again in a moment."), NOTICE_INFO);
        return;
    }
    if !save_settings(Save::BeforeCheck) {
        return;
    }
    let mut any: bool = false;
    for i in 0..(*W.settings).program_count {
        any = any || (*W.settings).programs[i as usize].enabled;
    }
    if !any {
        show_summary(
            w!("Choose an application"),
            w!("Turn on Monitor for at least one app before checking for updates."),
            NOTICE_WARNING,
        );
        return;
    }
    start_run(install, false);
}

#[repr(C)]
#[derive(Clone, Copy)]
struct DiscoveryJob {
    replace: bool,
    has_radarr: bool,
    has_sonarr: bool,
    has_pulsarr_key: bool,
    pulsarr_needs_key: bool,
    radarr_url: [u16; URLN],
    sonarr_url: [u16; URLN],
    radarr_key: [u16; KEYN],
    sonarr_key: [u16; KEYN],
    pulsarr_key: [u16; KEYN],
    radarr: KeyDiscovery,
    sonarr: KeyDiscovery,
    pulsarr_found: KeyDiscovery,
    startup: i32,
    startup_error: [u16; 200],
    pulsarr: PulsarrSetup,
}

unsafe fn show_startup_state(state: i32, error: *const u16) {
    set_checked(W.startup, state == STARTUP_ON);
    if state == STARTUP_UNKNOWN {
        set_text(W.settings_status, error);
    }
}

unsafe extern "system" fn discovery_thread(parameter: *mut void) -> u32 {
    let job: *mut DiscoveryJob = parameter.cast::<DiscoveryJob>();
    if !(*job).replace {
        (*job).startup = startup_state((&raw mut (*job).startup_error).cast::<u16>(), 200);
    }
    check_pulsarr_setup(&raw mut (*job).pulsarr);
    (*job).pulsarr_needs_key = (*job).pulsarr.supported && pulsarr_requires_api_key(null());
    (*job).has_radarr = (*job).replace || str_blank((&raw const (*job).radarr_key).cast::<u16>());
    if (*job).has_radarr {
        discover_api_key(APP_RADARR, (&raw const (*job).radarr_url).cast::<u16>(), null(), &raw mut (*job).radarr);
    }
    (*job).has_sonarr = (*job).replace || str_blank((&raw const (*job).sonarr_key).cast::<u16>());
    if (*job).has_sonarr {
        discover_api_key(APP_SONARR, (&raw const (*job).sonarr_url).cast::<u16>(), null(), &raw mut (*job).sonarr);
    }
    (*job).has_pulsarr_key =
        (*job).pulsarr_needs_key && ((*job).replace || str_blank((&raw const (*job).pulsarr_key).cast::<u16>()));
    if (*job).has_pulsarr_key {
        discover_pulsarr_api_key(null(), &raw mut (*job).pulsarr_found);
    }
    if PostMessageW(W.window, WM_APP_DISCOVERY, 0, job as isize) == 0 {
        erase(job, size_of::<DiscoveryJob>());
        release(job);
    }
    0
}

unsafe fn refresh_detected_setup(replace_existing_keys: bool) {
    if (W.retrieving_keys || busy()) || W.exiting {
        return;
    }
    W.retrieving_keys = true;
    set_busy(busy());
    ui_spinner_set(W.key_search_ring, true);
    set_message(W.key_search_status, "Looking in this PC's application settings...");
    let job: *mut DiscoveryJob = xalloc::<DiscoveryJob>(size_of::<DiscoveryJob>());
    (*job).replace = replace_existing_keys;
    get_text(W.radarr_url, (&raw mut (*job).radarr_url).cast::<u16>(), URLN as i32, true);
    get_text(W.sonarr_url, (&raw mut (*job).sonarr_url).cast::<u16>(), URLN as i32, true);
    get_text(W.radarr_key, (&raw mut (*job).radarr_key).cast::<u16>(), KEYN as i32, false);
    get_text(W.sonarr_key, (&raw mut (*job).sonarr_key).cast::<u16>(), KEYN as i32, false);
    if !W.pulsarr_key.is_null() {
        get_text(W.pulsarr_key, (&raw mut (*job).pulsarr_key).cast::<u16>(), KEYN as i32, false);
    }
    if !start_thread(Some(discovery_thread), job) {
        W.retrieving_keys = false;
        ui_spinner_set(W.key_search_ring, false);
        set_busy(busy());
        if !replace_existing_keys && !app_is_development() {
            let mut error: [u16; 200] = [0; 200];
            let state: i32 = startup_state(error.as_mut_ptr(), 200);
            show_startup_state(state, error.as_ptr());
        }
        set_message(W.key_search_status, "Windows could not start the setup check. Try Find API keys again.");
    }
}

unsafe fn apply_pulsarr_key(result: *const KeyDiscovery, original_key: *const u16) -> bool {
    let mut current: [u16; KEYN] = [0; KEYN];
    get_text(W.pulsarr_key, current.as_mut_ptr(), KEYN as i32, false);
    if wide_cmp(current.as_ptr(), original_key) != 0 {
        set_message(W.pulsarr_key_status, "Your latest change was kept. Choose Find key again to replace it.");
        return false;
    }
    set_text(W.pulsarr_key_status, (&raw const (*result).message).cast::<u16>());
    if !(*result).found {
        return false;
    }
    // Set the saved key first so the box's change notification sees nothing new to save.
    str_copy(
        (&raw mut (*program(APP_PULSARR)).api_key).cast::<u16>(),
        KEYN,
        (&raw const (*result).api_key).cast::<u16>(),
    );
    SetWindowTextW(W.pulsarr_key, (&raw const (*result).api_key).cast::<u16>());
    true
}

unsafe fn apply_discovered_key(
    id: i32,
    result: *const KeyDiscovery,
    address_box: *mut void,
    key_box: *mut void,
    status: *mut void,
    original_address: *const u16,
    original_key: *const u16,
) -> bool {
    let name: *const u16 = app_name(id);
    let mut address: [u16; URLN] = [0; URLN];
    let mut key: [u16; KEYN] = [0; KEYN];
    let mut text: [u16; MSGN + 64] = [0; MSGN + 64];
    get_text(address_box, address.as_mut_ptr(), URLN as i32, true);
    get_text(key_box, key.as_mut_ptr(), KEYN as i32, false);
    if (wide_cmp(address.as_ptr(), original_address) != 0) || (wide_cmp(key.as_ptr(), original_key) != 0) {
        wide_format(
            text.as_mut_ptr(),
            MSGN + 64,
            &[
                Text(name),
                Text(w!(
                    ": Your latest changes were kept. Choose Find API keys again to search with the new details."
                )),
            ],
        );
        set_text(status, text.as_ptr());
        return false;
    }
    if result.is_null() {
        wide_format(text.as_mut_ptr(), MSGN + 64, &[Text(name), Text(w!(": A saved key is already filled in. Find API keys again can refresh it from the app's settings."))]);
        set_text(status, text.as_ptr());
        return false;
    }
    wide_format(
        text.as_mut_ptr(),
        MSGN + 64,
        &[Text(name), Text(w!(": ")), Text((&raw const (*result).message).cast::<u16>())],
    );
    set_text(status, text.as_ptr());
    if !(*result).found {
        return false;
    }
    SetWindowTextW(key_box, (&raw const (*result).api_key).cast::<u16>());
    str_copy((&raw mut (*program(id)).server_url).cast::<u16>(), URLN, original_address);
    str_copy((&raw mut (*program(id)).api_key).cast::<u16>(), KEYN, (&raw const (*result).api_key).cast::<u16>());
    true
}

unsafe fn discovery_finished(job: *mut DiscoveryJob) {
    let mut error: [u16; MSGN] = [0; MSGN];
    let mut text: [u16; 160] = [0; 160];
    let mut filled: i32 = 0;
    let mut saved: bool = true;
    if !(*job).replace {
        show_startup_state((*job).startup, (&raw const (*job).startup_error).cast::<u16>());
    }
    if apply_discovered_key(
        APP_RADARR,
        if (*job).has_radarr { &raw mut (*job).radarr } else { null() },
        W.radarr_url,
        W.radarr_key,
        W.radarr_key_status,
        (&raw const (*job).radarr_url).cast::<u16>(),
        (&raw const (*job).radarr_key).cast::<u16>(),
    ) {
        filled += 1;
    }
    if apply_discovered_key(
        APP_SONARR,
        if (*job).has_sonarr { &raw mut (*job).sonarr } else { null() },
        W.sonarr_url,
        W.sonarr_key,
        W.sonarr_key_status,
        (&raw const (*job).sonarr_url).cast::<u16>(),
        (&raw const (*job).sonarr_key).cast::<u16>(),
    ) {
        filled += 1;
    }
    if (*job).pulsarr_needs_key && W.pulsarr_key.is_null() {
        create_pulsarr_key_fields(W.panels[1].window, true);
    }
    if (*job).has_pulsarr_key
        && apply_pulsarr_key(&raw mut (*job).pulsarr_found, (&raw const (*job).pulsarr_key).cast::<u16>())
    {
        filled += 1;
    }
    info_set(
        &raw mut W.pulsarr_setup,
        if (*job).pulsarr.supported {
            w!("This PC meets Pulsarr's requirement")
        } else {
            w!("Pulsarr setup needs attention")
        },
        (&raw const (*job).pulsarr.message).cast::<u16>(),
        if (*job).pulsarr.supported { NOTICE_SUCCESS } else { NOTICE_WARNING },
    );
    W.pulsarr_needs_key = (*job).pulsarr_needs_key;
    refresh_pulsarr_key_panel();
    // Save only the retrieved connections, not other edits still waiting in the form.
    if filled > 0 {
        saved = store_save(W.store, W.settings, error.as_mut_ptr(), MSGN);
    }
    if !saved {
        set_message(W.key_search_status, "The setup check or saving could not finish. Any keys already shown have been kept. Try Find API keys again, or use Save connections.");
    } else if filled == 1 {
        set_text(
            W.key_search_status,
            w!("One API key was found, filled in, and saved securely. See each app's result."),
        );
    } else if filled > 1 {
        wide_format(
            text.as_mut_ptr(),
            160,
            &[Number(filled), Text(w!(" API keys were found, filled in, and saved securely."))],
        );
        set_text(W.key_search_status, text.as_ptr());
    } else {
        set_text(
            W.key_search_status,
            if (*job).replace {
                w!("Search finished. No replacement keys were found. Any keys already entered have been kept.")
            } else {
                w!("Setup check finished. Any saved or manually entered keys have been kept. Use Find API keys again to refresh them.")
            },
        );
    }

    W.retrieving_keys = false;
    ui_spinner_set(W.key_search_ring, false);
    set_busy(busy());
}

#[repr(C)]
#[derive(Clone, Copy)]
struct PulsarrKeyJob {
    original_key: [u16; KEYN],
    found: KeyDiscovery,
}

unsafe extern "system" fn pulsarr_key_thread(parameter: *mut void) -> u32 {
    let job: *mut PulsarrKeyJob = parameter.cast::<PulsarrKeyJob>();
    discover_pulsarr_api_key(null(), &raw mut (*job).found);
    if PostMessageW(W.window, WM_APP_PULSARR_KEY, 0, job as isize) == 0 {
        erase(job, size_of::<PulsarrKeyJob>());
        release(job);
    }
    0
}

unsafe fn find_pulsarr_key() {
    if (W.retrieving_keys || busy()) || W.exiting {
        return;
    }
    W.retrieving_keys = true;
    set_busy(busy());
    set_message(W.pulsarr_key_status, "Looking in Pulsarr's database on this PC...");
    let job: *mut PulsarrKeyJob = xalloc::<PulsarrKeyJob>(size_of::<PulsarrKeyJob>());
    get_text(W.pulsarr_key, (&raw mut (*job).original_key).cast::<u16>(), KEYN as i32, false);
    if !start_thread(Some(pulsarr_key_thread), job) {
        W.retrieving_keys = false;
        set_busy(busy());
        set_message(W.pulsarr_key_status, "Windows could not start the search. Try Find key again.");
    }
}

unsafe fn pulsarr_key_finished(job: *mut PulsarrKeyJob) {
    let mut error: [u16; MSGN] = [0; MSGN];
    // Never show database details or key values.
    if apply_pulsarr_key(&raw mut (*job).found, (&raw const (*job).original_key).cast::<u16>())
        && !store_save(W.store, W.settings, error.as_mut_ptr(), MSGN)
    {
        set_message(W.pulsarr_key_status, "The key could not be saved. Try Find key again.");
    }
    W.retrieving_keys = false;
    set_busy(busy());
}

// A startup check or retry takes precedence over the previous successful check.
unsafe fn next_check_time(settings: &AppSettings, attempt: i64) -> i64 {
    if attempt != 0 {
        return attempt;
    }
    if !settings.last_app_update_check.has {
        return 0;
    }
    coordinator_compute_next_run(&settings.app_update_timing, settings.last_app_update_check).ticks
}

unsafe fn next_app_update_check() -> i64 {
    next_check_time(&*W.settings, W.next_app_update_attempt)
}

unsafe fn refresh_app_update_controls() {
    let installed: bool = self_update_is_installed_copy();
    let checking: bool = installed && is_checked(W.app_update_check_toggle);
    let mut text: [u16; 200] = [0; 200];
    let mut when: [u16; 120] = [0; 120];
    enable(W.app_update_check_toggle, installed);
    enable(W.app_update_install_toggle, checking);
    enable_timing(&raw mut W.app_update_timing, checking);
    // Nothing more is looked for once a new version has been found.
    text[0] = 0;
    if checking && !W.has_app_update {
        let next: i64 = next_app_update_check();
        if next <= time_now() {
            write_message(text.as_mut_ptr(), 200, "Next automatic check: in a moment.");
        } else {
            time_format_local(next, w!("ddd, MMM d"), w!(" at "), w!("h:mm tt"), when.as_mut_ptr(), 120);
            wide_format(text.as_mut_ptr(), 200, &[Text(w!("Next automatic check: ")), Text(when.as_ptr())]);
        }
    } else if installed && !checking {
        write_message(text.as_mut_ptr(), 200, "Automatic checks are off. You can still check at any time.");
    }

    set_text(W.app_update_next, text.as_ptr());
    enable(W.app_update_check, !W.app_update_busy);
    ui_spinner_set(W.app_update_ring, W.app_update_busy);
    if !W.has_app_update {
        show(W.app_update_install, false);
        return;
    }
    if W.app_update_install.is_null() {
        W.app_update_install =
            ui_button(W.panels[1].window, ID_APP_UPDATE_INSTALL, w!(""), BUTTON_ACCENT, SURFACE_CARD);
        insert_after(W.app_update_install, W.app_update_check);
    }
    show(W.app_update_install, true);
    if installed {
        wide_format(
            text.as_mut_ptr(),
            200,
            &[Text(w!("Install version ")), Text((&raw const W.app_update.version).cast::<u16>())],
        );
    } else {
        str_copy(text.as_mut_ptr(), 200, w!("Open download page"));
    }
    set_text(W.app_update_install, text.as_ptr());
    enable(W.app_update_install, !W.app_update_busy && (!installed || (!busy() && !W.retrieving_keys)));
}

#[repr(C)]
#[derive(Clone, Copy)]
struct UpdateCheckJob {
    automatic: bool,
    result: i32,
    info: SelfUpdateInfo,
    error: [u16; MSGN],
}

unsafe extern "system" fn update_check_thread(parameter: *mut void) -> u32 {
    let job: *mut UpdateCheckJob = parameter.cast::<UpdateCheckJob>();
    (*job).result = self_update_check(
        None,
        null_mut(),
        VERSION_TEXT,
        &raw mut (*job).info,
        (&raw mut (*job).error).cast::<u16>(),
        MSGN,
    );
    if PostMessageW(W.window, WM_APP_UPDATE_CHECKED, 0, job as isize) == 0 {
        release(job);
    }
    0
}

unsafe fn check_app_update(automatic: bool) {
    if W.app_update_busy || W.exiting {
        return;
    }
    W.app_update_busy = true;
    refresh_app_update_controls();
    set_message(W.app_update_status, "Checking for a new version...");
    let job: *mut UpdateCheckJob = xalloc::<UpdateCheckJob>(size_of::<UpdateCheckJob>());
    (*job).automatic = automatic;
    if !start_thread(Some(update_check_thread), job) {
        W.app_update_busy = false;
        W.next_app_update_attempt = time_now() + TICKS_PER_HOUR;
        refresh_app_update_controls();
        set_message(W.app_update_status, "Windows could not start the update check. Try again.");
    }
}

unsafe fn maybe_install_app_update() {
    if ((((W.has_app_update && self_update_may_install(W.settings, true)) && !busy()) && !W.retrieving_keys)
        && !W.dialog_open)
        && (time_now() >= W.next_app_update_attempt)
    {
        install_app_update(true);
    }
}

unsafe fn update_check_finished(job: *mut UpdateCheckJob) {
    let mut text: [u16; MSGN + 160] = [0; MSGN + 160];
    let mut when: [u16; 80] = [0; 80];
    let mut error: [u16; MSGN] = [0; MSGN];
    W.app_update_busy = false;
    if (*job).result == SELF_UPDATE_FAILED {
        W.has_app_update = false;
        W.next_app_update_attempt = time_now() + TICKS_PER_HOUR;
        wide_format(
            text.as_mut_ptr(),
            MSGN + 160,
            &[
                Text(w!("Could not check for a new version. ")),
                Text((&raw const (*job).error).cast::<u16>()),
                Text(if (*job).automatic { w!(" It will try again in an hour.") } else { w!("") }),
            ],
        );
        set_text(W.app_update_status, text.as_ptr());
    } else {
        W.next_app_update_attempt = 0;
        (*W.settings).last_app_update_check = dto_now();
        store_save(W.store, W.settings, error.as_mut_ptr(), MSGN);
        let found: bool = (*job).result == SELF_UPDATE_FOUND;
        let is_new: bool = found
            && (!W.has_app_update
                || (wide_cmp(
                    (&raw const W.app_update.version).cast::<u16>(),
                    (&raw const (*job).info.version).cast::<u16>(),
                ) != 0));
        W.has_app_update = found;
        if found {
            W.app_update = (*job).info;
        }
        if !found {
            format_time(time_now(), when.as_mut_ptr(), 80);
            wide_format(
                text.as_mut_ptr(),
                MSGN + 160,
                &[
                    Text(w!("You have the latest version (")),
                    Text(VERSION_TEXT),
                    Text(w!("). Checked ")),
                    Text(when.as_ptr()),
                    Text(w!(".")),
                ],
            );
            set_text(W.app_update_status, text.as_ptr());
        } else {
            let installed: bool = self_update_is_installed_copy();
            wide_format(
                text.as_mut_ptr(),
                MSGN + 160,
                &[
                    Text(w!("Version ")),
                    Text((&raw const (*job).info.version).cast::<u16>()),
                    Text(w!(" is available. You have ")),
                    Text(VERSION_TEXT),
                    Text(w!(".")),
                ],
            );
            set_text(W.app_update_status, text.as_ptr());
            if is_new {
                wide_format(
                    text.as_mut_ptr(),
                    MSGN + 160,
                    &[
                        Text(w!("Version ")),
                        Text((&raw const (*job).info.version).cast::<u16>()),
                        Text(w!(" is available.")),
                    ],
                );
                log_app_activity(text.as_ptr(), false);
                if !(((*job).automatic && (*W.settings).app_update_install) && installed) {
                    if installed {
                        wide_format(
                            text.as_mut_ptr(),
                            MSGN + 160,
                            &[
                                Text(w!("Version ")),
                                Text((&raw const (*job).info.version).cast::<u16>()),
                                Text(w!(" is ready. Open Settings and choose Install version ")),
                                Text((&raw const (*job).info.version).cast::<u16>()),
                                Text(w!(" under Auto-update.")),
                            ],
                        );
                    } else {
                        wide_format(
                            text.as_mut_ptr(),
                            MSGN + 160,
                            &[
                                Text(w!("Version ")),
                                Text((&raw const (*job).info.version).cast::<u16>()),
                                Text(w!(
                                    " is ready. Open Settings and choose Open download page under Auto-update."
                                )),
                            ],
                        );
                    }
                    show_summary(
                        w!("A new version of Media Center Updater is available"),
                        text.as_ptr(),
                        NOTICE_INFO,
                    );
                }
            }
        }
    }
    refresh_app_update_controls();
    if (*job).automatic {
        maybe_install_app_update();
    }
}

// Called by the 30-second timer. Checks once per app start and then at the chosen times, and installs when allowed.
unsafe fn evaluate_app_update() {
    if (((W.app_update_busy || W.exiting) || ((*W.store).load_warning[0] != 0)) || !self_update_is_installed_copy())
        || !(*W.settings).app_update_check
    {
        return;
    }
    if time_now() < W.next_app_update_attempt {
        return;
    }
    if !W.has_app_update {
        if time_now() < next_app_update_check() {
            return;
        }
        check_app_update(true);
        return;
    }
    maybe_install_app_update();
}

#[repr(C)]
#[derive(Clone, Copy)]
struct UpdateDownloadJob {
    automatic: bool,
    ok: bool,
    info: SelfUpdateInfo,
    data_directory: [u16; PATHN],
    file: [u16; PATHN],
    error: [u16; MSGN],
}

unsafe extern "system" fn update_download_thread(parameter: *mut void) -> u32 {
    let job: *mut UpdateDownloadJob = parameter.cast::<UpdateDownloadJob>();
    (*job).ok = self_update_download(
        None,
        null_mut(),
        &raw mut (*job).info,
        (&raw const (*job).data_directory).cast::<u16>(),
        (&raw mut (*job).file).cast::<u16>(),
        PATHN,
        (&raw mut (*job).error).cast::<u16>(),
        MSGN,
    );
    if PostMessageW(W.window, WM_APP_UPDATE_DOWNLOADED, 0, job as isize) == 0 {
        release(job);
    }
    0
}

unsafe fn install_app_update(automatic: bool) {
    if (!W.has_app_update || W.app_update_busy) || W.exiting {
        return;
    }
    if !self_update_is_installed_copy() {
        if ShellExecuteW(W.window, w!("open"), SELF_UPDATE_RELEASES_PAGE, null(), null(), SW_SHOWNORMAL) as isize
            <= 32
        {
            show_notice(
                w!("The download page could not be opened"),
                w!("Open https://github.com/bommerts/Media-Center-Updater/releases/latest in your browser."),
            );
        }
        return;
    }
    if busy() || W.retrieving_keys {
        set_message(W.app_update_status, "Wait for the current check or installation to finish, then try again.");
        return;
    }
    if !self_update_may_install(W.settings, automatic) || !save_settings(Save::Connections) {
        return;
    }
    W.install_automatic = automatic;
    W.install_canceled = false;
    let mut text: [u16; VERN + 64] = [0; VERN + 64];
    W.app_update_busy = true;
    refresh_app_update_controls();
    wide_format(
        text.as_mut_ptr(),
        VERN + 64,
        &[Text(w!("Downloading version ")), Text((&raw const W.app_update.version).cast::<u16>()), Text(w!("..."))],
    );
    set_text(W.app_update_status, text.as_ptr());
    let job: *mut UpdateDownloadJob = xalloc::<UpdateDownloadJob>(size_of::<UpdateDownloadJob>());
    (*job).automatic = automatic;
    (*job).info = W.app_update;
    str_copy(
        (&raw mut (*job).data_directory).cast::<u16>(),
        PATHN,
        (&raw const (*W.store).data_directory).cast::<u16>(),
    );
    if !start_thread(Some(update_download_thread), job) {
        app_update_failed(w!("Windows could not start the download. Try again."), automatic);
    }
}

unsafe fn app_update_failed(reason: *const u16, automatic: bool) {
    let mut text: [u16; MSGN + 160] = [0; MSGN + 160];
    W.next_app_update_attempt = time_now() + TICKS_PER_HOUR;
    wide_format(
        text.as_mut_ptr(),
        MSGN + 160,
        &[
            Text(w!("Version ")),
            Text((&raw const W.app_update.version).cast::<u16>()),
            Text(w!(" could not be installed. ")),
            Text(reason),
            Text(if automatic { w!(" It will try again in an hour.") } else { w!("") }),
        ],
    );
    set_text(W.app_update_status, text.as_ptr());
    wide_format(
        text.as_mut_ptr(),
        MSGN + 160,
        &[
            Text(w!("Version ")),
            Text((&raw const W.app_update.version).cast::<u16>()),
            Text(w!(" could not be installed. ")),
            Text(reason),
        ],
    );
    log_app_activity(text.as_ptr(), true);
    show_summary(w!("Media Center Updater could not update itself"), reason, NOTICE_WARNING);
    W.app_update_busy = false;
    refresh_app_update_controls();
}

unsafe fn close_window() {
    W.exiting = true;
    tray_remove(&raw mut W.tray);
    DestroyWindow(W.window);
}

unsafe fn cancel_app_install(file: *const u16) -> bool {
    if !W.install_canceled && self_update_may_install(W.settings, W.install_automatic) {
        return false;
    }
    if *file != 0 {
        DeleteFileW(file);
    }
    W.app_update_busy = false;
    set_message(W.app_update_status, "Automatic installation canceled. The update is still available.");
    show_summary(
        w!("Update canceled"),
        w!("Automatic installation was turned off. No setup program was started."),
        NOTICE_INFO,
    );
    refresh_app_update_controls();
    true
}

unsafe fn start_app_installer() {
    let mut error: [u16; MSGN] = [0; MSGN];
    if cancel_app_install((&raw const W.installer_path).cast::<u16>()) {
        return;
    }
    if !self_update_prepare(
        (&raw const W.installer_path).cast::<u16>(),
        (&raw const W.app_update.sha256).cast::<u16>(),
        W.install_in_tray,
        INSTALL_LOCK,
        error.as_mut_ptr(),
        MSGN,
    ) {
        app_update_failed(error.as_ptr(), false);
        return;
    }
    close_window();
}

unsafe fn update_download_finished(job: *mut UpdateDownloadJob) {
    let mut text: [u16; VERN + 160] = [0; VERN + 160];
    if cancel_app_install((&raw const (*job).file).cast::<u16>()) {
        return;
    }
    if !(*job).ok {
        app_update_failed((&raw const (*job).error).cast::<u16>(), (*job).automatic);
        return;
    }
    if busy() {
        // An app update started during the download. Try again once it has finished.
        W.next_app_update_attempt = time_now() + (5 * TICKS_PER_MINUTE);
        wide_format(
            text.as_mut_ptr(),
            VERN + 160,
            &[
                Text(w!("Version ")),
                Text((&raw const W.app_update.version).cast::<u16>()),
                Text(w!(" is downloaded. It will install after the current app updates finish.")),
            ],
        );
        set_text(W.app_update_status, text.as_ptr());
        W.app_update_busy = false;
        refresh_app_update_controls();
        return;
    }
    str_copy((&raw mut W.installer_path).cast::<u16>(), PATHN, (&raw const (*job).file).cast::<u16>());
    W.install_in_tray = W.hidden_to_tray;
    wide_format(
        text.as_mut_ptr(),
        VERN + 160,
        &[
            Text(w!("Installing version ")),
            Text((&raw const W.app_update.version).cast::<u16>()),
            Text(w!(". Media Center Updater will close and reopen.")),
        ],
    );
    log_app_activity(text.as_ptr(), false);
    if W.install_in_tray {
        start_app_installer();
        return;
    }
    // Give the user a moment to read what is about to happen before the window closes.
    wide_format(
        text.as_mut_ptr(),
        VERN + 160,
        &[
            Text(w!("Installing version ")),
            Text((&raw const W.app_update.version).cast::<u16>()),
            Text(w!(". Media Center Updater will close, show the setup progress, then reopen.")),
        ],
    );
    set_text(W.app_update_status, text.as_ptr());
    wide_format(
        text.as_mut_ptr(),
        VERN + 160,
        &[Text(w!("Installing version ")), Text((&raw const W.app_update.version).cast::<u16>())],
    );
    show_summary(text.as_ptr(), w!("Media Center Updater will close in a moment. A setup window shows the progress, and the app reopens when it is done."), NOTICE_INFO);
    if SetTimer(W.window, TIMER_INSTALL as usize, 2000, None) == 0 {
        app_update_failed(w!("Windows could not schedule setup. Try again."), W.install_automatic);
    }
}

unsafe fn show_window() {
    ShowWindow(W.window, SW_SHOW);
    if IsIconic(W.window) != 0 {
        ShowWindow(W.window, SW_RESTORE);
    }
    SetForegroundWindow(W.window);
    W.hidden_to_tray = false;
}

unsafe fn hide_to_tray() {
    if W.hidden_to_tray || !W.tray.added {
        return;
    }
    W.hidden_to_tray = true;
    ShowWindow(W.window, SW_HIDE);
}

unsafe fn request_exit() {
    if busy() {
        show_window();
        show_notice(w!("An update operation is running"), w!("Wait for the current check or installation to finish before exiting. You can minimize the app while it works."));
        return;
    }
    if ((*W.store).load_warning[0] == 0) && !save_settings(Save::Connections) {
        // Bad connection details or a failed write must not leave the user unable to exit.
        show_window();
        W.dialog_open = true;
        let mut answer: i32 = IDNO;
        TaskDialog(
            W.window,
            null_mut(),
            w!("Media Center Updater"),
            w!("Exit without saving changes?"),
            w!("Your settings could not be saved. Choose No to review them."),
            TDCBF_YES_BUTTON | TDCBF_NO_BUTTON,
            TD_WARNING_ICON,
            &raw mut answer,
        );
        W.dialog_open = false;
        if answer != IDYES {
            return;
        }
    }
    close_window();
}

unsafe fn on_close() {
    if W.exiting {
        DestroyWindow(W.window);
        return;
    }
    if (*W.settings).minimize_to_tray && W.tray.added {
        if !busy() && ((*W.store).load_warning[0] == 0) {
            save_settings(Save::Connections);
        }
        hide_to_tray();
    } else {
        request_exit();
    }
}

unsafe fn show_tray_menu() {
    let mut cursor: POINT = zeroed();
    let menu: *mut void = CreatePopupMenu();
    AppendMenuW(menu, MF_STRING, ID_TRAY_OPEN as usize, w!("Open Media Center Updater"));
    AppendMenuW(menu, MF_STRING, ID_TRAY_CHECK as usize, w!("Check for updates now"));
    AppendMenuW(menu, MF_SEPARATOR, 0, null());
    AppendMenuW(menu, MF_STRING, ID_TRAY_EXIT as usize, w!("Exit"));
    SetMenuDefaultItem(menu, ID_TRAY_OPEN as u32, FALSE as u32);
    GetCursorPos(&raw mut cursor);
    // Without this the menu does not close when the user clicks elsewhere.
    SetForegroundWindow(W.window);
    TrackPopupMenu(menu, TPM_RIGHTBUTTON | TPM_BOTTOMALIGN, cursor.x, cursor.y, 0, W.window, null());
    PostMessageW(W.window, WM_NULL, 0, 0);
    DestroyMenu(menu);
}

unsafe fn schedule_tick() {
    let mut error: [u16; MSGN] = [0; MSGN];
    if W.exiting || W.dialog_open {
        return;
    }
    evaluate_app_update();
    if ((((W.exiting || W.app_update_busy) || W.retrieving_keys) || busy()) || ((*W.store).load_warning[0] != 0))
        || !(*W.settings).schedule_enabled
    {
        return;
    }
    match coordinator_schedule_due(W.coordinator, error.as_mut_ptr(), MSGN) {
        SCHEDULE_DUE => {
            start_run(true, true);
        }
        SCHEDULE_SAVE_FAILED => {
            show_summary(w!("Scheduled check could not finish"), error.as_ptr(), NOTICE_ERROR);
        }
        _ => {}
    }
    refresh_schedule_text();
}

unsafe fn toggle_reveal(edit: *mut void, button: *mut void) {
    let hidden: bool = SendMessageW(edit, EM_GETPASSWORDCHAR, 0, 0) != 0;
    SendMessageW(edit, EM_SETPASSWORDCHAR, if hidden { 0 } else { 0x25CF }, 0);
    InvalidateRect(edit, null(), TRUE);
    set_text(button, if hidden { w!("Hide") } else { w!("Show") });
}

unsafe fn change_interval(controls: *const TimingControls, mut delta: i32) {
    let mut text: [u16; 16] = [0; 16];
    let unit: i32 = selected_unit(controls);
    let unit_minutes: i32 = interval_unit_minutes(unit);
    if unit == INTERVAL_MINUTES {
        delta *= 5;
    }
    wide_format(
        text.as_mut_ptr(),
        16,
        &[Number(interval_from_unit((read_interval(controls) / unit_minutes) + delta, unit) / unit_minutes)],
    );
    SetWindowTextW((*controls).interval, text.as_ptr());
}

unsafe fn select_tab(tab: i32) {
    if tab == 1 && W.tab != 1 {
        set_settings_busy(!W.rows[0].editable);
    }
    if W.panels[tab as usize].dirty {
        layout_panel(tab);
    }
    W.tab = tab;
    for i in 0..2 {
        ui_set_selected(W.tabs[i as usize], i == tab);
        ShowWindow(W.panels[i as usize].window, if i == tab { SW_SHOW } else { SW_HIDE });
    }
}

unsafe fn on_startup_clicked() {
    let mut error: [u16; MSGN] = [0; MSGN];
    let enabled: bool = is_checked(W.startup);
    if startup_set(enabled, error.as_mut_ptr(), MSGN) {
        set_text(
            W.settings_status,
            if enabled {
                w!("Media Center Updater will start when you sign in.")
            } else {
                w!("Sign-in startup is off.")
            },
        );
        return;
    }
    let mut ignored: [u16; MSGN] = [0; MSGN];
    set_checked(W.startup, startup_state(ignored.as_mut_ptr(), MSGN) == STARTUP_ON);
    set_text(W.settings_status, error.as_ptr());
    show_notice(w!("Startup setting could not be changed"), error.as_ptr());
}

unsafe fn on_timing_command(controls: *const TimingControls, which: i32, code: i32, control: *mut void) {
    'case1: {
        match which {
            TIMING_MODE | TIMING_HOUR | TIMING_MINUTE => {
                if code as u32 == CBN_SELCHANGE {
                    preference_changed();
                }
            }
            TIMING_INTERVAL => {
                if code as u32 == EN_CHANGE {
                    preference_changed();
                } else if (code as u32 == EN_SETFOCUS) || (code as u32 == EN_KILLFOCUS) {
                    // The box repaints its frame when the keyboard focus enters or leaves.
                    InvalidateRect(GetParent(control), null(), FALSE);
                    // Typing is saved as it happens; leaving the box shows the number that was kept.
                    if (code as u32 == EN_KILLFOCUS) && !W.initializing {
                        show_interval(controls);
                    }
                }
            }
            TIMING_INTERVAL_UNIT => {
                if (code as u32 == CBN_SELCHANGE) && !W.initializing {
                    // The number stays unless the new unit does not allow it: 5 hours becomes 15 minutes, not 5.
                    preference_changed();
                    show_interval(controls);
                }
            }
            TIMING_INTERVAL_DOWN => {
                change_interval(controls, -1);
            }
            TIMING_INTERVAL_UP => {
                change_interval(controls, 1);
            }
            _ => {
                if code as u32 != BN_CLICKED {
                    break 'case1;
                }
                // With no days chosen it would never come round, so the last day stays checked.
                if selected_days(controls) == 0 {
                    set_checked(control, true);
                } else {
                    preference_changed();
                }
            }
        }
    }
}

unsafe fn on_command(id: i32, code: i32, control: *mut void) {
    let mut text: [u16; KEYN] = [0; KEYN];
    let mut error: [u16; MSGN] = [0; MSGN];
    if (ID_MONITOR..(ID_MONITOR + APP_COUNT)).contains(&id) && (code as u32 == BN_CLICKED) {
        (*(W.rows[(id - ID_MONITOR) as usize].settings)).enabled = is_checked(control);
        preference_changed();
        return;
    }
    if (ID_AUTO_INSTALL..(ID_AUTO_INSTALL + APP_COUNT)).contains(&id) && (code as u32 == BN_CLICKED) {
        (*(W.rows[(id - ID_AUTO_INSTALL) as usize].settings)).auto_install = is_checked(control);
        preference_changed();
        return;
    }
    if (ID_USAGE..(ID_USAGE + APP_COUNT)).contains(&id) && (code as u32 == BN_CLICKED) {
        (*(W.rows[(id - ID_USAGE) as usize].settings)).wait_while_in_use = is_checked(control);
        preference_changed();
        return;
    }
    if (ID_SCHEDULE_TIMING..(ID_SCHEDULE_TIMING + TIMING_ID_COUNT)).contains(&id) {
        on_timing_command(&raw mut W.schedule_timing, id - ID_SCHEDULE_TIMING, code, control);
        return;
    }
    if (ID_APP_UPDATE_TIMING..(ID_APP_UPDATE_TIMING + TIMING_ID_COUNT)).contains(&id) {
        on_timing_command(&raw mut W.app_update_timing, id - ID_APP_UPDATE_TIMING, code, control);
        return;
    }
    // Text boxes repaint their frame when the keyboard focus enters or leaves.
    if (code as u32 == EN_SETFOCUS) || (code as u32 == EN_KILLFOCUS) {
        match id {
            ID_PULSARR_KEY | ID_RADARR_URL | ID_RADARR_KEY | ID_SONARR_URL | ID_SONARR_KEY => {
                InvalidateRect(GetParent(control), null(), FALSE);
                return;
            }
            _ => {}
        }
    }
    'case2: {
        match id {
            ID_CHECK | ID_TRAY_CHECK => {
                run_updates(false);
            }
            ID_INSTALL | ID_SCHEDULE_CHECK_NOW => {
                run_updates(true);
            }
            ID_TAB_UPDATES => {
                select_tab(0);
            }
            ID_TAB_SETTINGS => {
                select_tab(1);
            }
            ID_OPEN_LOGS => {
                if ShellExecuteW(
                    W.window,
                    w!("open"),
                    (&raw const (*W.store).data_directory).cast::<u16>(),
                    null(),
                    null(),
                    SW_SHOWNORMAL,
                ) as isize
                    <= 32
                {
                    show_notice(
                        w!("Log folder could not be opened"),
                        (&raw const (*W.store).data_directory).cast::<u16>(),
                    );
                }
            }
            ID_SCHEDULE_TOGGLE | ID_TRAY | ID_START_MINIMIZED => {
                if code as u32 == BN_CLICKED {
                    preference_changed();
                }
            }
            ID_THEME => {
                if (code as u32 == CBN_SELCHANGE) && !W.initializing {
                    save_settings(Save::Preferences);
                    apply_theme();
                }
            }
            ID_RADARR_URL | ID_SONARR_URL => {
                if (code as u32 == EN_CHANGE) && !W.initializing {
                    // Clear the old key as soon as the address changes, before any automatic save or check.
                    let key: *mut void = if id == ID_RADARR_URL { W.radarr_key } else { W.sonarr_key };
                    if GetWindowTextLengthW(key) != 0 {
                        SetWindowTextW(key, w!(""));
                    }
                    set_text(
                        if id == ID_RADARR_URL { W.radarr_key_status } else { W.sonarr_key_status },
                        w!("Address changed. Find the matching key again or enter the key for this address."),
                    );
                }
            }
            ID_PULSARR_KEY if !W.pulsarr_key.is_null() => {
                if (code as u32 == EN_CHANGE) && !W.initializing {
                    get_text(W.pulsarr_key, text.as_mut_ptr(), KEYN as i32, true);
                    if wide_cmp((&raw const (*program(APP_PULSARR)).api_key).cast::<u16>(), text.as_ptr()) != 0 {
                        str_copy((&raw mut (*program(APP_PULSARR)).api_key).cast::<u16>(), KEYN, text.as_ptr());
                        save_settings(Save::Preferences);
                    }
                    erase(text.as_mut_ptr(), size_of::<[u16; KEYN]>());
                }
            }
            ID_PULSARR_KEY_SHOW if !W.pulsarr_key.is_null() => {
                toggle_reveal(W.pulsarr_key, W.pulsarr_key_show);
            }
            ID_RADARR_KEY_SHOW => {
                toggle_reveal(W.radarr_key, W.radarr_key_show);
            }
            ID_SONARR_KEY_SHOW => {
                toggle_reveal(W.sonarr_key, W.sonarr_key_show);
            }
            ID_FIND_PULSARR_KEY if !W.pulsarr_key.is_null() => {
                find_pulsarr_key();
            }
            ID_STARTUP => {
                if code as u32 == BN_CLICKED {
                    on_startup_clicked();
                }
            }
            ID_APP_UPDATE_CHECK_TOGGLE | ID_APP_UPDATE_INSTALL_TOGGLE => {
                if (code as u32 == BN_CLICKED) && !W.initializing {
                    save_settings(Save::Preferences);
                    refresh_app_update_controls();
                    if (W.app_update_busy && W.install_automatic) && !self_update_may_install(W.settings, true) {
                        W.install_canceled = true;
                    }
                    // Turning on automatic install acts on an update that was already found.
                    if (W.has_app_update && (*W.settings).app_update_check) && (*W.settings).app_update_install {
                        W.next_app_update_attempt = time_now();
                    }
                }
            }
            ID_APP_UPDATE_CHECK => {
                check_app_update(false);
            }
            ID_APP_UPDATE_INSTALL => {
                install_app_update(false);
            }
            ID_FIND_KEYS => {
                refresh_detected_setup(true);
            }
            ID_SAVE_CONNECTIONS => {
                if save_settings(Save::Reviewed) {
                    set_busy(busy());
                    set_message(W.settings_status, "Connection details saved. Check for updates to test them.");
                    show_summary(
                        w!("Settings saved"),
                        w!("Check for updates to test your connections."),
                        NOTICE_SUCCESS,
                    );
                }
            }
            ID_ELEVATE => {
                if busy() || !save_settings(Save::Connections) {
                    break 'case2;
                }
                if restart_elevated(W.hidden_to_tray, error.as_mut_ptr(), MSGN) {
                    close_window();
                } else {
                    show_notice(w!("Administrator restart could not complete"), error.as_ptr());
                }
            }
            ID_EXIT | ID_TRAY_EXIT => {
                request_exit();
            }
            ID_TRAY_OPEN => {
                show_window();
            }
            _ => {}
        }
    }
}

unsafe fn paint_window() {
    let mut paint: PAINTSTRUCT = zeroed();
    let mut client: RECT = zeroed();
    let target: *mut void = BeginPaint(W.window, &raw mut paint);
    let pw: i32 = paint.rcPaint.right - paint.rcPaint.left;
    let ph: i32 = paint.rcPaint.bottom - paint.rcPaint.top;
    if (pw <= 0) || (ph <= 0) {
        EndPaint(W.window, &raw mut paint);
        return;
    }
    GetClientRect(W.window, &raw mut client);
    let dc: *mut void = CreateCompatibleDC(target);
    let bitmap: *mut void = CreateCompatibleBitmap(target, pw, ph);
    let previous: *mut void = SelectObject(dc, bitmap);
    SetViewportOrgEx(dc, -paint.rcPaint.left, -paint.rcPaint.top, null_mut());
    FillRect(dc, &raw mut paint.rcPaint, ui_surface_brush(SURFACE_PAGE));
    if !W.tabs[1].is_null() {
        let group = tab_group();
        let theme = ui_theme();
        ui_round_rect(dc, &group, ui_px(12), (*theme).surface[SURFACE_TABS as usize], (*theme).card_stroke, true);
    }
    let lx = ui_px(32);
    let ly = ui_px(HEADER_TOP);
    let ls = ui_px(LOGO_SIZE);
    if (((paint.rcPaint.left < (lx + ls)) && (paint.rcPaint.right > lx)) && (paint.rcPaint.top < (ly + ls)))
        && (paint.rcPaint.bottom > ly)
    {
        ui_logo(dc, lx, ly, ls);
    }
    let footer_height: i32 = (ui_px(12) * 2) + ui_line_height(FONT_CAPTION);
    let mut border: RECT = RECT {
        left: 0,
        top: (client.bottom - footer_height),
        right: client.right,
        bottom: ((client.bottom - footer_height) + 1),
    };
    FillRect(dc, &raw mut border, ui_stroke_brush());
    let clock = RECT { left: lx, top: border.bottom, right: lx + ui_px(18), bottom: client.bottom };
    draw_symbol(dc, clock, w!("\u{E823}"), (*ui_theme()).text_secondary, FONT_SYMBOL);
    SetViewportOrgEx(dc, 0, 0, null_mut());
    BitBlt(target, paint.rcPaint.left, paint.rcPaint.top, pw, ph, dc, 0, 0, SRCCOPY);
    SelectObject(dc, previous);
    DeleteObject(bitmap);
    DeleteDC(dc);
    EndPaint(W.window, &raw mut paint);
}

unsafe extern "system" fn window_proc(window: *mut void, message: u32, wparam: usize, lparam: isize) -> isize {
    let mut result: isize = 0;
    if ((message == W.taskbar_created) && (W.taskbar_created != 0)) && !W.tray.icon.is_null() {
        // Explorer restarted, so the notification area icon has to be added again.
        W.tray.added = false;
        if !add_tray_icon() && W.hidden_to_tray {
            show_window();
        }
        return 0;
    }
    match message {
        WM_SIZE => {
            if wparam == SIZE_MINIMIZED as usize {
                if !W.exiting && (*W.settings).minimize_to_tray {
                    hide_to_tray();
                }
            } else if !W.title.is_null()
                && !W.initializing
                && (W.layout_size.cx != low_word(lparam as usize) || W.layout_size.cy != high_word(lparam as usize))
            {
                layout_all();
                // Windows only repaints the newly uncovered part after a resize, which would leave the footer
                // line behind at its earlier height.
                InvalidateRect(window, null(), FALSE);
            }

            return 0;
        }
        WM_GETMINMAXINFO => {
            ((*(lparam as *mut MINMAXINFO)).ptMinTrackSize).x = ui_px(860);
            ((*(lparam as *mut MINMAXINFO)).ptMinTrackSize).y = ui_px(560);
            return 0;
        }
        WM_DPICHANGED => {
            let suggested: *const RECT = lparam as *const RECT;
            ui_set_dpi(high_word(wparam) as u32);
            ui_refresh_controls(window);
            SetWindowPos(
                window,
                null_mut(),
                (*suggested).left,
                (*suggested).top,
                (*suggested).right - (*suggested).left,
                (*suggested).bottom - (*suggested).top,
                SWP_NOZORDER | SWP_NOACTIVATE,
            );
            layout_all();
            return 0;
        }
        WM_SETTINGCHANGE => {
            if ((lparam != 0) && (wide_cmp(lparam as *const u16, w!("ImmersiveColorSet")) == 0))
                && (wide_cmp((&raw const (*W.settings).theme).cast::<u16>(), w!("System")) == 0)
            {
                apply_theme();
            }
            return 0;
        }
        WM_ERASEBKGND => {
            return 1;
        }
        WM_PAINT => {
            paint_window();
            return 0;
        }
        WM_CTLCOLORSTATIC | WM_CTLCOLOREDIT | WM_CTLCOLORLISTBOX | WM_CTLCOLORBTN => {
            return ui_on_ctlcolor(message, wparam as *mut void, lparam as *mut void);
        }
        WM_NOTIFY => {
            if ui_on_notify(lparam as *const NMHDR, &raw mut result) {
                return result;
            }
        }
        WM_COMMAND => {
            on_command(low_word(wparam), high_word(wparam), lparam as *mut void);
            return 0;
        }
        WM_TIMER => {
            if wparam == TIMER_SCHEDULE as usize {
                schedule_tick();
            } else if wparam == TIMER_INSTALL as usize {
                KillTimer(window, TIMER_INSTALL as usize);
                if !W.exiting {
                    start_app_installer();
                }
            }

            return 0;
        }
        WM_APP_LAYOUT => {
            // A resize or the initial layout may have already handled the pending work.
            W.layout_pending = false;
            if W.panels[W.tab as usize].dirty {
                layout_panel(W.tab);
            }
            return 0;
        }
        WM_APP_RESULT => {
            if !W.exiting {
                apply_result(lparam as *const RowUpdate);
            }
            release(lparam as *mut void);
            return 0;
        }
        WM_APP_ACTIVITY => {
            if !W.exiting {
                add_activity(lparam as *const ActivityEntry);
            }
            release(lparam as *mut void);
            return 0;
        }
        WM_APP_BUSY => {
            if !W.exiting {
                sync_busy();
            }
            return 0;
        }
        WM_APP_SUMMARY => {
            if !W.exiting {
                show_summary(
                    if wparam != 0 { w!("Latest result") } else { w!("Working on your applications") },
                    lparam as *const u16,
                    NOTICE_INFO,
                );
            }
            release(lparam as *mut void);
            return 0;
        }
        WM_APP_RUN_DONE => {
            if W.exiting {
                return 0;
            }
            if lparam != 0 {
                coordinator_schedule_finished(W.coordinator, wparam as i32);
                refresh_schedule_text();
            }
            sync_busy();
            return 0;
        }
        WM_APP_DISCOVERY => {
            if !W.exiting {
                discovery_finished(lparam as *mut DiscoveryJob);
            }
            erase(lparam as *mut void, size_of::<DiscoveryJob>());
            release(lparam as *mut void);
            return 0;
        }
        WM_APP_PULSARR_KEY => {
            if !W.exiting {
                pulsarr_key_finished(lparam as *mut PulsarrKeyJob);
            }
            erase(lparam as *mut void, size_of::<PulsarrKeyJob>());
            release(lparam as *mut void);
            return 0;
        }
        WM_APP_UPDATE_CHECKED => {
            if !W.exiting {
                update_check_finished(lparam as *mut UpdateCheckJob);
            }
            release(lparam as *mut void);
            return 0;
        }
        WM_APP_UPDATE_DOWNLOADED => {
            if !W.exiting {
                update_download_finished(lparam as *mut UpdateDownloadJob);
            }
            release(lparam as *mut void);
            return 0;
        }
        WM_APP_TRAY => {
            // NIN_SELECT is a single left click; NIN_KEYSELECT is Enter or Space on the icon.
            if (low_word(lparam as usize) as u32 == NIN_SELECT)
                || (low_word(lparam as usize) as u32 == (NIN_SELECT | 1))
            {
                show_window();
            } else if low_word(lparam as usize) as u32 == WM_CONTEXTMENU {
                show_tray_menu();
            }

            return 0;
        }
        WM_APP_SHOW => {
            show_window();
            return 0;
        }
        WM_CLOSE => {
            on_close();
            return 0;
        }
        WM_QUERYENDSESSION => {
            // Windows is signing out or shutting down: keep what was typed, then let it go.
            if !busy() && !W.exiting {
                save_settings(Save::Connections);
            }
            return TRUE as isize;
        }
        WM_DESTROY => {
            W.exiting = true;
            KillTimer(window, TIMER_SCHEDULE as usize);
            KillTimer(window, TIMER_INSTALL as usize);
            tray_remove(&raw mut W.tray);
            PostQuitMessage(0);
            return 0;
        }
        _ => {}
    }
    DefWindowProcW(window, message, wparam, lparam)
}

#[inline(never)]
unsafe fn label(parent: *mut void, value: &str, font: i32, role: i32, surface: i32) -> *mut void {
    // A static control copies the text during creation.
    let mut buffer = core::mem::MaybeUninit::<[u16; MSGN]>::uninit();
    let text = buffer.as_mut_ptr().cast();
    write_message(text, MSGN, value);
    ui_label(parent, text, font, role, surface)
}

#[inline(never)]
unsafe fn create_info(bar: *mut InfoBar, parent: *mut void, title: &str, message: &str) {
    (*bar).title = label(parent, title, FONT_STRONG, TEXT_PRIMARY, SURFACE_INFO);
    (*bar).message = label(parent, message, FONT_BODY, TEXT_PRIMARY, SURFACE_INFO);
    (*bar).severity = NOTICE_INFO;
    (*bar).open = true;
}

unsafe fn add_items(combo: *mut void, items: &[*const u16]) {
    for &item in items {
        SendMessageW(combo, CB_ADDSTRING, 0, item as isize);
    }
}

unsafe fn create_updates_tab(parent: *mut void) {
    let mut name: [u16; 160] = [0; 160];
    create_info(&raw mut W.summary, parent, "", "");
    W.summary.open = false;
    W.column_headers = ["Application", "Update status", "Monitor", "Automatic install"]
        .map(|caption| label(parent, caption, FONT_CAPTION_STRONG, TEXT_SECONDARY, SURFACE_COLUMNS));
    for i in 0..APP_COUNT {
        let row: *mut ProgramRow = &raw mut W.rows[i as usize];
        let id: i32 = i;
        (*row).settings = program(id);
        (*row).editable = true;
        (*row).state = STATE_NOT_CHECKED;
        (*row).name = ui_label(parent, app_name(id), FONT_SUBTITLE, TEXT_PRIMARY, SURFACE_CARD);
        (*row).description = ui_label(parent, app_description(id), FONT_CAPTION, TEXT_SECONDARY, SURFACE_CARD);
        (*row).state_text = label(parent, "", FONT_BODY, TEXT_SECONDARY, SURFACE_CARD);
        (*row).version = label(parent, "", FONT_CAPTION, TEXT_SECONDARY, SURFACE_CARD);
        (*row).message_text = label(parent, "", FONT_CAPTION, TEXT_SECONDARY, SURFACE_CARD);
        wide_format(name.as_mut_ptr(), 160, &[Text(w!("Monitor ")), Text(app_name(id))]);
        (*row).monitor = ui_button(parent, ID_MONITOR + i, name.as_ptr(), BUTTON_TABLE_SWITCH, SURFACE_CARD);
        wide_format(name.as_mut_ptr(), 160, &[Text(w!("Automatically install updates for ")), Text(app_name(id))]);
        (*row).auto_install =
            ui_button(parent, ID_AUTO_INSTALL + i, name.as_ptr(), BUTTON_TABLE_SWITCH, SURFACE_CARD);
        ui_add_tooltip((*row).monitor, w!("Monitor this app for updates"));
        ui_add_tooltip(
            (*row).auto_install,
            w!("Install available updates during automatic or Check & install runs"),
        );
        set_checked((*row).monitor, (*(*row).settings).enabled);
        set_checked((*row).auto_install, !app_is_development() && (*(*row).settings).auto_install);
    }
    W.activity_title = label(parent, "Recent activity", FONT_TITLE, TEXT_PRIMARY, SURFACE_PAGE);
    W.open_logs = ui_button(parent, ID_OPEN_LOGS, w!("Open log folder"), BUTTON_LOGS, SURFACE_PAGE);
    W.empty_activity =
        label(parent, "Your update history will appear here.", FONT_BODY, TEXT_SECONDARY, SURFACE_CARD);
}

unsafe fn create_timing(
    controls: *mut TimingControls,
    parent: *mut void,
    timing: *mut ScheduleTiming,
    first_id: i32,
) {
    let daily = (*timing).mode == SCHEDULE_DAILY;
    (*controls).timing = timing;
    (*controls).mode_label = label(parent, "When to check", FONT_BODY, TEXT_PRIMARY, SURFACE_CARD);
    (*controls).mode = ui_combo(parent, first_id + TIMING_MODE);
    add_items((*controls).mode, &[w!("At regular intervals"), w!("At a set time")]);
    SendMessageW((*controls).mode, CB_SETCURSEL, daily as usize, 0);
    create_time_fields(controls, daily, false);
}

unsafe fn insert_after(control: *mut void, previous: *mut void) {
    SetWindowPos(control, previous, 0, 0, 0, 0, SWP_NOACTIVATE | SWP_NOMOVE | SWP_NOSIZE);
}

unsafe fn create_time_fields(controls: *mut TimingControls, daily: bool, switching: bool) {
    let parent = GetParent((*controls).mode);
    let first_id = GetDlgCtrlID((*controls).mode);
    let timing = *(*controls).timing;
    // Newly created children go at the end of the tab order. Insert each
    // group after its mode selector so keyboard navigation stays in order.
    let mut previous = (*controls).mode;
    let mut insert = |control| {
        if switching {
            insert_after(control, previous);
            previous = control;
        }
        control
    };
    if !daily {
        (*controls).interval_label =
            insert(label(parent, "Time between checks", FONT_BODY, TEXT_PRIMARY, SURFACE_CARD));
        let edit = insert(ui_edit(parent, first_id + TIMING_INTERVAL, false, null()));
        (*controls).interval = edit;
        SetWindowLongW(edit, GWL_STYLE, GetWindowLongW(edit, GWL_STYLE) | ES_NUMBER);
        SendMessageW(edit, EM_SETLIMITTEXT, 5, 0);
        (*controls).interval_down =
            insert(ui_button(parent, first_id + TIMING_INTERVAL_DOWN, w!("−"), BUTTON_STANDARD, SURFACE_CARD));
        (*controls).interval_up =
            insert(ui_button(parent, first_id + TIMING_INTERVAL_UP, w!("+"), BUTTON_STANDARD, SURFACE_CARD));
        (*controls).interval_unit = insert(ui_combo(parent, first_id + TIMING_INTERVAL_UNIT));
        add_items((*controls).interval_unit, &[w!("Minutes"), w!("Hours"), w!("Days")]);
        SendMessageW((*controls).interval_unit, CB_SETCURSEL, timing.interval_unit as usize, 0);
        show_interval(controls);
        return;
    }
    (*controls).time_label = insert(label(parent, "Local time", FONT_BODY, TEXT_PRIMARY, SURFACE_CARD));
    (*controls).hour = insert(ui_combo(parent, first_id + TIMING_HOUR));
    (*controls).minute = insert(ui_combo(parent, first_id + TIMING_MINUTE));
    (*controls).days_label = insert(label(parent, "On these days", FONT_BODY, TEXT_PRIMARY, SURFACE_CARD));
    for i in 0..7 {
        // Windows numbers locale day names from Monday. The settings mask starts on Sunday.
        let day = (W.first_day + i) % 7;
        let mut name = [0; 32];
        if GetLocaleInfoEx(null(), LOCALE_SABBREVDAYNAME1 + ((day + 6) % 7) as u32, name.as_mut_ptr(), 32) == 0 {
            wide_format(name.as_mut_ptr(), 32, &[Text(w!("Day ")), Number(day + 1)]);
        }
        let button =
            insert(ui_button(parent, first_id + TIMING_DAY + day, name.as_ptr(), BUTTON_CHECK, SURFACE_CARD));
        (*controls).days[day as usize] = button;
        set_checked(button, timing.daily_days & (1 << day) != 0);
    }
}

// Most installations never need this group. A discovery result can add
// it later, so keep its tab order identical to a saved key's fields.
unsafe fn create_pulsarr_key_fields(parent: *mut void, late: bool) {
    let card = SURFACE_CARD;
    W.pulsarr_key_title = label(parent, "Pulsarr API key", FONT_STRONG, TEXT_PRIMARY, card);
    W.pulsarr_key_description = label(parent, "Pulsarr requires sign-in, so the updater needs a key to ask whether Pulsarr is syncing. Find key reads one from Pulsarr on this PC.", FONT_CAPTION, TEXT_SECONDARY, card);
    W.pulsarr_key = ui_edit(parent, ID_PULSARR_KEY, true, null());
    W.pulsarr_key_show = ui_button(parent, ID_PULSARR_KEY_SHOW, w!("Show"), BUTTON_STANDARD, card);
    W.find_pulsarr_key = ui_button(parent, ID_FIND_PULSARR_KEY, w!("Find key"), BUTTON_STANDARD, card);
    W.pulsarr_key_status = label(parent, "", FONT_CAPTION, TEXT_SECONDARY, card);
    ui_add_tooltip(
        W.find_pulsarr_key,
        w!("Read an API key from Pulsarr's database on this PC. Nothing in Pulsarr is changed."),
    );
    if late {
        let mut previous = W.rows[APP_COUNT as usize - 1].usage_description;
        for field in [
            W.pulsarr_key_title,
            W.pulsarr_key_description,
            W.pulsarr_key,
            W.pulsarr_key_show,
            W.find_pulsarr_key,
            W.pulsarr_key_status,
        ] {
            insert_after(field, previous);
            previous = field;
        }
    }
}

unsafe fn create_settings_tab(parent: *mut void) {
    const THEMES: [*const u16; 3] = [w!("Dark"), w!("Light"), w!("Use Windows setting")];
    let card: i32 = SURFACE_CARD;
    let mut first_day: u32 = 6;
    GetLocaleInfoEx(
        null(),
        LOCALE_IFIRSTDAYOFWEEK | LOCALE_RETURN_NUMBER,
        (&raw mut first_day).cast::<u16>(),
        (size_of::<u32>() / size_of::<u16>()) as i32,
    );
    W.first_day = ((first_day + 1) % 7) as i32;
    W.settings_intro = label(
        parent,
        "Settings save automatically. Use Save connections for details you enter manually.",
        FONT_BODY,
        TEXT_SECONDARY,
        SURFACE_PAGE,
    );
    W.schedule_title = label(parent, "Scheduled updates", FONT_SUBTITLE, TEXT_PRIMARY, card);
    W.schedule_description = label(
        parent,
        "Check monitored apps and apply their automatic install preferences.",
        FONT_BODY,
        TEXT_SECONDARY,
        card,
    );
    W.schedule_toggle = ui_button(parent, ID_SCHEDULE_TOGGLE, w!("Enable scheduled updates"), BUTTON_SWITCH, card);
    create_timing(&raw mut W.schedule_timing, parent, &raw mut (*W.settings).schedule, ID_SCHEDULE_TIMING);
    W.schedule_detail = label(parent, "", FONT_BODY, TEXT_SECONDARY, card);
    W.schedule_check_now = ui_button(parent, ID_SCHEDULE_CHECK_NOW, w!("Check now"), BUTTON_STANDARD, card);
    W.schedule_note = label(parent, "Keep the updater running for scheduled checks. Missed checks run when it reopens. To avoid interrupting playback or downloads, choose which apps to wait for below.", FONT_CAPTION, TEXT_SECONDARY, card);
    W.usage_title = label(parent, "Wait while apps are in use", FONT_SUBTITLE, TEXT_PRIMARY, card);
    W.usage_description = label(parent, "If a selected app is busy, automatic installation waits about 30 minutes before retrying. Update checks continue as usual.", FONT_BODY, TEXT_SECONDARY, card);
    for i in 0..APP_COUNT {
        W.rows[i as usize].usage = ui_button(parent, ID_USAGE + i, app_name(i), BUTTON_CHECK, card);
        W.rows[i as usize].usage_description =
            ui_label(parent, app_usage_description(i), FONT_BODY, TEXT_SECONDARY, card);
        set_checked(W.rows[i as usize].usage, (*(W.rows[i as usize].settings)).wait_while_in_use);
    }
    if (*program(APP_PULSARR)).api_key[0] != 0 {
        create_pulsarr_key_fields(parent, false);
    }
    W.appearance_title = label(parent, "Appearance & background behavior", FONT_SUBTITLE, TEXT_PRIMARY, card);
    W.theme_label = label(parent, "Color mode", FONT_BODY, TEXT_PRIMARY, card);
    W.theme = ui_combo(parent, ID_THEME);
    add_items(W.theme, &THEMES);
    W.tray_label = label(parent, "Keep running in the notification area", FONT_BODY, TEXT_PRIMARY, card);
    W.tray_toggle = ui_button(parent, ID_TRAY, w!("Minimize and close to tray"), BUTTON_SWITCH, card);
    W.tray_note = label(
        parent,
        "Minimize or close the window to hide it. Right-click the tray icon to exit.",
        FONT_CAPTION,
        TEXT_SECONDARY,
        card,
    );
    W.start_minimized =
        ui_button(parent, ID_START_MINIMIZED, w!("Start in the notification area"), BUTTON_CHECK, card);
    W.startup = ui_button(parent, ID_STARTUP, w!("Start with Windows when I sign in"), BUTTON_CHECK, card);
    W.app_update_title = label(parent, "Auto-update", FONT_SUBTITLE, TEXT_PRIMARY, card);
    W.app_update_description = label(parent, "Keep Media Center Updater itself up to date with new versions from GitHub. Each download is checked against its published checksum before it runs.", FONT_BODY, TEXT_SECONDARY, card);
    if !self_update_is_installed_copy() {
        create_info(&raw mut W.app_update_unavailable, parent, "Only for installed copies", "Auto-update works when Media Center Updater was installed with its setup program (MediaCenterUpdater-Setup.exe). This copy can still check, then you can download the new version yourself.");
    }
    W.app_update_check_label = label(parent, "Check for new versions", FONT_BODY, TEXT_PRIMARY, card);
    W.app_update_check_toggle = ui_button(
        parent,
        ID_APP_UPDATE_CHECK_TOGGLE,
        w!("Check for new versions of Media Center Updater"),
        BUTTON_SWITCH,
        card,
    );
    W.app_update_check_note = label(
        parent,
        "Checks when the app starts and at the times chosen below, and tells you when a new version is ready.",
        FONT_CAPTION,
        TEXT_SECONDARY,
        card,
    );
    W.app_update_install_label = label(parent, "Install new versions automatically", FONT_BODY, TEXT_PRIMARY, card);
    W.app_update_install_toggle = ui_button(
        parent,
        ID_APP_UPDATE_INSTALL_TOGGLE,
        w!("Install new versions of Media Center Updater automatically"),
        BUTTON_SWITCH,
        card,
    );
    W.app_update_install_note = label(
        parent,
        "Waits until no app updates are running, then installs and reopens the updater. Your settings are kept.",
        FONT_CAPTION,
        TEXT_SECONDARY,
        card,
    );
    create_timing(
        &raw mut W.app_update_timing,
        parent,
        &raw mut (*W.settings).app_update_timing,
        ID_APP_UPDATE_TIMING,
    );
    W.app_update_next = label(parent, "", FONT_CAPTION, TEXT_SECONDARY, card);
    W.app_update_check = ui_button(parent, ID_APP_UPDATE_CHECK, w!("Check now"), BUTTON_STANDARD, card);
    W.app_update_ring = ui_spinner(parent, card);
    W.app_update_status = label(parent, "", FONT_BODY, TEXT_SECONDARY, card);
    W.connections_title = label(parent, "Radarr & Sonarr connections", FONT_SUBTITLE, TEXT_PRIMARY, card);
    W.connections_intro = label(parent, "An API key is like a password that lets this updater check Radarr or Sonarr and ask it to install updates. We look for both keys on this PC when the updater opens and fill in any empty boxes. You usually do not need to enter them yourself.", FONT_BODY, TEXT_SECONDARY, card);
    W.connections_help = label(parent, "If a key is missing or has changed, choose Find API keys again. Found keys are filled in and saved securely for your Windows account. If we cannot find a key, you can copy it from that app's Settings → General → Security page. Plex and SABnzbd do not need a key. If Pulsarr needs one, it appears under Wait while apps are in use.", FONT_BODY, TEXT_SECONDARY, card);
    W.radarr_url_label = label(parent, "Radarr URL", FONT_BODY, TEXT_PRIMARY, card);
    W.radarr_url = ui_edit(parent, ID_RADARR_URL, false, w!("http://localhost:7878"));
    W.radarr_key_label = label(parent, "Radarr API key", FONT_BODY, TEXT_PRIMARY, card);
    W.radarr_key = ui_edit(parent, ID_RADARR_KEY, true, null());
    W.radarr_key_show = ui_button(parent, ID_RADARR_KEY_SHOW, w!("Show"), BUTTON_STANDARD, card);
    W.radarr_key_status = label(parent, "Looking for Radarr's key...", FONT_BODY, TEXT_SECONDARY, card);
    W.sonarr_url_label = label(parent, "Sonarr URL", FONT_BODY, TEXT_PRIMARY, card);
    W.sonarr_url = ui_edit(parent, ID_SONARR_URL, false, w!("http://localhost:8989"));
    W.sonarr_key_label = label(parent, "Sonarr API key", FONT_BODY, TEXT_PRIMARY, card);
    W.sonarr_key = ui_edit(parent, ID_SONARR_KEY, true, null());
    W.sonarr_key_show = ui_button(parent, ID_SONARR_KEY_SHOW, w!("Show"), BUTTON_STANDARD, card);
    W.sonarr_key_status = label(parent, "Looking for Sonarr's key...", FONT_BODY, TEXT_SECONDARY, card);
    W.find_keys = ui_button(parent, ID_FIND_KEYS, w!("Find API keys again"), BUTTON_STANDARD, card);
    W.save_connections = ui_button(parent, ID_SAVE_CONNECTIONS, w!("Save connections"), BUTTON_STANDARD, card);
    W.key_search_ring = ui_spinner(parent, card);
    W.key_search_status = label(parent, "", FONT_BODY, TEXT_SECONDARY, card);
    W.pulsarr_title = label(parent, "Pulsarr installation", FONT_SUBTITLE, TEXT_PRIMARY, card);
    W.pulsarr_description = label(parent, "For automatic updates, Pulsarr needs its Windows installer and Windows service. A service is a background program that Windows manages, so the installer can stop Pulsarr, update it, and start it again. We check the installation on this PC below; you do not need to reinstall Pulsarr if it already meets this requirement.", FONT_BODY, TEXT_SECONDARY, card);
    create_info(
        &raw mut W.pulsarr_setup,
        parent,
        "Checking Pulsarr's installation",
        "Checking whether this PC already has the supported setup...",
    );
    if !app_is_development() && !is_administrator() {
        create_info(
            &raw mut W.administrator,
            parent,
            "Administrator access",
            "Installing Windows apps and enabling sign-in startup may require administrator access.",
        );
        W.administrator.action =
            ui_button(parent, ID_ELEVATE, w!("Restart as administrator"), BUTTON_STANDARD, SURFACE_INFO);
    }
    W.settings_status = label(parent, "", FONT_BODY, TEXT_SECONDARY, SURFACE_PAGE);
    W.exit_button = ui_button(parent, ID_EXIT, w!("Exit Media Center Updater"), BUTTON_STANDARD, SURFACE_PAGE);
    W.version_text = ui_label(parent, VERSION_LABEL, FONT_CAPTION, TEXT_SECONDARY, SURFACE_PAGE);
    ui_add_tooltip(W.schedule_check_now, w!("Run a scheduled check now: check monitored apps and install updates where Automatic install is on. The next scheduled check is not changed."));
    ui_add_tooltip(W.find_keys, w!("Read Radarr, Sonarr, and Pulsarr's settings on this PC again. Replace keys only when a matching key is found."));
}

unsafe fn load_controls() {
    let settings: *const AppSettings = W.settings;
    let mut text: [u16; 200] = [0; 200];
    let mut when: [u16; 80] = [0; 80];
    SendMessageW(
        W.theme,
        CB_SETCURSEL,
        if wide_cmp((&raw const (*settings).theme).cast::<u16>(), w!("Light")) == 0 {
            1
        } else {
            (if wide_cmp((&raw const (*settings).theme).cast::<u16>(), w!("System")) == 0 { 2 } else { 0 }) as usize
        },
        0,
    );
    set_checked(W.schedule_toggle, (*settings).schedule_enabled);
    set_checked(W.tray_toggle, (*settings).minimize_to_tray);
    set_checked(W.start_minimized, (*settings).start_minimized);
    set_checked(W.app_update_check_toggle, (*settings).app_update_check);
    set_checked(W.app_update_install_toggle, (*settings).app_update_install);
    str_copy(text.as_mut_ptr(), 200, CURRENT_VERSION);
    if (*settings).last_app_update_check.has {
        format_time((*settings).last_app_update_check.ticks, when.as_mut_ptr(), 80);
        str_cat(text.as_mut_ptr(), 200, w!(" Last checked "));
        str_cat(text.as_mut_ptr(), 200, when.as_ptr());
        str_cat(text.as_mut_ptr(), 200, w!("."));
    }
    ui_set_text(W.app_update_status, text.as_ptr());
    SetWindowTextW(W.radarr_url, (&raw const (*program(APP_RADARR)).server_url).cast::<u16>());
    SetWindowTextW(W.radarr_key, (&raw const (*program(APP_RADARR)).api_key).cast::<u16>());
    SetWindowTextW(W.sonarr_url, (&raw const (*program(APP_SONARR)).server_url).cast::<u16>());
    SetWindowTextW(W.sonarr_key, (&raw const (*program(APP_SONARR)).api_key).cast::<u16>());
    if !W.pulsarr_key.is_null() {
        SetWindowTextW(W.pulsarr_key, (&raw const (*program(APP_PULSARR)).api_key).cast::<u16>());
    }
    if app_is_development() {
        set_message(W.settings_status, "Development copy. Checks only, including scheduled runs.");
    }
    let mut entries = null_mut();
    W.activity_count = read_recent_activity(W.store, ACTIVITY_ROWS, |capacity| {
        entries = xmalloc::<ActivityEntry>(capacity * size_of::<ActivityEntry>());
        entries
    });
    for i in 0..W.activity_count {
        display_activity(&raw mut W.activity_rows[i as usize], entries.add(i as usize));
    }
    release(entries);
    show(W.empty_activity, W.activity_count == 0);
}

pub(crate) unsafe fn main_window_create(
    instance: *mut void,
    settings: *mut AppSettings,
    store: *mut SettingsStore,
    coordinator: *mut Coordinator,
    start_in_tray: bool,
    show_command: i32,
) -> bool {
    W.instance = instance;
    W.settings = settings;
    W.store = store;
    W.coordinator = coordinator;
    W.initializing = true;
    // The first automatic check for a new version waits a minute so it doesn't compete with startup work.
    W.next_app_update_attempt = time_now() + TICKS_PER_MINUTE;
    W.taskbar_created = RegisterWindowMessageW(w!("TaskbarCreated"));
    W.icon_large = LoadImageW(
        instance,
        (APP_ICON as usize) as *const u16,
        IMAGE_ICON,
        GetSystemMetrics(SM_CXICON),
        GetSystemMetrics(SM_CYICON),
        LR_SHARED,
    );
    W.icon_small = LoadImageW(
        instance,
        (APP_ICON as usize) as *const u16,
        IMAGE_ICON,
        GetSystemMetrics(SM_CXSMICON),
        GetSystemMetrics(SM_CYSMICON),
        LR_SHARED,
    );
    let mut window_class: WNDCLASSEXW = WNDCLASSEXW { cbSize: size_of::<WNDCLASSEXW>() as u32, ..zeroed() };
    window_class.lpfnWndProc = Some(window_proc);
    window_class.hInstance = instance;
    window_class.hCursor = LoadCursorW(null_mut(), IDC_ARROW);
    window_class.hIcon = W.icon_large;
    window_class.hIconSm = W.icon_small;
    window_class.lpszClassName = w!("MediaCenterUpdaterWindow");
    let mut panel_class: WNDCLASSEXW = WNDCLASSEXW { cbSize: size_of::<WNDCLASSEXW>() as u32, ..zeroed() };
    panel_class.lpfnWndProc = Some(panel_proc);
    panel_class.hInstance = instance;
    panel_class.hCursor = LoadCursorW(null_mut(), IDC_ARROW);
    panel_class.lpszClassName = w!("MediaCenterUpdaterPanel");
    if (RegisterClassExW(&raw mut window_class) == 0) || (RegisterClassExW(&raw mut panel_class) == 0) {
        return false;
    }
    ui_init(instance);
    W.window = CreateWindowExW(
        WS_EX_CONTROLPARENT,
        window_class.lpszClassName,
        WINDOW_TITLE,
        WS_OVERLAPPEDWINDOW | WS_CLIPCHILDREN,
        CW_USEDEFAULT,
        CW_USEDEFAULT,
        1180,
        900,
        null_mut(),
        null_mut(),
        instance,
        null(),
    );
    if W.window.is_null() {
        return false;
    }
    ui_set_dpi(GetDpiForWindow(W.window));
    W.title = label(W.window, "Media Center Updater", FONT_HEADER, TEXT_PRIMARY, SURFACE_PAGE);
    W.monitored_text = label(W.window, "", FONT_BODY, TEXT_SECONDARY, SURFACE_PAGE);
    W.busy_ring = ui_spinner(W.window, SURFACE_PAGE);
    W.check = ui_button(W.window, ID_CHECK, w!("Check for updates"), BUTTON_SCAN, SURFACE_PAGE);
    W.install = ui_button(W.window, ID_INSTALL, w!("Check & install"), BUTTON_INSTALL, SURFACE_PAGE);
    W.tabs[0] = ui_button(W.window, ID_TAB_UPDATES, w!("Updates"), BUTTON_UPDATES_TAB, SURFACE_TABS);
    W.tabs[1] = ui_button(W.window, ID_TAB_SETTINGS, w!("Settings"), BUTTON_SETTINGS_TAB, SURFACE_TABS);
    for i in 0..2 {
        let panel: *mut void = CreateWindowExW(
            WS_EX_CONTROLPARENT,
            panel_class.lpszClassName,
            null(),
            ((WS_CHILD | WS_VSCROLL) | WS_CLIPCHILDREN) | if i == 0 { WS_VISIBLE } else { 0 },
            0,
            0,
            0,
            0,
            W.window,
            null_mut(),
            instance,
            null(),
        );
        SetWindowLongPtrW(panel, GWLP_USERDATA, i as isize);
        W.panels[i as usize].window = panel;
    }
    // New controls pick up the selected theme as they are created.
    apply_theme();
    create_updates_tab(W.panels[0].window);
    create_settings_tab(W.panels[1].window);
    W.next_run_text = label(W.window, "Schedule is off", FONT_CAPTION, TEXT_SECONDARY, SURFACE_PAGE);
    W.background_text = label(W.window, "Close to tray is on", FONT_CAPTION, TEXT_SECONDARY, SURFACE_PAGE);
    ui_add_tooltip(W.check, w!("Check versions without installing updates."));
    ui_add_tooltip(W.install, w!("Check monitored apps and install updates where Automatic install is enabled."));
    ui_set_selected(W.tabs[0], true);
    load_controls();
    let events: CoordinatorEvents = CoordinatorEvents {
        context: null_mut(),
        result_changed: Some(on_result),
        activity: Some(on_activity),
        busy_changed: Some(on_busy),
        summary_changed: Some(on_summary),
    };
    (*coordinator).events = events;
    refresh_preferences();
    // Discovery posts its results back after the first layout and paint.
    refresh_detected_setup(false);
    if (*store).load_warning[0] != 0 {
        show_summary(w!("Review your settings"), (&raw const (*store).load_warning).cast::<u16>(), NOTICE_WARNING);
    }
    // Size the window for the display it opened on, without spilling off a small screen.
    let mut monitor: MONITORINFO = MONITORINFO { cbSize: size_of::<MONITORINFO>() as u32, ..zeroed() };
    GetMonitorInfoW(MonitorFromWindow(W.window, MONITOR_DEFAULTTONEAREST), &raw mut monitor);
    let work_width: i32 = monitor.rcWork.right - monitor.rcWork.left;
    let work_height: i32 = monitor.rcWork.bottom - monitor.rcWork.top;
    let width: i32 = if ui_px(1180) < work_width { ui_px(1180) } else { work_width };
    let height: i32 = if ui_px(900) < work_height { ui_px(900) } else { work_height };
    SetWindowPos(
        W.window,
        null_mut(),
        monitor.rcWork.left + ((work_width - width) / 2),
        monitor.rcWork.top + ((work_height - height) / 2),
        width,
        height,
        SWP_NOZORDER | SWP_NOACTIVATE,
    );
    W.initializing = false;
    layout_all();
    let tray = add_tray_icon();
    if (tray && (*settings).minimize_to_tray) && ((*settings).start_minimized || start_in_tray) {
        W.hidden_to_tray = true;
    } else {
        ShowWindow(
            W.window,
            if (show_command == SW_SHOWMINIMIZED) || (show_command == SW_SHOWMINNOACTIVE) {
                SW_SHOWNORMAL
            } else {
                show_command
            },
        );
        UpdateWindow(W.window);
    }
    if SetTimer(W.window, TIMER_SCHEDULE as usize, 30000, None) == 0 {
        if W.hidden_to_tray {
            show_window();
        }
        show_summary(
            w!("Scheduled checks unavailable"),
            w!("Windows could not start the timer. Restart the updater to resume automatic checks."),
            NOTICE_ERROR,
        );
    }
    true
}

unsafe fn add_tray_icon() -> bool {
    let added = tray_add(&raw mut W.tray, W.window, W.icon_small, WM_APP_TRAY);
    if !added {
        show_summary(
            w!("Notification area unavailable"),
            w!("The notification area icon could not be added, so closing the window exits the app."),
            NOTICE_WARNING,
        );
    }
    added
}

pub(crate) unsafe fn main_window_show() {
    if !W.window.is_null() {
        PostMessageW(W.window, WM_APP_SHOW, 0, 0);
    }
}

pub(crate) unsafe fn main_window_handle_message(message: *mut MSG) -> bool {
    if W.window.is_null() {
        return false;
    }
    // The wheel scrolls the open tab wherever the pointer is, unless a drop-down list is open under it.
    if ((*message).message == WM_MOUSEWHEEL) && (IsChild(W.window, (*message).hwnd) != 0) {
        let mut class_name: [u16; 32] = [0; 32];
        GetClassNameW((*message).hwnd, class_name.as_mut_ptr(), 32);
        if (wide_icmp(class_name.as_ptr(), w!("ComboBox")) == 0)
            && (SendMessageW((*message).hwnd, CB_GETDROPPEDSTATE, 0, 0) == 0)
        {
            (*message).hwnd = W.panels[W.tab as usize].window;
        }
    }
    if (*message).message == WM_KEYDOWN {
        let key = (*message).wParam;
        let on_tab = (*message).hwnd == W.tabs[0] || (*message).hwnd == W.tabs[1];
        if (on_tab && (key == VK_LEFT as usize || key == VK_RIGHT as usize))
            || (key == VK_TAB as usize && GetKeyState(VK_CONTROL as i32) < 0)
        {
            let next = if key == VK_TAB as usize { 1 - W.tab } else { i32::from((*message).hwnd == W.tabs[0]) };
            select_tab(next);
            SetFocus(W.tabs[next as usize]);
            return true;
        }
    }
    let handled: bool = IsDialogMessageW(W.window, message) != 0;
    if ((*message).message == WM_KEYDOWN)
        && (((*message).wParam == VK_TAB as usize)
            || (((*message).wParam >= VK_LEFT as usize) && ((*message).wParam <= VK_DOWN as usize)))
    {
        ensure_visible(GetFocus());
    }
    handled
}

pub(crate) unsafe fn main_window_shutdown() {
    ui_shutdown();
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn retry_precedes_the_regular_check_until_success() {
        unsafe {
            let mut settings: AppSettings = zeroed();
            settings_defaults(&raw mut settings);
            settings.last_app_update_check = dto_now();
            let last = settings.last_app_update_check.ticks;
            let retry = last + TICKS_PER_HOUR;
            assert_eq!(next_check_time(&settings, retry), retry);
            assert_eq!(next_check_time(&settings, 0), last + TICKS_PER_DAY);
        }
    }

    #[test]
    fn final_result_replaces_old_versions() {
        unsafe {
            let mut row: ProgramRow = zeroed();
            let mut update: RowUpdate = zeroed();
            row.installed = wide_array(w!("1.0"));
            row.available = wide_array(w!("2.0"));
            update.state = STATE_CHECKING;
            update_versions(&mut row, &update);
            assert_eq!(row.available, wide_array(w!("2.0")));
            update.state = STATE_NOT_INSTALLED;
            update_versions(&mut row, &update);
            assert_eq!(row.installed, wide_array(w!("Not detected")));
            assert_eq!(row.available, wide_array(w!("Unknown")));
            update.state = STATE_ERROR;
            update_versions(&mut row, &update);
            assert_eq!(row.installed, wide_array(w!("Unknown")));
            update.installed_version = wide_array(w!("1.1"));
            update_versions(&mut row, &update);
            assert_eq!(row.installed, wide_array(w!("1.1")));
        }
    }
}
