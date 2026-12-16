#!/usr/bin/env bash
# Patrón cache-aside con tus datos: busca la lista de items en Redis; si no está (MISS),
# la lee de PostgreSQL y la guarda en Redis con caducidad. Si está (HIT), la sirve desde Redis.
# Uso: ./scripts/cache-aside.sh [segundos de caducidad, por defecto 60]
set -euo pipefail
cd "$(dirname "$0")/.."
: "${ALUMNO:?Falta ALUMNO: ejecuta source curso.env}"
CLAVE="$ALUMNO:items"
TTL_SEG="${1:-60}"
INICIO=$(date +%s%N)
VALOR="$(./scripts/redis.sh --raw GET "$CLAVE" </dev/null)"
if [ -z "$VALOR" ]; then
  ORIGEN="MISS → PostgreSQL"
  VALOR="$(./scripts/psql.sh -At -c "select coalesce(json_agg(i order by i.id), '[]') from items i;" </dev/null)"
  ./scripts/redis.sh SET "$CLAVE" "$VALOR" EX "$TTL_SEG" </dev/null >/dev/null
else
  ORIGEN="HIT  → Redis"
fi
FIN=$(date +%s%N)
QUEDA="$(./scripts/redis.sh TTL "$CLAVE" </dev/null)"
echo "$ORIGEN | clave $CLAVE | $(( (FIN-INICIO)/1000000 )) ms (incluye pedir el token y arrancar el contenedor) | caduca en $QUEDA s"
echo "$VALOR" | cut -c1-120
