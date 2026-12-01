# SPDX-FileCopyrightText: 2026 Conduction B.V.
# SPDX-License-Identifier: EUPL-1.2
#
# Nextcloud with thematiq, launchpad, OpenRegister, Dossiq and Pipelinq in the
# KVK house style, installed and seeded at build time so the demo starts in
# seconds. Run snapshot/build.sh first: it installs the demo once from the
# `apps` stage and writes the result to snapshot/out.
#
#   docker build --target db -t ghcr.io/conductionnl/kvk-demo-db .
#   docker build -t ghcr.io/conductionnl/kvk-demo .
#
# Every app is pinned. A ref that starts with v is a release package; any other
# ref is a commit, built from source in the `build` stage. That carries a
# merged change into the demo before the app's next release. thematiq and
# launchpad are pinned to a release; THEMATIQ_REF or LAUNCHPAD_REF builds a
# commit or branch instead (the Image workflow's pins, for a measurement).

ARG NEXTCLOUD_VERSION=34.0.6-apache

FROM --platform=$BUILDPLATFORM node:22-bookworm-slim AS node
FROM --platform=$BUILDPLATFORM composer:2 AS composer

# Builds the apps pinned to a commit: PHP and composer from the Nextcloud
# image's own PHP, Node 22 with npm 11 as the apps' engines ask. What it makes
# is the same on every CPU, so it runs once, on the platform of the builder.
FROM --platform=$BUILDPLATFORM nextcloud:${NEXTCLOUD_VERSION} AS build

ARG OPENREGISTER_REF=e62d5c21a6204ecdb8729e2a9571b5065a918e3c
ARG DOSSIQ_REF=e22046ab11373a876c7f172440ecf11cdf475c08
ARG PIPELINQ_REF=b9524eadf1fdc0f019af15ed032e0aa73133428b
# 20261201071538 or later: thematiq no longer loads its vendor/ at runtime, so Mail can run next to it.
ARG THEMATIQ_VERSION=1.2.55-unstable.20261201071538
ARG LAUNCHPAD_VERSION=1.1.29-unstable.20261130102838
# thematiq development at #2461: the apps menu personal policy (#2458, #2460, #2461) on top of the login widget grid (#2432, #2433, #2436).
ARG THEMATIQ_REF=c1fd3478566431c76a540408cb02a741bab473b3
ARG LAUNCHPAD_REF=a515f775b09ad7ff98979cf50030f55fa99dbfa6
# Werkinstructies (learniq) and Besluiten (decidiq): two tiles of board kvk/AppMenu.
ARG LEARNIQ_REF=46933473b338d5a51f8860dd9dc95ae62a701679
ARG DECIDIQ_REF=1b169b0b1e97b552f077d6518b0822e2693f7b34

COPY --from=composer /usr/bin/composer /usr/local/bin/composer
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
COPY --chmod=0755 image/build-app.sh /build-app.sh

RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends git unzip patch python3 make g++; \
    rm -rf /var/lib/apt/lists/*; \
    ln -s /usr/local/lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm; \
    ln -s /usr/local/lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx; \
    npm install -g npm@11; \
    node --version; npm --version; composer --version

ENV COMPOSER_ALLOW_SUPERUSER=1
# One app at a time: three webpack builds side by side do not fit a CI runner.
RUN --mount=type=secret,id=github_token /build-app.sh openregister "$OPENREGISTER_REF"
RUN --mount=type=secret,id=github_token /build-app.sh dossiq "$DOSSIQ_REF"
RUN --mount=type=secret,id=github_token /build-app.sh pipelinq "$PIPELINQ_REF"
RUN --mount=type=secret,id=github_token /build-app.sh thematiq "${THEMATIQ_REF:-v$THEMATIQ_VERSION}"
RUN --mount=type=secret,id=github_token /build-app.sh launchpad "${LAUNCHPAD_REF:-v$LAUNCHPAD_VERSION}"
RUN --mount=type=secret,id=github_token /build-app.sh learniq "$LEARNIQ_REF"
RUN --mount=type=secret,id=github_token /build-app.sh decidiq "$DECIDIQ_REF"

FROM nextcloud:${NEXTCLOUD_VERSION} AS apps

ARG USER_OIDC_VERSION=8.13.0
# Agenda is pinned in the top bar (board kvk/Header) and holds the balie appointments.
ARG CALENDAR_VERSION=6.7.0

RUN set -eux; \
    cd /usr/src/nextcloud/custom_apps; \
    curl -fsSL "https://github.com/nextcloud-releases/user_oidc/releases/download/v${USER_OIDC_VERSION}/user_oidc-v${USER_OIDC_VERSION}.tar.gz" | tar -xz; \
    curl -fsSL "https://github.com/nextcloud-releases/calendar/releases/download/v${CALENDAR_VERSION}/calendar-v${CALENDAR_VERSION}.tar.gz" | tar -xz; \
    test -f user_oidc/appinfo/info.xml; \
    test -f calendar/appinfo/info.xml

# Mail, Talk and Contacts of board kvk/AppMenu, from the app store at their
# newest release for this Nextcloud. They must be in the image: the snapshot
# keeps the database, not apps the seed would install.
ARG NEXTCLOUD_VERSION
COPY image/appstore-apps.sh /appstore-apps.sh
RUN /appstore-apps.sh "${NEXTCLOUD_VERSION%%-*}" mail spreed contacts

COPY --from=build /usr/src/nextcloud/custom_apps/thematiq /usr/src/nextcloud/custom_apps/thematiq
COPY --from=build /usr/src/nextcloud/custom_apps/launchpad /usr/src/nextcloud/custom_apps/launchpad
COPY --from=build /usr/src/nextcloud/custom_apps/openregister /usr/src/nextcloud/custom_apps/openregister
COPY --from=build /usr/src/nextcloud/custom_apps/dossiq /usr/src/nextcloud/custom_apps/dossiq
COPY --from=build /usr/src/nextcloud/custom_apps/pipelinq /usr/src/nextcloud/custom_apps/pipelinq
COPY --from=build /usr/src/nextcloud/custom_apps/learniq /usr/src/nextcloud/custom_apps/learniq
COPY --from=build /usr/src/nextcloud/custom_apps/decidiq /usr/src/nextcloud/custom_apps/decidiq

RUN set -eux; \
    cd /usr/src/nextcloud/custom_apps; \
    test -f openregister/lib/Settings/example-sets/kvk.json; \
    test -f dossiq/lib/Settings/example-sets/kvk.json; \
    test -f pipelinq/lib/Settings/example-sets/kvk.json; \
    test -f thematiq/css/tokens/kvk.css; \
    test -f launchpad/data/templates/mijn-werkdag.json; \
    test -f launchpad/data/demo-seed/kvk-boards.json; \
    for package in bezwaar-beroep handelsregister-inschrijving handelsregister-mutaties handelsregister-kwaliteit; do \
        test -d "dossiq/lib/Settings/packages/$package"; \
    done; \
    chown -R www-data:www-data /usr/src/nextcloud/custom_apps; \
    chown www-data:www-data /usr/src/nextcloud/config /usr/src/nextcloud/data /usr/src/nextcloud/.htaccess; \
    sed -i 's#/var/www/html#/usr/src/nextcloud#' \
        /etc/apache2/sites-available/000-default.conf /var/spool/cron/crontabs/www-data; \
    sed -i 's#<VirtualHost \*:80>#<VirtualHost *:*>#' /etc/apache2/sites-available/000-default.conf

COPY image/apache.conf /etc/apache2/conf-enabled/kvk-demo.conf
COPY image/kvk-demo.config.php /usr/src/nextcloud/config/
# What a new account finds in its files: the demo's work instructions.
COPY --chown=www-data:www-data snapshot/skeleton/ /opt/kvk-demo/skeleton/
COPY --chmod=0755 image/entrypoint.sh /kvk-demo-entrypoint.sh

WORKDIR /usr/src/nextcloud
ENTRYPOINT ["/kvk-demo-entrypoint.sh"]
CMD ["apache2-foreground"]

LABEL org.opencontainers.image.source="https://github.com/ConductionNL/kvk-demo" \
      org.opencontainers.image.licenses="EUPL-1.2"

# The database with the demo restored into a data directory outside the
# image's volume, so a new container starts on it at once. Restoring per
# architecture keeps the data directory native to each platform.
FROM postgres:17-alpine AS db

ENV PGDATA=/var/lib/postgresql/seed

COPY snapshot/out/db.sql /tmp/db.sql
RUN set -eux; \
    install -d -o postgres -g postgres -m 0700 "$PGDATA"; \
    gosu postgres initdb --username=nextcloud --auth-local=trust --auth-host=scram-sha-256 >/dev/null; \
    echo 'host all all all scram-sha-256' >> "$PGDATA/pg_hba.conf"; \
    gosu postgres pg_ctl -w -o "-c listen_addresses=''" start; \
    gosu postgres psql -q -v ON_ERROR_STOP=1 -U nextcloud -d postgres -f /tmp/db.sql >/dev/null; \
    gosu postgres pg_ctl -w -m fast stop; \
    rm /tmp/db.sql

LABEL org.opencontainers.image.source="https://github.com/ConductionNL/kvk-demo" \
      org.opencontainers.image.description="Database of the KVK demo environment, with the demo loaded" \
      org.opencontainers.image.licenses="EUPL-1.2"

FROM apps AS nextcloud

COPY --chown=www-data:www-data snapshot/out/config.php /usr/src/nextcloud/config/config.php
COPY --chown=www-data:www-data snapshot/out/data/ /usr/src/nextcloud/data/
COPY --chown=www-data:www-data snapshot/out/.htaccess /usr/src/nextcloud/.htaccess
RUN rm /usr/src/nextcloud/config/CAN_INSTALL

LABEL org.opencontainers.image.description="Nextcloud demo environment for KVK (mock-up, fictional data), with Dossiq, Pipelinq, OpenRegister, launchpad and thematiq"
