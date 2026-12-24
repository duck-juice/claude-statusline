# Claude Code — Custom Statusline

[English](README.md) | **한국어**

멀티라인 대시보드형 statusline. 모델 / 작업경로+git / 컨텍스트 사용량 / 세션·주간
rate limit 사용량 게이지로 표시한다(0% = 리셋 직후, 100% = 한도 소진).

```
Opus 4.6 │ 📁 my-project (main*) │ 📝 11.7% · 117.4k tokens │ ● high │ 👤 Jane
current  ●●●●●●●○○○  72%  ⟳  2:56am
weekly   ●●○○○○○○○○  21%  ⟳  jun 13, 10:22pm
```

## 설치

```bash
git clone https://github.com/duck-juice/claude-statusline.git
bash claude-statusline/install.sh
```
- 원하는 위치에 클론하면 된다. `~/.claude/statusline-command.sh` 를 클론한 저장소 파일로 **심볼릭 링크**(기존 일반 파일이 다르면 `.bak-날짜` 로 백업)
- `~/.claude/settings.json` 에 `statusLine` 블록이 없을 때만 추가
- 클론 위치를 옮기면 링크가 끊기니 `install.sh` 를 다시 실행
- 적용: Claude Code 재시작 또는 `/statusline`
- 업데이트: 저장소에서 `git pull` (링크라 재설치 불필요)
- 이미 `statusLine` 설정이 있으면 건드리지 않는다. 바꾸려면 아래 수동 설치 2번처럼 직접 고친다

## 수동 설치

1. `ln -sfn <저장소>/statusline-command.sh ~/.claude/statusline-command.sh`
2. `~/.claude/settings.json` 에 추가:
   ```json
   "statusLine": { "type": "command", "command": "bash ~/.claude/statusline-command.sh" }
   ```

## 의존성
- `jq` (필수, JSON 파싱)
- `git` (브랜치·dirty 표시)
- `awk` `date` `bash` (기본 내장)
- macOS/Linux 모두 동작 (date `-r` / `-d @` 자동 분기)

## 표시 항목
| 항목 | 데이터 출처 | 비고 |
|---|---|---|
| 모델명(파랑) | `model.display_name` | `Claude ` 접두어 제거 |
| 📁 작업경로(초록)+`(branch*)` | basename + `git` | `*` = uncommitted 변경 |
| 📝 컨텍스트 | `context_window.used_percentage` + `current_usage` | `11.7% · 117.4k tokens` |
| ● effort | `effort.level` | effort 없으면 미표시 |
| 👤 계정 | `~/.claude.json`(`CLAUDE_CONFIG_DIR` 설정 시 그 폴더의 `.claude.json`)의 `oauthAccount.displayName` | stdin JSON엔 없음 → 파일에서 읽음. 없으면 이메일 앞부분 |
| current 게이지 | `rate_limits.five_hour` | 5시간 세션 사용량 |
| weekly 게이지 | `rate_limits.seven_day` | 주간 사용량 |

> current/weekly 두 줄은 **Claude.ai Pro/Max 구독 계정 + 세션 첫 API 응답 후**에만 표시됨.
> API 키/무료 플랜이면 1행만 나오는 게 정상.

## 커스터마이즈 (`statusline-command.sh` 상단)
- 색상: `BLUE/GREEN/YELLOW/RED...` 256-color 코드
- 게이지 칸 수: `bar()` 의 `i<=10`
- 사용량 색 임계값: `row()` 의 `-lt 50`(초록) / `-lt 80`(노랑), 그 이상 빨강
- 아이콘: `📁` `📝` `●` `👤` `⟳` `●` `○`
- 계정 표시: `acct=$(... .oauthAccount.displayName ...)` — `displayName` 대신 `emailAddress` 로 바꾸면 이메일 표시
- 구분자: `SEP`

## 라이선스
MIT — [LICENSE](LICENSE) 참고.
