# Changelog

Format theo [Keep a Changelog](https://keepachangelog.com), version theo [Semantic Versioning](https://semver.org).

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
