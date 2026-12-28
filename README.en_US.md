# d3Ck's OneStepHidden

[简体中文](README.md) | [繁體中文（香港）](README.zh_HK.md) | English

**d3Ck's OneStepHidden** is a one-click installer and configurator for **KernelSU / SukiSU and KSU forks**. It brings hiding, integrity, mount and cleanup components together: flash the module, let it install and configure everything, then reboot. The module ID is `onekeyhidden`.

## What it does

- Installs and manages the hiding-related components as one package instead of individual submodules.
- Selects the available features automatically from the kernel, Android version, root environment and vendor conditions, and skips incompatible parts.
- Includes a WebUI in KernelSU Manager for status, feature toggles, configuration and logs.

## Features

- Built-in **Play Integrity Fix**, **TEE Simulator**, **FuseHide**, **I/O Hide**, **Tosya**, **Printx_Rubbish** and **RKP signing**.
- Conditional **PathMask** install/update; **Hybrid Mount** on kernels below 5.10 and **NoMount** on 5.10+ when a matching payload is available.
- **Soft reboot** (kernel ≥5.10), **PathMask auto-reload**, **Tosya sync** and the **FuseHide manager entry**.
- Checks `/data/adb/modules` during installation and repairs 777 permissions to 755 so Viola can load Tosya (`load: Permission denied (-13)`).
- If automatic KMI detection fails, a volume-key menu offers `4.xx`, `5.10a12`, `5.10a13`, `5.15a13`, `5.15a14`, `6.1a14`, `6.6a15`, `6.12a16` and `6.18a17`; choosing `4.xx` uses the 4-series Hybrid Mount path.
- Components that cannot work are skipped automatically: Tosya and soft reboot below kernel 5.10; Zygisk Next on KernelSU UAPI below 7; and HMA-OSS when no Zygisk framework is available.
- WebUI languages: **简体中文 / 繁體中文（香港） / English**. The FuseHide and HMA-OSS manager APKs are installed or repaired automatically.

## Downloads and links

- [GitHub Releases (latest)](https://github.com/JiejueAwA/OneStepHidden/releases/latest): both default and withMT builds, with SHA-256 checksum files.
- [Source repository](https://github.com/JiejueAwA/OneStepHidden)
- [CHANGELOG](CHANGELOG.md)
- [LICENSE](LICENSE)
- China mirror: https://d3ck.lanzouw.com/b0xxu033i (password: `d3ck`)
- `dist/` contains build artifacts. The `withMT` build bundles the MT Manager APK; the default build does not.

## Usage

1. In rooted KernelSU / SukiSU Manager, choose Modules → Install and flash the ZIP.
2. Perform one **normal reboot** after installation.
3. Keep the device online briefly after boot so the built-in PIF can finish its background setup.
4. Open the module WebUI for status, toggles and logs. Install logs are at `/data/adb/onekeyhidden/install.log`; selections are in `/data/adb/onekeyhidden/selection.env`.
5. Volume-key prompts may ask about MT Manager settings or show the KMI menu during installation; follow the on-screen instructions.

**Requirements:** arm64, Android 12+, KernelSU / SukiSU only (Magisk, APatch and recovery are not supported), and Android must have finished booting before installation. Keep logs on first use and make sure a recoverable boot image is available.

## Verified and unverified

The following devices have passed real-device testing with OneStepHidden:

| Device | OS | Kernel |
| --- | --- | --- |
| Xiaomi 10 Pro | Android 16 (ColorOS 16.0.5) | 4.19 |
| Xiaomi 10 Pro | Android 15 / 16 / 17 (HyperOS 2 / 3 / 4) | 4.19 |
| Xiaomi 12 | Android 15 (HyperOS 3) | 5.10a12 |
| Xiaomi 13 | Android 17 (HyperOS 4.0.100.2) | 5.15a13 (unofficial) |
| Xiaomi 13 | Android 16 (HyperOS 3) | 5.15a13 (official) |
| Xiaomi 15 | Android 17 (HyperOS 4) | 6.6a15 |
| Redmi K50 Gaming | Android 15 (HyperOS 3) | 5.10a12 |
| Redmi K70 | Android 16 (HyperOS 3) | 5.15a13 |
| Redmi K80 | Android 17 (HyperOS 4) | 6.1a14 |
| Redmi KPad 1 | Android 16 (HyperOS 3) / Android 17 (HyperOS 4) | 6.6a15 |
| Redmi KPad 2 | Android 16 (HyperOS 3) / Android 17 (HyperOS 4) | 6.12a16 |
| Redmi K90 | Android 17 (HyperOS 4) | 6.6a15 |
| Redmi K90 Max | Android 16 (HyperOS 3) / Android 17 (HyperOS 4) | 6.12a16 |
| OnePlus Ace Pro / Ace 2 / Ace 2V | Android 15 (ColorOS 15) | 5.10a12 |
| OnePlus Ace 3 Pro / Ace 5 | Android 16 (ColorOS 16.0.0–16.0.10) | 6.1a14 |
| OnePlus Ace 2 Pro / Ace 3 / OPPO Find X6 Pro | Android 15 (ColorOS 15) / Android 16 (ColorOS 16) | 5.15a13 |
| OnePlus Ace 5 Pro / Ace 6 / Ace 7 | Android 16 (all ColorOS 16) / Android 17 (ColorOS 17) | 6.6a15 |
| OnePlus Ace 6T / Ace 7 Pro / OnePlus 15 | Android 16 (all ColorOS 16) / Android 17 (ColorOS 17) | 6.12a16 |

Unverified: device, OS and kernel combinations not listed above have not been individually tested on a physical device.

## Copyright and license

This project uses the **OneStepHidden custom license** in [LICENSE](LICENSE): only the author names **解决鸭子、解决不了鸭子、d3Ck、鸭子二号铺** may commercially use this software and profit from it. Other individuals or organizations may not use it commercially, sell it, distribute it for a fee or profit from it. Non-commercial personal use, copying, modification and redistribution must keep the license and author attribution, and must not impersonate the author names or imply endorsement.

The installer displays: **Not for sale; only the author may use it commercially; others may not commercially use or sell it. If the name is not “解决鸭子”, “解决不了鸭子”, “d3Ck” or “鸭子二号铺”, it is not the author.**
