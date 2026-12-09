#!/usr/bin/env bash
# One-time: download the quantized model, compute its SHA-256 and pin it in
# lib/services/model_manager.dart (ModelSource.sha256Hex). Review the diff and commit.
set -euo pipefail
cd "$(dirname "$0")/.."
URL=$(grep -oE "https://huggingface.co[^']+" lib/services/model_manager.dart | head -1)
TMP=$(mktemp)
echo "Downloading $URL ..."
curl -fL "$URL" -o "$TMP"
SHA=$(sha256sum "$TMP" | cut -d' ' -f1)
SIZE=$(stat -c%s "$TMP" 2>/dev/null || stat -f%z "$TMP")
rm -f "$TMP"
sed -i.bak -E "s/(static const String sha256Hex = ')[0-9a-f]*(';)/\1$SHA\2/" lib/services/model_manager.dart
rm -f lib/services/model_manager.dart.bak
echo "Pinned sha256=$SHA ($SIZE bytes). Review 'git diff' and commit."
