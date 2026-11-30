param(
    [ValidateSet('Run', 'Test', 'Capture', 'ExportAndroid', 'ExportWeb')][string]$Action = 'Run',
    [ValidatePattern('^\d{2,4}x\d{2,4}$')][string]$Resolution = '450x975'
)
# SWITCHWORKS Rush: run, test, capture real frames or export a debug APK.
$ErrorActionPreference = 'Stop'
$gameRoot = Split-Path -Parent $PSScriptRoot
$studioDirectory = Split-Path -Parent (Split-Path -Parent $gameRoot)
. (Join-Path $studioDirectory 'tools\Studio.Common.ps1')
$paths = Get-StudioPaths
$logs = Join-Path $gameRoot 'artifacts\rush\commands'
try {
    Assert-StudioGodot $paths
    $import = Invoke-StudioProcess -FilePath $paths.Godot -Arguments @('--headless', '--path', $gameRoot, '--import') -LogPath (Join-Path $logs 'import.log')
    if ($import.Output -match '(?m)SCRIPT ERROR:') { throw 'Rush import reported a script error.' }
    switch ($Action) {
        'Test' {
            $result = Invoke-StudioProcess -FilePath $paths.Godot -Arguments @('--headless', '--path', $gameRoot, '--audio-driver', 'Dummy', '--script', 'res://tests/rush_runner.gd') -LogPath (Join-Path $logs 'rush_runner.log')
            if ($result.Output -notmatch 'RUSH_TESTS passed=\d+ failed=0') { throw 'Rush tests failed; see rush_runner.log.' }
        }
        'Capture' {
            $output = Join-Path $gameRoot 'artifacts\rush\captures'
            [void][System.IO.Directory]::CreateDirectory($output)
            # Keep Godot from importing the screenshots as project resources.
            [System.IO.File]::WriteAllText((Join-Path $output '.gdignore'), '', (New-Object System.Text.UTF8Encoding($false)))
            $result = Invoke-StudioProcess -FilePath $paths.Godot -Arguments @('--path', $gameRoot, '--resolution', $Resolution, '--script', 'res://tools/rush_capture.gd', '--', $output) -LogPath (Join-Path $logs 'capture.log') -TimeoutSeconds 300
            if ($result.Output -notmatch 'RUSH_CAPTURE done') { throw 'Capture did not finish.' }
            Write-Host "Captures: $output"
        }
        'ExportAndroid' {
            Set-StudioAndroidSettings $paths
            Set-StudioGradleSettings $paths
            $output = Join-Path $gameRoot 'build\android\switchworks-rush-debug.apk'
            [void][System.IO.Directory]::CreateDirectory((Split-Path -Parent $output))
            $result = Invoke-StudioProcess -FilePath $paths.Godot -Arguments @('--headless', '--path', $gameRoot, '--export-debug', 'Android Rush', $output) -LogPath (Join-Path $logs 'export.log') -TimeoutSeconds 600
            if ($result.Output -match '(?m)SCRIPT ERROR:' -or -not (Test-Path -LiteralPath $output)) { throw 'Rush APK export failed.' }
            Write-Host "Debug APK: $output"
        }
        'ExportWeb' {
            # Single-threaded Web build for Safari on iPhone (no COOP/COEP headers needed).
            $outputRoot = Join-Path $gameRoot 'build\web-rush'
            [void][System.IO.Directory]::CreateDirectory($outputRoot)
            [System.IO.File]::WriteAllText((Join-Path $outputRoot '.gdignore'), '', (New-Object System.Text.UTF8Encoding($false)))
            $html = Join-Path $outputRoot 'index.html'
            $result = Invoke-StudioProcess -FilePath $paths.Godot -Arguments @('--headless', '--path', $gameRoot, '--export-release', 'Web Rush', $html) -LogPath (Join-Path $logs 'export-web.log') -TimeoutSeconds 600
            if ($result.Output -match '(?m)SCRIPT ERROR:') { throw 'Rush Web export reported a script error.' }
            foreach ($name in @('index.html', 'index.js', 'index.wasm', 'index.pck')) {
                if (-not (Test-Path -LiteralPath (Join-Path $outputRoot $name) -PathType Leaf)) { throw "Missing Web output: $name" }
            }
            if ([System.IO.File]::ReadAllText($html) -notmatch 'GODOT_THREADS_ENABLED\s*=\s*false') { throw 'Web build is not single-threaded.' }
            Write-Host "Web build: $outputRoot"
        }
        default {
            $result = Invoke-StudioProcess -FilePath $paths.Godot -Arguments @('--path', $gameRoot, '--resolution', $Resolution) -LogPath (Join-Path $logs 'run.log') -TimeoutSeconds 86400
            if ($result.Output -match '(?m)SCRIPT ERROR:') { throw 'Rush runtime reported a script error.' }
        }
    }
    exit 0
}
catch {
    Write-Error $_ -ErrorAction Continue
    exit 1
}
