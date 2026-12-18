//! Tests specific to the Rust implementation. The external compatibility
//! suite exercises the same application behavior as the C edition.
use crate::*;

fn wide(s: &str) -> Vec<u16> {
    s.encode_utf16().chain([0]).collect()
}

#[test]
fn normalize_provider_addresses() {
    for (input, expected) in [
        ("HTTP://Example.org:080/Sonarr///", "http://example.org/Sonarr/"),
        ("https://[::1]:8443", "https://[::1]:8443/"),
        ("HTTPS://Host:443/媒体", "https://host/媒体/"),
        ("http://127.0.0.1:7878/", "http://127.0.0.1:7878/"),
    ] {
        let mut address = [0xffff; URLN];
        let used = api_base(terminated(&wide(input)), &mut address).unwrap();
        assert_eq!(&address[..=used], wide(expected));
    }
}

#[test]
fn reject_invalid_provider_addresses() {
    for input in [
        "http://",
        "ftp://host",
        "http://a@host",
        "http://a@b@host",
        "http://:123",
        "http://host?",
        "http://host/#",
        "http://host:0/",
        "https://host:65536",
        "http://[::1",
        "http://[::1]x",
        "http://host/a b",
        "http://host\\path",
        "https://host\r\n",
    ] {
        assert!(api_base(terminated(&wide(input)), &mut [0; URLN]).is_none(), "{input}");
    }
    let long = format!("https://example.com/{}", "x".repeat(URLN));
    assert!(api_base(terminated(&wide(&long)), &mut [0; URLN]).is_none());
}

#[test]
fn installer_paths_stay_within_the_release_directory() {
    let allowed = |url: &str| unsafe { self_update_is_allowed_download(wide(url).as_ptr()) };
    let base = "https://github.com/bommerts/Media-Center-Updater/releases/download/";
    let file = "v1/MediaCenterUpdater-1-Setup.exe";
    let url = format!("{base}{file}");
    assert!(allowed(&url));
    assert!(allowed(&url.to_uppercase()));
    assert!(allowed(&format!("{url}?download=1#asset")));
    for bad in [
        url.replace("https:", "http:"),
        url.replace("github.com", "github.com.invalid"),
        url.replace("github.com", "user@github.com"),
        url.replace("download/", "downloads/"),
        url.replace("/v1/", "/../v1/"),
        url.replace("/v1/", "/%2e%2e/v1/"),
        format!("{url}.txt"),
        format!("{base}readme?file={file}"),
        format!("{base}{}-Setup.exe", "x".repeat(URLN)),
    ] {
        assert!(!allowed(&bad), "{bad}");
    }
}

#[test]
fn json_keywords_require_the_entire_word() {
    let mut lines = JsonLines::new();
    for (word, kind) in [("true", JSON_TRUE), ("false", JSON_FALSE), ("null", JSON_NULL)] {
        for n in 0..word.len() {
            assert!(lines.read(&word.as_bytes()[..n]).is_none());
        }
        assert!(lines.read(format!("{word}x").as_bytes()).is_none());
        assert_eq!(lines.read(word.as_bytes()).unwrap().kind, kind);
        assert!(lines.read(format!("[ {word}, {word} ]").as_bytes()).is_some());
    }
}

#[test]
fn xml_values_outlive_the_input_in_all_encodings() {
    let source =
        r#"<config xmlns="local">before<x:key id="a">München 🎵</x:key><empty/><note>A&amp;B</note>after</config>"#;
    let mut wide_source = wide(source);
    let mut utf8 = source.as_bytes().to_vec();
    let mut little: Vec<u8> =
        [0xfeff].into_iter().chain(source.encode_utf16()).flat_map(u16::to_le_bytes).collect();
    let mut big: Vec<u8> = [0xfeff].into_iter().chain(source.encode_utf16()).flat_map(u16::to_be_bytes).collect();
    unsafe {
        let wide_doc = xml_parse_text(wide_source.as_ptr());
        assert_eq!(wide_source, wide(source));
        wide_source.fill(0);
        let docs = [
            wide_doc,
            xml_parse(utf8.as_ptr(), utf8.len()),
            xml_parse(little.as_ptr(), little.len()),
            xml_parse(big.as_ptr(), big.len()),
        ];
        utf8.fill(0);
        little.fill(0);
        big.fill(0);
        for doc in docs {
            let root = doc.as_ref().unwrap().root;
            assert_eq!(wide_cmp((*root).xmlns, w!("local")), 0);
            assert_eq!(wide_cmp((*root).text, w!("beforeMünchen 🎵A&Bafter")), 0);
            for (name, content) in [("key", "München 🎵"), ("empty", ""), ("note", "A&B")] {
                let child = xml_child(root, wide(name).as_ptr()).as_ref().unwrap();
                assert_eq!(wide_cmp(child.text, wide(content).as_ptr()), 0);
            }
            xml_free(doc);
        }
    }
}

#[test]
fn static_messages_fit_the_destination() {
    for value in ["", "Checking", "Abc 🎵 München", "A long message across two vector boundaries."] {
        let expected = wide(value);
        for cap in 0..64 {
            let mut buf = [0xcccc; 65];
            unsafe { write_message(buf.as_mut_ptr(), cap, value) };
            if cap != 0 {
                let n = (cap - 1).min(expected.len() - 1);
                assert_eq!(&buf[..n], &expected[..n]);
                assert_eq!(buf[n], 0);
            }
            assert_eq!(buf[cap], 0xcccc);
        }
    }
}

#[test]
fn erase_only_the_requested_range() {
    for offset in 0..32 {
        for length in 0..80 {
            let mut buf = [0x5a_u8; 128];
            unsafe { erase(buf.as_mut_ptr().add(offset), length) }
            assert!(buf[..offset].iter().all(|&x| x == 0x5a));
            assert!(buf[offset..offset + length].iter().all(|&x| x == 0));
            assert!(buf[offset + length..].iter().all(|&x| x == 0x5a));
        }
    }
}

#[test]
fn json_reader_recovers_after_bad_or_large_lines() {
    let mut reader = JsonLines::new();
    let large = format!("[{}]", "null,".repeat(3500) + "true");
    for _ in 0..10 {
        assert_eq!(reader.read(large.as_bytes()).unwrap().count, 3501);
        assert!(reader.read(&large.as_bytes()[..large.len() - 1]).is_none());
        assert!(reader.read(b"{\"key\":\"unfinished\\").is_none());
        let root = reader.read(br#"{"a": "discard", "a":"\uD83C\uDFB6","ok":true}"#).unwrap();
        unsafe {
            assert_eq!(wide_cmp(json_string(root, w!("a")), w!("🎶")), 0);
            assert!(json_is_true(root, w!("ok")));
        }
    }
}

#[test]
fn strings_around_vector_boundaries() {
    let mut reader = JsonLines::new();
    for length in 0..96 {
        let text = "x".repeat(length);
        let complete = format!("\"{text}\"");
        assert!(reader.read(complete.as_bytes()).is_some());
        for ending in ["", "\\", "\\uD800", "\\uDC00\"", "\n\"", "\\u0000\""] {
            let invalid = format!("\"{text}{ending}");
            assert!(reader.read(invalid.as_bytes()).is_none());
        }
        let escaped = format!("\"{text}\\r\\n\\t\\u00E9\\\\\\\"\"");
        let expected = wide(&format!("{text}\r\n\té\\\""));
        assert_eq!(unsafe { wide_cmp(reader.read(escaped.as_bytes()).unwrap().text, expected.as_ptr()) }, 0);
    }
}

#[test]
fn versions_keep_numeric_order_and_optional_zeroes() {
    let parse = |text: &str| {
        let mut result = Version { part: [-1; 4] };
        unsafe { version_parse(wide(text).as_ptr(), &raw mut result) }.then_some(result.part)
    };
    for value in [0, 1, 9, 10, 99, 100, 1234, i32::MAX] {
        assert_eq!(parse(&format!("v7.{value}-build.0")), Some([7, value, 0, 0]));
        assert_eq!(parse(&format!(" 7.4.0.{value}+rev-23 ")), Some([7, 4, 0, value]));
    }
    for invalid in ["7", ".7", "1.2.", "1.2.3.4.5", "1.2+.", "1.2.2147483648", "1.2-🚫", "1.2beta"] {
        assert!(parse(invalid).is_none());
    }
}

#[test]
fn preserve_fractional_seconds_and_offsets() {
    let parse = |s: &str| {
        let mut out: DateTimeOffset = unsafe { zeroed() };
        unsafe { dto_parse(wide(s).as_ptr(), &raw mut out) }.then_some(out.ticks)
    };
    let base = parse("2024-02-29T12:34:00Z").unwrap();
    assert_eq!(parse("2024-02-29T12:34Z"), Some(base));
    assert_eq!(parse("2024-02-29T04:34:00.12345678-08:00"), Some(base + 1_234_567));
    assert_eq!(parse("2024-02-29T18:04:00.5+05:30"), Some(base + 5_000_000));
    for invalid in ["2024-02-30T10:00Z", "2025-01-01T01:01-14:01", "2025-01-01T01:01:01.Z", "2025-01-01T01:01Zx"] {
        assert!(parse(invalid).is_none());
    }
}

#[test]
fn schedules_keep_their_minutes_and_use_whole_units() {
    for minutes in [i32::MIN, 15, 45, 60, 90, 1440, 1500, i32::MAX] {
        for unit in [-1, INTERVAL_MINUTES, INTERVAL_HOURS, INTERVAL_DAYS, 99] {
            let mut timing = ScheduleTiming {
                mode: -1,
                interval_minutes: minutes,
                interval_unit: unit,
                daily_hour: 32,
                daily_minute: -1,
                daily_days: 128,
            };
            timing.normalize();
            let displayed = timing.interval_minutes / interval_unit_minutes(timing.interval_unit);
            assert_eq!(timing.mode, SCHEDULE_INTERVAL);
            assert_eq!(timing.interval_minutes, minutes.clamp(INTERVAL_MIN_MINUTES, INTERVAL_MAX_MINUTES));
            assert_eq!(interval_from_unit(displayed, timing.interval_unit), timing.interval_minutes);
            assert_eq!((timing.daily_hour, timing.daily_minute, timing.daily_days), (23, 0, ALL_DAYS));
        }
    }
}

#[test]
fn bounded_wide_formatting() {
    for capacity in 0..48 {
        let mut buf = [0xaaaa; 48];
        let expected = wide("-2147483648 = 0x0000ABCD");
        unsafe {
            wide_format(buf.as_mut_ptr(), capacity, &[Number(i32::MIN), Text(w!(" = 0x")), Hex(0xabcd, 8)]);
        }
        if capacity > 0 {
            let size = (expected.len() - 1).min(capacity - 1);
            assert_eq!(&buf[..size], &expected[..size]);
            assert_eq!(buf[size], 0);
        }
        assert_eq!(buf[capacity], 0xaaaa);
    }
}

#[test]
fn process_query_reads_own_command_line() {
    unsafe {
        let mut line = null_mut();
        assert!(proc_command_line(GetCurrentProcessId(), &raw mut line));
        assert_eq!(wide_cmp(line, GetCommandLineW()), 0);
        release(line);
    }
}

#[test]
#[ignore = "Requires the Windows Management Instrumentation service"]
fn wmi_reads_only_this_test_process() {
    unsafe {
        let mut line = null_mut();
        assert!(proc_wmi_command_line(GetCurrentProcessId(), &raw mut line));
        assert_eq!(wide_cmp(line, GetCommandLineW()), 0);
        release(line);
    }
}

#[test]
#[ignore = "Requires the Windows Task Scheduler service"]
fn missing_task_is_off() {
    let name = wide(&format!("MediaCenterUpdater.AbsentTestTask.{}", std::process::id()));
    assert_eq!(unsafe { task_enabled(name.as_ptr()) }, STARTUP_OFF);
}

#[test]
fn activity_storage_follows_the_available_rows() {
    use std::{fs, os::windows::ffi::OsStrExt, path::PathBuf};

    struct History(PathBuf);
    impl Drop for History {
        fn drop(&mut self) {
            let _ = fs::remove_file(self.0.join("activity.jsonl"));
            let _ = fs::remove_dir(&self.0);
        }
    }
    let dir = std::env::temp_dir().join(format!("mcu-history-{}", std::process::id()));
    fs::create_dir(&dir).unwrap();
    let history = History(dir);
    let path = history.0.join("activity.jsonl");
    let name: Vec<_> = history.0.as_os_str().encode_wide().chain([0]).collect();
    let mut store: SettingsStore = unsafe { zeroed() };
    store.data_directory[..name.len()].copy_from_slice(&name);
    let mut entries: [ActivityEntry; 2] = unsafe { zeroed() };

    unsafe {
        let unexpected = |_| panic!("unexpected activity allocation");
        assert_eq!(read_recent_activity(&store, ACTIVITY_ROWS, unexpected), 0);
        fs::write(&path, "").unwrap();
        assert_eq!(read_recent_activity(&store, ACTIVITY_ROWS, unexpected), 0);
        fs::write(
            &path,
            concat!(
                "{\"Time\":\"2026-01-11T15:00:00Z\",\"Application\":\"new\"}\n",
                "{\"Time\":\"2026-01-11T14:00:00Z\",\"Application\":\"old\"}\n",
            ),
        )
        .unwrap();
        assert_eq!(read_recent_activity(&store, 0, unexpected), 0);
        assert_eq!(read_recent_activity(&store, ACTIVITY_ROWS, |_| null_mut()), 0);
        for (limit, expected) in [(1, 1), (ACTIVITY_ROWS, 2)] {
            let count = read_recent_activity(&store, limit, |capacity| {
                assert_eq!(capacity, expected);
                entries.as_mut_ptr()
            });
            assert_eq!(count as usize, expected);
            assert_eq!(terminated(&entries[0].application), terminated(&wide("new")));
        }
        assert!(entries[0].time.ticks > entries[1].time.ticks);
    }
}

#[test]
fn history_shortcut_respects_offsets_ties_and_duplicate_keys() {
    let cutoff = date_time(terminated(&wide("2026-12-17T12:00:00Z"))).unwrap().ticks;
    let line = |stamp: &str, extra: &str| format!(r#"{{"Time":"{stamp}","Message":"A sample message"{extra}}}"#);
    let old = "2026-12-17T12:59:59.9999999+01:00";
    assert!(can_skip_activity(line(old, "").as_bytes(), cutoff));
    assert!(can_skip_activity(line("2026-12-17T07:00:00.0000000-05:00", "").as_bytes(), cutoff));
    assert!(!can_skip_activity(line("2026-12-17T07:00:00.0000001-05:00", "").as_bytes(), cutoff));
    assert!(!can_skip_activity(line("2026-12-17T07:00:00Z", "").as_bytes(), cutoff));
    assert!(!can_skip_activity(line("2026-02-30T01:00:00.0000000+00:00", "").as_bytes(), cutoff));
    for width in 0..65 {
        let extra = " ".repeat(width);
        for key in ["Time", r"T\u0069me", r"\u0054ime"] {
            let field = format!(r#",{extra}"{key}":"2027-01-01T00:00:00Z""#);
            let bytes = line(old, &field);
            assert!(!can_skip_activity(bytes.as_bytes(), cutoff));
        }
    }
}

struct PruneDir(std::path::PathBuf);

impl PruneDir {
    fn new(name: &str) -> Self {
        let path = std::env::temp_dir().join(format!("mcu-{name}-{}", std::process::id()));
        std::fs::create_dir(&path).unwrap();
        Self(path)
    }
}

impl Drop for PruneDir {
    fn drop(&mut self) {
        let _ = std::fs::remove_dir_all(&self.0);
    }
}

#[test]
fn incomplete_file_paths_are_never_used() {
    unsafe {
        let mut path = [1u16; 10];
        path_join(path.as_mut_ptr(), path.len(), w!(""), w!("file"));
        assert_eq!(path[0], 0);
        path_join(path.as_mut_ptr(), path.len(), w!("root"), w!("file"));
        assert_eq!(path, wide_array(w!("root\\file")));
        path_join(path.as_mut_ptr(), path.len(), path.as_ptr(), w!("x"));
        assert_eq!(path[0], 0);
        path_join(path.as_mut_ptr(), path.len(), path.as_ptr(), w!("file"));
        assert_eq!(path[0], 0);
        path_join(path.as_mut_ptr(), path.len(), w!("root"), w!("file2"));
        assert_eq!(path[0], 0);
    }
}

#[test]
fn installer_cannot_change_during_verification() {
    use std::{fs, os::windows::ffi::OsStrExt};
    let dir = PruneDir::new("installer-lock");
    let path = dir.0.join("installer.bin");
    let name: Vec<_> = path.as_os_str().encode_wide().chain([0]).collect();
    fs::write(&path, b"original").unwrap();
    assert!(!unsafe { dir_create(name.as_ptr()) });
    let guard = unsafe { InputFile::lock_installer(name.as_ptr()) }.unwrap();
    assert!(fs::write(&path, b"changed").is_err());
    assert!(fs::remove_file(&path).is_err());
    assert_eq!(fs::read(&path).unwrap(), b"original");
    drop(guard);
    fs::remove_file(path).unwrap();
}

#[test]
fn process_snapshot_includes_this_test() {
    let exe = std::env::current_exe().unwrap();
    let name = wide(exe.file_stem().unwrap().to_str().unwrap());
    let mut ids = [0; 64];
    unsafe {
        assert!(proc_find(name.as_ptr(), ids.as_mut_ptr(), ids.len() as i32) > 0);
        assert!(ids.contains(&GetCurrentProcessId()));
    }
}

#[test]
fn pruning_skips_paths_that_would_truncate_a_filename() {
    use std::{fs, os::windows::ffi::OsStrExt, time::Duration};
    let dir = PruneDir::new("long-path");
    let mut nested = fs::canonicalize(&dir.0).unwrap();
    while nested.as_os_str().encode_wide().count() < PATHN - 180 {
        nested.push("x".repeat(90));
    }
    fs::create_dir_all(&nested).unwrap();
    let folder: Vec<_> = nested.as_os_str().encode_wide().chain([0]).collect();
    // A truncated installer path would point at the unrelated file.
    let prefix = "y".repeat(PATHN - folder.len() - 1);
    let unrelated = nested.join(&prefix);
    let installer = nested.join(format!("{prefix}.exe"));
    let short = nested.join("old.exe");
    fs::write(&unrelated, "keep").unwrap();
    let old = std::time::SystemTime::now() - Duration::from_secs(25 * 3600);
    for path in [&installer, &short] {
        fs::File::create(path).unwrap().set_modified(old).unwrap();
    }
    assert_eq!(unsafe { files_prune(folder.as_ptr(), w!("*.exe"), 0, 24) }, 1);
    assert!(unrelated.is_file() && installer.is_file() && !short.exists());
}

#[test]
fn pruning_keeps_the_newest_logs_across_directory_batches() {
    use std::{fs, os::windows::ffi::OsStrExt, time::Duration};
    let dir = PruneDir::new("prune");
    let name: Vec<_> = dir.0.as_os_str().encode_wide().chain([0]).collect();
    let now = std::time::SystemTime::now();
    for i in 0..73 {
        // Interleave old and new files in name order and creation order.
        let age = (i * 17) % 73 + 1;
        let file = fs::File::create(dir.0.join(format!("Plex-日志-{i:02}.log"))).unwrap();
        file.set_modified(now - Duration::from_secs(age * 60)).unwrap();
    }
    fs::create_dir(dir.0.join("Plex-folder.log")).unwrap();
    fs::write(dir.0.join("other.log"), "unrelated").unwrap();
    unsafe {
        assert_eq!(files_prune(name.as_ptr(), w!("Plex-*.log"), INSTALLER_LOGS_KEPT, 0), 70);
        assert_eq!(files_prune(name.as_ptr(), w!("Plex-*.log"), INSTALLER_LOGS_KEPT, 0), 0);
    }
    assert!(dir.0.join("Plex-folder.log").is_dir());
    assert!(dir.0.join("other.log").is_file());
    for i in 0..73 {
        assert_eq!(dir.0.join(format!("Plex-日志-{i:02}.log")).exists(), (i * 17) % 73 < 3);
    }
}

#[test]
fn bounded_reads_at_the_small_file_cutoff() {
    use std::io::{Seek, Write};
    use std::os::windows::{ffi::OsStrExt, fs::OpenOptionsExt};
    use windows_sys::Win32::Storage::FileSystem::FILE_FLAG_DELETE_ON_CLOSE;

    let path = std::env::temp_dir().join(format!("mcu-bounded-read-{}.tmp", std::process::id()));
    let name: Vec<_> = path.as_os_str().encode_wide().chain([0]).collect();
    let mut file = std::fs::OpenOptions::new()
        .write(true)
        .create_new(true)
        .custom_flags(FILE_FLAG_DELETE_ON_CLOSE)
        .open(&path)
        .unwrap();
    for n in [0, 1, 127, 4094, 4095, 4096, 4097, 65_537] {
        file.rewind().unwrap();
        file.set_len(0).unwrap();
        let bytes = vec![b'X'; n];
        file.write_all(&bytes).unwrap();
        for limit in [n.saturating_sub(1), n, n + 17] {
            let mut data = null_mut();
            let mut length = usize::MAX;
            unsafe {
                let status = file_read_all(name.as_ptr(), limit, &raw mut data, &raw mut length);
                if limit < n {
                    assert_eq!(status, FR_TOO_LARGE);
                    assert!(data.is_null());
                    assert_eq!(length, 0);
                } else {
                    assert_eq!(status, FR_OK);
                    assert_eq!(length, n);
                    assert_eq!(core::slice::from_raw_parts(data, n), bytes);
                    assert_eq!(data.add(n).read(), 0);
                    assert_eq!(data.add(n + 1).read(), 0);
                    release(data);
                }
            }
        }
    }
    drop(file);
    assert!(!path.exists());
}
