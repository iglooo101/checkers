#!/usr/bin/env bash
# US1 FR-001 FR-003: no networking, web, account, analytics or advertising API (specs/008-release-1-0/contracts/release-tooling.md); GameKit only in Features/Online/GameKit*.swift (specs/009-online-play/research.md R14).

set -uo pipefail
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
failures=0

# Networking and web APIs, and the frameworks for accounts, tracking, advertising, purchases,
# cloud data and online games: the app uses none of them (FRD FR-PRIV-01).
FORBIDDEN='URLSession|URLRequest|NWConnection|NWPathMonitor|import Network|import WebKit|WKWebView|CFNetwork|CFStream|Socket|import AuthenticationServices|import AppTrackingTransparency|import AdSupport|import StoreKit|import CloudKit|import GameKit|ASIdentifierManager|NSAppTransportSecurity'

# The one exception: `import GameKit`, alone on its line, in the online feature's GameKit files
# (specs/009-online-play/research.md R14).
ALLOWED='^checkers/checkers/Features/Online/GameKit[^/]*\.swift:[0-9]+:import GameKit$'

# Prints every match in the app's and the engine's sources and the project's build settings
# under the root $1.
matches() {
  local root="$1" paths=()
  for path in checkers/checkers checkers/CheckersEngine/Sources \
    checkers/checkers.xcodeproj/project.pbxproj; do
    [[ -e "$root/$path" ]] && paths+=("$root/$path")
  done
  [[ ${#paths[@]} -gt 0 ]] || return 0
  grep -rnE --include='*.swift' --include='*.pbxproj' --include='*.plist' "$FORBIDDEN" \
    "${paths[@]}" | sed "s|^$root/||" | grep -vE "$ALLOWED"
}

found="$(matches "$REPO")"
if [[ -n "$found" ]]; then
  echo "$found" | sed 's/^/  FAIL: /'
  failures=$((failures + 1))
fi

# The check itself: a planted request in the app's sources and an ATS exception in the project
# must both be found.
mkdir -p "$TMP/checkers/checkers/Features/Probe" "$TMP/checkers/checkers.xcodeproj"
printf 'let task = URLSession.shared.dataTask(with: url)\n' \
  > "$TMP/checkers/checkers/Features/Probe/Probe.swift"
printf 'INFOPLIST_KEY_NSAppTransportSecurity = YES;\n' \
  > "$TMP/checkers/checkers.xcodeproj/project.pbxproj"
planted="$(matches "$TMP")"
for expected in "Probe.swift" "project.pbxproj"; do
  if [[ "$planted" != *"$expected"* ]]; then
    echo "  FAIL: a planted use was not found in $expected"
    failures=$((failures + 1))
  fi
done

# GameKit is allowed only in the online feature's GameKit files (specs/009-online-play/research.md
# R14): planted elsewhere it must be found, planted there it must not, and any other forbidden API
# in the online feature must still be found.
plant() {
  local root="$TMP/$1" file="$2" line="$3"
  mkdir -p "$root/$(dirname "$file")"
  printf '%s\n' "$line" > "$root/$file"
  matches "$root"
}
planted="$(plant gamekit-elsewhere checkers/checkers/Features/Probe/Probe.swift 'import GameKit')"
if [[ "$planted" != *"Probe.swift"* ]]; then
  echo "  FAIL: import GameKit outside Features/Online/GameKit*.swift was not found"
  failures=$((failures + 1))
fi
planted="$(plant gamekit-online checkers/checkers/Features/Online/GameKitProbe.swift 'import GameKit')"
if [[ -n "$planted" ]]; then
  echo "  FAIL: import GameKit in Features/Online/GameKitProbe.swift was reported: $planted"
  failures=$((failures + 1))
fi
planted="$(plant session-online checkers/checkers/Features/Online/GameKitProbe.swift \
  'let task = URLSession.shared.dataTask(with: url)')"
if [[ "$planted" != *"GameKitProbe.swift"* ]]; then
  echo "  FAIL: URLSession in Features/Online/ was not found"
  failures=$((failures + 1))
fi

exit $((failures > 0))
