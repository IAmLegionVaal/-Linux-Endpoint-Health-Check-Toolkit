#!/usr/bin/env bash
set -u

DO_REPAIR=false
SERVICE=""
VACUUM_DAYS=""
DRY_RUN=false
ASSUME_YES=false
OUTPUT_DIR=""
FAILURES=0
ACTIONS=0

usage() {
  cat <<'EOF'
Usage: linux_endpoint_repair.sh [options]

  --repair                 Reload systemd and clear failed-unit state.
  --service UNIT           Restart and verify one selected systemd unit.
  --vacuum-journal DAYS    Remove archived journal data older than DAYS.
  --dry-run                Show commands without changing the system.
  --yes                    Skip confirmation prompts.
  --output DIR             Save logs and verification output in DIR.
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --repair) DO_REPAIR=true; shift ;;
    --service) SERVICE="${2:-}"; DO_REPAIR=true; shift 2 ;;
    --vacuum-journal) VACUUM_DAYS="${2:-}"; DO_REPAIR=true; shift 2 ;;
    --dry-run) DRY_RUN=true; shift ;;
    --yes) ASSUME_YES=true; shift ;;
    --output) OUTPUT_DIR="${2:-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage; exit 2 ;;
  esac
done

$DO_REPAIR || { echo "Choose at least one repair action." >&2; exit 2; }
command -v systemctl >/dev/null 2>&1 || { echo "systemd is required." >&2; exit 3; }
if [ -n "$VACUUM_DAYS" ]; then case "$VACUUM_DAYS" in ''|*[!0-9]*) echo "Journal days must be numeric." >&2; exit 2 ;; esac; fi
if [ -n "$SERVICE" ]; then systemctl cat "$SERVICE" >/dev/null 2>&1 || { echo "Unit not found: $SERVICE" >&2; exit 2; }; fi

STAMP=$(date +%Y%m%d_%H%M%S)
OUTPUT_DIR="${OUTPUT_DIR:-./linux-endpoint-repair-$STAMP}"
mkdir -p "$OUTPUT_DIR"
LOG="$OUTPUT_DIR/repair.log"
VERIFY="$OUTPUT_DIR/verification.txt"
: > "$LOG"

log() { printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" | tee -a "$LOG"; }
confirm() { $ASSUME_YES && return 0; read -r -p "$1 [y/N]: " answer; case "$answer" in y|Y|yes|YES) return 0 ;; *) return 1 ;; esac; }
run_action() {
  local description="$1"; shift
  ACTIONS=$((ACTIONS + 1)); log "$description"
  if $DRY_RUN; then printf 'DRY-RUN:' >> "$LOG"; printf ' %q' "$@" >> "$LOG"; printf '\n' >> "$LOG"; return 0; fi
  if "$@" >> "$LOG" 2>&1; then log "SUCCESS: $description"; return 0; fi
  FAILURES=$((FAILURES + 1)); log "WARNING: $description failed"; return 1
}
run_root() { local description="$1"; shift; if [ "$(id -u)" -eq 0 ]; then run_action "$description" "$@"; else run_action "$description" sudo "$@"; fi; }
verify() {
  {
    echo "Collected: $(date -Is)"
    uname -a
    uptime
    echo
    df -hT
    echo
    free -h 2>/dev/null || true
    echo
    systemctl --failed --no-pager 2>/dev/null || true
    if [ -n "$SERVICE" ]; then echo; systemctl status "$SERVICE" --no-pager -l 2>&1 || true; fi
    echo
    journalctl --disk-usage 2>/dev/null || true
  } > "$VERIFY"
}

verify
confirm "Apply the selected Linux endpoint repairs?" || { log "Repair cancelled."; exit 10; }
run_root "Reloading systemd unit files" systemctl daemon-reload || true
run_root "Clearing failed unit state" systemctl reset-failed || true
if [ -n "$SERVICE" ]; then run_root "Restarting $SERVICE" systemctl restart "$SERVICE" || true; fi
if [ -n "$VACUUM_DAYS" ]; then run_root "Vacuuming journal entries older than $VACUUM_DAYS days" journalctl --vacuum-time="${VACUUM_DAYS}d" || true; fi

$DRY_RUN || sleep 2
verify
if [ -n "$SERVICE" ]; then systemctl is-active --quiet "$SERVICE" || { FAILURES=$((FAILURES + 1)); log "WARNING: $SERVICE is not active after repair."; }; fi
if [ "$FAILURES" -gt 0 ]; then exit 20; fi
log "Repair completed successfully. Actions performed: $ACTIONS"
exit 0
