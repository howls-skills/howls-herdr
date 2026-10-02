# Mẫu file của PM

Mọi `<...>` thay bằng giá trị thật, đường dẫn tuyệt đối.

## 1. Spec + tasks (PM tự viết)

### 1.1 `<TEAM>/spec.md` — mục lục

```markdown
# Spec — <slug>
1. Bối cảnh & mục tiêu
2. Phạm vi / Ngoài phạm vi
3. User story: US-n — Là <ai>, tôi muốn <gì>, để <lợi ích>
4. Acceptance criteria: AC-n (gắn US-n) — Given <…> / When <…> / Then <…>
5. Business rules
6. Edge case, trạng thái lỗi, phân quyền
7. NFR (hiệu năng, bảo mật, i18n…) — chỉ khi liên quan
8. Giả định
9. Câu hỏi mở: Q-n — <câu hỏi> · Đề xuất: <mặc định>
10. Changelog: <thời gian> — <thay đổi>
```

### 1.2 `<TEAM>/tasks.md` — mỗi task một mục

```markdown
## T-nn — <tên ngắn>
- Mô tả: <1–3 câu>
- model: easy | medium | hard   # easy → FLASH; medium → PRO; hard → OPUS plan rồi PRO code
- Wave: <n>
- File được phép sửa: <danh sách>
- Phụ thuộc: <T-.. | không>
- AC: <AC-…>
- DoD: <tiêu chí + lệnh phải chạy xanh>
```

## 2. Brief — `<TEAM>/briefs/<ID>.md`

```markdown
# Brief <ID> → <agent>
- Worktree / branch: <đường dẫn> / <branch>
- Chuẩn bị: <vd: git merge feat/<slug> — cho dev/tester; "không có" nếu không cần>
- Quy trình: plan mode → ghi plan <TEAM>/plans/<ID>.md (≤ 30 dòng), STATUS: PLAN_READY → chờ PM duyệt → thực hiện
- Mục tiêu: <1–3 câu>
- AC liên quan: <AC-…> (xem <TEAM>/spec.md)
- Điểm vào: <file:symbol worker cần đọc trước — PM đã khảo sát>
- Tài liệu: <TEAM>/spec.md, <TEAM>/design.md, <TEAM>/tasks.md, <file review/bug nếu có>
- Được phép sửa: <danh sách file/thư mục>
- Không được sửa: <...>
- Definition of Done: <tiêu chí + lệnh phải chạy xanh>
- Output: <TEAM>/<reports|reviews|bugs>/<ID>.md — dòng cuối là STATUS
```

ID: `T-nn` (task), `REVIEW-T-nn` (review độc lập), `TEST-1` (test basic), `TEST-FULL`, `B-nn` (bug), `BR-nn-defend` / `BR-nn-attack` / `BR-nn-rebut` (brief battle vòng nn), `BR-nn` (phán quyết của PM). Spec/design/tasks do PM tự viết, không cần brief.

### 2.1 Plan — `<TEAM>/plans/<ID>.md` (worker viết)

```markdown
# Plan <ID> — vòng <K>
- Các bước: <1. … 2. …>
- File sẽ sửa: <danh sách — phải nằm trong "Được phép sửa">
- Lệnh sẽ chạy: <TEST_CMD, LINT_CMD, …>
- Rủi ro: <…>
STATUS: PLAN_READY
```

### 2.2 `<TEAM>/briefs/REVIEW-T-nn.md` → `reviewer`

```markdown
# Brief REVIEW-T-nn → reviewer
- Worktree / branch: <ROOT> (chỉ đọc) / feat/<slug>
- Chuẩn bị: không có
- Quy trình: thực hiện ngay, không qua plan; không chạy test/lint/build (PM đã chạy)
- Mục tiêu: review độc lập `git -C <ROOT> diff <merge-base>..<merge commit>` của T-nn theo spec, design, tasks.
- Tài liệu: <TEAM>/spec.md, <TEAM>/design.md, <TEAM>/tasks.md, <TEAM>/reports/T-nn.md
- Được phép sửa: chỉ <TEAM>/reviews/REVIEW-T-nn.md
- Không được sửa: mọi file code, mọi file khác trong <TEAM>
- Định dạng: mỗi finding một mục `R-n` gồm file:dòng · vấn đề · mức (critical | major | minor) · đề xuất
- Output: <TEAM>/reviews/REVIEW-T-nn.md — dòng áp chót `VERDICT: OK | ISSUES`, dòng cuối là STATUS
```

### 2.3 `<TEAM>/briefs/TEST-1.md` (basic) / `TEST-FULL.md` → `tester`

```markdown
# Brief TEST-1 → tester
- Worktree / branch: <WT_TEST> / feat/<slug>-test
- Chuẩn bị: git merge feat/<slug>
- Quy trình: thực hiện ngay, không qua plan
- Mục tiêu: chạy TEST_CMD + LINT_CMD, smoke từng AC.
- Tài liệu: <TEAM>/spec.md, <TEAM>/config.md
- Được phép sửa: <TEAM>/test-report.md, <TEAM>/bugs/
- Không được sửa: mọi file code production
- Definition of Done: mỗi AC có PASS | FAIL kèm bằng chứng; mỗi bug một file B-nn
- Output: <TEAM>/test-report.md — dòng cuối là STATUS
```

`TEST-FULL` khác: Quy trình plan mode → ghi plan <TEAM>/plans/TEST-FULL.md → chờ PM duyệt → thực hiện; Mục tiêu thêm test plan, test tự động mới, e2e, regression; Được phép sửa thêm file test, fixture, test data (commit trên `feat/<slug>-test`); Output `<TEAM>/test-report.md` như trên.

### 2.4 Bug — `<TEAM>/bugs/B-nn.md` (tester / PM viết)

```markdown
# B-nn — <tiêu đề>
- Nguồn: TEST-1 | TEST-FULL | REVIEW-T-nn (R-n)
- Mức: critical | major | minor
- AC / task liên quan: <AC-… / T-nn>
- Tái hiện: <các bước / lệnh>
- Kỳ vọng / Thực tế: <…>
- Bằng chứng: <log, output>
```

## 3. Brief battle review — Phase 1.5

Lượt battle không qua plan mode: brief chỉ cho ghi đúng một file trong `<TEAM>/battle/`.

### 3.1 `<TEAM>/briefs/BR-nn-defend.md` → `defender`

```markdown
# Brief BR-nn-defend → defender
- Worktree / branch: <ROOT> (chỉ đọc) / feat/<slug>
- Chuẩn bị: không có
- Quy trình: thực hiện ngay, không qua plan
- Mục tiêu: bảo vệ design của PM trước vòng công kích của tester. Không sửa design.
- Tài liệu: <TEAM>/spec.md, <TEAM>/design.md, <TEAM>/tasks.md
- Được phép sửa: chỉ <TEAM>/battle/BR-nn-defend.md
- Không được sửa: mọi file code, <TEAM>/design.md, <TEAM>/tasks.md
- Nội dung bắt buộc: vì sao chọn phương án này · phương án nào đã loại và tại sao · rủi ro đã lường + cách chặn · chỗ yếu nhất
- Output: <TEAM>/battle/BR-nn-defend.md — dòng cuối là STATUS
```

### 3.2 `<TEAM>/briefs/BR-nn-attack.md` → `tester`

```markdown
# Brief BR-nn-attack → tester
- Worktree / branch: <WT_TEST> / feat/<slug>-test
- Chuẩn bị: không có
- Quy trình: thực hiện ngay, không qua plan
- Mục tiêu: công kích design — tìm chỗ hỏng trước khi code, không đề xuất viết lại từ đầu.
- Tài liệu: <TEAM>/spec.md, <TEAM>/design.md, <TEAM>/tasks.md
- Được phép sửa: chỉ <TEAM>/battle/BR-nn-attack.md
- Không được sửa: mọi file code, <TEAM>/design.md, <TEAM>/tasks.md — CẤM sửa design, chỉ chỉ ra vấn đề
- Bắt buộc soi: AC nào chưa task nào phủ · edge case và trạng thái lỗi thiếu · rủi ro regression · giả định ngầm · chi phí bảo trì
- Định dạng: mỗi luận điểm một mục `A-n` gồm vấn đề · kịch bản hỏng cụ thể · mức (critical | major | minor) · đề xuất
- Output: <TEAM>/battle/BR-nn-attack.md — dòng cuối là STATUS
```

### 3.3 `<TEAM>/briefs/BR-nn-rebut.md` → `defender`

```markdown
# Brief BR-nn-rebut → defender
- Worktree / branch: <ROOT> (chỉ đọc) / feat/<slug>
- Chuẩn bị: không có
- Quy trình: thực hiện ngay, không qua plan
- Mục tiêu: phản biện từng luận điểm A-n của tester. Không sửa design.
- Tài liệu: <TEAM>/battle/BR-nn-attack.md, <TEAM>/design.md
- Được phép sửa: chỉ <TEAM>/battle/BR-nn-rebut.md
- Không được sửa: mọi file code, <TEAM>/design.md, <TEAM>/tasks.md
- Nội dung bắt buộc: mỗi A-n một dòng — ĐỒNG Ý (design nên sửa gì) hoặc PHẢN BÁC (lý do/dẫn chứng)
- Output: <TEAM>/battle/BR-nn-rebut.md — dòng cuối là STATUS
```

### 3.4 Phán quyết — `<TEAM>/battle/BR-nn.md` (PM viết)

```markdown
# Battle review BR-nn — <slug>
Design: <TEAM>/design.md · Defend: <TEAM>/battle/BR-nn-defend.md · Attack: <TEAM>/battle/BR-nn-attack.md · Rebut: <TEAM>/battle/BR-nn-rebut.md

| A-n | Mức | Defender | Phán quyết | Lý do / việc phải làm |
|-----|-----|----------|------------|-----------------------|
| A-1 | critical \| major \| minor | ĐỒNG Ý \| PHẢN BÁC | ACCEPT \| REJECT \| ESCALATE | <ACCEPT: PM sửa gì trong design/tasks; REJECT: vì sao bác; ESCALATE: câu hỏi cho user> |

Vòng: nn / MAX_BATTLE_ROUNDS · ACCEPT: <số> · REJECT: <số> · ESCALATE: <số>

VERDICT: ACCEPT
```

Dòng cuối là `VERDICT: ACCEPT` (đi thẳng lên G1) hoặc `VERDICT: REWORK` (PM sửa `design.md` / `tasks.md` rồi chạy vòng `BR-(nn+1)`).

### 3.5 Transcript live — `<TEAM>/battle/log.md` (PM append, pane `battle (live)` tail -F)

```bash
{ printf '\n── [%s] %s\n' "$(date +%H:%M)" "<ai> → <việc> (<file>)"; cat <file>; } >> <TEAM>/battle/log.md
```

Append sau mỗi sự kiện: giao brief, defend/attack/rebut xong, phán quyết. Sự kiện không gắn file thì bỏ `cat`.

## 4. Config — `<TEAM>/config.md`

```markdown
# Config — <slug>
- DOC_LANG: <...>
- TEST_CMD: <lệnh thật | "chưa xác định — PM ghi ở design.md">
- LINT_CMD: <như trên>
- FLASH_MODEL: <model>
- PRO_MODEL: <model>
- OPUS_MODEL: <model>
- AGY_ACCOUNTS: <acct, …>
- CLAUDE_ACCOUNTS: <acct, … | không có hcc>
- TEST_LEVEL: basic | full
- INDEPENDENT_REVIEW: yes | no
```

## 5. Board — `<TEAM>/board.md`

```markdown
# Board — <slug>
Phase: <0–4> | Wave: <n> | Cập nhật: <thời gian>

## Panes
| Agent | Pane ID | Nhãn | Model | Account | Trạng thái | Ghi chú |
|-------|---------|------|-------|---------|------------|---------|
| pm | <P_PM> | pm (claude - <model>) | <model> | — | open | pane gốc |
Trạng thái: open | closed. Nhãn = `<name> (agy:<acct> - <model>)` hoặc `<name> (claude:<acct> - <model>)`.

## Tasks
| Task | Owner | Model | Wave | Status | Plan round | Output | Ghi chú |
|------|-------|-------|------|--------|------------|--------|---------|
Model: easy | medium | hard. Status: TODO → PLANNING → PLAN_APPROVED → IN_PROGRESS → DONE → MERGED (sai phạm vi / merge lỗi → CHANGES)

## Background
| Tác vụ | Agent | Bắt đầu | Hạn timeout | Trạng thái |
|--------|-------|---------|-------------|------------|
Trạng thái: running | returned | timeout. Tác vụ = ID brief + bước (plan | làm | wait).

## Battle
| Vòng | Verdict | ACCEPT | REJECT | ESCALATE | File | Log |
|------|---------|--------|--------|----------|------|-----|
Bỏ qua battle review thì ghi một dòng lý do thay cho bảng (vd: `BATTLE_REVIEW=auto, không đạt ngưỡng (3 task, 1 wave) — bỏ qua`). Có chạy thì cột Log trỏ `<TEAM>/battle/log.md`.

## Bugs
| Bug | Severity | Owner | Status | Loop |
|-----|----------|-------|--------|------|

## Review độc lập
| Task | Verdict | Findings critical/major | Xử lý |
|------|---------|-------------------------|-------|

## Approvals (plan và quyền đã duyệt thay user)

## Decisions (câu trả lời, quyết định của user, kết quả spike)
```
