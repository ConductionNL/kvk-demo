#!/bin/sh
# SPDX-FileCopyrightText: 2026 Conduction B.V.
# SPDX-License-Identifier: EUPL-1.2
#
# Puts one ConductionNL app in custom_apps.
#
#   build-app.sh <app> <ref>
#
# A ref that starts with v is a release: its package is downloaded. Any other
# ref is a commit: the app is built from source the way the release workflow
# builds it (npm ci and npm run build, composer install without dev). That
# lets the demo carry a merged change before the app's next release.
set -eu

app=$1
ref=$2
cd /usr/src/nextcloud/custom_apps

case "$ref" in
v*)
    curl -fsSL --retry 3 "https://github.com/ConductionNL/$app/releases/download/$ref/$app-${ref#v}.tar.gz" | tar -xz
    ;;
*)
    mkdir "$app"
    curl -fsSL --retry 3 "https://codeload.github.com/ConductionNL/$app/tar.gz/$ref" \
        | tar -xz --strip-components=1 -C "$app"
    cd "$app"
    # Composer reads GitHub-hosted packages through the GitHub API, which
    # limits anonymous callers hard. CI hands its token in as a build secret.
    if [ -s /run/secrets/github_token ]; then
        COMPOSER_AUTH="{\"github-oauth\":{\"github.com\":\"$(cat /run/secrets/github_token)\"}}"
        export COMPOSER_AUTH
    fi
    # npm ci refuses a lock that a newer npm resolved differently; the
    # install then follows the lock as far as it can.
    npm ci --no-audit --no-fund || npm install --no-audit --no-fund
    NODE_OPTIONS=--max-old-space-size=6144 npm run build
    composer install --no-dev --no-interaction --optimize-autoloader --classmap-authoritative
    rm -rf node_modules .git tests docs website docusaurus coverage-report
    echo "$ref" > .built-from-commit
    ;;
esac

test -f "/usr/src/nextcloud/custom_apps/$app/appinfo/info.xml"
