#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")" || exit 1

usage() {
cat << 'EOF'
用法: ./init.sh [--help]
初始化logops运行环境（幂等）：
1. 检查依赖：bash docker docker compose awk sed grep
2. 创建目录：data/logs out conf
3. 从.env.example生成.env（随机WEB_PORT 8080-8090，阈值默认值）
EOF
}

case "${1:-}" in
-h|--help) usage; exit 0 ;;
"") ;;
*) echo "未知参数: $1" >&2; usage >&2; exit 2 ;;
esac

log() { printf '[%s] %s\n' "$(date +%T)" "$*"; }

need() { command -v "$1" >/dev/null 2>&1 || { log "缺少依赖: $1"; exit 1; }; }

for c in bash docker awk sed grep; do need "$c"; done
docker compose version >/dev/null 2>&1 || { log '缺少docker compose'; exit 1; }

mkdir -p data/logs out conf

if [[ -f .env ]]; then log '.env 已存在，跳过'; else
[[ -f .env.example ]] || { log '缺少.env.example'; exit 1; }
cp .env.example .env
port=$((8080 + RANDOM % 11))
sed -i "s/^WEB_PORT=.*/WEB_PORT=${port}/" .env
log ".env 已生成，WEB_PORT=${port}"
fi

[[ -s data/logs/access.log ]] || { log '缺少样例日志'; exit 1; }

log '初始化完成'
