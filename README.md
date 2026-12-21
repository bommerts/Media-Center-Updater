<p align="center"><img src="Assets/Logo.svg" alt="" width="96"></p>

<h1 align="center">Media Center Updater</h1>

<p align="center"><strong>Current version: 0.4.10</strong> · <a href="https://github.com/bommerts/Media-Center-Updater/releases/latest">Download the installer</a></p>

A Windows app that keeps the software on a home media server up to date. It checks for and installs updates for **Plex Media Server**, **SABnzbd**, **Radarr**, **Sonarr**, and **Pulsarr**, either when you click a button or on a schedule.

![Media Center Updater showing Plex Media Server, SABnzbd, Radarr, Sonarr, and Pulsarr with Monitor and Automatic install switches](docs/screenshot.png)

*The screenshot shows the development build, which disables installation. The Windows release supports both manual and automatic updates.*

## Features

- Checks all supported apps at once, or installs their updates in one click.
- Scheduled updates, at an interval you choose (from 15 minutes to 30 days) or at a set time on the days of the week you pick.
- Per-app switches to monitor an app, and to let it update automatically.
- Waits to update an app while it is in use: Plex streaming, SABnzbd downloading, Radarr or Sonarr running a task, or Pulsarr syncing. This is on for every app by default.
- Verifies every download (checksums and signatures) before installing, and never reboots Windows.
- Finds the Radarr, Sonarr, and Pulsarr API keys on the PC for you, and stores keys encrypted.
- Can start when you sign in to Windows, without an administrator prompt each time.
- Minimizes to the notification area (system tray) so it can keep running in the background.
- Light, dark, or system theme.
- Press **Ctrl+Tab** to switch between Updates and Settings. When a tab has focus, you can also use the left and right arrow keys.

Starting with version 0.4.8, Media Center Updater is written in Rust. It runs from a single `MediaCenterUpdater.exe` with no separate runtime to install. You can [build it from source](#building) or compare the [earlier C11 code](https://github.com/bommerts/Media-Center-Updater/tree/performance-c), [assembly code](https://github.com/bommerts/Media-Center-Updater/tree/bce8fafc7bb9445c47d135ff19038cf432fa7035) and [benchmark results](#comparison-on-windows-x64).

## Why these apps, and why Windows only?

I built this for my own media server, so it supports the apps I run today (Plex Media Server, SABnzbd, Radarr, Sonarr and Pulsarr) on the operating system I run them on, Windows.

That's where it started, not where it has to stop. I'm open to adding:

- **More apps**, such as Jellyfin, Emby, Lidarr, Prowlarr, Readarr, Bazarr, Overseerr or qBittorrent.
- **More operating systems.** The app is Windows only today, but I'd welcome support for macOS and Linux.

If you'd like to help, contributions are welcome under the project's [MIT License](LICENSE). Open an issue to suggest an app or platform, or to talk through an idea before you start, or send a pull request.

## Requirements

- Windows 10 (version 2004 or later) or Windows 11, x64.
- The applications you want to update already installed on the same PC as the updater. You don't need all five; turn off monitoring for any you don't use.
- Administrator rights on that PC. Most installers need them.

## Installing on your media server

The updater must run **on the same Windows PC as your media apps**. It updates the copies installed on that PC, so it can't update a server elsewhere on your network. In these steps, "media server" means that PC.

### Step 1: Install

1. Sign in to the media server as the **Windows account that runs your media apps**. If Plex or SABnzbd run as a normal app rather than a Windows service, they run under that one user's account. The updater refuses to restart an app that belongs to a different account. Your Windows password is never stored.
2. Download `MediaCenterUpdater-<version>-Setup.exe` from the [latest release](https://github.com/bommerts/Media-Center-Updater/releases/latest).
3. Run it and follow the steps. It installs to `C:\Program Files\Media Center Updater` and adds a Start menu shortcut.

The installer isn't code-signed yet, so Windows SmartScreen may say it "protected your PC". Click **More info**, then **Run anyway**.

Prefer to build it yourself? See [Building](#building).

### Step 2: First run

1. Open **Media Center Updater** from the Start menu (or let the installer start it) and approve the Windows administrator prompt. The app asks for this every time it starts, because most installers need administrator rights.
2. Turn off **Monitor** for any of the five programs you don't have installed.
3. **Radarr and Sonarr:** check their URLs. The defaults are `http://localhost:7878` and `http://localhost:8989`. If you changed the port, added a URL base (such as `/radarr`) or use HTTPS, enter the address you use in your browser on the media server, then click **Save connections**. The app usually finds the API keys by itself. If a key box stays empty, copy the key from that app's **Settings > General > Security**.
4. **Pulsarr:** read the installation note. If it says your setup needs attention, reinstall Pulsarr with its official Windows installer and select the Windows service option.
5. Click **Check for updates**. This only checks and installs nothing, so it's a safe way to confirm each program is detected.

### Step 3: Keep it running

1. Turn on **Start with Windows when I sign in**. The updater then starts in the notification area each time you sign in, without an administrator prompt.
2. Optional: turn on **Scheduled updates** and pick how often to check, or a time of day and the days it applies to. Choose a time when nobody is watching or downloading, because updates briefly restart the apps.
3. Close the window. The updater keeps running in the notification area, next to the clock.

The updater only runs while someone is signed in to the media server. If your server sits at the sign-in screen after a reboot, scheduled updates won't run until someone signs in. Windows can sign in automatically if you want unattended updates; that's a Windows setting, not part of this app.

### Updating the updater

If you installed with the setup program, the updater can update itself. In **Settings > Auto-update**:

- **Check for new versions** (on by default) checks GitHub when the app starts and then as often as you choose, and tells you when a new version is out. Choose **Install version …** to install it.
- **When to check** sets how often that happens: **At regular intervals** (every so many minutes, hours or days, from 15 minutes to 30 days; once a day unless you change it) or **At a set time** on the days of the week you check. The next automatic check is shown underneath.
- **Install new versions automatically** (off by default) installs new versions without asking. It waits until no app updates are running, then closes, installs, and reopens the updater where it was (window or notification area). Turning off automatic checks or installation before setup starts cancels a pending automatic install.

Every download is checked against the SHA-256 checksum published with the GitHub release before it runs. Copies you built yourself can check for new versions, but install them by hand.

To update by hand, download the newer installer from the [releases page](https://github.com/bommerts/Media-Center-Updater/releases) and run it. It closes the running updater, installs over the old version, and keeps your settings. The version you have is shown in the title bar and at the bottom of **Settings**.

### Uninstalling

Uninstall **Media Center Updater** from Windows **Settings > Apps > Installed apps**. This also removes its "Start with Windows" task. Your settings, saved keys and logs stay in `%LOCALAPPDATA%\MediaCenterUpdater`; delete that folder too if you want them gone.

## Use

1. **Check for updates** checks monitored programs at the same time without installing anything. The updater reports results in the saved program order, even when another app responds first.
2. Review each program's **Monitor** and **Automatic install** switches. Both are on by default.
3. **Check & install** works through one program at a time. It checks and applies eligible updates according to each program's Automatic install switch.
4. Optional: turn on **Start with Windows when I sign in**. This creates a Task Scheduler task for the current Windows user that starts the updater in the tray with administrator rights, so there is no elevation prompt at each sign-in. Use this option rather than a shortcut in the Startup folder. It runs after sign-in, not before.
5. Optional: turn on **Scheduled updates** and choose when to check. **At regular intervals** repeats every so many minutes, hours or days, from 15 minutes to 30 days. **At a set time** runs at one local time on the days of the week you check, such as every day at 3 AM or only on Sundays. Scheduled runs install updates for monitored programs that have Automatic install turned on. The schedule is off by default.
6. **Settings > Wait while apps are in use** is on by default. The updater checks activity again just before installation. If the app is busy, a scheduled run retries in about 30 minutes or at the next scheduled check, whichever comes first. If the check fails or the response is incomplete, the update waits and the updater shows why. Uncheck an app to update it even while it is busy. Pulsarr requires sign-in by default, so this check needs a Pulsarr API key. The updater reads one from Pulsarr's database on this PC by itself. A **Pulsarr API key** box with a **Find key** button appears only when a key is needed. If Pulsarr has no key yet, create one in Pulsarr under **Utilities > API Keys**, then click **Find key**.

Closing or minimizing the window hides it in the notification area by default. Click the tray icon to reopen it; its menu offers Open, Check for updates, and Exit. Settings let you turn this off, start minimized, and choose a Light, Dark, or system theme. The updater only runs while a Windows user is signed in and the PC is awake. A missed scheduled run happens once when the app next resumes or starts. If the updater cannot save the next run time, the missed run stays due and is retried when saving works again.

## Supported update methods

| Application | Check and install method |
| --- | --- |
| Plex Media Server | Official public Plex release feed, matching the installed architecture. Verifies the feed checksum and Plex's Authenticode signature, then runs the installer silently without rebooting. |
| SABnzbd | Latest stable GitHub release, matching Windows installer, SHA-256 check, silent update. Restarts the app or service if it was running. |
| Radarr | The app's own version and update APIs and built-in update command. Confirms the new version after restart. |
| Sonarr | Same as Radarr, following Sonarr's configured release branch. |
| Pulsarr | Latest stable GitHub release, SHA-256 check, silent Windows installer. Requires Pulsarr's official Windows installer with the Windows service option, and keeps its saved install options. |

The updater only updates existing installations. It does not install missing applications, update Docker containers, or replace source checkouts. Plex uses its public release channel; Plex Pass preview builds are not included. Radarr and Sonarr stay on whichever release branch they're configured for.

### Radarr and Sonarr connections

Radarr and Sonarr default to `http://localhost:7878` and `http://localhost:8989`. If yours use a different port, URL base, or HTTPS, change the URL in the app.

They also need an API key, which works like a password that lets the updater check them and ask them to update. When the updater opens, it reads each app's local settings file and fills in any empty key boxes. Each saved key is encrypted for the current Windows account, app and server address. Editing the address clears the key box. Find or enter the key for the new address before saving. **Find API keys again** repeats the search and replaces a key only when it finds a matching one. Keys are only read for addresses on this PC; for anything else, copy the key from the app's **Settings > General > Security** and click **Save connections**.

Plex and SABnzbd don't need API keys. Pulsarr's key is only used to check whether it is busy, so it appears under **Wait while apps are in use** when needed.

### Pulsarr installation check

Automatic Pulsarr updates need its official Windows installer with the Windows service option, so the installer can stop Pulsarr, update it, and start it again. The app checks your installation at launch and when you click **Find API keys again**, and tells you whether it already meets this requirement. A supported installation doesn't need reinstalling.

## Safety

Updates can briefly interrupt playback or downloads. Installers run one at a time. The app prevents overlapping runs, rechecks versions just before installing, verifies downloads, never reboots Windows, and reports failures for each application separately. For desktop copies of Plex and SABnzbd, it preserves launch arguments and restarts the app with standard permissions. It stops the update if it finds multiple copies, a different Windows account or session, or a relative SABnzbd configuration path. When setup finishes, it tries to restore previously running services even if the version check fails or Windows needs a restart.

If an installer times out, the updater lets it finish. Other installations wait until setup exits, even if the updater itself restarts. Automatic retries for the affected application pause until the new version is confirmed. Check the installer log and installed version before trying again. The pending marker in `%LOCALAPPDATA%\MediaCenterUpdater\Pending` clears itself once the installer finishes and the new version is confirmed. If an install failed, check the application before deleting its pending marker by hand.

## Data

Settings, recent activity, installer logs, and crash reports are stored in `%LOCALAPPDATA%\MediaCenterUpdater` for the Windows user running the updater. **Open log folder** opens it. If settings or encrypted keys cannot be read, automatic updates pause and the original file stays untouched. Review the settings, choose **Save connections**, then re-enable the schedule. The updater keeps one recovery backup in `settings.previous.json`.

The updater keeps the current activity log (up to 2 MB) and crash log (up to 512 KiB) and one previous copy of each. If a locked file prevents rotation, it skips the new entry. At startup and after each install it keeps the newest three installer logs for each app and for the updater itself, and removes installers left behind for more than a day.

## Building

Install [Rust](https://rustup.rs/) with the stable x64 MSVC toolchain and [Visual Studio Build Tools](https://visualstudio.microsoft.com/downloads/) with **Desktop development with C++** and the Windows SDK. The SDK supplies the Windows resource compiler and linker. The compatibility tests use the Microsoft C compiler.

Build and test without changing the local app from a PowerShell prompt in the repository.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Publish.ps1 -NoStage
```

The compiled app is `build\rust\release\MediaCenterUpdater.exe`. Omit `-NoStage` to replace `App\MediaCenterUpdater.exe` after the tests pass. Other files in `App` stay in place. With [Inno Setup 6](https://jrsoftware.org/isinfo.php) installed, `-Installer` also creates a setup program in `Installer\Output`. The version in `Cargo.toml` supplies both the app and Windows file versions.

The app is native Rust. It calls Windows through Microsoft's `windows-sys` bindings and uses the Windows process heap. The release build uses link-time optimization and a small Windows entry point without the Rust standard library. Windows calls, message handlers and some internal data structures use unsafe Rust. The C code under `Tests` links to a separate test build of the Rust library and is never compiled into the app.

### Development copy

The normal app requests administrator rights and shares its profile with an installed copy. Build the separate development copy with the following command.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Publish.ps1 -Dev
```

`build\rust-dev\release\MediaCenterUpdater.exe` runs without elevation alongside an installed copy. It checks for updates only, even on a schedule or when run as administrator. It cannot install updates or change the Windows startup task. It stores its data under `%LOCALAPPDATA%\MediaCenterUpdater.Dev` unless `MCU_DEV_DATA` names a different folder.

### Tests and benchmarks

The build runs Rust unit tests and the existing cross-language checks for update decisions, concurrent requests, ordered results, sequential installs, schedules, encrypted settings, recovery, log rotation, Unicode and interrupted downloads. The tests use temporary data, loopback servers and a simulated installer. They never install updates or contact live media apps.

After a `-NoStage` build, run any of the following from the repository.

```powershell
.\build\rust\release\tests.exe
.\build\rust\release\benchmark.exe
.\build\rust\release\benchmark.exe --checks
.\build\rust\release\benchmark.exe --windows
```

- The default benchmark checks the results of seven offline operations and prints CSV timings in nanoseconds per operation after warm-up.
- `--checks` simulates two replies per app with 50 ms per reply. It verifies the results and reports the average of eight sequential and eight parallel runs, including activity logging.
- `--windows` measures one lookup of a missing test task and a WMI query for the benchmark process's own command line. It makes no changes. Run in fresh processes to compare first-use costs.

Optional inspections in `tests.exe` use real services. `--inspect-local` checks for updates, `--inspect-usage` checks whether apps are busy, and `--inspect-pulsarr-key` looks for the key without printing it. `--inspect-self-update 0.1.0` downloads and verifies the latest updater release as if version 0.1.0 were installed, without running it.

### Startup and memory

With the development build available, use an x64 Developer PowerShell window. The optional Rust example takes a workload, the number of measured rounds and one to three paths to local development builds.

```powershell
cargo.exe build --release --locked --example desktop
.\target\release\examples\desktop.exe start 36 .\build\rust-dev\release\MediaCenterUpdater.exe
```

Use `history` for 9,000 log entries or `daily` for two daily schedules. Supply the C and assembly development EXEs as additional arguments to compare all three in the same run. Close any running development copy first. The driver checks the development markers, uses a private desktop and a fresh temporary profile, and removes it after exit. It warms up each build once, changes the launch order each round and writes CSV data. Use the median of each column per build. It never clicks a check or install button.

### Comparison on Windows x64

The new Rust EXE is **244.5 KiB** with the full icon and Windows resources. It is 81 KiB smaller than the previous Rust build (24.9%) and 12 KiB smaller than assembly (4.7%). Compared with previous Rust, repeat Radarr checks took 24.8% less time. Checking Radarr and Sonarr together took 15.5% less time. When each server reply took an extra 50 ms, all three versions took about 107 ms.

Measured December 17, 2026 on Windows 11 x64 (build 26300) with an AMD Ryzen 9 9950X3D. The benchmarks used version 0.4.7 for all three builds. The [optimized Rust code](https://github.com/bommerts/Media-Center-Updater/tree/d249e3959f8d99b20fb9c77301360f061228353e) became the basis for 0.4.8. Both Rust builds use Rust 1.99.1 with link-time optimization. The new build uses `opt-level = "s"` and the Windows [segment heap](https://learn.microsoft.com/en-us/windows/win32/sbscs/application-manifests#heaptype). The [previous Rust comparison](https://github.com/bommerts/Media-Center-Updater/blob/3886a0bbfe204f94324eccecb77ed015ea4075d7/README.md#comparison-on-windows-x64) includes the earlier C results. [Assembly](https://github.com/bommerts/Media-Center-Updater/tree/bce8fafc7bb9445c47d135ff19038cf432fa7035) uses Microsoft ml64. Results are medians across all six launch orders. Small differences can reflect normal timing variation.

| Desktop task | Rounds | Previous Rust | New Rust | Assembly |
| --- | ---: | ---: | ---: | ---: |
| Open the app (ms) | 60 | 81.00 | 78.70 | 88.71 |
| Open with 9,000 entries (ms) | 42 | 88.81 | 86.96 | 95.81 |
| Open with two schedules (ms) | 36 | 82.16 | 80.78 | 88.47 |
| Open Settings (ms) | 60 | 8.97 | 8.99 | 9.60 |
| Open Settings with history (ms) | 42 | 8.03 | 8.21 | 8.57 |
| First Radarr check (ms) | 30 | 19.02 | 17.63 | 20.56 |
| Repeat Radarr check (ms) | 30 | 4.58 | 3.45 | 5.00 |
| Radarr and Sonarr (ms) | 30 | 8.02 | 6.77 | 7.99 |
| Both apps with delay (ms) | 30 | 107.50 | 106.56 | 107.85 |
| Exit (ms) | 60 | 16.07 | 15.82 | 16.58 |
| Exit with history (ms) | 42 | 18.08 | 17.69 | 18.64 |

Each build had 228 timed launches plus warm-ups, followed by six separate stress runs. The desktop tests used a private desktop and fresh development profiles with automatic checks and installations disabled. Startup tests disabled monitoring. Opening time ends when the Check button becomes available. The history test shows the latest 30 entries. The schedule test sets both schedules to daily. The first Settings and exit rows use empty-history runs.

Each check starts with a click and ends when the button is enabled and the window responds. Local servers supplied test data. The first Radarr check includes saving the key. Repeat times use the last 20 of 30 checks per launch. The two-app rows use the last eight of nine checks, or the last three of four with 50 ms added to each of two replies per app.

| Resource | Rounds | Previous Rust | New Rust | Assembly |
| --- | ---: | ---: | ---: | ---: |
| Release EXE (KiB) | 1 | 325.5 | 244.5 | 256.5 |
| Idle working set (MiB) | 60 | 31.55 | 31.44 | 31.79 |
| Idle private memory (MiB) | 60 | 5.37 | 5.21 | 5.38 |
| Private memory with history (MiB) | 42 | 5.27 | 5.25 | 5.32 |
| Private memory after Radarr (MiB) | 30 | 6.24 | 6.23 | 6.28 |
| Private memory after both apps (MiB) | 30 | 7.13 | 6.39 | 7.26 |
| Working set after delayed checks (MiB) | 30 | 35.42 | 35.00 | 35.81 |
| Private memory after delayed checks (MiB) | 30 | 6.97 | 6.36 | 7.36 |
| Peak working set (MiB) | 30 | 35.47 | 35.02 | 35.86 |
| Working set after 1,200 checks (MiB) | 6 | 38.53 | 36.21 | 40.11 |
| Private memory after 1,200 checks (MiB) | 6 | 10.36 | 7.51 | 11.95 |
| Startup CPU cycles (million) | 60 | 578.8 | 569.4 | 610.9 |
| Repeat Radarr CPU cycles (million) | 30 | 25.0 | 19.6 | 26.6 |
| Startup controls | 60 | 155 | 145 | 177 |
| Controls with history | 42 | 245 | 235 | 267 |

Idle memory was sampled 600 ms after the window was ready, or 200 ms with history. The working set includes shared pages. Private memory counts the memory Windows commits for the process alone. The Radarr and two-app rows use immediate replies. The peak working set comes from the delayed checks. Each stress run made 1,200 consecutive checks with two daily schedules configured, alternating success and simulated HTTP 401 and 502 errors. Private memory grew during the stress test in all three builds. At the end, the new Rust build used 27.5% less private memory than previous Rust and 37.1% less than assembly.

| Operation | Rounds | Previous Rust | New Rust | Assembly |
| --- | ---: | ---: | ---: | ---: |
| Process Radarr replies (ns) | 96 | 526.0 | 519.9 | 809.4 |
| Parse release details (ns) | 96 | 562.7 | 451.0 | 687.1 |
| Read 64 Plex sessions (µs) | 96 | 4.54 | 4.29 | 6.01 |
| Read XML settings (ns) | 96 | 299.7 | 289.4 | 395.0 |
| Compare versions (ns) | 96 | 12.27 | 11.46 | 13.98 |
| Load settings (µs) | 96 | 24.05 | 23.85 | 24.95 |
| Read recent activity (µs) | 96 | 28.55 | 26.29 | 31.85 |
| Check startup task (ms) | 96 | 3.106 | 3.154 | 3.183 |
| Read launch options (ms) | 96 | 24.456 | 24.630 | 24.582 |

All three release cores used the same compiled C benchmark driver. Each test program used its app’s Windows settings without elevation. The seven offline tests ran on the same logical processor. The two Windows lookups took 0.05 ms and 0.17 ms longer than in previous Rust. Each sample queried a missing test task and the benchmark process itself in a fresh process. In a separate simulation without the UI, two applications with 50 ms replies took 203.1 ms in sequence and 101.9 ms in parallel in the new Rust build (median of 6 runs).

In a separate compatibility test, all three builds took turns opening one temporary profile. Across nine launches they reused the encrypted test keys and preserved both schedules and all 180 activity records. The previous and new Rust windows matched pixel for pixel in 40 views across both themes, scrolling, resizing, schedules and history. The history reader also matched the previous version in 2,000 comparisons with varying row limits, damaged lines, duplicate keys and mixed offsets.

## License

Released under the [MIT License](LICENSE).

## Sources

- [Microsoft Windows interface guidance](https://learn.microsoft.com/en-us/windows/apps/get-started/)
- [Plex official release feed](https://plex.tv/api/downloads/5.json)
- [SABnzbd Windows installer source](https://github.com/sabnzbd/sabnzbd/blob/5.1.3/builder/win/NSIS_Installer.nsi)
- [Pulsarr Windows installer source](https://github.com/jamcalli/Pulsarr/blob/v0.19.2/scripts/installers/windows/pulsarr.iss)
- [Sonarr built-in updater](https://github.com/Sonarr/Sonarr/blob/develop/src/NzbDrone.Core/Update/InstallUpdateService.cs)
- [Inno Setup command-line switches](https://jrsoftware.org/ishelp/topic_setupcmdline.htm)
