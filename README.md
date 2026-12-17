<p align="center"><img src="Assets/Logo.svg" alt="" width="96"></p>

<h1 align="center">Media Center Updater</h1>

<p align="center"><strong>Current version: 0.4.7</strong> · <a href="https://github.com/bommerts/Media-Center-Updater/releases/latest">Download the installer</a></p>

A Windows app that keeps the software on a home media server up to date. It checks for and installs updates for **Plex Media Server**, **SABnzbd**, **Radarr**, **Sonarr**, and **Pulsarr**, either when you click a button or on a schedule.

![Media Center Updater showing Plex Media Server, SABnzbd, Radarr, Sonarr, and Pulsarr with Monitor and Automatic install switches](docs/screenshot.png)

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

The `performance-c` branch contains the optimized C11 version for Windows x64. The `main` branch contains the assembly version. Both run from a single `MediaCenterUpdater.exe`, with no separate runtime to install.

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

Install [CMake](https://cmake.org/download/) 3.21 or later and the x64 Microsoft C compiler and Windows SDK. Visual Studio 2022 or later and the [Build Tools for Visual Studio](https://visualstudio.microsoft.com/downloads/) include both under **Desktop development with C++**.

To build, test and replace the local EXE with this branch's C build, run the following from the repository in PowerShell.

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\Publish.ps1
```

The script replaces `App\MediaCenterUpdater.exe` after the tests pass and leaves other files in that folder alone. With [Inno Setup 6](https://jrsoftware.org/isinfo.php) installed, `-Installer` also creates a setup program in `Installer\Output`. The version comes from `src\version.h`.

### Development copy

The normal build asks for administrator rights and shares settings with an installed copy. The development build runs separately without elevation.

```powershell
powershell -ExecutionPolicy Bypass -File .\Publish.ps1 -Dev
```

The development copy in `build\dev` can run alongside an installed copy. It checks for updates only, even on a schedule or when run as administrator. It cannot install updates or change the Windows startup task. Its settings and logs go in `%LOCALAPPDATA%\MediaCenterUpdater.Dev` by default. Set `MCU_DEV_DATA` to use another folder.

### Tests

The C tests exercise the same update logic as the app. They cover concurrent checks, ordered results, sequential installs, schedules, encrypted preferences, recovery, log rotation, Unicode, malformed data and interrupted downloads. A temporary copy of the test program stands in for the installer. Local HTTP fixtures listen only on loopback. The default tests never install updates or contact live media apps.

The following optional inspections access real services. `tests.exe --inspect-local` checks each app for updates, `--inspect-usage` asks whether each app is busy, `--inspect-pulsarr-key` looks for Pulsarr's API key (it never prints the key), and `--inspect-self-update 0.1.0` finds, downloads and verifies this app's latest release as if version 0.1.0 were installed, without running it.

### Offline benchmarks

To run the tests and benchmarks without replacing the local EXE, use an x64 Developer PowerShell window from the repository. This uses a separate build folder.

```powershell
cmake.exe -S . -B build\comparison -G "NMake Makefiles" -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=ON
cmake.exe --build build\comparison --target tests benchmark
ctest.exe --test-dir build\comparison --output-on-failure
.\build\comparison\benchmark.exe
.\build\comparison\benchmark.exe --checks
```

`Tests\benchmark.c` reports nanoseconds per operation as CSV. It checks each result and times only the work after warm-up. Cases cover a simulated Radarr check, a release manifest, 64 Plex sessions, XML, two version strings, five app settings and the last 30 of 9,000 activity entries. It uses temporary files and makes no network requests.

Run `.\build\comparison\benchmark.exe --checks` to compare sequential and parallel checks in the same build. It simulates two responses each from Radarr and Sonarr, with a 50 ms wait per response. It verifies all four requests and both results, then reports the average of eight runs per mode. This measures the update logic and activity logging. It excludes window drawing, real network delays and installation.

For a three-way comparison, use original C commit `06e661d8`, this branch and assembly commit `bce8faf`. Build each in its own folder. Link the assembly branch's benchmark object with each C `core.lib` and its Windows libraries. Run the default workload with all three. The original C revision predates the parallel option, so use `--checks` only on the two optimized builds. Rotate the order and compare the median for each task.

### Comparison on Windows x64

Optimized C cut startup time by 44% and repeat Radarr check time by 78% compared with the original C. Median startup times were about 1 ms apart for optimized C and assembly. Their median times for local checks differed by less than half a millisecond. The assembly EXE was 155 KiB smaller.

Measurements were taken December 17, 2026 on Windows 11 x64 (build 26300) with an AMD Ryzen 9 9950X3D. All three builds used version 0.4.7 and the same x64 Microsoft 14.52 toolchain (C with `/O2`, assembly with `ml64`). Lower times are faster. Each test used a warm-up round, then rotated through all six run orders. A small difference between two medians can fall within normal variation.

| Task | Rounds | Original C | Optimized C | Assembly |
| --- | ---: | ---: | ---: | ---: |
| Open the app (ms) | 36 | 234.8 | 132.5 | 131.5 |
| Open with history (ms) | 36 | 267.9 | 162.7 | 163.4 |
| Open with daily schedules (ms) | 24 | 225.5 | 134.1 | 133.2 |
| Open Settings (ms) | 36 | 15.83 | 11.99 | 12.34 |
| First Radarr check (ms) | 30 | 23.13 | 17.37 | 17.81 |
| Repeat Radarr check (ms) | 24 | 31.37 | 6.89 | 6.66 |
| Check two local apps (ms) | 24 | 25.22 | 10.17 | 10.35 |
| Check two delayed apps (ms) | 24 | 225.0 | 110.8 | 110.7 |
| Exit the app (ms) | 36 | 18.60 | 17.81 | 17.49 |
| Process two Radarr replies (ns) | 36 | 2634.8 | 689.8 | 833.3 |
| Parse release details (ns) | 36 | 1164.0 | 716.9 | 761.1 |
| 64 Plex sessions (µs) | 36 | 16.11 | 6.28 | 6.15 |
| XML settings (ns) | 36 | 900.3 | 362.3 | 406.2 |
| Version comparison (ns) | 36 | 45.4 | 13.0 | 15.1 |
| Load settings (µs) | 36 | 27.51 | 26.25 | 25.95 |
| Load recent activity (µs) | 36 | 80.83 | 33.03 | 33.10 |
| Read startup setting (ms) | 30 | 34.79 | 4.68 | 4.00 |
| Launch options fallback (ms) | 96 | 303.76 | 39.80 | 38.72 |

A separate test driver ran the optimized development builds on a private desktop with temporary settings. Startup ended when **Check for updates** became available. The app tests included 198 measured launches per build. The history test used 9,000 entries. The daily test used both sets of time controls. Settings and exit used the empty-history runs.

App checks went to local Radarr and Sonarr test servers. Timings ran from the click until the button was available again and the window responded. Repeat Radarr checks used the last 20 of 30 per launch. Two-app checks used the last eight of nine with no added delay, or the last three of four with 50 ms per reply. Each app made two requests. The table uses one median per launch for those repeated checks.

Core tests used the release builds and a single compiled benchmark harness pinned to the same logical processor. The separate Windows tests looked up a missing test task and read the test process's own launch options through the fallback. The fallback results varied, so its 96 samples include an initial 24 rounds and a further 72, with a warm-up for each set. Neither Windows test is included in the development startup figures. No real updates ran.

| Resource | Original C | Optimized C | Assembly |
| --- | ---: | ---: | ---: |
| Release EXE (KiB) | 404.5 | 411.5 | 256.5 |
| Startup working set (MiB) | 31.92 | 31.85 | 31.71 |
| Working set after two-app checks (MiB) | 34.96 | 35.83 | 35.64 |
| Startup CPU cycles (millions) | 1119 | 782 | 774 |
| Window controls at startup | 267 | 177 | 177 |

Windows process measurements used the development builds. Startup samples were taken 600 ms after the Check button became available with an empty history. Memory after checks was measured in separate runs with the two delayed servers. Working sets include shared memory. With a full history, all three builds created 267 controls.

## License

Released under the [MIT License](LICENSE).

## Sources

- [Microsoft Windows interface guidance](https://learn.microsoft.com/en-us/windows/apps/get-started/)
- [Plex official release feed](https://plex.tv/api/downloads/5.json)
- [SABnzbd Windows installer source](https://github.com/sabnzbd/sabnzbd/blob/5.1.3/builder/win/NSIS_Installer.nsi)
- [Pulsarr Windows installer source](https://github.com/jamcalli/Pulsarr/blob/v0.19.2/scripts/installers/windows/pulsarr.iss)
- [Sonarr built-in updater](https://github.com/Sonarr/Sonarr/blob/develop/src/NzbDrone.Core/Update/InstallUpdateService.cs)
- [Inno Setup command-line switches](https://jrsoftware.org/ishelp/topic_setupcmdline.htm)
