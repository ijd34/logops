#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")" || exit 1

usage() {
  cat << 'EOF'
用法: ./check.sh [--help]
巡检：磁盘使用率、内存使用率、compose 中 web 是否 running。
任一异常写 alert.log 并以退出码 1 结束。
阈值来自 .env：DISK_THRESHOLD（默认 80）、MEM_THRESHOLD（默认 90）。
EOF
}

case "${1:-}" in
  -h|--help) usage; exit 0 ;;
  "") ;;
  *) echo "未知参数: $1" >&2; usage >&2; exit 2 ;;
esac

log() { printf '[%s] %s\n' "$(date '+%F %T')" "$*"; }

ALERT="alert.log"
rc=0

alert() {
  log "$*"
  printf '[%s] %s\n' "$(date '+%F %T')" "$*" >> "$ALERT"
  rc=1
}

[[ -f .env ]] || { log '.env 不存在，请先执行 ./init.sh'; exit 1; }

DISK_THRESHOLD=""
MEM_THRESHOLD=""
while IFS='=' read -r key val; do
  case "$key" in
    DISK_THRESHOLD) DISK_THRESHOLD="${val:-80}" ;;
    MEM_THRESHOLD)  MEM_THRESHOLD="${val:-90}" ;;
  esac
done < .env
DISK_THRESHOLD="${DISK_THRESHOLD:-80}"
MEM_THRESHOLD="${MEM_THRESHOLD:-90}"

use=$(df -P / | awk 'NR==2{gsub(/%/,"",$5); print $5}')
use="${use:-0}"
[[ $use -gt $DISK_THRESHOLD ]] && alert "磁盘 ${use}% 超阈值"

mem=$(free | awk '/Mem:/{printf "%d", $3/$2*100}')
mem="${mem:-0}"
[[ $mem -gt $MEM_THRESHOLD ]] && alert "内存 ${mem}% 超阈值"

docker compose ps --status running --services 2>/dev/null | grep -qx web || alert 'web未运行'

exit "$rc"

