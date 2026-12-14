#!/usr/bin/env bash
# Raises the build number in pubspec.yaml by one. Run it before building every
# release: phones and browsers offer an update only when the published build
# number is higher than their own.
#
# Usage: tool/bump_version.sh [<new version>]
#   tool/bump_version.sh          1.0.0+2 -> 1.0.0+3
#   tool/bump_version.sh 1.1.0    1.0.0+2 -> 1.1.0+3
set -euo pipefail
cd "$(dirname "$0")/.."

current="$(sed -nE 's/^version: ([0-9]+\.[0-9]+\.[0-9]+\+[0-9]+)$/\1/p' pubspec.yaml)"
if [[ -z "$current" ]]; then
  echo "No 'version: x.y.z+n' line in pubspec.yaml." >&2
  exit 1
fi
name="${1:-${current%+*}}"
if [[ ! "$name" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "The version must look like 1.1.0, not '$name'." >&2
  exit 1
fi
new="$name+$((${current#*+} + 1))"

NEW="$new" perl -pi -e 's/^version: .*/version: $ENV{NEW}/' pubspec.yaml
echo "$current -> $new"
