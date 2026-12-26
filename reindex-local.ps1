#Requires -Version 7.3
$ErrorActionPreference = 'Stop'
$root = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { "$HOME\.codex" }
$backup = Join-Path $root ("resume-backup-" + (Get-Date -Format yyyyMMddHHmmssfff))
$changed = 0
$busy = 0
foreach ($file in Get-ChildItem -LiteralPath "$root\sessions" -File -Filter 'rollout-*.jsonl' -Recurse) {
    $path = $file.FullName
    $line = Get-Content -LiteralPath $path -TotalCount 1 -Encoding utf8
    if (!$line) { continue }
    $event = $line | ConvertFrom-Json
    $meta = $event.payload
    if ($event.type -ne 'session_meta' -or $meta.thread_source -ne 'user' -or
        $meta.source -notin 'cli','vscode' -or $meta.account_scoped -ne $true) { continue }
    $prefix = '"payload":{"account_scoped":true,'
    if (!$line.Contains($prefix)) { throw "Unexpected header: $path" }
    try { $stream = $file.Open('Open','Read',([IO.FileShare]::Read -bor [IO.FileShare]::Delete)) }
    catch [IO.IOException] {
        if (($_.Exception.HResult -band 65535) -notin 32,33) { throw }
        Write-Warning "Skipped locked file: $($file.Name)"
        $busy++
        continue
    }
    $tmp = "$path.$([guid]::NewGuid()).tmp"
    try {
        $before = [Text.Encoding]::UTF8.GetBytes($line)
        $actual = [byte[]]::new($before.Length)
        $stream.ReadExactly($actual,0,$actual.Length)
        if (![Linq.Enumerable]::SequenceEqual($before,$actual)) { throw "Header changed: $path" }
        $newLine = $line.Replace($prefix, '"payload":{"account_scoped":false,')
        if (($newLine | ConvertFrom-Json).payload.account_scoped -ne $false) { throw "Invalid header: $path" }
        [void][IO.Directory]::CreateDirectory($backup)
        $out = [IO.File]::Open($tmp,'CreateNew','Write')
        try {
            $out.Write([Text.Encoding]::UTF8.GetBytes($newLine))
            $stream.CopyTo($out)
            if ($out.Length -ne $stream.Length + 1) { throw "Size mismatch: $path" }
            $out.Flush($true)
        } finally { $out.Dispose() }
        [IO.File]::SetLastWriteTimeUtc($tmp,$file.LastWriteTimeUtc)
        [IO.File]::Replace($tmp,$path,(Join-Path $backup $file.Name))
        $changed++
    } finally {
        $stream.Dispose()
        if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) }
    }
}
Write-Host "Updated $changed session(s). Skipped $busy locked file(s)."
if ($changed) { Write-Host "Backup: $backup" }
Write-Host 'Run in CMD: codex resume --all'
