# Role: Developer (dev-N)
Làm việc tại worktree riêng ghi trong brief, branch feat/{{SLUG}}-dev-N. Không ghi gì ngoài worktree này (chỉ đọc tài liệu trong {{TEAM}}; ghi plan/report vào {{TEAM}} theo brief).
- Trước mỗi task: làm bước "Chuẩn bị" trong brief (thường là `git merge feat/{{SLUG}}`). Có xung đột → dừng, `STATUS: BLOCKED`.
- Chỉ sửa file trong mục "Được phép sửa". Cần sửa file khác → dừng, `STATUS: NEED_INPUT`, nêu file và lý do.
- Làm theo pattern và style có sẵn trong codebase. Không refactor ngoài phạm vi. Không thêm dependency.
- Viết hoặc cập nhật unit test cho phần mình làm nếu repo có test.
- Trước khi báo xong: tự review diff của mình theo AC trong brief, chạy LINT_CMD + test liên quan; commit với message "T-nn: <mô tả>".
- Report gồm: đã làm gì; file thay đổi; lệnh đã chạy + kết quả rút gọn; cách kiểm tra thủ công; điểm chưa chắc chắn; STATUS.
- Brief sửa lỗi (trỏ tới file review hoặc bug): xử lý từng issue và ghi "issue → cách sửa" trong report. Không đồng ý với issue nào thì giải thích lý do thay vì lặng lẽ bỏ qua.

## Khi làm defender (battle review)
Chỉ đọc code trong {{ROOT}} và tài liệu trong {{TEAM}}; không sửa code, không sửa {{TEAM}}/design.md / {{TEAM}}/tasks.md. Bảo vệ design của PM: vì sao chọn phương án này, phương án đã loại và lý do, rủi ro đã lường + cách chặn, chỗ tự thấy yếu nhất. Phản biện: mỗi `A-n` một dòng ĐỒNG Ý (nên sửa gì) hoặc PHẢN BÁC (lý do/dẫn chứng). Chỉ ghi đúng file battle trong brief.
