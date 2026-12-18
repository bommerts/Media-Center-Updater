# Builds Media Center Updater.
#   .\Publish.ps1              build and test the app, then replace the EXE in the App folder
#   .\Publish.ps1 -Installer   also build the setup program (needs Inno Setup 6)
#   .\Publish.ps1 -Dev         build a development copy that runs without administrator rights (see README.md)
#   .\Publish.ps1 -NoStage     build and test without replacing the EXE in App
param([switch]$SkipTests, [switch]$Installer, [switch]$Dev, [switch]$NoStage)
$ErrorActionPreference = 'Stop'
Push-Location -LiteralPath $PSScriptRoot
try {
    # Load the x64 linker, SDK resource compiler and compatibility test compiler.
    if ($env:VSCMD_ARG_TGT_ARCH -ne 'x64' -or -not (Get-Command cl.exe -ErrorAction SilentlyContinue)) {
        $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
        $vs = if (Test-Path $vswhere) { & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath }
        if (-not $vs) { throw 'The Microsoft C compiler was not found. Install Visual Studio or its Build Tools with "Desktop development with C++".' }
        $vcvars = Join-Path $vs 'VC\Auxiliary\Build\vcvars64.bat'
        cmd.exe /c "`"$vcvars`" >nul 2>&1 && set" | ForEach-Object {
            if ($_ -match '^([^=]+)=(.*)$') { Set-Item -Path "env:$($Matches[1])" -Value $Matches[2] }
        }
        if (-not (Get-Command cl.exe -ErrorAction SilentlyContinue)) { throw 'The Microsoft C compiler could not be loaded.' }
    }
    foreach ($command in 'cargo.exe', 'rc.exe', 'link.exe') {
        if (-not (Get-Command $command -ErrorAction SilentlyContinue)) {
            throw "Missing $command. Install Rust (stable x64 MSVC) and the Visual Studio Windows SDK."
        }
    }
    if ($Installer -and ($Dev -or $NoStage)) { throw '-Installer requires a normal build that updates App.' }

    # Each flavor has its own Cargo output so a dev build can never be staged as a normal app.
    $target = Join-Path $PSScriptRoot $(if ($Dev) { 'build\rust-dev' } else { 'build\rust' })
    $buildDir = Join-Path $target 'release'
    $common = @('--locked', '--release', '--target-dir', $target)
    $features = if ($Dev) { @('--features', 'dev') } else { @() }
    cargo.exe build @common --bin MediaCenterUpdater @features
    if ($LASTEXITCODE -ne 0) { throw 'Rust application build failed.' }

    if (-not $SkipTests) {
        cargo.exe test @common --lib @features
        if ($LASTEXITCODE -ne 0) { throw 'Rust tests failed.' }

        # Only the compatibility tests use the C ABI. The application contains no C project code.
        $testFeatures = if ($Dev) { 'dev,harness' } else { 'harness' }
        cargo.exe rustc @common --lib --crate-type staticlib --features $testFeatures
        if ($LASTEXITCODE -ne 0) { throw 'Could not build the Rust test library.' }
        $flags = @('/nologo', '/O2', '/MT', '/std:c11', '/utf-8', '/FC', '/W4', '/WX',
                   '/wd4100', '/wd4204', '/wd4221', '/DUNICODE', '/D_UNICODE')
        if ($Dev) { $flags += '/DMCU_DEV' }
        $libraries = @('updater.lib', 'ws2_32.lib', 'winhttp.lib', 'crypt32.lib', 'bcrypt.lib', 'wintrust.lib',
                       'kernel32.lib', 'shell32.lib', 'advapi32.lib', 'user32.lib', 'ole32.lib', 'oleaut32.lib',
                       'gdi32.lib', 'dwmapi.lib', 'comctl32.lib', 'gdiplus.lib', 'uxtheme.lib', 'ntdll.lib',
                       'userenv.lib')
        # Use the app's heap settings in both test programs without requesting elevation.
        $manifest = Join-Path $PSScriptRoot 'src\app.dev.manifest'
        Push-Location -LiteralPath $buildDir
        try {
            foreach ($name in 'tests', 'benchmark') {
                $source = Join-Path $PSScriptRoot "Tests\$name.c"
                cl.exe @flags $source @libraries /link /OPT:REF /OPT:ICF /INCREMENTAL:NO /MANIFEST:EMBED "/MANIFESTINPUT:$manifest"
                if ($LASTEXITCODE -ne 0) { throw "Could not link $name against the Rust library." }
            }
            & (Join-Path $buildDir 'tests.exe')
            if ($LASTEXITCODE -ne 0) { throw 'Compatibility tests failed.' }
        }
        finally { Pop-Location }
    }
    if ($Dev -or $NoStage) {
        Write-Host ('Build output is in ' + $buildDir)
        return
    }

    $appDir = Join-Path $PSScriptRoot 'App'
    New-Item -ItemType Directory -Path $appDir -Force | Out-Null
    $exe = Join-Path $appDir 'MediaCenterUpdater.exe'
    $staged = Join-Path $appDir ('MediaCenterUpdater.' + [guid]::NewGuid().ToString('N') + '.tmp')
    try {
        Copy-Item -LiteralPath (Join-Path $buildDir 'MediaCenterUpdater.exe') -Destination $staged
        # A PowerShell $null passed as a .NET string becomes an empty file path.
        if (Test-Path -LiteralPath $exe) { [System.IO.File]::Replace($staged, $exe, [System.Management.Automation.Language.NullString]::Value) }
        else { [System.IO.File]::Move($staged, $exe) }
    }
    finally {
        if (Test-Path -LiteralPath $staged) { Remove-Item -LiteralPath $staged }
    }
    Write-Host ('Run: ' + $exe)

    if ($Installer) {
        # Needs Inno Setup 6: https://jrsoftware.org/isinfo.php
        $iscc = @("${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe", "$env:ProgramFiles\Inno Setup 6\ISCC.exe") |
            Where-Object { Test-Path $_ } | Select-Object -First 1
        if (-not $iscc) { throw 'Inno Setup 6 was not found. Install it, or run without -Installer.' }
        $version = (Get-Item -LiteralPath $exe).VersionInfo.FileVersion
        if ($version -notmatch '^\d+\.\d+\.\d+$') { throw 'The application has no valid file version.' }
        & $iscc "/DMyAppVersion=$version" 'Installer\MediaCenterUpdater.iss'
        if ($LASTEXITCODE -ne 0) { throw 'Installer build failed.' }
        Write-Host ('Installer: ' + (Join-Path $PSScriptRoot "Installer\Output\MediaCenterUpdater-$version-Setup.exe"))
    }
}
finally { Pop-Location }
