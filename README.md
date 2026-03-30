# Construction Tracker

Daily construction project monitoring pipeline — processes field crew reports, updates the master schedule, runs critical path analysis, assesses delay severity, plans resource reallocations, manages the punch list, and generates professional stakeholder reports.

## Workflow Diagram

```
                     [DAILY 5 PM WEEKDAYS]
                            │
              ┌─────────────▼──────────────┐
              │    ingest-field-reports     │  (command) Read raw field reports from
              │                             │  data/incoming/ or use existing
              └─────────────┬──────────────┘
                            │
              ┌─────────────▼──────────────┐
              │       process-reports       │  (field-intake / haiku) Normalize,
              │                             │  validate, structure progress data
              └─────────────┬──────────────┘
                            │
              ┌─────────────▼──────────────┐
              │       update-schedule       │  (schedule-analyst / sonnet) Update
              │                             │  schedule, run CPM analysis, detect
              └─────────────┬──────────────┘  float consumption, SPI calculation
                            │
              ┌─────────────▼──────────────┐
              │        assess-delays        │  (delay-assessor / opus) Evaluate
              │                             │  delay severity using sequential-thinking
              └──────┬─────┬────┬──────────┘
                     │     │    │    └── rework ──→ [back to update-schedule, max 2x]
                on-track   │  major/critical
                     │  minor   │
                     │     └────┘
                     │         │
                     │  ┌──────▼──────────────┐
                     │  │    plan-resources    │  (resource-planner / sonnet)
                     │  │                      │  Crew reallocation, subcontractor
                     │  └──────┬───────────────┘  acceleration, change orders
                     │         │
                     └────┬────┘
                          │
              ┌───────────▼────────────────┐
              │     process-punch-list      │  (command) Merge new items from
              │                             │  data/incoming/punch-list/
              └───────────┬────────────────┘
                          │
              ┌───────────▼────────────────┐
              │     update-punch-list       │  (punch-list-manager / haiku)
              │                             │  Assign, prioritize, flag overdue
              └───────────┬────────────────┘
                          │
              ┌───────────▼────────────────┐
              │       generate-report       │  (stakeholder-reporter / sonnet)
              │                             │  RAG status, Gantt, full analysis
              └────────────────────────────┘
                          │
                 reports/progress-report-YYYY-MM-DD.md
```

## Quick Start

```bash
cd examples/construction-tracker
ao daemon start

# Run a daily monitoring cycle immediately
ao workflow run daily-monitoring

# Watch it run
ao daemon stream --pretty

# Or trigger the punch-list review workflow (for inspection days)
ao workflow run punch-list-review

# Trigger a full schedule replan (after a major change event)
ao workflow run schedule-replan
```

## Agents

| Agent | Model | Role |
|---|---|---|
| **field-intake** | claude-haiku-4-5 | Processes raw daily field reports, extracts structured progress data, validates completeness |
| **schedule-analyst** | claude-sonnet-4-6 | Updates master schedule, runs CPM analysis, calculates float and SPI, detects slippage |
| **delay-assessor** | claude-opus-4-6 | Evaluates delay severity (4 verdicts), assesses weather impact, recommends recovery plan |
| **resource-planner** | claude-sonnet-4-6 | Evaluates resource conflicts, recommends crew reallocation, coordinates subcontractors |
| **punch-list-manager** | claude-haiku-4-5 | Tracks punch list items, prioritizes by severity, assigns to responsible subcontractors |
| **stakeholder-reporter** | claude-sonnet-4-6 | Generates RAG-status progress reports with ASCII Gantt chart for owners and GC |

## AO Features Demonstrated

| Feature | Where Used |
|---|---|
| **Decision contracts** | `assess-delays` phase — 5-verdict framework (on-track/minor-delay/major-delay/critical/rework) |
| **Rework loops** | `assess-delays` → `update-schedule` (max 2 attempts when analysis is incomplete) |
| **Conditional routing** | Delay verdict determines whether resource planning runs (skipped if on-track) |
| **Manual approval gates** | `approve-change-order` phase in `daily-monitoring-change-order` workflow |
| **Scheduled workflows** | Daily 5 PM weekday trigger + Monday 9 AM weekly stakeholder report |
| **Command phases** | `ingest-field-reports` and `process-punch-list` run shell scripts |
| **Multi-model pipeline** | Haiku for high-volume structured tasks, Sonnet for analysis, Opus for critical decisions |
| **Output contracts** | All agent phases write structured JSON to `data/` for downstream agents |

## Workflows

| Workflow | Description |
|---|---|
| `daily-monitoring` | Full daily pipeline (default) |
| `daily-monitoring-change-order` | Daily pipeline with manual gate for change order approval |
| `punch-list-review` | Lightweight punch list cycle for inspection days |
| `schedule-replan` | Schedule-focused replan for major change events |

## Schedules

| Schedule | Cron | Description |
|---|---|---|
| `daily-progress` | `0 17 * * 1-5` | Weekdays at 5 PM — end-of-day field report processing |
| `weekly-stakeholder` | `0 9 * * 1` | Mondays at 9 AM — weekly stakeholder report |

## Requirements

No external API keys required. This example uses only:
- `@modelcontextprotocol/server-filesystem` — file read/write
- `@modelcontextprotocol/server-sequential-thinking` — structured reasoning for CPM analysis

Optional:
- `jq` — for cleaner JSON merging in shell scripts (falls back to Python if not present)
- `python3` with `pyyaml` — for the `calculate-critical-path.sh` helper script

## Project Context

This pipeline tracks **Riverside Commons**, a 24-unit residential development:
- **Contract Value**: $4.2M
- **Planned Completion**: August 15, 2026
- **Current Phase**: 2nd floor framing (TASK-009, 15% complete as of 2026-03-30)
- **Open Issues**: Lumber delivery delays; plumbing routing RFI pending

## Directory Structure

```
construction-tracker/
├── .ao/workflows/
│   ├── agents.yaml         # 6 agent profiles
│   ├── phases.yaml         # 8 phase definitions
│   ├── workflows.yaml      # 4 workflow pipelines
│   ├── schedules.yaml      # 2 cron schedules
│   └── mcp-servers.yaml    # filesystem + sequential-thinking
├── config/
│   ├── master-schedule.yaml    # 19-task project schedule with dependencies
│   ├── resources.yaml          # Crew roster, equipment, labor rates
│   ├── subcontractors.yaml     # 7 subcontractors with availability
│   └── weather-forecast.yaml  # 14-day forecast with impact thresholds
├── data/
│   ├── field-reports-raw.json      # Today's raw field reports
│   ├── punch-list.json             # All punch list items
│   └── incoming/
│       └── punch-list/             # Drop zone for new punch list items
├── reports/                        # Generated stakeholder reports
├── scripts/
│   ├── ingest-reports.sh           # Field report ingestion
│   ├── process-punch-list.sh       # Punch list merge prep
│   └── calculate-critical-path.sh # CPM sanity check helper
├── CLAUDE.md
└── README.md
```
