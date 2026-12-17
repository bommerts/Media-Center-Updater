use std::{env, fs, path::PathBuf, process::Command};

fn main() {
    let target = env::var("TARGET").unwrap();
    assert_eq!(target, "x86_64-pc-windows-msvc", "Use the x64 Windows MSVC toolchain.");
    for file in ["src/app.rc", "src/app.manifest", "src/app.dev.manifest", "Assets/AppIcon.ico"] {
        println!("cargo:rerun-if-changed={file}");
    }
    let dev = env::var_os("CARGO_FEATURE_DEV").is_some();
    let out = PathBuf::from(env::var_os("OUT_DIR").unwrap());
    let version = env!("CARGO_PKG_VERSION");
    let [major, minor, patch] =
        [env!("CARGO_PKG_VERSION_MAJOR"), env!("CARGO_PKG_VERSION_MINOR"), env!("CARGO_PKG_VERSION_PATCH")];
    fs::write(out.join("version.h"), format!(
        "#define APP_VERSION_MAJOR {major}\n#define APP_VERSION_MINOR {minor}\n#define APP_VERSION_PATCH {patch}\n#define APP_VERSION \"{version}\"\n"
    )).unwrap();

    let mut strings = String::new();
    for (name, text) in [
        ("VERSION_TEXT", version.to_owned()),
        ("WINDOW_TITLE", format!("Media Center Updater {version}")),
        ("VERSION_LABEL", format!("Version {version}")),
        ("CURRENT_VERSION", format!("You have version {version}.")),
    ] {
        strings.push_str(&format!("pub(crate) const {name}: *const u16 = windows_sys::w!({text:?});\n"));
    }
    fs::write(out.join("version.rs"), strings).unwrap();

    let resource = out.join("app.res");
    let mut rc = Command::new("rc.exe");
    rc.args(["/nologo", "/i", "src", "/i"]).arg(&out);
    if dev {
        rc.arg("/dMCU_DEV");
    }
    let result = rc
        .arg("/fo")
        .arg(&resource)
        .arg("src/app.rc")
        .status()
        .expect("rc.exe is missing. Run in an x64 Visual Studio developer shell.");
    assert!(result.success(), "Compiling Windows resources failed");
    println!("cargo:rustc-link-arg-bin=MediaCenterUpdater={}", resource.display());
    for arg in [
        "/MANIFEST:NO",
        "/ENTRY:updater_start",
        "/OPT:REF",
        "/OPT:ICF",
        // LLVM emits calls to Windows memory and string primitives even without std.
        "libvcruntime.lib",
        "libucrt.lib",
        "libcmt.lib",
    ] {
        println!("cargo:rustc-link-arg-bin=MediaCenterUpdater={arg}");
    }
}
