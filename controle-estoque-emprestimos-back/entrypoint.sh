#!/bin/sh
set -e

echo "[entrypoint] aplicando migrations do Prisma..."
npx prisma migrate deploy --schema prisma/schema.prisma

echo "[entrypoint] iniciando a API..."
exec "$@"
