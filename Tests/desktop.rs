//! Optional startup benchmark for one to three local development builds.
//! Each launch uses an empty temporary profile on a private Windows desktop.
//! No update checks, installations or changes to an existing profile.
use std::{
    env,
    ffi::OsStr,
    fs::{self, File},
    io::{self, BufWriter, Write},
    os::windows::ffi::OsStrExt,
    path::{Path, PathBuf},
    process,
    ptr::{null, null_mut},
    thread,
    time::{Duration, Instant},
};
use windows_sys::{
    core::w,
    Win32::{
        Foundation::*,
        System::{
            ProcessStatus::{K32GetProcessMemoryInfo, PROCESS_MEMORY_COUNTERS_EX},
            StationsAndDesktops::{CloseDesktop, CreateDesktopW, EnumDesktopWindows, HDESK},
            Threading::*,
            WindowsProgramming::QueryProcessCycleTime,
        },
        UI::{Input::KeyboardAndMouse::IsWindowEnabled, WindowsAndMessaging::*},
    },
};

fn wide(s: &OsStr) -> Vec<u16> {
    s.encode_wide().chain([0]).collect()
}

// Refuse a normal build even if it was copied into a folder named "dev".
fn verify_dev(exe: &Path) -> io::Result<()> {
    let pe = fs::read(exe)?;
    let has = |needle: &[u8]| pe.windows(needle.len()).any(|s| s == needle);
    let marker: Vec<_> = "MediaCenterUpdater.Dev.Instance".encode_utf16().flat_map(u16::to_le_bytes).collect();
    if !pe.starts_with(b"MZ") || !has(&marker) || !has(b"level=\"asInvoker\"") || has(b"requireAdministrator") {
        return Err(io::Error::other(format!("Expected a development EXE at {}", exe.display())));
    }
    Ok(())
}

struct Profile(PathBuf);
impl Profile {
    fn create(case: &str) -> io::Result<Self> {
        let path = env::temp_dir().join(format!("MediaCenterUpdater.Benchmark.{}", process::id()));
        // Only take ownership if this call created the directory.
        fs::create_dir(&path)?;
        let profile = Self(path);
        let programs = (0..5).map(|id| format!(r#"{{"Id":{id},"Enabled":false,"AutoInstall":false,"ServerUrl":"","ApiKey":"","WaitWhileInUse":true}}"#))
            .collect::<Vec<_>>().join(",");
        let daily = if case == "daily" {
            r#""ScheduleMode":1,"DailyHour":21,"DailyMinute":47,"DailyDays":66,"AppUpdateMode":1,"AppUpdateHour":0,"AppUpdateMinute":5,"AppUpdateDays":24,"#
        } else {
            ""
        };
        fs::write(
            profile.0.join("settings.json"),
            format!(
                r#"{{"SettingsVersion":1,"Theme":"Dark","MinimizeToTray":false,"ScheduleEnabled":false,"AppUpdateCheck":false,"AppUpdateInstall":false,{daily}"Programs":[{programs}]}}"#
            ),
        )?;
        if case == "history" {
            let mut log = BufWriter::new(File::create(profile.0.join("activity.jsonl"))?);
            for i in 0..9000 {
                writeln!(log, "{{\"Time\":\"2026-11-01T{:02}:{:02}:{:02}.0000000+00:00\",\"Application\":\"Radarr\",\"Message\":\"Record {i}. The installed version is up to date.\",\"IsError\":false}}\r",
                    i/3600, i/60%60, i%60)?;
            }
            log.flush()?;
        }
        Ok(profile)
    }
}

impl Drop for Profile {
    fn drop(&mut self) {
        if let Err(e) = fs::remove_dir_all(&self.0) {
            eprintln!("Could not remove {} ({e})", self.0.display());
        }
    }
}

struct Desktop {
    name: Vec<u16>,
    handle: HDESK,
}

impl Desktop {
    fn create() -> io::Result<Self> {
        let name = wide(OsStr::new(&format!("MCU.Benchmark.{}", process::id())));
        let handle = unsafe { CreateDesktopW(name.as_ptr(), null(), null(), 0, GENERIC_ALL, null()) };
        if handle.is_null() {
            return Err(io::Error::last_os_error());
        }
        Ok(Self { name, handle })
    }
}

impl Drop for Desktop {
    fn drop(&mut self) {
        unsafe {
            CloseDesktop(self.handle);
        }
    }
}

struct Child(HANDLE);
impl Drop for Child {
    fn drop(&mut self) {
        // Only a child that failed a check or timed out can be running here.
        unsafe {
            if WaitForSingleObject(self.0, 0) == WAIT_TIMEOUT {
                TerminateProcess(self.0, 1);
                WaitForSingleObject(self.0, 5000);
            }
            CloseHandle(self.0);
        }
    }
}

struct Windows {
    pid: u32,
    main: HWND,
    key: HWND,
    count: usize,
}

unsafe extern "system" fn find_main(window: HWND, context: LPARAM) -> i32 {
    let windows = &mut *(context as *mut Windows);
    let mut pid = 0;
    GetWindowThreadProcessId(window, &raw mut pid);
    if pid == windows.pid {
        let mut class = [0u16; 64];
        let n = GetClassNameW(window, class.as_mut_ptr(), class.len() as i32);
        if class[..n as usize].iter().copied().eq("MediaCenterUpdaterWindow".encode_utf16()) {
            windows.main = window;
            return FALSE;
        }
    }
    TRUE
}

unsafe extern "system" fn count_controls(window: HWND, context: LPARAM) -> i32 {
    let windows = &mut *(context as *mut Windows);
    windows.count += 1;
    if GetDlgCtrlID(window) == 119 {
        windows.key = window;
    }
    TRUE
}

fn message(window: HWND, id: u32, command: usize) -> io::Result<()> {
    if unsafe { SendMessageTimeoutW(window, id, command, 0, SMTO_ABORTIFHUNG, 5000, null_mut()) } == 0 {
        return Err(io::Error::other("The test window failed to respond"));
    }
    Ok(())
}

fn elapsed(start: Instant) -> f64 {
    start.elapsed().as_secs_f64() * 1000.0
}

fn measure(desktop: &mut Desktop, exe: &Path, case: &str, round: usize, build: usize) -> io::Result<()> {
    let profile = Profile::create(case)?;
    let folder = wide(profile.0.as_os_str());
    let path = wide(exe.as_os_str());
    // This standalone, single-threaded tool sets only its own inherited environment.
    env::set_var("MCU_DEV_DATA", &profile.0);
    let startup = STARTUPINFOW {
        cb: size_of::<STARTUPINFOW>() as u32,
        lpDesktop: desktop.name.as_mut_ptr(),
        ..Default::default()
    };
    let mut process = PROCESS_INFORMATION::default();
    // All queries and commands below target windows enumerated for this PID on
    // our desktop. The callbacks borrow Windows only during the synchronous call.
    unsafe {
        let existing = OpenMutexW(SYNCHRONIZATION_SYNCHRONIZE, FALSE, w!("Local\\MediaCenterUpdater.Dev.Instance"));
        if !existing.is_null() {
            CloseHandle(existing);
            return Err(io::Error::other("Another development copy is active"));
        }
        if GetLastError() != ERROR_FILE_NOT_FOUND {
            return Err(io::Error::last_os_error());
        }
        let start = Instant::now();
        if CreateProcessW(
            path.as_ptr(),
            null_mut(),
            null(),
            null(),
            FALSE,
            0,
            null(),
            folder.as_ptr(),
            &startup,
            &raw mut process,
        ) == 0
        {
            return Err(io::Error::last_os_error());
        }
        let child = Child(process.hProcess);
        CloseHandle(process.hThread);
        let mut windows = Windows { pid: process.dwProcessId, main: null_mut(), key: null_mut(), count: 0 };
        if WaitForInputIdle(child.0, 10000) != 0 {
            return Err(io::Error::other("Development build did not start"));
        }
        while windows.main.is_null() {
            EnumDesktopWindows(desktop.handle, Some(find_main), &raw mut windows as LPARAM);
            if start.elapsed() > Duration::from_secs(12) || WaitForSingleObject(child.0, 0) != WAIT_TIMEOUT {
                return Err(io::Error::other("Updater window not found"));
            }
            if windows.main.is_null() {
                thread::sleep(Duration::from_micros(150));
            }
        }
        let h = windows.main;
        message(h, WM_NULL, 0)?;
        let check = GetDlgItem(h, 100);
        let install = GetDlgItem(h, 101);
        if check.is_null() || install.is_null() || IsWindowEnabled(install) != FALSE || IsWindowVisible(h) == FALSE
        {
            return Err(io::Error::other("Expected a visible development window with installs disabled"));
        }
        while IsWindowEnabled(check) == FALSE {
            if start.elapsed() > Duration::from_secs(12) {
                return Err(io::Error::other("Update checks stayed disabled"));
            }
            thread::sleep(Duration::from_micros(150));
        }
        let ready = elapsed(start);
        message(h, WM_NULL, 0)?;
        thread::sleep(Duration::from_millis(if case == "start" { 600 } else { 200 }));
        message(h, WM_NULL, 0)?;
        let size = size_of::<PROCESS_MEMORY_COUNTERS_EX>() as u32;
        let mut memory = PROCESS_MEMORY_COUNTERS_EX { cb: size, ..Default::default() };
        let mut cycles = 0;
        if K32GetProcessMemoryInfo(child.0, (&raw mut memory).cast(), size) == 0
            || QueryProcessCycleTime(child.0, &raw mut cycles) == 0
        {
            return Err(io::Error::last_os_error());
        }
        EnumChildWindows(h, Some(count_controls), &raw mut windows as LPARAM);
        let tab = Instant::now();
        message(h, WM_COMMAND, 103)?;
        message(h, WM_NULL, 0)?;
        let settings = elapsed(tab);
        if windows.key.is_null() || IsWindowVisible(windows.key) == FALSE {
            return Err(io::Error::other("Settings did not appear"));
        }
        thread::sleep(Duration::from_millis(30));
        message(h, WM_COMMAND, 102)?;
        message(h, WM_NULL, 0)?;
        thread::sleep(Duration::from_millis(30));
        let exit = Instant::now();
        let mut code = 1;
        if PostMessageW(h, WM_COMMAND, 127, 0) == 0
            || WaitForSingleObject(child.0, 7500) != WAIT_OBJECT_0
            || GetExitCodeProcess(child.0, &raw mut code) == 0
            || code != 0
        {
            return Err(io::Error::other("Development build failed to exit cleanly"));
        }
        let end = elapsed(exit);
        if round != 0 {
            println!(
                "{case},{round},{build},{ready:.5},{settings:.5},{end:.5},{},{},{},{cycles},{}",
                memory.WorkingSetSize, memory.PeakWorkingSetSize, memory.PrivateUsage, windows.count
            );
        }
    }
    Ok(())
}

fn main() -> io::Result<()> {
    let args: Vec<_> = env::args_os().skip(1).collect();
    let case = args.first().and_then(|s| s.to_str()).unwrap_or("");
    let rounds = args.get(1).and_then(|s| s.to_str()?.parse::<usize>().ok()).unwrap_or(0);
    if !(3..=5).contains(&args.len())
        || !(1..=1000).contains(&rounds)
        || !matches!(case, "start" | "history" | "daily")
    {
        return Err(io::Error::other(
            "Usage: desktop <start|history|daily> <rounds> <dev.exe> [dev2.exe] [dev3.exe]",
        ));
    }
    let builds = args[2..].iter().map(fs::canonicalize).collect::<io::Result<Vec<_>>>()?;
    for (i, file) in builds.iter().enumerate() {
        verify_dev(file)?;
        eprintln!("Build {}  {}", i + 1, file.display());
    }
    let mut desktop = Desktop::create()?;
    println!(
        "case,round,build,ready_ms,settings_ms,exit_ms,working_bytes,peak_bytes,private_bytes,cycles,controls"
    );
    // Warm up once. Rotate each starting position and its reverse.
    for round in 0..=rounds {
        let turn = round.saturating_sub(1);
        for i in 0..builds.len() {
            let pos = if turn % 2 == 0 { i } else { builds.len() - 1 - i };
            let index = (pos + turn / 2) % builds.len();
            measure(&mut desktop, &builds[index], case, round, index + 1)?;
        }
    }
    Ok(())
}
