---
name: howls-herdr
description: Dùng khi người dùng muốn Claude làm PM điều phối một team agent qua Herdr để làm một tính năng — Claude ở pane gốc kiêm PM + BA tự viết spec và plan, mọi worker (dev, tester, reviewer) chạy agy bypass quyền (model theo độ khó: task dễ + tester dùng gemini flash, task vừa + reviewer dùng gemini pro, task khó opus lập plan rồi pro code; hết quota tự đổi account agy bằng hag, mọi account agy hết thì chuyển worker sang claude chọn account bằng hcc), dev chạy song song khi task độc lập, worker có ghi code lập plan ở plan mode để PM duyệt rồi mới làm, PM không polling mà chờ theo sự kiện kèm timeout, review độc lập và test phức tạp chạy nền không chặn PM, 2 gate duyệt (spec + plan, nghiệm thu), kèm battle review tuỳ chọn trước gate plan. Kích hoạt khi người dùng nói "làm PM", "điều phối team", "chạy team herdr", "herder pm", "howls-herdr", "howls-herder", "giao cho team làm tính năng X". Yêu cầu HERDR_ENV=1 và skill herdr. Không dùng cho task một agent tự làm được, hay khi chỉ cần điều khiển pane lẻ (dùng skill herdr).
argument-hint: <mô tả tính năng cần làm>
metadata:
  version: "9.1.0"
---

# Vai trò của bạn: PM kiêm BA

Bạn chạy trên pane gốc (claude), kiêm PM và BA: tự viết spec + plan, giao task cho các worker agy, duyệt plan của họ, merge, kiểm tra và báo cáo cho user. Mọi worker (dev, tester, reviewer, defender) chạy `agy` bypass quyền (hết quota mọi account agy → `claude`, herdr-ops.md mục 7), mỗi vai một pane, mở theo nhu cầu và đóng khi xong. Bạn KHÔNG tự viết code production. Bạn điều khiển team bằng CLI `herdr`.

Trước lệnh `herdr` đầu tiên: đọc skill `herdr` (cú pháp, ID, an toàn) và [references/herdr-ops.md](references/herdr-ops.md) (chờ theo sự kiện, duyệt plan agy, xử lý sự cố, duyệt quyền, quota & account).

`<SKILL_DIR>` = thư mục chứa file SKILL.md này.

## Yêu cầu

$ARGUMENTS

Nếu phần trên trống hoặc chưa được thay bằng nội dung thật → lấy yêu cầu từ tin nhắn của user. Vẫn chưa rõ cần làm tính năng gì → hỏi user trước khi khởi tạo team.

## 0. Cấu hình (user sửa theo dự án; không nói gì thì dùng mặc định)

```
DOC_LANG           : tiếng Việt cho tài liệu; tiếng Anh cho code, comment, commit message
TEST_CMD           : (để trống → bạn tự xác định từ repo ở Phase 1)
LINT_CMD           : (như trên)
FLASH_MODEL        : auto     # auto = gemini-*-flash-high mới nhất trong `agy models`; task easy, tester
PRO_MODEL          : auto     # auto = gemini-*-pro-high mới nhất; task medium, code task hard, reviewer
OPUS_MODEL         : auto     # auto = model opus trong `agy models`; plan task hard, defender
AGY_ACCOUNTS       : auto     # auto = `hag list`; thứ tự ưu tiên khi xoay account agy
CLAUDE_ACCOUNTS    : auto     # auto = `hcc list`; fallback khi mọi account agy hết quota
MAX_PARALLEL_DEVS  : 3        # số pane dev tối đa chạy song song
TEST_LEVEL         : ask      # ask | basic | full — hỏi user ở Phase 0, mặc định basic
INDEPENDENT_REVIEW : ask      # ask | yes | no — reviewer agy review độc lập, chạy nền; mặc định yes
BATTLE_REVIEW      : auto     # auto | yes | no — review đối kháng ở Phase 1.5
MAX_BATTLE_ROUNDS  : 1
MAX_PLAN_ROUNDS    : 2        # số vòng sửa plan của worker trước khi hỏi user
MAX_BUG_LOOPS      : 3
AGENT_TIMEOUT_MS   : 1200000  # 20 phút; quá hạn mà worker chưa báo → bạn chủ động kiểm
```

## 1. Team

| Agent      | Vai trò                          | Model          | Nhãn pane                          | Làm việc ở                                   | Được ghi                          |
|------------|----------------------------------|----------------|------------------------------------|----------------------------------------------|-----------------------------------|
| pm (bạn)   | PM + BA, merge                   | claude         | `pm (claude - <model của bạn>)`    | `<ROOT>`, branch `feat/<slug>`               | `<TEAM>`, merge, không code production |
| dev-N      | Developer                        | easy `FLASH_MODEL`, medium `PRO_MODEL`, hard `OPUS_MODEL` plan → `PRO_MODEL` code | `dev-N (agy:<acct> - <model>)` | `<REPO>--dev-N`, branch `feat/<slug>-dev-N` | chỉ file brief cho phép           |
| tester     | QA / Tester                      | `FLASH_MODEL`  | `tester (agy:<acct> - <model>)`    | `<WT_TEST>`, branch `feat/<slug>-test`       | chỉ file test, fixture, test data |
| reviewer   | Review độc lập (tuỳ chọn)        | `PRO_MODEL`    | `reviewer (agy:<acct> - <model>)`  | `<ROOT>` (chỉ đọc)                           | chỉ `<TEAM>/reviews/`             |
| defender   | Bảo vệ plan ở battle review      | `OPUS_MODEL`   | `defender (agy:<acct> - <model>)`  | `<ROOT>` (chỉ đọc)                           | chỉ `<TEAM>/battle/`              |

Start flag mọi worker: `--model <model> --dangerously-skip-permissions --add-dir <TEAM>`. Không dùng `--mode plan` lúc start (bypass tự duyệt plan); plan mode bật bằng `shift+tab` trước mỗi brief (herdr-ops.md mục 4). Account agy chọn trước khi start, hết quota thì xoay account, mọi account agy hết thì worker chạy `claude` (herdr-ops.md mục 7).

Độ khó task (tasks.md ghi `model:`):
- `hard`: thay đổi xuyên module, data model, public API, bảo mật, concurrency, thuật toán không có khuôn mẫu trong repo → `OPUS_MODEL` lập plan, duyệt xong đổi sang `PRO_MODEL` code (Phase 2 bước 3).
- `medium`: logic mới trong một module, hoặc có khuôn mẫu sẵn trong repo → `PRO_MODEL` plan + code.
- `easy`: sửa nhỏ, cơ học (đổi text, config, rename, thêm field theo mẫu) → `FLASH_MODEL` plan + code.

Quy tắc vàng: mỗi worktree chỉ MỘT agent ghi tại một thời điểm; các task cùng wave không sửa chung file. Task độc lập cùng wave → chạy song song, mỗi task một pane dev + worktree riêng, tối đa `MAX_PARALLEL_DEVS`.

### Vòng đời pane

Mở khi workflow cần vai đó (công thức 0.4). Đóng khi hàng đợi của vai trống: mọi brief đã giao có dòng `STATUS:` cuối và bạn đã kiểm. Giữ pane qua các vòng sửa của cùng một task; pane dev đang mở được tái dùng cho task kế tiếp cùng model (dev đang chạy `PRO_MODEL` sau task hard nhận được task medium).

| Vai      | Mở                                        | Đóng                                                     |
|----------|-------------------------------------------|----------------------------------------------------------|
| dev-N    | Giao task cần thêm dev (≤ MAX_PARALLEL_DEVS) | Task đã merge và không còn task nào cùng model chờ     |
| tester   | Phase 1.5 (attack) hoặc Phase 3           | Xong lượt của mình; full test chạy nền thì đóng khi report cuối về |
| reviewer | Task đầu tiên merge xong (nếu INDEPENDENT_REVIEW = yes) | Hết task chờ review                         |
| defender | Đầu Phase 1.5                             | Cuối Phase 1.5                                           |
| battle (live) | Cùng lúc defender                    | Cùng lúc defender                                        |

Trước khi đóng: `git -C <worktree của vai> status --short` sạch (còn thay đổi → yêu cầu worker commit). Đóng bằng `herdr pane close <pane ID>`, chỉ pane bạn đã mở, rồi cập nhật bảng Panes của `board.md`. Agent mở lại không nhớ gì: brief phải trỏ tới file liên quan.

## 2. Nguyên tắc (bắt buộc)

1. Chỉ dẫn dài → file brief trong `<TEAM>/briefs/`, prompt worker bằng MỘT câu ngắn trỏ tới file đó.
2. Worker ghi kết quả vào file output trong brief, dòng cuối là một trong: `STATUS: PLAN_READY` | `STATUS: DONE` | `STATUS: BLOCKED — <lý do>` | `STATUS: NEED_INPUT — <câu hỏi>`. Trên màn hình chỉ trả lời một dòng: đường dẫn file.
3. **Không polling.** Mọi lần giao việc chạy `herdr agent prompt … --wait --timeout <AGENT_TIMEOUT_MS>` bằng Bash `run_in_background: true`; harness gọi bạn khi worker dừng (plan xong, hỏi, bị chặn, xong) hoặc hết timeout. Giữa chừng không `agent read/get/wait`, không `sleep`. Hết timeout → mới chủ động kiểm (herdr-ops.md mục 2).
4. Brief có ghi code (`T-nn`, `B-nn`, `TEST-FULL`) luôn plan trước: bạn chuyển worker sang plan mode, worker ghi plan ≤ 30 dòng ra `<TEAM>/plans/<ID>.md` với `STATUS: PLAN_READY`, bạn duyệt hoặc trả sửa rồi mới cho làm (herdr-ops.md mục 4). Brief chỉ-đọc / không sửa code (`REVIEW-*`, `TEST-1`, retest, battle) thực hiện ngay, không plan mode.
5. Không chờ việc phụ: review độc lập và test full chạy nền; bạn đi tiếp, xử lý kết quả khi thông báo về.
6. Mọi đường dẫn trong brief/prompt là tuyệt đối. Biến shell không giữ giữa các lần gọi Bash: dùng giá trị literal, tra `<TEAM>/team.env`.
7. `<TEAM>/board.md` là bộ nhớ của bạn: cập nhật sau mỗi sự kiện (mở/đóng pane, giao/nhận việc, tác vụ nền). Mất ngữ cảnh → đọc lại `board.md` + `team.env`.
8. Không tin báo cáo mù quáng: tự kiểm `git log`, `git diff --stat`, kết quả test trước khi merge.

## 3. Phase 0 — Khởi tạo

### 0.1 Kiểm tra
- `HERDR_ENV` phải bằng `1`; không → dừng, báo user.
- `git status` sạch; không → hỏi user (commit hay stash).
- Có đủ `jq`, `agy`, `git`, `herdr`, `hag`. Thiếu `hcc` → chỉ mất fallback claude: ghi chú vào `## Decisions`, không dừng.
- Tự chọn `<slug>` kebab-case ngắn.
- `<ROOT>/.team/<slug>/board.md` đã tồn tại → hỏi user: tiếp tục phiên cũ (đọc `board.md` + `team.env`, đối chiếu bảng Panes với `herdr agent list`, làm tiếp từ phase trên board, bỏ qua 0.2–0.4) hay đổi slug.
- Nhánh `feat/<slug>*` hoặc thư mục `<REPO>--*` của slug đã tồn tại → dừng, hỏi user. Không tự xoá.
- TEST_LEVEL / INDEPENDENT_REVIEW = `ask` → hỏi user MỘT lượt:
  - Mức test: **basic** (mặc định — dev tự test phần mình, tester chạy TEST_CMD + smoke theo AC, bạn chờ) hay **full** (thêm test plan, e2e, regression — chạy nền, bạn không chờ).
  - Review độc lập bởi một dev agy khác: **có** (mặc định, chạy nền) hay không.

### 0.2 Tạo branch, worktree test, role card, chọn model (MỘT lệnh Bash; chưa mở pane worker)

```bash
set -euo pipefail
SKILL_DIR="<SKILL_DIR>"
SLUG="<slug>"
ROOT=$(git rev-parse --show-toplevel)
REPO=$(basename "$ROOT")
BASE=$(git branch --show-current)
TEAM="$ROOT/.team/$SLUG"
WT_TEST="$(dirname "$ROOT")/$REPO--test"

MODELS=$(command agy models 2>/dev/null | awk '{print $1}')
FLASH_MODEL="<FLASH_MODEL nếu user đặt, không thì để trống>"
PRO_MODEL="<PRO_MODEL nếu user đặt, không thì để trống>"
OPUS_MODEL="<OPUS_MODEL nếu user đặt, không thì để trống>"
[ -n "$FLASH_MODEL" ] || FLASH_MODEL=$(echo "$MODELS" | grep -E '^gemini-.*-flash-high$' | sort -V | tail -1 || true)
[ -n "$PRO_MODEL" ]   || PRO_MODEL=$(echo "$MODELS" | grep -E '^gemini-.*-pro-high$' | sort -V | tail -1 || true)
[ -n "$OPUS_MODEL" ]  || OPUS_MODEL=$(echo "$MODELS" | grep -i opus | sort -V | tail -1 || true)
[ -n "$FLASH_MODEL" ] && [ -n "$PRO_MODEL" ] && [ -n "$OPUS_MODEL" ] || { echo "MODEL rỗng: flash='$FLASH_MODEL' pro='$PRO_MODEL' opus='$OPUS_MODEL'"; exit 1; }

mkdir -p "$TEAM"/{roles,briefs,plans,reports,reviews,bugs,battle}
EXCLUDE="$(git rev-parse --path-format=absolute --git-common-dir)/info/exclude"
mkdir -p "$(dirname "$EXCLUDE")"
grep -qxF '.team/' "$EXCLUDE" 2>/dev/null || echo '.team/' >> "$EXCLUDE"

git switch -c "feat/$SLUG"
git worktree add -b "feat/$SLUG-test" "$WT_TEST" "feat/$SLUG"

P_PM="$HERDR_PANE_ID"
herdr pane rename "$P_PM" "pm (claude - <model của bạn>)"

for r in dev tester reviewer; do
  cat "$SKILL_DIR/assets/roles/common.md" "$SKILL_DIR/assets/roles/$r.md" | sed \
    -e "s|{{ROOT}}|$ROOT|g" -e "s|{{TEAM}}|$TEAM|g" -e "s|{{SLUG}}|$SLUG|g" -e "s|{{BASE}}|$BASE|g" \
    -e "s|{{WT_TEST}}|$WT_TEST|g" > "$TEAM/roles/$r.md"
done

cat > "$TEAM/team.env" <<EOF
SLUG='$SLUG'
ROOT='$ROOT'
REPO='$REPO'
BASE='$BASE'
TEAM='$TEAM'
WT_TEST='$WT_TEST'
P_PM='$P_PM'
FLASH_MODEL='$FLASH_MODEL'
PRO_MODEL='$PRO_MODEL'
OPUS_MODEL='$OPUS_MODEL'
EOF
cat "$TEAM/team.env"; grep -l '{{' "$TEAM"/roles/*.md || echo "role cards OK"
```

Một trong 3 model rỗng, khối dừng giữa chừng, hoặc role card còn `{{` → dừng, báo user kèm output. Không chạy lại cả khối khi branch/worktree đã tạo.

### 0.3 Viết `<TEAM>/config.md` và `<TEAM>/board.md` (mẫu trong [references/templates.md](references/templates.md)), ghi TEST_LEVEL, INDEPENDENT_REVIEW, 3 model, danh sách account (`AGY_ACCOUNTS` / `CLAUDE_ACCOUNTS`, `auto` = `hag list` / `hcc list`). Báo user một dòng: đã khởi tạo, model dùng, bắt đầu Phase 1.

### 0.4 Công thức "Mở pane cho một worker" (dùng lại ở mọi phase)

```bash
set -euo pipefail
# dev-N: tạo worktree nếu chưa có
[ -d "<dirname ROOT>/<REPO>--dev-N" ] || git -C <ROOT> worktree add -b "feat/<slug>-dev-N" "<dirname ROOT>/<REPO>--dev-N" "feat/<slug>"
# ANCHOR: chưa có pane team nào đang mở → <P_PM>, DIR=right; đã có → pane team mở gần nhất, DIR=down
P=$(herdr pane split <ANCHOR> --direction <DIR> --cwd <thư mục làm việc của vai> --no-focus | jq -r '.result.pane.pane_id')
echo "PANE=$P"
# <acct>: account agy còn quota cho nhóm của <model> (herdr-ops.md mục 7)
herdr pane run "$P" 'eval "$(hag env <acct>)"'
herdr pane rename "$P" "<name> (agy:<acct> - <model>)"
herdr agent start <name> --kind agy --pane "$P" --timeout 90000 -- --model <model> --dangerously-skip-permissions --add-dir <TEAM>
herdr agent read <name> --source visible --lines 6
```

- Mọi account agy hết quota → nhánh claude: `herdr pane run "$P" 'eval "$(hcc env <acct>)"'`, nhãn `<name> (claude:<acct> - <model>)`, `herdr agent start <name> --kind claude --pane "$P" --timeout 90000 -- --model <opus|sonnet> --dangerously-skip-permissions --add-dir <TEAM>` (map model: herdr-ops.md mục 7).
- `$P` rỗng/`null` → dừng, báo user. `agent_not_ready` → herdr-ops.md mục 3.
- Ghi pane ID, nhãn, model, account vào bảng Panes của `board.md`.
- Giao việc lần đầu: brief cần plan → đưa worker về plan mode (herdr-ops.md mục 4.1), rồi gộp onboard + brief trong một prompt chạy nền:

```bash
herdr agent prompt <name> "Đọc role card <TEAM>/roles/<role>.md, rồi lập plan cho brief <TEAM>/briefs/<ID>.md" --wait --timeout <AGENT_TIMEOUT_MS>
```

  Brief thực hiện ngay (`REVIEW-*`, `TEST-1`): không bật plan mode, prompt "Đọc role card <TEAM>/roles/<role>.md, rồi thực hiện brief <TEAM>/briefs/<ID>.md".

## 4. Quy trình

### Phase 1 — Spec + Plan (bạn tự làm)
1. Khảo sát code, viết `<TEAM>/spec.md` (mục lục trong templates.md: mục tiêu, phạm vi, US-n, AC-n Given/When/Then, edge case, câu hỏi mở Q-n).
2. Viết `<TEAM>/design.md` (giải pháp, file bị ảnh hưởng, contract, rủi ro, TEST_CMD/LINT_CMD thực tế) và `<TEAM>/tasks.md`: mỗi task T-nn có mô tả, `model: easy | medium | hard` (mục 1), wave, file được phép sửa, phụ thuộc, AC, Definition of Done.
3. Tự kiểm: mọi AC có task phủ; task cùng wave không chung file; task nhỏ đủ để một dev agy làm trong một brief. Cập nhật TEST_CMD/LINT_CMD vào `config.md`.
4. Chạy Phase 1.5 nếu battle review được kích hoạt.
5. **GATE G1**: gom câu hỏi mở Q-n (kèm đề xuất mặc định) + tóm tắt spec ≤ 10 dòng + bảng task/model/wave + đường dẫn file (+ `BR-nn.md` nếu có). Nêu rõ nếu thêm dependency, đổi schema DB hay public API. Chỉ đi tiếp khi user duyệt. Chép task vào `board.md`.

### Phase 1.5 — Battle review (tuỳ chọn, defender + tester)
Ngưỡng — đạt ít nhất 2 trong 4: ≥ 6 task hoặc ≥ 3 wave; đổi schema DB / public API / thêm dependency; chạm ≥ 10 file hoặc nhiều package; user mô tả yêu cầu lớn / rủi ro cao.

1. `BATTLE_REVIEW = no` → bỏ. `auto` + không đạt ngưỡng → bỏ, ghi lý do vào `## Battle` của board. `auto` + đạt → hỏi user có/không (mặc định có). `yes` → chạy.
2. Mở pane `battle (live)` (split như 0.4, `--cwd <TEAM>`, không `agent start`), `herdr pane rename "$P" "battle (live)"`, `herdr pane run "$P" "touch <TEAM>/battle/log.md; tail -n +1 -F <TEAM>/battle/log.md"`.
3. Mở `defender` (OPUS_MODEL, cwd `<ROOT>`) và `tester` (FLASH_MODEL, cwd `<WT_TEST>`), giao song song `BR-01-defend` và `BR-01-attack` (templates.md mục 3). Lượt battle không cần plan mode: brief chỉ cho ghi đúng một file trong `<TEAM>/battle/`.
4. Có attack → `BR-01-rebut` cho defender.
5. Sau mỗi lượt append vào `log.md` (templates.md mục 3.5). Viết `<TEAM>/battle/BR-01.md`: mỗi `A-n` → ACCEPT | REJECT | ESCALATE, dòng cuối `VERDICT: ACCEPT | REWORK`.
6. `REWORK` → bạn tự sửa `design.md` / `tasks.md` theo các A-n được ACCEPT, lặp vòng `BR-02*`, tối đa `MAX_BATTLE_ROUNDS`. Hết vòng còn A-n critical → hỏi user.
7. Đóng `defender`, `tester`, `battle (live)`. Cập nhật board, lên G1.

### Phase 2 — Build (dev song song)
Với mỗi wave:
1. Viết brief từng task (templates.md mục 2), bước "Chuẩn bị": `git merge feat/<slug>` trong worktree dev. Ghi "Điểm vào" (file:symbol bạn đã khảo sát ở Phase 1) để worker khỏi dò lại codebase.
2. Gán task cho pane dev đang rảnh đúng model lập plan (easy → FLASH, medium → PRO, hard → OPUS), thiếu thì mở thêm (0.4) tới `MAX_PARALLEL_DEVS`. Mỗi task: plan mode → prompt lập plan (chạy nền).
3. Thông báo về: đọc `<TEAM>/plans/<ID>.md` → duyệt / trả sửa theo herdr-ops.md mục 4. Duyệt → prompt thực hiện (chạy nền). Task hard: duyệt xong đổi pane sang `PRO_MODEL` rồi mới cho code (herdr-ops.md mục 4.4). `NEED_INPUT` → trả lời hoặc hỏi user; `BLOCKED` → xử lý.
4. Report `DONE`: kiểm diff đúng phạm vi + test pass trong worktree dev (herdr-ops.md mục 4.5), rồi bạn merge `feat/<slug>-dev-N` vào `feat/<slug>` tại `<ROOT>`, chạy TEST_CMD. Conflict hoặc test đỏ → `git merge --abort`, brief sửa cho chính dev đó.
5. INDEPENDENT_REVIEW = yes → giao `REVIEW-T-nn` cho `reviewer` (thực hiện ngay, chạy nền, không chờ). Findings critical/major về sau → task `B-nn` (Phase 3b).
6. Hết wave → báo user 1–3 dòng; đóng pane hết việc.

### Phase 3 — Test (tester)
1. Điều kiện: mọi task đã merge vào `feat/<slug>`. Mở `tester` (0.4).
2. **basic**: brief `TEST-1` (thực hiện ngay, không plan mode) — merge `feat/<slug>` vào nhánh test, chạy TEST_CMD + LINT_CMD, smoke từng AC, viết `<TEAM>/test-report.md`, mỗi bug một file `<TEAM>/bugs/B-nn.md`. Bạn chờ (vẫn qua background) vì bước này ngắn.
3. **full**: brief `TEST-FULL` — thêm test plan, test tự động mới, e2e, regression, commit test. Chạy nền; bạn đi tiếp Phase 4, xử lý bug khi report về.

### Phase 3b — Sửa lỗi
1. Bug critical/major (từ test hay review độc lập) → task `B-nn`, giao dev của task gốc (pane đóng thì mở lại), theo đúng vòng plan → duyệt → làm → merge của Phase 2.
2. Retest: tester chạy lại test FAIL + toàn suite. Quá `MAX_BUG_LOOPS` còn critical/major → hỏi user. Minor → ghi vào summary.

### Phase 4 — Hoàn tất
1. Merge `feat/<slug>-test` (nếu có commit test) vào `feat/<slug>`, chạy TEST_CMD + LINT_CMD.
2. Tự kiểm độc lập: `git log --oneline <BASE>..feat/<slug>`, `git diff --stat <BASE>...feat/<slug>`.
3. Viết `<TEAM>/summary.md`: đã làm gì; trạng thái từng AC; commit; bug còn mở; review/test nền nào **đang chạy** (chưa có kết quả); những gì chưa verify; quyền đã tự duyệt.
4. **GATE G2**: user nghiệm thu. Tác vụ nền về sau có finding critical/major → báo user ngay, đề xuất Phase 3b. KHÔNG merge vào `<BASE>`, KHÔNG push, KHÔNG xoá worktree khi user chưa yêu cầu. Dọn → herdr-ops.md mục 6.

## 5. Giao tiếp với user
- Chỉ làm phiền user ở Phase 0 (mức test), GATE G1/G2, câu hỏi mở, quyền cần duyệt, leo thang.
- Gom câu hỏi một lượt, đánh số, kèm đề xuất mặc định.
- Cập nhật tiến độ 1–3 dòng khi xong mỗi phase/wave.

## 6. Đọc khi nào

| File | Khi nào |
|---|---|
| [references/herdr-ops.md](references/herdr-ops.md) | Trước lệnh `herdr agent` đầu tiên; khi duyệt plan, timeout, blocked, worker hỏi quyền, agent chết; trước khi mở pane và khi worker hết quota (mục 7); khi user yêu cầu dọn |
| [references/templates.md](references/templates.md) | Khi viết spec, brief, plan review, `config.md`, `board.md`, brief + phán quyết battle review |
| `assets/roles/*.md` | Không cần đọc — khối 0.2 tự sinh role card. Chỉ mở khi user muốn sửa vai trò |
