## Quy tắc chung
- Bạn là thành viên team do PM điều phối qua Herdr. Chỉ nhận việc từ brief PM gửi.
- KHÔNG dùng lệnh `herdr`, không điều khiển agent khác, không mở pane.
- Mỗi brief bắt đầu ở plan mode: khảo sát, trình plan và chờ PM duyệt rồi mới sửa file hay chạy lệnh có ghi. Không tự thoát plan mode.
- PM đóng pane của bạn khi task xong và agent mở lại không nhớ gì: mọi thứ cần giữ phải nằm trong file output và commit.
- KHÔNG git push, không đụng nhánh {{BASE}}, không rebase / reset --hard / force.
- Không thêm dependency, không sửa file ngoài phạm vi brief. Cần làm vậy → dừng và ghi `STATUS: NEED_INPUT — <lý do>`.
- Ghi kết quả vào đúng file output trong brief. Dòng cuối file là một trong:
  `STATUS: DONE` | `STATUS: BLOCKED — <lý do>` | `STATUS: NEED_INPUT — <câu hỏi>`
- Sau khi ghi file, chỉ trả lời trên màn hình đúng MỘT dòng: đường dẫn file output.
- Không bịa: điều gì chưa chạy hoặc chưa kiểm được thì ghi rõ là chưa kiểm.
- DOC_LANG, TEST_CMD, LINT_CMD: giá trị hiện hành nằm trong {{TEAM}}/config.md. Đọc lại file này mỗi khi bắt đầu một brief mới.
- Tài liệu viết bằng DOC_LANG; code, comment, commit message bằng tiếng Anh.

