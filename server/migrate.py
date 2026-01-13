#!/usr/bin/env python3
"""
Fabric Essentials to EssentialsX Home Migration Script
Converts player homes from Fabric Essentials JSON to EssentialsX YAML format
"""

import json
import yaml
import os
from pathlib import Path

# Configuration
FABRIC_BASE_PATH = "/opt/minecraft/server/world/player-mod-data"
ESSENTIALSX_BASE_PATH = "plugins/Essentials/userdata"

# Dimension mapping
DIMENSION_MAP = {
    "minecraft:overworld": "world",
    "minecraft:the_nether": "world_nether",
    "minecraft:the_end": "world_the_end"
}

def convert_homes(fabric_data, world_uuid="adc2eecc-4d01-40ee-8e57-fa3b47d307f1"):
    """Convert Fabric Essentials homes to EssentialsX format"""
    homes = {}
    
    if "homes" not in fabric_data:
        return homes
    
    for home_name, home_data in fabric_data["homes"].items():
        location = home_data.get("location", {})
        pos = location.get("pos", {})
        
        # Get dimension and convert to world name
        dimension = location.get("dimension", "minecraft:overworld")
        world_name = DIMENSION_MAP.get(dimension, "world")
        
        homes[home_name] = {
            "world": world_uuid,
            "world-name": world_name,
            "x": pos.get("x", 0),
            "y": pos.get("y", 64),
            "z": pos.get("z", 0),
            "yaw": location.get("yaw", 0),
            "pitch": location.get("pitch", 0)
        }
    
    return homes

def migrate_player_homes(uuid, dry_run=True):
    """Migrate homes for a single player"""
    # Find Fabric Essentials file
    fabric_file = Path(FABRIC_BASE_PATH) / uuid / "fabric-essentials.json"
    
    if not fabric_file.exists():
        print(f"⚠️  Fabric file not found for {uuid}")
        return False
    
    # Read Fabric data
    try:
        with open(fabric_file, 'r') as f:
            fabric_data = json.load(f)
    except Exception as e:
        print(f"❌ Error reading Fabric file for {uuid}: {e}")
        return False
    
    # Convert homes
    homes = convert_homes(fabric_data)
    
    if not homes:
        print(f"ℹ️  No homes found for {uuid}")
        return True
    
    # Find or create EssentialsX file
    essentialsx_file = Path(ESSENTIALSX_BASE_PATH) / f"{uuid}.yml"
    
    # Read existing EssentialsX data or create new
    if essentialsx_file.exists():
        try:
            with open(essentialsx_file, 'r') as f:
                essentialsx_data = yaml.safe_load(f) or {}
        except Exception as e:
            print(f"❌ Error reading EssentialsX file for {uuid}: {e}")
            return False
    else:
        essentialsx_data = {}
    
    # Merge homes (keep existing ones, add new ones)
    if "homes" not in essentialsx_data:
        essentialsx_data["homes"] = {}
    
    for home_name, home_data in homes.items():
        essentialsx_data["homes"][home_name] = home_data
    
    # Write back to EssentialsX file
    if dry_run:
        print(f"✓ Would migrate {len(homes)} homes for {uuid}:")
        for home_name in homes.keys():
            print(f"  - {home_name}")
    else:
        try:
            essentialsx_file.parent.mkdir(parents=True, exist_ok=True)
            with open(essentialsx_file, 'w') as f:
                yaml.dump(essentialsx_data, f, default_flow_style=False, sort_keys=False)
            print(f"✓ Migrated {len(homes)} homes for {uuid}")
        except Exception as e:
            print(f"❌ Error writing EssentialsX file for {uuid}: {e}")
            return False
    
    return True

def migrate_all_players(dry_run=True):
    """Migrate homes for all players"""
    fabric_base = Path(FABRIC_BASE_PATH)
    
    if not fabric_base.exists():
        print(f"❌ Fabric base path not found: {fabric_base}")
        return
    
    # Find all player UUIDs
    player_dirs = [d for d in fabric_base.iterdir() if d.is_dir()]
    
    if not player_dirs:
        print("❌ No player directories found")
        return
    
    print(f"Found {len(player_dirs)} player(s)")
    print("=" * 60)
    
    if dry_run:
        print("🔍 DRY RUN MODE - No files will be modified")
        print("=" * 60)
    
    success_count = 0
    for player_dir in player_dirs:
        uuid = player_dir.name
        if migrate_player_homes(uuid, dry_run):
            success_count += 1
        print()
    
    print("=" * 60)
    print(f"Migration complete: {success_count}/{len(player_dirs)} players processed")
    
    if dry_run:
        print("\n⚠️  This was a DRY RUN. To actually migrate, run with --execute flag")

if __name__ == "__main__":
    import sys
    
    # Check for execute flag
    dry_run = "--execute" not in sys.argv
    
    print("Fabric Essentials to EssentialsX Home Migration")
    print("=" * 60)
    
    # Verify paths exist
    if not Path(FABRIC_BASE_PATH).exists():
        print(f"❌ Fabric path does not exist: {FABRIC_BASE_PATH}")
        print("Please update FABRIC_BASE_PATH in the script")
        sys.exit(1)
    
    if not Path(ESSENTIALSX_BASE_PATH).exists():
        print(f"⚠️  EssentialsX path does not exist: {ESSENTIALSX_BASE_PATH}")
        print("It will be created when homes are migrated")
    
    print()
    migrate_all_players(dry_run)
