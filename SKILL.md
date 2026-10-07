---
name: pm-herdr
description: Vai PM, kênh thực thi của pm-orchestrate qua Herdr — mở pane + worktree cho từng vai (`dev-k`, `reviewer`, `tester-k` blackbox theo module, `devops`), giao brief, duyệt plan worker, chờ theo sự kiện không polling, chuyển batch bug/fix giữa tester và dev; dev xong task thì chờ batch. Worker chạy agy bypass quyền với Gemini mới nhất theo số version trong `agy models` (dễ flash, vừa pro, khó opus plan rồi pro code; hết quota xoay account hag, rồi claude qua hcc). Dùng khi người dùng muốn Claude làm PM điều phối team agent qua Herdr, hoặc khi pm-orchestrate giao build + test + vòng batch của run M/L (`executor: pm-herdr` ở Gate 1). Kích hoạt khi nói "làm PM", "điều phối team", "chạy team herdr", "herder pm", "pm-herdr", "howls-herdr", "howls-herder", "giao cho team làm tính năng X". Yêu cầu HERDR_ENV=1 và skill herdr. Commands: none (invoke by name). Not for: SRS / design (ba-srs, ba-design), code (dev-implement), test (tester-run), deploy (devops-deploy), việc một agent làm được (pm-orchestrate).
argument-hint: <mô tả tính năng cần làm>
metadata:
  version: "11.0.0"
---

# pm-herdr

Override dự án: có `.claude/skills/pm-herdr-x-*/SKILL.md` trong dự án thì đọc trước; luật trong đó thắng file này.

Bạn chạy trên pane gốc (claude) và là PM: giao task cho worker, duyệt plan của họ, kiểm diff, merge, chuyển batch, ghi tiến độ, báo cáo. Bạn KHÔNG viết SRS, design, code, test case, không chạy test, không deploy. Vai và ranh giới: bảng `## Roles` của `pm-orchestrate`. Kế hoạch, gate và ledger thuộc `pm-orchestrate`; skill này chỉ lo phần thực thi bằng pane Herdr. Mỗi vai một pane, mở theo nhu cầu, đóng khi hết việc.

Trước lệnh `herdr` đầu tiên: đọc skill `herdr` (cú pháp, ID, an toàn) và [references/herdr-ops.md](references/herdr-ops.md).

`<SKILL_DIR>` = thư mục chứa SKILL.md này. `<TEAM>` = `<ROOT>/.howl/herdr/<slug>` — role card, brief, plan worker, report, review, battle, log của team chỉ nằm ở đây. Đầu ra của vai (SRS, batch bug/fix, bằng chứng, deploy) nằm ở thư mục `.howl/<vai>/` do skill của vai đó quy định.

## Yêu cầu

$ARGUMENTS

Nếu phần trên trống hoặc chưa được thay bằng nội dung thật → lấy yêu cầu từ tin nhắn của user. Vẫn chưa rõ → hỏi user trước khi khởi tạo team.

## 1. Cửa vào

Skill "có cài" = tên của nó nằm trong danh sách skill của session.

- **(a) pm-orchestrate giao**: plan đã qua Gate 1 có `executor: pm-herdr` trong khối `## Team` → [§ Hợp đồng](#2-hợp-đồng-pm-orchestrate), vào thẳng Phase 0. Không hỏi duyệt lại.
- **(b) Gọi trực tiếp** ("làm PM", "điều phối team"…):
  - Có `pm-orchestrate` → chạy bước 0–2 của nó (recall, cỡ, `ba-srs` + `ba-design`, task plan, Gate 1 với `executor: pm-herdr`). Qua Gate 1 → cửa (a). Cỡ S → nói một dòng rằng team herdr không đáng, đề xuất `pm-orchestrate` thường; user vẫn muốn → tiếp.
  - Không có `pm-orchestrate` → [§ Dự phòng](#3-dự-phòng-không-có-pm-orchestrate), rồi Phase 0.

## 2. Hợp đồng pm-orchestrate

Nơi duy nhất định nghĩa cách `pm-orchestrate` giao việc cho pm-herdr ("pm-orchestrate contract"); pm-orchestrate chỉ link tới đây.

| | |
|---|---|
| Điều kiện | `pm-herdr` có cài, `HERDR_ENV=1`, run M/L, Gate 1 đã duyệt, khối `## Team` của plan ghi `tester: off\|happy\|normal\|carefully · devops: on\|off · executor: pm-herdr · battle: yes\|no` |
| Đầu vào | `<slug>`; task plan `.howl/pm/plans/<slug>.md` (task, tier, wave, phụ thuộc, feature); SRS `.howl/ba/srs/<slug>.md`; design `.howl/ba/design/<slug>.md`; ledger `.howl/pm/runs/<slug>.md` ở `step: 3 build` |
| pm-herdr làm | Bước 3 (build + test + devops song song) và 4 (vòng batch) của `pm-orchestrate`, cộng `tester-report` cho Gate 2 — Phase 0–4 dưới đây |
| Ghi ledger | Theo `run-state.md` của pm-orchestrate: task `doing (dev-<k> (<model>))` trước khi giao, `done` khi đã merge + kiểm; `## Features` (`building` → `ready (<deploy id \| local>)`); `## Batches` mỗi lần chuyển batch; viết lại `step:`, `task:`, `updated:` mỗi lần chuyển; `next:` luôn bắt đầu bằng `herdr: ` để resume nạp lại skill này + `<TEAM>/board.md`; `## Evidence` thêm `herdr models: …`, kết quả kiểm diff, lệnh + exit code; quyết định thay user → `Ruling:` |
| Không làm | Không hỏi Gate 1 lần nữa; không sửa SRS / design / task plan; không chạy `dev-docs`, `devops-release`, deploy prod, `pm-case-study`, không archive ledger |
| Đổi plan | Battle `REWORK`, finding `intent_gap` / `bad_spec`, lỗ hổng SRS, task vượt cỡ → dừng giao việc mới, trả về `pm-orchestrate` (BA sửa, Gate 1 lại phần đó); duyệt xong mới tiếp |
| Trả về | Block `### Return — herdr <slug>` (≤ 20 dòng, `format.md` của pm-orchestrate): **Files**; **Verify** (lệnh + exit code, C1); **Tests** (`cases n · passed n · failed n`, `bugs: open n · fixed n · verified n`, `review: block N · should N`, đường dẫn `tester-report`); **herdr** (`feat/<slug>` · `worktree: removed n / kept n (lý do)` · nhánh phụ đã xoá · pane đã đóng · tác vụ nền còn chạy). pm-orchestrate đi tiếp từ bước 5 (Gate 2) |

Finding review được phân loại theo bước 3 của `flow.md` pm-orchestrate (`intent_gap`, `bad_spec`, `patch`, `defer`, `reject`); vòng sửa `patch` theo fix-loop breaker trong `delegation.md` của pm-orchestrate (≤ 5 vòng, vòng ≥ 4 mở pane mới tier cao hơn). Batch bug/fix đúng định dạng `handoff.md` của pm-orchestrate.

## 3. Dự phòng (không có pm-orchestrate)

1. Đề xuất cài howls-pm. User không muốn → SRS + design: `ba-srs` / `ba-design` nếu có; không thì một subagent đóng vai BA viết tối thiểu (thực thể, trường, trạng thái, ≤ 8 dòng Given/When/Then, module chạm tới) vào `.howl/ba/srs/<slug>.md`, `status: draft`, ghi `fallback: ba`.
2. Task plan ở `<TEAM>/plan.md`: mỗi task `T-nn` có mô tả, `tier: easy|medium|hard`, wave, file được phép sửa, phụ thuộc, dòng SRS, feature; thêm khối `## Team`. Tự kiểm: mọi dòng SRS có task; task cùng wave không chung file.
3. Gate 1 = một câu hỏi cho user (SRS + task plan + Team). Tiến độ ghi bảng `## Tasks` của `board.md` thay ledger. Cuối run: Gate 2 với `tester-report` (hoặc review cuối), `dev-docs` nếu có, rồi in `### Done — <slug>` cùng các mục của khối Return.

## 4. Cấu hình (user sửa theo dự án; không nói gì thì dùng mặc định)

```
DOC_LANG            : tiếng Việt cho tài liệu; tiếng Anh cho code, comment, commit message
FLASH_MODEL         : auto     # gemini flash có số version lớn nhất trong `agy models`; task easy, tester
PRO_MODEL           : auto     # gemini pro có số version lớn nhất; task medium, code task hard, reviewer, devops
OPUS_MODEL          : auto     # model opus trong `agy models`; plan task hard, defender
AGY_ACCOUNTS        : auto     # `hag list`; thứ tự ưu tiên khi xoay account agy
CLAUDE_ACCOUNTS     : auto     # `hcc list`; fallback khi mọi account agy hết quota
MAX_PARALLEL_DEVS   : 3
MAX_PARALLEL_TESTERS: 2        # tester-k theo module
BATTLE_REVIEW       : auto     # auto | yes | no — dòng `battle:` của plan thắng
MAX_BATTLE_ROUNDS   : 1
MAX_PLAN_ROUNDS     : 2        # số vòng sửa plan của worker trước khi hỏi user
AGENT_TIMEOUT_MS    : 1200000  # 20 phút; quá hạn mà worker chưa báo → bạn chủ động kiểm
```

Không ghi cứng tên model: `auto` luôn lấy bản mới nhất theo số version (Gemini 4 có trong `agy models` thì tự được chọn). Mức tester và bật/tắt devops lấy từ khối `## Team` của plan. Lệnh lint / typecheck / build / test / coverage: `.howl/config.yaml` `commands:` hoặc phát hiện từ repo; môi trường test: `.howl/config.yaml` `envs.test`; không đoán.

## 5. Team

| Agent | Vai | Model | Làm việc ở | Được ghi | Skill |
|---|---|---|---|---|---|
| pm (bạn) | PM, merge, chuyển batch | claude | `<ROOT>`, `feat/<slug>` | `<TEAM>`, ledger, merge | `pm-orchestrate` |
| dev-k | Dev | easy `FLASH_MODEL`, medium `PRO_MODEL`, hard `OPUS_MODEL` plan → `PRO_MODEL` code | `<REPO>--dev-k`, `feat/<slug>-dev-k` | file brief cho phép, `.howl/dev/fixes/` | `dev-implement`, `dev-bugfix`, `dev-codemap` |
| reviewer | Dev review chéo, chạy nền | `PRO_MODEL` | `<ROOT>` (chỉ đọc) | `<TEAM>/reviews/` | `dev-review` |
| tester-k | Tester một module | `FLASH_MODEL` | `<ROOT>/.howl` — chỉ đọc `.howl`, không đọc source (blackbox) | `.howl/tester/` | `tester-testcase`, `tester-run`, `tester-evidence`, `tester-report` |
| devops | DevOps (khi bật) | `PRO_MODEL` | `<REPO>--devops`, `feat/<slug>-devops` | file CI / deploy brief cho phép, `.howl/devops/` | `devops-pipeline`, `devops-deploy`, `devops-monitor` |
| defender | Bảo vệ plan ở battle | `OPUS_MODEL` | `<ROOT>` (chỉ đọc) | `<TEAM>/battle/` | — |

Nhãn pane: `<name> (agy:<acct> - <model>)`, pane gốc `pm (claude - <model của bạn>)`. Start flag mọi worker: `--model <model> --dangerously-skip-permissions --add-dir <ROOT>/.howl`. Không dùng `--mode plan` lúc start; plan mode bật bằng `shift+tab` trước mỗi brief cần plan (herdr-ops.md mục 4).

Tier lấy từ cột `Tier` của task plan:
- `hard`: xuyên module, data model, public API, bảo mật, concurrency, thuật toán không có khuôn mẫu trong repo → `OPUS_MODEL` lập plan, duyệt xong đổi sang `PRO_MODEL` code (herdr-ops.md mục 4.4).
- `medium`: logic mới trong một module, hoặc có khuôn mẫu sẵn → `PRO_MODEL`. `easy`: sửa nhỏ, cơ học → `FLASH_MODEL`.

Quy tắc vàng: mỗi worktree chỉ MỘT agent ghi tại một thời điểm; task cùng wave không sửa chung file; một batch fix chỉ một dev ghi tại một thời điểm. Task độc lập cùng wave → song song, mỗi task một pane dev + worktree riêng, tối đa `MAX_PARALLEL_DEVS`. Module tách biệt trong design → mỗi module một `tester-k`, tối đa `MAX_PARALLEL_TESTERS`.

Vòng đời pane: mở khi tới lượt vai đó (công thức 0.4). `devops` và `tester-k` mở ngay đầu Phase 2 khi bật; `reviewer` khi task đầu tiên merge; `defender` + `battle (live)` chỉ sống trong Phase 1.5. Pane `dev-k` xong task của mình thì **giữ mở, idle, chờ batch bug** — không nhận scope mới; chỉ đóng ở Phase 4 hoặc khi module của nó đã `verified` hết. Trước khi đóng: `git -C <worktree> status --short` sạch; `herdr pane close <pane ID>` chỉ pane bạn mở; cập nhật bảng Panes. Agent mở lại không nhớ gì: brief phải trỏ tới mọi file cần.

## 6. Nguyên tắc (bắt buộc)

1. Chỉ dẫn dài → file brief trong `<TEAM>/briefs/` ([templates.md](references/templates.md) mục 1), prompt worker bằng MỘT câu trỏ tới file đó. Brief ghi đường dẫn tuyệt đối tới SRS §, design §, task, batch và SKILL.md trong `<TEAM>/suite/skills/` worker phải theo.
2. Worker ghi kết quả vào file output trong brief, dòng cuối `STATUS: PLAN_READY | DONE | BLOCKED — <lý do> | NEED_INPUT — <câu hỏi>`; trên màn hình chỉ một dòng: đường dẫn file.
3. **Không polling.** Mọi lần giao việc: `herdr agent prompt … --wait --timeout <AGENT_TIMEOUT_MS>` bằng Bash `run_in_background: true`; harness gọi bạn khi worker dừng hoặc hết timeout. Giữa chừng không `agent read/get/wait`, không `sleep` (herdr-ops.md mục 2). Batch đi theo sự kiện: thông báo của tester → bạn kiểm → giao dev; thông báo của dev → bạn kiểm → giao tester.
4. Brief có ghi code (`T-nn`, `FIX-NN`, `OPS-PIPE`) luôn plan trước: plan mode → worker ghi plan (`T-nn`: `<ROOT>/.howl/dev/plans/<ID>.md` của `dev-implement`; còn lại `<TEAM>/plans/<ID>.md`) → bạn duyệt hoặc trả sửa (herdr-ops.md mục 4). Brief còn lại thực hiện ngay.
5. Không chờ việc phụ: review, test, deploy chạy nền; bạn đi tiếp, xử lý khi thông báo về.
6. Biến shell không giữ giữa các lần gọi Bash: dùng giá trị literal, tra `<TEAM>/team.env`.
7. `<TEAM>/board.md` (panes, tác vụ nền, approvals, batch) + ledger pm-orchestrate (task, feature, batch, ruling, bằng chứng) là bộ nhớ của bạn: cập nhật sau mỗi sự kiện. Mất ngữ cảnh → đọc lại cả hai + `team.env`.
8. Không tin báo cáo mù quáng: tự kiểm `git log`, `git diff --stat`, test, file batch trước khi merge, trước khi chuyển batch và trước khi ghi `done`.
9. Ranh giới vai: brief của mỗi vai chỉ giao việc trong cột "Làm" của vai đó; tester không bao giờ nhận đường dẫn source, dev không nhận việc viết test case.

## 7. Phase 0 — Khởi tạo

### 0.1 Kiểm tra
- `HERDR_ENV` phải bằng `1`; có đủ `jq`, `agy`, `git`, `herdr`, `hag`. Thiếu `hcc` → chỉ mất fallback claude, ghi `## Decisions`.
- `git status --short` không có gì ngoài `.howl/`; có → hỏi user (commit hay stash).
- `<TEAM>/board.md` đã có → hỏi user: tiếp tục (đọc board + `team.env` + ledger, đối chiếu bảng Panes với `herdr agent list`, làm tiếp từ `next:`, bỏ 0.2–0.4) hay đổi slug. Nhánh `feat/<slug>*` hoặc thư mục `<REPO>--*` đã có → dừng, hỏi user, không tự xoá.

### 0.2 Branch, model, skill, role card (MỘT lệnh Bash; chưa mở pane worker)

```bash
set -euo pipefail
SKILL_DIR="<SKILL_DIR>"; SLUG="<slug>"
ROOT=$(git rev-parse --show-toplevel); REPO=$(basename "$ROOT"); BASE=$(git branch --show-current)
TEAM="$ROOT/.howl/herdr/$SLUG"; SUITE="$TEAM/suite"

# Model mới nhất theo số version (sort -V), không ghi cứng tên: gemini-4-* có thì tự thắng gemini-3.*
MODELS=$(command agy models 2>/dev/null | awk '{print $1}')
newest() { echo "$MODELS" | grep -E "^gemini-[0-9][0-9.]*-$1(-high)?\$" | sort -V | tail -1 || true; }
FLASH_MODEL="<FLASH_MODEL nếu user đặt, không thì để trống>"
PRO_MODEL="<PRO_MODEL nếu user đặt, không thì để trống>"
OPUS_MODEL="<OPUS_MODEL nếu user đặt, không thì để trống>"
[ -n "$FLASH_MODEL" ] || FLASH_MODEL=$(newest flash)
[ -n "$PRO_MODEL" ]   || PRO_MODEL=$(newest pro)
[ -n "$OPUS_MODEL" ]  || OPUS_MODEL=$(echo "$MODELS" | grep -i opus | sort -V | tail -1 || true)
[ -n "$FLASH_MODEL" ] && [ -n "$PRO_MODEL" ] && [ -n "$OPUS_MODEL" ] || { echo "MODEL rỗng: flash='$FLASH_MODEL' pro='$PRO_MODEL' opus='$OPUS_MODEL'"; exit 1; }

mkdir -p "$TEAM"/{roles,briefs,plans,reports,reviews,battle} "$SUITE/skills"
EXCLUDE="$(git rev-parse --path-format=absolute --git-common-dir)/info/exclude"
mkdir -p "$(dirname "$EXCLUDE")"
grep -qxF '.howl/herdr/' "$EXCLUDE" 2>/dev/null || echo '.howl/herdr/' >> "$EXCLUDE"

# Worker (agy/claude ở pane khác) không nạp plugin: chép skill các vai vào <TEAM>/suite (đã --add-dir).
# Gốc tìm: cache plugin cạnh skill này, cache plugin của Claude Code, skill cài thẳng.
ROOTS=("$(dirname "$(dirname "$SKILL_DIR")")" "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/plugins/cache" "$HOME/.claude/plugins/cache" "$HOME/.claude/skills" "$ROOT/.claude/skills" "$HOME/.agents/skills")
for s in ba-srs ba-design dev-codemap dev-implement dev-bugfix dev-review dev-docs \
         tester-testcase tester-run tester-evidence tester-report \
         devops-pipeline devops-deploy devops-release devops-monitor; do
  f=$(find -L "${ROOTS[@]}" -maxdepth 6 -path "*/$s/SKILL.md" 2>/dev/null | sort -V | tail -1 || true)
  if [ -n "$f" ]; then cp -RL "$(dirname "$f")" "$SUITE/skills/"; echo "skill $s: OK"; else echo "skill $s: thiếu → dự phòng"; fi
  # skill gọi ${CLAUDE_PLUGIN_ROOT}/shared/... → chép shared/ của plugin đó
  [ -n "$f" ] && [ -d "$(dirname "$(dirname "$(dirname "$f")")")/shared" ] && [ ! -d "$SUITE/shared" ] && cp -RL "$(dirname "$(dirname "$(dirname "$f")")")/shared" "$SUITE/" || true
done
# Skill dự án của các vai (override <core>-x-*, custom <vai>-x-*; pm-evolve) — worker không đọc .claude/
for d in "$ROOT"/.claude/skills/{ba,dev,tester,devops}-*/; do
  [ -f "$d/SKILL.md" ] && cp -RL "$d" "$SUITE/skills/" && echo "project skill $(basename "$d"): OK" || true
done

git switch -c "feat/$SLUG"
P_PM="$HERDR_PANE_ID"; herdr pane rename "$P_PM" "pm (claude - <model của bạn>)"

for r in dev tester reviewer devops; do
  cat "$SKILL_DIR/assets/roles/common.md" "$SKILL_DIR/assets/roles/$r.md" | sed \
    -e "s|{{ROOT}}|$ROOT|g" -e "s|{{TEAM}}|$TEAM|g" -e "s|{{SLUG}}|$SLUG|g" -e "s|{{BASE}}|$BASE|g" \
    -e "s|{{SUITE}}|$SUITE|g" > "$TEAM/roles/$r.md"
done

cat > "$TEAM/team.env" <<EOF
SLUG='$SLUG'
ROOT='$ROOT'
REPO='$REPO'
BASE='$BASE'
TEAM='$TEAM'
SUITE='$SUITE'
P_PM='$P_PM'
FLASH_MODEL='$FLASH_MODEL'
PRO_MODEL='$PRO_MODEL'
OPUS_MODEL='$OPUS_MODEL'
EOF
cat "$TEAM/team.env"; grep -l '{{' "$TEAM"/roles/*.md || echo "role card OK"
```

Model rỗng, khối dừng giữa chừng, hoặc role card còn `{{` → dừng, báo user kèm output. Không chạy lại cả khối khi branch đã tạo. Skill thiếu → worker dùng dòng "Dự phòng" của role card; ghi danh sách vào `## Decisions`.

### 0.3 Viết `<TEAM>/config.md` và `<TEAM>/board.md` ([templates.md](references/templates.md) mục 3–4). Có ledger → `## Evidence` thêm `herdr models: flash <…> · pro <…> · opus <…>`, `next: herdr: …`. Báo user một dòng: đã khởi tạo, model, skill thiếu (nếu có), skill dự án đã chép.

### 0.4 Công thức "Mở pane cho một worker" (dùng lại ở mọi phase)

```bash
set -euo pipefail
# dev-k / devops: tạo worktree nếu chưa có (<WT> = <REPO>--dev-k | <REPO>--devops, nhánh feat/<slug>-dev-k | feat/<slug>-devops)
[ -d "<dirname ROOT>/<WT>" ] || git -C <ROOT> worktree add -b "<nhánh>" "<dirname ROOT>/<WT>" "feat/<slug>"
# tester-k: không worktree, --cwd <ROOT>/.howl. reviewer / defender: --cwd <ROOT>
# ANCHOR: chưa có pane team nào đang mở → <P_PM>, DIR=right; đã có → pane team mở gần nhất, DIR=down
P=$(herdr pane split <ANCHOR> --direction <DIR> --cwd <thư mục làm việc của vai> --no-focus | jq -r '.result.pane.pane_id')
echo "PANE=$P"
# <acct>: account agy còn quota cho nhóm của <model> (herdr-ops.md mục 7)
herdr pane run "$P" 'eval "$(hag env <acct>)"'
herdr pane rename "$P" "<name> (agy:<acct> - <model>)"
herdr agent start <name> --kind agy --pane "$P" --timeout 90000 -- --model <model> --dangerously-skip-permissions --add-dir <ROOT>/.howl
herdr agent read <name> --source visible --lines 6
```

- Mọi account agy hết quota → nhánh claude: `eval "$(hcc env <acct>)"`, nhãn `<name> (claude:<acct> - <model>)`, `--kind claude -- --model <opus|sonnet> …` (herdr-ops.md mục 7).
- `$P` rỗng/`null` → dừng, báo user. `agent_not_ready` → herdr-ops.md mục 3. Ghi pane vào bảng Panes.
- Giao việc lần đầu (chạy nền): brief cần plan → bật plan mode (herdr-ops.md mục 4.1), rồi `herdr agent prompt <name> "Đọc role card <TEAM>/roles/<role>.md, rồi lập plan cho brief <TEAM>/briefs/<ID>.md" --wait --timeout <AGENT_TIMEOUT_MS>`. Brief thực hiện ngay: "… rồi thực hiện brief <TEAM>/briefs/<ID>.md".

## 8. Quy trình

### Phase 1.5 — Battle review (tuỳ chọn, sau Gate 1, trước build)
Chạy khi dòng `battle: yes`; `BATTLE_REVIEW = auto` và plan không ghi → chạy nếu đạt ≥ 2 trong 4: ≥ 6 task hoặc ≥ 3 wave; đổi schema DB / public API / thêm dependency; chạm ≥ 10 file hoặc nhiều package; user mô tả yêu cầu lớn / rủi ro cao. Bỏ qua → ghi lý do vào `## Battle`.
1. Mở pane `battle (live)` (split như 0.4, `--cwd <TEAM>`, không `agent start`), `herdr pane run "$P" "touch <TEAM>/battle/log.md; tail -n +1 -F <TEAM>/battle/log.md"`.
2. Mở `defender` (`OPUS_MODEL`, cwd `<ROOT>`) và `tester-1` (`FLASH_MODEL`, cwd `<ROOT>/.howl`), giao song song `BR-01-defend` và `BR-01-attack` (templates.md mục 2); có attack → `BR-01-rebut`. Append `log.md` sau mỗi lượt.
3. Viết `<TEAM>/battle/BR-01.md`: mỗi `A-n` → ACCEPT | REJECT | ESCALATE, dòng cuối `VERDICT`.
4. `ACCEPT` → Phase 2. `REWORK` → đổi plan theo § Hợp đồng, tối đa `MAX_BATTLE_ROUNDS` vòng; hết vòng còn `A-n` mức `block` → hỏi user. ESCALATE → gom hỏi user.
5. Đóng `defender`, `battle (live)`; `tester-1` giữ lại cho Phase 2 nếu tester bật; cập nhật board.

### Phase 2 — Build, test, devops song song
Ba luồng chạy cùng lúc; bạn chỉ nối chúng qua sự kiện, không bắt luồng này chờ luồng kia khi không có phụ thuộc.

**DevOps** (`devops: on`): mở `devops` (0.4). `OPS-PIPE` (plan mode; `devops-pipeline`: gate lint / build / unit + C1) → duyệt → làm → kiểm diff → merge `feat/<slug>-devops`. `OPS-ENV` (thực hiện ngay; `devops-deploy` chuẩn bị môi trường test từ `envs.test`).

**Dev**, với mỗi wave của task plan:
1. Viết brief từng task (templates.md mục 1): chép task, dòng SRS, design §, "Điểm vào" (file:symbol đã khảo sát), Skill `dev-implement` (mode `deferred` mặc định, `strict` khi task plan yêu cầu).
2. Gán task cho pane dev rảnh đúng model lập plan theo tier, thiếu thì mở thêm (0.4) tới `MAX_PARALLEL_DEVS`. Ledger `doing (dev-<k> (<model>))`. Plan mode → prompt lập plan (nền).
3. Thông báo về: đọc file plan của brief → duyệt / trả sửa (herdr-ops.md mục 4). Task hard: duyệt xong đổi pane sang `PRO_MODEL` (mục 4.4). `NEED_INPUT` → trả lời hoặc hỏi user; `BLOCKED` → xử lý.
4. Report `DONE`: kiểm diff đúng phạm vi + dòng `TEST-FIRST:` / `COVERAGE:` (hoặc `RED:` / `GREEN:` khi `strict`) + C1 ≥ 90% trên file source đã sửa hoặc `C1: statement-only` (herdr-ops.md mục 4.5), merge `feat/<slug>-dev-k` vào `feat/<slug>` tại `<ROOT>`, chạy unit test. Conflict hoặc đỏ → `git merge --abort`, brief sửa cho chính dev đó. Xanh → ledger `done` + evidence + files.
5. Giao `REVIEW-T-nn` cho `reviewer` (thực hiện ngay, nền). Finding về → phân loại theo pm-orchestrate; `patch` → brief sửa cho dev của task; `intent_gap` / `bad_spec` → về pm-orchestrate.
6. Mọi task của một feature đã merge, review không còn `block` → devops bật: `OPS-DEPLOY-<feature>` (thực hiện ngay; `devops-deploy` lên test + `devops-monitor` health); devops tắt: chạy app tại `<ROOT>` trong pane `app (local)` bằng lệnh của config. Deploy xanh → ledger `<feature> · ready (<deploy id | local>)` → báo tester module đó (`RUN-<feature>`).
7. Dev xong mọi task của mình → pane giữ nguyên, idle, chờ batch (Phase 3). Hết wave → báo user 1–3 dòng.

**Tester** (`tester` ≠ `off`): mỗi module một `tester-k` (0.4, cwd `<ROOT>/.howl`). `TC-<module>` (thực hiện ngay; `tester-testcase` từ SRS ở mức của Gate 1, cột/bảng lấy từ design, không đọc code) ngay đầu Phase 2. Feature `ready` → `RUN-<feature>` (thực hiện ngay; `tester-run`: ghi kết quả từng case ngay, bằng chứng qua `tester-evidence`, lỗi gom vào batch `<ROOT>/.howl/tester/batches/bug-NN.md` — luôn ở đây dù `testlog_dir` là gì; bạn cấp số `NN` trong brief để các tester không trùng).

### Phase 3 — Vòng batch bug / fix (theo sự kiện)
1. Tester báo `DONE` kèm batch → kiểm theo `handoff.md` của pm-orchestrate (Testcase_ID, severity, evidence tồn tại). Dòng thực ra là câu hỏi SRS → route BA qua pm-orchestrate, bỏ khỏi batch giao dev. Ledger `## Batches`: `bug-NN → dev-<k>`.
2. Giao `FIX-NN` cho dev sở hữu module (pane đang idle chờ; đóng rồi thì mở lại): plan mode → duyệt → `dev-bugfix batch bug-NN` (root cause, fix, unit test hồi quy) → ghi `<ROOT>/.howl/dev/fixes/fix-NN.md` (`answers: bug-NN`). Dòng thuộc module của dev khác → giao tiếp cho dev đó **sau khi** dev trước xong (một người ghi fix-NN tại một thời điểm).
3. `DONE` → kiểm diff + test + fix batch, merge, deploy lại như Phase 2 bước 6 → giao `RETEST-NN` cho tester (`tester-run retest fix-NN`): `verified` | `reopened`.
4. `reopened` → vòng tiếp. Cùng dòng `reopened` hai lần → pane dev mới tier cao hơn kèm lịch sử batch. Quá fix-loop breaker (≤ 5 vòng) còn `block` → hỏi user. Không còn `block` mở, hoặc user chấp nhận phần còn lại (`Ruling:` mỗi dòng) → Phase 4.

Tester tắt: vòng này chỉ chạy trên finding của `reviewer`.

### Phase 4 — Hoàn tất
1. `REPORT` cho `tester-1` (thực hiện ngay; `tester-report` gom mọi module → kết luận nghiệm thu) khi tester bật.
2. Merge mọi nhánh `feat/<slug>-dev-k` và `feat/<slug>-devops` còn commit chưa merge vào `feat/<slug>` tại `<ROOT>`, chạy lại unit test; tự kiểm `git log --oneline <BASE>..feat/<slug>`, `git diff --stat <BASE>...feat/<slug>`. Conflict hoặc test đỏ → `git merge --abort`, không dọn, báo user.
3. Đóng pane dev, tester, devops, reviewer, app (đã hết hàng đợi).
4. Dọn tự động theo herdr-ops.md mục 6 (gỡ worktree, xoá nhánh phụ đã merge). Rồi cửa (a): in `### Return — herdr <slug>`, ledger `step: 5 gate2`, `next:` = Gate 2 của pm-orchestrate, trả quyền cho pm-orchestrate. Dự phòng: § Dự phòng bước 3.
5. KHÔNG merge vào `<BASE>`, KHÔNG push, KHÔNG deploy prod. Tác vụ nền về sau có finding `block` → báo user ngay, đề xuất Phase 3.

## 9. Giao tiếp với user
- Chỉ làm phiền user ở Gate của pm-orchestrate (hoặc dự phòng), câu hỏi mở, quyền cần duyệt, leo thang. Gom câu hỏi một lượt, đánh số, kèm đề xuất mặc định.
- Cập nhật tiến độ 1–3 dòng khi xong mỗi wave, mỗi feature `ready`, mỗi vòng batch.

## 10. Đọc khi nào

| File | Khi nào |
|---|---|
| [references/herdr-ops.md](references/herdr-ops.md) | Trước lệnh `herdr agent` đầu tiên; khi duyệt plan, timeout, blocked, worker hỏi quyền, agent chết; trước khi mở pane và khi hết quota (mục 7); cuối Phase 4 (dọn) |
| [references/templates.md](references/templates.md) | Khi viết brief, battle, `config.md`, `board.md` |
| `assets/roles/*.md` | Không cần đọc — khối 0.2 tự sinh role card. Chỉ mở khi user muốn sửa vai trò |
