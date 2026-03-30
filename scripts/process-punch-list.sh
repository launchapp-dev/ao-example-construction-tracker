#!/usr/bin/env bash
# process-punch-list.sh — Merge new punch list items into the master list
# Reads new items from data/incoming/punch-list/*.json
# Prints a status message so the punch-list-manager agent knows what to process

set -euo pipefail

INCOMING_DIR="data/incoming/punch-list"
PUNCH_LIST_FILE="data/punch-list.json"
DATE=$(date +%Y-%m-%d)

echo "=== Punch List Ingestion — $DATE ==="

# Count existing open items
if [ -f "$PUNCH_LIST_FILE" ] && command -v jq &>/dev/null; then
  EXISTING_COUNT=$(jq '.summary.total_open' "$PUNCH_LIST_FILE" 2>/dev/null || echo 0)
  OVERDUE_COUNT=$(jq '.summary.overdue_count' "$PUNCH_LIST_FILE" 2>/dev/null || echo 0)
  echo "Existing punch list: $EXISTING_COUNT open items ($OVERDUE_COUNT overdue)"
else
  echo "No existing punch list or jq not available — will create fresh"
  EXISTING_COUNT=0
  OVERDUE_COUNT=0
fi

# Check for new items
NEW_FILES=$(find "$INCOMING_DIR" -maxdepth 1 -name "*.json" 2>/dev/null | sort)

if [ -n "$NEW_FILES" ]; then
  NEW_COUNT=0
  for f in $NEW_FILES; do
    if command -v jq &>/dev/null; then
      COUNT=$(jq 'length' "$f" 2>/dev/null || echo 1)
    else
      COUNT=1
    fi
    NEW_COUNT=$((NEW_COUNT + COUNT))
    echo "  New items from $f: $COUNT"
  done
  echo "Total new punch list items to process: $NEW_COUNT"
  echo ""
  echo "NEXT: punch-list-manager agent will:"
  echo "  1. Read $PUNCH_LIST_FILE (existing items)"
  echo "  2. Read all files in $INCOMING_DIR/ (new items)"
  echo "  3. Classify, assign, and merge into updated punch-list.json"
else
  echo "No new punch list items in $INCOMING_DIR/"
  echo "punch-list-manager will review existing items for overdue flags and status updates"
fi

echo ""
echo "=== Punch List Pre-processing complete ==="
