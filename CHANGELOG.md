# Changelog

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
