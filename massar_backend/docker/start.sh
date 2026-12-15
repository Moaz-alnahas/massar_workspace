#!/bin/sh
# Runs every time the container starts on Render (free plan has no shell,
# so migrations and the first data load happen here).
set -e
cd /app

php artisan config:cache
php artisan storage:link || true

# Safe to run on every boot: only new migrations are applied.
php artisan migrate --force

# First data load. Both are safe to re-run (they update, never duplicate).
# Set SEED_ON_BOOT=false in Render once the data is in.
if [ "${SEED_ON_BOOT:-false}" = "true" ]; then
  php artisan places:import-osm || echo "places:import-osm failed, continuing"
  php artisan db:seed --force
fi

# Creates/updates the admin account from ADMIN_EMAIL / ADMIN_PASSWORD.
# Note: this resets the admin password to ADMIN_PASSWORD on every start.
if [ -n "${ADMIN_PASSWORD:-}" ]; then
  php artisan db:seed --class=AdminSeeder --force
fi

exec php artisan serve --host=0.0.0.0 --port="${PORT:-10000}"
