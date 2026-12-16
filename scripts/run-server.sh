#!/usr/bin/env bash
#
# Arranca Paper con los flags de Aikar y, si STOP_AFTER_SECONDS > 0,
# avisa en el chat y manda "stop" antes de que termine el job de Actions.
#
# Uso local:
#   SERVER_MEMORY=4G ./scripts/run-server.sh
#   STOP_AFTER_SECONDS=3600 ./scripts/run-server.sh
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SERVER_DIR="$(cd "$SCRIPT_DIR/../server" && pwd)"
SETUP_FILE="$SCRIPT_DIR/prison-setup.txt"
cd "$SERVER_DIR"

MEMORY="${SERVER_MEMORY:-5G}"
STOP_AFTER_SECONDS="${STOP_AFTER_SECONDS:-0}"
JAVA_BIN="${JAVA_BIN:-java}"

[ -f paper.jar ] || { echo "error: falta server/paper.jar" >&2; exit 1; }

STOP_PID=""
READY_PID=""
SETUP_PID=""
cleanup() {
  if [ -n "$STOP_PID" ]; then
    kill "$STOP_PID" 2>/dev/null || true
  fi
  if [ -n "$READY_PID" ]; then
    kill "$READY_PID" 2>/dev/null || true
  fi
  if [ -n "$SETUP_PID" ]; then
    kill "$SETUP_PID" 2>/dev/null || true
  fi
  rm -f input
}
trap cleanup EXIT

rm -f input console.log
mkfifo input
exec 3<>input

if [ "$STOP_AFTER_SECONDS" -gt 0 ] 2>/dev/null; then
  (
    total="$STOP_AFTER_SECONDS"
    prev="$total"

    big_warning() {
      local text="$1" color="$2"
      echo "title @a times 10 70 20" >&3 || true
      echo "title @a title {\"text\":\"$text\",\"color\":\"$color\"}" >&3 || true
      echo "title @a subtitle {\"text\":\"Guardá tu progreso\",\"color\":\"gray\"}" >&3 || true
      echo "tellraw @a [{\"text\":\"[Servidor] \",\"color\":\"aqua\"},{\"text\":\"$text. Guardá tu progreso.\",\"color\":\"yellow\"}]" >&3 || true
      echo "execute as @a at @s run playsound minecraft:block.note_block.bell master @s ~ ~ ~ 1 1" >&3 || true
    }

    small_warning() {
      local text="$1" color="$2"
      echo "title @a actionbar {\"text\":\"$text\",\"color\":\"$color\"}" >&3 || true
      echo "execute as @a at @s run playsound minecraft:block.note_block.hat master @s ~ ~ ~ 1 1.4" >&3 || true
    }

    for p in 300 120 60 30 10 5 4 3 2 1; do
      if [ "$p" -lt "$total" ]; then
        sleep $((prev - p))
        prev="$p"
        case "$p" in
          300) big_warning "Reinicio en 5 minutos" gold ;;
          120) big_warning "Reinicio en 2 minutos" gold ;;
          60)  big_warning "Reinicio en 1 minuto" yellow ;;
          30)  small_warning "Reinicio en 30 segundos" yellow ;;
          10)  small_warning "Reinicio en 10 segundos" red ;;
          *)   small_warning "Reinicio en $p segundos" red ;;
        esac
      fi
    done

    sleep 1
    echo "stop" >&3 || true
  ) &
  STOP_PID=$!
fi

# Avisa en el log de Actions cuando Paper terminó de arrancar.
(
  for _ in $(seq 1 150); do
    if grep -q 'Done (' console.log 2>/dev/null; then
      echo "Servidor listo: Done."
      exit 0
    fi
    sleep 2
  done
) &
READY_PID=$!

# OP Prison: en el primer arranque (sin world/.prison-initialized) construye
# el spawn, el marco de barrera de las 26 minas y ajusta las gamerules.
# Las minas se cargan en AxMines/mines/*.yml; acá solo se arma la estructura.
(
  for _ in $(seq 1 150); do
    if grep -q 'Done (' console.log 2>/dev/null; then
      break
    fi
    sleep 2
  done

  if ! grep -q 'Done (' console.log 2>/dev/null; then
    echo "[OP Prison] El servidor no llegó a Done; se omite la inicialización."
    exit 0
  fi

  if [ -f "$SERVER_DIR/world/.prison-initialized" ]; then
    exit 0
  fi

  if [ ! -f "$SETUP_FILE" ]; then
    echo "[OP Prison] Falta $SETUP_FILE; se omite la inicialización."
    exit 0
  fi

  echo "[OP Prison] Primer arranque: construyendo spawn y minas..."
  log_start=$(wc -l < console.log 2>/dev/null || echo 0)
  while IFS= read -r cmd || [ -n "$cmd" ]; do
    [ -z "$cmd" ] && continue
    case "$cmd" in \#*) continue ;; esac
    echo "$cmd" >&3 || true
    sleep 0.05
  done < "$SETUP_FILE"

  # El último comando de prison-setup.txt es save-all. Crear el marcador solo
  # cuando Paper confirme el guardado; si no, se reintenta en el próximo arranque.
  saved=false
  for _ in $(seq 1 60); do
    if awk -v start=$((log_start + 1)) '
      NR >= start && (index($0, "Saved the game") || index($0, "Saved the world")) { found = 1 }
      END { exit(found ? 0 : 1) }
    ' console.log 2>/dev/null; then
      saved=true
      break
    fi
    sleep 0.5
  done
  if [ "$saved" != "true" ]; then
    echo "[OP Prison] No se confirmó el guardado; no se crea el marcador (se reintentará en el próximo arranque)."
    exit 0
  fi

  mkdir -p "$SERVER_DIR/world"
  touch "$SERVER_DIR/world/.prison-initialized"
  echo "[OP Prison] Spawn y minas listos (marcador world/.prison-initialized creado)."
) &
SETUP_PID=$!

set +e
"$JAVA_BIN" \
  -Xms"$MEMORY" -Xmx"$MEMORY" \
  -XX:+UseG1GC \
  -XX:+ParallelRefProcEnabled \
  -XX:MaxGCPauseMillis=200 \
  -XX:+UnlockExperimentalVMOptions \
  -XX:+DisableExplicitGC \
  -XX:+AlwaysPreTouch \
  -XX:G1NewSizePercent=30 \
  -XX:G1MaxNewSizePercent=40 \
  -XX:G1HeapRegionSize=8M \
  -XX:G1ReservePercent=20 \
  -XX:G1HeapWastePercent=5 \
  -XX:G1MixedGCCountTarget=4 \
  -XX:InitiatingHeapOccupancyPercent=15 \
  -XX:G1MixedGCLiveThresholdPercent=90 \
  -XX:G1RSetUpdatingPauseTimePercent=5 \
  -XX:SurvivorRatio=32 \
  -XX:+PerfDisableSharedMem \
  -XX:MaxTenuringThreshold=1 \
  -Dusing.aikars.flags=https://mcflags.emc.gs \
  -Daikars.new.flags=true \
  -jar paper.jar nogui <&3 > console.log 2>&1
status=$?
set -e

echo "----- últimas líneas de server/console.log -----"
tail -n 120 console.log || true
exit "$status"
