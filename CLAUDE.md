# Construction Tracker — Agent Context

## What This Project Does

This is an AO-powered construction project management pipeline for **Riverside Commons**, a
24-unit residential development in San Diego. The system runs daily at 5 PM (weekdays) to:

1. Ingest field reports from site crews
2. Update the master schedule and run critical path analysis
3. Assess delay severity (4 verdicts: on-track / minor-delay / major-delay / critical)
4. Plan resource reallocations when delays occur
5. Maintain the punch list from inspections
6. Generate stakeholder progress reports

## Key Files

| File | Purpose |
|---|---|
| `config/master-schedule.yaml` | Project schedule — all 19 tasks with dependencies, planned dates, progress |
| `config/resources.yaml` | Crew roster, equipment inventory, labor rates |
| `config/subcontractors.yaml` | All 7 subcontractors with trade, availability, contract values |
| `config/weather-forecast.yaml` | 14-day site weather forecast with construction impact thresholds |
| `data/field-reports-raw.json` | Today's raw field reports (input) |
| `data/field-reports-processed.json` | Cleaned, structured field data (generated) |
| `data/schedule-analysis.json` | Critical path analysis results (generated) |
| `data/delay-assessment.json` | Delay verdict and recovery plan (generated) |
| `data/resource-plan.json` | Resource reallocation recommendations (generated) |
| `data/punch-list.json` | All punch list items with status |
| `reports/` | Generated stakeholder progress reports |

## Project Context

- **Project**: Riverside Commons, 24-unit residential
- **Contract Value**: $4.2M
- **Planned Completion**: 2026-08-15
- **Current Status**: 2nd floor framing in progress (TASK-009, 15% complete)
- **Current Issues**: Lumber delivery delays on TASK-009; RFI pending for plumbing routing conflict on TASK-008

## Decision Framework for delay-assessor

The delay assessment is the most consequential step. Use this framework:

| Verdict | Criteria | Response |
|---|---|---|
| on-track | < 2 days variance, no critical path impact | Skip resource planning |
| minor-delay | 2–5 days variance, recoverable | Overtime / crew additions |
| major-delay | 5–15 days variance | Reallocation + possible scope change |
| critical | > 15 days OR milestone at risk | Escalate to owner, change order |
| rework | Incomplete analysis data | Back to schedule-analyst with specific gaps |

## Critical Path

Current critical path: TASK-001 → TASK-002 → TASK-004 → TASK-005 → TASK-007 → TASK-009 →
TASK-010 → TASK-012 → TASK-014 → TASK-017 → TASK-018 → TASK-019

**Any slip on a critical path task directly impacts the CO date of 2026-08-15.**

## Punch List Priorities

- **safety**: Immediate — stop work if necessary
- **code-violation**: 48 hours (current overdue: PL-001 — GFCI reversed, Apex Plumbing)
- **quality**: Before next scheduled inspection
- **cosmetic**: Before certificate of occupancy

## Subcontractor Notes

- **Torres Construction (carpentry)**: Can add 4 extra crew with 2 days notice — most flexible
- **Volt Electric**: Fully booked on another project — cannot accelerate; plan around their fixed schedule
- **Pacific Concrete Co**: Winding down on this project after TASK-007 — demobilizing soon

## Running This Pipeline

```bash
# Start daemon (runs daily-monitoring at 5 PM weekdays automatically)
ao daemon start

# Run immediately for testing
ao workflow run daily-monitoring

# Check status
ao daemon status
ao task list
```
