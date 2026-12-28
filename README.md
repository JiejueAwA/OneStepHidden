# d3Ck's OneStepHidden

简体中文 | [繁體中文（香港）](README.zh_HK.md) | [English](README.en_US.md)

**d3Ck's OneStepHidden** 是面向 **KernelSU / SukiSU 及其 KSU 分支** 的一键安装与配置模块。它把隐藏、完整性、挂载与清理相关的功能整合在一起，刷入模块后自动完成安装和配置，重启即可使用；模块 ID 为 `onekeyhidden`。

## 作用

- 统一安装并管理多个隐藏相关组件，不需要逐个刷入子模块。
- 根据本机内核、Android 版本、Root 环境和厂商条件自动选择可用功能，并跳过不兼容项。
- 自带 WebUI，可在 KernelSU 管理器中查看状态、切换功能、修改配置和查看日志。

## 功能

- 内置 **Play Integrity Fix**、**TEE Simulator**、**FuseHide**、**I/O Hide**、**Tosya**、**Printx_Rubbish** 与 **RKP 签发**。
- **PathMask** 条件安装与更新；内核低于 5.10 使用 **Hybrid Mount**，5.10 及以上使用 **NoMount**（需有匹配载荷）。
- **软重启**（内核 ≥5.10）、**PathMask 自动重载**、**Tosya 同步**、**FuseHide 管理器入口**。
- 安装时会检查并修复 `/data/adb/modules` 的 777 权限为 755，避免 Viola 无法加载 Tosya（`load: Permission denied (-13)`）。
- 无法自动识别 KMI 时可用音量键手动选择载荷：`4.xx`、`5.10a12`、`5.10a13`、`5.15a13`、`5.15a14`、`6.1a14`、`6.6a15`、`6.12a16`、`6.18a17`；选择 `4.xx` 时使用 Hybrid Mount 的 4 系内核方式。
- 自动跳过不兼容项：内核低于 5.10 时停用 Tosya 与软重启；KernelSU UAPI 低于 7 时跳过 Zygisk Next，并在没有其他 Zygisk 环境时跳过 HMA-OSS。
- WebUI 支持 **简体中文 / 繁體中文（香港） / English**；FuseHide 管理器 APK 与 HMA-OSS 管理器 APK 会自动安装或补装。

## 下载与链接

- [GitHub Releases（最新版）](https://github.com/JiejueAwA/OneStepHidden/releases/latest)：默认版与 withMT 版均在此下载，内含 ZIP 和 SHA-256 校验文件。
- [源码仓库](https://github.com/JiejueAwA/OneStepHidden)
- [更新记录 CHANGELOG](CHANGELOG.md)
- [许可证 LICENSE](LICENSE)
- 国内网盘转存：https://d3ck.lanzouw.com/b0xxu033i （密码：`d3ck`）
- `dist/` 中是构建产物；`withMT` 版额外内置 MT 管理器 APK，默认版不包含。

## 使用说明

1. 在已 root 的 KernelSU / SukiSU 管理器中打开「模块 → 安装」，刷入 ZIP。
2. 安装完成后**正常重启**设备一次。
3. 首次开机保持联网一小段时间，让内置 PIF 在后台完成配置。
4. 打开模块 WebUI 可查看状态、功能开关和日志；安装日志位于 `/data/adb/onekeyhidden/install.log`，选择结果位于 `/data/adb/onekeyhidden/selection.env`。
5. 安装过程中可能通过音量键询问 MT 管理器设置或显示 KMI 选择菜单，按屏幕提示操作即可。

**系统要求**：arm64、Android 12+，仅支持 KernelSU / SukiSU（不支持 Magisk、APatch、recovery），安装时系统须已完成开机。首次使用请保留日志，并确保有可恢复的 boot 镜像。

## 已验证与未验证

以下机型均已用 OneStepHidden 完成真机实测并全部通过：

| 机型 | 系统 | 内核 |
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

未验证：上表之外的机型、系统版本与内核组合尚未逐一真机验证。

## 版权与许可证

本项目采用 [LICENSE](LICENSE) 中的 **OneStepHidden 自定义许可证**：只有作者名号 **解决鸭子、解决不了鸭子、d3Ck、鸭子二号铺** 可以商业使用本软件并获利；其他个人或组织不得商业使用、出售、贩卖、付费分发或借此获利。非商业的个人使用、复制、修改及再分发须保留许可证和作者署名，不得冒用作者名号或暗示获得背书。

安装时会显示：**不可贩卖；仅作者可以商用，其他人不可商业使用或贩卖；如非“解决鸭子”“解决不了鸭子”“d3Ck”“鸭子二号铺”均非本人**。
