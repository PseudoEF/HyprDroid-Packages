#!/bin/sh
# Publish new official modules and the next signed catalogue revision.
# Run by the owner on a trusted device, from a clean checkout of main after CI passed:
#   sh tools/publish-official.sh /path/to/publisher.pem 3 pomodoro-tile todo-tile ...
# KEY_ID selects the publisher key id (default github-v2). RESIGN=1 re-signs every published archive
# (publisher key rotation); releases are created only for tags that do not exist yet.
# The key never leaves its path; nothing here prints or copies it.
set -eu
KEY=$1; REVISION=$2; shift 2
[ "$#" -gt 0 ] || { echo "Name at least one module"; exit 2; }
REPO=PseudoEF/HyprDroid-Packages
[ -z "$(git status --porcelain)" ] || { echo "The checkout must be clean"; exit 2; }
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || { echo "Check out origin/main first"; exit 2; }
WORK=$(mktemp -d); trap 'rm -rf "$WORK"' EXIT
lua5.4 tools/test-v2-demos.lua
KEY_ID=${KEY_ID:-github-v2}
if [ "${RESIGN:-0}" = 1 ]; then
    set -- $(for dir in modules/*/; do basename "$dir"; done)
    RESIGN_FLAG=--resign
else
    RESIGN_FLAG=
fi
for id in "$@"; do python3 tools/package.py build "modules/$id" "$WORK/dist" >/dev/null; done
echo "Archives (compare with OfficialV2Packages.kt in HyprDroid):"
sha256sum "$WORK"/dist/*.hyp
# The previous signed payload continues the revision history.
gh release download catalog-v2 -R "$REPO" -p catalog.json -D "$WORK/prev"
python3 -c 'import base64,json,sys; e=json.load(open(sys.argv[1])); open(sys.argv[2],"wb").write(base64.b64decode(e["payload"]))' \
    "$WORK/prev/catalog.json" "$WORK/previous.payload.json"
python3 tools/package.py catalog --key "$KEY" --key-id "$KEY_ID" --revision "$REVISION" $RESIGN_FLAG \
    --previous-payload "$WORK/previous.payload.json" "$WORK/out" "$WORK"/dist/*.hyp
printf 'Publish %s and catalogue revision %s? Type yes: ' "$*" "$REVISION"; read answer; [ "$answer" = yes ] || exit 1
for id in "$@"; do
    version=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "modules/$id/manifest.json")
    if gh release view "$id-v$version" -R "$REPO" >/dev/null 2>&1; then
        echo "$id-v$version already published; its archive is unchanged"
        continue
    fi
    gh release create "$id-v$version" -R "$REPO" --target "$(git rev-parse HEAD)" \
        --title "$id $version" --notes-file "modules/$id/CHANGELOG.md" "$WORK/dist/$id-$version.hyp"
done
cp "$WORK/out/catalog.json" "$WORK/out/catalog-r$REVISION.json"
gh release upload catalog-v2 -R "$REPO" --clobber "$WORK/out/catalog.json" "$WORK/out/catalog-r$REVISION.json"
mkdir -p "$HOME/hyprdroid-catalog-payloads"
cp "$WORK/out/catalog.payload.json" "$HOME/hyprdroid-catalog-payloads/catalog-r$REVISION.payload.json"
echo "Published. Run 'hypr repo update' on the phone."
