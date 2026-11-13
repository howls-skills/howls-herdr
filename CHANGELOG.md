# Changelog

Format theo [Keep a Changelog](https://keepachangelog.com), version theo [Semantic Versioning](https://semver.org).

## [15.2.0] - 2026-11-13

### Added

- `README.md` và `SKILL.md`: banner ngừng dùng (deprecated), chỉ giữ cho run đang chạy; run mới dùng `pm-orca` (howls-orca).

### Changed

- Link cài đặt và link repo trỏ về GitHub (`github.com/howls-skills`, nguồn chuẩn); scm là bản dự phòng.
- `description` bắt đầu bằng `[DEPRECATED — dùng pm-orca]`; bỏ các câu kích hoạt chung ("làm PM", "điều phối team", "giao cho team làm tính năng X", "gọi thẳng dev", "dev làm X", "giao dev") vì thuộc về pm-orca, chỉ giữ câu kích hoạt riêng của Herdr.

### Fixed

- Phase 0: danh sách `CORE` thêm `ba-ui` (trước đó thiếu nên không kiểm skill này).
- `references/templates.md`: nhãn pane là `<role> - <provider> <model> - <account>`, khớp với SKILL.md.

## [15.1.1] - 2026-11-12

### Fixed

- Khối Phase 0.2 kiểm skill codex ở cả `~/.agents/skills` (codex đọc trực tiếp thư mục này, `npx skills -g -a codex` không còn symlink sang `~/.codex/skills`); trước đây báo `skill codex: thiếu …` sai.

## [15.1.0] - 2026-11-12

### Fixed

- Khối Phase 0.2 chạy bằng `bash -c "$(cat <<'SH' … SH)"`: shell của tool là zsh thì `for s in $CORE` / `for d in $dirs` không tách từ, báo `skill agy: thiếu …` sai dù `~/.agents/skills` đủ skill, PM bỏ agy sang claude.
- Thiếu skill core không còn là lý do đổi provider: giữ provider theo `fallback`, brief dùng dòng `file:` từ `skills.tsv`, báo user lệnh cài. Chỉ hết quota mới đổi provider.

### Changed

- Vai `ba` dùng tier `hard` (model lập plan) thay `medium`: agy `auto-opus` → `auto-sonnet` → `auto-flash`, codex `auto`, claude `opus`.

## [15.0.0] - 2026-11-12

### Changed

- **BREAKING:** bỏ provider theo vai (khoá `roles:` trong `.howl/herdr.yaml`). Mọi vai, mọi task dùng chung thứ tự `fallback` agy > codex > claude; chỉ sang provider kế khi mọi account của provider hiện tại hết quota (`hag quota` / `hcx quota` / `hcc quota`). File cũ còn `roles:` thì khoá đó bị bỏ qua.
- **BREAKING:** model agy mặc định: `easy` và `medium` dùng `auto-flash` (Gemini 3.8 flash-high); lập plan task `hard` thử `auto-opus` → `auto-sonnet` trên mọi account agy còn quota nhóm "Claude and GPT models", hết nhóm này mới hạ xuống `auto-flash`; code task `hard` dùng `auto-flash`. Bỏ `auto-pro` (agy không còn bản pro).
- Khối Phase 0.2 in `agy auto: flash=… opus=… sonnet=…`.
- Cửa vào (a): executor do user chọn ở câu hỏi bước 0.7 của `pm-orchestrate` (howls-pm ≥ 5.0.0), không còn tự chọn.

## [14.0.1] - 2026-10-23

### Fixed

- `worker.md`: worker phải đọc toàn bộ `SKILL.md` core của skill brief ghi (qua tên hoặc dòng `file:`) trước override `-x-`, ghi dòng `skills:` trong output — agy thấy tên skill nhưng không tự nạp nội dung, trước đây chỉ đọc override.
- PM không nhận output thiếu dòng `skills:` / thiếu core, prompt lại chính pane.

## [14.0.0] - 2026-10-16

### Changed

- **BREAKING:** worktree `dev-k` / `devops` tạo trong `<ROOT>/.howl/.wt/<slug>-dev-k` / `<slug>-devops` thay vì ngang hàng project (`<repo>--dev-k` / `<repo>--devops`); Phase 0 thêm `.howl/.wt/` vào `info/exclude`.

## [13.0.0] - 2026-10-12

### Changed

- **BREAKING:** pane gốc (PM) và worker chạy claude, codex hoặc agy. Provider theo vai, thứ tự fallback (mặc định agy > codex > claude), account và model theo tier nằm ở `<ROOT>/.howl/herdr.yaml` (Phase 0 tạo mặc định, track git), thay `FLASH_MODEL` / `PRO_MODEL` / `OPUS_MODEL` / `AGY_ACCOUNTS` / `CLAUDE_ACCOUNTS`. Hết quota xoay account bằng `hag` / `hcx` / `hcc`; hết mọi account → provider kế.
- **BREAKING:** skill nạp native: bộ howls-team cài bằng `npx skills` (global hoặc project) cho cả ba provider, skill dự án `-x-` do pm-evolve sinh ở `.agents/skills` + symlink `.claude/skills`. Bỏ `skills.json` theo vai, `<TEAM>/home/`, `PLUGIN_ROOT_*`; mọi pane thấy skill của mọi vai, brief ghi đúng tên skill, `worker.md` cấm dùng skill vai khác. Phase 0 báo provider nào thiếu skill core kèm lệnh `npx skills add`.
- **BREAKING:** plan gate dựa trên file, không bật plan mode của provider (bỏ `shift+tab`): prompt "CHỈ lập plan" → file plan `STATUS: PLAN_READY` → "Plan duyệt".
- Nhãn pane `<role> - <provider> <model> - <account>`; bảng Panes thêm cột Provider.

### Added

- `references/providers.md`: cấu hình `.howl/herdr.yaml`, cờ khởi động, account, quota, fallback, nơi mỗi provider nạp skill (agy global qua `~/.gemini/config/skills.json`), cách chờ theo pane gốc.
- `scripts/wait_any.sh`: pane gốc codex / agy chờ worker bằng một lệnh chặn (trả về worker đầu tiên có `STATUS:` mới, bị `blocked` hoặc `idle` thiếu STATUS; hết giờ in `timeout`). Pane gốc claude giữ cách chờ bằng lệnh nền.

## [12.3.0] - 2026-10-12

### Changed

- agy nạp skill trực tiếp từ nơi cài, không chép vào `suite/` nữa: `skills.json` của từng vai trỏ thẳng vào plugin howls-* đang cài global (`installPath` trong `installed_plugins.json`, rồi `~/.claude/skills`, `~/.agents/skills`) và skill dự án `-x-` trong `<ROOT>/.claude/skills`, `<ROOT>/.agents/skills`. Bảng tên → thư mục ở `<TEAM>/skills.tsv`; dòng `file:` của brief lấy từ đây.
- Pane export `CLAUDE_PLUGIN_ROOT` theo plugin của vai (`PLUGIN_ROOT_<vai>` trong `team.env`) để script và `shared/` của skill chạy được trong agy.

### Removed

- Thư mục `<TEAM>/suite/` và placeholder `{{SUITE}}` của `worker.md`.

## [12.2.0] - 2026-10-12

### Added

- Worker agy tự nạp skill theo vai: Phase 0 sinh `<TEAM>/home/<vai>/.agents/skills.json` trỏ vào suite với `include_only` là tên chính xác các skill `<vai>-*` (kể cả override / custom của dự án); worktree dev / devops được chép file này khi tạo. agy thấy name + description của skill vai mình, kích hoạt theo tên, không thấy skill vai khác.

### Changed

- cwd của pane: `ba`, tester, review / docs của dev, release của devops chạy ở `<TEAM>/home/<vai>` (tester vẫn chỉ `--add-dir <ROOT>/.howl`; còn lại `--add-dir <ROOT>`); dev / devops code vẫn ở worktree. Pane chỉ được tái dùng khi cùng cwd.
- Dòng `Skill:` của brief ghi tên skill kèm đường dẫn file làm dự phòng; pane fallback claude đọc skill theo đường dẫn file.
- `/.agents/skills.json` được thêm vào `info/exclude`; dự án đã track file này thì không ghi đè.

## [12.1.0] - 2026-10-12

### Changed

- Pane được giữ ấm: brief xong thì pane ở lại `idle`, việc sau của cùng vai, cùng model (task kế, `FIX-NN` của task nó code, `RETEST-NN`, `REPORT`, `DOCS`) giao cho chính pane đó thay vì mở pane mới — bớt cold start (split, `hag`, `agent start`, đọc lại ngữ cảnh). Đóng pane khi vai hết việc trong run (`ba` sau Gate 1, còn lại cuối run).
- Plan gate theo tier: chỉ task `hard`, chạm schema / public API / dependency và `OPS-PIPE` phải qua plan mode; `T-nn` / `FIX-NN` tier `easy` / `medium` thực hiện ngay, gate là bước kiểm diff sau `DONE`.
- PM cập nhật `board.md` + ledger gộp trong một tool call mỗi sự kiện.

### Added

- Gợi ý Gate 1: run M chỉ ≤ 2 task code, không đổi schema / public API → đề xuất `tester: happy`.

## [12.0.1] - 2026-10-09

### Fixed

- `description` trong frontmatter `SKILL.md` đặt trong dấu nháy để YAML hợp lệ: cài được bằng `npx skills add` (trước báo `YAML parse error`).

## [12.0.0] - 2026-10-08

### Changed

- **BREAKING:** pm-herdr không còn định nghĩa vai và workflow riêng: vai lấy từ bảng `## Roles` + Dispatch table của `pm-orchestrate` (PM / BA / Dev / Tester / DevOps), workflow, gate, ledger lấy từ `flow.md` / `run-state.md`. pm-herdr chỉ là kênh thực thi bằng pane; bảng ngắn "bước flow.md → pane mở / brief / khi đóng" thay Phase 2–4.
- **BREAKING:** `executor: pm-herdr` được chọn ngay sau bước 0 và pm-herdr nhận mọi bước giao vai từ bước 1: BA có pane riêng (`BA-SRS`, `BA-DESIGN`), thêm brief `DOCS` (`dev-docs`) và `OPS-RELEASE` (`devops-release`, prod chỉ khi user xác nhận). Khối `### Return — herdr <slug>` giữ nguyên format.
- **BREAKING:** vòng đời pane: mở khi bước cần, đóng ngay khi vai xong nhiệm vụ và đã kiểm; việc sau của cùng vai (batch fix, retest, review) mở pane mới với brief tự đủ. Bỏ "dev idle chờ batch".
- **BREAKING:** nhãn pane đổi sang `<role> - <model> - <account>`; pane gốc `pm - <model claude> - <account hcc | default>`. Bảng Panes của `board.md` có cột `Pane ID · Nhãn · Vai · Model · Account · Trạng thái`.
- **BREAKING:** cross review là một pane `dev-k` khác người code chạy `dev-review` (thay vai `reviewer`).
- Cửa "làm PM" / "điều phối team" nạp `pm-orchestrate` với `executor: pm-herdr`; không có `pm-orchestrate` → chỉ hỗ trợ gọi thẳng dev.
- Khối Bash 0.2 sinh một file `<TEAM>/worker.md` thay 4 role card; brief thêm dòng "Ranh giới vai" và "Dự phòng".

### Added

- Cửa gọi thẳng dev ("dev làm X", "giao dev…"): không SRS + tier `hard` → chuyển cho `pm-orchestrate` chạy full workflow; còn lại hỏi user "Thêm tester song song?". Có tester: `TC-<slug>` từ SRS (không SRS → từ yêu cầu user, `source: request`) chạy song song dev; dev xong + merge → `RUN-<slug>` blackbox → bug → pane dev mới `FIX-NN` → `RETEST-NN`.

### Removed

- Battle review (Phase 1.5), vai `defender`, pane `battle (live)`, cấu hình `BATTLE_REVIEW`, `MAX_BATTLE_ROUNDS`, trường `battle:` trong khối `## Team`, mục Battle trong `templates.md` và `board.md`.
- Vai `reviewer`, bảng Team riêng, § Dự phòng (khi không có pm-orchestrate), `<TEAM>/plan.md`.
- `assets/roles/{common,dev,tester,reviewer,devops}.md` (thay bằng `assets/worker.md`; luật riêng từng vai do skill của vai đó lo).

## [11.0.0] - 2026-10-07

### Changed

- **BREAKING:** Phase 4 tự merge mọi nhánh `feat/<slug>-dev-k` / `feat/<slug>-devops` còn commit vào `feat/<slug>` (conflict hoặc test đỏ → abort, không dọn, báo user), rồi tự dọn theo herdr-ops.md mục 6: gỡ worktree (không `--force`), xoá nhánh phụ đã merge bằng `branch -d`. Trước đây chỉ dọn khi user yêu cầu. Vẫn không merge vào `<BASE>`, không push, không deploy prod.
- Khối Return mục **herdr** ghi thêm `worktree: removed n / kept n (lý do)` và nhánh phụ đã xoá.

### Added
- Role card tester: test web trên profile trống (Playwright `--isolated`), tự đăng nhập bằng `.howl/tester/.env` (howls-tester v3). Chưa có `.env` → `NEED_INPUT`, PM hỏi user tài khoản test rồi ghi file; đăng nhập lỗi / OTP / 2FA → `NEED_INPUT`, PM nhờ user đăng nhập tay.

## [10.0.0] - 2026-10-07

### Changed

- **BREAKING:** đổi tên skill `howls-herdr` → `pm-herdr` (plugin, repo và câu kích hoạt "howls-herdr" giữ nguyên). Bảng đổi tên skill được tham chiếu:

  | Cũ | Mới |
  |---|---|
  | `howls-herdr` (skill) | `pm-herdr` |
  | `pm-hub`, `pm-study` | `pm-orchestrate`, `pm-case-study` |
  | `ba-spec`, `dev-architecture` | `ba-srs`, `ba-design` |
  | `ba-test-cases`, `srs-checklist` | `tester-testcase` |
  | `dev-learn`, `dev-tdd`, `dev-debug`, `dev-verify` | `dev-codemap`, `dev-implement`, `dev-bugfix`, `dev-review` |
  | `run-checklist`, `bug-screenshot`, `test-report` | `tester-run`, `tester-evidence`, `tester-report` |

- **BREAKING:** pm-herdr thành kênh thực thi của `pm-orchestrate` trong bộ howls-team 5 vai: SRS + design từ `ba-srs` / `ba-design` (`.howl/ba/srs`, `.howl/ba/design`), task plan + ledger + Gate 1 / Gate 2 từ `pm-orchestrate`; PM không viết SRS, design, code, test, deploy. Hai cửa vào: pm-orchestrate giao (dòng `executor: pm-herdr` trong khối `## Team` của task plan, duyệt ở Gate 1) hoặc gọi trực tiếp (chạy bước 0–2 của pm-orchestrate trước). Hợp đồng chỉ nằm ở SKILL.md mục "Hợp đồng pm-orchestrate"; pm-herdr làm bước 3–4, ghi ledger (task, `## Features`, `## Batches`) và trả khối `### Return — herdr <slug>`.
- **BREAKING:** team mới: `dev-k` (worktree riêng, `dev-implement` mode `deferred` mặc định + gate C1 ≥ 90% trên file đã sửa, `dev-bugfix`), `reviewer` (dev khác, `dev-review`), `tester-k` theo module (blackbox, cwd `.howl`, chỉ đọc `.howl`, không đọc source; `tester-testcase`, `tester-run`, `tester-evidence`, `tester-report`), `devops` (worktree `<repo>--devops`; `devops-pipeline`, `devops-deploy`, `devops-monitor`, chỉ môi trường test). Bỏ worktree test và các brief `TEST-1` / `TEST-FULL` / `TEST-CHECKLIST` / `B-nn`.
- **BREAKING:** dev, tester, devops chạy song song; PM chuyển batch theo sự kiện: tester ghi batch bug `.howl/tester/batches/bug-NN.md` (PM cấp số) → PM kiểm → dev sở hữu module `dev-bugfix batch bug-NN` → batch fix `.howl/dev/fixes/fix-NN.md` (`answers: bug-NN`) → PM merge + deploy test → tester `retest`. Dev xong task thì giữ pane idle chờ batch, không nhận scope mới. Định dạng batch theo `handoff.md` của pm-orchestrate.
- **BREAKING:** model dev / tester / devops lấy Gemini mới nhất theo số version trong `agy models` (Gemini 4 có thì tự được chọn), không ghi cứng tên; giữ tầng độ khó (dễ flash, vừa pro, khó opus lập plan rồi pro code), tester flash, reviewer + devops pro, xoay account `hag` và fallback `claude` qua `hcc`. Tier lấy từ cột `Tier` của task plan. Bỏ cấu hình `TEST_LEVEL` (mức tester `happy|normal|carefully` từ Gate 1), thêm `MAX_PARALLEL_TESTERS`.
- **BREAKING:** mọi file của team ở `.howl/herdr/<slug>/` (exclude khỏi git); worker start với `--add-dir <ROOT>/.howl`.
- Review độc lập luôn bật; finding `block | should | nit` phân loại `patch | defer | reject | intent_gap | bad_spec` theo pm-orchestrate, vòng sửa theo fix-loop breaker (≤ 5 vòng).
- Battle review chạy sau Gate 1, tester công kích plan chỉ từ SRS / design / task plan; `REWORK` → về pm-orchestrate.

### Added

- Phase 0 chép SKILL.md các skill của vai (howls-ba / dev / tester / devops) và skill dự án `.claude/skills/<vai>-*` (override `<core>-x-*`, custom `<vai>-x-*`) vào `.howl/herdr/<slug>/suite/`; role card bảo worker đọc override trước.
- Role card `devops`; dòng nạp override của dự án (`.claude/skills/pm-herdr-x-*`).
- Pane `app (local)` chạy app khi DevOps tắt để tester có app chạy blackbox.
- Dự phòng khi chưa cài `pm-orchestrate`: SRS tối thiểu bởi subagent vai BA, task plan ở `<TEAM>/plan.md`, Gate 1 là một câu hỏi, tiến độ ở bảng Tasks của `board.md`.

### Removed

- Mẫu spec, tasks, bug `B-nn`, các brief REVIEW/TEST/battle viết đầy đủ và `summary.md` trong `references/templates.md` (thay bằng một mẫu brief chung + bảng ID theo vai).

## [9.1.0] - 2026-10-02

### Changed

- Chỉ brief có ghi code (`T-nn`, `B-nn`, `TEST-FULL`) qua plan mode; `REVIEW-*`, `TEST-1`, retest thực hiện ngay — bỏ một vòng plan + chờ PM duyệt cho việc chỉ-đọc.
- Plan của worker tối đa 30 dòng theo mẫu in sẵn trong role card, ghi thẳng vào `plans/<ID>.md` (không tạo implementation plan riêng); plan mode không chạy test/build/lint.
- Reviewer không chạy lại TEST_CMD / LINT_CMD / build (PM đã chạy sau merge), chỉ đọc diff và file liên quan.
- Brief thêm mục "Điểm vào" (file:symbol PM đã khảo sát) để worker khỏi dò lại codebase.

### Fixed

- Worker agy đọc cả skill `howls-herdr` của PM (SKILL.md, references) và plan/report của worker khác hay team khác: role card cấm đọc `.agents/`, `.claude/`, `.gemini/`, giới hạn file trong `.team`, bỏ chữ "Herdr" khỏi role card để agy không tự kích hoạt skill.

## [9.0.0] - 2026-10-01

### Changed

- **BREAKING:** cấu hình đổi `DEV_MODEL` / `HARD_MODEL` thành `FLASH_MODEL` (gemini `-flash-high` mới nhất), `PRO_MODEL` (gemini `-pro-high` mới nhất), `OPUS_MODEL` (opus); `team.env` + `config.md` ghi 3 model, model nào rỗng thì Phase 0 dừng.
- **BREAKING:** `tasks.md` ghi `model: easy | medium | hard` thay `default | hard`: easy (sửa nhỏ, cơ học) → `FLASH_MODEL`, medium (logic mới trong một module hoặc có khuôn mẫu) → `PRO_MODEL`.
- Task hard: `OPUS_MODEL` lập plan, PM duyệt xong thoát agent và start lại cùng pane bằng `PRO_MODEL` để code theo plan đã duyệt.
- `reviewer` chạy `PRO_MODEL`, `tester` chạy `FLASH_MODEL`, `defender` giữ opus.
- Nhãn pane worker kèm account: `<name> (agy:<acct> - <model>)` hoặc `<name> (claude:<acct> - <model>)`.

### Added

- Xoay account agy bằng `hag`: chọn account còn quota của nhóm model trước khi mở pane (`eval "$(hag env <acct>)"`); hết quota giữa chừng thì đổi account kế, start lại cùng model, làm tiếp trên worktree hiện tại (herdr-ops.md mục 7). Cấu hình `AGY_ACCOUNTS`.
- Fallback claude qua `hcc` khi mọi account agy hết quota: worker chạy `claude` (plan task hard / defender dùng opus, còn lại sonnet); claude cũng hết thì PM dừng và báo giờ reset sớm nhất. Cấu hình `CLAUDE_ACCOUNTS`.
- Cột Account trong bảng Panes của `board.md`; mọi lần đổi account ghi vào `## Decisions`.

## [8.0.1] - 2026-09-24

### Changed

- Chuyển sang repo riêng `howls-skills/howls-herdr` (giữ lịch sử, tag đổi thành `vX.Y.Z`). Lệnh cài: marketplace `howls-skills/howls-skills`, hoặc `npx skills add` thẳng repo này.

## [8.0.0] - 2026-09-24

Skill chạy quá lâu (2 worker claude qua plan mode, PM chặn foreground chờ từng agent, 3 gate, review/test bắt buộc chờ) → v8 chỉ giữ claude ở pane PM, mọi worker là agy, PM chờ theo sự kiện thay vì polling.

### Changed

- **BREAKING:** đổi team. Claude ở pane gốc kiêm PM + BA, tự viết `spec.md`, `design.md`, `tasks.md`. Worker còn lại đều chạy `agy` bypass quyền: `dev-N` (dev, chạy song song), `tester`, `reviewer` (review độc lập), `defender` (bảo vệ plan ở battle review). Bỏ `ba`, `senior`, `middle`.
- **BREAKING:** cấu hình bỏ `BA_ARGS`, `SENIOR_ARGS`, `MIDDLE_ARGS`, `TESTER_ARGS`, `WAIT_MS`, `REQUIRE_DESIGN_APPROVAL`, `MAX_REVIEW_ROUNDS`; thêm `DEV_MODEL`, `HARD_MODEL`, `MAX_PARALLEL_DEVS`, `TEST_LEVEL`, `INDEPENDENT_REVIEW`, `MAX_PLAN_ROUNDS`, `AGENT_TIMEOUT_MS`.
- **BREAKING:** nhãn pane đổi từ `<tên agent> (<provider>)` sang `<role> (<provider> - <model>)`, vd `pm (claude - opus)`, `dev-1 (agy - gemini-3.8-flash-high)`. Pane gốc cũng được đổi nhãn.
- **BREAKING:** 3 gate → 2 gate: G1 duyệt spec + plan, G2 nghiệm thu. Quy trình còn Phase 0–4 (0 khởi tạo, 1 spec + plan, 1.5 battle, 2 build, 2b review độc lập, 3 test, 3b sửa lỗi, 4 hoàn tất).
- **BREAKING:** battle review chuyển lên trước G1 (Phase 1.5), vai đổi: `defender` (agy, `HARD_MODEL`) bảo vệ + phản biện plan thay `senior`, `tester` vẫn công kích; `REWORK` thì PM tự sửa `design.md` / `tasks.md`.
- **BREAKING:** worker agy luôn plan trước: PM chuyển sang plan mode bằng `shift+tab`, worker ghi `plans/<ID>.md` với `STATUS: PLAN_READY` rồi dừng, PM duyệt mới cho làm (thay cho worker agy làm ngay).
- PM tự merge nhánh `feat/<slug>-dev-N` vào `feat/<slug>` sau khi kiểm diff + test (không còn `senior` review/merge).
- Worktree: bỏ `<repo>--middle`; Phase 0 chỉ tạo `<repo>--test`, worktree `<repo>--dev-N` tạo lúc mở pane dev.

### Added

- Dev song song: task cùng wave, không chung file → mỗi task một pane `dev-N` + worktree riêng, tối đa `MAX_PARALLEL_DEVS` (mặc định 3). Task `model: hard` chạy `HARD_MODEL`.
- Gate plan dựa trên file `<TEAM>/plans/<ID>.md` + `STATUS: PLAN_READY`, không phụ thuộc hộp thoại của agent; sửa plan tối đa `MAX_PLAN_ROUNDS` vòng rồi hỏi user.
- Chờ theo sự kiện: `herdr agent prompt … --wait --timeout <AGENT_TIMEOUT_MS>` chạy nền, harness báo PM khi worker dừng; không polling, không `sleep`. Hết timeout (mặc định 20 phút) PM mới chủ động kiểm, 2 lần liên tiếp thì báo user.
- Phase 0 hỏi user mức test `TEST_LEVEL`: basic (mặc định — TEST_CMD + LINT_CMD + smoke theo AC, PM chờ) hoặc full (thêm test plan, e2e, regression — chạy nền, PM không chờ).
- Review độc lập tuỳ chọn (`INDEPENDENT_REVIEW`): `reviewer` agy review diff từng task sau khi merge, chạy nền, không chặn PM; finding critical/major → task `B-nn`.
- Model tự chọn qua `agy models`: `DEV_MODEL` = gemini `-high` mới nhất, `HARD_MODEL` = opus; ghi vào `team.env` + `config.md`, user ghi đè được.
- Worker start với `--add-dir <TEAM>` để đọc/ghi thư mục team từ worktree riêng.
- `summary.md` ghi rõ tác vụ nền (review, test full) còn đang chạy ở G2; finding về sau được báo user ngay.

### Removed

- Role card `ba.md`, `senior.md`, `middle.md`; thêm `dev.md`, `reviewer.md`.
- Worker claude và cơ chế duyệt plan qua hộp thoại claude (phương án bypass permissions / auto-accept edits).

## [7.0.0] - 2026-09-23

### Changed

- **BREAKING:** đổi tên skill/plugin/thư mục `howls-herder` → `howls-herdr`. Slash command mới `/howls-herdr`; cài bằng `claude plugin install howls-herdr@howls-skills` hoặc `npx skills add … -s howls-herdr`. Gỡ bản cũ: `claude plugin uninstall howls-herder@howls-skills`. Tag release từ nay là `howls-herdr-v<version>`.
- Trigger: thêm "howls-herdr", vẫn nhận "howls-herder" cho quen tay; bỏ "herder helper".

## [6.1.0] - 2026-09-23

### Added

- Battle review (Phase 2.5) chạy theo lượt thay vì hai bản độc lập: sau khi `tester` công kích, `senior` phản biện từng `A-n` (brief `BR-nn-rebut`, output `battle/BR-nn-rebut.md`) trước khi PM ra phán quyết — vẫn cấm sửa design ở bước này.
- Pane `battle (live)`: mở cùng lúc pane `tester` ở Phase 2.5, chạy `tail -F <TEAM>/battle/log.md` (không chạy agent). PM append transcript sau mỗi lượt (giao brief, defend/attack/rebut xong, phán quyết) nên user xem được diễn biến battle review theo thời gian thực. Đóng cùng lúc pane `tester`; `log.md` giữ lại làm biên bản.

### Changed

- Mẫu phán quyết `BR-nn.md` thêm cột "Senior" (ĐỒNG Ý | PHẢN BÁC) và link tới `battle/BR-nn-rebut.md`.
- `SKILL.md` Phase 2.5, bảng Vòng đời pane; `references/templates.md`; `assets/roles/senior.md`; `README.md` cập nhật theo flow lượt + pane live mới.

## [6.0.0] - 2026-09-23

### Changed

- **Không tương thích ngược:** worker `claude` (`ba`, `senior`) start thêm `--allow-dangerously-skip-permissions` cùng `--permission-mode plan`. Mỗi brief vẫn qua plan mode → PM duyệt, nhưng PM duyệt bằng phương án "bypass permissions" thay vì "auto-accept edits" — worker thực hiện brief không còn hộp thoại quyền nào chặn. Không thấy phương án bypass trên màn hình (alias shell ghi đè flag, CLI cũ) → PM fallback "auto-accept edits" và ghi chú vào board.
- Sau khi duyệt bypass, cả 4 vai (`ba`, `senior`, `middle`, `tester`) đều không còn hộp thoại quyền chặn lệnh: bước kiểm `git status --short` + `git diff --stat` sau mỗi brief — trước đây chỉ áp cho worker `agy` — nay áp cho cả worker `claude`.
- `references/herdr-ops.md` mục 4, mục 5; `SKILL.md` mục 1, nguyên tắc 9; `references/templates.md` dòng "Quy trình"; `assets/roles/common.md`; `README.md` cập nhật theo hành vi mới.

## [5.0.0] - 2026-09-22

### Changed

- **Không tương thích ngược:** đổi tên package, plugin và skill `howls-herder-helper` → `howls-herder`. Lệnh gọi thành `/howls-herder`; cài bằng `claude plugin install howls-herder@howls-skills` hoặc `npx skills add … -s howls-herder`. Ai đã cài tên cũ: gỡ `howls-herder-helper` rồi cài lại tên mới — kể cả bản cài trong `.agents/skills/` và symlink `.claude/skills/` của từng project. Thư mục package đổi từ `howls-herder-helper/` sang `howls-herder/`, nên mọi đường dẫn trỏ thẳng vào package đều phải sửa.
- `description` giữ nguyên các cụm kích hoạt cũ ("herder helper", "herder pm", "làm PM", "điều phối team", "chạy team herdr") nên gọi tự nhiên bằng tên cũ vẫn trúng skill; chỉ lệnh slash và tên khi cài là đổi.
- Tag release đổi tiền tố: `howls-herder-v<version>` (trước là `howls-herder-helper-v<version>`).

### Added

- **Battle review (Phase 2.5, tuỳ chọn)** — một vòng review đối kháng chèn sau khi `senior` viết xong design, **trước** GATE G2: `senior` bảo vệ design của chính mình (`battle/BR-nn-defend.md`), `tester` công kích (`battle/BR-nn-attack.md`, mỗi luận điểm một mục `A-n` gồm vấn đề · kịch bản hỏng cụ thể · mức critical/major/minor · đề xuất), PM đối chiếu và ra phán quyết (`battle/BR-nn.md`, dòng cuối `VERDICT: ACCEPT | REWORK`). Ở bước này cả hai vai bị cấm sửa code và sửa design. Mục đích: bắt lỗi kiến trúc lúc còn là văn bản thay vì phát hiện ở Phase 4.
- Hai khoá cấu hình: `BATTLE_REVIEW` (`auto` mặc định | `yes` | `no`) và `MAX_BATTLE_ROUNDS` (mặc định `1`). Với `auto`, PM đối chiếu ngưỡng — đạt ≥ 2 trong 4 điều kiện (≥ 6 task hoặc ≥ 3 wave; đổi schema DB / public API / thêm dependency; chạm ≥ 10 file hoặc nhiều package; user mô tả yêu cầu lớn hoặc rủi ro cao) thì hỏi user một câu có/không.
- Thư mục `<TEAM>/battle/` được tạo sẵn ở Phase 0.2; mẫu brief `BR-nn-defend` / `BR-nn-attack` và mẫu phán quyết `BR-nn.md` trong `references/templates.md`; `board.md` thêm mục `## Battle`.
- Role card: `senior` có nhiệm vụ bảo vệ design và sửa design theo các `A-n` được ACCEPT khi verdict là `REWORK`; `tester` có nhiệm vụ công kích design kèm lệnh cấm sửa code và design ở bước đó.
- Vòng đời pane: `tester` mở sớm ở Phase 2.5 khi chạy battle review, đóng sau khi PM viết xong `BR-nn.md`, mở lại ở Phase 3 cho test plan.

## [4.0.0] - 2026-09-21

### Changed

- **Không tương thích ngược:** worker `agy` (`middle`, `tester`) khởi động với `--dangerously-skip-permissions` thay cho `--mode plan`: không lập plan chờ PM duyệt, không hỏi quyền, nhận brief là làm ngay. Flag được truyền trực tiếp qua `herdr agent start`, không phụ thuộc alias shell. Worker `claude` (`ba`, `senior`) giữ nguyên plan mode và chính sách duyệt quyền.
- Không ghép `--mode plan` với flag bypass cho agy: agy tự duyệt plan của chính nó nên gate không có tác dụng. PM kiểm dòng trạng thái của pane agy không ghi `plan`.
- Thay cho gate plan và hộp thoại quyền của agy: PM kiểm `git status --short` + `git diff --stat` của worktree sau mỗi brief của worker agy (herdr-ops.md mục 4); role card chung cấm rõ gọi mạng, xoá hàng loạt, đụng secrets / `.env` / DB thật, sửa lockfile — cần thì dừng với `STATUS: NEED_INPUT`.
- Dòng "Quy trình" trong mẫu brief phân biệt worker claude (plan → duyệt → làm) và worker agy (làm ngay).

## [3.0.0] - 2026-09-21

### Changed

- **Không tương thích ngược:** PM không còn dựng sẵn cả team ở Phase 0 (bỏ lưới 2×2, bỏ bước khởi động + onboard 4 agent). Pane của từng vai mở theo nhu cầu bằng công thức "Mở pane cho một vai" (SKILL.md mục 0.4) và đóng ngay khi task của vai đó hoàn thành (report đã kiểm, review pass, nhánh đã merge); tới G3 mọi pane team đã đóng.
- **Không tương thích ngược:** `team.env` không còn `P_BA` / `P_SENIOR` / `P_MIDDLE` / `P_TESTER`; pane ID tra ở bảng `## Panes` mới của `board.md`.
- **Không tương thích ngược:** worker luôn chạy plan mode trước khi làm. Agent khởi động với `--permission-mode plan` (claude) / `--mode plan` (agy); mỗi brief: worker trình plan → PM duyệt theo tiêu chí → thực hiện. PM kiểm chỉ báo plan mode trên màn hình và dùng `shift+tab` để đưa worker về plan mode (kể cả khi alias shell ghi đè flag); không bao giờ chọn phương án bật `bypass permissions`.
- Onboard (đọc role card) gộp vào prompt giao brief đầu tiên của mỗi pane.
- `references/herdr-ops.md`: thêm mục 4 "Plan mode của worker"; chính sách duyệt quyền thành mục 5, dọn dẹp thành mục 6.

### Added

- Pane được đặt nhãn `<tên agent> (<provider>)` ngay khi tạo (vd `ba (claude)`, `middle (agy)`).
- Bảng "Vòng đời pane" trong SKILL.md và README; dòng "Quy trình" trong mẫu brief; role card chung nhắc worker về plan mode và việc pane bị đóng khi xong task.

## [2.0.1] - 2026-09-21

### Added

- `README.md` cho người dùng: tổng quan team và quy trình Phase 0–5 với 3 gate, bảng so sánh với skill `herdr` gốc, yêu cầu, cài đặt, cách dùng, bảng cấu hình, cấu trúc thư mục `.team/<slug>/`, chính sách an toàn và dọn dẹp. Hành vi skill không đổi.

## [2.0.0] - 2026-09-21

### Changed

- **Không tương thích ngược:** đổi tên package, plugin và skill `howls-herder-pm` → `howls-herder-helper`. Lệnh gọi thành `/howls-herder-helper`; cài bằng `claude plugin install howls-herder-helper@howls-skills` hoặc `npx skills add … -s howls-herder-helper`. Ai đã cài tên cũ: gỡ `howls-herder-pm` rồi cài lại tên mới. Nội dung và hành vi skill không đổi.
- Thêm cụm kích hoạt "herder helper" vào mô tả skill (vẫn giữ "herder pm").

## [1.0.0] - 2026-09-21

### Added

- Skill `howls-herder-pm`: Claude làm PM điều phối team 4 agent qua Herdr — `ba` + `senior` (claude), `middle` + `tester` (agy), mỗi agent một pane, middle và tester có worktree riêng; quy trình Phase 0–5 (khởi tạo → spec → design → build + review → test + sửa lỗi → hoàn tất) với 3 gate duyệt G1/G2/G3.
- `assets/roles/`: role card tách theo từng vai (`common`, `ba`, `senior`, `middle`, `tester`); khối lệnh Phase 0.2 sinh role card bằng `sed`, PM không phải chép tay.
- `references/herdr-ops.md`: lệnh chuẩn, chờ và chạy song song, xử lý sự cố, chính sách duyệt quyền thay user, quy trình dọn dẹp (chỉ khi user yêu cầu).
- `references/templates.md`: mẫu brief, `config.md`, `board.md`.
- Phase 0.1 phát hiện phiên cũ (`.team/<slug>/board.md`) để tiếp tục, và dừng khi nhánh `feat/<slug>*` hoặc thư mục worktree đã tồn tại.
- Pane team xếp lưới 2×2 bên phải pane PM, mở thẳng đúng thư mục làm việc (`pane split --cwd`).
- `TEST_CMD` / `LINT_CMD` / `DOC_LANG` nằm ở `<TEAM>/config.md`; đổi giá trị không cần sinh lại role card.
