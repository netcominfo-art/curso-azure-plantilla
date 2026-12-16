#!/usr/bin/env bash
# Abre psql contra TU base de datos (db_alumnoNN) del PostgreSQL compartido, con tu usuario de Entra ID.
# No hay contraseña: se usa un token de Azure que caduca (unos 60 min). Si caduca, vuelve a ejecutar el script.
# psql se ejecuta en un contenedor (no hace falta instalarlo). La carpeta del repositorio se ve como /trabajo.
# Uso: ./scripts/psql.sh                      (sesión interactiva; sal con \q)
#      ./scripts/psql.sh -c "select now();"   (un comando y salir)
#      ./scripts/psql.sh -f sql/archivo.sql   (ejecutar un archivo del repositorio)
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/datos-curso.env
: "${ALUMNO:?Falta ALUMNO: ejecuta source curso.env}"
[ -n "${PG_HOST:-}" ] || { echo "ERROR: PG_HOST vacío. Ejecuta ./scripts/actualizar-curso.sh o avisa al formador."; exit 1; }
UPN="$(az ad signed-in-user show --query userPrincipalName -o tsv)"
TOKEN="$(az account get-access-token --resource-type oss-rdbms --query accessToken -o tsv)"
if [ -t 0 ]; then TTY=-it; else TTY=-i; fi
docker run --rm $TTY \
  -e PGHOST="$PG_HOST" -e PGPORT=5432 -e PGUSER="$UPN" -e PGDATABASE="db_$ALUMNO" \
  -e PGSSLMODE=require -e PGPASSWORD="$TOKEN" \
  -v "$PWD:/trabajo" -w /trabajo \
  postgres:17-alpine psql "$@"
