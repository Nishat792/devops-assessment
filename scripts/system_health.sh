#!/usr/bin/env bash
set -euo pipefail

# Configurable thresholds
CPU_THRESHOLD="${CPU_THRESHOLD:-80}"
MEM_THRESHOLD="${MEM_THRESHOLD:-80}"
DISK_THRESHOLD="${DISK_THRESHOLD:-80}"
LOG_FILE="${LOG_FILE:-health_log.txt}"
MAX_LOG_SIZE="${MAX_LOG_SIZE:-1048576}"

JSON_OUTPUT=false
WARNINGS=0

usage() {
    echo "Usage: $0 [--json] [--help]"
    echo "Environment variables:"
    echo "  CPU_THRESHOLD, MEM_THRESHOLD, DISK_THRESHOLD"
    echo "  LOG_FILE, MAX_LOG_SIZE"
}

for arg in "$@"; do
    case "$arg" in
        --json) JSON_OUTPUT=true ;;
        --help|-h) usage; exit 0 ;;
        *) echo "Unknown option: $arg"; usage; exit 2 ;;
    esac
done

# Check required commands
for cmd in awk df ps head date sleep python3; do
    command -v "$cmd" >/dev/null 2>&1 || {
        echo "ERROR: Required command not found: $cmd"
        exit 2
    }
done

# CPU usage from /proc/stat
read_cpu() {
    awk '/^cpu / {
        idle = $5 + $6
        total = 0
        for (i = 2; i <= NF; i++) total += $i
        print total, idle
    }' /proc/stat
}

read -r total1 idle1 < <(read_cpu)
sleep 1
read -r total2 idle2 < <(read_cpu)

CPU_USAGE=$(awk -v t1="$total1" -v t2="$total2" \
    -v i1="$idle1" -v i2="$idle2" \
    'BEGIN {
        if (t2 == t1) print 0
        else printf "%.2f", (1 - (i2-i1)/(t2-t1))*100
    }')

# Memory usage
MEM_USAGE=$(awk '
    /MemTotal:/ {total=$2}
    /MemAvailable:/ {available=$2}
    END {
        if (total > 0)
            printf "%.2f", (total-available)/total*100
        else print 0
    }' /proc/meminfo)

# Load average
LOAD_AVERAGE=$(awk '{print $1, $2, $3}' /proc/loadavg)

# Disk usage for all mounted filesystems
DISK_REPORT=$(df -P -x tmpfs -x devtmpfs | awk 'NR>1 {
    printf "%s: %s used (%s)\n", $6, $5, $1
}')

# Top 5 memory-consuming processes
TOP_PROCESSES=$(ps -eo pid,comm,%mem,%cpu --sort=-%mem | head -n 6)

# Check thresholds
if awk -v a="$CPU_USAGE" -v b="$CPU_THRESHOLD" 'BEGIN {exit !(a>b)}'; then
    echo "WARNING: High CPU usage: ${CPU_USAGE}%"
    WARNINGS=1
fi

if awk -v a="$MEM_USAGE" -v b="$MEM_THRESHOLD" 'BEGIN {exit !(a>b)}'; then
    echo "WARNING: High memory usage: ${MEM_USAGE}%"
    WARNINGS=1
fi

while read -r mount usage; do
    value="${usage%%%}"
    if [[ "$value" =~ ^[0-9]+$ ]] && (( value > DISK_THRESHOLD )); then
        echo "WARNING: High disk usage on $mount: $usage"
        WARNINGS=1
    fi
done < <(df -P -x tmpfs -x devtmpfs | awk 'NR>1 {print $6, $5}')

TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

# Build report
REPORT=$(cat <<EOF
Timestamp: $TIMESTAMP
CPU Usage: ${CPU_USAGE}%
Memory Usage: ${MEM_USAGE}%
Load Average: $LOAD_AVERAGE

Disk Usage:
$DISK_REPORT
Top 5 Memory-consuming Processes:
$TOP_PROCESSES
Warnings: $WARNINGS
EOF
)

# Rotate log when it reaches the configured size
if [[ -f "$LOG_FILE" ]]; then
    LOG_SIZE=$(wc -c < "$LOG_FILE")
    if (( LOG_SIZE >= MAX_LOG_SIZE )); then
        mv -f "$LOG_FILE" "${LOG_FILE}.1"
    fi
fi

# Save report in log
printf '%s\n\n' "$REPORT" >> "$LOG_FILE"

# Output report
if [[ "$JSON_OUTPUT" == true ]]; then
    export TIMESTAMP CPU_USAGE MEM_USAGE LOAD_AVERAGE
    export DISK_REPORT TOP_PROCESSES WARNINGS

    python3 - <<'PY'
import json
import os

data = {
    "timestamp": os.environ["TIMESTAMP"],
    "cpu_usage_percent": float(os.environ["CPU_USAGE"]),
    "memory_usage_percent": float(os.environ["MEM_USAGE"]),
    "load_average": os.environ["LOAD_AVERAGE"].split(),
    "disk_usage": os.environ["DISK_REPORT"].splitlines(),
    "top_processes": os.environ["TOP_PROCESSES"].splitlines(),
    "warnings": int(os.environ["WARNINGS"])
}
print(json.dumps(data, indent=2))
PY
else
    echo "$REPORT"
fi

# Exit codes: 0 = healthy, 1 = warning, 2 = error
if (( WARNINGS > 0 )); then
    exit 1
fi

exit 0
