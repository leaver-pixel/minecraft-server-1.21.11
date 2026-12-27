#!/usr/bin/env bash
# Boots the server headless, generates the world, builds the spawn plaza,
# and stops it again. Used once to prepare all files in this repository.
set -euo pipefail
cd "$(dirname "$0")/.."
JAR="paper-1.21.11-133.jar"
MEM="-Xms2G -Xmx3G"

wait_done() {
  local log="$1"
  local pid="$2"
  for i in $(seq 1 900); do
    if grep -q "Done (" "$log" 2>/dev/null; then return 0; fi
    if ! kill -0 "$pid" 2>/dev/null; then echo "server exited early"; tail -80 "$log"; return 1; fi
    sleep 1
  done
  echo "timeout waiting for server"; tail -80 "$log"; return 1
}

# ---------- first boot: generate world and default plugin configs ----------
echo "=== boot 1: generating world ==="
printf 'eula=true\n' > eula.txt
coproc SRV { exec java $MEM -jar "$JAR" nogui > boot1.log 2>&1; }
BOOT_PID=$!
wait_done boot1.log "$BOOT_PID"
printf 'stop\n' >&"${SRV[1]}"
for i in $(seq 1 180); do kill -0 "$BOOT_PID" 2>/dev/null || break; sleep 1; done
echo "=== boot 1 done ==="
grep -E "ERROR|Could not load|Exception" boot1.log | tail -20 || true

# ---------- generate and install the spawn datapack ----------
node tools/gen-spawn.js datapack
rm -rf world/datapacks/spawnbuild
cp -r datapack world/datapacks/spawnbuild

# ---------- second boot: build the spawn and set the world spawn ----------
echo "=== boot 2: building spawn ==="
coproc SRV { exec java $MEM -jar "$JAR" nogui > boot2.log 2>&1; }
BOOT_PID=$!
wait_done boot2.log "$BOOT_PID"
{
  printf 'function spawnbuild:build\n'
  sleep 4
  printf 'setworldspawn 0 74 0\n'
  sleep 1
  printf 'gamerule spawnRadius 3\n'
  sleep 1
  printf 'save-all flush\n'
  sleep 4
  printf 'stop\n'
} >&"${SRV[1]}"
for i in $(seq 1 180); do kill -0 "$BOOT_PID" 2>/dev/null || break; sleep 1; done
echo "=== boot 2 done ==="
grep -E "ERROR|Exception|Done \(|Loaded [0-9]+ commands|spawnbuild" boot2.log | tail -30 || true
# keep logs out of the repository
rm -f boot1.log boot2.log
rm -rf datapack
