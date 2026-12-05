param(
    [ValidateSet('Run', 'Test', 'Capture', 'Export')][string]$Action = 'Run',
    [ValidatePattern('^\d{2,4}x\d{2,4}$')][string]$Resolution = '1600x900'
)
# MAREE NOIRE: run the game, run both test suites, capture real frames, or
# export the Windows and Linux builds and start the Windows one as a smoke test.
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
            # Autopilot: the real player walks the whole map (fixed frame rate: as fast as the CPU allows).
            $bot = Invoke-StudioProcess -FilePath $paths.Godot -Arguments @('--headless', '--fixed-fps', '60', '--path', $gameRoot, '--audio-driver', 'Dummy', '--script', 'res://tests/bot_tour.gd') -LogPath (Join-Path $logs 'bot_tour.log')
            if ($bot.Output -match '(?m)SCRIPT ERROR:' -or $bot.Output -notmatch 'BOT_TOUR passed=\d+ failed=0') { throw 'Autopilot tour failed (artifacts/commands/bot_tour.log).' }
            Write-Host 'All MAREE NOIRE tests passed.'
        }
        'Export' {
            # The build names its commit (BuildInfo: title menu, bug reports, telemetry).
            $commit = (& git -C $gameRoot rev-parse --short=12 HEAD).Trim()
            $dirty = if ((& git -C $gameRoot status --porcelain -- .).Length -gt 0) { '+local' } else { '' }
            $info = @{ commit = $commit + $dirty; date = (Get-Date -Format 'yyyy-MM-ddTHH:mm:ssK') } | ConvertTo-Json -Compress
            [System.IO.File]::WriteAllText((Join-Path $gameRoot 'data/build_info.json'), $info)
            foreach ($preset in @(@('Windows', 'build\windows\MareeNoire.exe'), @('Linux', 'build\linux\MareeNoire.x86_64'))) {
                $target = Join-Path $gameRoot $preset[1]
                [void][System.IO.Directory]::CreateDirectory((Split-Path -Parent $target))
                $result = Invoke-StudioProcess -FilePath $paths.Godot -Arguments @('--headless', '--path', $gameRoot, '--export-release', $preset[0], $target) -LogPath (Join-Path $logs ('export-' + $preset[0] + '.log')) -TimeoutSeconds 600
                if (-not (Test-Path $target) -or -not (Test-Path ([System.IO.Path]::ChangeExtension($target, '.pck')))) { throw "Export failed: $($preset[0])" }
            }
            # Smoke test: the exported game starts, builds the station and quits.
            $exe = Join-Path $gameRoot 'build\windows\MareeNoire.console.exe'
            $smoke = Invoke-StudioProcess -FilePath $exe -Arguments @('--headless', '--audio-driver', 'Dummy', '--quit-after', '600') -LogPath (Join-Path $logs 'export-smoke.log') -TimeoutSeconds 180 -AllowFailure
            if ($smoke.Output -notmatch 'MAREE_READY' -or $smoke.Output -match '(?m)SCRIPT ERROR:') { throw 'The exported build did not start cleanly.' }
            Write-Host "Builds: $(Join-Path $gameRoot 'build')"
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
