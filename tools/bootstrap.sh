#!/usr/bin/env bash
# Boots the server headless, generates the world, builds the spawn plaza,
# adds a WorldGuard region around the spawn, and stops it again.
# Used once to prepare all files in this repository.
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

# drop any stale spawn datapack before the first boot
rm -rf world/datapacks/spawnbuild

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
mkdir -p world/datapacks
cp -r datapack world/datapacks/spawnbuild

# ---------- WorldGuard spawn protection region ----------
mkdir -p plugins/WorldGuard/worlds/world
cat > plugins/WorldGuard/worlds/world/regions.yml <<'YAML'
regions:
  spawn:
    type: cuboid
    min: {x: -34.0, y: 40.0, z: -34.0}
    max: {x: 34.0, y: 130.0, z: 34.0}
    priority: 100
    flags:
      build: deny
      pvp: deny
      mob-spawning: deny
      creeper-explosion: deny
      tnt: deny
      fire-spread: deny
      lava-fire: deny
      lava-flow: deny
      water-flow: deny
    owners:
      unique-ids: []
      players: []
    members:
      unique-ids: []
      players: []
YAML

# ---------- second boot: build the spawn and set the world spawn ----------
echo "=== boot 2: building spawn ==="
coproc SRV { exec java $MEM -jar "$JAR" nogui > boot2.log 2>&1; }
BOOT_PID=$!
wait_done boot2.log "$BOOT_PID"
{
  printf 'forceload add -48 -48 48 48\n'
  sleep 6
  printf 'setworldspawn 0 74 0\n'
  sleep 1
  printf 'function spawnbuild:build\n'
  sleep 10
  printf 'execute if block 0 73 0 minecraft:sea_lantern run say SPAWN_CENTER_OK\n'
  sleep 1
  printf 'execute if block 6 79 31 minecraft:sea_lantern run say SPAWN_GATE_OK\n'
  sleep 1
  printf 'rg info -w world spawn\n'
  sleep 1
  printf 'forceload remove -48 -48 48 48\n'
  sleep 1
  printf 'save-all flush\n'
  sleep 4
  printf 'stop\n'
} >&"${SRV[1]}"
for i in $(seq 1 180); do kill -0 "$BOOT_PID" 2>/dev/null || break; sleep 1; done
echo "=== boot 2 done ==="
grep -E "SPAWN_CENTER_OK|SPAWN_GATE_OK|Region:|Flags:|world spawn|Running function|Loaded [0-9]+ commands|forceload" boot2.log | tail -20 || true
if ! grep -q "SPAWN_CENTER_OK" boot2.log || ! grep -q "SPAWN_GATE_OK" boot2.log; then
  echo "spawn build failed; log from function start:"
  sed -n '/Running function/,$p' boot2.log | head -120 || tail -80 boot2.log
  exit 1
fi
# keep logs out of the repository
rm -f boot1.log boot2.log
rm -rf datapack
