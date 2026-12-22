# Changelog

## v1.0.7 — 待发布

- 新增 OneStepHidden **WebUI**（`webroot/index.html`、`style.css`、`app.js`）：提供 Miuix 风格的浅色/深色设置界面，第一版先展示 PathMask 功能开关，其他设置区域留给后续功能。
- 新增 **「解锁后自动热重载 PathMask」** 开关（默认**开启**）：通过 KernelSU WebUI 桥接调用 `bin/webui.sh`，读写 `/data/adb/onekeyhidden/webui.conf` 的 `pathmask_auto_reload=1/0`；缺少配置或键时默认返回开启，写入时校验值并保留其他配置行。`selection.env` 之外可用 `okh_webui_setting_get` / `okh_webui_setting_set` 读取和写入。
- 自动热重载的解锁检测与 PathMask 执行逻辑尚未接入，本版先完成 WebUI 与开关持久化；待完整功能完成后再发布正式 v1.0.7。

## v1.0.6 — 2026-12-22

- **fgetpriority 更换为 Tosya**：内置载荷改为 `03-tosya.zip`（模块 ID `tosya`，v0.7.0-10215，`versionCode=10215`）。旧 `fgetpriority` 会在安装第一步自动写入 `remove` 标记（无需确认；`modules_update/fgetpriority` 也补写），随后在存在唯一匹配 KMI 时安装/更新 Tosya；KMI 不唯一或无匹配（例如 Mi 10 Pro 的 4.19）时跳过，避免进入 Tosya 的 120 秒音量键选 KMI 交互。`selection.env` 记录 `UPDATE_TOSYA`、`TOSYA_KMI`、`TOSYA_SUPPORTED`、`LEGACY_FGETPRIORITY_MARKED`。
- **PathMask 回滚到 v2.8.3（versionCode 59）**：8 个 KMI 载荷全部换回 2.8.3。仅更新模式、原有 PathMask 安装/厂商/KMI 条件满足且已安装版本高于本包 2.8.3 时，用音量键询问「检测到已安装 PathMask <旧版本>，本包为 2.8.3，是否回退？」；音量加＝回退，音量减/超时＝跳过。确认回退后再询问「是否清除 PathMask 数据后回退？」；音量加＝先删除 `/data/adb/pathmask` 再回退，音量减/超时＝保留数据直接回退。`selection.env` 记录 `PATHMASK_ROLLBACK`、`PATHMASK_CLEAR_DATA`、`PATHMASK_INSTALLED_VERSION`、`PATHMASK_PAYLOAD_VERSION`。已安装版本不高于 2.8.3 时仍按原规则静默更新。
- **MT 管理器更新到 2.26.13（versionCode 26122081）**：withMT 内置 APK 改为 `mt/MT2.26.13.apk`（SHA-256 `44eb58584727b27161c502b9ced19166121877225ef3e8718904271ffa271058`）；默认版下载地址改为 `https://pan.mt2.cn/apk/26122081`，继续校验固定 SHA-256 后再安装。若已安装官方 `bin.mt.plus` 的 versionCode 低于 26122081，会用 `dumpsys package` 读取版本并提示“更新 MT 管理器并重新配置 MT2 目录”；音量加＝更新并配置（withMT 用包内 APK，默认版下载），音量减/超时＝不更新不改目录。已是最新或共存版仍保持原来的只重新配置、不重装行为。
- 版本号升级为 `v1.0.6` / `versionCode=10007`；其余 v1.0.5 功能（Zygisk Next 排除列表强制关闭、HMA UID Fake 自动卸载、I/O Hide、TEE_Auto keybox 保护等）保持不变。

## v1.0.5 — 2026-12-20

- 旧 **HMA UID Fake（`hma-uidfake`）** 已被上游拆分；安装第一步会**无需询问、自动写入 `remove` 标记卸载旧模块**（全新/更新模式均执行，并补写 `modules_update/hma-uidfake/remove`），由两个新模块替代：
  - **fgetpriority v0.0.7**（模块 ID `fgetpriority`，`03-fgetpriority.zip`）：按内核 KMI 安装；仅支持当前载荷包含的 `android12-5.10`、`android13-5.10`、`android13-5.15`、`android14-5.15`、`android14-6.1`、`android15-6.6`、`android16-6.12`、`android17-6.18`。没有匹配 KMI（例如 Mi 10 Pro 的 4.19）时静默跳过，不安装无法加载的 LKM；`selection.env` 记录 `FGETPRIORITY_KMI` / `FGETPRIORITY_SUPPORTED`。
  - **I/O Hide v2.0.1**（模块 ID `zygisk_iohide`，`11-zygisk_iohide.zip`）：Zygisk 模块，所有内核都安装/更新（包括更新模式不新增旧规则时的替代安装）。
  - 旧的 HMA-OSS Zygisk 仍保留并正常更新；旧的 HMA UID Fake 不再安装/更新，也不再出现在“伪回锁误装模块”询问列表（它会在第一步被无条件标记卸载）。
- **强制关闭 Zygisk Next 全部排除列表策略**：无论全新、更新还是 BL 回锁保护，都写入并校验 `/data/adb/zygisksu/denylist_enforce=0`（disabled）和 `/data/adb/zygisksu/denylist_policy=0`；`selection.env` 记录 `ZYGISK_DENYLIST_FORCE=disabled`。全新的 `memory_type=1` 维持原样。
- **PathMask 更新到 v2.9.3（versionCode 63）**：8 个 KMI 载荷全部替换。更新保持静默，仅在设备未触发 BL 回锁保护、未触发小米/红米或联发科跳过条件且已安装 PathMask、本机 KMI 有匹配载荷时照常更新；其它情况保持不更新/不安装。`selection.env` 的 `PATHMASK_REQUIRED` / `PATHMASK_KMI` 继续记录实际动作。
- 版本号 `v1.0.5` / `versionCode=10006`。

## v1.0.4fix — 2026-12-19

- 修复 v1.0.4 在真机上安装失败：未设置 `OKH_COPYRIGHT_DELAY` 时，版权声明后把空字符串传给 `sleep`（`sh: invalid number ''`），KernelSU 报 `Failed to install module script`，安装停在版权声明处，模块仍停留在旧版本。现在未设置或非法时都会正确回退为 2 秒；新增 `okh_copyright_delay_seconds()` 及单元测试覆盖未设置/0/非法值。
- 版本号升级为 `v1.0.4fix` / `versionCode=10005`；版本校验和版本门禁现在支持 `v数字.数字.数字fix` 热修复后缀（`v1.0.4fix` 大于 `v1.0.4`、小于 `v1.0.5`）。
- 其余功能与 v1.0.4 相同；默认版与 withMT 版均重新构建发布。

## v1.0.4 — 2026-12-19

- 更新模式现在会识别 FuseHide 后端：
  - **已启用 LSPosed / libxposed 版 FuseHide**（通过 FuseHide 的 `lsp_scope_enabled` 标记，或 LSPosed 数据库 `/data/adb/lspd/config/modules_config.db` 的 `modules` / `modules_state` 中 FuseHide 处于启用且已给 MediaProvider 作用域）→ 覆盖安装内置 Zygisk 版 FuseHide；在 LSPosed 数据库中关闭 `io.github.xiaotong6666.fusehide`，清掉 `lsp_scope_enabled` 和自禁用 `disable` 标记让 Zygisk 后端重新启用，并重新写入 FuseHide 隐藏配置/快照。更新模式原先的 `update_only` 保留，PIF autopif 仍不重跑；若安装时无法写 FuseHide 快照，会写 `fusehide_reconfigure` 让 `post-fs-data.sh` 开机前重试。
  - **已安装 Zygisk 版 FuseHide**（`zygisk_fusehide`，且没有启用 LSPosed 版）→ 按正常更新规则更新模块包，保留现有隐藏配置，不再像 v1.0.3 那样排除。
  - **两者都没有** → 更新模式用音量键询问“未检测到零宽修复 是否安装”：音量加＝安装 Zygisk 版并立即配置，音量减＝跳过，超时或读不到按键＝跳过；`selection.env` 记录 `FUSEHIDE_INSTALL_REQUESTED`，只在用户选“是”时新装。
- 全新安装 HMA-OSS 时，不阻止其自带管理器桌面应用安装：载荷和上游 `customize.d/35-install-manager-app.sh` 保持原样，仍会执行 `pm install --user ... manager.apk`；测试固定检查该步骤和 `manager.apk` 存在。
- 伪回锁保护扩展到 **TEE_Auto-ToolBox 的自动 keybox**：BL 回锁保护命中时，全新安装/更新模式都不安装或更新 TEE_Auto-ToolBox；若它已安装，则把 `/data/adb/TEE_Auto-ToolBox/rkp/` 的 `auto_sign`、`auto_sign.pending`、`auto_sign_keybox.xml` 移到 `*.disabled-by-onekeyhidden`，阻止其 boot hook/cron 自动生成或安装 keybox。保护解除后再次运行会恢复这些状态文件（若用户已重新创建同名文件则不覆盖）。
- 更新模式的判定缩短为：只要 `/data/adb/modules/Printx_Rubbish/` 已安装（`module.prop` 存在且未带 `remove`）就进入更新模式，不再要求 `zygisksu` + `hma_oss_zygisk` + `hma-uidfake` 三者同时存在。
- 内核严格低于 5.10（不含 5.10）时：跳过安装/更新 `hma-uidfake`（HMA UID Fake），已安装则写入 `remove` 标记；结尾提示“当前内核KMI过低，无法使用HMA FakeUID 已跳过安装 请自行寻找同类模块代替”。HMA-OSS Zygisk 和其它模块保持原规则。
- 清理旧模块：检测到 `/data/adb/teesim` 就 `rm -rf` 删除，并扫描模块 ID `teesim`（JingMatrix/TEESimulator）写入 `remove`；检测到 `/data/adb/fuckgetpriority` 就删除，并扫描模块 ID `fuckgetpriority`（Kill UID Seccomp）写入 `remove`。对应的 `modules_update/...` 目录也会补写 `remove` 标记；不触碰内置 `tricky_store` 或用户其它配置目录。
- 若 BL 回锁保护命中且仍检测到已安装的 PIF、`tricky_store`、`pathmask` 或 `TEE_Auto-ToolBox`，会通过音量键询问是否清除：“检测到您错误的安装到了伪回锁不需要的模块，是否清除？”音量加＝是（为这些模块写入 `remove` 标记）、音量减＝否、超时按否；只标记卸载，不直接删除配置。
- 修复 withMT 版 MT 管理器安装可靠性：音量键读取不再硬依赖 PATH 中的 `timeout` 命令，找不到时会改用 KernelSU/Magisk busybox 的 `timeout`（仍不支持则明确记录 `unavailable` 并按否处理）；MT 管理器 APK 改用 `pm install -r --user 0`，并把 `pm` 返回码与输出写入 `install.log`，方便定位安装失败原因。`selection.env` 的 `MT_MANAGER_CHOICE` / `MT_MANAGER_RESULT` 可判断是否因未按键、超时、下载、校验或 pm 安装失败。
- 安装时版权/不可贩卖声明显示后会停留 **2 秒**再继续安装（默认 `OKH_COPYRIGHT_DELAY=2`，可在测试环境覆盖）。

## v1.0.3 — 2026-12-19

- 更新内置 **NoMount** 模块：从 v2.3.1 (785) 升级到 **v2.4.0 (875)**，载荷来自 `261219/COMMON/Mount/NoMount-v2.4.0-release-875.zip`（固定 SHA-256 `4cdba64f9ae475de7b9cae0a698f22f8637cc70a8d47526c298a215da40ad8ce`）；NoMount 自己的 `module.prop`、模块 ID `nomount`、安装脚本与 WebUI 均保持上游原样。
- 本版只更新 NoMount 载荷，其他模块载荷、默认版/withMT 版构建逻辑、TEESimulator keybox 自动更新关闭、TEE_Auto-ToolBox、MT 管理器音量键选择等 v1.0.2 逻辑均保持不变。
- 更新源仍指向不含 MT 的默认版；`withMT` 依旧是 Release 上的独立手动下载资产。
- 国内网盘转存：https://d3ck.lanzouw.com/b0xxu033i 密码：`d3ck`
- 新增 `LICENSE` 自定义许可证：仅作者名号“解决鸭子、解决不了鸭子、d3Ck、鸭子二号铺”可以商用；其他人不可商业使用或贩卖，再分发须保留许可证和署名。
- 安装屏幕输出与 `/data/adb/onekeyhidden/install.log` 均加入“不可贩卖”和四位作者名号声明；构建的默认版与 withMT 版 ZIP 都会包含 `LICENSE`。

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
