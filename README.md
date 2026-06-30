# 🔥 NukeUSB

**Automated USB threat containment and media sanitization toolkit for Windows and Linux.**

NukeUSB is a set of interactive scripts that safely detect, isolate, wipe, and reformat compromised or untrusted USB storage devices — without risking your system drive. Each script includes built-in educational modules that explain block sizes and filesystem trade-offs before the operator commits.

---

## ✨ Features

| Feature | Windows | Linux |
|---------|:-------:|:-----:|
| **Differential disk detection** — auto-identifies the newly inserted USB by comparing before/after snapshots | ✅ | ✅ |
| **Automount suppression** — disables OS auto-mounting *before* the device is plugged in to block filesystem-level exploits | ✅ (`mountvol /N`) | ✅ (`udisks2 stop`) |
| **System drive guardrail** — detects and blacklists the OS boot disk from selection | ✅ | ✅ |
| **Multi-device collision guard** — aborts if more than one new device appears during the connection window | ✅ | ✅ |
| **Interactive educational modules** — teaches block size and filesystem concepts inline | ✅ | ✅ |
| **Sector-level zero-fill wipe** | Partition-level (`Clear-Disk`) | Full (`dd if=/dev/zero`) |
| **GPT auto-switch** for disks >2TB | ✅ | — |
| **Automount restoration** — always re-enables automounting on exit (even on error/abort) | ✅ (`finally`) | ✅ (`trap EXIT`) |
| **Filesystem choices** | FAT32 / NTFS / exFAT | FAT32 / ext4 / exFAT |

---

## 📂 Project Structure

```
NukeUSB/
├── scripts/
│   ├── windows/
│   │   └── NukeUSB.ps1          # PowerShell automation script
│   └── linux/
│       └── nuke_usb.sh          # Bash automation script
├── .gitignore
├── LICENSE
└── README.md
```

---

## 🚀 Quick Start

### Windows

1. **Open PowerShell as Administrator**
2. If execution policy blocks scripts, run:
   ```powershell
   Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process
   ```
3. Run the script:
   ```powershell
   .\scripts\windows\NukeUSB.ps1
   ```
4. Follow the interactive prompts — unplug the USB when asked, plug it back in, confirm with `NUKE`.

### Linux

1. **Open a terminal with root access**
2. Make the script executable (first time only):
   ```bash
   chmod +x scripts/linux/nuke_usb.sh
   ```
3. Run the script:
   ```bash
   sudo ./scripts/linux/nuke_usb.sh
   ```
4. Follow the interactive prompts — same flow as the Windows version.

---

## 🛡️ Security Model

NukeUSB follows a **defense-in-depth** approach to media sanitization:

1. **Network & system isolation** — run on an isolated machine when possible.
2. **Automount suppression** — prevents the OS from parsing potentially malicious filesystem metadata on connection.
3. **Differential detection** — avoids manual disk number entry errors by comparing before/after hardware snapshots.
4. **System drive blacklisting** — hard-blocks the OS boot disk from being selected as a wipe target.
5. **Explicit confirmation** — requires the operator to type `NUKE` before any destructive operation begins.
6. **Guaranteed cleanup** — automounting is always restored via `try/finally` (Windows) or `trap EXIT` (Linux), even if the script fails or is interrupted.

> ⚠️ **Important**: The Windows script uses `Clear-Disk -RemoveData`, which clears partition metadata and data regions but is **not** a forensic-grade sector-by-sector wipe. For compliance with standards like NIST 800-88, use a dedicated multi-pass overwrite tool. The Linux script uses `dd if=/dev/zero` which performs a true full-disk zero-fill.

---

## 📚 Educational Modules

Both scripts include inline educational prompts that explain:

- **Block Size (Allocation Unit Size)** — the trade-off between storage efficiency (small clusters) and sequential read/write performance (large clusters).
- **Filesystem Selection** — the compatibility, limitations, and ideal use cases for FAT32, NTFS/ext4, and exFAT.

These modules run *before* any destructive action, ensuring the operator makes an informed choice.

---

## ⚙️ Requirements

### Windows
- Windows 10 / 11 / Server 2016+
- PowerShell 5.1+ (built-in)
- **Must run as Administrator**

### Linux
- Any modern distribution (Ubuntu, Debian, Kali, Fedora, Arch, etc.)
- Required utilities: `lsblk`, `dd`, `parted`, `wipefs`, `mkfs.*`
- For exFAT formatting: `exfatprogs` package (kernel 5.4+ has native exFAT support; `exfat-fuse` is no longer needed)
- **Must run as root** (`sudo`)

---

## 📄 License

This project is licensed under the [MIT License](LICENSE).
