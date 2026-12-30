#!/usr/bin/env bash
# Usage: tool/verify.sh [vX.Y.Z]
# Runs all package checks in parallel. With a tag name, also checks that
# pubspec.yaml and CHANGELOG.md describe that version.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

if [ $# -gt 0 ]; then
  if ! [[ "$1" =~ ^v[0-9]+\.[0-9]+\.[0-9]+([-+][0-9A-Za-z.+-]+)?$ ]]; then
    echo "FAIL  '$1' is not a version tag such as v1.2.3" >&2; exit 1
  fi
  version=${1#v}
  pubspec=$(tr -d '\r' < pubspec.yaml | sed -n 's/^version:[[:space:]]*//p')
  if [ "$pubspec" != "$version" ]; then
    echo "FAIL  pubspec.yaml has version $pubspec, expected $version" >&2; exit 1
  fi
  if ! tr -d '\r' < CHANGELOG.md | grep -Fxq "# $version"; then
    echo "FAIL  CHANGELOG.md has no '# $version' heading" >&2; exit 1
  fi
  echo "ok    version $version"
fi

# Resolve dependencies first so the parallel checks do not race on them.
flutter pub get >/dev/null || exit 1
(cd example && flutter pub get >/dev/null) || exit 1

logs=$(mktemp -d)
trap 'rm -rf "$logs"' EXIT
names=() pids=()
check() {
  local name=$1; shift
  "$@" >"$logs/$name" 2>&1 &
  names+=("$name"); pids+=($!)
}
build_web() { cd example && flutter build web --no-pub; }
test_example() { cd example && flutter test --no-pub; }

check format dart format --output=none --set-exit-if-changed lib test example/lib example/test
check analyze flutter analyze --no-pub
check test flutter test --no-pub
check test-example test_example
check build-web build_web

status=0
for i in "${!pids[@]}"; do
  if wait "${pids[$i]}"; then
    echo "ok    ${names[$i]}"
  else
    echo "FAIL  ${names[$i]}" >&2; cat "$logs/${names[$i]}" >&2; status=1
  fi
done
exit $status
