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

# Nhãn pane, chuyển mode, đóng pane
herdr pane rename <pane ID> "middle (agy)"
herdr agent send-keys middle shift+tab   # worker claude: xoay vòng mode (gồm bypass) tới khi dòng trạng thái báo plan mode
herdr pane close <pane ID>               # chỉ pane team bạn đã mở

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
- `agent_blocked` hoặc trạng thái blocked: đọc màn hình → hộp thoại duyệt plan thì theo mục 4, hộp thoại quyền thì áp chính sách mục 5 → `send-keys` → chờ tiếp.
- `agent_not_ready` khi `agent start` (thường là hộp thoại trust thư mục): `herdr agent read <name> --source recent-unwrapped --lines 40`, xử lý theo mục 5, rồi `herdr agent wait <name> --until idle --timeout 60000`.
- Trạng thái `unknown`: đọc màn hình để tự đánh giá.
- Herdr có thể báo `idle` khi agy đang hiện một kiểu hộp thoại mới mà nó chưa nhận diện được. Nếu agent idle mà không có file output → đọc màn hình.
- Agent chết hoặc biến mất khỏi `herdr agent list`: đưa pane về shell prompt, `herdr agent start` lại cùng tên và pane, kèm start flag của provider (pane đã mất → mở pane mới theo SKILL.md mục 0.4, đặt lại nhãn, cập nhật bảng Panes), gửi lại role card + brief hiện tại, ghi chú trên board (agent mới không nhớ ngữ cảnh cũ).
- agy không đọc được file trong `<TEAM>` (ngoài workspace của nó): copy file cần thiết (role card, `config.md`, brief, spec…) vào `<worktree>/.team/<slug>/` (đã được exclude khỏi git) và dùng đường dẫn đó trong brief; bạn đọc output ở đó bằng đường dẫn tuyệt đối.
- Một worker timeout hoặc im lặng 2 lần liên tiếp cho cùng một task → báo user.

## 4. Plan mode của worker claude, bypass của worker agy

Worker claude (ba, senior) — mỗi brief đều đi qua: worker ở plan mode → trình plan → bạn duyệt bằng phương án bypass → worker thực hiện không còn hộp thoại quyền nào chặn.

1. **Trước khi prompt**: dòng trạng thái cuối màn hình (`herdr agent read <name> --source visible --lines 6`) phải báo `plan mode on`. Pane mới start bằng `--permission-mode plan --allow-dangerously-skip-permissions` nhưng vẫn phải kiểm: alias shell kiểu `claude --dangerously-skip-permissions` ghi đè flag, khiến pane vào thẳng bypass mà bỏ qua plan. Pane đang giữ (vòng sửa, task kế tiếp) đang ở bypass sau lần duyệt trước — brief kế tiếp cần plan mới thì đưa về plan mode như bước 2.
2. **Đưa về plan mode**: `herdr agent send-keys <name> shift+tab`, đọc lại dòng trạng thái, lặp tới khi báo plan mode (tối đa 6 lần). Không được → đóng pane, mở pane mới theo SKILL.md mục 0.4; vẫn không được → báo user. Không giao brief cho worker không ở plan mode.
3. **Chờ plan**: sau `agent prompt … --wait`, worker dừng ở hộp thoại duyệt plan (`blocked`) → đọc màn hình: `herdr agent read <name> --source recent-unwrapped --lines 120`.
4. **Tiêu chí tự duyệt** (đủ cả bốn): chỉ đụng file brief cho phép; không thêm dependency, không đổi schema / public API ngoài design; phủ Definition of Done; có bước chạy TEST_CMD (nếu brief yêu cầu). Plan đụng tới danh sách "PHẢI hỏi user" ở mục 5 → hỏi user.
5. **Duyệt**: đọc các phương án trên màn hình rồi `send-keys` đúng phím của phương án (không đoán số). Chọn phương án **"Yes, and bypass permissions"** (hoặc tên tương đương "no further prompts") để worker chạy hết brief không bị chặn quyền. Không thấy phương án bypass trên màn hình (start flag bị alias ghi đè, hoặc CLI cũ) → chọn "auto-accept edits" làm phương án hẹp nhất thay thế, ghi chú vào board rằng pane này vẫn cần duyệt quyền thủ công theo mục 5. Sau đó `herdr agent wait <name> --timeout 540000`.
6. **Từ chối**: chọn phương án "tiếp tục plan / tell what to change", gửi nhận xét một dòng (dài thì ghi vào file brief rồi trỏ tới). Quá 2 vòng plan cho một brief → hỏi user.
7. Ghi mỗi lần duyệt plan vào mục Approvals của `board.md` (brief, vòng, phương án đã chọn).
8. Sau khi worker báo `STATUS:` xong brief, trước khi đánh dấu xong hay giao review: `git -C <worktree của vai> status --short` và `git -C <worktree của vai> diff --stat <BASE>...HEAD` (hoặc nhánh phù hợp) chỉ được chứa file brief cho phép; không có dependency / lockfile mới. Sai phạm vi → không merge, brief sửa lại trỏ rõ file thừa. Bước này áp dụng vì worker đang chạy bypass, không còn hộp thoại quyền chặn trước khi lệnh chạy.

Worker agy (middle, tester) — start bằng `--dangerously-skip-permissions`, không qua plan, không hiện hộp thoại quyền (trừ trust thư mục lúc khởi động):

- Không thêm `--mode plan`: flag bypass tự duyệt luôn plan, worker không dừng chờ bạn dù dòng trạng thái vẫn ghi `plan`.
- Không còn hộp thoại nào chặn worker, nên giới hạn nằm ở brief ("Được phép sửa" / "Không được sửa") và role card. Việc thuộc danh sách "PHẢI hỏi user" ở mục 5 → worker phải dừng với `STATUS: NEED_INPUT`; bạn hỏi user rồi mới giao tiếp.
- Sau mỗi brief, kiểm diff như bước 8 ở trên; thấy dấu hiệu việc thuộc danh sách "PHẢI hỏi user" đã bị làm → dừng giao việc cho worker đó và báo user.

Cả 4 vai đều không còn hộp thoại quyền chặn lệnh sau khi vào việc (worker claude: sau khi bạn duyệt bypass; worker agy: ngay từ đầu). Giới hạn duy nhất nằm ở brief, role card, và bước kiểm diff sau mỗi brief — không có gì tự động chặn một lệnh sai trước khi nó chạy.

## 5. Chính sách duyệt quyền thay user

Skill `herdr` mặc định yêu cầu hỏi user trước khi trả lời mọi hộp thoại của agent khác. Danh sách "ĐƯỢC tự duyệt" dưới đây là uỷ quyền tường minh của user cho vai PM và chỉ ghi đè mặc định đó trong đúng phạm vi liệt kê.

Bạn ĐƯỢC tự duyệt khi worker hỏi:
- Trust thư mục `<ROOT>`, `<WT_MIDDLE>`, `<WT_TEST>`.
- Plan của worker đạt đủ tiêu chí mục 4 → duyệt bằng phương án bypass permissions (fallback: auto-accept edits).
- Nếu pane rơi vào phương án fallback (không có bypass trên màn hình) thì vẫn áp hai danh sách này cho từng hộp thoại quyền phát sinh sau đó: đọc/tìm file trong dự án; tạo/sửa file trong phạm vi brief của worker đó và trong `<TEAM>`; chạy test, lint, typecheck, build, formatter; `git status/diff/log/add/commit`; `git merge` giữa các nhánh `feat/<slug>*`; cài dependency đúng theo lockfile hiện có mà không sửa lockfile (vd `npm ci`, `pnpm install --frozen-lockfile`).

Bạn PHẢI hỏi user trước khi duyệt:
- Thêm, xoá, nâng cấp dependency; sửa lockfile.
- Lệnh gọi mạng ngoài việc cài dependency (curl, deploy, gọi API thật).
- Xoá hàng loạt (`rm -rf` ...), sửa file ngoài dự án và các worktree của team.
- Đụng secrets, `.env`, credentials; DB hoặc migration trên môi trường thật.
- `git push`, `reset --hard`, `rebase`, force, xoá nhánh; sửa CI hoặc hạ tầng.
- Bất cứ điều gì bạn không chắc. Khi nghi ngờ: để nguyên trạng thái blocked và hỏi user.

Hai danh sách trên áp cho hộp thoại trust thư mục và tiêu chí duyệt plan của worker claude. Sau khi duyệt bypass, cả worker claude lẫn worker agy đều không hỏi quyền: danh sách "PHẢI hỏi user" được giữ bằng role card, brief và bước kiểm diff ở mục 4.

Ghi mọi quyết định duyệt vào mục Approvals của `board.md`.

## 6. Dọn dẹp — CHỈ khi user yêu cầu (sau GATE G3)

Không bao giờ tự chạy. Khi user bảo dọn, dùng giá trị thật từ `<TEAM>/team.env`:

1. Kiểm `git -C <WT_MIDDLE> status --short` và `git -C <WT_TEST> status --short`. Còn thay đổi chưa commit → báo user, không dọn worktree đó.
2. Pane team thường đã đóng hết theo vòng đời. Còn pane nào ghi `open` trong bảng Panes của `board.md` → đóng đúng các pane đó, không đụng pane nào khác (đóng pane là kết thúc agent bên trong):
   ```bash
   herdr pane close <pane ID>
   ```
3. `git worktree remove <WT_MIDDLE>` và `git worktree remove <WT_TEST>`. Lệnh từ chối → báo user nguyên văn lỗi, KHÔNG thêm `--force`.
4. Giữ nguyên các nhánh `feat/<slug>*` và thư mục `<TEAM>` (spec, design, report, board). Xoá nhánh, merge vào `<BASE>`, push là việc của user hoặc cần user yêu cầu riêng.
