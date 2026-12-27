#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")" || exit 1

usage() {
  cat << 'EOF'
用法: ./deploy.sh [--help]
一键部署：build -> up -d -> 轮询 healthy(120s) -> analyze -> 打印地址
失败时退出码 1；可先 docker compose down 后重试。
EOF
}

case "${1:-}" in
  -h|--help) usage; exit 0 ;;
  "") ;;
  *) echo "未知参数: $1" >&2; usage >&2; exit 2 ;;
esac

log() { printf '[%s] %s\n' "$(date +%T)" "$*"; }

die() { log "错误: $*"; exit 1; }

[[ -f .env ]] || die '.env 不存在，请先执行 ./init.sh'

WEB_PORT=""
while IFS='=' read -r key val; do
  case "$key" in
    WEB_PORT) WEB_PORT="${val:-8080}" ;;
  esac
done < .env
WEB_PORT="${WEB_PORT:-8080}"

command -v docker >/dev/null 2>&1 || die '缺少 docker'
docker compose version >/dev/null 2>&1 || die '缺少 docker compose'

log '构建镜像...'
docker compose build || die '镜像构建失败'

log '启动服务...'
docker compose up -d || die '服务启动失败'

log '等待 web 健康（超时 120s）...'
cid=$(docker compose ps -q web || true)
[[ -n "$cid" ]] || die '未找到 web 容器'

deadline=$((SECONDS + 120))
healthy=0
while (( SECONDS < deadline )); do
  status=$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' "$cid" 2>/dev/null || echo unknown)
  if [[ "$status" == "healthy" ]]; then
    healthy=1
    break
  fi
  if [[ "$status" == "unhealthy" ]]; then
    log 'web 健康状态 unhealthy'
    break
  fi
  sleep 2
done

if (( healthy == 0 )); then
  log 'web 未在 120s 内 healthy，输出最近日志：'
  docker compose logs --tail=100 web || true
  die '部署失败：健康检查超时（可执行 docker compose down 后重试）'
fi
log 'web 已 healthy'

log '生成报告...'
./analyze.sh -log data/logs/access.log --top 10 --out out || die '分析脚本执行失败'

log '部署完成'
log "站点地址: http://127.0.0.1:${WEB_PORT}/"
log "报告地址: http://127.0.0.1:${WEB_PORT}/report/"
