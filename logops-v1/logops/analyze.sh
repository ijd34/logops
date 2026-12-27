#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")" || exit 1

usage() {
  cat << 'EOF'
用法: ./analyze.sh -log <访问日志> --top <N> --out <输出目录>
  -log, --log：必填，nginx combined格式日志路径
  --top：必填，TOP N页面数量（正整数）
  --out：必填，报告输出目录（生成 report.md与summary.csv）
  -h, --help：显示帮助
示例:
  ./analyze.sh -log data/logs/access.log --top 10 --out out
EOF
}

LOG=""
TOP=""
OUT=""

while [[ $# -gt 0 ]]; do
case "$1" in
-log|--log)
[[ $# -ge 2 ]] || { echo '参数 -log 缺少值' >&2; usage >&2; exit 2; }
LOG="$2"; shift 2 ;;
--top)
[[ $# -ge 2 ]] || { echo '参数 --top 缺少值' >&2; usage >&2; exit 2; }
TOP="$2"; shift 2 ;;
--out)
[[ $# -ge 2 ]] || { echo '参数 --out 缺少值' >&2; usage >&2; exit 2; }
OUT="$2"; shift 2 ;;
-h|--help) usage; exit 0 ;;
*) echo "未知参数: $1" >&2; usage >&2; exit 2 ;;
esac
done

if [[ -z "$LOG" || -z "$TOP" || -z "$OUT" ]]; then
echo '缺少必填参数' >&2
usage >&2
exit 2
fi

[[ "$TOP" =~ ^[1-9][0-9]*$ ]] || { echo "--top 必须为正整数: $TOP" >&2; exit 2; }
[[ -r "$LOG" ]] || { echo "日志不可读: $LOG" >&2; exit 1; }
[[ -s "$LOG" ]] || { echo "日志为空: $LOG" >&2; exit 1; }

mkdir -p "$OUT"
REPORT="$OUT/report.md"
CSV="$OUT/summary.csv"

total=$(wc -l < "$LOG")
ips=$(awk '{print $1}' "$LOG" | sort -u | wc -l)

{
echo '# 访问情况报告'
echo
echo "- 生成时间：$(date '+%F %T')"
echo "- 日志文件：$LOG"
echo "- 总行数：$total"
echo

echo '## 1. 总访问量'
echo
echo '| 指标 | 值 |'
echo '| --- | --- |'
echo "| 总请求数 | $total |"
echo

echo '## 2. 独立 IP 数'
echo
echo '| 指标 | 值 |'
echo '| --- | --- |'
echo "| 独立 IP | $ips |"
echo

echo "## 3. TOP ${TOP}页面"
echo
echo '| 排名 | URL | 请求数 |'
echo '| --- | --- | --- |'
awk '{print $7}' "$LOG" | sort | uniq -c | sort -rn | sed -n "1,${TOP}p" | awk '{printf "| %d | %s | %s |\n", NR, $2, $1}'
echo

echo '## 4. 状态码分布'
echo
echo '| 状态码 | 次数 |'
echo '| --- | --- |'
awk '{print $9}' "$LOG" | sort | uniq -c | sort -rn | awk '{printf "| %s | %s |\n", $2, $1}'
echo

echo '## 5. 5xx 错误分布'
echo
echo '### 5.1 按状态码分布'
echo
echo '| 状态码 | 次数 |'
echo '| --- | --- |'
awk '$9 ~ /^5[0-9][0-9]$/ {print $9}' "$LOG" | sort | uniq -c | sort -rn | awk '{printf "| %s | %s |\n", $2, $1}'
echo

echo '### 5.2 明细（前 20 条）'
echo
echo '```'
awk '$9 ~ /^5[0-9][0-9]$/ {print}' "$LOG" | sed -n '1,20p'
echo '```'
echo

echo '## 6. 按小时请求趋势'
echo
echo '| 小时 | 请求数 |'
echo '| --- | --- |'
awk '{h=substr($4,14,2); if(h ~ /^[0-9][0-9]$/) print h}' "$LOG" | sort | uniq -c | sort -k2 | while read -r count hour; do
echo "| ${hour}:00 | $count |"
done
echo

} > "$REPORT"

{
echo 'metric,key,value'
echo "total_requests,,$total"
echo "unique_ips,,$ips"

awk '{print $7}' "$LOG" | sort | uniq -c | sort -rn | sed -n "1,${TOP}p" | awk '{printf "top_url,\"%s\",%s\n", $2, $1}'

awk '{print $9}' "$LOG" | sort | uniq -c | sort -rn | awk '{printf "status_code,%s,%s\n", $2, $1}'

awk '$9 ~ /^5[0-9][0-9]$/ {print $9}' "$LOG" | sort | uniq -c | sort -rn | awk '{printf "5xx_code,%s,%s\n", $2, $1}'

awk '{h=substr($4,14,2); if(h ~ /^[0-9][0-9]$/) print h}' "$LOG" | sort | uniq -c | sort -k2 | while read -r count hour; do
echo "hourly_requests,${hour}:00,$count"
done
} > "$CSV"

echo "报告: $REPORT"
echo "汇总: $CSV"
