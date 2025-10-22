#!/bin/bash
#
# Mount ESP - Debug/Utility Script
# Mounts the first available ESP partition for manual operations
#
# Usage:
#   ./mount-esp.sh [mount-point]
#
# Default mount point: /tmp/esp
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
MOUNT_POINT="${1:-/efi}"

# Show ESP info
echo "=== ESP Mount Utility ==="
echo ""
esp_info
echo ""

# Mount first ESP
if esp_mount_first "$MOUNT_POINT"; then
    echo ""
    echo "✓ ESP mounted successfully"
    echo ""
    echo "  UUID:        $ESP_MOUNTED_UUID"
    echo "  Mount point: $ESP_MOUNT_POINT"
    echo ""
    echo "Contents:"
    ls -lh "$ESP_MOUNT_POINT/EFI/" 2>/dev/null || ls -lh "$ESP_MOUNT_POINT/"
    echo ""
    echo "To unmount, run: ./umount-esp.sh"
    exit 0
else
    echo ""
    echo "✗ Failed to mount ESP"
    exit 1
fi
