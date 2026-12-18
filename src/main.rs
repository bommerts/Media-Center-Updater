#![no_std]
#![no_main]
#![windows_subsystem = "windows"]

#[no_mangle]
pub extern "system" fn updater_start() -> ! {
    updater::run()
}
