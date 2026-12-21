//! Data exchanged by the core, Windows callbacks and the compatibility tests.
use crate::*;
#[repr(C, align(16))]
#[derive(Clone, Copy)]
pub(crate) struct ArenaBlock {
    pub(crate) next: *mut ArenaBlock,
    pub(crate) used: usize,
    pub(crate) cap: usize,
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct Arena {
    pub(crate) head: *mut ArenaBlock,
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct StrBuf {
    pub(crate) p: *mut u16,
    pub(crate) len: usize,
    pub(crate) cap: usize,
}

pub(crate) const FR_OK: i32 = 0;
pub(crate) const FR_MISSING: i32 = 1;
pub(crate) const FR_TOO_LARGE: i32 = 2;
pub(crate) const FR_ERROR: i32 = 3;

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct DateTimeOffset {
    pub(crate) has: bool,
    pub(crate) ticks: i64,
    pub(crate) offset_minutes: i32,
}

pub(crate) const ERR_PROVIDER: i32 = 1;
pub(crate) const ERR_TIMEOUT: i32 = 2;
pub(crate) const ERR_NETWORK: i32 = 3;
pub(crate) const ERR_CONNECT: i32 = 4;
pub(crate) const ERR_ACCESS: i32 = 5;
pub(crate) const ERR_OTHER: i32 = 6;

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct Err {
    pub(crate) kind: i32,
    pub(crate) msg: [u16; MSGN],
}

pub(crate) const APP_PLEX: i32 = 0;
pub(crate) const APP_SABNZBD: i32 = 1;
pub(crate) const APP_RADARR: i32 = 2;
pub(crate) const APP_SONARR: i32 = 3;
pub(crate) const APP_PULSARR: i32 = 4;
pub(crate) const APP_COUNT: i32 = 5;

pub(crate) const STATE_NOT_CHECKED: i32 = 0;
pub(crate) const STATE_CHECKING: i32 = 1;
pub(crate) const STATE_UP_TO_DATE: i32 = 2;
pub(crate) const STATE_UPDATE_AVAILABLE: i32 = 3;
pub(crate) const STATE_INSTALLING: i32 = 4;
pub(crate) const STATE_UPDATED: i32 = 5;
pub(crate) const STATE_NOT_INSTALLED: i32 = 6;
pub(crate) const STATE_NEEDS_SETUP: i32 = 7;
pub(crate) const STATE_ERROR: i32 = 8;
pub(crate) const STATE_RESTART_REQUIRED: i32 = 9;

pub(crate) const SCHEDULE_INTERVAL: i32 = 0;
pub(crate) const SCHEDULE_DAILY: i32 = 1;

pub(crate) const INTERVAL_MINUTES: i32 = 0;
pub(crate) const INTERVAL_HOURS: i32 = 1;
pub(crate) const INTERVAL_DAYS: i32 = 2;
pub(crate) const INTERVAL_UNIT_COUNT: i32 = 3;

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct ScheduleTiming {
    pub(crate) mode: i32,
    pub(crate) interval_minutes: i32,
    pub(crate) interval_unit: i32,
    pub(crate) daily_hour: i32,
    pub(crate) daily_minute: i32,
    pub(crate) daily_days: i32,
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct ProgramSettings {
    pub(crate) id: i32,
    pub(crate) enabled: bool,
    pub(crate) auto_install: bool,
    pub(crate) server_url: [u16; URLN],
    pub(crate) api_key: [u16; KEYN],
    pub(crate) wait_while_in_use: bool,
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct AppSettings {
    pub(crate) settings_version: i32,
    pub(crate) theme: [u16; 16],
    pub(crate) minimize_to_tray: bool,
    pub(crate) start_minimized: bool,
    pub(crate) schedule_enabled: bool,
    pub(crate) schedule: ScheduleTiming,
    pub(crate) last_scheduled_run: DateTimeOffset,
    pub(crate) next_run: DateTimeOffset,
    pub(crate) app_update_check: bool,
    pub(crate) app_update_install: bool,
    pub(crate) app_update_timing: ScheduleTiming,
    pub(crate) last_app_update_check: DateTimeOffset,
    pub(crate) programs: [ProgramSettings; APP_COUNT as usize],
    pub(crate) program_count: i32,
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct UpdateResult {
    pub(crate) id: i32,
    pub(crate) state: i32,
    pub(crate) installed_version: [u16; VERN],
    pub(crate) available_version: [u16; VERN],
    pub(crate) message: [u16; MSGN],
    pub(crate) download_url: [u16; URLN],
    pub(crate) checksum: [u16; 80],
}

pub(crate) const USAGE_IDLE: i32 = 0;
pub(crate) const USAGE_IN_USE: i32 = 1;
pub(crate) const USAGE_UNKNOWN: i32 = 2;

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct UsageResult {
    pub(crate) state: i32,
    pub(crate) message: [u16; MSGN],
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct ActivityEntry {
    pub(crate) time: DateTimeOffset,
    pub(crate) application: [u16; 64],
    pub(crate) message: [u16; MSGN],
    pub(crate) is_error: bool,
}

pub(crate) const CALL_OK: i32 = 0;
pub(crate) const CALL_TIMED_OUT: i32 = 2;

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct UpdateProvider {
    pub(crate) context: *mut void,
    pub(crate) check:
        Option<unsafe extern "system" fn(*mut void, *const ProgramSettings, u64, *mut UpdateResult) -> i32>,
    pub(crate) install: Option<
        unsafe extern "system" fn(
            *mut void,
            *const ProgramSettings,
            *const UpdateResult,
            u64,
            *mut UpdateResult,
        ) -> i32,
    >,
    pub(crate) check_usage:
        Option<unsafe extern "system" fn(*mut void, *const ProgramSettings, u64, *mut UsageResult) -> i32>,
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct SettingsStore {
    pub(crate) data_directory: [u16; PATHN],
    pub(crate) load_warning: [u16; 256],
    pub(crate) lock: CRITICAL_SECTION,
    pub(crate) saved_input_hash: [u8; 32],
    pub(crate) saved_file_hash: [u8; 32],
    pub(crate) saved_size: usize,
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct CoordinatorEvents {
    pub(crate) context: *mut void,
    pub(crate) result_changed: Option<unsafe extern "system" fn(*mut void, *const UpdateResult)>,
    pub(crate) activity: Option<unsafe extern "system" fn(*mut void, *const ActivityEntry)>,
    pub(crate) busy_changed: Option<unsafe extern "system" fn(*mut void, bool)>,
    pub(crate) summary_changed: Option<unsafe extern "system" fn(*mut void, *const u16, bool)>,
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct Coordinator {
    pub(crate) settings: *mut AppSettings,
    pub(crate) store: *mut SettingsStore,
    pub(crate) provider: UpdateProvider,
    pub(crate) events: CoordinatorEvents,
    pub(crate) busy: i32,
    pub(crate) parallel_checks: bool,
}

pub(crate) const SCHEDULE_NOT_DUE: i32 = 0;
pub(crate) const SCHEDULE_DUE: i32 = 1;
pub(crate) const SCHEDULE_SAVE_FAILED: i32 = 2;

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct Url {
    pub(crate) scheme: [u16; 16],
    pub(crate) userinfo: [u16; 256],
    pub(crate) host: [u16; 256],
    pub(crate) port: i32,
    pub(crate) path: [u16; URLN],
    pub(crate) query: [u16; URLN],
    pub(crate) fragment: [u16; URLN],
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct HttpRequest {
    pub(crate) method: *const u16,
    pub(crate) url: *const u16,
    pub(crate) headers: *const u16,
    pub(crate) body: *const u8,
    pub(crate) body_length: usize,
    pub(crate) timeout_ms: u32,
    pub(crate) save_path: *const u16,
    pub(crate) save_create_new: bool,
    pub(crate) max_bytes: u64,
    pub(crate) deadline: u64,
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct HttpResponse {
    pub(crate) status: i32,
    pub(crate) location: [u16; URLN],
    pub(crate) body: *mut u8,
    pub(crate) body_length: usize,
    pub(crate) saved_bytes: u64,
}

pub(crate) const HTTP_OK: i32 = 0;
pub(crate) const HTTP_E_CONNECT: i32 = 1;
pub(crate) const HTTP_E_TIMEOUT: i32 = 2;
pub(crate) const HTTP_E_TOO_LARGE: i32 = 3;
pub(crate) const HTTP_E_NETWORK: i32 = 4;
pub(crate) const HTTP_E_FILE: i32 = 5;

// On success the sender must initialize every response field, including the full location buffer.
pub(crate) type HttpSendFn =
    Option<unsafe extern "system" fn(*mut void, *const HttpRequest, *mut HttpResponse) -> i32>;

pub(crate) const JSON_NULL: i32 = 0;
pub(crate) const JSON_FALSE: i32 = 1;
pub(crate) const JSON_TRUE: i32 = 2;
pub(crate) const JSON_NUMBER: i32 = 3;
pub(crate) const JSON_STRING: i32 = 4;
pub(crate) const JSON_ARRAY: i32 = 5;
pub(crate) const JSON_OBJECT: i32 = 6;

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct JsonValue {
    pub(crate) kind: i32,
    pub(crate) name: *const u16,
    pub(crate) text: *const u16,
    pub(crate) first: *mut JsonValue,
    pub(crate) next: *mut JsonValue,
    pub(crate) count: i32,
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct JsonDoc {
    pub(crate) root: *mut JsonValue,
    pub(crate) arena: Arena,
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct XmlNode {
    pub(crate) name: *const u16,
    pub(crate) xmlns: *const u16,
    pub(crate) text: *const u16,
    pub(crate) first: *mut XmlNode,
    pub(crate) next: *mut XmlNode,
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct XmlDoc {
    pub(crate) root: *mut XmlNode,
    pub(crate) arena: Arena,
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct Providers {
    pub(crate) send: HttpSendFn,
    pub(crate) send_context: *mut void,
    pub(crate) plex_address: [u16; 128],
    pub(crate) install_lock_name: *const u16,
    pub(crate) sabnzbd_config_override: *const u16,
    pub(crate) pulsarr_data_override: *const u16,
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct Version {
    pub(crate) part: [i32; 4],
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct SabnzbdConfig {
    pub(crate) host: [u16; 256],
    pub(crate) port: i32,
    pub(crate) https: bool,
    pub(crate) url_base: [u16; 256],
    pub(crate) api_key: [u16; KEYN],
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct KeyDiscovery {
    pub(crate) found: bool,
    pub(crate) api_key: [u16; KEYN],
    pub(crate) message: [u16; MSGN],
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct PulsarrSetup {
    pub(crate) supported: bool,
    pub(crate) message: [u16; MSGN],
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct EnvLookup {
    pub(crate) key: *const u16,
    pub(crate) value: *mut u16,
    pub(crate) cap: usize,
    pub(crate) found: bool,
}

pub(crate) const PROC_OK: i32 = 0;
pub(crate) const PROC_START_FAILED: i32 = 1;
pub(crate) const PROC_TIMED_OUT: i32 = 2;

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct ProcResult {
    pub(crate) exit_code: u32,
    pub(crate) output: *mut u8,
    pub(crate) output_length: usize,
}

pub(crate) const HASH_SHA1: i32 = 0;
pub(crate) const HASH_SHA256: i32 = 1;

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct SelfUpdateInfo {
    pub(crate) version: [u16; VERN],
    pub(crate) download_url: [u16; URLN],
    pub(crate) sha256: [u16; 80],
}

pub(crate) const SELF_UPDATE_CURRENT: i32 = 0;
pub(crate) const SELF_UPDATE_FOUND: i32 = 1;
pub(crate) const SELF_UPDATE_FAILED: i32 = 2;

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct TrayIcon {
    pub(crate) window: *mut void,
    pub(crate) icon: *mut void,
    pub(crate) message: u32,
    pub(crate) added: bool,
}

pub(crate) const STARTUP_OFF: i32 = 0;
pub(crate) const STARTUP_ON: i32 = 1;
pub(crate) const STARTUP_UNKNOWN: i32 = 2;

pub(crate) const FONT_BODY: i32 = 0;
pub(crate) const FONT_STRONG: i32 = 1;
pub(crate) const FONT_CAPTION: i32 = 2;
pub(crate) const FONT_CAPTION_STRONG: i32 = 3;
pub(crate) const FONT_SUBTITLE: i32 = 4;
pub(crate) const FONT_TITLE: i32 = 5;
pub(crate) const FONT_HEADER: i32 = 6;
pub(crate) const FONT_TAB: i32 = 7;
pub(crate) const FONT_SYMBOL: i32 = 8;
pub(crate) const FONT_PROGRAM_SYMBOL: i32 = 9;
pub(crate) const FONT_COUNT: i32 = 10;

pub(crate) const TEXT_PRIMARY: i32 = 0;
pub(crate) const TEXT_SECONDARY: i32 = 1;

pub(crate) const NOTICE_INFO: i32 = 0;
pub(crate) const NOTICE_SUCCESS: i32 = 1;
pub(crate) const NOTICE_WARNING: i32 = 2;
pub(crate) const NOTICE_ERROR: i32 = 3;

pub(crate) const SURFACE_PAGE: i32 = 0;
pub(crate) const SURFACE_CARD: i32 = 1;
pub(crate) const SURFACE_INFO: i32 = 2;
pub(crate) const SURFACE_SUCCESS: i32 = 3;
pub(crate) const SURFACE_WARNING: i32 = 4;
pub(crate) const SURFACE_ERROR: i32 = 5;
pub(crate) const SURFACE_TABS: i32 = 6;
pub(crate) const SURFACE_COLUMNS: i32 = 7;
pub(crate) const SURFACE_COUNT: i32 = 8;

pub(crate) const BUTTON_STANDARD: i32 = 0;
pub(crate) const BUTTON_ACCENT: i32 = 1;
pub(crate) const BUTTON_SWITCH: i32 = 2;
pub(crate) const BUTTON_CHECK: i32 = 3;
pub(crate) const BUTTON_UPDATES_TAB: i32 = 4;
pub(crate) const BUTTON_SETTINGS_TAB: i32 = 5;
pub(crate) const BUTTON_TABLE_SWITCH: i32 = 6;
pub(crate) const BUTTON_SCAN: i32 = 7;
pub(crate) const BUTTON_INSTALL: i32 = 8;
pub(crate) const BUTTON_LOGS: i32 = 9;

#[repr(C)]
#[derive(Clone, Copy)]
pub(crate) struct Theme {
    pub(crate) dark: bool,
    pub(crate) surface: [u32; SURFACE_COUNT as usize],
    pub(crate) severity: [u32; 4],
    pub(crate) card_stroke: u32,
    pub(crate) text: u32,
    pub(crate) text_secondary: u32,
    pub(crate) text_disabled: u32,
    pub(crate) accent: u32,
    pub(crate) accent_hot: u32,
    pub(crate) accent_text: u32,
    pub(crate) control: u32,
    pub(crate) control_hot: u32,
    pub(crate) control_pressed: u32,
    pub(crate) control_stroke: u32,
    pub(crate) field: u32,
    pub(crate) field_stroke: u32,
}

// Keep the native test interface in step with Tests/updater.h.
const _: () = {
    use core::mem::offset_of;
    assert!(size_of::<JsonValue>() == 48);
    assert!(offset_of!(JsonValue, count) == 40);
    assert!(size_of::<ProgramSettings>() == 6376);
    assert!(offset_of!(ProgramSettings, api_key) == 4174);
    assert!(size_of::<AppSettings>() == 32056);
    assert!(offset_of!(AppSettings, programs) == 168);
    assert!(size_of::<UpdateResult>() == 6768);
    assert!(offset_of!(UpdateResult, message) == 392);
    assert!(size_of::<ActivityEntry>() == 2208);
    assert!(offset_of!(ActivityEntry, is_error) == 2200);
    assert!(size_of::<Coordinator>() == 96);
    assert!(offset_of!(Coordinator, busy) == 88);
    assert!(offset_of!(Coordinator, parallel_checks) == 92);
    assert!(size_of::<SettingsStore>() == 2672);
    assert!(offset_of!(SettingsStore, lock) == 2560);
    assert!(offset_of!(SettingsStore, saved_input_hash) == 2600);
    assert!(offset_of!(SettingsStore, saved_file_hash) == 2632);
    assert!(offset_of!(SettingsStore, saved_size) == 2664);
};
