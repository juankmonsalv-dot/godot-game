#!/usr/bin/env bash
# Puts the Android signing key at $GODOT_ANDROID_KEYSTORE_RELEASE_PATH. Used by app.yml.
#
# Android refuses to update an app signed with another key, so the key must survive between
# builds, and the repository is public, so it cannot be committed. It lives in a draft release
# (only people with write access see drafts). The first publishing build creates it.
# Pull requests ($PUBLISH != true) sign with a throwaway key.
set -euo pipefail

title="android-signing-key (no borrar)"
key="$GODOT_ANDROID_KEYSTORE_RELEASE_PATH"
releases="repos/$GITHUB_REPOSITORY/releases"

new_key() {
	keytool -genkeypair -keystore "$key" -alias "$GODOT_ANDROID_KEYSTORE_RELEASE_USER" \
		-storepass "$GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD" -keyalg RSA -keysize 2048 \
		-validity 10000 -dname "CN=Proyecto Oleada" 2> /dev/null
}

if [ "${PUBLISH:-false}" != true ]; then
	new_key
	exit
fi

draft=$(gh api "$releases?per_page=100" --jq ".[] | select(.draft and .name == \"$title\") | .id")
if [ -n "$draft" ]; then
	asset=$(gh api "$releases/$draft/assets" --jq '.[0].id')
	gh api -H "Accept: application/octet-stream" "$releases/assets/$asset" > "$key"
	keytool -list -keystore "$key" -storepass "$GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD" > /dev/null
	echo "Signing key: reused"
else
	new_key
	draft=$(gh api "$releases" -f tag_name=android-signing-key -f name="$title" -F draft=true \
		-f body="Clave con la que se firma la app de Android. Si se borra, habrá que desinstalar la app para actualizarla." --jq .id)
	curl -fsS -H "Authorization: Bearer $GH_TOKEN" -H "Content-Type: application/octet-stream" \
		--data-binary "@$key" "https://uploads.github.com/$releases/$draft/assets?name=oleada.keystore" > /dev/null
	echo "Signing key: created"
fi
