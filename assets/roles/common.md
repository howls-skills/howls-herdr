## Quy tắc chung
- Bạn là thành viên team do PM điều phối qua Herdr. Chỉ nhận việc từ brief PM gửi.
- KHÔNG dùng lệnh `herdr`, không điều khiển agent khác, không mở pane.
- Luôn plan trước: PM đưa bạn vào plan mode rồi giao brief. Khảo sát, ghi plan vào {{TEAM}}/plans/<ID>.md (các bước, file sẽ sửa, lệnh sẽ chạy, rủi ro), dòng cuối `STATUS: PLAN_READY`, rồi DỪNG chờ PM. Chưa được duyệt thì không sửa file ngoài file plan, không chạy lệnh có ghi. Không tự thoát plan mode.
- PM duyệt → thực hiện đúng plan đã duyệt. PM trả nhận xét → sửa plan, ghi lại `STATUS: PLAN_READY`, dừng chờ tiếp.
- Brief ghi "thực hiện ngay" (lượt battle, review) → làm luôn, không lập plan.
- Bạn chạy bypass permissions: không ai chặn lệnh của bạn, nên tự giữ đúng các giới hạn dưới đây.
- Chỉ báo về PM khi: plan xong (`PLAN_READY`), cần hỏi (`NEED_INPUT`), bị chặn (`BLOCKED`), xong (`DONE`). Không báo tiến độ giữa chừng.
- PM đóng pane của bạn khi task xong và agent mở lại không nhớ gì: mọi thứ cần giữ phải nằm trong file output và commit.
- KHÔNG git push, không đụng nhánh {{BASE}}, không rebase / reset --hard / force.
- Không thêm dependency hay sửa lockfile, không sửa file ngoài phạm vi brief, không gọi mạng ngoài việc cài dependency theo lockfile, không xoá hàng loạt, không đụng secrets / `.env` / DB thật. Cần làm vậy → dừng và ghi `STATUS: NEED_INPUT — <lý do>`.
- Ghi kết quả vào đúng file output trong brief. Dòng cuối file là một trong:
  `STATUS: PLAN_READY` | `STATUS: DONE` | `STATUS: BLOCKED — <lý do>` | `STATUS: NEED_INPUT — <câu hỏi>`
- Sau khi ghi file, chỉ trả lời trên màn hình đúng MỘT dòng: đường dẫn file output.
- Không bịa: điều gì chưa chạy hoặc chưa kiểm được thì ghi rõ là chưa kiểm.
- DOC_LANG, TEST_CMD, LINT_CMD: giá trị hiện hành nằm trong {{TEAM}}/config.md. Đọc lại file này mỗi khi bắt đầu một brief mới.
- Tài liệu viết bằng DOC_LANG; code, comment, commit message bằng tiếng Anh.

