#!/usr/bin/env bash
# Builds a small F-Droid repository from the signed apps of the releases.
#
# Usage: build-fdroid-repo.sh <directory with .apk files> <output directory>
#
# People add https://vicajilau.github.io/flutter-radio-tuner/fdroid/repo to
# F-Droid (or Droid-ify, Neo Store) and get updates from it.
#
# The index is signed with the key whose keystore and passwords come from the
# environment:
#   FDROID_KEYSTORE        path of the keystore
#   FDROID_KEY_ALIAS       alias of the key in it
#   FDROID_KEY_STORE_PASS  password of the keystore
#   FDROID_KEY_PASS        password of the key
# fdroid only reads the passwords from its config file, so they are written to a
# temporary one that is private to the user and removed when the script ends.
# The apps keep their own signature; this key only signs the index.
#
# Only the newest KEEP versions are published: each app is big, and every one is
# uploaded again with the whole site.
set -euo pipefail

apks=$(realpath "$1")
out=$2
keep=${KEEP:-3}
repo_url=${REPO_URL:-https://vicajilau.github.io/flutter-radio-tuner/fdroid/repo}
root=$(realpath "$(dirname "$0")/..")

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/repo/icons" "$work/metadata"
# The icon F-Droid clients show for the repository itself.
cp "$root/.github/assets/app_icon.png" "$work/repo/icons/icon.png"

# The newest versions by version number, not by name.
ls "$apks"/*.apk | sort -V | tail -n "$keep" | while read -r apk; do
  cp "$apk" "$work/repo/"
done

cat > "$work/config.yml" <<CONFIG
repo_url: $repo_url
repo_name: Las Fuesas
repo_description: Radio stations from all over the world, and night sounds to fall asleep to.
repo_keyalias: ${FDROID_KEY_ALIAS}
keystore: $(realpath "${FDROID_KEYSTORE}")
archive_older: 0
repo_icon: icon.png
CONFIG
chmod 600 "$work/config.yml"
# JSON strings are valid YAML, so any character in a password is quoted safely.
python3 - "$work/config.yml" <<'PY'
import json, os, sys
with open(sys.argv[1], "a") as config:
    config.write(f"keystorepass: {json.dumps(os.environ['FDROID_KEY_STORE_PASS'])}\n")
    config.write(f"keypass: {json.dumps(os.environ['FDROID_KEY_PASS'])}\n")
PY

cat > "$work/metadata/com.vicajilau.lasfuesas.yml" <<'METADATA'
Categories:
  - Multimedia
License: GPL-3.0-or-later
SourceCode: https://github.com/vicajilau/flutter-radio-tuner
IssueTracker: https://github.com/vicajilau/flutter-radio-tuner/issues
AutoName: Las Fuesas
Summary: Radio from all over the world and night sounds to fall asleep to
Description: |-
  Listen to radio stations from all over the world, with favorites, search by
  genre and country, and a sleep timer.

  The night screen mixes rain, thunder, campfire, stream, wind, frogs, crickets
  and owls, and remembers your mixes.

  No ads.
METADATA

(cd "$work" && fdroid update --create-metadata)

mkdir -p "$out"
rm -rf "$out/repo"
cp -r "$work/repo" "$out/repo"
echo "F-Droid repository written to $out/repo"
