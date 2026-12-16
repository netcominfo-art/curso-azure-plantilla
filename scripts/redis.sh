#!/usr/bin/env bash
# Abre redis-cli contra el Azure Managed Redis compartido, con tu usuario de Entra ID (TLS, puerto 10000).
# Usuario = tu identificador de Entra ID; contraseña = un token que caduca (unos 60 min).
# Usa SIEMPRE claves que empiecen por tu prefijo: alumnoNN:
# Uso: ./scripts/redis.sh                       (sesión interactiva; sal con exit)
#      ./scripts/redis.sh GET alumnoNN:clave    (un comando y salir)
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/datos-curso.env
: "${ALUMNO:?Falta ALUMNO: ejecuta source curso.env}"
[ -n "${REDIS_HOST:-}" ] || { echo "ERROR: REDIS_HOST vacío. Ejecuta ./scripts/actualizar-curso.sh o avisa al formador."; exit 1; }
OID="$(az ad signed-in-user show --query id -o tsv)"
TOKEN="$(az account get-access-token --scope https://redis.azure.com/.default --query accessToken -o tsv)"
if [ -t 0 ]; then TTY=-it; else TTY=-i; fi
docker run --rm $TTY -v /etc/ssl/certs:/etc/ssl/certs:ro \
  redis:7-alpine redis-cli -h "$REDIS_HOST" -p 10000 --tls --cacert /etc/ssl/certs/ca-certificates.crt \
  --user "$OID" --pass "$TOKEN" --no-auth-warning "$@"
