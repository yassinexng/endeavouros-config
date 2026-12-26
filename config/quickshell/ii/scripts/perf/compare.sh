#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 2 ]; then
    echo "Usage: $0 <file1.json> <file2.json>" >&2
    exit 1
fi

FILE1=$1
FILE2=$2

python3 -c "
import json
import sys

with open('$FILE1') as f1, open('$FILE2') as f2:
    d1 = json.load(f1)
    d2 = json.load(f2)

m1 = d1.get('median_cpu_percent', 0.0)
m2 = d2.get('median_cpu_percent', 0.0)
a1 = d1.get('average_cpu_percent', 0.0)
a2 = d2.get('average_cpu_percent', 0.0)

delta_median = m2 - m1
delta_avg = a2 - a1

print('=== Performance Comparison ===')
print(f'File 1: $FILE1 (Median: {m1:.4f}%, Avg: {a1:.4f}%)')
print(f'File 2: $FILE2 (Median: {m2:.4f}%, Avg: {a2:.4f}%)')
print('------------------------------')
print(f'Delta Median: {delta_median:+.4f}% of one core')
print(f'Delta Avg:    {delta_avg:+.4f}% of one core')
if abs(delta_median) <= 0.3:
    print('Status: PASS (within 0.3% threshold)')
elif delta_median > 0.3:
    print('Status: REGRESSION (median CPU increased by > 0.3%)')
else:
    print('Status: IMPROVEMENT (median CPU decreased)')
"
