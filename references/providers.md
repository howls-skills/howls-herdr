# Provider: agy · codex · claude

Pane gốc (PM) và pane worker chạy provider nào cũng được. Provider của worker theo vai đọc từ `<ROOT>/.howl/herdr.yaml`; file này ghi cách khởi động, chọn account, đọc quota và nơi provider tự nạp skill.

## 1. Cấu hình `<ROOT>/.howl/herdr.yaml` (track git)

Phase 0 tạo với mặc định dưới đây nếu chưa có, báo user một dòng; user sửa theo dự án.

```yaml
fallback: [agy, codex, claude]      # thứ tự đổi provider khi mọi account của provider hiện tại hết quota
roles:                              # provider theo vai
  ba:     agy
  dev:    agy
  tester: agy
  devops: agy
accounts:                           # thứ tự ưu tiên account; auto = `hag list` / `hcx list` / `hcc list`
  agy: auto
  codex: auto
  claude: auto
models:                             # tier → model; hard = model lập plan task hard, code task hard dùng medium
  agy:    { easy: auto-flash, medium: auto-pro, hard: auto-opus }
  codex:  { easy: auto, medium: auto, hard: auto }
  claude: { easy: sonnet, medium: sonnet, hard: opus }
```

- Tier theo vai: tester → `easy`; ba, devops, review → `medium`; dev theo tier task (`easy` / `medium` / `hard` plan → `medium` code).
- `auto-flash` / `auto-pro` / `auto-opus` (agy): bản có số version lớn nhất trong `agy models` (khối 0.2 của SKILL.md).
- `auto` (codex): không truyền `-m`, dùng model mặc định của codex.

## 2. Bảng provider

| | agy | codex | claude |
|---|---|---|---|
| `herdr agent start --kind` | `agy` | `codex` | `claude` |
| Cờ sau `--` | `--model <m> --dangerously-skip-permissions --add-dir <dir>` | `[-m <m>] --dangerously-bypass-approvals-and-sandbox` | `--model <m> --dangerously-skip-permissions --add-dir <dir>` |
| Chọn account trong pane | `eval "$(hag env <acct>)"` | `eval "$(hcx env <acct>)"` | `eval "$(hcc env <acct>)"` |
| Quota | `hag quota` — % **còn lại** (5h, weekly), theo nhóm model | `hcx quota` — % **đã dùng** (5h, 7d) | `hcc quota` — % **đã dùng** (5h, 7d) |
| Còn quota khi | > 0% còn lại cả 5h và weekly của nhóm cần | < 100% đã dùng cả 5h và 7d | < 100% đã dùng cả 5h và 7d |
| Skill global | `~/.gemini/config/skills.json` → `~/.agents/skills` (mục 4) | `~/.codex/skills` | `~/.claude/skills` |
| Skill project | `<repo>/.agents/skills` | `<repo>/.agents/skills` | `<repo>/.claude/skills` (symlink) |

Nhóm quota agy: flash / pro → "Gemini Models"; opus → "Claude and GPT models".

## 3. Chọn provider + account cho một pane

1. Provider = `roles.<vai>`; account = account đầu tiên trong `accounts.<provider>` còn quota cho model cần.
2. Hết mọi account → provider kế trong `fallback` (bỏ provider vừa thử), lặp bước 1 với model cùng tier của provider đó.
3. Hết mọi provider → dừng giao việc mới, báo user giờ reset sớm nhất.
4. Ghi provider + account + model vào bảng Panes; mỗi lần đổi (lý do, từ → sang) vào `## Decisions` của `board.md`.

Hết quota giữa chừng (lệnh chờ về mà file output thiếu `STATUS:`, màn hình báo quota / rate limit / usage limit / resource exhausted): đọc màn hình xác nhận → thoát agent về shell → chọn lại theo bước 1–2 → `eval` env account mới trong cùng pane → `agent start` lại cùng tên → prompt "Đọc <TEAM>/worker.md, brief <file>[, plan đã duyệt <file>], tiếp tục từ trạng thái worktree hiện tại". Không reset worktree.

## 4. Skill: cài một lần, mọi provider tự nạp

Cài bộ howls-team bằng `npx skills` cho cả ba provider:

```bash
# global (bản gốc ~/.agents/skills; symlink ~/.claude/skills, ~/.codex/skills)
npx skills add https://scm.howlpendragon.io.vn/howls-skills/<repo>.git -g -a claude-code -a codex -a antigravity-cli -y
# hoặc project (bản gốc <repo>/.agents/skills; symlink <repo>/.claude/skills)
npx skills add https://scm.howlpendragon.io.vn/howls-skills/<repo>.git -a claude-code -a codex -a antigravity-cli -y
```

agy không đọc `~/.gemini/antigravity-cli/skills` (thư mục `npx skills -g` ghi cho agy). Skill global cho agy: tạo một lần

```bash
printf '{"entries":[{"path":"%s/.agents/skills"}]}\n' "$HOME" > ~/.gemini/config/skills.json
```

`~/.gemini/config` dùng chung cho mọi account `hag`; `~/.claude/skills` dùng chung qua `hcc`; `~/.codex/skills` dùng chung qua `hcx`.

Skill dự án do `pm-evolve` sinh (`<core>-x-*`, `<vai>-x-*`): bản gốc `<repo>/.agents/skills/<tên>/` + symlink `<repo>/.claude/skills/<tên>` → cả ba provider tự nạp. Worktree `<ROOT>/.howl/.wt/<slug>-dev-k` checkout cùng hai thư mục này.

Mọi pane thấy toàn bộ skill howls-team (không lọc theo vai): brief ghi đúng tên skill của vai, `worker.md` cấm dùng skill vai khác.

## 5. Pane gốc theo provider

| Pane gốc | Cách chờ worker |
|---|---|
| claude | `herdr agent prompt <tên> "<1 câu>" --wait --timeout <AGENT_TIMEOUT_MS>` bằng Bash `run_in_background: true`; harness báo khi lệnh thoát |
| codex, agy | `herdr agent prompt <tên> "<1 câu>"` (không `--wait`) cho từng worker, rồi chạy chặn `<SKILL_DIR>/scripts/wait_any.sh --timeout 540 <tên>=<file output> …` cho mọi worker đang chạy; in `timeout` → chạy lại cùng lệnh |

`wait_any.sh` in `<tên> STATUS: …` (file output có `STATUS:` mới), `<tên> blocked` hoặc `<tên> idle-no-status`; xử lý như herdr-ops.md mục 2. Giảm `--timeout` nếu tool shell của provider có trần thấp hơn 540 giây.
