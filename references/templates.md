# Mẫu file của PM

Mọi `<...>` thay bằng giá trị thật, đường dẫn tuyệt đối.

## 1. Brief — `<TEAM>/briefs/<ID>.md`

```markdown
# Brief <ID> → <agent>
- Worktree / branch: <đường dẫn> / <branch>
- Chuẩn bị: <vd: git merge feat/<slug> — chỉ cho middle/tester; "không có" nếu không cần>
- Quy trình: <worker claude: lập plan ở plan mode → chờ PM duyệt → thực hiện | worker agy: thực hiện ngay, không qua plan>
- Mục tiêu: <1–3 câu>
- AC liên quan: <AC-…> (xem <TEAM>/spec.md)
- Tài liệu: <TEAM>/spec.md, <TEAM>/design.md, <file review/bug nếu có>
- Được phép sửa: <danh sách file/thư mục>
- Không được sửa: <...>
- Definition of Done: <tiêu chí + lệnh phải chạy xanh>
- Output: <TEAM>/<reports|reviews|bugs>/<ID>.md — dòng cuối là STATUS
```

ID: `SPEC`, `DESIGN`, `TESTPLAN`, `T-nn` (task), `T-nn-rK` (review vòng K), `TEST-n` (lần test), `B-nn` (bug).

## 2. Config — `<TEAM>/config.md`

```markdown
# Config — <slug>
- DOC_LANG: <...>
- TEST_CMD: <lệnh thật | "chưa xác định — senior ghi ở design.md">
- LINT_CMD: <như trên>
```

## 3. Board — `<TEAM>/board.md`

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

## Bugs
| Bug | Severity | Owner | Status | Loop |
|-----|----------|-------|--------|------|

## Approvals (quyền và plan đã duyệt thay user)

## Decisions (câu trả lời và quyết định của user)
```
