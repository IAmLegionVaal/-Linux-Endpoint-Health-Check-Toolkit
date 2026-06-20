#!/usr/bin/env bash
set -u

OUTPUT_DIR=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --output)
      OUTPUT_DIR="${2:-}"
      shift 2
      ;;
    -h|--help)
      echo "Usage: $0 [--output DIRECTORY]"
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      exit 2
      ;;
  esac
done

TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
OUTPUT_DIR="${OUTPUT_DIR:-./linux-health-$TIMESTAMP}"
mkdir -p "$OUTPUT_DIR"
TEXT_REPORT="$OUTPUT_DIR/health-report.txt"
JSON_REPORT="$OUTPUT_DIR/health-report.json"
ERROR_LOG="$OUTPUT_DIR/command-errors.log"
: > "$TEXT_REPORT"
: > "$ERROR_LOG"

run_section() {
  local title="$1"
  shift
  {
    printf '\n===== %s =====\n' "$title"
    "$@"
  } >> "$TEXT_REPORT" 2>> "$ERROR_LOG" || true
}

safe_cmd() {
  command -v "$1" >/dev/null 2>&1
}

if [[ $EUID -ne 0 ]]; then
  echo "WARNING: Running without root privileges. Some evidence may be incomplete." | tee -a "$TEXT_REPORT"
fi

run_section "Collection metadata" bash -c 'echo "Collected: $(date -Is)"; echo "User: $(id -un)"; echo "Host: $(hostname -f 2>/dev/null || hostname)"'
run_section "Operating system" bash -c 'cat /etc/os-release 2>/dev/null || true; uname -a; uptime -p 2>/dev/null || uptime'
run_section "CPU and load" bash -c 'nproc 2>/dev/null || true; cat /proc/loadavg 2>/dev/null || true; ps -eo pid,user,comm,%cpu,%mem --sort=-%cpu | head -n 16'
run_section "Memory and swap" bash -c 'free -h 2>/dev/null || cat /proc/meminfo | head -n 20'
run_section "Filesystem usage" df -hT
run_section "Inode usage" df -i
run_section "Block devices" bash -c 'lsblk -o NAME,TYPE,FSTYPE,SIZE,FSAVAIL,FSUSE%,MOUNTPOINTS 2>/dev/null || lsblk'

if safe_cmd systemctl; then
  run_section "Failed systemd services" systemctl --failed --no-pager
fi

if safe_cmd journalctl; then
  run_section "Recent critical journal events" journalctl -p 0..3 --since "24 hours ago" --no-pager -n 200
fi

if safe_cmd ss; then
  run_section "Listening sockets" ss -tulpn
elif safe_cmd netstat; then
  run_section "Listening sockets" netstat -tulpn
fi

if safe_cmd apt-get; then
  run_section "Pending package updates" bash -c 'apt list --upgradable 2>/dev/null | sed 1d | head -n 200'
elif safe_cmd dnf; then
  run_section "Pending package updates" bash -c 'dnf -q check-update 2>/dev/null | head -n 200; exit 0'
elif safe_cmd yum; then
  run_section "Pending package updates" bash -c 'yum -q check-update 2>/dev/null | head -n 200; exit 0'
fi

ROOT_USAGE="$(df -P / | awk 'NR==2 {gsub("%", "", $5); print $5}')"
MEM_USED="$(free 2>/dev/null | awk '/Mem:/ {printf "%.0f", ($3/$2)*100}' || echo 0)"
FAILED_SERVICES=0
if safe_cmd systemctl; then
  FAILED_SERVICES="$(systemctl --failed --no-legend 2>/dev/null | sed '/^[[:space:]]*$/d' | wc -l | tr -d ' ')"
fi

STATUS="Healthy"
[[ "${ROOT_USAGE:-0}" -ge 90 ]] && STATUS="Attention required"
[[ "${FAILED_SERVICES:-0}" -gt 0 ]] && STATUS="Attention required"

escape_json() {
  printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g; s/[[:cntrl:]]/ /g'
}

cat > "$JSON_REPORT" <<EOF
{
  "collected_at": "$(date -Is)",
  "hostname": "$(escape_json "$(hostname -f 2>/dev/null || hostname)")",
  "kernel": "$(escape_json "$(uname -r)")",
  "root_filesystem_used_percent": ${ROOT_USAGE:-0},
  "memory_used_percent": ${MEM_USED:-0},
  "failed_systemd_services": ${FAILED_SERVICES:-0},
  "overall_status": "$(escape_json "$STATUS")"
}
EOF

{
  printf '\n===== Summary =====\n'
  printf 'Root filesystem used: %s%%\n' "${ROOT_USAGE:-unknown}"
  printf 'Memory used: %s%%\n' "${MEM_USED:-unknown}"
  printf 'Failed services: %s\n' "${FAILED_SERVICES:-unknown}"
  printf 'Overall status: %s\n' "$STATUS"
  printf 'Reports: %s\n' "$OUTPUT_DIR"
} >> "$TEXT_REPORT"

printf 'Linux health collection completed. Output: %s\n' "$OUTPUT_DIR"
