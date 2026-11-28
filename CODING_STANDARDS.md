# Coding standards

Judgement rules for review. Mechanical rules are checked by `dart run tool/check_strings.dart` and `flutter analyze` (`tool/merge_ticket.sh` runs both); vocabulary follows `GLOSSARY.md` and `../ttfuel-api/GLOSSARY.md`.

## Role rules

- **A role-restricted screen is guarded twice**: its entry point is hidden through `lib/session/role_rules.dart`, and its route redirects away in `lib/router.dart`. A deep link or back-stack restore reaches a route without its entry. Each guarded route has a test in `test/role_routes_test.dart`.
- **Role decisions come from `RoleRules`**, never from whether a field happens to be in the API response.

## Tests

- **Fixtures carry real-length names**: a screen that shows names from the API (stations, tanks, pumps, users, picker options) gets at least one test with a long name, so layout overflow shows up in `flutter test` rather than on a phone.
