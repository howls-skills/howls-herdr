---
name: pm-herdr
description: 'Vai PM, kênh thực thi bằng pane Herdr cho pm-orchestrate — vai và workflow lấy từ pm-orchestrate (`## Roles`, `flow.md`); PM mở pane khi một bước cần vai (`ba`, `dev-k`, `tester-k`, `devops`), giao brief, duyệt plan worker, chờ theo sự kiện không polling, giữ pane ấm để tái dùng cho việc sau của cùng vai, đóng khi vai hết việc trong run; nhãn pane `<role> - <model> - <account>`; worker agy tự nạp skill của vai mình qua `.agents/skills.json`. Gọi thẳng dev ("dev làm X") → tuỳ chọn mời tester song song (test case từ SRS khi dev code, blackbox sau khi dev xong). Worker chạy agy bypass quyền với Gemini mới nhất theo số version trong `agy models` (dễ flash, vừa pro, khó opus plan rồi pro code; hết quota xoay account hag, rồi claude qua hcc). Kích hoạt khi nói "làm PM", "điều phối team", "chạy team herdr", "herder pm", "pm-herdr", "howls-herdr", "howls-herder", "giao cho team làm tính năng X", "gọi thẳng dev", "dev làm X", "giao dev". Yêu cầu HERDR_ENV=1 và skill herdr. Commands: none (invoke by name). Not for: SRS / design (ba-srs, ba-design), code (dev-implement), test (tester-run), deploy (devops-deploy), việc một agent làm được (pm-orchestrate).'
argument-hint: <mô tả tính năng cần làm>
metadata:
  version: "12.3.0"
---

# pm-herdr

Override dự án: có `.claude/skills/pm-herdr-x-*/SKILL.md` trong dự án thì đọc trước; luật trong đó thắng file này.

Bạn chạy trên pane gốc (claude) và là PM. Vai, ranh giới vai: bảng `## Roles` + Dispatch table của `pm-orchestrate`. Workflow, gate, ledger: `flow.md` / `run-state.md` của `pm-orchestrate` — skill này không chép lại. Skill này chỉ là **kênh thực thi**: bước nào cần một vai thì mở pane cho vai đó, giao brief, kiểm kết quả, đóng pane. Bạn KHÔNG viết SRS, design, code, test case, không chạy test, không deploy.

Trước lệnh `herdr` đầu tiên: đọc skill `herdr` (cú pháp, ID, an toàn) và [references/herdr-ops.md](references/herdr-ops.md).

`<SKILL_DIR>` = thư mục chứa SKILL.md này. `<TEAM>` = `<ROOT>/.howl/herdr/<slug>` — worker.md, brief, plan worker, report, review, log của team chỉ nằm ở đây. Đầu ra của vai (SRS, batch bug/fix, bằng chứng, deploy) nằm ở `.howl/<vai>/` do skill của vai đó quy định.

## Yêu cầu

$ARGUMENTS

Nếu phần trên trống hoặc chưa được thay bằng nội dung thật → lấy yêu cầu từ tin nhắn của user. Vẫn chưa rõ → hỏi user trước khi khởi tạo team.

## 1. Cửa vào

Skill "có cài" = tên của nó nằm trong danh sách skill của session.

- **(a) pm-orchestrate chọn `executor: pm-herdr`** → mọi bước pm-orchestrate giao cho một vai (BA bước 1; Dev / Tester / DevOps bước 3–4; `tester-report`, `dev-docs`, `devops-release`…) chạy bằng pane thay vì subagent, theo [§ 8](#8-bước-flowmd--pane). [§ Hợp đồng](#2-hợp-đồng-pm-orchestrate).
- **(b) "làm PM", "điều phối team"** → nạp `pm-orchestrate` với `executor: pm-herdr`, rồi cửa (a). Cỡ S → nói một dòng rằng team herdr không đáng; user vẫn muốn → tiếp.
- **(c) Gọi thẳng dev** ("dev làm X", "giao dev…") → [§ 3](#3-gọi-thẳng-dev).

Không có `pm-orchestrate` → chỉ hỗ trợ cửa (c); còn lại đề xuất cài howls-pm.

## 2. Hợp đồng pm-orchestrate

Nơi duy nhất định nghĩa cách `pm-orchestrate` dùng pm-herdr ("pm-orchestrate contract"); pm-orchestrate chỉ link tới đây.

| | |
|---|---|
| Điều kiện | `pm-herdr` có cài, `HERDR_ENV=1`, run M/L, `executor: pm-herdr` chọn ngay sau bước 0 (Gate 1 ghi lại trong khối `## Team` của plan: `tester: off\|happy\|normal\|carefully · devops: on\|off · executor: pm-herdr`) |
| Đầu vào | `<slug>`; sau Gate 1: task plan `.howl/pm/plans/<slug>.md` (task, tier, wave, phụ thuộc, feature), SRS `.howl/ba/srs/<slug>.md`, design `.howl/ba/design/<slug>.md`, ledger `.howl/pm/runs/<slug>.md` |
| pm-herdr làm | Từ bước 1: mỗi bước giao vai → pane theo § 8. Việc PM (task plan, gate, phân loại finding, ledger) vẫn theo pm-orchestrate trên pane gốc |
| Ghi ledger | Theo `run-state.md`: task `doing (<nhãn pane>)` trước khi giao, `done` khi đã merge + kiểm; `## Features`, `## Batches` mỗi lần chuyển batch; `step:`, `task:`, `updated:` mỗi lần chuyển; `next:` bắt đầu bằng `herdr: ` để resume nạp lại skill này + `<TEAM>/board.md`; `## Evidence` thêm `herdr models: …`, kết quả kiểm diff, lệnh + exit code; quyết định thay user → `Ruling:`. Trước Gate 1 chưa có ledger → chỉ `board.md` |
| Không làm | Không đổi workflow, gate của pm-orchestrate; không sửa SRS / design / task plan (việc của vai BA / PM); không deploy prod, push, tag khi user chưa xác nhận |
| Đổi plan | Finding `intent_gap` / `bad_spec`, lỗ hổng SRS, task vượt cỡ → dừng giao việc mới, xử lý theo `flow.md` (pane `ba` sửa, Gate 1 lại phần đó); duyệt xong mới tiếp |
| Trả về | Hết bước 4: block `### Return — herdr <slug>` (≤ 20 dòng, `format.md` của pm-orchestrate): **Files**; **Verify** (lệnh + exit code, C1); **Tests** (`cases n · passed n · failed n`, `bugs: open n · fixed n · verified n`, `review: block N · should N`, đường dẫn `tester-report`); **herdr** (`feat/<slug>` · `worktree: removed n / kept n (lý do)` · nhánh phụ đã xoá · pane đã đóng · tác vụ nền còn chạy). pm-orchestrate đi tiếp từ bước 5 (Gate 2) |

Phân loại finding theo bước 3 của `flow.md`; vòng sửa `patch` theo fix-loop breaker trong `delegation.md` (≤ 5 vòng, vòng ≥ 4 mở pane mới tier cao hơn). Batch bug/fix đúng định dạng `handoff.md`.

Gợi ý Gate 1 (giảm số bước nối tiếp): run M chỉ ≤ 2 task code, không đổi schema / public API → đề xuất `tester: happy`; user vẫn chọn mức khác thì theo user.

## 3. Gọi thẳng dev

1. Xác định tier của việc (§ 5); tìm SRS: `.howl/ba/srs/<slug>.md` hoặc tài liệu user đưa.
2. Không SRS + tier `hard` → báo một dòng, chuyển cho `pm-orchestrate` chạy full workflow (không có → đề xuất cài howls-pm, dừng).
3. Còn lại → Phase 0 (§ 7), rồi hỏi user một câu: "Thêm tester song song?" (mặc định không).
4. Có tester: mở `dev-1` (`T-01`, Việc = yêu cầu user nguyên văn) và `tester-1` cùng lúc. `TC-<slug>`: `tester-testcase` từ SRS; không SRS → từ mô tả yêu cầu của user, ghi `source: request`. Dev `DONE` → kiểm + merge → chạy app → `RUN-<slug>` blackbox → có bug → `FIX-NN` cho chính pane `dev-1` → `RETEST-NN` cho chính `tester-1`. Hết bug `block` → dọn (herdr-ops.md mục 6), báo kết quả.
5. Không tester: dev `DONE` → kiểm, merge, dọn, báo.

Báo kết quả bằng các mục của khối Return (§ 2). Tiến độ ở bảng `## Tasks` của `board.md`.

## 4. Cấu hình (user sửa theo dự án; không nói gì thì dùng mặc định)

```
DOC_LANG            : tiếng Việt cho tài liệu; tiếng Anh cho code, comment, commit message
FLASH_MODEL         : auto     # gemini flash có số version lớn nhất trong `agy models`; task easy, tester
PRO_MODEL           : auto     # gemini pro có số version lớn nhất; ba, task medium, code task hard, review, devops
OPUS_MODEL          : auto     # model opus trong `agy models`; plan task hard
AGY_ACCOUNTS        : auto     # `hag list`; thứ tự ưu tiên khi xoay account agy
CLAUDE_ACCOUNTS     : auto     # `hcc list`; fallback khi mọi account agy hết quota
MAX_PARALLEL_DEVS   : 3
MAX_PARALLEL_TESTERS: 2        # tester-k theo module
MAX_PLAN_ROUNDS     : 2        # số vòng sửa plan của worker trước khi hỏi user
AGENT_TIMEOUT_MS    : 1200000  # 20 phút; quá hạn mà worker chưa báo → bạn chủ động kiểm
```

Không ghi cứng tên model: `auto` luôn lấy bản mới nhất theo số version. Lệnh lint / typecheck / build / test / coverage: `.howl/config.yaml` `commands:` hoặc phát hiện từ repo; môi trường test: `.howl/config.yaml` `envs.test`; không đoán.

## 5. Pane

Mỗi instance vai = một pane, worker đọc `<TEAM>/worker.md` + brief:

| Pane | Model | Làm việc ở |
|---|---|---|
| `ba` | `PRO_MODEL` | cwd `<TEAM>/home/ba`, `--add-dir <ROOT>` (ghi `.howl/ba/`) |
| `dev-k` | easy `FLASH_MODEL`, medium `PRO_MODEL`, hard `OPUS_MODEL` plan → `PRO_MODEL` code; review ≥ model người code | code / fix: cwd `<REPO>--dev-k`, `feat/<slug>-dev-k`, `--add-dir <ROOT>/.howl`; review và bước 6: cwd `<TEAM>/home/dev`, `--add-dir <ROOT>` |
| `tester-k` | `FLASH_MODEL` | cwd `<TEAM>/home/tester`, `--add-dir <ROOT>/.howl` (blackbox, không đọc source) |
| `devops` | `PRO_MODEL` | pipe / deploy: cwd `<REPO>--devops`, `feat/<slug>-devops`, `--add-dir <ROOT>/.howl`; bước 6: cwd `<TEAM>/home/devops`, `--add-dir <ROOT>` |

Skill theo vai: agy tự tìm `.agents/skills.json` từ cwd lên tới repo root. Mỗi cwd ở trên có `.agents/skills.json` trỏ thẳng vào thư mục cài skill (không chép): skill core từ plugin howls-* đang cài global (`installPath` trong `installed_plugins.json`, rồi `~/.claude/skills`, `~/.agents/skills`), skill dự án (override `<core>-x-*`, custom `<vai>-x-*`) từ `<ROOT>/.claude/skills`, `<ROOT>/.agents/skills`. `include_only` = tên chính xác các skill `<vai>-*` (agy không nhận regex / glob); bảng tên → thư mục ở `<TEAM>/skills.tsv`. Worker thấy name + description của skill vai mình và kích hoạt theo tên; không thấy skill vai khác.

Cross review = một pane `dev-k` khác người code chạy `dev-review`.

- **Nhãn**: `<role> - <model> - <account>` (vd `dev-1 - gemini-3.5-pro - acc2`); pane gốc `pm - <model claude> - <account hcc | default>`. Start flag mọi worker: `--model <model> --dangerously-skip-permissions --add-dir <cột "Làm việc ở">`. Plan mode bật bằng `shift+tab` trước brief cần plan (herdr-ops.md mục 4), không dùng `--mode plan`.
- **Tier** (cột `Tier` của task plan; cửa (c) bạn tự xếp): `hard` = xuyên module, data model, public API, bảo mật, concurrency, thuật toán không có khuôn mẫu trong repo; `medium` = logic mới trong một module hoặc có khuôn mẫu sẵn; `easy` = sửa nhỏ, cơ học.
- **Vòng đời**: mở khi bước cần (0.4) → giao brief → `DONE` đã kiểm (diff / merge / output) → pane ở lại `idle` → việc sau của cùng vai, cùng cwd (task kế cùng model, fix batch của task nó code, retest, report) giao cho chính pane đó: không cold start, worker còn ngữ cảnh. Brief vẫn tự đủ (agent có thể đã chết). Mở pane mới chỉ khi: pane cùng vai đều bận, cần model khác (tier khác, cross review ≠ người code, leo tier), hoặc agent chết. Đóng (herdr-ops.md mục 6) khi vai hết việc trong run: `ba` sau Gate 1, `dev-k` / `tester-k` / `devops` cuối run (hoặc khi task plan còn lại không có việc cho model của pane). Worktree `<REPO>--dev-k` gắn với pane `dev-k`; brief sau vẫn có bước "Chuẩn bị: `git merge feat/<slug>`".
- **Quy tắc vàng**: mỗi worktree chỉ MỘT agent ghi tại một thời điểm; task cùng wave không sửa chung file; một batch fix chỉ một dev ghi tại một thời điểm. Task độc lập cùng wave → song song tới `MAX_PARALLEL_DEVS`; module tách biệt → mỗi module một `tester-k`, tới `MAX_PARALLEL_TESTERS`.

## 6. Nguyên tắc (bắt buộc)

1. Chỉ dẫn dài → file brief trong `<TEAM>/briefs/` ([templates.md](references/templates.md) mục 1), prompt worker bằng MỘT câu trỏ tới file đó. Brief ghi đường dẫn tuyệt đối tới SRS §, design §, task, batch và tên skill worker phải theo (kèm đường dẫn `SKILL.md` lấy từ `<TEAM>/skills.tsv`).
2. Worker ghi kết quả vào file output trong brief, dòng cuối `STATUS: PLAN_READY | DONE | BLOCKED — <lý do> | NEED_INPUT — <câu hỏi>`; trên màn hình chỉ một dòng: đường dẫn file.
3. **Không polling.** Mọi lần giao việc: `herdr agent prompt … --wait --timeout <AGENT_TIMEOUT_MS>` bằng Bash `run_in_background: true`; harness gọi bạn khi worker dừng hoặc hết timeout. Giữa chừng không `agent read/get/wait`, không `sleep` (herdr-ops.md mục 2).
4. Plan gate theo tier: brief ghi code tier `hard`, chạm schema / public API / dependency, và `OPS-PIPE` → plan mode → worker ghi plan (`T-nn`: `<ROOT>/.howl/dev/plans/<ID>.md`; còn lại `<TEAM>/plans/<ID>.md`) → bạn duyệt hoặc trả sửa (herdr-ops.md mục 4). `T-nn` / `FIX-NN` tier `easy` / `medium` và brief còn lại → thực hiện ngay; an toàn dựa vào phạm vi file của brief + kiểm diff sau `DONE` (herdr-ops.md mục 4.5).
5. Không chờ việc phụ: review, test, deploy chạy nền; bạn đi tiếp, xử lý khi thông báo về.
6. Biến shell không giữ giữa các lần gọi Bash: dùng giá trị literal, tra `<TEAM>/team.env`.
7. `<TEAM>/board.md` + ledger pm-orchestrate là bộ nhớ của bạn: cập nhật sau mỗi sự kiện, gộp mọi bảng (Panes, Background, Approvals, ledger) trong MỘT tool call (một Bash heredoc / script), không mỗi bảng một lượt. Mất ngữ cảnh → đọc lại cả hai + `team.env`.
8. Không tin báo cáo mù quáng: tự kiểm `git log`, `git diff --stat`, test, file batch trước khi merge, chuyển batch, ghi `done` hay đóng pane.
9. Ranh giới vai: brief chỉ giao việc trong cột "Làm" của vai, chép ô "Không làm" vào brief; tester không bao giờ nhận đường dẫn source.

## 7. Phase 0 — Khởi tạo (lần đầu một bước cần pane)

### 0.1 Kiểm tra
- `HERDR_ENV` phải bằng `1`; có đủ `jq`, `agy`, `git`, `herdr`, `hag`. Thiếu `hcc` → chỉ mất fallback claude, ghi `## Decisions`.
- `git status --short` không có gì ngoài `.howl/`; có → hỏi user (commit hay stash).
- `<TEAM>/board.md` đã có → hỏi user: tiếp tục (đọc board + `team.env` + ledger, đối chiếu bảng Panes với `herdr agent list`, làm tiếp từ `next:`, bỏ 0.2–0.3) hay đổi slug. Nhánh `feat/<slug>*` hoặc thư mục `<REPO>--*` đã có → dừng, hỏi user, không tự xoá.

### 0.2 Branch, model, skill, worker.md (MỘT lệnh Bash; chưa mở pane worker)

```bash
set -euo pipefail
SKILL_DIR="<SKILL_DIR>"; SLUG="<slug>"
ROOT=$(git rev-parse --show-toplevel); REPO=$(basename "$ROOT"); BASE=$(git branch --show-current)
TEAM="$ROOT/.howl/herdr/$SLUG"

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

mkdir -p "$TEAM"/{briefs,plans,reports,reviews}
EXCLUDE="$(git rev-parse --path-format=absolute --git-common-dir)/info/exclude"
mkdir -p "$(dirname "$EXCLUDE")"
grep -qxF '.howl/herdr/' "$EXCLUDE" 2>/dev/null || echo '.howl/herdr/' >> "$EXCLUDE"
grep -qxF '/.agents/skills.json' "$EXCLUDE" 2>/dev/null || echo '/.agents/skills.json' >> "$EXCLUDE"

# Skill theo vai, nạp trực tiếp (không chép). Thứ tự ưu tiên khi trùng tên:
# plugin howls-* đang cài (installPath trong installed_plugins.json) → ~/.claude/skills → ~/.agents/skills → skill dự án <ROOT>/.claude/skills, <ROOT>/.agents/skills
PJ="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/plugins/installed_plugins.json"
SKDIRS=$( { [ -f "$PJ" ] && jq -r '.plugins|to_entries[]|select(.key|test("^howls-"))|.value[0].installPath+"/skills"' "$PJ"
            printf '%s\n' "$HOME/.claude/skills" "$HOME/.agents/skills" "$ROOT/.claude/skills" "$ROOT/.agents/skills"; } )
: > "$TEAM/skills.tsv"   # <tên skill> TAB <thư mục skills chứa nó>
while IFS= read -r d; do
  [ -d "$d" ] || continue
  for s in "$d"/*/; do
    n=$(basename "$s"); [ -f "$s/SKILL.md" ] || continue
    case "$n" in ba-*|dev-*|tester-*|devops-*) ;; *) continue ;; esac
    grep -q "^$n	" "$TEAM/skills.tsv" || printf '%s\t%s\n' "$n" "$d" >> "$TEAM/skills.tsv"
  done
done <<< "$SKDIRS"
for s in ba-srs ba-design dev-codemap dev-implement dev-bugfix dev-review dev-docs \
         tester-testcase tester-run tester-evidence tester-report \
         devops-pipeline devops-deploy devops-release devops-monitor; do
  grep -q "^$s	" "$TEAM/skills.tsv" || echo "skill $s: thiếu → dự phòng"
done
# <TEAM>/home/<vai>/.agents/skills.json: mỗi thư mục một entry, include_only = tên chính xác (agy không nhận regex / glob)
# PLUGIN_ROOT_<vai> = plugin chứa skill core của vai → export CLAUDE_PLUGIN_ROOT trong pane (skill gọi ${CLAUDE_PLUGIN_ROOT}/shared, /skills/*/scripts)
PR_LINES=""
for r in ba dev tester devops; do
  mkdir -p "$TEAM/home/$r/.agents"
  json=$(awk -F'\t' -v p="$r-" 'index($1,p)==1' "$TEAM/skills.tsv" | jq -R 'split("\t")' | jq -sc 'group_by(.[1]) | {entries: map({path: .[0][1], include_only: map(.[0])})}')
  [ "$(echo "$json" | jq '.entries|length')" = 0 ] && { echo "vai $r: không có skill"; continue; }
  echo "$json" > "$TEAM/home/$r/.agents/skills.json"
  echo "vai $r: $(echo "$json" | jq -c '[.entries[].include_only[]]')"
  core=$(awk -F'\t' -v p="$r-" 'index($1,p)==1 && $1 !~ /-x-/ {print $2; exit}' "$TEAM/skills.tsv")
  [ -n "$core" ] && PR_LINES="${PR_LINES}PLUGIN_ROOT_$r='$(dirname "$core")'"$'\n'
done

git switch -c "feat/$SLUG"
P_PM="$HERDR_PANE_ID"; herdr pane rename "$P_PM" "pm - <model của bạn> - <account hcc | default>"

sed -e "s|{{ROOT}}|$ROOT|g" -e "s|{{TEAM}}|$TEAM|g" -e "s|{{SLUG}}|$SLUG|g" -e "s|{{BASE}}|$BASE|g" \
    "$SKILL_DIR/assets/worker.md" > "$TEAM/worker.md"

cat > "$TEAM/team.env" <<EOF
SLUG='$SLUG'
ROOT='$ROOT'
REPO='$REPO'
BASE='$BASE'
TEAM='$TEAM'
P_PM='$P_PM'
FLASH_MODEL='$FLASH_MODEL'
PRO_MODEL='$PRO_MODEL'
OPUS_MODEL='$OPUS_MODEL'
${PR_LINES}EOF
cat "$TEAM/team.env"; grep -l '{{' "$TEAM/worker.md" || echo "worker.md OK"
```

Model rỗng, khối dừng giữa chừng, hoặc worker.md còn `{{` → dừng, báo user kèm output. Không chạy lại cả khối khi branch đã tạo. Skill thiếu → brief của vai đó ghi dòng `Dự phòng` theo mục Fallback của pm-orchestrate; ghi danh sách vào `## Decisions`.

### 0.3 Viết `<TEAM>/config.md` và `<TEAM>/board.md` ([templates.md](references/templates.md) mục 2–3). Có ledger → `## Evidence` thêm `herdr models: flash <…> · pro <…> · opus <…>`, `next: herdr: …`. Báo user một dòng: đã khởi tạo, model, skill nạp theo vai (gồm skill dự án `-x-`), skill thiếu (nếu có).

### 0.4 Công thức "Mở pane cho một vai"

```bash
set -euo pipefail
# dev-k / devops: tạo worktree nếu chưa có (<WT> = <REPO>--dev-k | <REPO>--devops, nhánh feat/<slug>-dev-k | feat/<slug>-devops)
[ -d "<dirname ROOT>/<WT>" ] || git -C <ROOT> worktree add -b "<nhánh>" "<dirname ROOT>/<WT>" "feat/<slug>"
# skill theo vai cho worktree (<role> = dev | devops); dự án đã track .agents/skills.json → không ghi đè, brief dùng đường dẫn file
if git -C "<dirname ROOT>/<WT>" ls-files --error-unmatch .agents/skills.json >/dev/null 2>&1; then echo "SKILLS=tracked → fallback file"
elif [ -f "<TEAM>/home/<role>/.agents/skills.json" ]; then mkdir -p "<dirname ROOT>/<WT>/.agents" && cp "<TEAM>/home/<role>/.agents/skills.json" "<dirname ROOT>/<WT>/.agents/"; echo "SKILLS=ok"; fi
# ANCHOR: chưa có pane team nào đang mở → <P_PM>, DIR=right; đã có → pane team mở gần nhất, DIR=down
P=$(herdr pane split <ANCHOR> --direction <DIR> --cwd <thư mục làm việc của vai (§ 5)> --no-focus | jq -r '.result.pane.pane_id')
echo "PANE=$P"
# <acct>: account agy còn quota cho nhóm của <model> (herdr-ops.md mục 7)
herdr pane run "$P" 'eval "$(hag env <acct>)"; export CLAUDE_PLUGIN_ROOT=<PLUGIN_ROOT_<vai> trong team.env>'
herdr pane rename "$P" "<name> - <model> - <acct>"
herdr agent start <name> --kind agy --pane "$P" --timeout 90000 -- --model <model> --dangerously-skip-permissions --add-dir <cột "Làm việc ở" § 5>
herdr agent read <name> --source visible --lines 6
```

- Mọi account agy hết quota → nhánh claude: `eval "$(hcc env <acct>)"`, `--kind claude -- --model <opus|sonnet> …` (herdr-ops.md mục 7).
- `$P` rỗng/`null` → dừng, báo user. `agent_not_ready` → herdr-ops.md mục 3. Ghi pane vào bảng Panes.
- Giao việc (chạy nền): pane đã mở cùng vai, cùng model, đang `idle` → giao thẳng, bỏ split / start (§ 5 Vòng đời). Brief cần plan → bật plan mode (herdr-ops.md mục 4.1), rồi `herdr agent prompt <name> "Đọc <TEAM>/worker.md, rồi lập plan cho brief <TEAM>/briefs/<ID>.md" --wait --timeout <AGENT_TIMEOUT_MS>`. Brief thực hiện ngay: "… rồi thực hiện brief <TEAM>/briefs/<ID>.md".

## 8. Bước flow.md → pane

| Bước `flow.md` | Pane mở | Brief | Đóng khi |
|---|---|---|---|
| 1 BA | `ba` | `BA-SRS`, `BA-DESIGN` | Gate 1 duyệt (sửa SRS / design trước Gate 1 dùng lại pane) |
| 3 DevOps | `devops` | `OPS-PIPE` → merge `feat/<slug>-devops`; `OPS-ENV` | cuối run (giữ cho `OPS-DEPLOY-*`) |
| 3 Dev, mỗi task theo wave | `dev-k` (pane `idle` cùng model trước) | `T-nn` (`dev-implement`, mode `deferred` mặc định) | cuối run; merge + unit test xanh thì pane nhận task kế / fix |
| 3 cross review | `dev-k` ≠ người code (pane `idle` có sẵn trước) | `REVIEW-T-nn` | review ghi xong; finding `patch` → pane đã code task đó |
| 3 feature đủ task merge | `devops` (tắt → pane `app - local` chạy app) | `OPS-DEPLOY-<feature>` | deploy + health xanh → ledger `ready` |
| 3 Tester | `tester-k` (một pane / module cho cả run) | `TC-<module>` đầu bước 3; `RUN-<feature>` khi `ready` | cuối run |
| 4 fix loop | `dev-k` đã code task lỗi (đóng / bận → pane mới) | `FIX-NN` (`dev-bugfix batch bug-NN`) | fix batch đã kiểm + merge + deploy lại → pane `idle` |
| 4 retest | `tester-k` đã chạy `RUN` | `RETEST-NN` | batch bug cập nhật `verified` / `reopened` |
| trước Gate 2 | `tester-1` đang mở | `REPORT` (`tester-report`) | report ghi xong |
| 6 | `dev-1`, `devops` (còn mở thì dùng lại) | `DOCS` (`dev-docs`), `OPS-RELEASE` (`devops-release`; prod chỉ khi user xác nhận) | output ghi xong |

- `DONE` của `T-nn` / `FIX-NN` / `OPS-PIPE`: kiểm diff đúng phạm vi + dòng `TEST-FIRST:` / `COVERAGE:` (hoặc `RED:` / `GREEN:` khi `strict`) + C1 ≥ 90% hoặc `C1: statement-only` (herdr-ops.md mục 4.5), merge, chạy unit test. Conflict hoặc đỏ → `git merge --abort`, brief sửa cho chính pane đó. Xanh → ledger `done` + evidence + files.
- Batch bug từ tester → kiểm theo `handoff.md` (Testcase_ID, severity, evidence tồn tại); dòng thực ra là câu hỏi SRS → route BA. Bạn cấp số `NN` trong brief để các tester không trùng. Cùng dòng `reopened` hai lần → pane dev tier cao hơn kèm lịch sử batch.
- Hết bước 4: merge mọi nhánh phụ còn commit vào `feat/<slug>`, chạy lại unit test, tự kiểm `git log --oneline <BASE>..feat/<slug>`, `git diff --stat <BASE>...feat/<slug>`; dọn theo herdr-ops.md mục 6; in khối Return. Conflict hoặc đỏ → `git merge --abort`, không dọn, báo user.
- KHÔNG merge vào `<BASE>`, KHÔNG push, KHÔNG deploy prod khi user chưa xác nhận.

## 9. Giao tiếp với user
- Chỉ làm phiền user ở Gate của pm-orchestrate, câu hỏi cửa (c), câu hỏi mở, quyền cần duyệt, leo thang. Gom câu hỏi một lượt, đánh số, kèm đề xuất mặc định.
- Cập nhật tiến độ 1–3 dòng khi xong mỗi wave, mỗi feature `ready`, mỗi vòng batch.

## 10. Đọc khi nào

| File | Khi nào |
|---|---|
| [references/herdr-ops.md](references/herdr-ops.md) | Trước lệnh `herdr agent` đầu tiên; khi duyệt plan, timeout, blocked, worker hỏi quyền, agent chết; trước khi mở pane và khi hết quota (mục 7); khi đóng pane và dọn (mục 6) |
| [references/templates.md](references/templates.md) | Khi viết brief, `config.md`, `board.md` |
| [assets/worker.md](assets/worker.md) | Không cần đọc — khối 0.2 tự sinh `<TEAM>/worker.md`. Chỉ mở khi user muốn sửa giao thức worker |
