#!/bin/sh
# Libredesk boot sequence on Fly.
#
# Mirrors upstream's docker-compose command, which is the supported path:
#   --install --idempotent-install --yes   create schema if absent, no-op if present
#   --upgrade --yes                        apply pending migrations
#   (then serve)
#
# --idempotent-install is what makes this safe to run on every single deploy:
# on an existing database it detects the schema and does nothing rather than
# refusing to boot or, worse, re-initialising. Both flags need --yes because
# they prompt interactively otherwise and would hang a Fly release.
#
# If a migration fails we exit non-zero on purpose. Fly then aborts the
# release and keeps the previous machine serving, which is what we want: a
# half-migrated chat inbox is worse than a briefly stale one.
set -eu

CONFIG=/libredesk/config.toml

echo "[chat] install (idempotent)..."
./libredesk --install --idempotent-install --yes --config "$CONFIG"

echo "[chat] upgrade..."
./libredesk --upgrade --yes --config "$CONFIG"

echo "[chat] starting server..."
exec ./libredesk --config "$CONFIG"
