#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later

# Copies the Xcode-only outputs of .github/workflows/ios-artifacts.yml into build/, so that
# scripts/build-apk.sh on a Linux host can pack everything the macOS CI packs.
#   scripts/fetch-ios-artifacts.sh [RUN_ID]
# Without RUN_ID the latest successful run of that workflow is used. Set IDROID_IOS_REPO to
# read a fork other than suzuri-lollipop/iDroid.
set -eu
cd "$(dirname "$0")/.."
REPO=${IDROID_IOS_REPO:-suzuri-lollipop/iDroid}
WORKFLOW=ios-artifacts.yml
RUN=${1:-}

if [ -z "$RUN" ]; then
  RUN=$(gh run list -R "$REPO" -w "$WORKFLOW" -s success --limit 1 --json databaseId --jq '.[0].databaseId')
fi
[ -n "$RUN" ] || { echo "fetch-ios-artifacts.sh: no successful $WORKFLOW run in $REPO" >&2; exit 1; }

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
echo "fetch-ios-artifacts.sh: downloading run $RUN from $REPO"
gh run download "$RUN" -R "$REPO" -n ios-artifacts -D "$TMP"
# All uploaded paths share build/ as their least common ancestor, so gh unpacks the
# artifact's contents (guest-audio/, gpu/, ...) directly into $TMP.
[ -d "$TMP/guest-audio" ] || { echo "fetch-ios-artifacts.sh: unexpected artifact layout in run $RUN" >&2; exit 1; }

mkdir -p build
cp -R "$TMP"/. build/

echo "=== installed into build/ ==="
for f in \
  build/guest-audio/iDroidAudio.driver/iDroidAudio \
  build/guest-dns/idroid-dns \
  build/guest-installer/idroid-installd \
  build/camera/ISP.mediacapture \
  build/gpu/bundle/reims-graphics.bundle \
  build/guest \
  build/abi/xnu; do
  if [ -e "$f" ]; then echo "  ok $f"; else echo "  MISSING $f" >&2; exit 1; fi
done
echo "fetch-ios-artifacts.sh: now run scripts/build-apk.sh on this host"
