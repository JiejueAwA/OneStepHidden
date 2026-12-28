# d3Ck's OneStepHidden v1.0.7fix

[简体中文](README.md) | [繁體中文（香港）](README.zh_HK.md) | English

One-click installer and configurator for **KernelSU / SukiSU (and KSU forks)**. Module ID: `onekeyhidden`; version: `v1.0.7fix`; versionCode: `10009`; build: `MavBPwEP`.

## Downloads

- Default build: `dist/OneStepHidden-v1.0.7fix.zip`
- withMT build (bundles the MT Manager APK): `dist/OneStepHidden-v1.0.7fix-withMT.zip`
- GitHub Release: https://github.com/JiejueAwA/OneStepHidden/releases/tag/v1.0.7fix
- Full changelog: [CHANGELOG.md](CHANGELOG.md)

## Installation

1. Flash the ZIP in KernelSU / SukiSU Manager → Modules → Install.
2. Perform one **normal reboot** after installation.
3. Keep the device online briefly after boot so the built-in PIF background task can finish its setup. Logs are in `/data/adb/onekeyhidden/`.

Requires arm64 and Android 12+. Tosya and soft reboot are disabled on kernels older than 5.10. When KernelSU UAPI is below 7, Zygisk Next is skipped automatically, and HMA-OSS is also skipped when no other usable Zygisk framework exists.

## What's new in v1.0.7fix

- Version comparison now accepts Release tags with an 8-character build suffix such as `v1.0.7-Wp8JRgRQ`.
- Fixed the installer step counter (no more “installed 3 / expected 4” mismatch).
- If KMI detection fails, the installer offers a volume-key menu: `4.xx`, `5.10a12`, `5.10a13`, `5.15a13`, `5.15a14`, `6.1a14`, `6.6a15`, `6.12a16`, `6.18a17`. Selecting `4.xx` uses the 4-series Hybrid Mount path.
- Zygisk Next is skipped when KernelSU UAPI is below 7, and HMA-OSS is skipped when no Zygisk framework is available.
- Fixed FuseHide manager APK installation/launch; the manager APK is now bundled as `payload/fusehide-manager.apk`.
- HMA-OSS manager APK installation/upgrade now has an automatic fallback.
- Removed the TEE_Auto-ToolBox payload, prompts and runtime code; the built-in RKP feature remains.
- If `/data/adb/modules` is 777 and Viola rejects Tosya (`load: Permission denied (-13)`), installation and boot-time post-fs-data automatically repair it to 755.

## Main features

- Built-in Play Integrity Fix, TEE Simulator, FuseHide, I/O Hide, Tosya, Printx_Rubbish and RKP signing.
- Conditional PathMask install/update; Hybrid Mount on kernels below 5.10 and NoMount on 5.10+ when a matching payload is available.
- WebUI languages: Simplified Chinese, Traditional Chinese (Hong Kong) and English.
- Extras: soft reboot (kernel ≥5.10), PathMask auto-reload, Tosya sync, FuseHide manager entry.

## Verified and unverified

The following devices have passed real-device testing with OneStepHidden v1.0.7fix:

| Device | OS | Kernel |
| --- | --- | --- |
| Xiaomi 10 Pro | Android 16 (ColorOS 16.0.5) | 4.19 |
| Xiaomi 10 Pro | Android 15 / 16 / 17 (HyperOS 2 / 3 / 4) | 4.19 |
| Xiaomi 12 | Android 15 (HyperOS 3) | 5.10 (android12) |
| Xiaomi 13 | Android 17 (HyperOS 4.0.100.2) | 5.15 (android13, unofficial) |
| Xiaomi 13 | Android 16 (HyperOS 3) | 5.15 (android13, official) |
| Xiaomi 15 | Android 17 (HyperOS 4) | 6.6 (android15) |
| Redmi K50 Gaming | Android 15 (HyperOS 3) | 5.10 (android12) |
| Redmi K70 | Android 16 (HyperOS 3) | 5.15 (android13) |
| Redmi K80 | Android 17 (HyperOS 4) | 6.1 (android14) |
| Redmi KPad 1 | Android 16 (HyperOS 3) / Android 17 (HyperOS 4) | 6.6 (android15) |
| Redmi KPad 2 | Android 16 (HyperOS 3) / Android 17 (HyperOS 4) | 6.12 (android16) |
| Redmi K90 | Android 17 (HyperOS 4) | 6.6 (android15) |
| Redmi K90 Max | Android 16 (HyperOS 3) / Android 17 (HyperOS 4) | 6.12 |
| OnePlus Ace Pro / Ace 2 / Ace 2V | Android 15 (ColorOS 15) | 5.10 (android12) |
| OnePlus Ace 3 Pro / Ace 5 | Android 16 (ColorOS 16.0.0–16.0.10) | 6.1 |
| OnePlus Ace 2 Pro / Ace 3 / OPPO Find X6 Pro | Android 15 (ColorOS 15) / Android 16 (ColorOS 16) | 5.15 (android13) |
| OnePlus Ace 5 Pro / Ace 6 / Ace 7 | Android 16 (all ColorOS 16) / Android 17 (ColorOS 17) | — |
| OnePlus Ace 6T / Ace 7 Pro / OnePlus 15 | Android 16 (all ColorOS 16) / Android 17 (ColorOS 17) | — |

Unverified: device, OS and kernel combinations not listed above have not been individually tested on a physical device. Keep installation logs on first use and ensure a recoverable boot image is available.
