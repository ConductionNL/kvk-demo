#!/bin/sh
# SPDX-FileCopyrightText: 2026 Conduction B.V.
# SPDX-License-Identifier: EUPL-1.2
#
# Installs Nextcloud and loads the KVK demo, once, for the snapshot. Runs as
# root in a container of the image's `apps` stage that shares the network
# namespace of a postgres container, so the database is on localhost.
#
#   seed.sh <demo password>
set -eu

password=$1
cd /usr/src/nextcloud
occ() { setpriv --reuid=www-data --regid=www-data --init-groups php occ "$@"; }

occ maintenance:install -n \
    --database=pgsql --database-host=localhost --database-name=nextcloud \
    --database-user=nextcloud --database-pass=kvk-demo \
    --admin-user=admin --admin-pass=admin \
    --data-dir=/usr/src/nextcloud/data

occ app:enable thematiq
occ app:enable launchpad
occ app:enable user_oidc
occ app:enable openregister
occ app:enable dossiq
occ app:enable pipelinq
occ app:disable firstrunwizard
occ background:cron

# Dutch by default; every user can switch to English in their personal settings.
occ config:system:set default_language --value=nl
occ config:system:set default_locale --value=nl_NL
occ config:system:set default_phone_region --value=NL
occ config:system:set defaultapp --value=launchpad

# The KVK token set, also applied to Nextcloud's own theming. It is another
# organisation's house style: thematiq applies it only after an administrator
# has confirmed in its admin settings that the organisation may use it. For
# this demo that confirmation was given by Ruben van der Linde on
# 30 Nov 2026: KVK gave permission to use its house style for a hackathon.
# The seed records it the way thematiq's admin page does.
occ config:app:set thematiq restricted_set_confirmations \
    --value="{\"kvk\":{\"uid\":\"admin\",\"at\":\"2026-11-30T14:37:00Z\"}}"
occ thematiq:theme:set kvk --sync-core
# The KVK logo, used with KVK's permission for a hackathon. Thematiq does not
# ship organisation logos, so the instance uploads them. The login page and
# the header sit on the dark KVK blue: the white variants go there.
occ theming:config logo /kvk-logos/logo-wit.svg
occ theming:config logoheader /kvk-logos/emblem-wit.svg
occ theming:config favicon /kvk-logos/emblem.svg
occ theming:config name "KVK"
occ theming:config slogan "Demo-omgeving, alle gegevens zijn verzonnen"
occ theming:config url "https://github.com/ConductionNL/kvk-demo"

# The case types: objections and appeals, and the three Handelsregister packages.
occ dossiq:package:install bezwaar-beroep handelsregister-inschrijving handelsregister-mutaties handelsregister-kwaliteit

# The kvk example set: staff accounts and groups from the cast, the mock BRP
# and KVK registers, the cases and the customer contacts. First a dry run that
# validates every object, then the install. --daily keeps its dates relative
# to the day the demo is viewed.
OC_PASS="$password" occ openregister:example-set:install kvk --check --password-from-env
OC_PASS="$password" occ openregister:example-set:install kvk --password-from-env --daily

# The set names the CRM groups in Pipelinq's app config: the KCC works the CRM,
# every colleague reads its parties and contact moments. Pipelinq's background
# job writes them into the register access; run it now so the snapshot has them.
job=$(occ background-job:list --class='OCA\Pipelinq\BackgroundJob\SyncRegisterAccessJob' --output=json \
    | php -r '$jobs = json_decode(stream_get_contents(STDIN), true); echo $jobs[0]["id"] ?? "";')
if [ -n "$job" ]; then
    occ background-job:execute "$job" --force-execute
else
    echo "Pipelinq's register access job is not registered; cron applies the CRM groups on the first start." >&2
fi

# Start pages. Every colleague gets the working day page; the team lead gets the
# team page once the launchpad release in use ships it.
occ launchpad:template:install mijn-werkdag --default
if occ launchpad:template:install --help | grep -q teamleider; then
    occ launchpad:template:install teamleider --group dossiq-coordinators
else
    echo "This launchpad release ships no teamleider template; the team lead starts on the working day page."
fi

# The role start pages of the story (boards kvk/LpStart, kvk/LpTeamLead): a
# group page for team registratie and the KCC, the team lead's own page, each
# the chosen start of the cast members it is for. Launchpad data, on the
# accounts the example set made above; it creates or changes none.
occ launchpad:demo:load --seed kvk-boards

# Keycloak runs on plain http on localhost. The provider itself is registered
# on the first start: user_oidc encrypts its client secret with the instance secret.
occ config:app:set user_oidc allow_insecure_http --value=1 --type=boolean --lazy

occ maintenance:update:htaccess
