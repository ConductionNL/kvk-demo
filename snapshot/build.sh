#!/bin/sh
# SPDX-FileCopyrightText: 2026 Conduction B.V.
# SPDX-License-Identifier: EUPL-1.2
#
# Installs the demo once and writes the result to snapshot/out: the database
# as SQL and the Nextcloud config, data directory and .htaccess. None of it
# depends on the CPU architecture, so one snapshot feeds amd64 and arm64.
#
# Builds the image's `apps` stage as kvk-demo-apps first, unless an image of
# that name is there already (CI builds it with a layer cache).
set -eu

cd "$(dirname "$0")/.."
out=snapshot/out
password='KVK-demo-2026!'
pg=
nc=
# KEEP=1 leaves the containers running after a failure, to look inside.
cleanup() {
    if [ $? -ne 0 ] && [ "${KEEP:-}" = 1 ]; then
        echo "Kept: pg=$pg nc=$nc" >&2
        return
    fi
    docker rm -f $pg $nc >/dev/null 2>&1 || true
}
trap cleanup EXIT

if ! docker image inspect kvk-demo-apps >/dev/null 2>&1; then
    docker build --target apps -t kvk-demo-apps .
fi

pg=$(docker run -d -e POSTGRES_DB=nextcloud -e POSTGRES_USER=nextcloud \
    -e POSTGRES_PASSWORD=kvk-demo postgres:17-alpine)
until docker exec "$pg" pg_isready -q -h localhost -U nextcloud -d nextcloud; do sleep 1; done

nc=$(docker create --network "container:$pg" --entrypoint sleep kvk-demo-apps infinity)
docker cp snapshot/seed.sh "$nc":/seed.sh
docker cp snapshot/logos "$nc":/kvk-logos
docker start "$nc" >/dev/null
docker exec "$nc" /seed.sh "$password"
occ() { docker exec -u www-data "$nc" php occ "$@"; }

# Web Push keys are encrypted with the instance secret; the notifications app
# makes new ones in each container.
occ config:app:delete notifications webpush_vapid_pubkey
occ config:app:delete notifications webpush_vapid_privkey
# OpenRegister's tenant keys, which hold its audit chain key, are encrypted
# with the instance secret too. Without them OpenRegister starts a new chain.
occ config:app:delete openregister audit_chain_keyed_from
# Decidiq's voter token secret is encrypted with the instance secret too; Decidiq
# makes a new one on first use.
occ config:app:delete decidiq voter_token_secret
docker exec "$pg" psql -q -U nextcloud -d nextcloud -c 'DELETE FROM oc_openregister_tenant_keys'
occ config:system:set dbhost --value=db

rm -rf "$out"
mkdir -p "$out"
docker cp "$nc":/usr/src/nextcloud/config/config.php "$out/config.php"
docker cp "$nc":/usr/src/nextcloud/data "$out/data"
rm -f "$out/data/nextcloud.log"
docker cp "$nc":/usr/src/nextcloud/.htaccess "$out/.htaccess"
{
    docker exec "$pg" pg_dumpall -U nextcloud --roles-only | grep -vx 'CREATE ROLE nextcloud;'
    docker exec "$pg" pg_dump -U nextcloud --create nextcloud
} > "$out/db.sql"

if grep -q 'Encryption\$' "$out/db.sql"; then
    echo "The snapshot holds values encrypted with the instance secret." >&2
    grep -n 'Encryption\$' "$out/db.sql" | cut -c1-200 | head >&2
    exit 1
fi
echo "Snapshot written to $out."
