//! Saved preferences, program defaults and update results.
use crate::*;

impl ProgramSettings {
    // Called on newly cleared storage, including the buffers owned by the
    // compatibility tests. Don't construct another full program on the stack.
    fn init(&mut self, id: i32) {
        self.id = id;
        self.enabled = true;
        self.auto_install = true;
        self.wait_while_in_use = true;
        let address = match id {
            APP_RADARR => b"http://localhost:7878",
            APP_SONARR => b"http://localhost:8989",
            _ => return,
        };
        for (ch, &byte) in self.server_url.iter_mut().zip(address) {
            *ch = byte as u16;
        }
    }
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn program_defaults(program: *mut ProgramSettings, id: i32) {
    program.write_bytes(0, 1);
    (*program).init(id);
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn settings_defaults(settings: *mut AppSettings) {
    settings.write_bytes(0, 1);
    let settings = &mut *settings;
    str_copy(settings.theme.as_mut_ptr(), settings.theme.len(), w!("Dark"));
    settings.minimize_to_tray = true;
    settings.schedule = ScheduleTiming::interval(6 * 60, INTERVAL_HOURS);
    settings.app_update_check = true;
    settings.app_update_timing = ScheduleTiming::interval(24 * 60, INTERVAL_DAYS);
    settings.program_count = APP_COUNT;
    for (id, program) in settings.programs.iter_mut().enumerate() {
        program.init(id as i32);
    }
}

#[cfg_attr(feature = "harness", no_mangle)]
#[cfg_attr(not(feature = "harness"), inline)]
pub(crate) unsafe extern "system" fn settings_program(settings: *mut AppSettings, id: i32) -> *mut ProgramSettings {
    // Other UI fields can hold pointers into this array. Inspect only the id
    // and return the original pointer, without reborrowing the entire array.
    for i in 0..(*settings).program_count.min(APP_COUNT) {
        let program = &raw mut (*settings).programs[i as usize];
        if (*program).id == id {
            return program;
        }
    }
    null_mut()
}

pub(crate) fn interval_unit_minutes(unit: i32) -> i32 {
    match unit {
        INTERVAL_DAYS => 24 * 60,
        INTERVAL_HOURS => 60,
        _ => 1,
    }
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) extern "system" fn interval_from_unit(count: i32, unit: i32) -> i32 {
    let minutes = interval_unit_minutes(unit);
    // Round inward so the result remains a whole number of the selected unit.
    let low = (INTERVAL_MIN_MINUTES + minutes - 1) / minutes;
    let high = INTERVAL_MAX_MINUTES / minutes;
    count.clamp(low, high) * minutes
}

impl ScheduleTiming {
    fn interval(minutes: i32, unit: i32) -> Self {
        Self {
            mode: SCHEDULE_INTERVAL,
            interval_minutes: minutes,
            interval_unit: unit,
            daily_hour: 3,
            daily_minute: 0,
            daily_days: ALL_DAYS,
        }
    }

    pub(crate) fn normalize(&mut self) {
        if self.mode != SCHEDULE_DAILY {
            self.mode = SCHEDULE_INTERVAL;
        }
        self.interval_minutes = self.interval_minutes.clamp(INTERVAL_MIN_MINUTES, INTERVAL_MAX_MINUTES);
        if !(INTERVAL_MINUTES..INTERVAL_UNIT_COUNT).contains(&self.interval_unit) {
            self.interval_unit = INTERVAL_HOURS;
        }
        // Choose the largest unit that can show the full value without rounding.
        while self.interval_unit > INTERVAL_MINUTES
            && self.interval_minutes % interval_unit_minutes(self.interval_unit) != 0
        {
            self.interval_unit -= 1;
        }
        self.daily_hour = self.daily_hour.clamp(0, 23);
        self.daily_minute = self.daily_minute.clamp(0, 59);
        self.daily_days = self.days();
    }

    pub(crate) fn days(&self) -> i32 {
        match self.daily_days & ALL_DAYS {
            0 => ALL_DAYS,
            days => days,
        }
    }
}

#[inline(never)]
pub(crate) fn app_name(id: i32) -> *const u16 {
    match id {
        APP_PLEX => w!("Plex Media Server"),
        APP_SABNZBD => w!("SABnzbd"),
        APP_RADARR => w!("Radarr"),
        APP_SONARR => w!("Sonarr"),
        _ => w!("Pulsarr"),
    }
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) extern "system" fn app_key(id: i32) -> *const u16 {
    match id {
        APP_PLEX => w!("Plex"),
        APP_SABNZBD => w!("Sabnzbd"),
        APP_RADARR => w!("Radarr"),
        APP_SONARR => w!("Sonarr"),
        _ => w!("Pulsarr"),
    }
}

#[inline(never)]
pub(crate) fn app_description(id: i32) -> *const u16 {
    match id {
        APP_PLEX => w!("Your media library, always ready."),
        APP_SABNZBD => w!("Keep your download manager current."),
        APP_RADARR => w!("Movie collection management."),
        APP_SONARR => w!("TV series collection management."),
        _ => w!("Plex watchlist automation."),
    }
}

#[inline(never)]
pub(crate) fn app_usage_description(id: i32) -> *const u16 {
    match id {
        APP_PLEX => w!("Someone is watching or listening."),
        APP_SABNZBD => w!("A download is in progress or being unpacked."),
        APP_RADARR | APP_SONARR => w!("A search, import, rename, or other task is running."),
        _ => w!("Pulsarr is starting up or syncing watchlists."),
    }
}

#[cfg_attr(feature = "harness", no_mangle)]
#[inline(never)]
pub(crate) unsafe extern "system" fn result_set(
    result: *mut UpdateResult,
    id: i32,
    state: i32,
    installed: *const u16,
    available: *const u16,
    message: *const u16,
) {
    set_bytes(result, 0, size_of::<UpdateResult>());
    (*result).id = id;
    (*result).state = state;
    str_copy((&raw mut (*result).installed_version).cast::<u16>(), VERN, installed);
    str_copy((&raw mut (*result).available_version).cast::<u16>(), VERN, available);
    str_copy((&raw mut (*result).message).cast::<u16>(), MSGN, message);
}
