#!/usr/bin/env bash
# Builds and signs the Quest app. GitHub runs this by itself (see .github/workflows/quest-app.yml).
set -euo pipefail
cd "$(dirname "$0")/.."
stop() { echo "::error title=Quest app::$1"; exit 1; }

# 1. The web address of the game
if [ -s CNAME ]; then
  HOST=$(head -n 1 CNAME | tr -d '[:space:]')
else
  HOST=$(printf '%s.github.io' "$GITHUB_REPOSITORY_OWNER" | tr '[:upper:]' '[:lower:]')
  NAME=$(printf '%s' "${GITHUB_REPOSITORY#*/}" | tr '[:upper:]' '[:lower:]')
  [ "$NAME" = "$HOST" ] || stop "Rename this repository to $HOST. The headset only trusts the game at the top of a web address."
fi
[[ "$HOST" =~ ^[a-z0-9.-]+$ ]] || stop "This web address looks wrong: $HOST"
echo "Web address: https://$HOST/"

# 2. The signing key
[ -n "${SIGNING_KEY:-}" ] || stop "The secret SIGNING_KEY is missing. Add it under Settings, Secrets and variables, Actions, then run this again."
KEY=$(printf '%s' "$SIGNING_KEY" | tr -d '[:space:]')
export KEY_PASS="${KEY%%:*}"
echo "::add-mask::$KEY_PASS"
KS=$(mktemp)
trap 'rm -f "$KS"' EXIT
printf '%s' "${KEY#*:}" | base64 -d > "$KS" 2>/dev/null || stop "The secret SIGNING_KEY is damaged. Copy the whole line again."
keytool -list -keystore "$KS" -alias harrowzone -storepass:env KEY_PASS > /dev/null 2>&1 || stop "The secret SIGNING_KEY is damaged. Copy the whole line again."

# 3. Build
grep -rl 'harrow-zone\.example\.com' android/app | xargs --no-run-if-empty sed -i "s/harrow-zone\.example\.com/$HOST/g"
(cd android && chmod +x gradlew && ./gradlew --no-daemon --console=plain assembleRelease)

# 4. Sign and check
TOOLS=$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -n 1)
RAW=$(ls android/app/build/outputs/apk/release/*.apk | head -n 1)
"$TOOLS/zipalign" -f -p 4 "$RAW" aligned.apk
"$TOOLS/apksigner" sign --ks "$KS" --ks-key-alias harrowzone --ks-pass env:KEY_PASS --v2-signing-enabled true --v3-signing-enabled true --out harrow-zone.apk aligned.apk
rm -f aligned.apk
"$TOOLS/apksigner" verify -v harrow-zone.apk
# For recent Android versions the check above looks at scheme v3 alone. Meta wants v2 as well, which Android 7 and 8 use.
REPORT=$("$TOOLS/apksigner" verify -v --print-certs --min-sdk-version 24 --max-sdk-version 27 harrow-zone.apk)
echo "$REPORT"
grep -q 'v2 scheme (APK Signature Scheme v2): true' <<< "$REPORT" || stop "The app is not signed the way Meta needs it."
HAVE=$(sed -n 's/.*certificate SHA-256 digest: //p' <<< "$REPORT" | head -n 1 | tr '[:upper:]' '[:lower:]')
WANT=$(grep -oE '([0-9A-F]{2}:){31}[0-9A-F]{2}' .well-known/assetlinks.json | tr -d ':' | tr '[:upper:]' '[:lower:]')
[ "$HAVE" = "$WANT" ] || stop "The key does not belong to this game: .well-known/assetlinks.json names another one."
# Meta's security check refuses apps that let their private data be backed up
"$TOOLS/aapt2" dump xmltree --file AndroidManifest.xml harrow-zone.apk > manifest.txt
grep -E 'allowBackup.*=false' manifest.txt || stop "Backups are still switched on in the app file."
rm -f manifest.txt
"$TOOLS/aapt2" dump badging harrow-zone.apk | grep -E '^(package|minSdkVersion|targetSdkVersion|sdkVersion|application-label:)' || true

# 5. The headset opens the app only when the website is up and names this key
for i in $(seq 1 30); do
  if curl -fsSL --max-time 10 "https://$HOST/.well-known/assetlinks.json" 2>/dev/null | cmp -s - .well-known/assetlinks.json; then echo "The website is up."; exit 0; fi
  sleep 10
done
echo "::warning title=Quest app::https://$HOST/ is not up yet. The app is built, but it only opens once the website works: check Settings, Pages."
