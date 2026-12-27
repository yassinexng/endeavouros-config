#!/usr/bin/env bash
set -euo pipefail

# Find shell PID from hyprctl layers or fallback to pgrep
PID=$(hyprctl layers 2>/dev/null | grep -m1 "namespace: quickshell" | grep -o 'pid: [0-9]*' | awk '{print $2}' || true)
if [ -z "$PID" ] || [ ! -d "/proc/$PID" ]; then
    PID=$(pgrep -x quickshell.bin || pgrep -x quickshell || true)
fi

if [ -z "$PID" ] || [ ! -d "/proc/$PID" ]; then
    echo "Error: Quickshell process not found" >&2
    exit 1
fi

DURATION=${1:-60}
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
OUTPUT_FILE="$HOME/.cache/quickshell/perf/cpu_idle_${TIMESTAMP}.json"

mkdir -p "$(dirname "$OUTPUT_FILE")"

echo "Sampling Quickshell PID $PID for $DURATION seconds..."

python3 -c "
import os, sys, time, json

pid = $PID
duration = $DURATION
output_file = '$OUTPUT_FILE'
timestamp = '$TIMESTAMP'
clk_tck = os.sysconf('SC_CLK_TCK')

def read_ticks():
    try:
        with open(f'/proc/{pid}/stat') as f:
            fields = f.read().split()
            return int(fields[13]) + int(fields[14])
    except Exception as e:
        print(f'Error reading /proc/{pid}/stat: {e}', file=sys.stderr)
        sys.exit(1)

prev_ticks = read_ticks()
prev_time = time.time()
samples = []

for i in range(duration):
    time.sleep(1.0)
    curr_ticks = read_ticks()
    curr_time = time.time()
    delta_ticks = curr_ticks - prev_ticks
    delta_time = curr_time - prev_time
    cpu_pct = (delta_ticks / clk_tck) / delta_time * 100.0 if delta_time > 0 else 0.0
    samples.append(cpu_pct)
    prev_ticks = curr_ticks
    prev_time = curr_time

samples_sorted = sorted(samples)
n = len(samples_sorted)
median = samples_sorted[n//2] if n % 2 != 0 else (samples_sorted[n//2 - 1] + samples_sorted[n//2]) / 2.0
avg = sum(samples) / n if n > 0 else 0.0

result = {
    'timestamp': timestamp,
    'pid': pid,
    'duration_seconds': duration,
    'median_cpu_percent': round(median, 4),
    'average_cpu_percent': round(avg, 4),
    'min_cpu_percent': round(min(samples), 4),
    'max_cpu_percent': round(max(samples), 4),
    'samples': [round(s, 4) for s in samples]
}

with open(output_file, 'w') as f:
    json.dump(result, f, indent=2)

print(json.dumps(result, indent=2))
"

echo "Results saved to: $OUTPUT_FILE"
