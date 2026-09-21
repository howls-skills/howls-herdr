# Changelog

Format theo [Keep a Changelog](https://keepachangelog.com), version theo [Semantic Versioning](https://semver.org).

## [1.0.0] - 2026-09-21

### Added

- Skill `howls-herder-pm`: Claude làm PM điều phối team 4 agent qua Herdr — `ba` + `senior` (claude), `middle` + `tester` (agy), mỗi agent một pane, middle và tester có worktree riêng; quy trình Phase 0–5 (khởi tạo → spec → design → build + review → test + sửa lỗi → hoàn tất) với 3 gate duyệt G1/G2/G3.
- `assets/roles/`: role card tách theo từng vai (`common`, `ba`, `senior`, `middle`, `tester`); khối lệnh Phase 0.2 sinh role card bằng `sed`, PM không phải chép tay.
- `references/herdr-ops.md`: lệnh chuẩn, chờ và chạy song song, xử lý sự cố, chính sách duyệt quyền thay user, quy trình dọn dẹp (chỉ khi user yêu cầu).
- `references/templates.md`: mẫu brief, `config.md`, `board.md`.
- Phase 0.1 phát hiện phiên cũ (`.team/<slug>/board.md`) để tiếp tục, và dừng khi nhánh `feat/<slug>*` hoặc thư mục worktree đã tồn tại.
- Pane team xếp lưới 2×2 bên phải pane PM, mở thẳng đúng thư mục làm việc (`pane split --cwd`).
- `TEST_CMD` / `LINT_CMD` / `DOC_LANG` nằm ở `<TEAM>/config.md`; đổi giá trị không cần sinh lại role card.
