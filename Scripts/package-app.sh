#!/bin/sh
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
OUTPUT="${1:-"$ROOT/MacCleanAI.app"}"
DERIVED_DATA="$(mktemp -d "${TMPDIR:-/private/tmp}/MacCleanAI-build.XXXXXX")"
trap 'rm -rf "$DERIVED_DATA"' EXIT HUP INT TERM

cd "$ROOT"
xcodebuild -quiet -project "$ROOT/MacCleanAI.xcodeproj" -scheme MacCleanAI -configuration Release -derivedDataPath "$DERIVED_DATA" CODE_SIGN_IDENTITY=- build
if [ -e "$OUTPUT" ]; then
	echo "Output already exists: $OUTPUT" >&2
	exit 1
fi
mkdir -p "$(dirname "$OUTPUT")"
ditto --norsrc --noextattr "$DERIVED_DATA/Build/Products/Release/MacCleanAI.app" "$OUTPUT"
xattr -cr "$OUTPUT"
xattr -d com.apple.FinderInfo "$OUTPUT" 2>/dev/null || true
codesign --force --deep --sign - "$OUTPUT"
echo "Created $OUTPUT"
