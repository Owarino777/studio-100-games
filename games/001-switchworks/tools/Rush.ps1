param(
    [ValidateSet('Run', 'Test', 'Capture', 'ExportAndroid')][string]$Action = 'Run',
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
