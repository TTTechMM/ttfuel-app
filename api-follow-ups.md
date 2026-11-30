# TT Fuel API follow-ups for the app

Changes to make in **ttfuel_app** (this Flutter app) so it uses what the TT Fuel API now offers.

## Why these exist

ttfuel-api is adding **Station Access**:

- A **manager** runs one or more stations, and sees and manages only what sits at them.
- An **employee** belongs to exactly one station.
- Owners are never limited.

The API filters everything for a manager itself, so the app mostly needs new form fields and new things to display. **Wait for the API release before starting.** These items depend on the new endpoints' fields.

**The contract is the API's `docs/api-spec.md`**, at `../ttfuel-api/docs/api-spec.md` or [on GitHub](https://github.com/TTTechMM/ttfuel-api/blob/main/docs/api-spec.md). Build from it, not from this file. This file says what to change here and where. The spec says exactly how the API behaves.

## 1. Pick stations when creating or editing a user

**Problem.** The user form has no station fields, and the API now requires them by role.

**Where.** `lib/features/users/`, and `lib/session/role_rules.dart` for which roles are assignable.

**Change.**
- For `role = manager` (only owners can choose it), add a required multi-select sent as `stationIds`.
- For `role = employee`, add a required single select sent as `stationId`. When a manager is editing, its options are only the manager's own stations, which `GET /stations` already returns.
- A role change must send the new role's field.
- Show a user's `stations` (manager) or `station` (employee) on the user detail and list.
- Add a station filter to the users list (`stationId`).

**Done when** creating a manager without stations, or an employee without a station, shows the API's `400` field error. A valid create shows the stations on the detail.

## 2. Choose managers on a station

**Problem.** Owners can't say who manages a station.

**Where.** `lib/features/stations/`.

**Change.**
- Station create and edit (owner only): add an optional multi-select of managers, loaded from `GET /options/managers` and sent as `managerIds`. On edit it **replaces** the station's managers.
- Station detail: show `managers[]`.
- Station delete: show the new refusal, `api.station_delete_blocked_while_has_employees`.

**Done when** an owner can create a station with two managers and see them on its detail. Managers don't see the managers picker.

## 3. A Sell's employee comes from the Sell's station

**Problem.** The Sell form offers every employee in the company. The API refuses an employee who belongs to a different station.

**Where.** `lib/features/transactions/` (the Sell form's employee picker).

**Change.** Once a station is chosen, load employees with `GET /options/employees?stationId=<id>`. Clear the chosen employee when the station changes.

**Done when** the employee picker lists only that station's employees.

## 4. Show the signed-in manager's stations

**Where.** `lib/features/account/`.

**Change.** Show `stations[]` from the signed-in user's profile on the account screen for managers.

## Done when

- **Contract:** widget tests pin the role-dependent station fields, the station managers picker, and the station-filtered employee picker.
- **Copy:** new strings exist in both `app_en.arb` and `app_my.arb`, and the terms follow the app's `GLOSSARY.md` (add **Station Access** there).
- **Release:** the ttfuel-api version that ships Station Access.
