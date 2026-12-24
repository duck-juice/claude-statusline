# Claude Code — Custom Statusline

**English** | [한국어](README.ko.md)

A multi-line, dashboard-style statusline for Claude Code. It shows the model,
working directory + git branch, context usage, and gauges for your session and
weekly rate-limit usage (0% = just reset, 100% = limit reached).

```
Opus 4.6 │ 📁 my-project (main*) │ 📝 11.7% · 117.4k tokens │ ● high │ 👤 Jane
current  ●●●●●●●○○○  72%  ⟳  2:56am
weekly   ●●○○○○○○○○  21%  ⟳  jun 13, 10:22pm
```

## Install

```bash
git clone https://github.com/duck-juice/claude-statusline.git
bash claude-statusline/install.sh
```
- Clone it anywhere. The installer **symlinks** `~/.claude/statusline-command.sh` to the script in your clone (an existing regular file with different content is backed up as `.bak-<timestamp>`).
- It adds a `statusLine` block to `~/.claude/settings.json` only if none exists.
- If you move the clone, the link breaks — run `install.sh` again.
- Apply: restart Claude Code or run `/statusline`.
- Update: `git pull` in the clone (no reinstall needed, it's a symlink).
- An existing `statusLine` setting is left untouched. To change it, edit it yourself as in step 2 of the manual install.

## Manual install

1. `ln -sfn <repo>/statusline-command.sh ~/.claude/statusline-command.sh`
2. Add to `~/.claude/settings.json`:
   ```json
   "statusLine": { "type": "command", "command": "bash ~/.claude/statusline-command.sh" }
   ```

## Requirements
- `jq` (required, JSON parsing)
- `git` (branch and dirty marker)
- `awk` `date` `bash` (built in)
- Works on macOS and Linux (`date -r` / `date -d @` picked automatically)

## What it shows
| Item | Source | Notes |
|---|---|---|
| Model (blue) | `model.display_name` | `Claude ` prefix stripped |
| 📁 Directory (green) + `(branch*)` | basename + `git` | `*` = uncommitted changes |
| 📝 Context | `context_window.used_percentage` + `current_usage` | `11.7% · 117.4k tokens` |
| ● Effort | `effort.level` | hidden when there is no effort level |
| 👤 Account | `oauthAccount.displayName` in `~/.claude.json` (`$CLAUDE_CONFIG_DIR/.claude.json` if set) | not in the stdin JSON, so it is read from the file; falls back to the part of your email before `@` |
| current gauge | `rate_limits.five_hour` | 5-hour session usage |
| weekly gauge | `rate_limits.seven_day` | weekly usage |

> The current/weekly lines appear only for **Claude.ai Pro/Max subscription accounts, after the first API response in a session**.
> With an API key or a free plan, showing only the first line is expected.

## Customize (top of `statusline-command.sh`)
- Colors: `BLUE/GREEN/YELLOW/RED...` 256-color codes
- Gauge width: `i<=10` in `bar()`
- Usage color thresholds: `-lt 50` (green) / `-lt 80` (yellow) in `row()`, red above that
- Icons: `📁` `📝` `●` `👤` `⟳` `●` `○`
- Account label: `acct=$(... .oauthAccount.displayName ...)` — use `emailAddress` instead of `displayName` to show your email
- Separator: `SEP`

## License
MIT — see [LICENSE](LICENSE).
