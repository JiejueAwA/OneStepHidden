# Changelog

## v1.0.2 — 2026-12-19

- 本地 `python build.py` 默认使用 `JiejueAwA/OneStepHidden` 的 `updateJson`，与 GitHub Release 工作流一致；`--repo` / `ONESTEPHIDDEN_REPO` / `GITHUB_REPOSITORY` 可覆盖仓库。
- 安装全新安装或更新 TEESimulator-RS 时，自动把 `/data/adb/tricky_store/keybox_update.conf` 的 `enabled` 写为 `0`，即默认关闭「证书自动更新 → 启动自动更新」，避免已注入的 keybox 被后台更新器覆盖；原有 `source`、`custom_url`、`interval_hours`、`installed_sha256` 等其他配置保留。
- 该安全项是更新模式配置不重写规则的明确例外：更新模式仍不改写其他配置，但 TEESimulator 被更新时会强制把启动自动更新关掉；BL 回锁保护跳过 TEESimulator 时完全不触碰该配置。
- 新增内置 `TEE_Auto-ToolBox_v1.0`（模块 ID `TEE_Auto-ToolBox`，versionCode `20261201`）：全新安装与更新模式都始终安装/更新（像 Printx_Rubbish 一样，旧环境升级也会收到这个新工具箱）。OneStepHidden 只安装其模块包，不写它的任何配置，由用户自行探索。
- 安装开头新增音量键选择：未安装 MT 管理器时询问是否自动安装并配置；已安装 MT 管理器时只询问是否重新配置 MT2 目录，不重装。音量加＝是，音量减＝否，等待超时/无法读取音量键按否处理。
- 选择“是”时生成 `/sdcard/<8位随机十六进制字符>-MT`，通过 MT 管理器自己的默认 SharedPreferences 键 `mt2_path` 写入（保留其他偏好），并创建对应目录；不迁移旧 `/sdcard/MT2` 中的文件。
- 默认包不内置 MT 管理器 APK：选择“是”时从 MT 官网（`https://pan.mt2.cn/apk/26120347`）下载 `MT2.26.12.apk` 并校验 SHA-256 后 `pm install -r`；新增 `OneStepHidden-<版本>-withMT.zip` 内置同版本 APK（SHA-256 固定校验），可离线完成安装。MT 相关失败只警告，不阻断 OneStepHidden 主安装。

## v1.0.1 — 2026-12-19

- 安装开始前检测 GitHub 最新 Release：如果当前安装包版本低于最新 Release，会打开最新 Release 页面（`/releases/latest`）并拒绝安装；同版本或更新版本继续；网络/解析失败只警告并继续离线安装。
- 安装 Zygisk Next 前检测已安装的 NyaZygisk / ReZygisk：命中则先写入 KernelSU 的 `remove` 卸载标记，再继续安装 Zygisk Next。NyaZygisk 复用 `zygisksu` 目录，会由随后的 Zygisk Next 安装直接替换；ReZygisk 的 `remove` 标记保留到下次重启由 KernelSU 清理。
- 更新模式、FuseHide 排除、配置不重写、挂载变体不切换、伪回锁保护等 v1.0.0 逻辑全部保留。

## v1.0.0 — 2026-12-18

`d3Ck's OneStepHidden` 首次发布（模块 ID `onekeyhidden`）。

- 按固定顺序自动安装 Zygisk Next、HMA-OSS Zygisk、HMA UID Fake、Play Integrity Fix、TEESimulator-RS、PathMask、FuseHide 以及 NoMount / Hybrid Mount。
- 自动识别小米/红米与联发科设备，按设备条件跳过 PathMask 并设置 TEESimulator Soter 开关。
- 新增临时 Root / 伪回锁保护：优先读取内核原始 `/proc/bootconfig`、`/proc/cmdline` 判定 BL 状态（避免 PIF 的属性伪装误导），再回退到 `ro.boot.*`；只把已启用的专门 BL 隐藏模块（NoHello、SUSFS、Shamiko 等）算作 BL 隐藏模块。若显示回锁且没有已启用的 BL 隐藏模块，则跳过 TEESimulator、PIF、PathMask 的安装/更新与全部配置（已有模块/配置不删除）。
- 新增更新模式：安装前若 `zygisksu`、`hma_oss_zygisk`、`hma-uidfake` 均已存在，只更新当前已安装且本包含有载荷的模块；不补装缺失模块，不更新 FuseHide，不重写任何配置，也不重新运行 PIF autopif / FuseHide 首启快照。挂载元模块只更新已安装的原变体；禁用标记保留；伪回锁保护在更新模式下继续跳过已安装的 TEESimulator/PIF/PathMask。
- 始终安装路径清理模块 `Printx_Rubbish`（原 `A-循环清理乱拉屎的文件夹_22.zip`）：移除会等待音量键的旧安装器并用普通非交互解压，保留全部运行文件与已有配置。
- 按 KMI 精确选择 PathMask；默认以 5.10 为 NoMount / Hybrid Mount 内核分界，可用 `/data/adb/onekeyhidden.conf` 调整。
- 自动配置 Zygisk Next 匿名内存与仅挂载还原策略，写入 TEESimulator keybox 与 Soter 开关。
- 首次开机运行 PIF `autopif.sh` 获取最新随机模板，并关闭 `spoofVendingBuild` 以确保 `spoofVendingSdk` 实际生效。
- 首次开机在 MediaProvider 启动前写入 FuseHide 注入快照，打开两项全隐藏开关并保留默认可见例外。
- 内置 18 个载荷文件的 SHA-256 校验，新增 GitHub Release 自动构建、草稿上传后发布及 `update.json` 自动更新。
