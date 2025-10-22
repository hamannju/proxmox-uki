#!/bin/bash
#
# ESP Helper Library
# Provides functions for mounting and unmounting ESP partitions
#
# Usage:
#   source /usr/local/lib/esp-helper.sh
#   esp_mount_first
#   esp_umount_all
#

# Global variables
ESP_LIST_FILE="/etc/kernel/proxmox-boot-uuids"
ESP_MOUNT_BASE="/efi"

# Colors for output (optional)
ESP_COLOR_RED='\033[0;31m'
ESP_COLOR_GREEN='\033[0;32m'
ESP_COLOR_YELLOW='\033[1;33m'
ESP_COLOR_NC='\033[0m' # No Color

# Logging functions
esp_log_info() {
    if [ "${ESP_QUIET:-0}" -eq 0 ]; then
        echo -e "${ESP_COLOR_GREEN}[ESP]${ESP_COLOR_NC} $*" >&2
    fi
}

esp_log_warn() {
    if [ "${ESP_QUIET:-0}" -eq 0 ]; then
        echo -e "${ESP_COLOR_YELLOW}[ESP]${ESP_COLOR_NC} $*" >&2
    fi
}

esp_log_error() {
    echo -e "${ESP_COLOR_RED}[ESP]${ESP_COLOR_NC} $*" >&2
}

# Get list of ESP UUIDs
# Returns: space-separated list of UUIDs
esp_get_uuids() {
    if [ ! -f "$ESP_LIST_FILE" ]; then
        esp_log_error "ESP list file not found: $ESP_LIST_FILE"
        return 1
    fi

    grep -v '^[[:space:]]*$' "$ESP_LIST_FILE" | grep -v '^#' | tr '\n' ' '
}

# Mount first available ESP
# Arguments:
#   $1 - Mount point (optional, default: /tmp/esp)
# Sets global variable:
#   ESP_MOUNT_POINT - where ESP was mounted
#   ESP_MOUNTED_UUID - UUID of mounted ESP
# Returns: 0 on success, 1 on failure
esp_mount_first() {
    local mount_point="${1:-$ESP_MOUNT_BASE}"
    local uuids

    uuids=$(esp_get_uuids) || return 1

    for uuid in $uuids; do
        local dev="/dev/disk/by-uuid/$uuid"

        if [ ! -e "$dev" ]; then
            esp_log_warn "ESP device not found: $dev (UUID: $uuid)"
            continue
        fi

        # Create mount point if needed
        mkdir -p "$mount_point"

        # Try to mount
        if mount "$dev" "$mount_point" 2>/dev/null; then
            ESP_MOUNT_POINT="$mount_point"
            ESP_MOUNTED_UUID="$uuid"
            esp_log_info "Mounted ESP $uuid at $mount_point"
            return 0
        else
            esp_log_warn "Failed to mount ESP $uuid"
        fi
    done

    esp_log_error "No ESP could be mounted"
    return 1
}

# Mount all ESPs
# Arguments:
#   $1 - Base mount point (optional, default: /tmp/esp-UUID)
# Sets global array:
#   ESP_MOUNT_POINTS - array of mount points
# Returns: number of successfully mounted ESPs
esp_mount_all() {
    local base_mount_point="${1:-$ESP_MOUNT_BASE}"
    local uuids
    local count=0

    uuids=$(esp_get_uuids) || return 0

    ESP_MOUNT_POINTS=()

    for uuid in $uuids; do
        local dev="/dev/disk/by-uuid/$uuid"
        local mount_point="${base_mount_point}-${uuid}"

        if [ ! -e "$dev" ]; then
            esp_log_warn "ESP device not found: $dev (UUID: $uuid)"
            continue
        fi

        # Create mount point
        mkdir -p "$mount_point"

        # Try to mount
        if mount "$dev" "$mount_point" 2>/dev/null; then
            ESP_MOUNT_POINTS+=("$mount_point:$uuid")
            esp_log_info "Mounted ESP $uuid at $mount_point"
            ((count++))
        else
            esp_log_warn "Failed to mount ESP $uuid"
            rmdir "$mount_point" 2>/dev/null
        fi
    done

    if [ $count -eq 0 ]; then
        esp_log_error "No ESPs could be mounted"
    fi

    return $count
}

# Unmount ESP at specific mount point
# Arguments:
#   $1 - Mount point to unmount
# Returns: 0 on success, 1 on failure
esp_umount() {
    local mount_point="$1"

    if [ -z "$mount_point" ]; then
        esp_log_error "No mount point specified"
        return 1
    fi

    if ! mountpoint -q "$mount_point" 2>/dev/null; then
        esp_log_warn "Not a mount point: $mount_point"
        return 0
    fi

    if umount "$mount_point" 2>/dev/null; then
        esp_log_info "Unmounted $mount_point"
        rmdir "$mount_point" 2>/dev/null
        return 0
    else
        esp_log_error "Failed to unmount $mount_point"
        return 1
    fi
}

# Unmount all ESP mount points matching pattern
# Arguments:
#   $1 - Pattern (optional, default: /tmp/esp*)
# Returns: number of successfully unmounted ESPs
esp_umount_all() {
    local pattern="${1:-$ESP_MOUNT_BASE*}"
    local count=0

    for mount_point in $pattern; do
        if mountpoint -q "$mount_point" 2>/dev/null; then
            if esp_umount "$mount_point"; then
                ((count++))
            fi
        fi
    done

    return $count
}

# Cleanup function for use with trap
# Unmounts ESP_MOUNT_POINT if set
esp_cleanup() {
    if [ -n "$ESP_MOUNT_POINT" ]; then
        esp_umount "$ESP_MOUNT_POINT" 2>/dev/null
        unset ESP_MOUNT_POINT
        unset ESP_MOUNTED_UUID
    fi
}

# Execute command with ESP mounted
# Arguments:
#   $1 - Command to execute
#   $@ - Additional arguments
# The command will receive ESP_MOUNT_POINT as environment variable
# Returns: exit code of command
esp_with_mount() {
    if [ $# -eq 0 ]; then
        esp_log_error "No command specified"
        return 1
    fi

    local cmd="$1"
    shift

    if ! esp_mount_first; then
        return 1
    fi

    # Set up cleanup trap
    trap 'esp_cleanup' EXIT

    # Export for command
    export ESP_MOUNT_POINT
    export ESP_MOUNTED_UUID

    # Execute command
    "$cmd" "$@"
    local ret=$?

    # Cleanup
    esp_cleanup
    trap - EXIT

    return $ret
}

# Find UKI file for specific kernel version
# Arguments:
#   $1 - Kernel version (e.g., 6.14.11-4-pve)
#   $2 - Mount point (optional, will mount if not provided)
# Returns: path to UKI file or empty string
# Sets: ESP_UKI_PATH
esp_find_uki() {
    local kernel_version="$1"
    local mount_point="$2"
    local uki_filename="proxmox-${kernel_version}.efi"
    local cleanup_needed=0

    if [ -z "$kernel_version" ]; then
        esp_log_error "Kernel version required"
        return 1
    fi

    # If no mount point provided, mount first ESP
    if [ -z "$mount_point" ]; then
        esp_mount_first || return 1
        mount_point="$ESP_MOUNT_POINT"
        cleanup_needed=1
    fi

    # Check if UKI exists
    if [ -f "$mount_point/EFI/Linux/$uki_filename" ]; then
        ESP_UKI_PATH="$mount_point/EFI/Linux/$uki_filename"
        echo "$ESP_UKI_PATH"
        return 0
    else
        esp_log_error "UKI not found: $uki_filename"
        [ $cleanup_needed -eq 1 ] && esp_cleanup
        return 1
    fi
}

# Print ESP information
esp_info() {
    local uuids

    echo "ESP Configuration:"
    echo "  List file: $ESP_LIST_FILE"
    echo ""

    if ! uuids=$(esp_get_uuids); then
        echo "  No ESPs configured"
        return 1
    fi

    echo "  Configured ESPs:"
    for uuid in $uuids; do
        local dev="/dev/disk/by-uuid/$uuid"
        if [ -e "$dev" ]; then
            local real_dev=$(readlink -f "$dev")
            echo "    $uuid -> $real_dev"

            # Check if mounted
            if mount | grep -q "$dev"; then
                local mount_point=$(mount | grep "$dev" | awk '{print $3}')
                echo "      Status: Mounted at $mount_point"
            else
                echo "      Status: Not mounted"
            fi
        else
            echo "    $uuid -> DEVICE NOT FOUND"
        fi
    done
}
