# Vận hành Herdr

Cú pháp gốc của CLI nằm ở skill `herdr` và `herdr agent` / `herdr pane` (in help, không chạy gì). File này chỉ ghi cách PM dùng chúng.

## 1. Lệnh chuẩn

```bash
# Giao việc — luôn chạy bằng Bash run_in_background: true
herdr agent prompt dev-1 "Plan duyệt. Thực hiện brief <TEAM>/briefs/T-03.md, ghi report <TEAM>/reports/T-03.md" --wait --timeout <AGENT_TIMEOUT_MS>

# Chẩn đoán (chỉ khi lệnh nền đã thoát: timeout, idle thiếu STATUS, sự cố)
herdr agent list
herdr agent get dev-1
herdr agent read dev-1 --source recent-unwrapped --lines 80
herdr agent read dev-1 --source visible --lines 6     # dòng trạng thái (plan mode?)

# Nhãn pane, chuyển mode, đóng pane
herdr pane rename <pane ID> "dev-1 - <model> - <acct>"
herdr agent send-keys dev-1 shift+tab   # bật/tắt plan mode của agy (mục 4)
herdr pane close <pane ID>              # chỉ pane team bạn đã mở

# Trả lời hộp thoại (chỉ sau khi đã đọc màn hình)
herdr agent send-keys dev-1 enter    # hoặc esc, up, down, 1, 2 ...
```

`--wait` không kèm `--until` dừng ở trạng thái ổn định đầu tiên: `idle`, `done` hoặc `blocked`.

## 2. Chờ theo sự kiện, không polling

- Mỗi lần giao việc là MỘT lệnh Bash chạy nền (`run_in_background: true`): `herdr agent prompt <name> "<1 câu>" --wait --timeout <AGENT_TIMEOUT_MS>`. Harness báo bạn khi lệnh thoát.
- Giữa chừng KHÔNG gọi `agent read/get/wait`, KHÔNG `sleep`. Làm việc khác hoặc kết thúc lượt, chờ thông báo.
- Worker chỉ dừng khi: `PLAN_READY` | `NEED_INPUT` | `BLOCKED` | `DONE` — ghi vào file output rồi về idle.
- Song song = nhiều lệnh nền, mỗi agent một lệnh. Ghi từng lệnh vào bảng `## Background` của `board.md` (bắt đầu, hạn timeout).
- Bash background có trần thấp hơn `AGENT_TIMEOUT_MS` → dùng giá trị trần làm `--timeout`.

Khi lệnh nền thoát, xem exit code + output:
- Trạng thái `idle` / `done` / `blocked` → đọc file output trong brief (plan, report, review…). `blocked` → mục 3.
- `timeout` → chủ động chẩn đoán: `herdr agent read <name> --source recent-unwrapped --lines 80`.
  - Vẫn đang working → chạy nền `herdr agent wait <name> --timeout <AGENT_TIMEOUT_MS>` (chỉ hợp lệ vì agent đang working; không gọi `agent wait` ngay sau `prompt` không kèm `--wait` — agent chưa kịp chuyển working thì wait trả về ngay).
  - 2 lần timeout liên tiếp cho cùng task → báo user.
- Idle mà file output chưa có dòng `STATUS:` → đọc màn hình, rồi prompt nền "Tình trạng <ID>? Ghi file nếu đã xong". Không giao lại từ đầu.

## 3. Xử lý sự cố

- `timeout` hoặc `agent_prompt_stalled`: KHÔNG gửi lại prompt mù quáng — prompt có thể đã được gửi. Đọc màn hình trước.
- `agent_blocked` / trạng thái blocked: đọc màn hình → hộp thoại duyệt plan thì theo mục 4.2, hộp thoại quyền thì áp mục 5 → `send-keys` → chờ tiếp bằng lệnh nền.
- `agent_not_ready` khi `agent start` (thường là hộp thoại trust thư mục): `herdr agent read <name> --source recent-unwrapped --lines 40`, xử lý theo mục 5, rồi `herdr agent wait <name> --until idle --timeout 60000`.
- Trạng thái `unknown`: đọc màn hình để tự đánh giá.
- Herdr có thể báo `idle` khi agy hiện một kiểu hộp thoại nó chưa nhận diện. Idle mà thiếu file output → đọc màn hình.
- Agent chết hoặc biến mất khỏi `herdr agent list`: đưa pane về shell prompt, `herdr agent start` lại cùng tên và pane với đúng `--kind` (agy | claude), account (env của pane còn giữ; pane mới thì `eval` lại theo mục 7) và flag `--model <model đang ghi ở bảng Panes> --dangerously-skip-permissions --add-dir <ROOT>/.howl` (pane đã mất → mở pane mới theo SKILL.md mục 0.4, đặt lại nhãn, cập nhật bảng Panes). Gửi lại `<TEAM>/worker.md` + brief hiện tại, ghi chú trên board (agent mới không nhớ ngữ cảnh cũ).
- Tester `NEED_INPUT` vì thiếu tài khoản test → hỏi user, ghi `<ROOT>/.howl/tester/.env` quyền `0600`, thêm vào `.gitignore`, giao lại; đăng nhập lỗi / OTP / 2FA / captcha → nhờ user đăng nhập tay trên trình duyệt của pane đó.
- Worker báo không có skill brief ghi (agy): kiểm `.agents/skills.json` ở cwd của pane có tên skill đó trong `include_only` (tên chính xác, không regex) và `<thư mục>/<tên>/SKILL.md` tồn tại (`<TEAM>/skills.tsv`; plugin vừa nâng version → `installPath` đổi, chạy lại phần skill của khối 0.2); sửa file rồi `agent start` lại (skill chỉ nạp lúc start). Gấp → prompt "Đọc <đường dẫn SKILL.md> và làm theo".
- agy không đọc được file trong `<ROOT>/.howl`: cách chính là `--add-dir <ROOT>/.howl` lúc start (kiểm lại flag). Vẫn lỗi → copy file cần thiết (`worker.md`, `config.md`, brief, SRS, design, plan…) vào `<worktree>/.howl/herdr/<slug>/` (exclude khỏi git như `<TEAM>`), dùng đường dẫn đó trong brief; bạn đọc output ở đó bằng đường dẫn tuyệt đối.

## 4. Plan mode của worker agy

Worker start bypass (`--dangerously-skip-permissions`). Chỉ brief cần plan (SKILL.md § 6 nguyên tắc 4: tier `hard`, chạm schema / public API / dependency, `OPS-PIPE`) đi qua: plan mode → plan ra file → bạn duyệt → thoát plan mode → làm. `T-nn` / `FIX-NN` tier `easy` / `medium` và mọi brief còn lại (`BA-*`, `REVIEW-*`, `TC-*`, `RUN-*`, `RETEST-*`, `REPORT`, `DOCS`, `OPS-ENV`, `OPS-DEPLOY-*`, `OPS-RELEASE`) thực hiện ngay, không bật plan mode; kiểm diff mục 4.5 là gate.

**Spike**: hành vi plan mode của agy khi chạy `--dangerously-skip-permissions` (dòng trạng thái hiển thị gì, agy có dừng sau khi ghi plan không) phải kiểm thật ở lần chạy đầu. Ghi quan sát vào `## Decisions` của `board.md`.

### 4.1 Bật plan mode
Trước mỗi brief: `herdr agent send-keys <name> shift+tab`, rồi `herdr agent read <name> --source visible --lines 6`; lặp tới khi dòng trạng thái báo plan mode (tối đa 4 lần). Không được → đóng pane, mở pane mới (SKILL.md 0.4); vẫn không được → báo user. Không giao brief cho worker chưa ở plan mode.

### 4.2 Lập plan
Prompt nền "… lập plan cho brief <TEAM>/briefs/<ID>.md". Worker ghi plan vào file plan của brief (`T-nn`: `<ROOT>/.howl/dev/plans/<ID>.md`; còn lại `<TEAM>/plans/<ID>.md`; mẫu trong `<TEAM>/worker.md`), dòng cuối `STATUS: PLAN_READY`, rồi dừng.
- Gate dựa trên file, không dựa trên hộp thoại: bypass có thể tự duyệt UI plan của agy.
- agy vẫn hiện hộp thoại duyệt plan → đọc màn hình rồi xử lý theo phương án thấy được; không đoán phím.

### 4.3 Tiêu chí duyệt (đủ cả bốn)
- Chỉ đụng file brief cho phép.
- Không thêm dependency, không đổi schema / public API ngoài design.
- Phủ Definition of Done và các dòng SRS / batch của brief; logic mới có test viết trước và gate C1 (`dev-implement`), bug có unit test hồi quy (`dev-bugfix`).
- Không đổi quyết định của SRS / design / task plan đã duyệt (đổi → trả về pm-orchestrate, SKILL.md § Hợp đồng pm-orchestrate).

Plan đụng danh sách "PHẢI hỏi user" ở mục 5 → hỏi user.

### 4.4 Duyệt / trả sửa
- **Duyệt**: `send-keys <name> shift+tab` tới khi dòng trạng thái không còn plan (đọc `--source visible --lines 6` sau mỗi lần), rồi prompt nền "Plan duyệt. Thực hiện brief <TEAM>/briefs/<ID>.md, ghi report <TEAM>/reports/<ID>.md".
- **Duyệt task hard** (plan bằng `OPUS_MODEL`, code bằng `PRO_MODEL`):
  1. Thoát agent (`herdr agent send-keys <name> ctrl+c`, lặp nếu cần, hoặc gõ `/exit`); `herdr agent read <name> --source visible --lines 6` tới khi thấy shell prompt.
  2. `herdr agent start <name> --kind agy --pane <pane ID> --timeout 90000 -- --model <PRO_MODEL> --dangerously-skip-permissions --add-dir <ROOT>/.howl` (cùng tên, cùng pane, account giữ nguyên trong env pane).
  3. `herdr pane rename <pane ID> "<name> - <PRO_MODEL> - <acct>"`, cập nhật Model ở bảng Panes.
  4. Prompt nền "Đọc <TEAM>/worker.md, plan đã duyệt <file plan của brief>, thực hiện brief <TEAM>/briefs/<ID>.md, ghi report <TEAM>/reports/<ID>.md". Không bật plan mode lại: plan đã duyệt nằm ở file.
  - Đang fallback claude: bước 2 dùng `--kind claude -- --model sonnet …`, nhãn `<name> - sonnet - <acct>`.
- **Trả sửa**: prompt nền nhận xét một dòng (dài → append vào brief rồi trỏ tới). Tối đa `MAX_PLAN_ROUNDS` vòng, quá → hỏi user.
- Ghi mỗi lần duyệt / trả sửa vào `## Approvals` của `board.md` (brief, vòng, kết quả). Quá `MAX_PLAN_ROUNDS` mà tự quyết thay user → thêm `Ruling:` vào ledger pm-orchestrate.

### 4.5 Sau DONE
- `git -C <wt> status --short` và `git -C <wt> diff --stat feat/<slug>...HEAD` chỉ chứa file brief cho phép; không lockfile / dependency mới.
- Sai phạm vi → không merge, brief sửa trỏ rõ file thừa. Thấy dấu hiệu việc thuộc "PHẢI hỏi user" đã bị làm → dừng giao việc cho worker đó, báo user.

Không có hộp thoại nào chặn một lệnh sai trước khi nó chạy: giới hạn chỉ nằm ở brief ("Được phép sửa" / "Không được sửa"), `worker.md` và bước kiểm diff này.

## 5. Chính sách duyệt quyền thay user

Skill `herdr` mặc định yêu cầu hỏi user trước khi trả lời mọi hộp thoại của agent khác. Danh sách "ĐƯỢC tự duyệt" dưới đây là uỷ quyền tường minh của user cho vai PM, chỉ ghi đè mặc định đó trong đúng phạm vi liệt kê.

Bạn ĐƯỢC tự duyệt:
- Trust thư mục `<ROOT>`, `<ROOT>/.howl`, `<REPO>--dev-k`, `<REPO>--devops` (và `<ROOT>/.howl` qua `--add-dir`).
- Deploy lên môi trường **test** và gọi app test (Playwright / HTTP) khi Gate 1 bật DevOps / Tester, đúng `envs.test` của `.howl/config.yaml`.
- Plan của worker đạt đủ tiêu chí mục 4.3.
- Hộp thoại quyền hiếm gặp phát sinh (agy bypass thường không hỏi): đọc/tìm file trong dự án; tạo/sửa file trong phạm vi brief và trong `<TEAM>`; chạy test, lint, typecheck, build, formatter; `git status/diff/log/add/commit`; `git merge` giữa các nhánh `feat/<slug>*`; cài dependency đúng lockfile hiện có mà không sửa lockfile (vd `npm ci`, `pnpm install --frozen-lockfile`).

Bạn PHẢI hỏi user trước khi duyệt:
- Thêm, xoá, nâng cấp dependency; sửa lockfile.
- Lệnh gọi mạng ngoài việc cài dependency và môi trường test (curl, deploy prod, gọi API thật).
- Xoá hàng loạt (`rm -rf` ...), sửa file ngoài dự án và các worktree của team.
- Đụng secrets, `.env`, credentials; DB hoặc migration trên môi trường thật.
- `git push`, `reset --hard`, `rebase`, force, xoá nhánh (trừ `branch -d` nhánh phụ khi dọn mục 6); sửa CI hoặc hạ tầng.
- Bất cứ điều gì bạn không chắc. Khi nghi ngờ: để nguyên trạng thái blocked và hỏi user.

Worker bypass không hỏi quyền: danh sách "PHẢI hỏi user" được giữ bằng `worker.md` (worker dừng với `STATUS: NEED_INPUT`), brief và bước kiểm diff mục 4.5.

Ghi mọi quyết định duyệt vào `## Approvals` của `board.md`.

## 6. Đóng pane và dọn dẹp

- **Brief xong** (`DONE` đã kiểm): KHÔNG đóng; pane ở lại `idle` chờ việc kế của cùng vai (SKILL.md § 5 Vòng đời).
- **Vai hết việc trong run** (`ba` sau Gate 1; pane mà task plan còn lại không có việc cho model của nó): bước 1–2 cho riêng pane đó. Worktree giữ lại cho pane cùng slot sau.
- **Cuối run** (tự động, sau khi merge nhánh phụ cuối bước 4 xanh; merge lỗi → không dọn): cả mục. Dùng giá trị thật từ `<TEAM>/team.env` và `board.md`:

1. `git -C <wt> status --short` cho từng `<REPO>--dev-k` và `<REPO>--devops`. Còn thay đổi chưa commit → báo user, bỏ qua worktree đó.
2. Pane còn ghi `open` trong bảng Panes → đóng đúng các pane đó, không đụng pane khác (đóng pane là kết thúc agent bên trong), đánh `closed` ở bảng Panes:
   ```bash
   herdr pane close <pane ID>
   ```
3. `git worktree remove <wt>` cho từng worktree. Lệnh từ chối → báo user nguyên văn lỗi, KHÔNG thêm `--force`.
4. `git -C <ROOT> branch -d <nhánh>` cho từng `feat/<slug>-dev-k` / `feat/<slug>-devops` có worktree đã gỡ. Chỉ `-d`, không `-D`; nhánh chưa merge → giữ, báo user.
5. Giữ `feat/<slug>` và thư mục `<TEAM>` (`.howl/herdr/<slug>/`). Merge vào `<BASE>`, push vẫn là việc của user.
6. Ghi vào `## Decisions` của `board.md`: `worktree: removed n / kept n (lý do)`, nhánh phụ đã xoá / giữ; dùng đúng dòng này cho mục **herdr** của khối Return.

## 7. Quota & account

Nhóm quota agy (hết theo nhóm, không theo model): `FLASH_MODEL` / `PRO_MODEL` → "Gemini Models"; `OPUS_MODEL` → "Claude and GPT models". `hag quota [name]` in % **còn lại** (weekly, 5h) kèm giờ reset; `hcc quota [name]` in % **đã dùng** (5h, 7d) kèm giờ reset. Danh sách account: `AGY_ACCOUNTS` / `CLAUDE_ACCOUNTS` trong config, `auto` = `hag list` / `hcc list`.

### 7.1 Chọn account trước khi mở pane
`hag quota` → lấy account đầu tiên (theo thứ tự `AGY_ACCOUNTS`) còn > 0% cả 5h lẫn weekly của nhóm cần → `herdr pane run "$P" 'eval "$(hag env <acct>)"; export CLAUDE_PLUGIN_ROOT=<PLUGIN_ROOT_<vai>>'` rồi `agent start` (SKILL.md 0.4). Agent kế thừa env của shell pane.

### 7.2 Hết quota giữa chừng
Dấu hiệu: lệnh nền về `idle` / `blocked` mà file output thiếu `STATUS:`, màn hình báo quota / rate limit / resource exhausted.
1. `herdr agent read <name> --source recent-unwrapped --lines 40` xác nhận.
2. Thoát agent về shell prompt (như mục 4.4 task hard bước 1).
3. `herdr pane run <pane ID> 'eval "$(hag env <acct kế còn quota>)"'`, `agent start` lại cùng tên, pane, model; đổi nhãn.
4. Prompt nền "Đọc <TEAM>/worker.md, brief <TEAM>/briefs/<ID>.md[, plan đã duyệt <file plan của brief>], tiếp tục từ trạng thái worktree hiện tại, ghi output theo brief". Chưa có plan duyệt → bật plan mode trước (mục 4.1). Không reset worktree.

### 7.3 Fallback claude
Mọi account agy hết nhóm cần → `hcc quota`, chọn account < 100% cả 5h và 7d → `herdr pane run <pane ID> 'eval "$(hcc env <acct>)"'` → `herdr agent start <name> --kind claude --pane <pane ID> --timeout 90000 -- --model <opus|sonnet> --dangerously-skip-permissions --add-dir <như pane agy>`, nhãn `<name> - <model> - <acct>`. Claude tự nạp plugin howls-* cài global và `.claude/skills` của dự án (không lọc theo vai); `worker.md` giữ ranh giới vai.
- Model: plan task hard → `opus`; còn lại → `sonnet`.
- Plan mode của claude cũng bật/tắt bằng `shift+tab` (mục 4.1).

Claude cũng hết → dừng giao việc mới, báo user kèm giờ reset sớm nhất (từ `hag quota` / `hcc quota`).

Ghi account đang dùng vào cột Account của bảng Panes; mọi lần đổi account (lý do, từ → sang) vào `## Decisions` của `board.md`.
