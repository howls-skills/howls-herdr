# howls-herdr

Skill cho Claude Code để **Claude làm PM điều phối một team agent qua Herdr** (terminal multiplexer cho coding agent) khi làm một tính năng. Claude ở pane gốc kiêm PM + BA: tự viết spec, design và danh sách task. Mọi worker (`dev-N`, `tester`, `reviewer`, `defender`) chạy `agy` (Antigravity CLI) bypass quyền, model theo độ khó task: gemini flash (dễ), gemini pro (vừa), opus lập plan rồi pro code (khó). Hết quota thì tự đổi account agy bằng `hag`; mọi account agy hết thì worker chuyển sang `claude`, chọn account bằng `hcc`. Nhiều `dev` chạy song song khi task độc lập, mỗi dev một worktree riêng. Worker có ghi code (dev, test full) lập plan ngắn ở plan mode trước, PM duyệt rồi mới cho làm; review độc lập và test basic chỉ đọc nên làm ngay. PM không polling: giao việc bằng lệnh chờ chạy nền kèm timeout, chỉ xử lý khi worker báo về. Quy trình spec + plan → build → test có 2 gate chờ bạn duyệt. PM không tự viết code production: nó lên plan, giao việc, duyệt plan, merge, kiểm tra kết quả và báo cáo.

Dùng khi tính năng đủ lớn để chia việc cho nhiều agent. Task một agent tự làm được, hoặc chỉ cần điều khiển một pane lẻ, thì dùng thẳng skill `herdr`.

## Team

| Agent | Vai trò | Chạy · model | Làm việc ở | Được ghi |
|---|---|---|---|---|
| `pm` | PM + BA, merge | `claude`, pane gốc · model hiện tại | `<ROOT>`, nhánh `feat/<slug>` | `.team/<slug>/`, merge; không code production |
| `dev-N` | Developer | `agy` · easy `FLASH_MODEL`, medium `PRO_MODEL`, hard `OPUS_MODEL` plan → `PRO_MODEL` code | `<repo>--dev-N`, nhánh `feat/<slug>-dev-N` | chỉ file brief cho phép |
| `tester` | QA / Tester | `agy` · `FLASH_MODEL` | `<repo>--test`, nhánh `feat/<slug>-test` | chỉ file test, fixture, test data |
| `reviewer` | Review độc lập (tuỳ chọn) | `agy` · `PRO_MODEL` | `<ROOT>` (chỉ đọc) | chỉ `.team/<slug>/reviews/` |
| `defender` | Bảo vệ plan ở battle review | `agy` · `OPUS_MODEL` | `<ROOT>` (chỉ đọc) | chỉ `.team/<slug>/battle/` |

- **Model tự chọn:** Phase 0 chạy `agy models`, lấy gemini `-flash-high` mới nhất làm `FLASH_MODEL`, gemini `-pro-high` mới nhất làm `PRO_MODEL`, bản opus làm `OPUS_MODEL`, ghi vào `team.env` + `config.md`. Đặt trong cấu hình để ghi đè.
- **Độ khó task** (`tasks.md` ghi `model:`): `hard` (xuyên module, data model, public API, bảo mật, concurrency, thuật toán không có khuôn mẫu trong repo) → `OPUS_MODEL` lập plan, PM duyệt xong khởi động lại agent cùng pane bằng `PRO_MODEL` để code theo plan đã duyệt; `medium` (logic mới trong một module hoặc có khuôn mẫu) → `PRO_MODEL`; `easy` (sửa nhỏ, cơ học) → `FLASH_MODEL`.
- **Quota & account:** trước khi mở pane, PM chọn account agy còn quota của nhóm model (Gemini cho flash/pro, Claude and GPT cho opus) bằng `hag quota`, nạp vào shell pane bằng `eval "$(hag env <acct>)"`. Hết quota giữa chừng → thoát agent, đổi account kế, start lại cùng model và làm tiếp trên worktree hiện tại. Mọi account agy hết → worker chạy `claude` (account chọn bằng `hcc`; plan task hard/defender dùng opus, còn lại sonnet). Claude cũng hết → PM dừng giao việc, báo bạn giờ reset sớm nhất.
- **Dev song song:** task cùng wave, không sửa chung file → mỗi task một pane `dev-N` + worktree `<repo>--dev-N` riêng, tối đa `MAX_PARALLEL_DEVS`. Worktree dev tạo lúc mở pane, tái dùng cho task kế tiếp.

Quy tắc vàng: mỗi worktree chỉ có một agent ghi tại một thời điểm; các task cùng wave không sửa chung file.

### Pane theo nhu cầu

PM không dựng sẵn cả team. Pane của một vai chỉ mở khi quy trình tới lúc cần vai đó, được đặt nhãn `<role> (<provider>:<account> - <model>)` ngay khi tạo (vd `pm (claude - opus)`, `dev-1 (agy:work - gemini-3.8-flash-high)`, `dev-2 (agy:personal - claude-opus-4-6-thinking)`, `dev-3 (claude:main - sonnet)`), và đóng khi hàng đợi của vai đó trống: mọi brief đã có dòng `STATUS:` cuối và PM đã kiểm. Pane được giữ qua các vòng sửa của cùng một task; pane dev đang mở được tái dùng cho task kế tiếp cùng model.

| Vai | Mở | Đóng |
|---|---|---|
| `dev-N` | Giao task cần thêm dev (≤ `MAX_PARALLEL_DEVS`) | Task đã merge và không còn task nào cùng model chờ |
| `tester` | Phase 1.5 (công kích) hoặc Phase 3 | Xong lượt của mình; test full chạy nền thì đóng khi report cuối về |
| `reviewer` | Task đầu tiên merge xong (nếu bật review độc lập) | Hết task chờ review |
| `defender` | Đầu Phase 1.5 | Cuối Phase 1.5 |
| `battle (live)` | Cùng lúc `defender` | Cùng lúc `defender` |

### Plan trước, làm sau

Mọi worker start bằng `agy --model <model> --dangerously-skip-permissions --add-dir .team/<slug>` (thư mục team được thêm vào workspace, không cần copy file sang worktree). Không dùng `--mode plan` lúc start, vì bypass khiến agy tự duyệt luôn plan của chính nó. Thay vào đó, trước mỗi brief có ghi code (`T-nn`, `B-nn`, `TEST-FULL`) PM chuyển worker sang plan mode bằng `shift+tab`; worker khảo sát (không chạy test/build), ghi plan ≤ 30 dòng ra `.team/<slug>/plans/<ID>.md` với dòng cuối `STATUS: PLAN_READY` rồi dừng. Gate dựa trên file, không phụ thuộc hộp thoại. `REVIEW-*`, `TEST-1` làm ngay, reviewer không chạy lại test.

Role card giới hạn phạm vi đọc của worker: không đọc skill (`.agents/`, `.claude/`, `.gemini/`), không đọc plan/report của worker khác hay team khác, code chỉ đọc file brief trỏ tới (mục "Điểm vào"). Tránh worker agy tự kích hoạt skill PM và lan man khảo sát.

PM đọc plan: đúng file được phép sửa, không thêm dependency, phủ Definition of Done → thoát plan mode và cho làm; ngoài phạm vi → trả nhận xét một dòng cho worker sửa, quá `MAX_PLAN_ROUNDS` vòng thì hỏi bạn. Sau khi làm xong, PM kiểm `git status --short` + `git diff --stat` + test trong worktree trước khi merge. Đánh đổi: không còn hộp thoại nào chặn một lệnh sai của worker trước khi nó chạy; giới hạn nằm ở brief, role card, plan đã duyệt và bước kiểm diff.

### Không polling

Mỗi lần giao việc, PM chạy `herdr agent prompt <name> "<1 câu>" --wait --timeout <AGENT_TIMEOUT_MS>` ở chế độ nền (Bash `run_in_background`), mỗi agent một lệnh. Harness báo PM khi lệnh thoát: worker về idle (plan xong, hỏi, bị chặn, xong) hoặc hết timeout. Giữa chừng PM không đọc màn hình, không `sleep`, không vòng `agent wait`. Hết `AGENT_TIMEOUT_MS` (mặc định 20 phút) mà worker chưa báo → PM mới chủ động đọc pane chẩn đoán; 2 lần liên tiếp → báo bạn.

Việc phụ không chặn PM: review độc lập và test full chạy nền theo cùng cơ chế, PM đi tiếp và xử lý findings khi thông báo về.

## Quy trình

| Phase | Ai làm | Việc | Gate |
|---|---|---|---|
| 0 — Khởi tạo | PM | Kiểm môi trường, tạo nhánh + worktree test, chọn model, sinh role card, tạo `board.md`, **hỏi bạn mức test** (basic / full) và có review độc lập không (chưa mở pane worker nào) | |
| 1 — Spec + Plan | PM (kiêm BA) | Tự viết `spec.md`, `design.md`, `tasks.md` (task, `model: easy \| medium \| hard`, wave, file được phép sửa, AC, DoD), xác định lệnh test/lint | |
| 1.5 — Battle review (tuỳ chọn) | `defender` + `tester` | Chạy **trước G1**: `defender` bảo vệ plan, `tester` công kích, PM ra phán quyết rồi mới trình bạn | |
| — | | | **G1**: duyệt spec + plan |
| 2 — Xây dựng | `dev-N` song song | Mỗi task: plan mode → PM duyệt plan → làm → report; PM kiểm diff + test rồi merge nhánh dev vào `feat/<slug>` | |
| 2b — Review độc lập (tuỳ chọn, chạy nền) | `reviewer` | Review diff từng task theo spec/design, ghi `reviews/T-nn.md`; PM không chờ | |
| 3 — Kiểm thử | `tester` | **basic**: TEST_CMD + LINT_CMD + smoke từng AC, PM chờ. **full**: thêm test plan, test tự động, e2e, regression — chạy nền, PM không chờ | |
| 3b — Sửa lỗi | `dev` của task gốc | Bug critical/major (từ test hay review) → task `B-nn`, cùng vòng plan → duyệt → làm → merge; retest | |
| 4 — Hoàn tất | PM | Merge nhánh test, chạy test + lint lần cuối, tự kiểm độc lập, viết `summary.md` (review/test nền chưa xong ghi "đang chạy") | **G2**: nghiệm thu |

PM chỉ làm phiền bạn ở Phase 0 (mức test), 2 gate, khi có câu hỏi mở, khi có quyền cần bạn duyệt, hoặc khi phải leo thang: plan quá `MAX_PLAN_ROUNDS` vòng sửa, quá `MAX_BUG_LOOPS` vòng sửa lỗi mà còn bug critical/major, hay một worker hết timeout 2 lần liên tiếp. Finding critical/major từ tác vụ nền về sau G2 → PM báo bạn ngay và đề xuất Phase 3b.

## Battle review

Một vòng review đối kháng **tuỳ chọn** chèn sau khi PM viết xong spec + plan, **trước** khi bạn duyệt G1. Mục đích: bắt lỗi kiến trúc lúc còn là văn bản, thay vì phát hiện ở Phase 3 khi code đã viết xong. Chỉ recommend cho task khó (xem "Khi nào chạy" dưới) — không hỏi tràn lan cho mọi task.

Chạy theo lượt: `defender` (agy, `OPUS_MODEL`) viết bản bảo vệ plan (vì sao chọn phương án này, phương án nào đã loại, rủi ro đã lường, chỗ tự thấy yếu nhất) — song song với `tester` viết bản công kích: mỗi luận điểm một mục `A-n` gồm vấn đề · kịch bản hỏng cụ thể · mức critical/major/minor · đề xuất, bắt buộc soi AC chưa được task nào phủ, edge case và trạng thái lỗi thiếu, rủi ro regression, giả định ngầm, chi phí bảo trì. Sau đó `defender` phản biện từng `A-n`: ĐỒNG Ý (nên sửa gì) hoặc PHẢN BÁC (lý do/dẫn chứng). Ở mọi bước cả hai **không được sửa code lẫn tài liệu plan** — chỉ lập luận, mỗi lượt ghi đúng một file trong `battle/`, không cần plan mode.

PM đối chiếu attack + phản biện rồi ra phán quyết cho từng `A-n`: `ACCEPT` (PM sửa `design.md` / `tasks.md`, kể cả khi defender phản bác), `REJECT` (kèm lý do), `ESCALATE` (gom lại hỏi bạn). Verdict `REWORK` thì PM sửa plan rồi chạy vòng sau, tối đa `MAX_BATTLE_ROUNDS` vòng; còn `A-n` critical chưa xử lý khi hết vòng thì PM dừng và hỏi bạn. Verdict `ACCEPT` thì đi thẳng lên G1 kèm đường dẫn file phán quyết.

Bốn file, đều nằm trong `.team/<slug>/battle/`: `BR-nn-defend.md` (defender), `BR-nn-attack.md` (tester), `BR-nn-rebut.md` (defender phản biện), `BR-nn.md` (phán quyết của PM, dòng cuối `VERDICT: ACCEPT | REWORK`).

### Xem realtime

PM mở thêm một pane `battle (live)` (không chạy agent, chỉ `tail -F`) ngay khi Phase 1.5 bắt đầu, đóng cùng lúc với pane `defender`. Sau mỗi lượt (giao brief, defend/attack/rebut xong, phán quyết), PM append nội dung vào `.team/<slug>/battle/log.md` — pane `battle (live)` hiện ngay lập tức, nên bạn xem được hai agent "tranh luận" theo thời gian thực mà không cần tự mở từng file. `log.md` giữ lại sau khi đóng pane, làm biên bản.

Khi nào chạy: `BATTLE_REVIEW = no` bỏ hẳn, `yes` luôn chạy, `auto` (mặc định) thì PM đối chiếu ngưỡng — đạt ít nhất 2 trong 4 điều kiện sau thì hỏi bạn một câu có/không: `tasks.md` có ≥ 6 task hoặc ≥ 3 wave; plan đổi schema DB, đổi public API hoặc thêm dependency; plan chạm ≥ 10 file hoặc nhiều package; bạn mô tả yêu cầu là lớn / phức tạp / rủi ro cao. Task nhỏ, đơn giản thì `auto` tự bỏ qua, không hỏi.

## Khác gì skill `herdr` gốc

`herdr` là tài liệu tham chiếu CLI; `howls-herdr` là lớp điều phối đặt trên nó. Skill này **phụ thuộc** `herdr` chứ không thay thế: PM đọc `herdr` trước lệnh đầu tiên để lấy cú pháp, ID và quy tắc an toàn.

| | `herdr` | `howls-herdr` |
|---|---|---|
| Tầng | Primitive: workspace, tab, pane, agent, ID, read source | Vai trò PM + quy trình 5 phase + 2 gate |
| Phạm vi mặc định | Một sibling pane, cùng thư mục; không tạo worktree nếu bạn không yêu cầu | Tự tạo nhánh `feat/<slug>*`, worktree test + một worktree cho mỗi dev song song; pane mở theo nhu cầu, có nhãn kèm model, đóng khi vai xong việc |
| Hộp thoại của agent khác | Luôn hỏi bạn trước khi trả lời | Worker chạy bypass nên gần như không hỏi; PM tự duyệt trong một whitelist hẹp (xem [An toàn](#an-toàn)), ngoài whitelist vẫn hỏi bạn |
| Chờ agent | `agent wait` / đọc màn hình | Lệnh `agent prompt --wait --timeout` chạy nền, harness báo khi xong; không polling |
| Nhận kết quả | Đọc màn hình; ghi ra file chỉ là phương án dự phòng | Luôn qua file: brief vào, plan + report ra, dòng cuối `STATUS: PLAN_READY \| DONE \| BLOCKED \| NEED_INPUT` |
| Cách worker làm | Tuỳ prompt | Plan mode trước → ghi `plans/<ID>.md` → PM duyệt → làm ở bypass; PM kiểm diff sau mỗi brief |
| Tín hiệu hoàn thành | Trạng thái `idle` / `done` | File output có dòng `STATUS:`, cộng PM tự kiểm `git log`, `git diff --stat` và kết quả test |
| Bộ nhớ | Không có | `board.md` + `team.env`; mất ngữ cảnh thì đọc lại để làm tiếp |

Phần của `herdr` mà skill này không dùng: `--machine` (máy SSH), `pane run` / `pane wait-output` cho lệnh thường (trừ pane `battle (live)`), quản lý workspace/tab.

## Yêu cầu

- `herdr`, `agy`, `claude`, `jq`, `git`, `hag` trên PATH (`claude` chạy ở pane PM, và ở worker khi mọi account agy hết quota).
- `hcc` trên PATH để fallback worker sang `claude` khi mọi account agy hết quota (thiếu thì chỉ mất fallback này).
- Claude Code chạy **trong một pane của Herdr** (`HERDR_ENV=1`).
- Skill `herdr` đã cài.
- `agy models` liệt kê được model gemini `-flash-high`, gemini `-pro-high` và opus (hoặc bạn tự đặt `FLASH_MODEL` / `PRO_MODEL` / `OPUS_MODEL`).
- Repo git, working tree sạch; chưa có nhánh `feat/<slug>*` hay thư mục `<repo>--*` trùng tên (PM sẽ dừng và hỏi, không tự xoá).

## Cài đặt

```bash
# Claude Code plugin
claude plugin marketplace add https://scm.howlpendragon.io.vn/howls-skills/howls-skills.git
claude plugin install howls-herdr@howls-skills

# hoặc npx skills (user-level)
npx skills add https://scm.howlpendragon.io.vn/howls-skills/howls-herdr.git -g -a claude-code
```

## Dùng

Mở Claude Code trong một pane Herdr tại repo cần làm, rồi gọi:

```
/howls-herdr <mô tả tính năng cần làm>
```

Hoặc nói tự nhiên: "làm PM", "điều phối team", "chạy team herdr", "giao cho team làm tính năng X".

PM sẽ:

- Hỏi bạn một lượt: mức test (basic mặc định / full) và có review độc lập không (mặc định có).
- Chọn `<slug>` kebab-case từ yêu cầu, tạo nhánh `feat/<slug>` tại repo và worktree `<repo>--test` cạnh repo; worktree `<repo>--dev-N` tạo khi mở pane dev.
- Đổi nhãn pane gốc thành `pm (claude - <model>)`; mở pane cho từng vai khi tới lượt (pane đầu tiên ở bên phải pane PM, các pane sau xếp dọc bên dưới), nạp account agy, đặt nhãn `<role> (agy:<account> - <model>)`, mở đúng thư mục làm việc; đóng pane khi vai đó xong việc.
- Tạo `.team/<slug>/` trong repo (đã thêm vào `.git/info/exclude`, không lọt vào commit) và sinh role card cho từng vai.
- Giao việc bằng file brief; prompt gửi cho worker chỉ là một câu trỏ tới brief, chạy nền, chờ worker báo về.

Gọi lại với cùng slug khi `.team/<slug>/board.md` đã tồn tại: PM hỏi bạn tiếp tục phiên cũ (đọc `board.md` + `team.env`, làm tiếp từ phase ghi trên board) hay đổi slug mới.

## Cấu hình

Sửa block "Cấu hình" đầu [SKILL.md](SKILL.md), hoặc nói với PM khi gọi skill. Không nói gì thì dùng mặc định.

| Khoá | Mặc định | Ý nghĩa |
|---|---|---|
| `DOC_LANG` | tiếng Việt cho tài liệu; tiếng Anh cho code, comment, commit message | Ngôn ngữ đầu ra |
| `TEST_CMD`, `LINT_CMD` | trống | Để trống thì PM tự xác định từ repo ở Phase 1 và ghi vào `config.md` |
| `FLASH_MODEL` | `auto` | Task easy, `tester`; `auto` = gemini `-flash-high` mới nhất trong `agy models` |
| `PRO_MODEL` | `auto` | Task medium, code task hard, `reviewer`; `auto` = gemini `-pro-high` mới nhất |
| `OPUS_MODEL` | `auto` | Plan task hard, `defender`; `auto` = model opus trong `agy models` |
| `AGY_ACCOUNTS` | `auto` | Account agy theo thứ tự ưu tiên khi xoay; `auto` = `hag list` |
| `CLAUDE_ACCOUNTS` | `auto` | Account claude cho fallback; `auto` = `hcc list` |
| `MAX_PARALLEL_DEVS` | `3` | Số pane dev tối đa chạy song song |
| `TEST_LEVEL` | `ask` | `ask`: hỏi bạn ở Phase 0 (mặc định basic); `basic`: TEST_CMD + smoke theo AC, PM chờ; `full`: thêm test plan, e2e, regression, chạy nền |
| `INDEPENDENT_REVIEW` | `ask` | `ask`: hỏi bạn ở Phase 0 (mặc định có); `yes` / `no`: bật / tắt `reviewer` chạy nền |
| `BATTLE_REVIEW` | `auto` | `auto`: PM đối chiếu ngưỡng rồi hỏi bạn; `yes`: luôn chạy; `no`: bỏ hẳn Phase 1.5 |
| `MAX_BATTLE_ROUNDS` | `1` | Số vòng `REWORK` tối đa của battle review trước khi hỏi bạn |
| `MAX_PLAN_ROUNDS` | `2` | Số vòng sửa plan của một worker trước khi hỏi bạn |
| `MAX_BUG_LOOPS` | `3` | Số vòng sửa lỗi tối đa trước khi hỏi bạn |
| `AGENT_TIMEOUT_MS` | `1200000` | Thời gian chờ mỗi lần giao việc (20 phút); quá hạn PM mới chủ động kiểm pane |

`DOC_LANG`, `TEST_CMD`, `LINT_CMD`, mức test, model của một phiên nằm ở `.team/<slug>/config.md`; đổi giá trị không cần sinh lại role card. Muốn đổi cách từng vai làm việc, sửa `assets/roles/{common,dev,tester,reviewer}.md` — có hiệu lực từ lần khởi tạo team kế tiếp.

## Thư mục `.team/<slug>/`

```
team.env          slug, đường dẫn, pane ID của PM, FLASH_MODEL, PRO_MODEL, OPUS_MODEL — để tra cứu
config.md         DOC_LANG, TEST_CMD, LINT_CMD, TEST_LEVEL, INDEPENDENT_REVIEW, model hiện hành
board.md          phase, wave, bảng pane (kèm model, account), tác vụ nền đang chạy, task, bug, quyền và plan đã duyệt thay bạn, quyết định của bạn
roles/            role card đã điền đường dẫn thật: dev, tester, reviewer
spec.md           PM viết
design.md         PM viết
tasks.md          task, model (easy | medium | hard), wave, file được phép sửa, AC, DoD
briefs/           T-nn, B-nn, REVIEW-T-nn, TEST-1 / TEST-FULL, BR-nn-defend, BR-nn-attack, BR-nn-rebut …
plans/            <ID>.md — plan của worker, dòng cuối STATUS: PLAN_READY
reports/          report từng task
reviews/          T-nn — kết quả review độc lập
battle/           BR-nn-defend, BR-nn-attack, BR-nn-rebut, BR-nn, log.md — battle review (Phase 1.5)
test-report.md
bugs/             B-nn, mỗi bug một file
summary.md        báo cáo nghiệm thu ở G2
```

Mẫu brief, plan, `config.md`, `board.md`: [references/templates.md](references/templates.md).

## An toàn

Mọi worker chạy `agy` bypass quyền nên không hỏi quyền (trừ trust thư mục lúc khởi động). Giới hạn nằm ở: brief (file được phép sửa), role card (các việc ở danh sách "phải hỏi bạn" bị cấm — worker phải dừng với `STATUS: NEED_INPUT`), plan PM đã duyệt trước khi làm, và bước PM kiểm `git status` + `git diff --stat` + test sau mỗi brief trước khi merge.

PM **được tự duyệt**:

- Trust thư mục repo và các worktree của team.
- Plan của worker nằm trong phạm vi brief (đúng file được phép sửa, không thêm dependency, phủ Definition of Done).
- Đọc/tìm file trong dự án; tạo/sửa file trong phạm vi brief của worker đó và trong `.team/<slug>/`.
- Chạy test, lint, typecheck, build, formatter.
- `git status/diff/log/add/commit`; `git merge` giữa các nhánh `feat/<slug>*`.
- Cài dependency đúng theo lockfile hiện có, không sửa lockfile (`npm ci`, `pnpm install --frozen-lockfile`).

PM **phải hỏi bạn** trước khi duyệt: thêm/xoá/nâng dependency hoặc sửa lockfile; lệnh gọi mạng ngoài việc cài dependency; xoá hàng loạt hoặc sửa file ngoài dự án; đụng secrets, `.env`, DB hay migration trên môi trường thật; `git push`, `reset --hard`, `rebase`, force, xoá nhánh; sửa CI hoặc hạ tầng; và mọi thứ nó không chắc. Mọi quyền và plan đã tự duyệt được ghi vào mục Approvals của `board.md` và liệt kê lại trong `summary.md`.

PM tự merge các nhánh `feat/<slug>-dev-N` và `feat/<slug>-test` vào `feat/<slug>`. Sau G2, PM **không** merge vào nhánh gốc, không push, không xoá worktree khi bạn chưa yêu cầu. Khi bạn bảo dọn: PM chỉ đóng pane nó đã mở mà còn sót, bỏ qua worktree còn thay đổi chưa commit, không dùng `--force`, và giữ nguyên các nhánh `feat/<slug>*` cùng thư mục `.team/<slug>/`.

Chi tiết lệnh chuẩn, chờ theo sự kiện, duyệt plan của worker agy, xử lý sự cố, quota & account, chính sách duyệt quyền, quy trình dọn nhiều worktree dev: [references/herdr-ops.md](references/herdr-ops.md).

## Cấu trúc package

```
SKILL.md                  vai trò PM kiêm BA, cấu hình, Phase 0–4
references/herdr-ops.md   vận hành Herdr cho PM
references/templates.md   mẫu spec, brief, plan, config.md, board.md, battle review
assets/roles/             role card: common + dev, tester, reviewer
CHANGELOG.md
```

Version nằm ở `metadata.version` trong frontmatter của `SKILL.md`. Lịch sử thay đổi: [CHANGELOG.md](CHANGELOG.md).
