#Requires -Version 7.3
$ErrorActionPreference = 'Stop'
$previous = $env:CODEX_HOME
$folder = [IO.Directory]::CreateTempSubdirectory()
try {
    $env:CODEX_HOME = $folder.FullName
    $sessions = $folder.CreateSubdirectory('sessions')
    $file = Join-Path $sessions.FullName 'rollout-test.jsonl'
    $other = Join-Path $sessions.FullName 'rollout-other.jsonl'
    $data = '{"type":"session_meta","payload":{"account_scoped":true,"thread_source":"user","source":"vscode"}}' +
        "`r`n" + '{"message":"Café","account_scoped":true}'
    [IO.File]::WriteAllText($file,$data)
    [IO.File]::WriteAllText($other,$data.Replace('user','subagent'))
    & "$PSScriptRoot\reindex-local.ps1"
    & "$PSScriptRoot\reindex-local.ps1"
    $backups = @(Get-ChildItem $folder.FullName -Directory -Filter 'resume-backup-*')
    if ($backups.Count -ne 1) { throw 'Expected exactly one backup folder' }
    $original = Join-Path $backups[0].FullName 'rollout-test.jsonl'
    if ([IO.File]::ReadAllText($original) -cne $data) { throw 'Backup mismatch' }
    if ([IO.File]::ReadAllText($file) -cne $data.Replace('true,','false,')) { throw 'Update mismatch' }
    if ([IO.File]::ReadAllText($other) -cne $data.Replace('user','subagent')) { throw 'Subagent changed' }
} finally {
    $env:CODEX_HOME = $previous
    $folder.Delete($true)
}
