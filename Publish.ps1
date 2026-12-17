# Builds Media Center Updater.
#   .\Publish.ps1              assemble and test the app, then update the App folder
#   .\Publish.ps1 -SkipTests   build only the assembly app, without the C harness
#   .\Publish.ps1 -Installer   also build the setup program (needs Inno Setup 6)
#   .\Publish.ps1 -Dev         build a development copy that runs without administrator rights (see README.md)
param([switch]$SkipTests, [switch]$Installer, [switch]$Dev)
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    # Only the test and benchmark programs need the C compiler.
    if ($env:VSCMD_ARG_TGT_ARCH -ne 'x64' -or -not (Get-Command ml64.exe -ErrorAction SilentlyContinue)) {
        $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
        $vs = if (Test-Path $vswhere) { & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath }
        if (-not $vs) { throw 'Install Visual Studio or its Build Tools with the x64 assembler and Windows SDK.' }
        $vcvars = Join-Path $vs 'VC\Auxiliary\Build\vcvars64.bat'
        cmd.exe /c "`"$vcvars`" >nul 2>&1 && set" | ForEach-Object {
            if ($_ -match '^([^=]+)=(.*)$') { Set-Item -Path "env:$($Matches[1])" -Value $Matches[2] }
        }
    }
    if (-not (Get-Command ml64.exe -ErrorAction SilentlyContinue)) { throw 'The Microsoft x64 assembler could not be loaded.' }
    if (-not $SkipTests -and -not (Get-Command cl.exe -ErrorAction SilentlyContinue)) { throw 'Verification needs the Microsoft x64 C compiler.' }
    if (-not (Get-Command cmake.exe -ErrorAction SilentlyContinue)) { throw 'CMake was not found. Install it from https://cmake.org/download/ or with the Visual Studio installer.' }

    $buildDir = if ($Dev) { 'build\dev' } else { 'build\release' }
    $cache = Join-Path $buildDir 'CMakeCache.txt'
    # Use the generator already configured here, even if Ninja was installed later.
    $configure = @()
    if (-not (Test-Path -LiteralPath $cache)) {
        $generator = if (Get-Command ninja.exe -ErrorAction SilentlyContinue) { 'Ninja' } else { 'NMake Makefiles' }
        $configure = @('-G', $generator)
    }
    $testing = if ($SkipTests) { 'OFF' } else { 'ON' }
    $devOption = if ($Dev) { 'ON' } else { 'OFF' }
    cmake.exe -S . -B $buildDir @configure -DCMAKE_BUILD_TYPE=Release "-DMCU_DEV=$devOption" "-DBUILD_TESTING=$testing" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'CMake could not prepare the build.' }
    cmake.exe --build $buildDir
    if ($LASTEXITCODE -ne 0) { throw 'Build failed.' }

    if (-not $SkipTests) {
        & (Join-Path $buildDir 'tests.exe')
        if ($LASTEXITCODE -ne 0) { throw 'Verification failed.' }
    }
    if ($Dev) {
        Write-Host ('Run: ' + (Join-Path $PSScriptRoot "$buildDir\MediaCenterUpdater.exe"))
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
        if ((Get-Content 'src\version.h' -Raw) -notmatch '#define APP_VERSION "([^"]+)"') { throw 'The version was not found in src\version.h.' }
        $version = $Matches[1]
        & $iscc "/DMyAppVersion=$version" 'Installer\MediaCenterUpdater.iss'
        if ($LASTEXITCODE -ne 0) { throw 'Installer build failed.' }
        Write-Host ('Installer: ' + (Join-Path $PSScriptRoot "Installer\Output\MediaCenterUpdater-$version-Setup.exe"))
    }
}
finally { Pop-Location }
