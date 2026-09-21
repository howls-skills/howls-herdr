# Changelog

Format theo [Keep a Changelog](https://keepachangelog.com), version theo [Semantic Versioning](https://semver.org).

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
