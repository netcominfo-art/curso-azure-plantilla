#!/usr/bin/env bash
# Trae a tu Codespace las guías y los archivos nuevos del curso desde la plantilla pública.
# Actualiza: labs/, recuperacion/, scripts/, k8s/ y sql/ (si existen en la plantilla) y el valor de FQDN.
# NO toca: curso.env (salvo la línea FQDN), api/, front/, los archivos que hayas creado tú ni tu historial de Git.
# Si cambiaste un archivo que el curso actualiza, guarda tu versión como <nombre>.mio-<fecha>.<ext>.
# Uso: ./scripts/actualizar-curso.sh
set -euo pipefail
cd "$(dirname "$0")/.."

PLANTILLA="${PLANTILLA:-cholung/curso-azure-plantilla}"
RAMA="${RAMA:-main}"
URL="${URL_PLANTILLA:-https://codeload.github.com/$PLANTILLA/tar.gz/refs/heads/$RAMA}"
CARPETAS="labs recuperacion scripts k8s sql"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "Descargando la plantilla $PLANTILLA ($RAMA)..."
if ! curl -fsSL "$URL" | tar -xz -C "$TMP" --strip-components=1; then
  echo "ERROR: no se ha podido descargar la plantilla. Avisa al formador."; exit 1
fi

FECHA="$(date +%d%H%M)"
# Huellas de los archivos que ha instalado el curso: si tu archivo coincide con una, no lo has tocado tú.
SUMAS=".curso-sumas"
touch "$SUMAS"
RAIZ="$(git rev-list --max-parents=0 HEAD 2>/dev/null | tail -1 || true)"
es_del_curso() {
  local h; h="$(sha256sum < "$1" | cut -c1-64)"
  grep -q "^$h  $1\$" "$SUMAS" && return 0
  # Igual que en la plantilla original (primer commit de tu repositorio)
  [ -n "$RAIZ" ] && git show "$RAIZ:$1" 2>/dev/null | cmp -s - "$1" && return 0
  return 1
}
# Copia una carpeta de la plantilla. Si un archivo tuyo es distinto del nuevo,
# antes de reemplazarlo guarda tu versión como <nombre>.mio-<fecha>.<ext>.
copiar_con_respaldo() {
  local carpeta="$1" excluir="${2:-}"
  ( cd "$TMP/$carpeta" && find . -type f ) | while IFS= read -r f; do
    f="${f#./}"
    [ -n "$excluir" ] && [ "$f" = "$excluir" ] && continue
    local src="$TMP/$carpeta/$f" dst="$carpeta/$f"
    mkdir -p "$(dirname "$dst")"
    if [ -f "$dst" ] && ! cmp -s "$src" "$dst" && ! es_del_curso "$dst"; then
      local nombre="${dst##*/}" bak
      if [[ "$nombre" == *.* ]]; then bak="${dst%.*}.mio-$FECHA.${dst##*.}"; else bak="$dst.mio-$FECHA"; fi
      cp -p "$dst" "$bak"
      echo "GUARDADO tu versión de $dst en $bak"
    fi
    cp "$src" "$dst"
    echo "$(sha256sum < "$dst" | cut -c1-64)  $dst" >> "$SUMAS"
  done
}

for c in $CARPETAS; do
  [ -d "$TMP/$c" ] || continue
  mkdir -p "$c"
  # El propio script se copia al final, para no reescribirlo mientras se ejecuta.
  if [ "$c" = scripts ]; then
    copiar_con_respaldo scripts actualizar-curso.sh
    chmod +x scripts/*.sh
  elif [ "$c" = k8s ]; then
    # Tus manifiestos ya rellenados no se sobrescriben: solo se añaden los archivos nuevos.
    cp -r --update=none "$TMP/k8s"/. k8s/ 2>/dev/null || cp -rn "$TMP/k8s"/. k8s/
  else
    copiar_con_respaldo "$c"
  fi
  echo "OK     $c/"
done

# FQDN del Ingress del curso: lo publica el formador en clase.env de la plantilla.
if [ -f "$TMP/clase.env" ] && [ -f curso.env ]; then
  NUEVO_FQDN="$(grep -E '^export FQDN=' "$TMP/clase.env" | cut -d= -f2- || true)"
  if [ -n "$NUEVO_FQDN" ]; then
    sed -i "s|^export FQDN=.*|export FQDN=$NUEVO_FQDN|" curso.env
    echo "OK     FQDN=$NUEVO_FQDN en curso.env (ejecuta: source curso.env)"
  fi
fi

# Asegura que .gitignore ignora los archivos que no deben subirse (se añaden solo si faltan).
touch .gitignore
[ -n "$(tail -c1 .gitignore)" ] && echo >> .gitignore
for l in curso.env .env .curso-sumas; do grep -qxF "$l" .gitignore || echo "$l" >> .gitignore; done
echo "CURSO ACTUALIZADO. Revisa qué ha cambiado con: git status"
# Último paso: sustituir este script con mv (archivo nuevo), seguro aunque se esté ejecutando.
if [ -f "$TMP/scripts/actualizar-curso.sh" ]; then
  cp "$TMP/scripts/actualizar-curso.sh" scripts/.actualizar-nuevo.sh
  chmod +x scripts/.actualizar-nuevo.sh
  mv -f scripts/.actualizar-nuevo.sh scripts/actualizar-curso.sh
fi
