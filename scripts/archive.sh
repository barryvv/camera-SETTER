#!/usr/bin/env bash
# Archive 镜参 and export an App Store Connect IPA.
# Does not upload. After the Apple Developer account is approved:
#   ./scripts/archive.sh YOURTEAMID
# Then upload the IPA with Transporter, or use Xcode Organizer instead.
set -euo pipefail

TEAM_ID="${1:-}"
if [[ -z "${TEAM_ID}" ]]; then
  echo "Usage: $0 <TEAM_ID>" >&2
  echo "TEAM_ID is the 10-character Apple Developer Team ID. This script does not upload." >&2
  exit 1
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

ARCHIVE_PATH="${ROOT}/build/Jingcan.xcarchive"
EXPORT_PATH="${ROOT}/build/export"
SCHEME="CameraGuide"
PROJECT="CameraGuide.xcodeproj"

rm -rf "$ARCHIVE_PATH" "$EXPORT_PATH"
mkdir -p "${ROOT}/build"

xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -destination "generic/platform=iOS" \
  -archivePath "$ARCHIVE_PATH" \
  DEVELOPMENT_TEAM="$TEAM_ID" \
  CODE_SIGN_STYLE=Automatic \
  -allowProvisioningUpdates \
  archive

xcodebuild \
  -exportArchive \
  -archivePath "$ARCHIVE_PATH" \
  -exportPath "$EXPORT_PATH" \
  -exportOptionsPlist "${ROOT}/ExportOptions.plist" \
  -allowProvisioningUpdates

echo "Archive: $ARCHIVE_PATH"
echo "Export:  $EXPORT_PATH"
echo "Upload the IPA with Transporter, or distribute from Xcode Organizer. This script does not upload."
