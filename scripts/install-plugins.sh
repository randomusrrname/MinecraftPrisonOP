#!/usr/bin/env bash
#
# Descarga los plugins de scripts/plugins.tsv a server/plugins/.
# También copia los jars que pongas en custom-plugins/.
#
# Uso:
#   ./scripts/install-plugins.sh
#   FORCE=true ./scripts/install-plugins.sh   # vuelve a bajar todo
#
set -euo pipefail

cd "$(dirname "$0")/.."
mkdir -p server/plugins

FORCE="${FORCE:-false}"

while IFS='|' read -r name version file url || [ -n "${name:-}" ]; do
  # Tolerar archivos guardados con CRLF en Windows.
  name="${name%$'\r'}"
  version="${version%$'\r'}"
  file="${file%$'\r'}"
  url="${url%$'\r'}"

  [ -z "$name" ] && continue
  case "$name" in \#*) continue ;; esac
  if [ -z "$file" ] || [ -z "$url" ]; then
    echo "error: línea inválida en scripts/plugins.tsv: $name" >&2
    exit 1
  fi

  dest="server/plugins/$file"
  if [ -f "$dest" ] && [ "$FORCE" != "true" ]; then
    echo "ok          $name $version"
    continue
  fi

  echo "descargando $name $version"
  rm -f "${dest}.part"
  curl -fL -sS --retry 3 --retry-delay 3 --connect-timeout 20 --max-time 600 \
    -o "${dest}.part" "$url"
  mv -f "${dest}.part" "$dest"

  if [ "$(head -c 2 "$dest")" != "PK" ]; then
    echo "error: $file no parece un jar (¿la URL devolvió HTML?)" >&2
    rm -f "$dest"
    exit 1
  fi
done < scripts/plugins.tsv

if compgen -G "custom-plugins/*.jar" > /dev/null; then
  echo "copiando plugins de custom-plugins/"
  cp -f custom-plugins/*.jar server/plugins/
fi

echo "plugins listos en server/plugins/"
