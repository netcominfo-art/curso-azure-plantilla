#!/usr/bin/env bash
# Rellena tus manifiestos de k8s/ con tus datos: dirección del registro, tu número de alumno, la dirección del curso
# y (tarde 4) la URL de tu Static Web App.
# Se puede ejecutar varias veces: solo cambia lo que aún no está rellenado.
# Uso: ./scripts/preparar-k8s.sh
set -euo pipefail
cd "$(dirname "$0")/.."
: "${ALUMNO:?Falta ALUMNO: ejecuta source curso.env}"
: "${ACR:?Falta ACR: ejecuta source curso.env}"
[ "$ALUMNO" != "alumnoNN" ] || { echo "ERROR: cambia alumnoNN por tu número en curso.env y ejecuta source curso.env"; exit 1; }
for f in k8s/*.yaml; do
  sed -i -e "s|ACR_LOGIN|$ACR.azurecr.io|g" -e "s|alumnoNN|$ALUMNO|g" "$f"
  if [ -n "${FQDN:-}" ]; then sed -i "s|FQDN_CURSO|$FQDN|g" "$f"; fi
  if [ -n "${SWA_URL:-}" ]; then sed -i "s|SWA_URL_CURSO|$SWA_URL|g" "$f"; fi
done
echo "Líneas con tus datos:"
grep -n -E "image:|host:|path: /alumno|CORS_ORIGIN:" k8s/*.yaml
if grep -q FQDN_CURSO k8s/*.yaml; then
  echo "AVISO: FQDN está vacío. Ejecuta ./scripts/actualizar-curso.sh, después source curso.env, y repite este script."
fi
if grep -q SWA_URL_CURSO k8s/*.yaml; then
  echo "AVISO: SWA_URL está vacía (solo hace falta en la tarde 4). Ejecuta el paso del laboratorio 7 que la carga y repite este script."
fi
