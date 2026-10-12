# howls-herdr

Plugin chứa skill **`pm-herdr`** — vai PM của bộ **howls-team**, kênh thực thi bằng pane **Herdr** (terminal multiplexer cho coding agent) cho `pm-orchestrate` (howls-pm). Vai lấy từ bảng `## Roles` của `pm-orchestrate` (PM / BA / Dev / Tester / DevOps), workflow lấy từ `flow.md` của nó; pm-herdr chỉ mở pane khi một bước cần vai, giao brief, duyệt plan worker, kiểm diff, merge; pane được giữ ấm và tái dùng cho việc sau của cùng vai, đóng khi vai hết việc trong run.

Khuyên cài cùng **howls-pm, howls-ba, howls-dev, howls-tester, howls-devops**. Thiếu skill của vai nào thì brief ghi dòng "Dự phòng" theo mục Fallback của `pm-orchestrate`. Không có `pm-orchestrate` → chỉ dùng được cửa "gọi thẳng dev".

Task một agent tự làm được → dùng `pm-orchestrate` thường; chỉ điều khiển một pane lẻ → skill `herdr`.

## Cửa vào

- **pm-orchestrate chọn `executor: pm-herdr`** (run M/L, `HERDR_ENV=1`, chọn ngay sau bước 0): mọi bước giao vai — BA viết SRS + design, Dev / Tester / DevOps ở bước 3–4, `tester-report`, `dev-docs`, `devops-release` — chạy bằng pane thay vì subagent. Gate, ledger theo pm-orchestrate; hết bước 4 trả khối `### Return — herdr <slug>`.
- **"làm PM", "điều phối team", "howls-herdr"** → nạp `pm-orchestrate` với `executor: pm-herdr`.
- **Gọi thẳng dev** ("dev làm X", "giao dev…"): không SRS + task khó → chuyển cho `pm-orchestrate` chạy full workflow; còn lại hỏi một câu "Thêm tester song song?". Có tester: tester viết test case từ SRS (không SRS → từ yêu cầu, `source: request`) trong lúc dev code, chạy blackbox sau khi dev xong + merge; bug → `FIX-NN` cho chính pane dev → `RETEST-NN` cho chính pane tester.

Hợp đồng chi tiết chỉ nằm ở mục "Hợp đồng pm-orchestrate" của [SKILL.md](SKILL.md).

## Pane

| Pane | Model | Làm việc ở |
|---|---|---|
| `pm` (pane gốc) | `claude` | `<ROOT>`, `feat/<slug>` |
| `ba` | pro | `<ROOT>` (ghi `.howl/ba/`) |
| `dev-k` | dễ flash · vừa pro · khó opus plan → pro code | `<repo>--dev-k`, `feat/<slug>-dev-k` |
| `tester-k` | flash | `<ROOT>/.howl` — blackbox, không đọc source |
| `devops` | pro | `<repo>--devops`, `feat/<slug>-devops` |

- **Nhãn pane**: `<role> - <model> - <account>` (vd `dev-1 - gemini-3.5-pro - acc2`); pane gốc `pm - <model claude> - <account hcc | default>`.
- **Cross review**: một pane `dev-k` khác người code chạy `dev-review`.
- **Vòng đời**: mở khi bước cần; xong brief thì pane ở lại `idle`, việc sau của cùng vai, cùng model (task kế, fix, retest, report) giao cho chính pane đó, không cold start; đóng khi vai hết việc trong run.
- **Plan gate theo tier**: chỉ task `hard`, chạm schema / public API / dependency và `OPS-PIPE` phải lập plan cho PM duyệt; task `easy` / `medium` làm ngay, PM kiểm diff sau khi xong.
- **Model tự chọn** từ `agy models`: Gemini flash / pro có số version lớn nhất, bản opus; không ghi cứng tên model, đặt trong cấu hình để ghi đè. Hết quota đổi account agy bằng `hag`; mọi account agy hết thì worker chuyển sang `claude` (account chọn bằng `hcc`).
- **Skill cho worker**: agy không đọc plugin của Claude, nên mỗi pane agy có cwd chứa `.agents/skills.json` trỏ thẳng vào nơi cài skill (không chép): skill howls-team cài global (plugin howls-* đang cài, `~/.claude/skills`, `~/.agents/skills`) và skill dự án `<vai>-x-*` / `<core>-x-*` trong `.claude/skills`, `.agents/skills`. `include_only` chỉ liệt kê skill của vai (tên chính xác), nên PM chỉ định tên skill theo vai và agy tự nạp, kích hoạt; `CLAUDE_PLUGIN_ROOT` được export trong pane cho script của skill. Pane claude (fallback) tự nạp plugin global.

Quy tắc vàng: mỗi worktree chỉ một agent ghi tại một thời điểm; task cùng wave không sửa chung file; một batch fix chỉ một dev ghi tại một thời điểm.

## Yêu cầu

- `herdr`, `agy`, `claude`, `jq`, `git`, `hag` trên PATH; `hcc` để fallback sang `claude` (thiếu thì chỉ mất fallback).
- Claude Code chạy **trong một pane của Herdr** (`HERDR_ENV=1`), skill `herdr` đã cài.
- Repo git; `git status` sạch ngoài `.howl/`; chưa có nhánh `feat/<slug>*` hay thư mục `<repo>--*` trùng tên.

## Cài đặt

```bash
# Claude Code plugin (khuyên cài cả bộ howls-team)
claude plugin marketplace add https://scm.howlpendragon.io.vn/howls-skills/howls-skills.git
claude plugin install howls-herdr@howls-skills
for p in howls-pm howls-ba howls-dev howls-tester howls-devops; do claude plugin install "$p@howls-skills"; done

# hoặc npx skills (user-level)
npx skills add https://scm.howlpendragon.io.vn/howls-skills/howls-herdr.git -g -a claude-code
```

## Cấu hình

Sửa block "Cấu hình" trong [SKILL.md](SKILL.md) hoặc nói với PM: `DOC_LANG`, `FLASH_MODEL` / `PRO_MODEL` / `OPUS_MODEL` (`auto`), `AGY_ACCOUNTS` / `CLAUDE_ACCOUNTS` (`auto` = `hag list` / `hcc list`), `MAX_PARALLEL_DEVS` (3), `MAX_PARALLEL_TESTERS` (2), `MAX_PLAN_ROUNDS` (2), `AGENT_TIMEOUT_MS` (20 phút). Mức tester và devops lấy từ khối `## Team` của task plan. Lệnh lint / typecheck / build / test / coverage và môi trường test lấy từ `.howl/config.yaml` (`commands:`, `envs:`) hoặc từ repo.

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
  skills.tsv                                            tên skill theo vai → thư mục cài
  home/<vai>/.agents/skills.json                        skill agy nạp cho vai
```

## An toàn

Worker chạy bypass nên không hỏi quyền; giới hạn nằm ở brief (file được phép sửa), `worker.md` + dòng ranh giới vai của brief (việc phải hỏi → worker dừng `STATUS: NEED_INPUT`), plan PM duyệt trước khi làm (task `hard`) và bước kiểm `git status` + `git diff --stat` + test trước mỗi merge. Tester không đọc source. PM tự duyệt trong một whitelist hẹp (trust thư mục team, plan trong phạm vi, test/lint/build, git trong nhánh `feat/<slug>*`, cài dependency đúng lockfile, deploy môi trường test khi Gate 1 bật DevOps); phải hỏi bạn khi thêm/nâng dependency, gọi mạng khác, xoá hàng loạt, đụng secrets / DB thật, push / rebase / force, sửa CI ngoài brief, deploy prod. Vai hết việc trong run thì PM đóng pane đó; cuối run, PM tự merge các nhánh phụ vào `feat/<slug>`, gỡ worktree và xoá nhánh phụ đã merge (chỉ `branch -d`, không `--force`); không merge vào nhánh gốc, không push. Chi tiết: [references/herdr-ops.md](references/herdr-ops.md).

## Cấu trúc package

```
SKILL.md                  skill pm-herdr: cửa vào, hợp đồng pm-orchestrate, gọi thẳng dev, pane, Phase 0, bước flow.md → pane
references/herdr-ops.md   vận hành Herdr: chờ theo sự kiện, plan mode worker, sự cố, quyền, dọn tự động cuối run, quota
references/templates.md   brief + bảng ID theo vai, config.md, board.md
assets/worker.md          giao thức worker chung (STATUS, plan mode, phạm vi, giới hạn an toàn)
CHANGELOG.md
```

Version nằm ở `metadata.version` trong frontmatter của `SKILL.md`. Lịch sử: [CHANGELOG.md](CHANGELOG.md).
