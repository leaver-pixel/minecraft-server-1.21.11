#!/usr/bin/env bash
# Downloads all server plugins from Modrinth (official CDN) and verifies checksums.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p plugins
cd plugins

PLUGINS=(
  "https://cdn.modrinth.com/data/hXiIvTyT/versions/B0EYVC8h/EssentialsX-2.22.1.jar|d5b852e73892ef8bb8e3cfaa353acb210ce636a8"
  "https://cdn.modrinth.com/data/Vebnzrzj/versions/kDV5uNjT/LuckPerms-Bukkit-5.5.95.jar|4d774054d760035aaaad6756c9c2c6d69f1bf69e"
  "https://cdn.modrinth.com/data/ayRaM8J7/versions/PekMzpZA/VaultUnlocked-2.21.1.jar|515b9a16850c050893631f8d9ec40c095b7b2b76"
  "https://cdn.modrinth.com/data/1u6JkXh5/versions/zKJ4fmA9/worldedit-bukkit-7.4.7-beta-01.jar|f30d60522e0d72e3e9fe0ed478b58b810b4fda32"
  "https://cdn.modrinth.com/data/DKY9btbd/versions/pI4UHLJL/worldguard-bukkit-7.0.17.jar|73ea8824209672a0b3a20964dabde3eb245ae10b"
  "https://cdn.modrinth.com/data/khsXZqla/versions/hgq1ZuDM/EconomyShopGUI-7.4.0.jar|bb58ddc1d4712fa6cbb4d3b5ff4bdbe1d4bd97ae"
  "https://cdn.modrinth.com/data/ijC5dDkD/versions/dJg44Cdr/QuickShop-Hikari-6.3.0.6.jar|eb4499426be24f95c2816e8e014e7d39954b9c2e"
  "https://cdn.modrinth.com/data/rGE6Kmx6/versions/nT8NKyfu/WelcomeMessage-1.0.jar|1241cdeee0cde04d34e58239a91bbd592f0e3d65"
  "https://cdn.modrinth.com/data/7bhTp28M/versions/r4Y921Zf/ClearLag-2.0.4-VER-1.18-26.3.jar|1567171b3b03e19f8c5c5f579003578d382554aa"
  "https://cdn.modrinth.com/data/fALzjamp/versions/P3y2MXnd/Chunky-Bukkit-1.4.40.jar|7c196c5bebd6017880f3c2a38fc297b3b99f5f93"
  "https://cdn.modrinth.com/data/Lu3KuzdV/versions/PTDli43x/CoreProtect-CE-25.0.jar|b7a17e8b462a61856deb38c59e092642270c1066"
)

for entry in "${PLUGINS[@]}"; do
  url="${entry%%|*}"
  sha1="${entry##*|}"
  file="$(basename "$url")"
  if [ -f "$file" ] && echo "$sha1  $file" | sha1sum -c - >/dev/null 2>&1; then
    echo "have $file"
    continue
  fi
  curl -fSL --retry 5 --retry-delay 3 -o "$file" "$url"
  echo "$sha1  $file" | sha1sum -c -
done
ls -la
