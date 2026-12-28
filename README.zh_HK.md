# d3Ck's OneStepHidden v1.0.7fix

[简体中文](README.md) | 繁體中文（香港） | [English](README.en_US.md)

給 **KernelSU / SukiSU（及其 KSU 分支）** 使用的一鍵安裝與設定模組。模組 ID：`onekeyhidden`，版本：`v1.0.7fix`，versionCode：`10009`，Build：`MavBPwEP`。

## 下載

- 預設版：`dist/OneStepHidden-v1.0.7fix.zip`
- withMT 版（額外內置 MT 管理器 APK）：`dist/OneStepHidden-v1.0.7fix-withMT.zip`
- GitHub Release：https://github.com/JiejueAwA/OneStepHidden/releases/tag/v1.0.7fix
- 完整更新記錄：[CHANGELOG.md](CHANGELOG.md)

## 安裝

1. 在 KernelSU / SukiSU 管理器的「模組 → 安裝」中刷入 ZIP。
2. 安裝完成後**正常重啟**一次。
3. 開機後保持聯網一小段時間，內置 PIF 會在背景完成設定；詳情可看 `/data/adb/onekeyhidden/install.log`。

需要 arm64 與 Android 12+。內核低於 5.10 時會停用 Tosya 與軟重啟；KernelSU UAPI 低於 7 時會自動跳過 Zygisk Next，沒有其他可用 Zygisk 框架時亦會跳過 HMA-OSS。

## v1.0.7fix 更新

- 版本比較會忽略 `v1.0.7-Wp8JRgRQ` 這類 8 位 Build 後綴，不再誤報版本或一直顯示「檢測版本」。
- 修正安裝步驟計數，不再出現「實際安裝模組 3，目標安裝模組 4」。
- 無法自動讀取 KMI 時可用音量鍵手動選擇 `4.xx`、`5.10a12`、`5.10a13`、`5.15a13`、`5.15a14`、`6.1a14`、`6.6a15`、`6.12a16`、`6.18a17`；選 `4.xx` 時使用 Hybrid Mount 的 4 系內核方式。
- KernelSU UAPI 低於 7 時自動跳過 Zygisk Next，並在沒有 Zygisk 時跳過 HMA-OSS。
- 修復 FuseHide 管理器無法安裝/啟動；管理器 APK 現在內置為 `payload/fusehide-manager.apk`。
- HMA-OSS 管理器 APK 會自動補裝或升級。
- 徹底移除 TEE_Auto-ToolBox 的載荷、提示及相關運行代碼；內置 RKP 保留。
- 若 `/data/adb/modules` 為 777 導致 Viola 無法載入 Tosya（`load: Permission denied (-13)`），安裝時與開機 post-fs-data 會自動修復為 755。

## 主要功能

- 內置 Play Integrity Fix、TEE Simulator、FuseHide、I/O Hide、Tosya、Printx_Rubbish 與 RKP 簽發。
- PathMask 條件安裝/更新；內核低於 5.10 使用 Hybrid Mount，5.10 及以上使用 NoMount（需有匹配載荷）。
- WebUI 支援簡體中文、繁體中文（香港）與 English。
- 輔助功能：軟重啟（內核 ≥5.10）、PathMask 自動熱重載、Tosya 同步、FuseHide 管理器入口。

## 已驗證與未驗證

以下機型均已用 OneStepHidden v1.0.7fix 完成真機實測並全部通過：

| 機型 | 系統 | 內核 |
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

未驗證：上表之外的機型、系統版本與內核組合尚未逐一真機驗證。首次使用請保留日誌，並確保有可恢復的 boot 映像。
