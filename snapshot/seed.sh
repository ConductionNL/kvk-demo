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
occ app:enable calendar
occ app:disable firstrunwizard
# Launchpad is the start page; Nextcloud's own Dashboard would be a second one.
occ app:disable dashboard
# Mail, for the Mail tab and the Postbus widget. The stack has no mail server,
# so there are no mailboxes: a colleague adds their own account. Mail comes
# from the app store; a build that cannot reach it goes on without Mail.
occ app:install mail || occ app:install mail || echo "Mail could not be installed from the app store; the demo goes on without it." >&2
# Talk and Contacts, two of the eleven apps of board kvk/AppMenu, the same way.
for app in spreed contacts; do
    occ app:install "$app" || occ app:install "$app" || echo "$app could not be installed from the app store; the demo goes on without it." >&2
done
occ background:cron

# A new account starts with the demo's work instructions in Werkinstructies, not
# with Nextcloud's sample files, so "Recente bestanden" shows KVK documents.
# Set before the example set makes the accounts: a home folder is filled once.
occ config:system:set skeletondirectory --value=/opt/kvk-demo/skeleton
occ config:system:set templatedirectory --value=''

# People pickers and the colleague finder list the colleagues of your own
# groups. The staff share kvk-medewerkers; the service accounts (admin,
# openregister) are in none of the staff's groups, so they are not offered.
occ config:app:set core shareapi_restrict_user_enumeration_to_group --value=yes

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
# ship organisation logos, so the instance uploads them. The kvk set draws the
# full wordmark at the start of its white top bar (layout workplace_bar_logo
# "wordmark", board kvk/Header) and on the white login panel: the coloured
# logo goes in both places. The organisation's name is the small line over
# the app's name in the bar.
occ theming:config logo /kvk-logos/logo.svg
occ theming:config logoheader /kvk-logos/logo.svg
occ theming:config favicon /kvk-logos/emblem.svg
occ theming:config name "Kamer van Koophandel"
occ theming:config slogan "Demo-omgeving, alle gegevens zijn verzonnen"
occ theming:config url "https://github.com/ConductionNL/kvk-demo"

# The top bar and the apps menu of boards kvk/Header and kvk/AppMenu, for
# everyone who has not chosen their own: five pinned apps as text tabs, one
# "Apps" section with each app's purpose, the KVK systems as external apps,
# and no create row (the boards draw the create button in the bar only).
occ config:app:set thematiq menu.pinned --value='["launchpad","dossiq","pipelinq","calendar","mail"]'
occ config:app:set thematiq menu.showCreateRow --value=false
# The pins as text tabs (icon and name), as board kvk/Header draws them.
occ config:app:set thematiq menu.topBarTitles --value=true
# Nextcloud's own apps the boards do not list stay out of the menu for everyone
# (an administrator still reaches them by address).
occ config:app:set thematiq menu.hidden --value='["photos","activity","openregister","richdocuments","office"]'
# Eleven apps fit above the fold, so the menu needs no "Meer" toggle.
occ config:app:set thematiq menu.rowsAboveFold --value=3
# Users keep the five admin pins and may add their own (up to five) or hide
# extra apps; ignored by a thematiq without the option.
occ config:app:set thematiq menu.personalPolicy --value='{"pinned":"additive","hidden":"additive"}'
occ config:app:set thematiq app_menu_config --value='{
  "groups": [{"title": {"nl": "Apps", "en": "Apps"}, "apps": [
    {"id": "launchpad", "title": {"nl": "Intranet", "en": "Intranet"}, "description": {"nl": "nieuws en mijn werk", "en": "news and my work"}},
    {"id": "dossiq", "description": {"nl": "zaken Handelsregister", "en": "Business Register cases"}},
    {"id": "pipelinq", "description": {"nl": "klantcontact KCC", "en": "customer contact centre"}},
    {"id": "files", "description": {"nl": "documenten en dossiers", "en": "documents and files"}},
    {"id": "calendar", "description": {"nl": "afspraken en spreekuren", "en": "appointments and office hours"}},
    {"id": "mail", "description": {"nl": "postbus Handelsregister", "en": "Business Register mailbox"}},
    {"id": "spreed", "description": {"nl": "overleg met je team", "en": "talk with your team"}},
    {"id": "learniq", "title": {"nl": "Werkinstructies", "en": "Work instructions"}, "description": {"nl": "learniq, procedures", "en": "learniq, procedures"}},
    {"id": "decidiq", "title": {"nl": "Besluiten", "en": "Decisions"}, "description": {"nl": "decidiq, weigeringen", "en": "decidiq, refusals"}},
    {"id": "thematiq", "title": {"nl": "Thema", "en": "Theme"}, "description": {"nl": "thematiq, huisstijl", "en": "thematiq, house style"}},
    {"id": "contacts", "description": {"nl": "collega'"'"'s en kantoren", "en": "colleagues and offices"}}
  ]}],
  "external_title": {"nl": "KVK-systemen", "en": "KVK systems"},
  "hint": {"nl": "Sleep een app naar de bovenbalk om hem vast te zetten", "en": "Drag an app to the top bar to pin it"},
  "manage_label": {"nl": "Appmenu instellen", "en": "Set up the apps menu"}
}'
occ config:app:set thematiq menu.externalApps --value='[
  {"id": "handelsregister", "title": "Handelsregister", "payoff": "HR-kernregistratie", "url": "https://www.kvk.nl/zoeken/", "icon": {"library": "building"}, "visible": true, "order": 0},
  {"id": "mijn-kvk", "title": "Mijn KVK", "payoff": "de klantomgeving", "url": "https://mijn.kvk.nl/", "icon": {"library": "people"}, "visible": true, "order": 1},
  {"id": "ubo-register", "title": "UBO-register", "payoff": "belanghebbenden", "url": "https://www.kvk.nl/ubo/", "icon": {"library": "key"}, "visible": true, "order": 2},
  {"id": "deponeringen", "title": "Deponeringen", "payoff": "jaarrekeningen", "url": "https://www.kvk.nl/deponeren/", "icon": {"library": "book"}, "visible": true, "order": 3}
]'

# The case types: objections and appeals, and the three Handelsregister packages.
occ dossiq:package:install bezwaar-beroep handelsregister-inschrijving handelsregister-mutaties handelsregister-kwaliteit

# The kvk example set: staff accounts and groups from the cast, the mock BRP
# and KVK registers, the cases and the customer contacts. First a dry run that
# validates every object, then the install. --daily keeps its dates relative
# to the day the demo is viewed.
OC_PASS="$password" occ openregister:example-set:install kvk --check --password-from-env
OC_PASS="$password" occ openregister:example-set:install kvk --password-from-env --daily

# The apps menu's first-run tour is marked seen for every account the set made,
# at the installed thematiq version, so it never covers the menu in the demo.
thematiq_version=$(occ config:app:get thematiq installed_version)
occ user:list --output=json | php -r 'foreach (array_keys(json_decode(stream_get_contents(STDIN), true)) as $uid) { echo $uid, "\n"; }' \
    | while read -r uid; do
        occ user:setting "$uid" thematiq apps_menu_walkthrough_seen_version "$thematiq_version" </dev/null
    done

# Three unread notifications for Sanne, so the bell in the top bar carries its
# badge as board kvk/Header draws it. Through the notifications app's admin
# command; a release without it leaves the bell empty, the seed goes on.
for msg in \
    "Nieuwe zaak in de werkvoorraad: HR-2026-0411 Inschrijving Zonnepark Rijnvelden B.V." \
    "Termijn HR-2026-0380 verloopt over 3 dagen" \
    "Esmée Vos (KCC) vraagt je terug te bellen over HR-2026-0412"; do
    occ notification:generate sanne.verhoeven "$msg" </dev/null \
        || echo "Could not notify sanne.verhoeven; the bell stays empty." >&2
done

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

# The steps below go through the apps' own APIs, as an administrator, on a web
# server that lives for this seed only.
setpriv --reuid=www-data --regid=www-data --init-groups php -S 127.0.0.1:8099 -t /usr/src/nextcloud >/tmp/php-server.log 2>&1 &
server=$!
base=http://127.0.0.1:8099/index.php
api() { curl -sS --fail-with-body -u admin:admin -H 'OCS-APIRequest: true' -H 'Content-Type: application/json' "$@"; }
tries=0
until curl -fs http://127.0.0.1:8099/status.php >/dev/null; do
    tries=$((tries + 1)); [ "$tries" -lt 30 ] || { cat /tmp/php-server.log >&2; exit 1; }; sleep 1
done

# Nextcloud fills a home folder from the skeleton at the first sign-in. Sign
# every colleague of the cast in once, over WebDAV, so the work instructions are
# in Werkinstructies before anyone opens the demo and "Recente bestanden"
# (recommendations: recently changed files) is not empty on the first visit.
php -r 'foreach (json_decode(file_get_contents("custom_apps/openregister/lib/Settings/example-sets/kvk.json"), true)["cast"]["people"] as $p) { if (isset($p["uid"]) === true) { echo $p["uid"], "\n"; } }' \
    | while read -r uid; do
        curl -sS -o /dev/null --fail -u "$uid:$password" -X PROPFIND -H 'Depth: 0' "http://127.0.0.1:8099/remote.php/dav/files/$uid/" \
            || echo "Could not sign $uid in once; their home is filled at their first sign-in instead." >&2
    done

# Only the KvK case types. Dossiq also installs its automatic packages and its
# register's own demo types (municipal procedures, the English demo caseload)
# on every instance. They do not belong in a KVK stack, so every case type the
# four packages above do not ship is purged, with the cases of those types.
# What stays: the case types in the packages' case-type.json, by id or identifier.
packages="bezwaar-beroep handelsregister-inschrijving handelsregister-mutaties handelsregister-kwaliteit"
php -r 'foreach (array_slice($argv, 1) as $p) { foreach (json_decode(file_get_contents("custom_apps/dossiq/lib/Settings/packages/$p/case-type.json"), true)["caseType"] as $t) { echo $t["id"], "\n", $t["identifier"], "\n"; } }' \
    $packages > /tmp/keep-case-types
# Every object of one schema, one JSON listing per line.
listing() {
    page=1
    while :; do
        rows=$(api "$base/apps/openregister/api/objects/dossiq/$1?_limit=200&_page=$page")
        echo "$rows" | php -r 'exit(count(json_decode(stream_get_contents(STDIN), true)["results"] ?? []) > 0 ? 0 : 1);' || break
        echo "$rows" | php -r 'echo json_encode(json_decode(stream_get_contents(STDIN), true)["results"]), "\n";'
        page=$((page + 1))
        [ "$page" -le 50 ] || { echo "More than 50 pages of $1." >&2; exit 1; }
    done
}
listing caseType > /tmp/case-types.jsonl
listing case > /tmp/cases.jsonl
# Prints "type <uuid>" for each case type not kept and "case <uuid>" for each case of those types.
cat > /tmp/prune.php <<'PHP'
<?php
$keep = array_flip(file($argv[1], FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES));
$rows = static fn (string $file): array => array_merge([], ...array_map(static fn (string $l): array => json_decode($l, true), file($file, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES)));
$id = static fn ($r): string => is_array($r) ? (string) ($r['id'] ?? $r['@self']['id'] ?? $r['uuid'] ?? '') : (string) $r;
$kept = [];
$drop = [];
foreach ($rows($argv[2]) as $type) {
    if (isset($keep[$id($type)]) || isset($keep[(string) ($type['identifier'] ?? '')])) {
        $kept[$id($type)] = true;
    } else {
        $drop[] = 'type ' . $id($type);
    }
}
if (count($kept) < 23) {
    fwrite(STDERR, 'Only ' . count($kept) . " KvK case types found; nothing purged.\n");
    exit(1);
}
foreach ($rows($argv[3]) as $case) {
    $type = $id($case['caseType'] ?? '');
    if ($type !== '' && isset($kept[$type]) === false) {
        $drop[] = 'case ' . $id($case);
    }
}
fwrite(STDERR, count($kept) . ' case types kept, ' . count($drop) . " case types and cases purged.\n");
echo implode("\n", array_filter($drop, static fn (string $line): bool => preg_match('/^(type|case) \S+$/', $line) === 1)), "\n";
PHP
php /tmp/prune.php /tmp/keep-case-types /tmp/case-types.jsonl /tmp/cases.jsonl > /tmp/purge
# Dossiq deletes a case type only when it is a draft that no case uses
# (CaseTypeDeleteGuard, which then takes its status types along): the cases
# go first, then each case type is set back to draft and purged.
cases=$(sed -n 's/^case //p' /tmp/purge)
types=$(sed -n 's/^type //p' /tmp/purge)
if [ -n "$cases" ]; then
    # shellcheck disable=SC2086
    occ openregister:objects:purge --force --apply $cases
fi
for type in $types; do
    api -X PATCH "$base/apps/openregister/api/objects/dossiq/caseType/$type" -d '{"isDraft": true}' >/dev/null
done
if [ -n "$types" ]; then
    # shellcheck disable=SC2086
    occ openregister:objects:purge --force --apply $types
fi

# The intranet news of board LpStart, for every colleague.
# Launchpad needs a "Show until": a year, so the image's news stays up.
show_until=$(date -u -d '+1 year' +%Y-%m-%dT00:00:00Z)
announce() {
    response=$(api -X POST "$base/apps/launchpad/api/announcements" -d "$(php -r 'echo json_encode(["kind" => "news", "category" => $argv[1], "title" => $argv[2], "body" => $argv[3], "targetGroups" => ["kvk-medewerkers"], "publishAt" => $argv[4], "expiresAt" => $argv[5]]);' "$@" "$show_until")") \
        || { echo "Launchpad refused the news item \"$2\": $response" >&2; exit 1; }
    uuid=$(echo "$response" | php -r 'echo json_decode(stream_get_contents(STDIN), true)["uuid"] ?? "";')
    [ -n "$uuid" ] || { echo "Launchpad did not take the news item: $2" >&2; exit 1; }
    api -X POST "$base/apps/launchpad/api/announcements/$uuid/publish" >/dev/null
}
announce Facilitair "Balie Utrecht op zaterdag 5 december open" \
    "Extra afspraken voor starters die per 1 januari beginnen. Wie wil meedraaien meldt zich bij Ruud." \
    "$(date -u -d '-3 days' +%Y-%m-%dT09:00:00Z)"
announce IT "Storing Mijn KVK verholpen" \
    "Opgaven van zondagmiddag zijn alsnog binnengekomen en staan in de werkvoorraad met de oorspronkelijke ontvangstdatum." \
    "$(date -u -d '-1 day' +%Y-%m-%dT16:20:00Z)"
announce Handelsregister "Nieuwe werkinstructie UBO-opgave vanaf 1 december" \
    "Een opgave zonder aanvulling gaat na de termijn naar de Minister van Financiën. De stappen en de brieven zijn aangepast." \
    "$(date -u +%Y-%m-%dT07:15:00Z)"

kill "$server"

# Keycloak runs on plain http on localhost. The provider itself is registered
# on the first start: user_oidc encrypts its client secret with the instance secret.
occ config:app:set user_oidc allow_insecure_http --value=1 --type=boolean --lazy

occ maintenance:update:htaccess
