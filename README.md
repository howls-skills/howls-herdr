# howls-herder

Skill cho Claude Code để **Claude làm PM điều phối một team 4 agent qua Herdr** (terminal multiplexer cho coding agent) khi làm một tính năng: `ba` + `senior` chạy `claude`, `middle` + `tester` chạy `agy` (Antigravity CLI), pane mở theo nhu cầu và đóng khi vai đó xong việc, `middle` và `tester` có worktree riêng. Worker `claude` lập plan ở plan mode, PM duyệt plan rồi worker chạy bypass quyền để làm; worker `agy` chạy bypass quyền ngay từ đầu, nhận brief là làm ngay. Quy trình spec → design → build → review → test, có 3 gate chờ bạn duyệt. PM không tự viết code production: nó giao việc, theo dõi, kiểm tra kết quả, xử lý sự cố và báo cáo.

Dùng khi tính năng đủ lớn để chia việc cho nhiều agent. Task một agent tự làm được, hoặc chỉ cần điều khiển một pane lẻ, thì dùng thẳng skill `herdr`.

## Team

| Agent | Vai trò | Kind | Làm việc ở | Được ghi |
|---|---|---|---|---|
| `ba` | Business Analyst | claude | `<ROOT>` (chỉ đọc code) | chỉ file trong `.team/<slug>/` |
| `senior` | Senior dev / tech lead | claude | `<ROOT>`, nhánh `feat/<slug>` | code, review, merge |
| `middle` | Middle dev | agy | `<repo>--middle`, nhánh `feat/<slug>-middle` | chỉ file brief cho phép |
| `tester` | QA / Tester | agy | `<repo>--test`, nhánh `feat/<slug>-test` | chỉ file test, fixture, test data |

Quy tắc vàng: mỗi worktree chỉ có một agent ghi tại một thời điểm; hai dev không sửa cùng một file trong cùng một wave.

### Pane theo nhu cầu

PM không dựng sẵn cả team. Pane của một vai chỉ mở khi quy trình tới lúc cần vai đó, được đặt nhãn `<tên agent> (<provider>)` (vd `ba (claude)`, `middle (agy)`) ngay khi tạo, và đóng ngay khi task của vai đó hoàn thành: report đã kiểm, review pass, nhánh đã merge. Pane được giữ qua các vòng sửa / review của cùng một task.

| Vai | Mở | Đóng |
|---|---|---|
| `ba` | Đầu Phase 1 | Sau khi bạn duyệt G1 |
| `senior` | Đầu Phase 2 | Khi hết task / review / merge đang chờ; mở lại cho Phase 4b, Phase 5 |
| `middle` | Khi giao task middle đầu tiên | Task đã approve + merge và chưa có task kế tiếp |
| `tester` | Phase 2.5 nếu chạy battle review, ngược lại wave đầu Phase 3 (viết test plan) | Xong `BR-nn.md` → đóng; mở lại wave đầu Phase 3, test plan đã kiểm → đóng; mở lại ở Phase 4, đóng khi test report cuối đã kiểm |
| `battle (live)` | Cùng lúc mở pane `tester` ở Phase 2.5 | Cùng lúc đóng pane `tester` cuối Phase 2.5 |

### Worker claude plan rồi bypass, worker agy bypass ngay

`ba` và `senior` được khởi động với `claude --permission-mode plan --allow-dangerously-skip-permissions`. Mỗi lần nhận brief, worker khảo sát, trình plan và dừng ở hộp thoại duyệt; PM đọc plan, tự duyệt bằng phương án "bypass permissions" khi plan nằm trong phạm vi brief (file được phép sửa, không thêm dependency, phủ Definition of Done) — worker sau đó thực hiện brief không còn hộp thoại quyền nào chặn; plan ngoài phạm vi → trả về sửa hoặc hỏi bạn. Không thấy phương án bypass trên màn hình (alias shell ghi đè flag, CLI cũ) → PM chọn "auto-accept edits" làm hẹp nhất thay thế. Brief kế tiếp cần plan mới thì PM chuyển worker về plan mode bằng `shift+tab`.

`middle` và `tester` được khởi động với `agy --dangerously-skip-permissions`: không lập plan chờ duyệt, không hỏi quyền, nhận brief là làm ngay. Không ghép thêm `--mode plan`, vì flag bypass khiến agy tự duyệt luôn plan của chính nó. Giới hạn của cả 4 vai sau khi vào bypass nằm ở brief (file được phép sửa), role card và việc PM kiểm `git status` + `git diff --stat` của worktree sau mỗi brief; task của `middle` vẫn qua review của `senior` trước khi merge. Đánh đổi: không còn hộp thoại nào chặn một lệnh sai của worker trước khi nó chạy.

## Quy trình

| Phase | Ai làm | Việc | Gate |
|---|---|---|---|
| 0 — Khởi tạo | PM | Kiểm môi trường, tạo nhánh + 2 worktree, sinh role card, tạo `board.md` (chưa mở pane nào) | |
| 1 — Phân tích | `ba` | Viết `spec.md`; PM review, gom câu hỏi mở hỏi bạn một lượt | **G1**: duyệt spec |
| 2 — Thiết kế | `senior` | Viết `design.md` + `tasks.md` (task, owner, wave, file được phép sửa), xác định lệnh test/lint | **G2**: duyệt design |
| 2.5 — Battle review (tuỳ chọn) | `senior` + `tester` | Chạy **trước G2**: `senior` bảo vệ design, `tester` công kích, PM đối chiếu ra phán quyết rồi mới trình bạn duyệt | |
| 3 — Xây dựng | `senior` + `middle` song song, `tester` viết test plan | Làm theo wave; task của `middle` được `senior` review rồi merge | |
| 4 — Kiểm thử | `tester` | Chạy toàn bộ test, viết `test-report.md`, mỗi bug một file | |
| 4b — Sửa lỗi | owner của task | Sửa → review → retest kèm regression | |
| 5 — Hoàn tất | `senior` + PM | Merge nhánh test, chạy test + lint lần cuối, PM tự kiểm độc lập, viết `summary.md` | **G3**: nghiệm thu |

PM chỉ làm phiền bạn ở 3 gate, khi có câu hỏi mở, khi có quyền cần bạn duyệt, hoặc khi phải leo thang: quá `MAX_REVIEW_ROUNDS` vòng review, quá `MAX_BUG_LOOPS` vòng sửa lỗi mà còn bug critical/major, hay một worker im lặng 2 lần liên tiếp cho cùng một task.

## Battle review

Một vòng review đối kháng **tuỳ chọn** chèn sau khi `senior` viết xong design, **trước** khi bạn duyệt G2. Mục đích: bắt lỗi kiến trúc lúc còn là văn bản, thay vì phát hiện ở Phase 4 khi code đã viết xong. Chỉ recommend cho task khó (xem "Khi nào chạy" dưới) — không hỏi tràn lan cho mọi task.

Chạy theo lượt, không còn độc lập hoàn toàn: `senior` viết bản bảo vệ design của chính mình (vì sao chọn phương án này, phương án nào đã loại, rủi ro đã lường, chỗ tự thấy yếu nhất) — chạy song song với `tester` viết bản công kích: mỗi luận điểm một mục `A-n` gồm vấn đề · kịch bản hỏng cụ thể · mức critical/major/minor · đề xuất, bắt buộc soi AC chưa được task nào phủ, edge case và trạng thái lỗi thiếu, rủi ro regression, giả định ngầm, chi phí bảo trì. Sau đó `senior` phản biện từng `A-n` của tester: ĐỒNG Ý (sẽ sửa gì) hoặc PHẢN BÁC (lý do/dẫn chứng). Ở mọi bước cả hai **không được sửa code lẫn design** — chỉ lập luận.

PM đối chiếu attack + phản biện rồi ra phán quyết cho từng `A-n`: `ACCEPT` (senior phải sửa design, kể cả khi senior phản bác), `REJECT` (kèm lý do), `ESCALATE` (gom lại hỏi bạn). Verdict `REWORK` thì senior sửa design rồi chạy vòng sau, tối đa `MAX_BATTLE_ROUNDS` vòng; còn `A-n` critical chưa xử lý khi hết vòng thì PM dừng và hỏi bạn. Verdict `ACCEPT` thì đi thẳng lên G2 kèm đường dẫn file phán quyết.

Bốn file, đều nằm trong `.team/<slug>/battle/`: `BR-nn-defend.md` (senior), `BR-nn-attack.md` (tester), `BR-nn-rebut.md` (senior phản biện), `BR-nn.md` (phán quyết của PM, dòng cuối `VERDICT: ACCEPT | REWORK`).

### Xem realtime

PM mở thêm một pane `battle (live)` (không chạy agent, chỉ `tail -F`) ngay khi Phase 2.5 bắt đầu, đóng cùng lúc với pane `tester`. Sau mỗi lượt (giao brief, defend/attack/rebut xong, phán quyết), PM append nội dung vào `.team/<slug>/battle/log.md` — pane `battle (live)` hiện ngay lập tức, nên bạn xem được cả 2 agent "tranh luận" theo thời gian thực mà không cần tự mở từng file. `log.md` giữ lại sau khi đóng pane, làm biên bản.

Khi nào chạy: `BATTLE_REVIEW = no` bỏ hẳn, `yes` luôn chạy, `auto` (mặc định) thì PM đối chiếu ngưỡng — đạt ít nhất 2 trong 4 điều kiện sau thì hỏi bạn một câu có/không: `tasks.md` có ≥ 6 task hoặc ≥ 3 wave; design đổi schema DB, đổi public API hoặc thêm dependency; design chạm ≥ 10 file hoặc nhiều package; bạn mô tả yêu cầu là lớn / phức tạp / rủi ro cao. Đây là ngưỡng "task khó" — task nhỏ, đơn giản thì `auto` tự bỏ qua, không hỏi.

## Khác gì skill `herdr` gốc

`herdr` là tài liệu tham chiếu CLI; `howls-herder` là lớp điều phối đặt trên nó. Skill này **phụ thuộc** `herdr` chứ không thay thế: PM đọc `herdr` trước lệnh đầu tiên để lấy cú pháp, ID và quy tắc an toàn.

| | `herdr` | `howls-herder` |
|---|---|---|
| Tầng | Primitive: workspace, tab, pane, agent, ID, read source | Vai trò PM + quy trình 5 phase + 3 gate |
| Phạm vi mặc định | Một sibling pane, cùng thư mục; không tạo worktree nếu bạn không yêu cầu | Tự tạo 3 nhánh `feat/<slug>*`, 2 worktree; pane mở theo nhu cầu, có nhãn, đóng khi vai xong việc |
| Hộp thoại của agent khác | Luôn hỏi bạn trước khi trả lời | PM tự duyệt trong một whitelist hẹp (xem [An toàn](#an-toàn)); ngoài whitelist vẫn hỏi bạn |
| Nhận kết quả | Đọc màn hình; ghi ra file chỉ là phương án dự phòng | Luôn qua file: brief vào, report ra, dòng cuối `STATUS: DONE \| BLOCKED \| NEED_INPUT` |
| Cách worker làm | Tuỳ prompt | Worker claude: plan mode trước, PM duyệt rồi chạy bypass để làm. Worker agy: bypass quyền ngay từ đầu, làm ngay. Cả hai: PM kiểm diff sau mỗi brief |
| Tín hiệu hoàn thành | Trạng thái `idle` / `done` | File output có dòng `STATUS:`, cộng PM tự kiểm `git log`, `git diff --stat` và kết quả test |
| Bộ nhớ | Không có | `board.md` + `team.env`; mất ngữ cảnh thì đọc lại để làm tiếp |

Phần của `herdr` mà skill này không dùng: `--machine` (máy SSH), `pane run` / `pane wait-output` cho lệnh thường, quản lý workspace/tab.

## Yêu cầu

- `herdr`, `agy`, `claude`, `jq`, `git` trên PATH.
- Claude Code chạy **trong một pane của Herdr** (`HERDR_ENV=1`).
- Skill `herdr` đã cài.
- Repo git, working tree sạch; chưa có nhánh `feat/<slug>*` hay thư mục `<repo>--middle` / `<repo>--test` trùng tên (PM sẽ dừng và hỏi, không tự xoá).

## Cài đặt

```bash
# Claude Code plugin
claude plugin marketplace add https://scm.howlpendragon.io.vn/howlpendragon/howls-skills.git
claude plugin install howls-herder@howls-skills

# hoặc npx skills (user-level)
npx skills add https://scm.howlpendragon.io.vn/howlpendragon/howls-skills.git -g -a claude-code -s howls-herder
```

## Dùng

Mở Claude Code trong một pane Herdr tại repo cần làm, rồi gọi:

```
/howls-herder <mô tả tính năng cần làm>
```

Hoặc nói tự nhiên: "làm PM", "điều phối team", "chạy team herdr", "herder helper", "giao cho team làm tính năng X".

PM sẽ:

- Chọn `<slug>` kebab-case từ yêu cầu, tạo nhánh `feat/<slug>` tại repo và 2 worktree cạnh repo: `<repo>--middle`, `<repo>--test`.
- Mở pane cho từng vai khi tới lượt (pane đầu tiên ở bên phải pane PM, các pane sau xếp dọc bên dưới), đặt nhãn `<tên agent> (<provider>)`, mở đúng thư mục làm việc; đóng pane khi vai đó xong việc.
- Tạo `.team/<slug>/` trong repo (đã thêm vào `.git/info/exclude`, không lọt vào commit) và sinh role card cho từng agent.
- Giao việc bằng file brief; prompt gửi cho worker chỉ là một câu trỏ tới brief. Worker claude trình plan trước, PM duyệt rồi worker chạy bypass để làm; worker agy làm ngay.

Gọi lại với cùng slug khi `.team/<slug>/board.md` đã tồn tại: PM hỏi bạn tiếp tục phiên cũ (đọc `board.md` + `team.env`, làm tiếp từ phase ghi trên board) hay đổi slug mới.

## Cấu hình

Sửa block "Cấu hình" đầu [SKILL.md](SKILL.md), hoặc nói với PM khi gọi skill. Không nói gì thì dùng mặc định.

| Khoá | Mặc định | Ý nghĩa |
|---|---|---|
| `DOC_LANG` | tiếng Việt cho tài liệu; tiếng Anh cho code, comment, commit message | Ngôn ngữ đầu ra |
| `TEST_CMD`, `LINT_CMD` | trống | Để trống thì `senior` tự xác định từ repo và ghi vào `design.md` |
| `BA_ARGS` | `--model sonnet` | Tham số truyền cho `claude` của `ba` |
| `SENIOR_ARGS` | `--model opus` | Tham số truyền cho `claude` của `senior` |
| `MIDDLE_ARGS`, `TESTER_ARGS` | trống | Tham số truyền cho `agy` |
| `REQUIRE_DESIGN_APPROVAL` | `yes` | `no` thì bỏ gate G2 |
| `BATTLE_REVIEW` | `auto` | `auto`: PM đối chiếu ngưỡng rồi hỏi bạn; `yes`: luôn chạy; `no`: bỏ hẳn Phase 2.5 |
| `MAX_BATTLE_ROUNDS` | `1` | Số vòng `REWORK` tối đa của battle review trước khi hỏi bạn |
| `MAX_REVIEW_ROUNDS` | `3` | Số vòng review tối đa cho một task trước khi hỏi bạn |
| `MAX_BUG_LOOPS` | `3` | Số vòng sửa lỗi tối đa trước khi hỏi bạn |
| `WAIT_MS` | `540000` | Thời gian chờ mỗi lệnh (Bash tool giới hạn khoảng 10 phút) |

`DOC_LANG`, `TEST_CMD`, `LINT_CMD` của một phiên nằm ở `.team/<slug>/config.md`; đổi giá trị không cần sinh lại role card. Muốn đổi cách từng vai làm việc, sửa `assets/roles/{common,ba,senior,middle,tester}.md` — có hiệu lực từ lần khởi tạo team kế tiếp.

## Thư mục `.team/<slug>/`

```
team.env          slug, đường dẫn, pane ID của PM — để tra cứu
config.md         DOC_LANG, TEST_CMD, LINT_CMD hiện hành
board.md          phase, wave, bảng pane đang mở / đã đóng, task, bug, quyền và plan đã duyệt thay bạn, quyết định của bạn
roles/            role card đã điền đường dẫn thật cho 4 agent
briefs/           SPEC, DESIGN, TESTPLAN, T-nn, BR-nn-defend, BR-nn-attack, TEST-n …
spec.md           đầu ra của ba
design.md         đầu ra của senior
tasks.md          task, owner, wave, file được phép sửa
reports/          report từng task
reviews/          T-nn-rK — review vòng K của task T-nn
battle/           BR-nn-defend, BR-nn-attack, BR-nn-rebut, BR-nn, log.md — vòng battle review (Phase 2.5)
test-plan.md      đầu ra của tester
test-report.md
bugs/             B-nn, mỗi bug một file
summary.md        báo cáo nghiệm thu ở G3
```

Mẫu brief, `config.md`, `board.md`: [references/templates.md](references/templates.md).

## An toàn

Cả 4 vai đều chạy bypass sau khi vào việc (worker `claude` sau khi PM duyệt plan, worker `agy` ngay từ đầu) nên không hỏi quyền (trừ trust thư mục lúc khởi động, và tiêu chí duyệt plan của worker `claude`). Các việc ở danh sách "phải hỏi bạn" bị cấm trong role card (worker phải dừng với `STATUS: NEED_INPUT`) và PM kiểm diff sau mỗi brief.

PM **được tự duyệt** khi worker hỏi quyền:

- Trust thư mục repo và 2 worktree của team.
- Plan của worker claude nằm trong phạm vi brief → duyệt bằng phương án bypass permissions (fallback: auto-accept edits).
- Đọc/tìm file trong dự án; tạo/sửa file trong phạm vi brief của worker đó và trong `.team/<slug>/`.
- Chạy test, lint, typecheck, build, formatter.
- `git status/diff/log/add/commit`; `git merge` giữa các nhánh `feat/<slug>*`.
- Cài dependency đúng theo lockfile hiện có, không sửa lockfile (`npm ci`, `pnpm install --frozen-lockfile`).

PM **phải hỏi bạn** trước khi duyệt: thêm/xoá/nâng dependency hoặc sửa lockfile; lệnh gọi mạng ngoài việc cài dependency; xoá hàng loạt hoặc sửa file ngoài dự án; đụng secrets, `.env`, DB hay migration trên môi trường thật; `git push`, `reset --hard`, `rebase`, force, xoá nhánh; sửa CI hoặc hạ tầng; và mọi thứ nó không chắc. Mọi quyền đã tự duyệt được ghi vào mục Approvals của `board.md` và liệt kê lại trong `summary.md`.

Tới G3 mọi pane team đã đóng theo vòng đời. Sau G3, PM **không** merge vào nhánh gốc, không push, không xoá worktree khi bạn chưa yêu cầu. Khi bạn bảo dọn: PM chỉ đóng pane nó đã mở mà còn sót, bỏ qua worktree còn thay đổi chưa commit, không dùng `--force`, và giữ nguyên các nhánh `feat/<slug>*` cùng thư mục `.team/<slug>/`.

Chi tiết lệnh chuẩn, cách chờ và chạy song song, xử lý sự cố, duyệt plan của worker, chính sách duyệt quyền, quy trình dọn dẹp: [references/herdr-ops.md](references/herdr-ops.md).

## Cấu trúc package

```
SKILL.md                  vai trò PM, cấu hình, Phase 0–5
references/herdr-ops.md   vận hành Herdr cho PM
references/templates.md   mẫu brief, config.md, board.md
assets/roles/             role card: common + ba, senior, middle, tester
CHANGELOG.md
```

Version nằm ở `metadata.version` trong frontmatter của `SKILL.md`. Lịch sử thay đổi: [CHANGELOG.md](CHANGELOG.md).
