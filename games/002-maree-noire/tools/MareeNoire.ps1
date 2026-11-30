param(
    [ValidateSet('Run', 'Test', 'Capture')][string]$Action = 'Run',
    [ValidatePattern('^\d{2,4}x\d{2,4}$')][string]$Resolution = '1600x900'
)
# MAREE NOIRE: run the game, run both test suites, or capture real frames.
$ErrorActionPreference = 'Stop'
$gameRoot = Split-Path -Parent $PSScriptRoot
$studioDirectory = Split-Path -Parent (Split-Path -Parent $gameRoot)
. (Join-Path $studioDirectory 'tools\Studio.Common.ps1')
$paths = Get-StudioPaths
$logs = Join-Path $gameRoot 'artifacts\commands'
try {
    Assert-StudioGodot $paths
    $import = Invoke-StudioProcess -FilePath $paths.Godot -Arguments @('--headless', '--path', $gameRoot, '--import') -LogPath (Join-Path $logs 'import.log')
    if ($import.Output -match '(?m)SCRIPT ERROR:') { throw 'Import reported a script error.' }
    switch ($Action) {
        'Test' {
            foreach ($suite in @(@('core_runner.gd', 'CORE_TESTS'), @('scene_runner.gd', 'SCENE_TESTS'))) {
                $result = Invoke-StudioProcess -FilePath $paths.Godot -Arguments @('--headless', '--path', $gameRoot, '--audio-driver', 'Dummy', '--script', ('res://tests/' + $suite[0])) -LogPath (Join-Path $logs ($suite[0] + '.log'))
                if ($result.Output -match '(?m)SCRIPT ERROR:' -or $result.Output -notmatch ($suite[1] + ' passed=\d+ failed=0')) { throw "Tests failed: $($suite[0])" }
            }
            Write-Host 'All MAREE NOIRE tests passed.'
        }
        'Capture' {
            $output = Join-Path $gameRoot 'artifacts\captures'
            $result = Invoke-StudioProcess -FilePath $paths.Godot -Arguments @('--path', $gameRoot, '--resolution', $Resolution, '--script', 'res://tools/capture.gd', '--', $output) -LogPath (Join-Path $logs 'capture.log') -TimeoutSeconds 300
            if ($result.Output -notmatch 'MAREE_CAPTURE done') { throw 'Capture did not finish.' }
            Write-Host "Captures: $output"
        }
        default {
            $result = Invoke-StudioProcess -FilePath $paths.Godot -Arguments @('--path', $gameRoot, '--resolution', $Resolution) -LogPath (Join-Path $logs 'run.log') -TimeoutSeconds 86400
            if ($result.Output -match '(?m)SCRIPT ERROR:') { throw 'Runtime reported a script error.' }
        }
    }
    exit 0
}
catch {
    Write-Error $_ -ErrorAction Continue
    exit 1
}
