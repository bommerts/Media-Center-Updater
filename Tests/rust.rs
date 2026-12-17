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
