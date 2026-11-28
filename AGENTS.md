# ttfuel_app

Flutter Android client for `../ttfuel-api`, for owners and managers.

## Agent skills

### Issue tracker

Issues and specs live in GitHub Issues for `TTTechMM/ttfuel-app`, managed with the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

Uses the five default labels: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` and `docs/adr/` at the repo root, with the backend's glossary as upstream vocabulary. See `docs/agents/domain.md`.

### Merging and dev data

Merge a ticket branch into an integration branch with `tool/merge_ticket.sh` (merges, runs every check, pushes). Seed dev API test data with `tool/seed_dev_accounts.sh`.
