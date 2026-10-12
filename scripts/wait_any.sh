#!/usr/bin/env bash
# wait_any.sh — chặn tới khi MỘT worker cần PM xử lý, cho pane gốc không có thông báo task nền (codex, agy).
#   wait_any.sh [--timeout <giây>] [--interval <giây>] <tên agent>=<file output> ...
# In một dòng rồi thoát 0:
#   <tên> STATUS: ...        file output có dòng cuối (khác rỗng) bắt đầu bằng "STATUS:" mới (khác lúc bắt đầu chờ)
#   <tên> blocked            agent ở trạng thái blocked (hộp thoại, quyền)
#   <tên> idle-no-status     agent đã chạy rồi về idle/done mà file chưa có STATUS mới
#   timeout                  hết giờ, không worker nào cần xử lý (thoát 2) → chạy lại
# Script làm việc chờ; LLM gọi một lần, không tự polling.
set -uo pipefail

TIMEOUT=540 INTERVAL=5
while [ $# -gt 0 ]; do
  case "$1" in
    --timeout) TIMEOUT=$2; shift 2 ;;
    --interval) INTERVAL=$2; shift 2 ;;
    *) break ;;
  esac
done
[ $# -gt 0 ] || { echo "dùng: wait_any.sh [--timeout s] <agent>=<file> ..." >&2; exit 64; }

last_status() { [ -f "$1" ] && grep -v '^[[:space:]]*$' "$1" | tail -1 | grep '^STATUS:' || true; }
state() { herdr agent get "$1" 2>/dev/null | jq -r '[.. | .agent_status? // empty][0] // "unknown"'; }

names=() files=() start=() seen=()
for pair in "$@"; do
  names+=("${pair%%=*}"); files+=("${pair#*=}")
  start+=("$(last_status "${pair#*=}")"); seen+=(0)
done

deadline=$((SECONDS + TIMEOUT))
while [ $SECONDS -lt $deadline ]; do
  for i in "${!names[@]}"; do
    s=$(last_status "${files[$i]}")
    if [ -n "$s" ] && [ "$s" != "${start[$i]}" ]; then echo "${names[$i]} $s"; exit 0; fi
    st=$(state "${names[$i]}")
    case "$st" in
      blocked) echo "${names[$i]} blocked"; exit 0 ;;
      working) seen[$i]=1 ;;
      idle|done) if [ "${seen[$i]}" = 1 ]; then
                   sleep 2; s=$(last_status "${files[$i]}")   # file có thể ghi ngay sau khi về idle
                   if [ -n "$s" ] && [ "$s" != "${start[$i]}" ]; then echo "${names[$i]} $s"; else echo "${names[$i]} idle-no-status"; fi
                   exit 0
                 fi ;;
    esac
  done
  sleep "$INTERVAL"
done
echo timeout; exit 2
