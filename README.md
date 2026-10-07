# howls-herdr

Plugin chứa skill **`pm-herdr`** — vai PM của bộ **howls-team**, kênh thực thi của `pm-orchestrate` (howls-pm) qua **Herdr** (terminal multiplexer cho coding agent): mở pane + worktree cho từng vai, giao brief, duyệt plan của worker, kiểm diff, merge, chuyển batch bug/fix giữa tester và dev theo sự kiện, ghi tiến độ vào ledger. Kế hoạch, gate và ledger do `pm-orchestrate` giữ; vai và ranh giới: mục `## Roles` của `pm-orchestrate`.

Khuyên cài cùng **howls-pm, howls-ba, howls-dev, howls-tester, howls-devops**. Thiếu skill của vai nào thì worker dùng dòng "Dự phòng" trong role card; thiếu `pm-orchestrate` thì có dự phòng ngắn (SRS tối thiểu bởi subagent vai BA, task plan ở `board.md`).

Task một agent tự làm được → dùng `pm-orchestrate` thường; chỉ điều khiển một pane lẻ → skill `herdr`.

## Hai cửa vào

- **pm-orchestrate giao**: run M/L, `pm-herdr` có cài và `HERDR_ENV=1` → Gate 1 ghi `executor: pm-herdr` trong khối `## Team` của task plan (cùng mức tester, bật/tắt devops, battle). Bạn duyệt một lần; pm-herdr làm bước 3 (build + test + devops song song) và 4 (vòng batch), ghi tiến độ vào ledger, trả khối `### Return — herdr <slug>`; pm-orchestrate chạy Gate 2, docs, release, retro.
- **Gọi trực tiếp** (`/pm-herdr <tính năng>`, "làm PM", "điều phối team", "howls-herdr"): có `pm-orchestrate` → chạy bước 0–2 của nó rồi vào cửa trên; không có → dự phòng.

Hợp đồng chi tiết (đầu vào, ledger, việc không làm, khối trả về) chỉ nằm ở mục "Hợp đồng pm-orchestrate" của [SKILL.md](SKILL.md).

## Team

| Agent | Vai | Model | Làm việc ở | Skill |
|---|---|---|---|---|
| `pm` | PM, merge, chuyển batch | `claude`, pane gốc | `<ROOT>`, `feat/<slug>` | `pm-orchestrate` |
| `dev-k` | Dev | dễ flash · vừa pro · khó opus plan → pro code | `<repo>--dev-k`, `feat/<slug>-dev-k` | `dev-implement`, `dev-bugfix`, `dev-codemap` |
| `reviewer` | Dev review chéo, chạy nền | pro | `<ROOT>` (chỉ đọc) | `dev-review` |
| `tester-k` | Tester theo module, blackbox | flash | `<ROOT>/.howl` — chỉ đọc `.howl`, không đọc source | `tester-testcase`, `tester-run`, `tester-evidence`, `tester-report` |
| `devops` | DevOps (khi bật) | pro | `<repo>--devops`, `feat/<slug>-devops` | `devops-pipeline`, `devops-deploy`, `devops-monitor` |
| `defender` | Bảo vệ plan ở battle review | opus | `<ROOT>` (chỉ đọc) | — |

- **Model tự chọn** từ `agy models`: Gemini flash / pro có số version lớn nhất (Gemini 4 xuất hiện thì tự được chọn), bản opus; không ghi cứng tên model, đặt trong cấu hình để ghi đè. Hết quota đổi account agy bằng `hag`; mọi account agy hết thì worker chuyển sang `claude` (account chọn bằng `hcc`).
- **Tier task** lấy từ cột `Tier` của task plan.
- **Skill cho worker**: worker ở pane khác không nạp plugin, nên Phase 0 chép SKILL.md các skill của vai (howls-ba / dev / tester / devops) và skill dự án `.claude/skills/<vai>-*` (override `<core>-x-*`, custom `<vai>-x-*` của `pm-evolve`) vào `.howl/herdr/<slug>/suite/` (thư mục `.howl` được `--add-dir` cho worker).
- **Pane theo nhu cầu**: mở khi tới lượt, nhãn `<role> (<provider>:<account> - <model>)`. Dev xong task thì giữ pane idle chờ batch bug, không nhận scope mới.

Quy tắc vàng: mỗi worktree chỉ một agent ghi tại một thời điểm; task cùng wave không sửa chung file; một batch fix chỉ một dev ghi tại một thời điểm.

## Quy trình

| Phase | Ai | Việc |
|---|---|---|
| Gate 1 | pm-orchestrate | SRS + design + task plan + mức tester + devops — không duyệt lại trong herdr |
| 0 — Khởi tạo | PM | Nhánh `feat/<slug>`, chọn model, chép skill vào `suite/`, sinh role card, `board.md` |
| 1.5 — Battle (tuỳ chọn) | `defender` + `tester-1` | Defender bảo vệ plan, tester công kích từ SRS, PM phán quyết; `REWORK` → về pm-orchestrate |
| 2 — Build + test + devops | song song | DevOps: pipeline + môi trường test. Dev: plan mode → PM duyệt → `dev-implement` (C1 ≥ 90%) → merge → `reviewer` review nền → deploy test → feature `ready`. Tester: `tester-testcase` từ SRS, `tester-run` từng feature `ready`, ghi kết quả ngay, batch `.howl/tester/batches/bug-NN.md` |
| 3 — Vòng batch | PM ↔ dev ↔ tester | Batch bug → PM kiểm → dev sở hữu module `dev-bugfix` → batch fix `.howl/dev/fixes/fix-NN.md` → PM merge + deploy → tester retest → `verified` / `reopened` |
| 4 — Hoàn tất | PM | `tester-report`, đóng pane, trả `### Return` cho pm-orchestrate (Gate 2) |

Battle review chạy khi plan ghi `battle: yes`, hoặc `auto` mà đạt ≥ 2 trong 4: ≥ 6 task hoặc ≥ 3 wave; đổi schema / public API / thêm dependency; chạm ≥ 10 file hoặc nhiều package; yêu cầu lớn / rủi ro cao. Pane `battle (live)` `tail -F` file `battle/log.md`.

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

Sửa block "Cấu hình" trong [SKILL.md](SKILL.md) hoặc nói với PM: `DOC_LANG`, `FLASH_MODEL` / `PRO_MODEL` / `OPUS_MODEL` (`auto`), `AGY_ACCOUNTS` / `CLAUDE_ACCOUNTS` (`auto` = `hag list` / `hcc list`), `MAX_PARALLEL_DEVS` (3), `MAX_PARALLEL_TESTERS` (2), `BATTLE_REVIEW` (auto), `MAX_BATTLE_ROUNDS` (1), `MAX_PLAN_ROUNDS` (2), `AGENT_TIMEOUT_MS` (20 phút). Mức tester và devops lấy từ khối `## Team` của task plan. Lệnh lint / typecheck / build / test / coverage và môi trường test lấy từ `.howl/config.yaml` (`commands:`, `envs:`) hoặc từ repo.

## File trong dự án

```
.howl/pm/plans/<slug>.md, .howl/pm/runs/<slug>.md      task plan + ledger (pm-orchestrate)
.howl/ba/srs/<slug>.md, .howl/ba/design/<slug>.md       SRS + design (howls-ba)
.howl/dev/plans/, .howl/dev/fixes/fix-NN.md             plan task, batch fix (howls-dev)
.howl/tester/, .howl/tester/batches/bug-NN.md           test case, kết quả, bằng chứng, batch bug (howls-tester)
.howl/devops/                                           pipeline, deploy, sự cố (howls-devops)
.howl/herdr/<slug>/                                     của herdr, exclude khỏi git:
  team.env, config.md, board.md                         đường dẫn, model, pane, tác vụ nền, approvals, batch
  roles/  briefs/  plans/  reports/  reviews/  battle/
  suite/                                                bản chép skill các vai + skill dự án cho worker
  plan.md                                               chỉ khi không có pm-orchestrate
```

## An toàn

Worker chạy bypass nên không hỏi quyền; giới hạn nằm ở brief (file được phép sửa), role card (ranh giới vai; việc phải hỏi → worker dừng `STATUS: NEED_INPUT`), plan PM duyệt trước khi làm và bước kiểm `git status` + `git diff --stat` + test trước mỗi merge. Tester không đọc source. PM tự duyệt trong một whitelist hẹp (trust thư mục team, plan trong phạm vi, test/lint/build, git trong nhánh `feat/<slug>*`, cài dependency đúng lockfile, deploy môi trường test khi Gate 1 bật DevOps); phải hỏi bạn khi thêm/nâng dependency, gọi mạng khác, xoá hàng loạt, đụng secrets / DB thật, push / rebase / force, sửa CI ngoài brief, deploy prod. Cuối run, PM tự merge các nhánh phụ vào `feat/<slug>`, gỡ worktree và xoá nhánh phụ đã merge (chỉ `branch -d`, không `--force`); không merge vào nhánh gốc, không push. Chi tiết: [references/herdr-ops.md](references/herdr-ops.md).

## Cấu trúc package

```
SKILL.md                  skill pm-herdr: vai PM, cửa vào, hợp đồng pm-orchestrate, dự phòng, Phase 0–4
references/herdr-ops.md   vận hành Herdr: chờ theo sự kiện, plan mode worker, sự cố, quyền, dọn tự động cuối run, quota
references/templates.md   brief + bảng ID theo vai, battle, config.md, board.md
assets/roles/             role card: common + dev, reviewer, tester, devops
CHANGELOG.md
```

Version nằm ở `metadata.version` trong frontmatter của `SKILL.md`. Lịch sử: [CHANGELOG.md](CHANGELOG.md).
