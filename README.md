# Codex Resume All

Missing conversations after switching Codex accounts on Windows? This utility makes eligible local sessions visible in the native `codex resume --all` picker. Run it once, then use Codex normally from any folder.

> [!WARNING]
> Every Codex account using the same local Codex home can see the sessions you update. Only use this on your own sessions when sharing history across those accounts is appropriate. Keep backups private. They contain complete conversations.

## Quick start

You need Windows, PowerShell 7.3 or later (`pwsh.exe` on PATH), and Codex CLI. Tested with Codex CLI 0.180.0.

1. [Download the ZIP](https://github.com/txqt/codex-resume-all/archive/refs/heads/main.zip) and extract it. Keep the CMD and PowerShell files together.
2. Close Codex sessions so their files are unlocked. Allow disk space for a backup of each affected file.
3. Double-click **Reindex Codex.cmd**. Note the backup folder printed in the window.
4. Open Command Prompt and run the usual command.

```cmd
codex resume --all
```

You can also run `pwsh -NoProfile -File .\reindex-local.ps1` from the extracted folder. If PowerShell blocks the downloaded file, review the script before unblocking it in file properties.

Run the utility again for newly created sessions or files that were locked. Previously updated files are skipped.

## What changes

Codex CLI 0.180.0 [requests sessions for the current account](https://github.com/openai/codex/blob/rust-v0.180.0/codex-rs/tui/src/resume_picker.rs) even when the folder filter is set to All.

The script scans `sessions` under `CODEX_HOME` (default `%USERPROFILE%\.codex`). For user sessions marked `cli` or `vscode`, it changes `account_scoped` from `true` to `false` in the first JSONL record. It preserves creator IDs and copies the remaining bytes unchanged. It leaves SQLite databases, login credentials, shell profiles, and the Codex executable alone.

This is an unofficial workaround for a specific file format. An unexpected header can stop the run after some files have already been updated. Archived sessions, subagents, and cloud-only conversations are outside its scope.

## Undo

Close Codex. Open the printed `resume-backup-<timestamp>` folder under your Codex home. Find each matching filename under `sessions` and copy the original file back to that location.

**Restoring a whole backup discards messages added since that backup.** If you continued a conversation, save a copy of the latest file first and restore only the original `account_scoped` value in its first record.

## Test

Run `pwsh -NoProfile -File .\test.ps1` to check the update, backup, and repeat run with synthetic sessions in a temporary folder.
