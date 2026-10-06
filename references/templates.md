# Mẫu file của PM

Mọi `<...>` thay bằng giá trị thật, đường dẫn tuyệt đối. `<TEAM>` = `<ROOT>/.howl/herdr/<slug>`. SRS, design, task plan, ledger là của `ba-srs`, `ba-design`, `pm-orchestrate`; định dạng batch bug / fix là của `handoff.md` trong `pm-orchestrate` — không có mẫu ở đây, brief chép nguyên văn phần cần. Task plan dự phòng: SKILL.md § Dự phòng. Plan của worker: mẫu trong role card `common.md`.

## 1. Brief — `<TEAM>/briefs/<ID>.md` (≤ 30 dòng)

```markdown
# Brief <ID> → <agent>
- Vai: <dev | reviewer | tester | devops> · Worktree / branch: <đường dẫn> / <branch | không (tester: <ROOT>/.howl)>
- Chuẩn bị: <git merge feat/<slug> | không có>
- Quy trình: <plan mode → ghi <file plan>, STATUS: PLAN_READY → chờ PM duyệt → thực hiện | thực hiện ngay>
- Mục tiêu: <1 câu — ý định của user>
- Việc: <task chép nguyên văn từ task plan | dòng batch bug giao | feature cần test>
- SRS / design: <ROOT>/.howl/ba/srs/<slug>.md §<n> · <ROOT>/.howl/ba/design/<slug>.md §<n>
- Skill: <SUITE>/skills/<skill>/SKILL.md (+ override `<skill>-x-*` nếu có trong suite)
- Điểm vào: <file:symbol PM đã khảo sát> (không bao giờ ghi cho tester)
- App: <URL môi trường test | lệnh chạy local> (tester, devops)
- Batch: <bug-NN cấp cho tester | bug-NN + fix-NN cho dev | fix-NN cho retest> + định dạng chép từ handoff.md
- Được phép sửa: <file/thư mục>
- Không được sửa: <...>
- Definition of Done: <tiêu chí + lệnh phải chạy xanh>
- Output: <TEAM>/<reports|reviews|battle>/<ID>.md — dòng cuối là STATUS
```

ID theo vai:

| ID | Agent | Skill | Quy trình | Ghi chú |
|---|---|---|---|---|
| `T-nn` | dev-k | `dev-implement` | plan mode, plan ở `<ROOT>/.howl/dev/plans/T-nn.md` | mode `deferred` (mặc định) \| `strict` |
| `FIX-NN` | dev sở hữu module | `dev-bugfix batch bug-NN` | plan mode | ghi `<ROOT>/.howl/dev/fixes/fix-NN.md`, `answers: bug-NN` |
| `REVIEW-T-nn` | reviewer | `dev-review review` | ngay | review `git -C <ROOT> diff <merge-base>..<merge commit>`; Tài liệu thêm `<TEAM>/reports/T-nn.md`; chỉ ghi `<TEAM>/reviews/REVIEW-T-nn.md` |
| `TC-<module>` | tester-k | `tester-testcase` | ngay | mức `happy \| normal \| carefully` từ `## Team`; chỉ SRS + design |
| `RUN-<feature>` | tester-k | `tester-run`, `tester-evidence` | ngay | App + số batch `bug-NN` do PM cấp |
| `RETEST-NN` | tester-k | `tester-run retest fix-NN` | ngay | cập nhật Status batch bug |
| `REPORT` | tester-1 | `tester-report` | ngay | gom mọi module → kết luận nghiệm thu |
| `OPS-PIPE` | devops | `devops-pipeline` | plan mode | gate lint / build / unit + C1 |
| `OPS-ENV`, `OPS-DEPLOY-<feature>` | devops | `devops-deploy`, `devops-monitor` | ngay | chỉ môi trường test |
| `BR-nn-*` | defender, tester-1 | — | ngay | mục 2 |

## 2. Battle review

Lượt battle thực hiện ngay, mỗi brief chỉ cho ghi đúng một file `<TEAM>/battle/<ID>.md`; không ai sửa code, SRS, design, plan. Dùng mẫu brief mục 1, Tài liệu = SRS + design + task plan (+ file attack khi rebut):

| Brief | Agent / worktree | Mục tiêu |
|---|---|---|
| `BR-nn-defend` | `defender`, `<ROOT>` chỉ đọc | Bảo vệ plan: vì sao chọn · phương án đã loại · rủi ro đã lường + cách chặn · chỗ yếu nhất |
| `BR-nn-attack` | `tester-1`, `<ROOT>/.howl` (chỉ đọc SRS, design, plan) | Công kích plan theo role card tester, mỗi luận điểm `A-n` |
| `BR-nn-rebut` | `defender` | Mỗi `A-n` một dòng ĐỒNG Ý (nên sửa gì) hoặc PHẢN BÁC (lý do) |

Phán quyết `<TEAM>/battle/BR-nn.md` (PM viết):

```markdown
# Battle review BR-nn — <slug>
| A-n | Mức | Defender | Phán quyết | Lý do / việc phải làm |
|-----|-----|----------|------------|-----------------------|
| A-1 | block \| should \| nit | ĐỒNG Ý \| PHẢN BÁC | ACCEPT \| REJECT \| ESCALATE | <ACCEPT: sửa gì trong plan; REJECT: vì sao; ESCALATE: câu hỏi cho user> |
Vòng: nn / MAX_BATTLE_ROUNDS · ACCEPT <n> · REJECT <n> · ESCALATE <n>
VERDICT: ACCEPT
```

Dòng cuối `VERDICT: ACCEPT` (vào build) hoặc `VERDICT: REWORK` (đổi plan → về pm-orchestrate, SKILL.md § Hợp đồng pm-orchestrate).

Transcript live `<TEAM>/battle/log.md` (pane `battle (live)` chạy `tail -F`), append sau mỗi sự kiện (giao brief, defend/attack/rebut xong, phán quyết); sự kiện không gắn file thì bỏ `cat`:

```bash
{ printf '\n── [%s] %s\n' "$(date +%H:%M)" "<ai> → <việc> (<file>)"; cat <file>; } >> <TEAM>/battle/log.md
```

## 3. Config — `<TEAM>/config.md`

```markdown
# Config — <slug>
- DOC_LANG: <...>
- Lệnh: lint `<…>` · typecheck `<…>` · build `<…>` · test `<…>` · coverage `<…>` (từ `.howl/config.yaml` `commands:` hoặc repo; không có → `pending`)
- Môi trường test: `<envs.test.url | local: <lệnh chạy app>>`
- Model: flash `<…>` · pro `<…>` · opus `<…>`
- Account: agy `<acct, …>` · claude `<acct, … | không có hcc>`
- Team: tester `off | happy | normal | carefully` · devops `on | off` · battle `yes | no`
- Task plan: <ROOT>/.howl/pm/plans/<slug>.md | <TEAM>/plan.md · Ledger: <ROOT>/.howl/pm/runs/<slug>.md | board.md
- SRS: <ROOT>/.howl/ba/srs/<slug>.md · Design: <ROOT>/.howl/ba/design/<slug>.md
```

## 4. Board — `<TEAM>/board.md`

```markdown
# Board — <slug>
Phase: <0–4> | Wave: <n> | Cửa vào: pm-orchestrate | trực tiếp | dự phòng | Cập nhật: <thời gian>

## Panes
| Agent | Pane ID | Nhãn | Model | Account | Trạng thái |
|-------|---------|------|-------|---------|------------|
| pm | <P_PM> | pm (claude - <model>) | <model> | — | open |

## Background
| Tác vụ | Agent | Bắt đầu | Hạn timeout | Trạng thái |
|--------|-------|---------|-------------|------------|

## Batches
| Bug batch | Tester | Giao dev | Fix batch | Retest | Trạng thái |
|-----------|--------|----------|-----------|--------|------------|
| bug-01 | tester-1 | dev-2 | fix-01 | RETEST-01 | open n · verified n · reopened n |

## Tasks (chỉ khi không có ledger pm-orchestrate)
| Task | Owner | Tier | Wave | Feature | Status | Plan round |
|------|-------|------|------|---------|--------|------------|
Status: TODO → PLANNING → PLAN_APPROVED → IN_PROGRESS → DONE → MERGED (sai phạm vi / merge lỗi → CHANGES); feature: building → ready → accepted

## Battle
<một dòng lý do nếu bỏ qua; có chạy: vòng · verdict · file BR-nn.md · log.md>

## Approvals (plan worker và quyền đã duyệt thay user)

## Decisions (câu trả lời của user, đổi account, kết quả spike)
```

Nhãn pane: `<name> (agy:<acct> - <model>)` hoặc `<name> (claude:<acct> - <model>)`. Tác vụ nền = ID brief + bước (plan | làm | wait); trạng thái running | returned | timeout.
