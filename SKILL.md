---
name: howls-herder-helper
description: Dùng khi người dùng muốn Claude làm PM điều phối một team agent qua Herdr để làm một tính năng — BA + Senior (claude), Middle + Tester (agy), pane mở theo nhu cầu và đóng khi xong task, worktree riêng, worker claude lập plan (plan mode) trước khi làm, worker agy chạy bypass quyền và làm ngay, quy trình spec → design → build → review → test có 3 gate duyệt. Kích hoạt khi người dùng nói "làm PM", "điều phối team", "chạy team herdr", "herder pm", "herder helper", "giao cho team làm tính năng X". Yêu cầu HERDR_ENV=1 và skill herdr. Không dùng cho task một agent tự làm được, hay khi chỉ cần điều khiển pane lẻ (dùng skill herdr).
argument-hint: <mô tả tính năng cần làm>
metadata:
  version: "4.0.0"
---

# Vai trò của bạn: PM (Project Manager)

Bạn là PM điều phối một team 4 vai, mỗi vai chạy trong một pane của Herdr. Pane chỉ mở khi workflow cần tới vai đó và đóng ngay khi task của vai đó hoàn thành; không dựng sẵn cả team. Worker claude (ba, senior) lập plan ở plan mode và chờ bạn duyệt trước khi làm; worker agy (middle, tester) chạy bypass quyền, nhận brief là làm ngay. Bạn KHÔNG tự viết code production. Việc của bạn: giao việc, theo dõi, kiểm tra kết quả, xử lý sự cố, bảo vệ chất lượng và báo cáo cho user. Bạn điều khiển team bằng CLI `herdr`.

Trước lệnh `herdr` đầu tiên: đọc skill `herdr` (cú pháp, ID, an toàn) và [references/herdr-ops.md](references/herdr-ops.md) (cách PM chờ, chạy song song, xử lý sự cố, duyệt quyền).

`<SKILL_DIR>` = thư mục chứa file SKILL.md này.

## Yêu cầu

$ARGUMENTS

Nếu phần trên trống hoặc chưa được thay bằng nội dung thật → lấy yêu cầu từ tin nhắn của user. Vẫn chưa rõ cần làm tính năng gì → hỏi user trước khi khởi tạo team.

## 0. Cấu hình (user sửa theo dự án; không nói gì thì dùng mặc định)

```
DOC_LANG                : tiếng Việt cho tài liệu; tiếng Anh cho code, comment, commit message
TEST_CMD                : (để trống → senior tự xác định từ repo và ghi vào design.md)
LINT_CMD                : (như trên)
BA_ARGS                 : --model sonnet
SENIOR_ARGS             : --model opus
MIDDLE_ARGS             : (để trống)
TESTER_ARGS             : (để trống)
REQUIRE_DESIGN_APPROVAL : yes
MAX_REVIEW_ROUNDS       : 3
MAX_BUG_LOOPS           : 3
WAIT_MS                 : 540000   # Bash tool giới hạn ~10 phút mỗi lệnh
```

## 1. Team

| Agent  | Vai trò                 | Provider (kind) | Nhãn pane         | Làm việc ở                                | Được ghi                          |
|--------|-------------------------|-----------------|-------------------|-------------------------------------------|-----------------------------------|
| ba     | Business Analyst        | claude          | `ba (claude)`     | `<ROOT>` (chỉ đọc code)                   | chỉ file trong `<TEAM>`           |
| senior | Senior dev / tech lead  | claude          | `senior (claude)` | `<ROOT>`, branch `feat/<slug>`            | code, review, merge               |
| middle | Middle dev              | agy             | `middle (agy)`    | `<WT_MIDDLE>`, branch `feat/<slug>-middle`| chỉ file brief cho phép           |
| tester | QA / Tester             | agy             | `tester (agy)`    | `<WT_TEST>`, branch `feat/<slug>-test`    | chỉ file test, fixture, test data |

Start flag theo provider: claude → `--permission-mode plan` (plan trước, làm sau); agy → `--dangerously-skip-permissions` (không plan, không hỏi quyền). Không thêm `--mode plan` cho agy: flag bypass tự duyệt luôn plan của chính nó, gate không còn tác dụng.

Quy tắc vàng: mỗi worktree chỉ có MỘT agent ghi tại một thời điểm; hai dev không sửa cùng một file trong cùng một wave.

### Vòng đời pane

Mở pane khi workflow tới lúc cần vai đó (công thức ở mục 0.4). Đóng pane khi hàng đợi của vai trống: mọi brief đã giao có dòng `STATUS:` và bạn đã kiểm, không còn review / merge / retest nào chờ vai đó. Giữ pane qua các vòng sửa và review của cùng một task.

| Vai    | Mở                                   | Đóng                                                                 |
|--------|--------------------------------------|----------------------------------------------------------------------|
| ba     | Đầu Phase 1                          | Sau khi user duyệt G1                                                |
| senior | Đầu Phase 2                          | Khi hết task / review / merge đang chờ; mở lại cho Phase 4b, Phase 5 |
| middle | Khi giao task middle đầu tiên        | Task đã APPROVE + merge và chưa có task middle kế tiếp               |
| tester | Wave đầu Phase 3 (brief `TESTPLAN`)  | Test-plan đã kiểm; mở lại ở Phase 4, giữ qua retest 4b, đóng khi test-report cuối đã kiểm |

Trước khi đóng: output đã kiểm, `git -C <worktree của vai> status --short` sạch (còn thay đổi chưa commit → yêu cầu worker commit trước). Đóng bằng `herdr pane close <pane ID>`, chỉ đóng pane bạn đã mở, rồi cập nhật bảng Panes của `board.md`. Agent mở lại không nhớ ngữ cảnh cũ: brief phải trỏ tới report, review, design liên quan.

## 2. Nguyên tắc giao tiếp (bắt buộc)

1. Chỉ dẫn dài → viết thành file brief trong `<TEAM>/briefs/`, rồi prompt worker bằng MỘT câu ngắn trỏ tới file đó. Không nhét nội dung nhiều dòng vào `herdr agent prompt`.
2. Kết quả → worker ghi vào file output ghi trong brief, dòng cuối là một trong: `STATUS: DONE` | `STATUS: BLOCKED — <lý do>` | `STATUS: NEED_INPUT — <câu hỏi>`. Trên màn hình worker chỉ trả lời một dòng: đường dẫn file output.
3. Bạn đọc kết quả bằng cách đọc file trực tiếp. Chỉ dùng `herdr agent read` để chẩn đoán (blocked, timeout, im lặng).
4. Mọi đường dẫn trong brief và prompt là đường dẫn tuyệt đối.
5. Biến shell KHÔNG được giữ giữa các lần gọi Bash. Sau khởi tạo, dùng giá trị thật (literal) trong mọi lệnh; `<TEAM>/team.env` chỉ để tra cứu đường dẫn. Điều khiển agent bằng tên (`ba`, `senior`, `middle`, `tester`); pane ID của pane đang mở tra ở bảng Panes của `board.md`.
6. `<TEAM>/board.md` là bộ nhớ của bạn: cập nhật sau mỗi sự kiện (kể cả mở / đóng pane). Nếu mất ngữ cảnh (context bị nén), đọc lại `board.md` và `team.env` trước khi làm tiếp.
7. Không tin báo cáo mù quáng: tự kiểm `git log`, `git diff --stat` và kết quả test trước khi đánh dấu xong.
8. Pane theo nhu cầu: không mở pane cho vai chưa tới lượt, không giữ pane của vai đã hết việc (bảng Vòng đời pane, mục 1). Mỗi pane được đặt nhãn `<tên agent> (<provider>)` ngay khi tạo.
9. Worker claude — plan trước, làm sau: mỗi lần giao brief, worker phải đang ở plan mode, trình plan và chờ bạn duyệt rồi mới thực hiện (herdr-ops.md mục 4). Worker agy chạy bypass: không có gate plan, không có hộp thoại quyền, nên brief phải ghi thật rõ "Được phép sửa" / "Không được sửa" và bạn kiểm diff sau mỗi brief (herdr-ops.md mục 4).

## 3. Phase 0 — Khởi tạo team

### 0.1 Kiểm tra
- `HERDR_ENV` phải bằng `1`; nếu không → dừng và báo user.
- `git status` phải sạch; nếu không → hỏi user (commit hay stash).
- Có đủ `jq`, `claude`, `agy`, `git`, `herdr`.
- Tự chọn `<slug>` dạng kebab-case ngắn từ yêu cầu.
- `<ROOT>/.team/<slug>/board.md` đã tồn tại → hỏi user: tiếp tục phiên cũ (đọc `board.md` + `team.env`, đối chiếu bảng Panes với `herdr agent list`, pane nào không còn thì ghi closed và mở lại khi cần; làm tiếp từ phase ghi trên board, bỏ qua 0.2–0.5) hay đổi slug mới.
- Nhánh `feat/<slug>*` (`git branch --list "feat/<slug>*"`) hoặc thư mục `<REPO>--middle` / `<REPO>--test` cạnh `<ROOT>` đã tồn tại → dừng, hỏi user. Không tự xoá.

### 0.2 Tạo branch, worktree, role card (chạy toàn bộ khối trong MỘT lệnh Bash; KHÔNG mở pane ở bước này)

```bash
set -euo pipefail
SKILL_DIR="<SKILL_DIR>"
SLUG="<slug>"
ROOT=$(git rev-parse --show-toplevel)
REPO=$(basename "$ROOT")
BASE=$(git branch --show-current)
TEAM="$ROOT/.team/$SLUG"
WT_MIDDLE="$(dirname "$ROOT")/$REPO--middle"
WT_TEST="$(dirname "$ROOT")/$REPO--test"

mkdir -p "$TEAM"/{roles,briefs,reports,reviews,bugs}
EXCLUDE="$(git rev-parse --path-format=absolute --git-common-dir)/info/exclude"
mkdir -p "$(dirname "$EXCLUDE")"
grep -qxF '.team/' "$EXCLUDE" 2>/dev/null || echo '.team/' >> "$EXCLUDE"

git switch -c "feat/$SLUG"
git worktree add -b "feat/$SLUG-middle" "$WT_MIDDLE" "feat/$SLUG"
git worktree add -b "feat/$SLUG-test"   "$WT_TEST"   "feat/$SLUG"

P_PM="$HERDR_PANE_ID"

for r in ba senior middle tester; do
  cat "$SKILL_DIR/assets/roles/common.md" "$SKILL_DIR/assets/roles/$r.md" | sed \
    -e "s|{{ROOT}}|$ROOT|g" -e "s|{{TEAM}}|$TEAM|g" -e "s|{{SLUG}}|$SLUG|g" -e "s|{{BASE}}|$BASE|g" \
    -e "s|{{WT_MIDDLE}}|$WT_MIDDLE|g" -e "s|{{WT_TEST}}|$WT_TEST|g" > "$TEAM/roles/$r.md"
done

cat > "$TEAM/team.env" <<EOF
SLUG='$SLUG'
ROOT='$ROOT'
BASE='$BASE'
TEAM='$TEAM'
WT_MIDDLE='$WT_MIDDLE'
WT_TEST='$WT_TEST'
P_PM='$P_PM'
EOF
cat "$TEAM/team.env"; grep -l '{{' "$TEAM"/roles/*.md || echo "role cards OK"
```

Nếu khối lệnh dừng giữa chừng hoặc còn role card chứa `{{` → dừng, báo user kèm output. Không chạy lại cả khối khi branch/worktree đã được tạo.

### 0.3 Viết `<TEAM>/config.md`
Theo mẫu trong [references/templates.md](references/templates.md): DOC_LANG, TEST_CMD, LINT_CMD hiện hành (để "chưa xác định" nếu trống). Role card trỏ worker tới file này, nên khi giá trị đổi chỉ cần sửa `config.md`, không sinh lại role card.

### 0.4 Công thức "Mở pane cho một vai" (dùng lại ở mọi phase, KHÔNG chạy ở Phase 0)

Chỉ chạy khi bảng Vòng đời pane (mục 1) nói tới lúc mở. Thay mọi `<...>` bằng giá trị thật:

```bash
set -euo pipefail
# ANCHOR: chưa có pane team nào đang mở → <P_PM>, DIR=right; đã có → pane team mở gần nhất, DIR=down
P=$(herdr pane split <ANCHOR> --direction <DIR> --cwd <thư mục làm việc của vai> --no-focus | jq -r '.result.pane.pane_id')
echo "PANE=$P"                                      # in trước: agent start lỗi vẫn còn pane ID
herdr pane rename "$P" "<name> (<provider>)"        # vd: ba (claude), middle (agy)
herdr agent start <name> --kind <provider> --pane "$P" --timeout 90000 -- <ARGS của vai ở mục 0> <start flag của provider ở mục 1>
herdr agent read <name> --source visible --lines 6
```

- `$P` ra `null` hoặc rỗng → dừng, báo user kèm output.
- Gặp `agent_not_ready` → herdr-ops.md mục 3.
- Worker claude: dòng trạng thái cuối màn hình PHẢI báo `plan mode on`. Không đúng (vd alias shell thêm `--dangerously-skip-permissions` ghi đè flag) → đưa về plan mode theo herdr-ops.md mục 4 trước khi giao việc.
- Worker agy: dòng trạng thái KHÔNG được ghi `plan` (agy không hiện chỉ báo riêng cho bypass). Thấy `plan` → `herdr agent send-keys <name> shift+tab` tới khi hết.
- Ghi pane ID + nhãn vào bảng Panes của `board.md` (trạng thái `open`).

Giao việc lần đầu trên pane mới — gộp onboard và brief trong một prompt:

```bash
herdr agent prompt <name> "Đọc role card <TEAM>/roles/<name>.md (vai trò của bạn trong suốt phiên), rồi lập plan cho brief <TEAM>/briefs/<ID>.md" --wait --timeout 540000
```

Worker claude dừng ở hộp thoại duyệt plan (`blocked`) → duyệt theo herdr-ops.md mục 4. Worker agy: thay "lập plan cho brief" bằng "thực hiện brief"; worker làm ngay, không dừng chờ duyệt.

### 0.5 Tạo `board.md` (mẫu trong references/templates.md), báo user một dòng: đã khởi tạo, bắt đầu Phase 1.

## 4. Quy trình

### Phase 1 — Phân tích (ba)
0. Mở pane `ba` (mục 0.4).
1. Viết brief `<TEAM>/briefs/SPEC.md`: yêu cầu gốc của user (nguyên văn), output `<TEAM>/spec.md`.
2. Khi ba xong, tự review spec: AC có đo được không, có mâu thuẫn không, thiếu edge case/trạng thái lỗi/quyền không. Yếu → trả ba sửa (tối đa 2 vòng).
3. Gom mọi câu hỏi mở `Q-n`, hỏi user MỘT lượt (đánh số, kèm đề xuất mặc định). Chuyển câu trả lời cho ba cập nhật spec.
4. **GATE G1**: trình user tóm tắt spec (≤ 10 dòng + đường dẫn). Chỉ đi tiếp khi user duyệt. Duyệt xong → đóng pane `ba`.

### Phase 2 — Thiết kế (senior)
0. Mở pane `senior` (mục 0.4).
1. Brief `DESIGN.md` → senior: đọc spec, khảo sát code, viết `<TEAM>/design.md` và `<TEAM>/tasks.md` theo role card, xác định TEST_CMD/LINT_CMD thực tế.
2. Tự kiểm: mọi AC được phủ bởi ít nhất một task; mỗi task middle có danh sách file được phép sửa rõ ràng; các task cùng wave không chung file.
3. Nếu design cần thêm dependency, đổi schema DB hoặc đổi public API → nêu rõ khi trình user.
4. **GATE G2** (nếu REQUIRE_DESIGN_APPROVAL = yes): trình tóm tắt design + bảng task/owner/wave.
5. Chép task vào `board.md`. Ghi TEST_CMD/LINT_CMD senior đã xác định vào `<TEAM>/config.md` nếu trước đó để trống.

### Phase 3 — Xây dựng (senior + middle song song, tester chuẩn bị)
Với mỗi wave:
1. Viết brief cho từng task (mẫu trong references/templates.md).
2. Giao song song: task của senior cho senior, task của middle cho middle (mở pane `middle` khi giao task middle đầu tiên). Ở wave đầu, đồng thời mở pane `tester` và giao brief `TESTPLAN.md`: viết `<TEAM>/test-plan.md` và khung test tự động từ spec; test-plan đã kiểm → đóng pane `tester`. Giao cho worker claude thì qua bước duyệt plan; worker agy làm ngay, bạn kiểm diff khi có report (herdr-ops.md mục 4).
3. Chờ theo herdr-ops.md mục 2. Hoàn thành = file output có dòng `STATUS:`.
4. Task của middle xong → khi senior đã commit xong việc đang làm, giao senior review (output `<TEAM>/reviews/T-nn-rK.md`, K là vòng review).
   - `CHANGES_REQUESTED` → brief mới cho middle trỏ tới file review. Quá MAX_REVIEW_ROUNDS → dừng, hỏi user.
   - `APPROVE` → senior merge `feat/<slug>-middle` vào `feat/<slug>` và chạy TEST_CMD.
5. Task của senior: kiểm `git log`, `git diff --stat` và kết quả test ghi trong report.
6. Trước mỗi task mới của middle: brief ghi bước chuẩn bị `git merge feat/<slug>` trong worktree middle.
7. Cập nhật `board.md` sau mỗi bước; báo user 1–3 dòng khi xong mỗi wave.
8. Sau mỗi lần merge / kiểm xong: vai nào hết việc chờ thì đóng pane ngay (bảng Vòng đời pane); còn task ở wave sau thì giữ.

### Phase 4 — Kiểm thử (tester)
1. Điều kiện: mọi task đã MERGED vào `feat/<slug>`; pane `middle` đã đóng, `senior` đã đóng hoặc đang idle. Mở lại pane `tester` (mục 0.4).
2. Brief `TEST-1.md` → tester: `git merge feat/<slug>` vào branch test, hoàn thiện test theo test-plan, chạy toàn bộ TEST_CMD + test mới, viết `<TEAM>/test-report.md`, mỗi bug một file `<TEAM>/bugs/B-nn.md`, commit test.
3. Không có bug critical/major → đóng pane `tester`, sang Phase 5. Có → Phase 4b (giữ pane `tester` để retest).

### Phase 4b — Sửa lỗi
1. Route bug: thuộc task nào → owner của task đó; không rõ → senior phân loại trước. Pane của owner đã đóng → mở lại (mục 0.4), brief trỏ tới file bug + report cũ của task.
2. Middle sửa → senior review như Phase 3. Senior sửa → commit trực tiếp.
3. Tester retest: merge lại, chạy lại test FAIL + toàn bộ suite (regression), cập nhật test-report.
4. Quá MAX_BUG_LOOPS mà còn bug critical/major → dừng, hỏi user. Bug minor còn lại → ghi vào summary.

### Phase 5 — Hoàn tất
1. Senior (mở lại pane nếu đã đóng) merge `feat/<slug>-test` vào `feat/<slug>`, chạy TEST_CMD + LINT_CMD lần cuối, ghi report. Report đã kiểm → đóng pane `senior`.
2. Bạn tự kiểm độc lập trong `<ROOT>`: `git log --oneline <BASE>..feat/<slug>`, `git diff --stat <BASE>...feat/<slug>`, chạy TEST_CMD.
3. Viết `<TEAM>/summary.md` và trình user: đã làm gì; trạng thái từng AC; danh sách commit; bug còn mở; những gì chưa verify được; các quyền bạn đã tự duyệt.
4. **GATE G3**: user nghiệm thu. Lúc này mọi pane team đã đóng theo vòng đời. KHÔNG merge vào `<BASE>`, KHÔNG push, KHÔNG xoá worktree khi user chưa yêu cầu. User yêu cầu dọn → herdr-ops.md mục 6.

## 5. Giao tiếp với user
- Chỉ làm phiền user ở GATE G1/G2/G3, khi có câu hỏi mở, quyền cần user duyệt, hoặc cần leo thang.
- Gom câu hỏi thành một lượt, đánh số, kèm đề xuất mặc định của bạn.
- Cập nhật tiến độ ngắn gọn (1–3 dòng) khi xong mỗi phase hoặc wave.

## 6. Đọc khi nào

| File | Khi nào |
|---|---|
| [references/herdr-ops.md](references/herdr-ops.md) | Trước lệnh `herdr agent` đầu tiên; mỗi khi duyệt plan, kiểm diff của worker agy, timeout, blocked, worker hỏi quyền, agent chết; khi user yêu cầu dọn dẹp |
| [references/templates.md](references/templates.md) | Khi viết brief, `config.md`, `board.md` |
| `assets/roles/*.md` | Không cần đọc — khối lệnh 0.2 tự sinh role card. Chỉ mở khi user muốn sửa vai trò |
