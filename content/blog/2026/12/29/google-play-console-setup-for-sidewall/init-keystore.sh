#!/usr/bin/env sh
# One-time helper to create a personal Android release keystore and gitignored keystore.properties.
# Keep release.keystore backed up safely: Android requires the same key to install updates over
# an existing app without uninstalling it first.
set -eu

ROOT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$ROOT_DIR"

KEYSTORE_FILE="${1:-release.keystore}"
ALIAS="sidewall"

if [ -f "$KEYSTORE_FILE" ]; then
  echo "Keystore already exists at $KEYSTORE_FILE — refusing to overwrite." >&2
  exit 1
fi

PASS="$(python3 -c 'import secrets; print(secrets.token_urlsafe(24))')"

keytool -genkeypair -v \
  -keystore "$KEYSTORE_FILE" \
  -alias "$ALIAS" \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -storepass "$PASS" \
  -keypass "$PASS" \
  -dname "CN=Sidewall Personal Release, O=Sidewall"

cat > keystore.properties <<EOF
storeFile=$KEYSTORE_FILE
storePassword=$PASS
keyAlias=$ALIAS
keyPassword=$PASS
EOF

chmod 600 "$KEYSTORE_FILE" keystore.properties

echo ""
echo "==> Created gitignored $KEYSTORE_FILE and keystore.properties."
echo "    Build a signed, installable release APK anytime with:"
echo "      ./scripts/build-release.sh"
echo ""
echo "    To let GitHub Actions sign releases automatically, add these 4 repository secrets:"
echo "      ANDROID_KEYSTORE_BASE64   (output of: base64 < $KEYSTORE_FILE | tr -d '\\n')"
echo "      ANDROID_KEYSTORE_PASSWORD (value in keystore.properties)"
echo "      ANDROID_KEY_ALIAS         ($ALIAS)"
echo "      ANDROID_KEY_PASSWORD      (value in keystore.properties)"
