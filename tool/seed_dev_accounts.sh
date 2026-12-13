#!/usr/bin/env bash
# Sets up the data the dev API integration test needs, and writes the
# git-ignored integration_test/dev_accounts.json for it. Safe to re-run.
#
# Creates, through the admin panel's models: a test company with an owner,
# a manager, one station, one octane 92 fuel tank and one fuel pump. Stocks
# the tank with a real buy through the API (stock only comes from fuel lots)
# while it holds under 100 L. Passwords are random on the first run and then
# kept in dev_accounts.json; nothing secret is printed.
#
# Needs: the API running (default http://localhost:3000/api/v1), php, python3.
# Usage: tool/seed_dev_accounts.sh [admin-panel-dir] [api-base-url]
#
# The emulator reaches the Mac's localhost through `adb reverse tcp:3000
# tcp:3000`, which the integration test needs too.
set -euo pipefail

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PANEL_DIR="${1:-$APP_DIR/../ttfuel-admin-panel}"
API="${2:-http://localhost:3000/api/v1}"
ACCOUNTS="$APP_DIR/integration_test/dev_accounts.json"

DB="$(grep -E '^DB_DATABASE=' "$PANEL_DIR/.env" | cut -d= -f2 | tr -d '"')"
if [[ "$DB" != *_test ]]; then
  echo "Seeds only a *_test database; $PANEL_DIR/.env uses '$DB'." >&2
  exit 1
fi

# Keep the passwords of an earlier run, so a re-run doesn't change them.
read_password() {
  [[ -f "$ACCOUNTS" ]] && python3 -I -c \
    'import json,sys; print(json.load(open(sys.argv[1])).get(sys.argv[2], ""))' \
    "$ACCOUNTS" "$1" || true
}
new_password() { echo "$(openssl rand -base64 18 | tr -dc 'A-Za-z0-9' | head -c 16)Aa1"; }
OWNER_PW="$(read_password OWNER_PASSWORD)"; OWNER_PW="${OWNER_PW:-$(new_password)}"
MANAGER_PW="$(read_password MANAGER_PASSWORD)"; MANAGER_PW="${MANAGER_PW:-$(new_password)}"
export OWNER_PW MANAGER_PW

# `tinker --execute` exits when done; a script file argument waits on stdin.
IDS="$(cd "$PANEL_DIR" && php artisan tinker --execute='
use App\Models\{Company,User,Station,FuelTank,FuelPump};
use App\Enums\{UserRole,UserStatus};
$c = Company::firstOrCreate(["name" => "App Integration Test Co"]);
$o = User::updateOrCreate(["phone" => "09400000101"], ["name" => "App Test Owner", "email" => "app-test-owner@example.com", "role" => UserRole::Owner, "status" => UserStatus::Active, "company_id" => $c->id, "password" => getenv("OWNER_PW")]);
$o->forceFill(["password_is_temporary" => false])->save(); // The panel makes it a Temporary Password, which the API would refuse.
$m = User::updateOrCreate(["phone" => "09400000102"], ["name" => "App Test Manager", "email" => "app-test-manager@example.com", "role" => UserRole::Manager, "status" => UserStatus::Active, "company_id" => $c->id, "password" => getenv("MANAGER_PW")]);
$s = Station::firstOrCreate(["company_id" => $c->id, "name" => "App Test Station"], ["phone" => "09400000103", "address" => "Yangon"]);
$m->stations()->syncWithoutDetaching([$s->id]); // Station Access, so the manager sees the station.
$t = FuelTank::firstOrCreate(["station_id" => $s->id, "name" => "App Test Tank"], ["company_id" => $c->id, "fuel_type" => "octane92", "capacity" => 5000]);
FuelPump::firstOrCreate(["fuel_tank_id" => $t->id, "name" => "App Test Pump"]);
echo "IDS $s->id $t->id\n";
' </dev/null | grep '^IDS ')"
read -r _ STATION_ID TANK_ID <<<"$IDS"

python3 -I - "$ACCOUNTS" <<'EOF'
import json, os, sys
json.dump({
    "OWNER_LOGIN": "09400000101",
    "OWNER_PASSWORD": os.environ["OWNER_PW"],
    "MANAGER_LOGIN": "app-test-manager@example.com",
    "MANAGER_PASSWORD": os.environ["MANAGER_PW"],
    "STATION": "App Test Station",
    "FUEL_TANK": "App Test Tank",
    "FUEL_PUMP": "App Test Pump",
    "API_BASE_URL": "http://localhost:3000/api/v1",
}, open(sys.argv[1], "w"), indent=2)
EOF

# Sign in as the owner; the API wraps every response in `data`.
TOKEN="$(python3 -I -c 'import json,os; print(json.dumps({"login": "09400000101", "password": os.environ["OWNER_PW"]}))' \
  | curl -sf -X POST "$API/auth/token" -H 'Content-Type: application/json' -d @- \
  | python3 -I -c 'import json,sys; print(json.load(sys.stdin)["data"]["accessToken"])')"

STOCK="$(curl -sf "$API/stations/$STATION_ID" -H "Authorization: Bearer $TOKEN" \
  | python3 -I -c 'import json,sys,os; t=[t for t in json.load(sys.stdin)["data"]["fuelTanks"] if t["id"]==int(sys.argv[1])][0]; print(float(t["currentAmount"]))' "$TANK_ID")"

if python3 -I -c 'import sys; sys.exit(0 if float(sys.argv[1]) < 100 else 1)' "$STOCK"; then
  AT="$(date -u -v-5M +%Y-%m-%dT%H:%M:%S.000Z 2>/dev/null || date -u -d '-5 min' +%Y-%m-%dT%H:%M:%S.000Z)"
  curl -sf -o /dev/null -X POST "$API/transactions" -H "Authorization: Bearer $TOKEN" \
    -H 'Content-Type: application/json' \
    -d "{\"transactionType\":\"buy\",\"stationId\":$STATION_ID,\"fuelTankId\":$TANK_ID,\"literPrice\":2500,\"totalLiter\":1000,\"totalAmount\":2500000,\"transactedAt\":\"$AT\",\"note\":\"Opening stock for app integration test\"}"
  echo "Stocked App Test Tank with 1000 L."
else
  echo "App Test Tank already holds $STOCK L."
fi
echo "Wrote $ACCOUNTS (git-ignored)."
