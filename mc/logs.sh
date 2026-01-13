#!/bin/bash
# Path to your Minecraft server directory
SERVER_DIR="/opt/minecraft/server"
cd "$SERVER_DIR/logs" || exit 1

# Filter pattern for lines to skip
FILTER='RCON (Listener|Client)|ThreadedAnvilChunkStorage'
# FILTER='NONEATALLYES'

echo "Tailing latest.log... (Ctrl+C to exit)"
tail -n 150 --follow=name --retry latest.log | grep -Ev "$FILTER"
