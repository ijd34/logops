#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")" || exit 1

usage() {
  cat << 'EOF'
用法: ./rotate.sh [--help]
清理 out/ 下超过 KEEP_DAYS（默认 7）天的历史文件。
容器日志由 compose logging 的 max-size/max-file 限制，不在此处理。
环境变量 KEEP_DAYS 可覆盖默认值。
EOF
}

case "${1:-}" in
  -h|--help) usage; exit 0 ;;
  "") ;;
  *) echo "未知参数: $1" >&2; usage >&2; exit 2 ;;
esac

log() { printf '[%s] %s\n' "$(date '+%F %T')" "$*"; }

KEEP_DAYS="${KEEP_DAYS:-7}"
[[ "$KEEP_DAYS" =~ ^[1-9][0-9]*$ ]] || { echo "KEEP_DAYS 非法: $KEEP_DAYS" >&2; exit 2; }

[[ -d out ]] || { log 'out/ 不存在，跳过'; exit 0; }

before=$(find out -type f | wc -l)
find out -type f -mtime +"$KEEP_DAYS" -print -delete
after=$(find out -type f | wc -l)
log "轮转完成: 删除 $((before - after)) 个超过 ${KEEP_DAYS} 天的文件，剩余 ${after} 个"
