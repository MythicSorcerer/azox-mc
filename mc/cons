#!/bin/bash
RCON_PASSWORD=$(cat "rcon")
cd /opt/minecraft/tools/mcrcon/
./mcrcon -H localhost -P 25575 -p "$RCON_PASSWORD" "$@"
