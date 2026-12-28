# d3Ck's OneStepHidden

[简体中文](README.md) | 繁體中文（香港） | [English](README.en_US.md)

**d3Ck's OneStepHidden** 是給 **KernelSU / SukiSU 及其 KSU 分支** 使用的一鍵安裝與設定模組。它把隱藏、完整性、掛載與清理相關功能整合在一起，刷入模組後自動完成安裝與設定，重新啟動即可使用；模組 ID 為 `onekeyhidden`。

## 作用

- 統一安裝並管理多個隱藏相關組件，不需要逐一刷入子模組。
- 根據本機內核、Android 版本、Root 環境與廠商條件自動選擇可用功能，並跳過不相容項目。
- 內置 WebUI，可在 KernelSU 管理器中查看狀態、切換功能、修改設定及查看日誌。

## 功能

- 內置 **Play Integrity Fix**、**TEE Simulator**、**FuseHide**、**I/O Hide**、**Tosya**、**Printx_Rubbish** 與 **RKP 簽發**。
- **PathMask** 條件安裝與更新；內核低於 5.10 使用 **Hybrid Mount**，5.10 及以上使用 **NoMount**（需有匹配載荷）。
- **軟重啟**（內核 ≥5.10）、**PathMask 自動重載**、**Tosya 同步**、**FuseHide 管理器入口**。
- 安裝時會檢查並修復 `/data/adb/modules` 的 777 權限為 755，避免 Viola 無法載入 Tosya（`load: Permission denied (-13)`）。
- 無法自動識別 KMI 時可用音量鍵手動選擇載荷：`4.xx`、`5.10a12`、`5.10a13`、`5.15a13`、`5.15a14`、`6.1a14`、`6.6a15`、`6.12a16`、`6.18a17`；選擇 `4.xx` 時使用 Hybrid Mount 的 4 系內核方式。
- 自動跳過不相容項目：內核低於 5.10 時停用 Tosya 與軟重啟；KernelSU UAPI 低於 7 時跳過 Zygisk Next，並在沒有其他 Zygisk 環境時跳過 HMA-OSS。
- WebUI 支援 **简体中文 / 繁體中文（香港） / English**；FuseHide 管理器 APK 與 HMA-OSS 管理器 APK 會自動安裝或補裝。

## 下載與連結

- [GitHub Releases（最新版）](https://github.com/JiejueAwA/OneStepHidden/releases/latest)：預設版與 withMT 版均在此下載，內含 ZIP 與 SHA-256 校驗檔案。
- [原始碼倉庫](https://github.com/JiejueAwA/OneStepHidden)
- [更新記錄 CHANGELOG](CHANGELOG.md)
- [許可證 LICENSE](LICENSE)
- 國內網盤轉存：https://d3ck.lanzouw.com/b0xxu033i （密碼：`d3ck`）
- `dist/` 中是構建產物；`withMT` 版額外內置 MT 管理器 APK，預設版不包含。

## 使用說明

1. 在已 root 的 KernelSU / SukiSU 管理器中開啟「模組 → 安裝」，刷入 ZIP。
2. 安裝完成後**正常重啟**裝置一次。
3. 首次開機保持聯網一小段時間，讓內置 PIF 在背景完成設定。
4. 開啟模組 WebUI 可查看狀態、功能開關與日誌；安裝日誌位於 `/data/adb/onekeyhidden/install.log`，選擇結果位於 `/data/adb/onekeyhidden/selection.env`。
5. 安裝過程中可能透過音量鍵詢問 MT 管理器設定或顯示 KMI 選擇選單，按螢幕提示操作即可。

**系統要求**：arm64、Android 12+，僅支援 KernelSU / SukiSU（不支援 Magisk、APatch、recovery），安裝時系統須已完成開機。首次使用請保留日誌，並確保有可恢復的 boot 映像。

## 已驗證與未驗證

以下機型均已用 OneStepHidden 完成真機實測並全部通過：

| 機型 | 系統 | 內核 |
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

未驗證：上表之外的機型、系統版本與內核組合尚未逐一真機驗證。

## 版權與許可證

本專案採用 [LICENSE](LICENSE) 中的 **OneStepHidden 自訂許可證**：只有作者名號 **解决鸭子、解决不了鸭子、d3Ck、鸭子二号铺** 可以商業使用本軟體並獲利；其他個人或組織不得商業使用、出售、販賣、付費分發或藉此獲利。非商業的個人使用、複製、修改及再分發須保留許可證和作者署名，不得冒用作者名號或暗示獲得背書。

安裝時會顯示：**不可販賣；僅作者可以商用，其他人不可商業使用或販賣；如非「解决鸭子」「解决不了鸭子」「d3Ck」「鸭子二号铺」均非本人**。
