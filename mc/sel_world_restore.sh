#!/bin/bash
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
BACKUP_DIR="$PROJECT_DIR/world-backups"
WORLD_DIR="$PROJECT_DIR/server/world"
TEMP_EXTRACT="/tmp/mc-restore-$$"

# Available subdirectories for selective restore
RESTORE_OPTIONS=(
    "playerdata"
    "entities"
    "stats"
    "advancements"
    "data"
    "poi"
    "region"
    "DIM-1"
    "DIM1"
)

cleanup() {
    if [ -d "$TEMP_EXTRACT" ]; then
        rm -rf "$TEMP_EXTRACT"
    fi
}
trap cleanup EXIT

echo "🌍 Available world backups:"
ls -lht "$BACKUP_DIR"/world-backup-*.tar.gz 2>/dev/null | awk '{print NR": "$9" ("$5" - "$6" "$7")"}'

if ! ls "$BACKUP_DIR"/world-backup-*.tar.gz >/dev/null 2>&1; then
    echo "❌ No world backups found in $BACKUP_DIR"
    exit 1
fi

echo ""
read -p "Enter backup number to restore from (or 'q' to quit): " choice

if [ "$choice" = "q" ]; then
    echo "Cancelled."
    exit 0
fi

BACKUP_FILE=$(ls -t "$BACKUP_DIR"/world-backup-*.tar.gz 2>/dev/null | sed -n "${choice}p")

if [ -z "$BACKUP_FILE" ]; then
    echo "❌ Invalid selection"
    exit 1
fi

# Check if server is running
if pgrep -f "fabric-server-mc" > /dev/null; then
    echo "❌ Server is currently running!"
    echo "Please stop the server before restoring world data."
    exit 1
fi

echo ""
echo "📂 Select what to restore:"
echo "0: Full world (complete restore)"
for i in "${!RESTORE_OPTIONS[@]}"; do
    echo "$((i+1)): ${RESTORE_OPTIONS[$i]}"
done
echo "m: Multiple selections (comma-separated)"

echo ""
read -p "Enter your selection: " restore_choice

RESTORE_PATHS=()

if [ "$restore_choice" = "0" ]; then
    echo "⚠️  This will perform a FULL world restore!"
    read -p "Are you sure? Type 'yes' to confirm: " confirm
    if [ "$confirm" != "yes" ]; then
        echo "Cancelled."
        exit 0
    fi
    
    # Backup current world before overwriting
    if [ -d "$WORLD_DIR" ]; then
        SAFETY_BACKUP="$BACKUP_DIR/world-pre-fullrestore-$(date +"%Y-%m-%d_%H-%M-%S").tar.gz"
        echo "💾 Creating safety backup of current world..."
        cd "$PROJECT_DIR/server"
        tar -czf "$SAFETY_BACKUP" world 2>/dev/null
        echo "Safety backup created: $(basename $SAFETY_BACKUP)"
    fi
    
    echo "🔄 Restoring full world from: $(basename $BACKUP_FILE)"
    rm -rf "$WORLD_DIR"
    cd "$PROJECT_DIR/server"
    tar -xzf "$BACKUP_FILE"
    echo "✅ Full world restore complete!"
    exit 0

elif [ "$restore_choice" = "m" ]; then
    echo ""
    echo "Enter selections (comma-separated, e.g., 1,2,5):"
    read -p "> " multi_choice
    IFS=',' read -ra SELECTIONS <<< "$multi_choice"
    for sel in "${SELECTIONS[@]}"; do
        sel=$(echo "$sel" | xargs)  # trim whitespace
        if [[ "$sel" =~ ^[0-9]+$ ]] && [ "$sel" -ge 1 ] && [ "$sel" -le "${#RESTORE_OPTIONS[@]}" ]; then
            RESTORE_PATHS+=("${RESTORE_OPTIONS[$((sel-1))]}")
        fi
    done
else
    if [[ "$restore_choice" =~ ^[0-9]+$ ]] && [ "$restore_choice" -ge 1 ] && [ "$restore_choice" -le "${#RESTORE_OPTIONS[@]}" ]; then
        RESTORE_PATHS+=("${RESTORE_OPTIONS[$((restore_choice-1))]}")
    else
        echo "❌ Invalid selection"
        exit 1
    fi
fi

if [ ${#RESTORE_PATHS[@]} -eq 0 ]; then
    echo "❌ No valid selections made"
    exit 1
fi

echo ""
echo "📋 Will restore the following from backup:"
for path in "${RESTORE_PATHS[@]}"; do
    echo "  - $path"
done
echo ""
echo "From: $(basename $BACKUP_FILE)"
read -p "Confirm restore? Type 'yes' to proceed: " confirm

if [ "$confirm" != "yes" ]; then
    echo "Cancelled."
    exit 0
fi

# Create safety backup of items being replaced
SAFETY_BACKUP="$BACKUP_DIR/world-pre-selective-$(date +"%Y-%m-%d_%H-%M-%S").tar.gz"
echo "💾 Creating safety backup of current data..."
cd "$PROJECT_DIR/server"
TAR_PATHS=()
for path in "${RESTORE_PATHS[@]}"; do
    if [ -e "world/$path" ]; then
        TAR_PATHS+=("world/$path")
    fi
done
if [ ${#TAR_PATHS[@]} -gt 0 ]; then
    tar -czf "$SAFETY_BACKUP" "${TAR_PATHS[@]}" 2>/dev/null
    echo "Safety backup created: $(basename $SAFETY_BACKUP)"
fi

# Extract backup to temp location
echo "📦 Extracting backup..."
mkdir -p "$TEMP_EXTRACT"
tar -xzf "$BACKUP_FILE" -C "$TEMP_EXTRACT"

# Restore selected paths
echo "🔄 Restoring selected data..."
for path in "${RESTORE_PATHS[@]}"; do
    SOURCE="$TEMP_EXTRACT/world/$path"
    DEST="$WORLD_DIR/$path"
    
    if [ -e "$SOURCE" ]; then
        echo "  ✓ Restoring $path..."
        rm -rf "$DEST"
        cp -r "$SOURCE" "$DEST"
    else
        echo "  ⚠️  $path not found in backup (skipping)"
    fi
done

echo ""
echo "✅ Selective restore complete!"
echo ""
echo "Restored items:"
for path in "${RESTORE_PATHS[@]}"; do
    if [ -e "$WORLD_DIR/$path" ]; then
        echo "  ✓ $path"
    fi
done
echo ""
echo "You can now start your server."
