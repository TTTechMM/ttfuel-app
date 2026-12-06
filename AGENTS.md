# ttfuel_app

Flutter client for `../ttfuel-api`, for owners and managers: the Android app, and the same code in a browser as the Web App (`web/`, see README).

## Agent skills

Issue tracking, triage labels and domain docs live at the workspace root (`../`, repo `TTTechMM/tttech`), not here. Specs and tickets are GitHub issues on `TTTechMM/tttech`; vocabulary follows `../GLOSSARY.md`; decisions are in `../docs/adr/` (this repo's earlier ADRs are in `../docs/adr/ttfuel_app/`, same numbers). See `../AGENTS.md`.

### Merging and dev data

Merge a ticket branch into an integration branch with `tool/merge_ticket.sh` (merges, runs every check, pushes). Seed dev API test data with `tool/seed_dev_accounts.sh`.
