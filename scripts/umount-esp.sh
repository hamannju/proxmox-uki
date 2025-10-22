#!/bin/bash
#
# Unmount ESP - Debug/Utility Script
# Unmounts all ESP partitions that were mounted under /tmp/esp*
#
# Usage:
#   ./umount-esp.sh [pattern]
#
# Default pattern: /tmp/esp*
#

# Source ESP helper library
if [ -f /usr/local/lib/esp-helper.sh ]; then
    # shellcheck source=/usr/local/lib/esp-helper.sh
    source /usr/local/lib/esp-helper.sh
elif [ -f ./scripts/esp-helper.sh ]; then
    # shellcheck source=./scripts/esp-helper.sh
    source ./scripts/esp-helper.sh
else
    echo "Error: ESP helper library not found"
    exit 1
fi

# Parse arguments
PATTERN="${1:-/efi*}"

echo "=== ESP Unmount Utility ==="
echo ""
echo "Searching for mounted ESPs matching: $PATTERN"
echo ""

# Find mounted ESPs
FOUND=0
for mount_point in $PATTERN; do
    if mountpoint -q "$mount_point" 2>/dev/null; then
        echo "  Found: $mount_point"
        ((FOUND++))
    fi
done

if [ $FOUND -eq 0 ]; then
    echo "  No mounted ESPs found"
    exit 0
fi

echo ""
echo "Unmounting $FOUND ESP(s)..."
echo ""

# Unmount all
esp_umount_all "$PATTERN"
UNMOUNTED=$?

echo ""
if [ $UNMOUNTED -gt 0 ]; then
    echo "✓ Unmounted $UNMOUNTED ESP(s) successfully"
    exit 0
else
    echo "✗ Failed to unmount ESPs"
    exit 1
fi
