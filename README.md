# Moto G84 (Bangkk) Kernel with Droidspaces Support

This repository contains the necessary scripts and configurations to compile the [SushiKernel](https://github.com/SushiKernel/android_kernel_motorola_bangkk) for the Motorola Moto G84 (bangkk) with support for **LXC Containers / Docker / Droidspaces**.

It injects all necessary namespaces and cgroups into the kernel while fixing compiler and linker errors (`ld.lld` / `CASS_SCHED`) present in the upstream source when compiling with a modern LLVM/Clang toolchain.

## Contents
- `auto_update_g84_kernel.sh`: The automated bash script that downloads the kernel, downloads Azure Clang, patches the source code (fixes `CASS`, `TRACE_INCLUDE_PATH` and VDSO errors), injects the required container namespaces via `scripts/config`, compiles it using LLVM, and automatically repacks it into a `boot.img` via Magiskboot (Header v3 compatibility).
  - **Notice (Wi-Fi Pentesting):** The script also injects Mediatek (`MT7601U`) and Ralink external USB Wi-Fi drivers directly into the kernel (`=y`) to bypass Android's strict ABI/Symbol Mismatch (`CONFIG_MODVERSIONS`) checks when attempting to load them as external modules. **Warning:** This breaks the proprietary Qualcomm internal Wi-Fi driver. Use this kernel if you plan to use an external USB Wi-Fi card (like for `airmon-ng` pentesting) and don't mind losing the internal Wi-Fi capability.
- `kernel.config`: A base working configuration for the Moto G84.
- `BUG_REPORT.md`: A detailed report of the compilation errors found in the original kernel source and the workarounds applied in the script.

## Requirements
- Linux environment (Ubuntu / Arch / etc).
- An extracted `magisk_patched.img` or `boot.img` from your current ROM.
- `magiskboot` (The script automatically attempts to extract it from a local `Magisk.apk` if not present).

## How to build
1. Place your base `magisk_patched.img` (or standard `boot.img`) in the path defined in the script (default: `/home/efzevios/lineageos_moto_g84/magisk_patched.img`).
2. Run the build script:
   ```bash
   chmod +x auto_update_g84_kernel.sh
   ./auto_update_g84_kernel.sh
   ```
3. Once completed, the final patched boot image will be outputted to `/home/efzevios/lineageos_moto_g84/droidspaces_magisk_patched.img`.
4. Flash it via fastboot or the Magisk App.
