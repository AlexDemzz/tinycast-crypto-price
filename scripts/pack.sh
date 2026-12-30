#!/bin/bash
# Build build/crypto-price.tcext. With --link, Tinycast Dev also picks it up.
set -euo pipefail
cd "$(dirname "$0")/.."

id=crypto-price
swift build -c release --product "$id" -j 2
bundle="$PWD/build/$id.tcext"
rm -rf "$bundle"
mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources/assets"
cp "$(swift build -c release --show-bin-path)/$id" "$bundle/Contents/MacOS/$id"
# The source manifest leaves out the protocol version; the packed copy must carry it.
awk 'NR == 1 { print "{\n  \"api\": \"1.0\","; next } { print }' extension.json \
    > "$bundle/Contents/Resources/extension.json"
echo "Packed $bundle"

if [[ "${1:-}" == "--link" ]]; then
    folder="$HOME/Library/Application Support/com.abueammar.tinycast.dev/DeveloperExtensions"
    mkdir -p "$folder"
    ln -sfn "$bundle" "$folder/$id.tcext"
    echo "Linked into $folder"
fi
