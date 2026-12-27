#!/usr/bin/env bash
# Starts the Minecraft 1.21.11 Paper server. Needs Java 25.
cd "$(dirname "$0")"
exec java -Xms2G -Xmx4G -XX:+UseG1GC -jar paper-1.21.11-133.jar nogui
