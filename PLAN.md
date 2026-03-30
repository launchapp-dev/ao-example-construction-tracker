# Construction Tracker — Build Plan

## Overview

Construction project tracking pipeline — ingest daily progress reports from field crews,
update the master schedule, run critical path analysis to detect schedule slippage, assess
weather delay impacts, manage resource reallocation when tasks slip, coordinate subcontractor
schedules, track punch list items, and generate stakeholder progress reports.

Demonstrates AO managing physical-world project timelines with complex task dependencies,
scheduled daily monitoring, decision contracts for delay severity, manual approval gates
for change orders, and command phases for schedule calculations.

## Agents

| Agent | Model | Role |
|---|---|---|
| **field-intake** | claude-haiku-4-5 | Fast processing of daily field reports — extracts progress %, issues, weather conditions, crew counts |
| **schedule-analyst** | claude-sonnet-4-6 | Updates master schedule, runs critical path analysis, identifies float consumption and slippage |
| **resource-planner** | claude-sonnet-4-6 | Evaluates resource conflicts, recommends crew reallocation, coordinates subcontractor adjustments |
| **delay-assessor** | claude-opus-4-6 | Senior review — assesses delay severity, weather impact, recommends recovery plan or change order |
| **punch-list-manager** | claude-haiku-4-5 | Tracks punch list items from inspections, prioritizes by severity, assigns responsible parties |
| **stakeholder-reporter** | claude-sonnet-4-6 | Generates progress reports for owners, GC, and subcontractors with schedule/budget impact analysis |

## Phase Pipeline

```
ingest-field-reports (command)
    ↓
process-reports (agent: field-intake)
    ↓
update-schedule (agent: schedule-analyst)
    ↓
assess-delays (agent: delay-assessor)
    ├─ on-track     → generate-report
    ├─ minor-delay  → plan-resources → generate-report
    ├─ major-delay  → plan-resources → generate-report
    └─ critical     → plan-resources → generate-report (flagged ESCALATION)
    [rework → update-schedule if analysis incomplete]
    ↓
plan-resources (agent: resource-planner)
    ↓
process-punch-list (command)
    ↓
update-punch-list (agent: punch-list-manager)
    ↓
generate-report (agent: stakeholder-reporter)
```

## Phase Details

### 1. `ingest-field-reports` (command)
- Script: `scripts/ingest-reports.sh`
- Reads daily field report files from `data/incoming/` or generates simulated reports
- Outputs: `data/field-reports-raw.json` — array of daily reports with progress, issues, weather, crew

### 2. `process-reports` (agent: field-intake)
- Reads `data/field-reports-raw.json`
- Extracts structured data: task ID, percent complete, hours worked, weather conditions, issues
- Validates report completeness — flags missing data
- Outputs: `data/field-reports-processed.json` — clean structured progress data

### 3. `update-schedule` (agent: schedule-analyst)
- Reads `data/field-reports-processed.json` and `config/master-schedule.yaml`
- Updates task completion percentages in the schedule
- Runs critical path analysis using sequential-thinking:
  - Identifies current critical path
  - Calculates total float for non-critical activities
  - Detects float consumption (tasks using up slack)
  - Flags tasks that have become critical due to slippage
- Computes schedule variance (planned vs actual dates)
- Outputs: `data/schedule-analysis.json` — updated schedule with critical path, float, variance

### 4. `assess-delays` (agent: delay-assessor)
- Reads `data/schedule-analysis.json`, `data/field-reports-processed.json`, `config/weather-forecast.yaml`
- Evaluates overall project delay status using sequential-thinking
- Assesses weather delay impacts (rain days, extreme heat, wind restrictions)
- Decision contract:
  - `on-track` — schedule variance < 2 days, no critical path impact
  - `minor-delay` — schedule variance 2–5 days, recoverable with overtime/crew additions
  - `major-delay` — schedule variance 5–15 days, requires resource reallocation or scope change
  - `critical` — schedule variance > 15 days or critical milestone at risk, escalate to owner
  - `rework` — analysis incomplete, need schedule-analyst to rerun with more detail
- Outputs: `data/delay-assessment.json` — verdict, delay days, impacted tasks, recovery options

### 5. `plan-resources` (agent: resource-planner)
- Reads `data/delay-assessment.json`, `config/master-schedule.yaml`, `config/resources.yaml`
- For minor delays: recommends overtime or weekend work
- For major delays: recommends crew additions, subcontractor acceleration, task resequencing
- For critical delays: drafts change order scope and cost impact estimate
- Checks subcontractor availability and coordinates schedule adjustments
- Outputs: `data/resource-plan.json` — reallocation recommendations, cost impact, subcontractor updates

### 6. `process-punch-list` (command)
- Script: `scripts/process-punch-list.sh`
- Reads punch list items from `data/incoming/punch-list/` or generates simulated items
- Merges with existing `data/punch-list.json`
- Outputs: updated `data/punch-list.json` — all open items with status

### 7. `update-punch-list` (agent: punch-list-manager)
- Reads `data/punch-list.json` and `config/subcontractors.yaml`
- Prioritizes items: safety (immediate), code-violation (48 hrs), cosmetic (before CO)
- Assigns responsible subcontractor based on trade/scope
- Tracks resolution status, flags overdue items
- Outputs: updated `data/punch-list.json` with assignments and priorities

### 8. `generate-report` (agent: stakeholder-reporter)
- Reads all analysis outputs: schedule, delay assessment, resource plan, punch list
- Generates comprehensive stakeholder progress report:
  - Executive summary with RAG status (Red/Amber/Green)
  - Schedule status: % complete, days ahead/behind, critical path visualization
  - Delay analysis with weather impact
  - Resource changes and cost impact
  - Punch list summary by trade
  - Photos/issues log
  - 2-week look-ahead
- Outputs: `reports/progress-report-{date}.md`

## Workflows

### `daily-monitoring` (default)
Full pipeline: ingest → process → schedule → assess → resources → punch list → report.
Decision routing: delay assessor verdict determines whether resource planning runs (skipped if on-track).
Rework loop: delay assessor can send back to schedule analyst (max 2 attempts).

### `punch-list-review`
Lightweight punch list cycle: process-punch-list → update-punch-list → generate-report.
Used for inspection days when punch list is the primary focus.

### `schedule-replan`
Schedule-focused replan: update-schedule → assess-delays → plan-resources → generate-report.
Used when a major change event occurs (e.g., design change, subcontractor default).

## Schedules

| Schedule | Cron | Workflow | Description |
|---|---|---|---|
| `daily-progress` | `0 17 * * 1-5` | daily-monitoring | Daily 5 PM — process field reports from the day, update schedule |
| `weekly-stakeholder` | `0 9 * * 1` | daily-monitoring | Monday 9 AM — weekly stakeholder report with full analysis |

## MCP Servers

- **filesystem** — read/write reports, schedules, config, punch lists
- **sequential-thinking** — schedule analyst and delay assessor use structured reasoning for critical path analysis

## Directory Structure

```
construction-tracker/
├── .ao/workflows/
│   ├── agents.yaml
│   ├── phases.yaml
│   ├── workflows.yaml
│   ├── schedules.yaml
│   └── mcp-servers.yaml
├── config/
│   ├── master-schedule.yaml     # Project schedule: tasks, dependencies, planned dates
│   ├── resources.yaml           # Crew roster, equipment inventory, labor rates
│   ├── subcontractors.yaml      # Subcontractor list: trade, contact, availability
│   └── weather-forecast.yaml    # 14-day weather forecast for the job site
├── data/
│   ├── incoming/                # Raw field report drop zone (simulated)
│   │   └── punch-list/          # Punch list items from inspections
│   └── .gitkeep
├── reports/                     # Progress reports (generated)
│   └── .gitkeep
├── scripts/
│   ├── ingest-reports.sh        # Simulate/load daily field reports
│   ├── process-punch-list.sh    # Merge and process punch list items
│   └── calculate-critical-path.sh  # Critical path calculation helper
├── CLAUDE.md
└── README.md
```

## Key Design Decisions

- **Haiku for field intake and punch list**: High-volume, structured data extraction — speed matters
  more than depth. Field reports arrive in bulk at end of day.
- **Opus only for delay assessment**: The most consequential decision in the pipeline. A wrong
  delay assessment can trigger unnecessary change orders (expensive) or miss a critical deadline.
  Worth the cost for accuracy.
- **4-verdict delay scale**: Construction delay severity maps naturally to response intensity.
  On-track skips resource planning entirely. Minor/major/critical trigger escalating responses.
- **Rework loop on assess-delays**: If the delay assessor finds the schedule analysis incomplete
  (e.g., missing dependency data), it loops back to the schedule analyst — not to field intake.
  Raw data is preserved.
- **Punch list as a parallel concern**: Punch list management runs alongside schedule tracking.
  Items accumulate over the project lifecycle, not just during delays.
- **Command phases for data processing**: Report ingestion, punch list merging, and critical path
  calculation are script-driven. Agents handle the reasoning (analysis, assessment, planning).
- **RAG status in reports**: Red/Amber/Green is the universal construction reporting standard.
  Stakeholders expect it.

## Sample Data Shapes

### Field Report (data/field-reports-raw.json)
```json
{
  "report_id": "FR-2026-0330-001",
  "date": "2026-03-30",
  "submitted_by": "Mike Torres, Superintendent",
  "task_id": "TASK-014",
  "task_name": "2nd Floor Framing",
  "progress_pct": 75,
  "hours_worked": 64,
  "crew_size": 8,
  "weather": {"condition": "partly-cloudy", "high_f": 82, "wind_mph": 12, "rain_in": 0},
  "issues": ["Lumber delivery delayed 2 hours — short on 2x10 joists"],
  "safety_incidents": [],
  "photos": ["framing-north-wall.jpg", "framing-east-wall.jpg"]
}
```

### Schedule Task (config/master-schedule.yaml)
```yaml
tasks:
  - id: "TASK-014"
    name: "2nd Floor Framing"
    trade: "carpentry"
    planned_start: "2026-03-25"
    planned_end: "2026-04-05"
    actual_start: "2026-03-25"
    actual_end: null
    progress_pct: 75
    predecessors: ["TASK-012", "TASK-013"]
    successors: ["TASK-015", "TASK-016"]
    float_days: 2
    is_critical: true
    assigned_crew: "Framing Crew A"
    subcontractor: "Torres Construction"
```

### Delay Assessment (data/delay-assessment.json)
```json
{
  "verdict": "minor-delay",
  "assessment_date": "2026-03-30",
  "overall_delay_days": 3,
  "critical_path_impact": true,
  "weather_delay_days": 1,
  "impacted_tasks": [
    {
      "task_id": "TASK-014",
      "task_name": "2nd Floor Framing",
      "variance_days": 3,
      "cause": "lumber_delivery_delay",
      "recovery_option": "Add weekend crew to recover 2 days"
    }
  ],
  "recovery_plan": "Schedule Saturday work for Framing Crew A, add 2 additional carpenters Mon-Fri next week",
  "estimated_recovery_cost": 8500,
  "change_order_required": false
}
```

### Punch List Item (data/punch-list.json)
```json
{
  "item_id": "PL-001",
  "date_found": "2026-03-28",
  "location": "Unit 204, Master Bathroom",
  "trade": "plumbing",
  "description": "Hot/cold supply lines reversed at shower valve",
  "priority": "code-violation",
  "assigned_to": "Apex Plumbing",
  "status": "open",
  "due_date": "2026-03-30",
  "resolved_date": null,
  "inspector": "Sarah Chen"
}
```

### Resource Plan (data/resource-plan.json)
```json
{
  "plan_date": "2026-03-30",
  "delay_verdict": "minor-delay",
  "recommendations": [
    {
      "type": "overtime",
      "task_id": "TASK-014",
      "description": "Schedule Saturday work for Framing Crew A",
      "additional_cost": 4200,
      "days_recovered": 1
    },
    {
      "type": "crew-addition",
      "task_id": "TASK-014",
      "description": "Add 2 carpenters from Crew B for 5 days",
      "additional_cost": 4300,
      "days_recovered": 2
    }
  ],
  "total_additional_cost": 8500,
  "projected_completion": "2026-06-12",
  "original_completion": "2026-06-10",
  "change_order_required": false
}
```
