#!/usr/bin/env bash
# calculate-critical-path.sh — Critical path analysis helper
# Reads config/master-schedule.yaml and prints a dependency summary
# The schedule-analyst agent handles the full CPM analysis via sequential-thinking MCP;
# this script provides a quick sanity check and data validation

set -euo pipefail

SCHEDULE_FILE="config/master-schedule.yaml"
DATE=$(date +%Y-%m-%d)

echo "=== Critical Path Pre-Analysis — $DATE ==="

if [ ! -f "$SCHEDULE_FILE" ]; then
  echo "ERROR: $SCHEDULE_FILE not found"
  exit 1
fi

# Count tasks and extract basic stats using python3 (available on most systems)
python3 << 'EOF'
import yaml, sys
from datetime import datetime, date

with open("config/master-schedule.yaml") as f:
    data = yaml.safe_load(f)

tasks = data.get("tasks", [])
today = date.today()

print(f"Total tasks: {len(tasks)}")

complete = [t for t in tasks if t["progress_pct"] == 100]
in_progress = [t for t in tasks if 0 < t["progress_pct"] < 100]
not_started = [t for t in tasks if t["progress_pct"] == 0]
critical = [t for t in tasks if t.get("is_critical")]
near_critical = [t for t in tasks if not t.get("is_critical") and t.get("float_days", 99) <= 3]

print(f"Complete: {len(complete)}")
print(f"In-progress: {len(in_progress)}")
print(f"Not started: {len(not_started)}")
print(f"Critical tasks: {len(critical)}")
print(f"Near-critical tasks (float <= 3 days): {len(near_critical)}")
print()

print("Critical path tasks:")
for t in critical:
    status = "COMPLETE" if t["progress_pct"] == 100 else f"{t['progress_pct']}%"
    planned_end = t.get("planned_end", "N/A")
    actual_end = t.get("actual_end", "in-progress")
    print(f"  {t['id']}: {t['name']} [{status}] planned_end={planned_end} actual_end={actual_end}")

if in_progress:
    print()
    print("Active tasks (in-progress):")
    for t in in_progress:
        float_str = f"float={t.get('float_days','?')}d"
        critical_str = "CRITICAL" if t.get("is_critical") else float_str
        print(f"  {t['id']}: {t['name']} {t['progress_pct']}% [{critical_str}]")

if near_critical:
    print()
    print("Near-critical tasks (float <= 3 days):")
    for t in near_critical:
        print(f"  {t['id']}: {t['name']} {t['progress_pct']}% float={t.get('float_days','?')}d")

EOF

echo ""
echo "=== Pre-analysis complete — schedule-analyst agent will run full CPM ==="
