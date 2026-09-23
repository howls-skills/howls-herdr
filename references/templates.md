# Mẫu file của PM

Mọi `<...>` thay bằng giá trị thật, đường dẫn tuyệt đối.

## 1. Brief — `<TEAM>/briefs/<ID>.md`

```markdown
# Brief <ID> → <agent>
- Worktree / branch: <đường dẫn> / <branch>
- Chuẩn bị: <vd: git merge feat/<slug> — chỉ cho middle/tester; "không có" nếu không cần>
- Quy trình: <worker claude: lập plan ở plan mode → chờ PM duyệt (bypass) → thực hiện | worker agy: thực hiện ngay, không qua plan>
- Mục tiêu: <1–3 câu>
- AC liên quan: <AC-…> (xem <TEAM>/spec.md)
- Tài liệu: <TEAM>/spec.md, <TEAM>/design.md, <file review/bug nếu có>
- Được phép sửa: <danh sách file/thư mục>
- Không được sửa: <...>
- Definition of Done: <tiêu chí + lệnh phải chạy xanh>
- Output: <TEAM>/<reports|reviews|bugs>/<ID>.md — dòng cuối là STATUS
```

ID: `SPEC`, `DESIGN`, `TESTPLAN`, `T-nn` (task), `T-nn-rK` (review vòng K), `TEST-n` (lần test), `B-nn` (bug), `BR-nn-defend` / `BR-nn-attack` / `BR-nn-rebut` (brief battle review vòng nn), `BR-nn` (phán quyết của PM cho vòng đó).

## 2. Brief battle review — Phase 2.5

### 2.1 `<TEAM>/briefs/BR-nn-defend.md` → `senior`

```markdown
# Brief BR-nn-defend → senior
- Worktree / branch: <ROOT> / feat/<slug>
- Chuẩn bị: không có
- Quy trình: lập plan ở plan mode → chờ PM duyệt (bypass) → thực hiện
- Mục tiêu: bảo vệ design của chính bạn trước vòng công kích của tester. Không sửa design ở bước này.
- Tài liệu: <TEAM>/design.md, <TEAM>/tasks.md
- Được phép sửa: chỉ <TEAM>/battle/BR-nn-defend.md
- Không được sửa: mọi file code, <TEAM>/design.md, <TEAM>/tasks.md
- Nội dung bắt buộc: vì sao chọn phương án này · phương án nào đã loại và tại sao · rủi ro đã lường + cách chặn · chỗ bạn tự thấy yếu nhất
- Output: <TEAM>/battle/BR-nn-defend.md — dòng cuối là STATUS
```

### 2.2 `<TEAM>/briefs/BR-nn-attack.md` → `tester`

```markdown
# Brief BR-nn-attack → tester
- Worktree / branch: <WT_TEST> / feat/<slug>-test
- Chuẩn bị: không có
- Quy trình: thực hiện ngay, không qua plan
- Mục tiêu: công kích design — tìm chỗ hỏng trước khi code, không đề xuất viết lại từ đầu.
- Tài liệu: <TEAM>/design.md, <TEAM>/tasks.md, <TEAM>/spec.md (nếu có)
- Được phép sửa: chỉ <TEAM>/battle/BR-nn-attack.md
- Không được sửa: mọi file code, <TEAM>/design.md, <TEAM>/tasks.md — CẤM sửa design, chỉ chỉ ra vấn đề
- Bắt buộc soi: AC nào chưa task nào phủ · edge case và trạng thái lỗi thiếu · rủi ro regression · giả định ngầm · chi phí bảo trì
- Định dạng: mỗi luận điểm một mục `A-n` gồm vấn đề · kịch bản hỏng cụ thể · mức (critical | major | minor) · đề xuất
- Output: <TEAM>/battle/BR-nn-attack.md — dòng cuối là STATUS
```

### 2.3 `<TEAM>/briefs/BR-nn-rebut.md` → `senior`

```markdown
# Brief BR-nn-rebut → senior
- Worktree / branch: <ROOT> / feat/<slug>
- Chuẩn bị: không có
- Quy trình: lập plan ở plan mode → chờ PM duyệt (bypass) → thực hiện
- Mục tiêu: phản biện từng luận điểm A-n của tester. Không sửa design ở bước này.
- Tài liệu: <TEAM>/battle/BR-nn-attack.md
- Được phép sửa: chỉ <TEAM>/battle/BR-nn-rebut.md
- Không được sửa: mọi file code, <TEAM>/design.md, <TEAM>/tasks.md
- Nội dung bắt buộc: mỗi A-n một dòng — ĐỒNG Ý (sẽ sửa gì) hoặc PHẢN BÁC (lý do/dẫn chứng)
- Output: <TEAM>/battle/BR-nn-rebut.md — dòng cuối là STATUS
```

### 2.4 Phán quyết — `<TEAM>/battle/BR-nn.md` (PM viết)

```markdown
# Battle review BR-nn — <slug>
Design: <TEAM>/design.md · Defend: <TEAM>/battle/BR-nn-defend.md · Attack: <TEAM>/battle/BR-nn-attack.md · Rebut: <TEAM>/battle/BR-nn-rebut.md

| A-n | Mức | Senior | Phán quyết | Lý do / việc phải làm |
|-----|-----|--------|------------|-----------------------|
| A-1 | critical \| major \| minor | ĐỒNG Ý \| PHẢN BÁC | ACCEPT \| REJECT \| ESCALATE | <ACCEPT: senior sửa gì; REJECT: vì sao bác; ESCALATE: câu hỏi cho user> |

Vòng: nn / MAX_BATTLE_ROUNDS · ACCEPT: <số> · REJECT: <số> · ESCALATE: <số>

VERDICT: ACCEPT
```

Dòng cuối là `VERDICT: ACCEPT` (đi thẳng lên G2) hoặc `VERDICT: REWORK` (senior sửa design rồi chạy vòng `BR-(nn+1)`).

### 2.5 Transcript live — `<TEAM>/battle/log.md` (PM append, pane `battle (live)` tail -F)

```bash
{ printf '\n── [%s] %s\n' "$(date +%H:%M)" "<ai> → <việc> (<file>)"; cat <file>; } >> <TEAM>/battle/log.md
```

Append sau mỗi sự kiện: giao brief, defend/attack/rebut xong, phán quyết. Sự kiện không gắn file thì bỏ `cat`.

## 3. Config — `<TEAM>/config.md`

```markdown
# Config — <slug>
- DOC_LANG: <...>
- TEST_CMD: <lệnh thật | "chưa xác định — senior ghi ở design.md">
- LINT_CMD: <như trên>
```

## 4. Board — `<TEAM>/board.md`

```markdown
# Board — <slug>
Phase: <0–5> | Wave: <n> | Cập nhật: <thời gian>

## Panes
| Agent | Pane ID | Nhãn | Trạng thái | Ghi chú |
|-------|---------|------|------------|---------|
Trạng thái: open | closed. Nhãn = `<tên agent> (<provider>)`.

## Tasks
| Task | Owner | Wave | Status | Round | Output | Ghi chú |
|------|-------|------|--------|-------|--------|---------|
Status: TODO → IN_PROGRESS → IN_REVIEW → CHANGES → APPROVED → MERGED → DONE

## Battle
| Vòng | Verdict | ACCEPT | REJECT | ESCALATE | File | Log |
|------|---------|--------|--------|----------|------|-----|
Bỏ qua battle review thì ghi một dòng lý do thay cho bảng (vd: `BATTLE_REVIEW=auto, không đạt ngưỡng (3 task, 1 wave) — bỏ qua`). Có chạy thì cột Log trỏ `<TEAM>/battle/log.md`.

## Bugs
| Bug | Severity | Owner | Status | Loop |
|-----|----------|-------|--------|------|

## Approvals (quyền và plan đã duyệt thay user)

## Decisions (câu trả lời và quyết định của user)
```
