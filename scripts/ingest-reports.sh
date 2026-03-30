#!/usr/bin/env bash
# ingest-reports.sh — Load or simulate daily field reports
# Reads from data/incoming/ if files exist, otherwise generates a sample report for today

set -euo pipefail

INCOMING_DIR="data/incoming"
OUTPUT_FILE="data/field-reports-raw.json"
DATE=$(date +%Y-%m-%d)

echo "=== Field Report Ingestion — $DATE ==="

# Check for incoming report files
REPORT_FILES=$(find "$INCOMING_DIR" -maxdepth 1 -name "*.json" 2>/dev/null | sort)

if [ -n "$REPORT_FILES" ]; then
  echo "Found incoming report files:"
  echo "$REPORT_FILES"

  # Merge all incoming JSON arrays into one
  # Requires jq
  if command -v jq &>/dev/null; then
    jq -s 'add' $REPORT_FILES > "$OUTPUT_FILE"
    COUNT=$(jq 'length' "$OUTPUT_FILE")
    echo "Merged $COUNT reports into $OUTPUT_FILE"
    # Archive processed files
    mkdir -p "$INCOMING_DIR/processed/$DATE"
    mv $REPORT_FILES "$INCOMING_DIR/processed/$DATE/" 2>/dev/null || true
  else
    # No jq — concatenate files manually (naive approach)
    echo "[" > "$OUTPUT_FILE"
    FIRST=true
    for f in $REPORT_FILES; do
      if [ "$FIRST" = true ]; then
        FIRST=false
      else
        echo "," >> "$OUTPUT_FILE"
      fi
      # Unwrap outer array brackets
      sed '1s/^\[//' "$f" | sed '$s/\]$//' >> "$OUTPUT_FILE"
    done
    echo "]" >> "$OUTPUT_FILE"
    echo "Merged reports (no jq — verify output format)"
  fi
else
  echo "No incoming reports found — using existing data/field-reports-raw.json"
  if [ ! -f "$OUTPUT_FILE" ]; then
    echo "ERROR: No field reports found in $INCOMING_DIR and $OUTPUT_FILE does not exist."
    echo "Place daily field report JSON files in $INCOMING_DIR/ and re-run."
    exit 1
  fi
  echo "Using existing file: $OUTPUT_FILE"
  COUNT=$(python3 -c "import json; data=json.load(open('$OUTPUT_FILE')); print(len(data))" 2>/dev/null || echo "unknown")
  echo "Existing reports: $COUNT"
fi

echo "=== Ingestion complete ==="
