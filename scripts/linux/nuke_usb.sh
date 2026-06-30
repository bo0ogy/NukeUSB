#!/bin/bash
# =========================================================================================
# TITLE: Automated Threat Containment & Media Sanitization Script (Optimized)
# PLATFORM: Linux (Ubuntu / Kali Environment - Requires sudo root execution)
# DESCRIPTION: Interactive script that safely detects a newly inserted USB drive via
#              differential block scanning, educates the operator on block sizes and
#              filesystems, wipes the drive with dd, and rebuilds it with a clean partition.
# =========================================================================================

# Enforce strict error handling: exit on error, undefined vars, and pipe failures
set -euo pipefail

clear
echo -e "\e[36m=====================================================================\e[0m"
echo -e "\e[36m       LINUX HARDWARE KERNEL INTERFACE: AUTOMATED MEDIA PURGE       \e[0m"
echo -e "\e[36m=====================================================================\e[0m"

# Ensure script running with root permissions
if [ "$EUID" -ne 0 ]; then
    echo -e "\e[31m[-] ERROR: This automation routine requires root privileges.\e[0m"
    echo "Please prepend execution with 'sudo'."
    exit 1
fi

# Detect root system disk for safety guardrail
# Primary method: query the parent block device of the root mount
root_disk=$(lsblk -no PKNAME / 2>/dev/null | head -n1 | xargs)

# Fallback: if PKNAME is empty (e.g., LVM, btrfs subvolume, or dm-crypt), resolve via findmnt
if [ -z "$root_disk" ]; then
    root_source=$(findmnt -no SOURCE / 2>/dev/null | head -n1)
    # Strip partition numbers and /dev/ prefix to get the base block device name
    root_disk=$(echo "$root_source" | sed 's|/dev/||; s|mapper/||; s/[0-9]*$//' | xargs)
fi

if [ -z "$root_disk" ]; then
    echo -e "\e[33m[!] Warning: Could not definitively detect root system disk. Extra caution advised.\e[0m"
fi

# -----------------------------------------------------------------------------------------
# PHASE 1: BLOCK DELTA ARRIVAL SCAN
# -----------------------------------------------------------------------------------------
echo -e "\e[33m[*] STEP 1: RECORDING CURRENT STORAGE INFRASTRUCTURE MATRIX\e[0m"
echo -e "\e[31m[!] ALERT: If the suspected target USB is currently connected, REMOVE IT NOW.\e[0m"
read -p "Press [ENTER] once the device is disconnected to anchor the clean baseline..."

# Capture list of current raw block names
baseline_blocks=$(lsblk -dno NAME)

# SECURITY ENHANCEMENT: Disable udisks2 auto-mounting before insertion
udisks_was_active=false
if systemctl is-active --quiet udisks2 2>/dev/null; then
    echo -e "\e[33m[*] Temporarily stopping udisks2 auto-mount daemon to block connection payloads...\e[0m"
    systemctl stop udisks2
    udisks_was_active=true
fi

# Set up cleanup trap to restore automounting on exit (success, failure, or interrupt)
cleanup() {
    if [ "$udisks_was_active" = true ]; then
        echo -e "\e[33m[*] Restoring udisks2 auto-mount daemon...\e[0m"
        systemctl start udisks2
    fi
}
trap cleanup EXIT

echo ""
echo -e "\e[33m[*] STEP 2: HARDWARE ENGAGEMENT WINDOW OPEN\e[0m"
echo -e "\e[32m[+] Safe Window: Plug the compromised USB device into the physical slot now.\e[0m"
read -p "Wait 5 seconds for kernel bus initialization, then press [ENTER]..."

# Capture new list of raw block names
post_blocks=$(lsblk -dno NAME)

# Perform delta comparison
target_block=$(comm -13 <(echo "$baseline_blocks" | sort) <(echo "$post_blocks" | sort) | xargs)

if [ -z "$target_block" ]; then
    echo -e "\e[31m[-] FATAL ERROR: No block delta detected by kernel storage drivers. Exiting.\e[0m"
    exit 1
fi

# Ensure only a single drive was added
if [ $(echo "$target_block" | wc -w) -gt 1 ]; then
    echo -e "\e[31m[-] FATAL ERROR: Multiple new block devices detected. Aborting for safety.\e[0m"
    exit 1
fi

# SECURITY GUARDRAIL: Prevent wiping root system disk
if [ -n "$root_disk" ] && [ "$target_block" = "$root_disk" ]; then
    echo -e "\e[31m[-] CRITICAL SAFETY TRIGGERED: Target disk matches system root drive ($root_disk)! Aborting.\e[0m"
    exit 1
fi

# Construct absolute node target path
target_node="/dev/$target_block"
disk_size=$(lsblk -dno SIZE "$target_node" | head -n1 | xargs)
disk_model=$(lsblk -dno MODEL "$target_node" | head -n1 | xargs)

echo ""
echo -e "\e[35m=====================================================================\e[0m"
echo -e "🎯 PHYSICAL TARGET ACQUIRED BY LOGICAL INTEGRATION LAYER!"
echo -e "Kernel Node Target : $target_node"
echo -e "Hardware Identity  : $disk_model"
echo -e "Raw Block Capacity : $disk_size"
echo -e "\e[35m=====================================================================\e[0m"
echo ""

echo -e "\e[33m[⚠️] CRITICAL ARMED SYSTEM CHECKPOINT [⚠️]\e[0m"
read -p "Are you completely certain you want to zero out data arrays on $target_node? (Type 'NUKE' to execute): " confirm
if [ "$confirm" != "NUKE" ]; then
    echo -e "\e[31m[-] Destructive sequence disarmed by operator. Host secure.\e[0m"
    exit 1
fi

# -----------------------------------------------------------------------------------------
# PHASE 2: FILESYSTEM BLOCK SIZE SELECTION
# -----------------------------------------------------------------------------------------
clear
echo -e "\e[36m=====================================================================\e[0m"
echo -e "\e[36m🎓 EDUCATIONAL MODULE: SECTOR BLOCK SIZES (THE PIPELINE FLOW)\e[0m"
echo -e "\e[36m=====================================================================\e[0m"
echo "Block size configures the atomic unit container for filesystem data storage."
echo ""
echo -e "\e[31m🔴 SMALL BLOCK SIZE (4096 Bytes / 4K)\e[0m"
echo "   - Maximizes storage efficiency for millions of tiny distinct files."
echo "   - Wastes zero slack space inside flash sectors."
echo ""
echo -e "\e[32m🟢 LARGE BLOCK SIZE (64 Kilobytes / 64K)\e[0m"
echo "   - Optimized for massive files (videos, ISO backups)."
echo "   - Lowers CPU tracking overhead and speeds up streaming file writes."
echo ""
read -p "Select target filesystem block size strategy [1 for 4K / 2 for 64K]: " bs_choice

if [ "$bs_choice" == "2" ]; then
    fs_block_size_kb=64
    ext4_block_size=4096   # ext4 maximum standard block size is 4KB on typical x86 architectures
    exfat_cluster_size="64k"
    echo -e "\e[32m[+] Configured target allocation to large block format.\e[0m"
else
    fs_block_size_kb=4
    ext4_block_size=4096
    exfat_cluster_size="4k"
    echo -e "\e[32m[+] Configured target allocation to standard 4K format.\e[0m"
fi

# -----------------------------------------------------------------------------------------
# PHASE 3: FILESYSTEM SELECTION PROTOCOL
# -----------------------------------------------------------------------------------------
echo ""
echo -e "\e[36m=====================================================================\e[0m"
echo -e "\e[36m🎓 EDUCATIONAL MODULE: FILESYSTEM GEOMETRY MANAGEMENT\e[0m"
echo -e "\e[36m=====================================================================\e[0m"
echo "1) FAT32 -> Universal compatibility but strict 4GB limitation per single data object."
echo "2) ext4  -> Native Linux standard. High performance, zero Windows visibility without WSL2."
echo "3) exFAT -> Custom-engineered for flash silicon. Cross-platform, unlimited size, low write fatigue."
echo ""
read -p "Select target filesystem deployment layout [1, 2, or 3]: " fs_choice

# -----------------------------------------------------------------------------------------
# PHASE 4: KINETIC STRIKE (DD OVERWRITE PURGE)
# -----------------------------------------------------------------------------------------
echo ""
echo -e "\e[31m[!] INITIATING DATA LAYER LIQUEFACTION VIA DD PROTOCOL...\e[0m"
echo "Writing raw null bits directly to every sector of the target block device..."

# Execute low-level raw write stream using a 4MB I/O buffer for maximum throughput.
# NOTE: The bs= parameter here controls only the dd I/O buffer size (read/write chunk),
# NOT the filesystem allocation unit (cluster) size. Filesystem block sizes are configured
# separately during the mkfs formatting phase below.
dd if=/dev/zero of="$target_node" bs=4M status=progress conv=fdatasync

# Wipe residual filesystem signatures to prevent parted prompt errors
wipefs -a "$target_node"

echo -e "\e[32m[+] SUCCESS: Raw data infrastructure completely flattened into zeroed void state.\e[0m"
echo ""

# -----------------------------------------------------------------------------------------
# PHASE 5: SYSTEM GEOMETRY DEPLOYMENT
# -----------------------------------------------------------------------------------------
echo -e "\e[33m[*] STEP 5: DEPLOYING FRESH INTERFACING GEOMETRY...\e[0m"

# Create standard pristine MBR layout
parted -s "$target_node" mklabel msdos
# Allocate 100% capacity container partition
parted -s "$target_node" mkpart primary 1MiB 100%

target_partition="${target_node}1"
# Accommodate naming schemes for NVMe/MMC nodes if encountered
if [[ "$target_node" == *"nvme"* ]] || [[ "$target_node" == *"mmcblk"* ]]; then
    target_partition="${target_node}p1"
fi

# Inform OS kernel of partition adjustments
partprobe "$target_node"
sleep 2

case $fs_choice in
    1)
        # FAT32 formatting using cluster-size matching sectors-per-cluster
        # -s N sets sectors-per-cluster: N * 512 bytes = cluster size
        if [ "$fs_block_size_kb" -eq 64 ]; then
            mkfs.vfat -s 128 -F 32 -n "CLEAN_USB" "$target_partition"  # 128 * 512 = 64KB
        else
            mkfs.vfat -s 8 -F 32 -n "CLEAN_USB" "$target_partition"    # 8 * 512 = 4KB
        fi
        fs_final="FAT32"
        ;;
    2)
        # ext4 formatting with explicit block size
        mkfs.ext4 -b "$ext4_block_size" -F -L "CLEAN_USB" "$target_partition"
        fs_final="ext4"
        ;;
    *)
        # exFAT formatting
        # Requires exfatprogs (the actively maintained userspace tools).
        # NOTE: exfat-fuse is deprecated on Linux 5.4+ (kernel has native exFAT support).
        # Only exfatprogs is needed for mkfs.exfat.
        if ! command -v mkfs.exfat &> /dev/null; then
            echo "[*] Resolving missing dependencies via host update engine..."
            apt-get update && apt-get install -y exfatprogs
        fi
        mkfs.exfat -c "$exfat_cluster_size" -n "CLEAN_USB" "$target_partition"
        fs_final="exFAT"
        ;;
esac

echo -e "\e[32m=====================================================================\e[0m"
echo -e "🚀 OPERATION COMPLETION SUCCESSFUL: TARGET SANITIZED"
echo -e "Target Block Node     : $target_partition"
echo -e "Re-Architected System : $fs_final"
echo -e "\e[32m=====================================================================\e[0m"
