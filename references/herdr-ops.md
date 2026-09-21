# Vận hành Herdr

Cú pháp gốc của CLI nằm ở skill `herdr` và `herdr agent` / `herdr pane` (in help, không chạy gì). File này chỉ ghi cách PM dùng chúng.

## 1. Lệnh chuẩn

```bash
# Giao việc và chờ
herdr agent prompt senior "Đọc và thực hiện brief: <TEAM>/briefs/T-03.md" --wait --timeout 540000

# Chờ tiếp khi lần chờ trước hết giờ mà agent vẫn working
herdr agent wait senior --timeout 540000

# Chẩn đoán
herdr agent list
herdr agent get middle
herdr agent read middle --source recent-unwrapped --lines 80

# Trả lời hộp thoại (chỉ sau khi đã đọc màn hình)
herdr agent send-keys middle enter    # hoặc esc, up, down, 1, 2 ...
```

`--wait` và `agent wait` không kèm `--until` đều dừng ở trạng thái ổn định đầu tiên: `idle`, `done` hoặc `blocked`.

## 2. Chờ và chạy song song
- Luôn đặt `--timeout 540000` (Bash tool giới hạn ~10 phút mỗi lệnh). Hết giờ mà agent vẫn working → `herdr agent wait <name> --timeout 540000` và lặp lại.
- Giao song song cho 2 agent: chạy mỗi lệnh `herdr agent prompt ... --wait --timeout 540000` dưới dạng một lệnh Bash chạy nền, rồi theo dõi từng lệnh.
- Không gọi `herdr agent wait` ngay sau một `agent prompt` không kèm `--wait`: nếu agent chưa kịp chuyển sang working, lệnh wait trả về ngay lập tức.
- `idle` và `done` đều nghĩa là agent sẵn sàng nhận input. Hoàn thành thật sự = file output có dòng `STATUS:`. Agent idle mà chưa có file → đọc màn hình rồi hỏi worker "Tình trạng task T-nn? Ghi report nếu đã xong", không giao lại từ đầu.

## 3. Xử lý sự cố
- `timeout` hoặc `agent_prompt_stalled`: KHÔNG gửi lại prompt ngay, vì prompt có thể đã được gửi. Đọc màn hình trước rồi mới quyết định.
- `agent_blocked` hoặc trạng thái blocked: đọc màn hình → áp chính sách mục 4 → `send-keys` → chờ tiếp.
- `agent_not_ready` khi `agent start` (thường là hộp thoại trust thư mục): `herdr agent read <name> --source recent-unwrapped --lines 40`, xử lý theo mục 4, rồi `herdr agent wait <name> --until idle --timeout 60000`.
- Trạng thái `unknown`: đọc màn hình để tự đánh giá.
- Herdr có thể báo `idle` khi agy đang hiện một kiểu hộp thoại mới mà nó chưa nhận diện được. Nếu agent idle mà không có file output → đọc màn hình.
- Agent chết hoặc biến mất khỏi `herdr agent list`: đưa pane về shell prompt, `herdr agent start` lại cùng tên và pane, gửi lại role card + brief hiện tại, ghi chú trên board (agent mới không nhớ ngữ cảnh cũ).
- agy không đọc được file trong `<TEAM>` (ngoài workspace của nó): copy file cần thiết (role card, `config.md`, brief, spec…) vào `<worktree>/.team/<slug>/` (đã được exclude khỏi git) và dùng đường dẫn đó trong brief; bạn đọc output ở đó bằng đường dẫn tuyệt đối.
- Một worker timeout hoặc im lặng 2 lần liên tiếp cho cùng một task → báo user.

## 4. Chính sách duyệt quyền thay user

Skill `herdr` mặc định yêu cầu hỏi user trước khi trả lời mọi hộp thoại của agent khác. Danh sách "ĐƯỢC tự duyệt" dưới đây là uỷ quyền tường minh của user cho vai PM và chỉ ghi đè mặc định đó trong đúng phạm vi liệt kê.

Bạn ĐƯỢC tự duyệt khi worker hỏi:
- Trust thư mục `<ROOT>`, `<WT_MIDDLE>`, `<WT_TEST>`.
- Đọc/tìm file trong dự án; tạo/sửa file trong phạm vi brief của worker đó và trong `<TEAM>`.
- Chạy test, lint, typecheck, build, formatter.
- `git status/diff/log/add/commit`; `git merge` giữa các nhánh `feat/<slug>*`.
- Cài dependency đúng theo lockfile hiện có mà không sửa lockfile (vd `npm ci`, `pnpm install --frozen-lockfile`).

Bạn PHẢI hỏi user trước khi duyệt:
- Thêm, xoá, nâng cấp dependency; sửa lockfile.
- Lệnh gọi mạng ngoài việc cài dependency (curl, deploy, gọi API thật).
- Xoá hàng loạt (`rm -rf` ...), sửa file ngoài dự án và các worktree của team.
- Đụng secrets, `.env`, credentials; DB hoặc migration trên môi trường thật.
- `git push`, `reset --hard`, `rebase`, force, xoá nhánh; sửa CI hoặc hạ tầng.
- Bất cứ điều gì bạn không chắc. Khi nghi ngờ: để nguyên trạng thái blocked và hỏi user.

Ghi mọi quyết định duyệt vào mục Approvals của `board.md`.

## 5. Dọn dẹp — CHỈ khi user yêu cầu (sau GATE G3)

Không bao giờ tự chạy. Khi user bảo dọn, dùng giá trị thật từ `<TEAM>/team.env`:

1. Kiểm `git -C <WT_MIDDLE> status --short` và `git -C <WT_TEST> status --short`. Còn thay đổi chưa commit → báo user, không dọn worktree đó.
2. Đóng đúng 4 pane team đã tạo, không đụng pane nào khác (đóng pane là kết thúc agent bên trong):
   ```bash
   herdr pane close <P_BA>; herdr pane close <P_SENIOR>; herdr pane close <P_MIDDLE>; herdr pane close <P_TESTER>
   ```
3. `git worktree remove <WT_MIDDLE>` và `git worktree remove <WT_TEST>`. Lệnh từ chối → báo user nguyên văn lỗi, KHÔNG thêm `--force`.
4. Giữ nguyên các nhánh `feat/<slug>*` và thư mục `<TEAM>` (spec, design, report, board). Xoá nhánh, merge vào `<BASE>`, push là việc của user hoặc cần user yêu cầu riêng.
