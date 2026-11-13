> **DEPRECATED:** `howls-herdr` đã ngừng phát triển tính năng, chỉ giữ lại cho các run đang chạy và sửa lỗi. Run mới dùng `howls-orca` (skill `pm-orca`).

# howls-herdr

Plugin chứa skill **`pm-herdr`** — vai PM của bộ **howls-team**, kênh thực thi bằng pane **Herdr** (terminal multiplexer cho coding agent) cho `pm-orchestrate` (howls-pm). Vai lấy từ bảng `## Roles` của `pm-orchestrate` (PM / BA / Dev / Tester / DevOps), workflow lấy từ `flow.md` của nó; pm-herdr chỉ mở pane khi một bước cần vai, giao brief, duyệt plan worker, kiểm diff, merge; pane được giữ ấm và tái dùng cho việc sau của cùng vai, đóng khi vai hết việc trong run.

Khuyên cài cùng **howls-pm, howls-ba, howls-dev, howls-tester, howls-devops**. Thiếu skill của vai nào thì brief ghi dòng "Dự phòng" theo mục Fallback của `pm-orchestrate`. Không có `pm-orchestrate` → chỉ dùng được cửa "gọi thẳng dev".

Task một agent tự làm được → dùng `pm-orchestrate` thường; chỉ điều khiển một pane lẻ → skill `herdr`.

## Cửa vào

- **User chọn `executor: pm-herdr`** ở câu hỏi executor của pm-orchestrate (mỗi run đều hỏi; cần `HERDR_ENV=1`): mọi bước giao vai — BA viết SRS + design, Dev / Tester / DevOps ở bước 3–4, `tester-report`, `dev-docs`, `devops-release` — chạy bằng pane thay vì subagent. Gate, ledger theo pm-orchestrate; hết bước 4 trả khối `### Return — herdr <slug>`.
- **"làm PM", "điều phối team", "howls-herdr"** → nạp `pm-orchestrate` với `executor: pm-herdr`.
- **Gọi thẳng dev** ("dev làm X", "giao dev…"): không SRS + task khó → chuyển cho `pm-orchestrate` chạy full workflow; còn lại hỏi một câu "Thêm tester song song?". Có tester: tester viết test case từ SRS (không SRS → từ yêu cầu, `source: request`) trong lúc dev code, chạy blackbox sau khi dev xong + merge; bug → `FIX-NN` cho chính pane dev → `RETEST-NN` cho chính pane tester.

Hợp đồng chi tiết chỉ nằm ở mục "Hợp đồng pm-orchestrate" của [SKILL.md](SKILL.md).

## Pane

| Pane | Tier model | Làm việc ở |
|---|---|---|
| `pm` (pane gốc) | — | `<ROOT>`, `feat/<slug>` |
| `ba` | medium | `<ROOT>` (ghi `.howl/ba/`) |
| `dev-k` | theo tier task: easy · medium · hard (plan) → medium (code) | `<ROOT>/.howl/.wt/<slug>-dev-k`, `feat/<slug>-dev-k` |
| `tester-k` | easy | `<ROOT>/.howl` — blackbox, không đọc source |
| `devops` | medium | `<ROOT>/.howl/.wt/<slug>-devops`, `feat/<slug>-devops` |

- **Provider**: pane gốc và worker chạy claude, codex hoặc agy. Mọi vai, mọi task dùng chung thứ tự provider agy > codex > claude; chỉ sang provider kế khi mọi account của provider hiện tại hết quota. agy: task dễ / vừa dùng Gemini 3.8, plan task khó dùng opus → sonnet (hết quota mới về Gemini 3.8). Thứ tự, account và model theo tier nằm ở `.howl/herdr.yaml` (Phase 0 tạo mặc định). Hết quota đổi account bằng `hag` / `hcx` / `hcc`; hết mọi account → provider kế. Chi tiết: [references/providers.md](references/providers.md).
- **Nhãn pane**: `<role> - <provider> <model> - <account>` (vd `dev-1 - agy gemini-3.8-flash-high - backup1`).
- **Cross review**: một pane `dev-k` khác người code chạy `dev-review`.
- **Vòng đời**: mở khi bước cần; xong brief thì pane ở lại `idle`, việc sau của cùng vai, cùng provider + model (task kế, fix, retest, report) giao cho chính pane đó, không cold start; đóng khi vai hết việc trong run.
- **Plan gate theo tier, dựa trên file**: chỉ task `hard`, chạm schema / public API / dependency và `OPS-PIPE` phải lập plan cho PM duyệt (prompt "CHỈ lập plan", không bật plan mode của provider); task `easy` / `medium` làm ngay, PM kiểm diff sau khi xong.
- **Chờ worker**: pane gốc claude chờ bằng lệnh nền; codex / agy chờ bằng `scripts/wait_any.sh` (script chặn tới khi một worker ghi `STATUS:` hoặc bị chặn).
- **Skill**: cài bộ howls-team bằng `npx skills` cho cả ba provider (mục Cài đặt); skill dự án do `pm-evolve` sinh nằm ở `.agents/skills` + symlink `.claude/skills`. Mọi pane tự nạp; brief ghi đúng tên skill của vai.

Quy tắc vàng: mỗi worktree chỉ một agent ghi tại một thời điểm; task cùng wave không sửa chung file; một batch fix chỉ một dev ghi tại một thời điểm.

## Yêu cầu

- `herdr`, `jq`, `git` trên PATH; với mỗi provider dùng: CLI (`agy` / `codex` / `claude`) và tool account (`hag` / `hcx` / `hcc`).
- Pane gốc (claude, codex hoặc agy) chạy **trong một pane của Herdr** (`HERDR_ENV=1`), skill `herdr` đã cài.
- Repo git; `git status` sạch ngoài `.howl/`; chưa có nhánh `feat/<slug>*` hay thư mục `.howl/.wt/<slug>-*` trùng tên.

## Cài đặt

```bash
# npx skills — cả bộ howls-team cho claude, codex, agy (bỏ -g để cài vào project)
for r in howls-pm howls-ba howls-dev howls-tester howls-devops howls-herdr; do
  npx skills add "https://github.com/howls-skills/$r.git" -g -a claude-code -a codex -a antigravity-cli -y
done
# agy không đọc ~/.gemini/antigravity-cli/skills: trỏ agy vào ~/.agents/skills một lần (dùng chung mọi account hag)
printf '{"entries":[{"path":"%s/.agents/skills"}]}\n' "$HOME" > ~/.gemini/config/skills.json

# hoặc Claude Code plugin (chỉ claude)
claude plugin marketplace add https://github.com/howls-skills/howls-skills-marketplace.git
for p in howls-herdr howls-pm howls-ba howls-dev howls-tester howls-devops; do claude plugin install "$p@howls-skills"; done
```

## Cấu hình

Thứ tự provider, account, model theo tier: `.howl/herdr.yaml` ([references/providers.md](references/providers.md) mục 1). Còn lại sửa block "Cấu hình" trong [SKILL.md](SKILL.md) hoặc nói với PM: `DOC_LANG`, `MAX_PARALLEL_DEVS` (3), `MAX_PARALLEL_TESTERS` (2), `MAX_PLAN_ROUNDS` (2), `AGENT_TIMEOUT_MS` (20 phút). Mức tester và devops lấy từ khối `## Team` của task plan. Lệnh lint / typecheck / build / test / coverage và môi trường test lấy từ `.howl/config.yaml` (`commands:`, `envs:`) hoặc từ repo.

## File trong dự án

```
.howl/pm/plans/<slug>.md, .howl/pm/runs/<slug>.md      task plan + ledger (pm-orchestrate)
.howl/ba/srs/<slug>.md, .howl/ba/design/<slug>.md       SRS + design (howls-ba)
.howl/dev/plans/, .howl/dev/fixes/fix-NN.md             plan task, batch fix (howls-dev)
.howl/tester/, .howl/tester/batches/bug-NN.md           test case, kết quả, bằng chứng, batch bug (howls-tester)
.howl/devops/                                           pipeline, deploy, sự cố (howls-devops)
.howl/herdr/<slug>/                                     của herdr, exclude khỏi git:
  team.env, config.md, board.md                         đường dẫn, model, pane, tác vụ nền, approvals, batch
  worker.md  briefs/  plans/  reports/  reviews/
  skills.tsv                                            tên skill → SKILL.md dự phòng cho dòng file: của brief
```
.howl/.wt/<slug>-dev-k, .howl/.wt/<slug>-devops           worktree của dev / devops, exclude khỏi git
.howl/herdr.yaml                                        thứ tự provider, account, model (track git)
```

## An toàn

Worker chạy bypass nên không hỏi quyền; giới hạn nằm ở brief (file được phép sửa), `worker.md` + dòng ranh giới vai của brief (việc phải hỏi → worker dừng `STATUS: NEED_INPUT`), plan PM duyệt trước khi làm (task `hard`) và bước kiểm `git status` + `git diff --stat` + test trước mỗi merge. Tester không đọc source. PM tự duyệt trong một whitelist hẹp (trust thư mục team, plan trong phạm vi, test/lint/build, git trong nhánh `feat/<slug>*`, cài dependency đúng lockfile, deploy môi trường test khi Gate 1 bật DevOps); phải hỏi bạn khi thêm/nâng dependency, gọi mạng khác, xoá hàng loạt, đụng secrets / DB thật, push / rebase / force, sửa CI ngoài brief, deploy prod. Vai hết việc trong run thì PM đóng pane đó; cuối run, PM tự merge các nhánh phụ vào `feat/<slug>`, gỡ worktree và xoá nhánh phụ đã merge (chỉ `branch -d`, không `--force`); không merge vào nhánh gốc, không push. Chi tiết: [references/herdr-ops.md](references/herdr-ops.md).

## Cấu trúc package

```
SKILL.md                  skill pm-herdr: cửa vào, hợp đồng pm-orchestrate, gọi thẳng dev, pane, Phase 0, bước flow.md → pane
references/herdr-ops.md   vận hành Herdr: chờ theo sự kiện, plan gate, sự cố, quyền, dọn tự động cuối run
references/providers.md   agy / codex / claude: cấu hình .howl/herdr.yaml, cờ khởi động, account, quota, fallback, nơi nạp skill, cách chờ
scripts/wait_any.sh       chờ worker cho pane gốc codex / agy
references/templates.md   brief + bảng ID theo vai, config.md, board.md
assets/worker.md          giao thức worker chung (STATUS, chỉ plan, phạm vi, giới hạn an toàn)
CHANGELOG.md
```

Version nằm ở `metadata.version` trong frontmatter của `SKILL.md`. Lịch sử: [CHANGELOG.md](CHANGELOG.md).
