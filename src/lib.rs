//! Media Center Updater for Windows x64.
//!
//! The message loop owns the UI. Workers receive copies of the saved preferences
//! and return owned messages. Test builds expose the same code through a narrow
//! compatibility interface so the C and Rust implementations can run identical tests.
#![cfg_attr(not(test), no_std)]
#![allow(non_snake_case)]

use core::{
    arch::x86_64::*,
    ffi::c_void as void,
    mem::{size_of, zeroed},
    ptr::{null, null_mut},
    sync::atomic::{AtomicI32, Ordering},
};
use windows_sys::core::GUID;
use windows_sys::Win32::System::Threading::STARTF_USESHOWWINDOW;
use windows_sys::{s, w};

mod win;
use win::*;
mod types;
use types::*;
mod memory;
use memory::*;
mod text;
use text::{Piece::*, *};
mod util;
use util::*;
mod models;
use models::*;
mod settings;
use settings::*;
mod coordinator;
use coordinator::*;
mod http;
use http::*;
mod json;
use json::*;
mod xml;
use xml::*;
mod providers;
use providers::*;
mod discovery;
use discovery::*;
mod system;
use system::*;
mod com;
use com::*;
mod selfupdate;
use selfupdate::*;
mod integration;
use integration::*;
mod ui;
use ui::*;
mod mainwindow;
use mainwindow::*;
mod entry;

include!(concat!(env!("OUT_DIR"), "/version.rs"));

const PATHN: usize = 1024;
const URLN: usize = 2084;
const KEYN: usize = 1100;
const MSGN: usize = 1024;
const VERN: usize = 96;
const SETTINGS_VERSION: i32 = 1;
const INTERVAL_MIN_MINUTES: i32 = 15;
const INTERVAL_MAX_MINUTES: i32 = 30 * 24 * 60;
const ALL_DAYS: i32 = 0x7f;
const TICKS_PER_SECOND: i64 = 10_000_000;
const TICKS_PER_MINUTE: i64 = 60 * TICKS_PER_SECOND;
const TICKS_PER_HOUR: i64 = 60 * TICKS_PER_MINUTE;
const TICKS_PER_DAY: i64 = 24 * TICKS_PER_HOUR;
const IN_USE_RETRY_MINUTES: i32 = 30;
const INSTALLER_LOGS_KEPT: usize = 3;
const MAXIMUM_CONFIG_LENGTH: usize = 1_000_000;
const DOWNLOAD_LIMIT: u64 = 1_500_000_000;
const MAX_INSTALLER_BYTES: u64 = 500_000_000;
const SETTINGS_LIMIT: usize = 16 * 1024 * 1024;
const ACTIVITY_ROWS: i32 = 30;
const APP_ICON: i32 = 1;

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) extern "system" fn app_is_development() -> bool {
    cfg!(feature = "dev")
}

#[cfg(test)]
#[path = "../Tests/rust.rs"]
mod tests;

#[cfg(not(test))]
#[panic_handler]
fn panic(_: &core::panic::PanicInfo<'_>) -> ! {
    // No unwinding through Windows callbacks.
    unsafe { ExitProcess(3) }
}

/// Run once, on the initial Windows thread. Return through ExitProcess so the
/// entry point needs no C runtime startup code.
pub fn run() -> ! {
    // SAFETY: the single-instance gate runs before any state is shared and
    // the process exits when its window closes.
    unsafe {
        let mut startup: STARTUPINFOW = zeroed();
        GetStartupInfoW(&raw mut startup);
        let show =
            if startup.dwFlags & STARTF_USESHOWWINDOW != 0 { startup.wShowWindow as i32 } else { SW_SHOWNORMAL };
        let status = entry::window_main(GetModuleHandleW(null()), null_mut(), null_mut(), show);
        ExitProcess(status as u32)
    }
}
