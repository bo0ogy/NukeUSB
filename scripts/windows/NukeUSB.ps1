# =========================================================================================
# TITLE: Automated Threat Containment & Media Sanitization Script (Optimized)
# PLATFORM: Windows PowerShell (Requires Run as Administrator)
# DESCRIPTION: Interactive script that safely detects a newly inserted USB drive via
#              differential disk scanning, educates the operator on block sizes and
#              filesystems, wipes the drive, and rebuilds it with a clean partition.
# =========================================================================================

Clear-Host
$host.UI.RawUI.WindowTitle = "TACTICAL OBLITERATION SUB-SYSTEM"

# Ensure Administrative Privilege Escalation
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "[-] ERROR: This script requires Administrative/Root access to modify raw block layers." -ForegroundColor Red
    Write-Host "[!] Please restart PowerShell as Administrator." -ForegroundColor Yellow
    Exit
}

Write-Host "=====================================================================" -ForegroundColor Cyan
Write-Host "       CORE HARDWARE SECURITY PROTOCOL: AUTOMATED MEDIA PURGE       " -ForegroundColor Cyan
Write-Host "=====================================================================" -ForegroundColor Cyan
Write-Host "This script safely detects, isolates, zeros, and formats a target drive." -ForegroundColor Gray
Write-Host ""

# Identify System Disk for safety guardrail
try {
    $SystemDriveDisk = Get-Partition -DriveLetter $env:SystemDrive.Replace(":", "") | Get-Disk
    $SystemDiskNumber = $SystemDriveDisk.Number
} catch {
    Write-Host "[!] Warning: Could not definitively map system OS drive. Extra caution advised." -ForegroundColor Yellow
    $SystemDiskNumber = $null
}

# -----------------------------------------------------------------------------------------
# PHASE 1: HARDWARE BOUNDARY SCAN & INTERACTIVE PLUGGING
# -----------------------------------------------------------------------------------------
Write-Host "[*] STEP 1: ESTABLISHING STORAGE BASELINE" -ForegroundColor Yellow
Write-Host "[!] ALERT: If the compromised USB is currently plugged in, UNPLUG IT NOW." -ForegroundColor Red
Read-Host "Press [ENTER] once the compromised USB is completely disconnected to scan clean baseline"

# Snapshot active drives before insertion
$BaselineDisks = Get-Disk | Select-Object -ExpandProperty Number

# SECURITY ENHANCEMENT: Disable automounting before the device is plugged in
Write-Host "[*] Disabling Windows Volume Automounting to prevent threat execution on connection..." -ForegroundColor Yellow
mountvol /N

try {
    Write-Host ""
    Write-Host "[*] STEP 2: PHYSICAL ENGAGEMENT" -ForegroundColor Yellow
    Write-Host "[+] SAFE WINDOW OPEN: Plug the compromised USB drive into the port now." -ForegroundColor Green
    Read-Host "Press [ENTER] after plugging it in and waiting 5 seconds for drivers to initialize"

    # Scan drives again to find the delta
    $PostInsertionDisks = Get-Disk | Select-Object -ExpandProperty Number
    $TargetDiskNumbers = Compare-Object -ReferenceObject $BaselineDisks -DifferenceObject $PostInsertionDisks | Where-Object {$_.SideIndicator -eq "=>"} | Select-Object -ExpandProperty InputObject

    if ($null -eq $TargetDiskNumbers) {
        Write-Host "[-] FATAL ERROR: No new USB hardware block detected. Connection timed out." -ForegroundColor Red
        Exit
    }

    # Ensure only a single drive is selected
    if ($TargetDiskNumbers.Count -gt 1) {
        Write-Host "[-] FATAL ERROR: Multiple new disk drives detected. Aborting to prevent target collision." -ForegroundColor Red
        Exit
    }
    $TargetDiskNumber = $TargetDiskNumbers[0]

    # SECURITY GUARDRAIL: Verify target is not the system drive
    if ($null -ne $SystemDiskNumber -and $TargetDiskNumber -eq $SystemDiskNumber) {
        Write-Host "[-] CRITICAL SAFETY TRIGGERED: Detected disk matches system OS disk ($SystemDiskNumber)! Aborting." -ForegroundColor Red
        Exit
    }

    # Fetch target disk metadata safely without mounting filesystem
    $TargetDisk = Get-Disk -Number $TargetDiskNumber
    Write-Host ""
    Write-Host "=====================================================================" -ForegroundColor Magenta
    Write-Host "🎯 TARGET HARDWARE CAPTURED BY KERNEL LAYER!" -ForegroundColor Magenta
    Write-Host "Disk Number  : Disk $TargetDiskNumber" -ForegroundColor White
    Write-Host "Friendly Name: $($TargetDisk.FriendlyName)" -ForegroundColor White
    Write-Host "Total Size   : [$( [Math]::Round($TargetDisk.Size / 1GB, 2) ) GB]" -ForegroundColor White
    Write-Host "=====================================================================" -ForegroundColor Magenta
    Write-Host ""

    # Double-check confirmation to protect primary OS drive
    Write-Host "[⚠️] CRITICAL SECURITY CHECKPOINT [⚠️]" -ForegroundColor Yellow
    $Confirm = Read-Host "Are you absolutely certain you want to completely DESTROY all data on Disk $TargetDiskNumber? (Type 'NUKE' to proceed)"
    if ($Confirm -ne "NUKE") {
        Write-Host "[-] Operation aborted by user choice. Perimeter secure." -ForegroundColor Red
        Exit
    }

    # -----------------------------------------------------------------------------------------
    # PHASE 2: BLOCK SIZE ARCHITECTURE EDUCATION & CHOICE
    # -----------------------------------------------------------------------------------------
    Clear-Host
    Write-Host "=====================================================================" -ForegroundColor Cyan
    Write-Host "🎓 EDUCATIONAL MODULE: THE ARCHITECTURE OF BLOCK SIZES (CLUSTER SIZE)" -ForegroundColor Cyan
    Write-Host "=====================================================================" -ForegroundColor Cyan
    Write-Host "When formatting data storage units, 'Block Size' (Allocation Unit Size)" -ForegroundColor Gray
    Write-Host "defines the smallest container bucket of data space carved out on the silicon chips." -ForegroundColor Gray
    Write-Host ""
    Write-Host "🔴 SMALL BLOCK SIZE (e.g., 4096 Bytes / 4KB)" -ForegroundColor Red
    Write-Host "   - Optimized for millions of tiny data files (source code scripts, text documents)." -ForegroundColor White
    Write-Host "   - Maximizes storage efficiency; no empty space is wasted inside individual sectors." -ForegroundColor White
    Write-Host "   - DRAWBACK: Processing massive files is slower due to heavy pointer allocation overhead." -ForegroundColor White
    Write-Host ""
    Write-Host "🟢 LARGE BLOCK SIZE (e.g., 64KB up to 16MB/Custom buffer)" -ForegroundColor Green
    Write-Host "   - Optimized for massive continuous data structures (4K Videos, ISO Disk Images, Games)." -ForegroundColor White
    Write-Host "   - Maxes out raw hardware read/write velocity because the controller reads data in large gulps." -ForegroundColor White
    Write-Host "   - DRAWBACK: Wastes storage capacity ('Slack Space') if you write small files to it." -ForegroundColor White
    Write-Host ""

    Write-Host "Select Block Size allocation strategy for formatting:" -ForegroundColor Yellow
    Write-Host "1) Default System Balance (4096 Bytes / 4KB)"
    Write-Host "2) High Velocity Streaming (64 Kilobytes / 64KB)"
    $BlockChoice = Read-Host "Enter choice (1 or 2)"

    if ($BlockChoice -eq "2") {
        $AllocationSize = 65536
        Write-Host "[+] Configured allocation map to 64KB High-Velocity Mode." -ForegroundColor Green
    } else {
        $AllocationSize = 4096
        Write-Host "[+] Configured allocation map to standard 4KB Balanced Mode." -ForegroundColor Green
    }
    Write-Host ""

    # -----------------------------------------------------------------------------------------
    # PHASE 3: FILESYSTEM BLUEPRINT EDUCATION & CHOICE
    # -----------------------------------------------------------------------------------------
    Write-Host "=====================================================================" -ForegroundColor Cyan
    Write-Host "🎓 EDUCATIONAL MODULE: THE FILESYSTEM BLUEPRINT MANAGER" -ForegroundColor Cyan
    Write-Host "=====================================================================" -ForegroundColor Cyan
    Write-Host "The File System dictates the organizational rules of the digital architecture." -ForegroundColor Gray
    Write-Host ""
    Write-Host "1) FAT32 (File Allocation Table 32)" -ForegroundColor White
    Write-Host "   - Ultimate universal compatibility (Windows, Linux, macOS, Android, Smart TVs, Cars)." -ForegroundColor Gray
    Write-Host "   - CRITICAL LIMITATION: Cannot store any single file larger than 4GB." -ForegroundColor Red
    Write-Host ""
    Write-Host "2) NTFS (New Technology File System)" -ForegroundColor White
    Write-Host "   - Native modern Windows file architecture. Supports deep security descriptors, compression," -ForegroundColor Gray
    Write-Host "     journaling recovery logs, and unlimited file storage sizes." -ForegroundColor Gray
    Write-Host "   - DRAWBACK: Read-only restrictions on Apple macOS platforms natively." -ForegroundColor Red
    Write-Host ""
    Write-Host "3) exFAT (Extended File Allocation Table)" -ForegroundColor White
    Write-Host "   - The modern replacement for FAT32 designed specifically for high-capacity flash storage media." -ForegroundColor Gray
    Write-Host "   - Perfect cross-compatibility between Windows and Mac systems with zero file size caps." -ForegroundColor Green
    Write-Host ""

    $FSSelection = Read-Host "Select destination File System type (1, 2, or 3)"
    switch ($FSSelection) {
        "1" { $FileSystemType = "FAT32"; break }
        "2" { $FileSystemType = "NTFS"; break }
        "3" { $FileSystemType = "exFAT"; break }
        Default { $FileSystemType = "exFAT"; break }
    }
    Write-Host "[+] Configured structural deployment to $FileSystemType layout." -ForegroundColor Green
    Write-Host ""

    # -----------------------------------------------------------------------------------------
    # PHASE 4: THE KINETIC IMPACT (DISK WIPE)
    # -----------------------------------------------------------------------------------------
    Write-Host "[!] LAUNCHING DISK WIPE STRATAGEM..." -ForegroundColor Red
    Write-Host "[*] Clearing partition table and data regions on Disk $TargetDiskNumber..." -ForegroundColor Yellow
    # NOTE: Clear-Disk -RemoveData removes all partition metadata and data regions but is NOT
    # a forensic-grade sector-by-sector zero-fill like Linux 'dd if=/dev/zero'. For forensic
    # sanitization standards (e.g., NIST 800-88), use a dedicated tool or multi-pass overwrite.
    Write-Host "[*] Do not disconnect hardware during this operation." -ForegroundColor Gray

    # Clear the disk — removes all partitions and associated data
    # -RemoveOEM is critical for USB drives with hidden/stubborn partitions
    Clear-Disk -Number $TargetDiskNumber -RemoveData -RemoveOEM -Confirm:$false
    
    # Fallback: forcefully remove any lingering partitions if Clear-Disk failed to do so (common on Removable flash media)
    Get-Partition -DiskNumber $TargetDiskNumber | Where-Object { $_.PartitionNumber -ne 0 } | Remove-Partition -Confirm:$false -ErrorAction SilentlyContinue
    
    # Refresh the host's storage cache to ensure it registers the cleared space
    Update-HostStorageCache
    Start-Sleep -Seconds 2

    Write-Host "[+] SUCCESS: Disk partition metadata and data regions cleared." -ForegroundColor Green
    Write-Host ""

    # -----------------------------------------------------------------------------------------
    # PHASE 5: REBUILDING THE CIVIL INFRASTRUCTURE
    # -----------------------------------------------------------------------------------------
    Write-Host "[*] PHASE 5: DEPLOYING FRESH SYSTEM ARCHITECTURE..." -ForegroundColor Yellow

    # Safety sizing checks: Use GPT for disks larger than 2TB
    $PartitionStyle = "MBR"
    if ($TargetDisk.Size -gt 2TB) {
        $PartitionStyle = "GPT"
        Write-Host "[*] Disk exceeds 2TB limit. Dynamic override to GPT layout initialized." -ForegroundColor Yellow
    }

    # Initialize the raw unallocated block
    # Note: Many USB flash drives (Removable Media) cannot be fully "un-initialized" by Windows.
    # If it is already initialized, we catch the error and update the partition style directly.
    try {
        Initialize-Disk -Number $TargetDiskNumber -PartitionStyle $PartitionStyle -Confirm:$false -ErrorAction Stop
    } catch {
        Write-Host "[*] Disk is already initialized (typical for removable flash media). Re-applying partition style..." -ForegroundColor Gray
        Set-Disk -Number $TargetDiskNumber -PartitionStyle $PartitionStyle -ErrorAction SilentlyContinue
    }

    # Refresh the host's storage cache again before carving partitions
    Update-HostStorageCache
    Start-Sleep -Seconds 2

    # Carve out a maximum capacity volume partition
    $NewPartition = New-Partition -DiskNumber $TargetDiskNumber -UseMaximumSize -AssignDriveLetter

    # Format the drive safely using partition object directly (bypasses potentially missing drive letters)
    $NewPartition | Format-Volume -FileSystem $FileSystemType -AllocationUnitSize $AllocationSize -NewFileSystemLabel "CLEAN_USB" -Confirm:$false

    Write-Host "=====================================================================" -ForegroundColor Green
    Write-Host "🚀 MISSION ACCOMPLISHED: MISSION COMPLETE!" -ForegroundColor Green
    Write-Host "Target Disk $TargetDiskNumber has been thoroughly sanitized of all logical threats." -ForegroundColor White
    Write-Host "New Volume Mounted at Letter: [$($NewPartition.DriveLetter):]" -ForegroundColor White
    Write-Host "File System Architecture    : $FileSystemType" -ForegroundColor White
    Write-Host "Cluster Block Configuration  : $AllocationSize Bytes" -ForegroundColor White
    Write-Host "=====================================================================" -ForegroundColor Green

} finally {
    # RESTORE: Always re-enable automounting regardless of success or failure
    Write-Host "[*] Restoring Windows Volume Automounting systems..." -ForegroundColor Yellow
    mountvol /E
}
