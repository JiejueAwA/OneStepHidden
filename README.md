# d3Ck's OneStepHidden v1.0.7fix

简体中文 | [繁體中文（香港）](README.zh_HK.md) | [English](README.en_US.md)

作者：**ds & d3Ck** ｜ 模块 ID：`onekeyhidden` ｜ versionCode：`10009` ｜ Build：`MavBPwEP` ｜ 本地项目目录：`OneKeyHidden/`

给 **KernelSU / SukiSU（及其 KSU 分支）** 用的一键安装、配置模块。把下面的 ZIP 当成普通模块刷入，重启一次；首次开机后它会自己完成 PIF 联网配置和 FuseHide 首次注入配置。

**默认版（不内置 MT 管理器 APK）：** `dist/OneStepHidden-v1.0.7fix.zip`（校验值在旁边的 `.sha256`）
**withMT 内置版（额外内置 MT 管理器 APK）：** `dist/OneStepHidden-v1.0.7fix-withMT.zip`（校验值在旁边的 `.sha256`）
两个包都包含 OneStepHidden 和所有常规子模块，只有是否内置 MT 管理器 APK 不同；`payload/` 是已经打进 ZIP 的原始模块包，**不要单独解压或刷 `payload/` 里的 ZIP**。

国内网盘转存：[https://d3ck.lanzouw.com/b0xxu033i](https://d3ck.lanzouw.com/b0xxu033i)，密码：`d3ck`。

## 使用

1. 在已 root 的 KernelSU / SukiSU 管理器中，选择「模块 → 安装」，刷入 `dist/OneStepHidden-v1.0.7fix.zip`；已安装旧版的话也可直接在管理器里检查更新到 v1.0.7fix。
2. 等安装脚本输出「安装和初始配置完成」，**重启设备**。本模块不会自动重启。
3. 重启后保持联网一小会儿，让 PIF 后台任务拉取最新随机模板；它不会弹窗，也不会阻塞开机。
4. 查看 `/data/adb/onekeyhidden/selection.env` 可确认本机条件和选择结果；查看 `install.log` / `pif.log` 可排查失败。

安装一开始会通过音量键询问 MT 管理器设置（音量加＝是，音量减＝否，不加按键超时按否）：没有 MT 管理器时问是否自动安装并配置；已经安装了 MT 管理器时只问是否重新配置它的 MT2 目录，不会重装。详见下方「MT 管理器与 MT2 目录」。

## 许可证与不可贩卖声明

本仓库使用 [LICENSE](LICENSE) 中的 **OneStepHidden 自定义许可证 v1.0**：只有作者名号 **解决鸭子、解决不了鸭子、d3Ck、鸭子二号铺** 可以商业使用本软件并获利；其他个人或组织不得商业使用、出售、贩卖、付费分发或借此获利。非商业的个人使用、复制、修改及再分发须保留许可证和作者署名，不得冒用作者名号或暗示获得背书。

安装时会同时在屏幕和 `/data/adb/onekeyhidden/install.log` 写入：**不可贩卖；仅作者可以商用，其他人不可商业使用或贩卖；如非“解决鸭子”“解决不了鸭子”“d3Ck”“鸭子二号铺”均非本人**；声明显示后默认停留 **2 秒**再继续安装（`OKH_COPYRIGHT_DELAY` 可在测试环境覆盖）。构建默认版和 `withMT` 版时都会把 `LICENSE` 放进 ZIP。

支持范围：仅 KernelSU/SukiSU 的 `arm64`、Android 12+（API 31+），并要求安装时系统已完成开机（`sys.boot_completed=1`）。KernelSU 内核版本码至少 `10940`，管理器/ksud 版本码至少 `11575`。**不支持 Magisk / APatch / recovery**：随附的 TEESimulator 包只有 KSU 构建，安装过程也直接调用 `ksud module install`。

## 安装顺序

安装全部通过已运行的 `ksud module install` 完成。任一子模块失败时整个安装会停止并记录日志，不会继续写后面的配置；已经装好的子模块不会被自动撤回。

| 顺序 | 模块 | 内置版本 | 说明 |
|---|---|---|---|
| 1 | Zygisk Next | 1.5.3 (903-ee759c9，官方 CI pre-release) | 后续 Zygisk 模块的基础 |
| 2 | HMA-OSS Zygisk | oss-179 | 其自带安装器会同时尝试安装 HMA-OSS 管理器 APK |
| 3 | Tosya | v0.8.0-okh-10220-dev | 已内置进 onekeyhidden 的 `internal/tosya`；唯一匹配 KMI 时启用，不匹配则跳过 |
| 4 | I/O Hide | v2.0.1 | 已内置进 onekeyhidden：根目录 `zygisk/arm64-v8a.so` + `iohide.conf`；配置页有总开关和二级设置 |
| 5 | Play Integrity Fix | v4.10-inject-s | INJECT 版；**BL 回锁保护时跳过** |
| 6 | TEESimulator-RS | 6.0.41_MapleSU | 仅 arm64；**BL 回锁保护时跳过** |
| 7 | PathMask | 2.8.3 | **条件安装/更新**，必须匹配 KMI；BL 回锁保护时也跳过 |
| 8 | Zygisk - FuseHide | 1.243 (243-f6a23c0) | 自动写入两项开关 |
| 9 | 路径清理 Printx_Rubbish | V1.3.4_Steady (versionCode 22) | 已内置进 onekeyhidden 的 `internal/printx`；始终启用，配置页开关不可关闭 |
| 10 | TEE_Auto-ToolBox | v1.0（versionCode 20261201） | 通常始终安装/更新；**BL 回锁保护命中时跳过**；只装不配置，由用户自行探索 |
| 11 | NoMount 或 Hybrid Mount | NoMount v2.4.0 (875) / Hybrid Mount 6.2.6 | **条件选择**，二选一；始终放在最后安装 |

> v1.0.7fix 已把 Tosya、I/O Hide、Printx_Rubbish 合并为 OneKeyHidden 的内置运行时，不再作为独立子模块安装；首次升级会删除旧 `/data/adb/modules/{tosya,zygisk_iohide,Printx_Rubbish}` 及旧配置数据。下文仍提到这三个旧子模块通过 `ksud module install` 安装的段落，只适用于 v1.0.6 及以前。


> **Tosya 自签名源码构建**：从 `Rouyashiki/Tosya` 的 `v0.8.0` tag（commit `5a955e7fc00faa0f4964da5d43cdd1c3098614b0`）拉源码。Viola/tosya-sync 的 module-dir 校验与默认路径均改为 `internal/tosya`；用 NDK r30 重编并 strip 两个用户态程序；9 个 `.ko` 用官方 `ddk-min-20261202` 的 9 套 DDK 环境重建，全部内嵌新 Viola loader digest，最后用一次性 P-521 dev 子密钥（`6E49B609D961AB28891F6985D303152F452AA29B`）重签 manifest（dev profile，`Tosya (Development)`、`v0.8.0-okh-10220-dev`、versionCode 10220）。安装仍生成 `internal/tosya/module.prop.orig`；`post-fs-data.sh`、`service.sh` 直接运行 `internal/tosya` 脚本，不再需要 mount namespace 兼容。
带「跳过」的步骤不会出现在实际执行中，因此总步骤是动态的。安装第一步会在新旧模式中都**自动标记卸载旧 `hma-uidfake`（无需音量键确认）**，随后由 Tosya 与 I/O Hide 替代；旧 `fgetpriority`（如已安装）也会自动标记卸载，无需音量键确认。HMA-OSS 的桌面管理器应用在全新安装时由其上游安装器正常安装，OneStepHidden 不阻止、不禁用、不卸载它。

### 安装前的 GitHub 最新 Release 版本门禁

在清理状态、标记模块或调用 `ksud` 之前，脚本先读取本包 `module.prop` 的 `version`，并访问：

```text
https://api.github.com/repos/JiejueAwA/OneStepHidden/releases/latest
```

从 `tag_name` 取得 GitHub 最新 Release 版本（例如 `v1.0.1`），与本包版本按 `vX.Y.Z` 数字比较：

- 本包版本**低于** GitHub 最新 Release：打印两者版本，执行 `am start -a android.intent.action.VIEW -d https://github.com/JiejueAwA/OneStepHidden/releases/latest` 打开最新 Release 页面，然后 `abort` **拒绝安装**。
- 本包版本**等于或高于**最新 Release：版本门禁通过，继续正常安装/更新。
- 无法访问 GitHub、API 返回无 `tag_name`、tag 不是三段数字版本：只打印警告并继续离线安装，不阻止本地安装。
- 门禁在状态清理前执行；被拒绝时不会改动现有模块、状态标记或子模块。

本门禁从 v1.0.1 开始生效；v1.0.0 旧包没有这段代码。v1.0.1 发布后，别人再刷旧 v1.0.0 ZIP 时会被 v1.0.1 的脚本拒绝并跳浏览器；已装好的 v1.0.0 仍由 KernelSU 按 `updateJson` 正常提示更新到 v1.0.1。

### NyaZygisk / ReZygisk 冲突处理

在预检完成、真正开始安装 Zygisk Next 之前，扫描 `/data/adb/modules/*`：

- **NyaZygisk**：它的模块 ID 也是 `zygisksu`，所以必须结合 `name` 判断；命中 `nyazygisk` / `nya_zygisk` 时处理。
- **ReZygisk**：ID 通常是 `rezygisk`；按 ID 或名称包含 `rezygisk` 识别。
- 对每个命中的已安装目录写入 KernelSU 的卸载标记 `remove`（空文件），打印并记录日志，然后**继续安装** Zygisk Next，不会在标记后终止。
- NyaZygisk 和 Zygisk Next 共用 `zygisksu` 目录：随后的 Zygisk Next 安装会替换该目录并让 KernelSU 消费掉这个 `remove` 标记，最终得到真正的 Zygisk Next。
- ReZygisk 的目录/ID 不同，`remove` 标记保留到下次重启，由 KernelSU 清理；当前安装流程继续安装 Zygisk Next 及其他模块。
- 正常 Zygisk Next、Shamiko、Zygisk Assistant、FuseHide 等不会命中该检测，不会误标卸载。
- 命中的目录名写入 `selection.env` 的 `CONFLICT_ZYGISK_MODULES`（无冲突为 `none`）。

### MT 管理器与 MT2 目录

版本门禁通过后、清理状态之前会先询问 MT 管理器设置。用户用音量键选择：**音量加＝是，音量减＝否**；默认等待约 30 秒，超时或安装环境无法调用 `getevent` 时按否处理。读取按键优先用 PATH 中的 `timeout`，找不到时会自动改用 `/data/adb/ksu/bin/busybox timeout`、`/data/adb/magisk/busybox timeout` 或 `/system/bin/timeout`，避免部分 KernelSU 环境因没有独立 `timeout` 命令而跳过提问。

- **未安装 MT 管理器**：询问「是否自动安装 MT 管理器并配置 MT2 目录到 `/sdcard/<随机字符>-MT`？」选“是”才安装并配置；选“否”完全不下载、不安装、不改偏好。
- **已经安装 MT 管理器**（检测官方 `bin.mt.plus`，也兼容共存版 `bin.mt.plus.canary`）：版本等于或高于本包（versionCode ≥ `26122081`）时只询问「是否重新配置 MT2 目录到新的 `/sdcard/<随机字符>-MT`？」，选“是”**只改 MT2 路径，不重装**，不会下载 APK；选“否”保持现有全部设置。
- **已安装官方 `bin.mt.plus` 但 versionCode 低于 `26122081`**：检测 `dumpsys package` 的 `versionCode` 后提示「检测到已安装 MT 管理器…低于本包 2.26.13…是否更新 MT 管理器并重新配置 MT2 目录？」；音量加＝更新并配置（withMT 用包内 APK，默认版从官网下载并校验 SHA-256，`pm install -r --user 0` 后配置新 MT2 路径），音量减/超时＝不更新、不改目录。共存版 `bin.mt.plus.canary` 不按官方包升级。`selection.env` 记录 `MT_MANAGER_NEEDS_UPDATE`、`MT_MANAGER_INSTALLED_VERSION_CODE`、`MT_MANAGER_BUNDLED_VERSION_CODE`。
- 随机目录形如 `/sdcard/a1b2c3d4-MT`，由 8 位随机十六进制字符和 `-MT` 组成；实际创建对应目录。不迁移旧 `/sdcard/MT2` 里的文件（与 MT 设置页的提示一致：原目录文件需手动移动）。
- 配置时先 `am force-stop` MT 管理器，再修改它自己的默认 SharedPreferences：
  `/data/user/0/<包名>/shared_prefs/<包名>_preferences.xml`，键为 **`mt2_path`**（MT 设置页「文件 → 自定义 MT2 目录」）。只替换/补齐这个字符串值，保留同文件里的其他偏好；写入后尽量恢复应用 UID 的属主、`0600` 权限和 SELinux 引用上下文。写入文件后重新打开 MT 管理器即可看到新目录。
- **默认包不内置 MT 管理器 APK**。未安装 MT（或已安装版本较旧）且选“是”时，从 MT 官网 `https://pan.mt2.cn/apk/26122081` 下载 `MT2.26.13.apk`（版本 2.26.13，versionCode 26122081），校验固定 SHA-256 `44eb58584727b27161c502b9ced19166121877225ef3e8718904271ffa271058` 后执行 `pm install -r --user 0`；`pm` 的返回码和输出会写入 `install.log`，便于排查是否安装失败。`selection.env` 可用 `MT_MANAGER_CHOICE`（yes/no/timeout/unavailable）、`MT_MANAGER_ACTION`（install-configure/update-configure/configure/skip）与 `MT_MANAGER_RESULT`（configured/install-failed/download-failed/bad-sha256/configure-failed/skipped）定位流程在哪一步停止。
- **withMT 内置版**：`OneStepHidden-<版本>-withMT.zip` 内含 `mt/MT2.26.13.apk`（与官网文件同 SHA-256），选“是”时直接使用包内 APK，完全离线；同样先校验哈希再安装。默认版 ZIP 不包含任何 `mt/` 文件。
- MT 相关操作在主安装/配置末尾执行；下载失败、哈希不匹配、`pm install` 失败或偏好写入失败都只警告并继续完成 OneStepHidden 安装。结果记录在 `selection.env` 的 `MT_MANAGER_FOUND`、`MT_MANAGER_PACKAGE`、`MT_MANAGER_CHOICE`、`MT_MANAGER_ACTION`、`MT_MANAGER_RESULT`、`MT2_PATH`。

## WebUI（v1.0.7fix）

- 模块提供 `webroot/index.html`、`webroot/style.css`、`webroot/app.js`，KernelSU / SukiSU 管理器会显示 **WebUI** 入口。界面按 Miuix 官方组件与色板重做：**主页 / 配置 / 设置** 三页；手机端使用底部 GlassNavigationBar，平板/宽屏使用 GlassNavigationRail（展开为左侧 12dp 起始、250dp 宽、20dp 圆角悬浮玻璃面板，收起为顶部居中的 44dp 高、38dp 行高纯文字胶囊，开关占前置槽位、图标隐藏、槽位按标签宽度分配，300ms `cubic-bezier(.4,0,.2,1)`）。底部导航、rail 和主题分段滑块均支持按住拖动、松手选中：指示胶囊按 Miuix 双边缘弹簧（leading `damping .7 / response .4s`，trailing `.75 / .5s`，拖动跟随 `1 / .15s`）连续移动，带同项拖尾拉伸和跨项切换回弹；按住时按 `glassPressScale` 缩小到 0.9。rail 展开态拖动限制在首尾目标行范围内，越界按 25% → 5% → 1% 的 24px 分段阻尼并封顶，松手由弹簧回位。
- **玻璃材质**：页面使用主题纯色背景（临时验货用 `bg.jpg` 已移除）。所有卡片（主页状态大卡（Frosted Glass 底 + 状态主题色 60% 不透明度遮罩，文字+圆点表达状态）、主页信息卡、配置设置卡、设置页 glass 卡片、主题分段轨道）、底部导航栏、导航 rail 和语言列表统一使用 JS 注入的实时 Frosted Glass（参照 liquid-glass.ybouane.com 的 Frosted Glass 预设）：实时 `backdrop-filter: blur(10px) saturate(125%) brightness(1.03)`、主题 tint 和柔和投影；**不含 6% 缩放折射环、2% 放大、Xiaomi blur80、RGB 色散/彩边，也不带细描边**。全部由浏览器实时采样，不依赖截屏或静态渐变。
- **主页**：大标题 TopAppBar；Frosted Glass 状态 Card（60% 状态主题色遮罩）显示「工作中 / 已更新但未生效 / 工作异常」及 `vX.X.X 当前已经是最新 / 有新版本 / 检测版本`；信息卡右侧显示当前管理器（SukiSU / KernelSU / KernelSU Next / FinalSU / FolkPatch / APatch / 无法侦测）、管理器版本和内核 KMI（如 `android14-6.1`）。KMI 从 `uname -r` 内核名中的 androidNN 分支和主/次版本识别（不再用内核前缀 + Android release 拼接）；无法识别时直接显示 `uname -r` 原始内核版本。状态、管理器、KMI、kernel 由 `bin/webui.sh status` 读取；版本检测由 `bin/webui.sh update` 查询 GitHub Release，失败或无法比较时显示「检测版本」。
- **配置**：PathMask 分组副标题与 **「解锁后自动热重载 PathMask」** Switch，默认**开启**。开关通过 KernelSU WebUI 的 `ksu.exec` 桥接调用 `bin/webui.sh`，配置保存在 `/data/adb/onekeyhidden/webui.conf`：`pathmask_auto_reload=1`（开启）或 `0`（关闭）；缺少文件/键时默认返回 `1`，写入使用临时文件原子替换并保留无关配置行。
- **设置**：GlassTabRow segmented 选择 `浅色 / 深色 / 跟随系统`，该分段指示器同样支持按住左右拖动、松手吸附（与官方 GlassTabRow 一致的双边缘弹簧、同项拖尾拉伸与按压缩小）；GlassDropdownPreference 选择「语言 / language」（标签固定字面文本，不参与 i18n）`跟随系统 / 简体中文 / 繁體中文（香港） / English`。支持中文简繁与英文界面；下拉菜单按 Miuix GlassDropdownPopup 的 `placeGlassDropdownPopup` 规则以行内当前值为锚点弹出（12dp 安全边距、200dp 最小/288dp 最大宽度、内容宽度、44dp 项高、20dp 横向项内边距）。起始矩形取当前值文本的实测宽度 `+2`、高度 `+1`，以文本中心为起点，按官方 arc 双弹簧（当前版本展开尺寸 `damping .8 / .40s`、中心 `.8/.26s`）向左下方展开并带向下回弹；「语言 / language」标题文本保持不动、不淡出不模糊；只有右侧当前值副标题区域（文本和箭头）原地按覆盖进度淡出模糊（10% 开始，85% 完全透明；模糊仅在矩形回到原位时归 0），关闭时原位恢复；按住语言行越过 8px 触摸阈值后可下滑到列表项（命中高亮）并松手选择，直接按住列表项也可拖动选择。`theme_mode=system|light|dark`、`language=system|zh-CN|zh-HK|en` 与 `pathmask_auto_reload` 一同保存在 `webui.conf`。
- **语言列表动画与滑块**：起始矩形取当前值文本实测宽度 `+2`、高度 `+1`，按 arc 双弹簧向左下方展开并向下回弹；列表动画比之前略慢（open 尺寸 `.40s` / 中心 `.26s`，close 尺寸 `.26s` / 中心 `.40s`）。连续打断时必须等上一轮动画至少走到 `70%`，否则忽略本次请求；列表带跟随选中项和拖动悬停项的滑动指示器。
- `bin/webui.sh get/set <key> [value]` 是白名单接口，拒绝未知键和非法值；`status` 仅读本地模块状态、已安装包版本与内核，`update` 只在检测最新 Release 时联网。
- **解锁后 PathMask 自动热重载**：`service.sh` 每次开机启动一次 `bin/pathmask-autoreload.sh` 轻量守护（仅真实 Android、`install.complete` 存在时）。它等 `sys.boot_completed=1` 后，以 `sys.user.0.ce_available=true`（首次解锁后凭据加密存储可用；失败时回退读取 WMS 的 `showing=false`）判定首次解锁，再执行与 PathMask 官方 WebUI「保存并热重载」相同的命令序列：清除 `load_fail_count` / `load_fail_reason` / `scene_debugfs_watch.stop`，`procguard.conf=1` 时先卸载 `procguard`，`rmmod pathmask` 后以 `PATHMASK_RESET_FAIL_GUARD=1 PATHMASK_IGNORE_FAIL_GUARD=1 PATHMASK_INITIAL_DELAY_SECONDS=0 PATHMASK_WAIT_SECONDS=5` 执行 PathMask 的 `service.sh`；不重写任何 PathMask 配置。开关为 `pathmask_auto_reload=0`、PathMask 缺失/禁用、设置中途关闭时安静跳过或取消；同一 boot_id 写入 `pathmask_autoreload.state` 后不重复触发，结果记录在 `install.log` 与 `pathmask_autoreload.last.log`。

- **配置页功能内置**：一级「配置」页新增「功能」分区。I/O Hide 开关直接写 `iohide.conf` 的 `enabled`（`webui.sh get/set iohide_enabled`）；Tosya 开关写 `webui.conf` 的 `tosya_enabled`（0 时 post-fs-data/service 均不加载或启动内置 Tosya）；「循环清理」常驻开启，禁用不可点。未安装 PathMask 时自动热重载开关永久禁用并显示「未安装 PathMask · 无法开启」；没有匹配 KMI 时 Tosya 开关同样无法开启。卡片下方二级入口为「IO hide设置」「Tosya设置」。
- **设置子页与动效**：I/O Hide 子页按 OneKeyHidden 的 Miuix 色调与 Frosted Glass 卡片重排，保留提交/重载/日志；「数值」的模式选择与语言列表共用同一套玻璃下拉控件（相同样式、双弹簧圆弧展开、值文字淡出模糊、指针拖动选择及 70% 可反向阈值）；I/O Hide 的 HTML 已直接并入主 index（`#iohideApp`），不再使用 iframe，页面背景透明。Tosya 子页显示版本、KMI、同步状态与 sync 日志尾。切换一级页时旧页立即隐藏（不参与、无淡出/模糊），仅对新页的 `.content` 层用 Web Animations 从 105% 收到 100%。手机底栏、平板 rail 和侧栏是 `.content` 的兄弟实时 DOM 层，不进入该 transform，也不经过 View Transition 快照；缩放期间可继续点击/拖动切页，无冷却，毛玻璃由实时 backdrop-filter 保持。PathMask 开关行去掉图标以统一行样式。`touch-action:none` 补齐到分段轨道、语言触发器/选项列表和 rail，修复触摸拖动不生效。

### TEE_Auto-ToolBox

- 新增载荷 `payload/10-tee_auto_toolbox.zip`，来自工作区 `TEE_Auto-ToolBox_v1.0.zip`，模块 ID `TEE_Auto-ToolBox`，versionCode `20261201`，原包不改运行文件。
- 全新安装与更新模式通常都会安装/更新，因此从 v1.0.0/v1.0.1 升级的旧环境也会得到这个新工具箱；它像 Printx_Rubbish 一样是更新模式“不新增缺失模块”的明确例外。但 **BL 回锁保护命中时会跳过安装/更新**，并把已有 TEE_Auto-ToolBox 的自动 keybox 状态文件移到 `*.disabled-by-onekeyhidden`，避免其自动替换 keybox；保护解除后自动恢复（用户若已重新创建同名文件则不覆盖）。
- **OneStepHidden 只通过 `ksud module install` 安装/更新模块包，不写它的任何配置**，保留其上游安装器自己的初始化和用户的全部探索空间。
- 上游包自己的 `customize.sh` 会创建 `/data/adb/TEE_Auto-ToolBox/` 私有目录、尝试安装 BootHash 组件 APK，并可能尝试打开其 Telegram 频道；这些是原包行为，不是 OneStepHidden 额外配置。后续使用其 WebUI 由用户自行决定。

### 路径清理模块（Printx_Rubbish）

这是工作区里原 `A-循环清理乱拉屎的文件夹_22.zip` 的 `Printx_Rubbish` 模块，始终安装（无论厂商/BL 条件），但放在挂载元模块**之前**，避免待生效的元模块阻断后续普通模块安装。

原包是旧式 `install.sh` 模块：如果设备已经存在 `/data/media/0/Android/PrintX/清理垃圾/`，安装时会调用 `/system/bin/getevent` 等用户按音量键，在无人值守的一键安装里会卡住。仓库里的 `payload/06-printx_rubbish.zip` 因此做了**只改安装方式、不改运行文件**的规范重打包：移除 `install.sh`，加一个只打印提示的 `customize.sh`，让 KernelSU 走普通非交互解压；`module.prop`、`PrintX.sh`、`service.sh`、`清理环境.sh`、`cron.d` 等原文件内容不变，已有的 PrintX 配置也会保留。重打包脚本为 `scripts/prepare_printx_payload.py`，并固定校验原包 SHA-256。

## 更新模式（已有安装）

### 何时进入更新模式

在写入任何子模块之前，只要 `/data/adb/modules/Printx_Rubbish/` 中存在 `module.prop` 且未标记 `remove`，就进入更新模式。**不再要求 `zygisksu`、`hma_oss_zygisk` 或旧 `hma-uidfake` 同时存在**。该判定只看当前真实安装的 Printx_Rubbish，不依赖 `/data/adb/onekeyhidden/` 之前的状态文件；即使它被 `disable` 禁用仍算已安装。没有安装 Printx_Rubbish 时走「全新安装/补装」逻辑。

### 更新模式做什么

- **一般情况下只更新已安装且本更新包确实携带载荷的模块**：只对同时满足「当前已安装（未标记 remove）」和「新包 `payload/` 包含对应文件」的模块调用 `ksud module install`。明确例外是 **Printx_Rubbish**、**TEE_Auto-ToolBox**，以及迁移用的 **Tosya** 与 **I/O Hide**：旧 fgetpriority 自动卸载，Tosya 在唯一匹配 KMI 时安装、I/O Hide 始终安装；TEE_Auto-ToolBox 通常始终安装/更新，但在 **BL 回锁保护命中时跳过**，并停用其自动 keybox。
- **其余缺失模块不补装**：除上述明确例外外，旧环境没装的模块不会因为新版本包带了它就补装；本包没带某个已安装模块，也不会删除它，保持原版本。
- **FuseHide 更新与 LSPosed→Zygisk 迁移**：如果检测到已启用的 **LSPosed/libxposed 版 FuseHide**，更新模式会覆盖安装内置的 **Zygisk 版 FuseHide**，在 LSPosed 数据库中关闭 `io.github.xiaotong6666.fusehide`，移除 Zygisk 版的 `lsp_scope_enabled` 与自禁用 `disable` 标记以重新启用它，并**重新写入 FuseHide 隐藏配置/快照**；如果检测到的是已安装的 **Zygisk 版 FuseHide**（且没有启用 LSPosed 版），就正常更新其模块包并保留现有配置；两者都没有时，更新模式会用音量键询问“未检测到零宽修复 是否安装”：音量加＝安装 Zygisk 版并做初始配置，音量减＝跳过，超时或读不到按键按跳过；详见下方「FuseHide 的 LSPosed → Zygisk 迁移、正常更新与手动安装」。
- **只更新模块包，不重新配置（安全例外：强制关闭 TEESimulator 启动自动更新；强制关闭 Zygisk Next 排除列表；卸载旧 HMA UID Fake 与旧 fgetpriority 并安装 Tosya / I/O Hide；用户主动选“是”的 MT 配置；LSPosed→Zygisk 的 FuseHide 迁移）**：更新模式不改 Zygisk Next 的 `memory_type`、不写 keybox、不改 Soter 开/关、不写 `pif.prop`；但无论更新还是全新都强制把 `/data/adb/zygisksu/denylist_enforce` 与 `denylist_policy` 写为 `0`。普通 Zygisk FuseHide 更新也不重写 FuseHide 快照。LSPosed→Zygisk 迁移会重新配置 FuseHide；若安装时无法写到 MediaProvider 目标，会留下 `fusehide_reconfigure` 标记，让 `post-fs-data.sh` 在 `update_only` 仍存在时也开机前重试一次。写入 `update_only` 标记后，`service.sh` 不启动 PIF `autopif`。旧的一次性标记原样保留，`install.complete` 仅在最后刷新时间。若本次更新了 TEESimulator，会额外把 `keybox_update.conf` 合并为 `enabled=0`，其余键保留；MT 管理器设置只在开头音量键选“是”后才会写入新的 `mt2_path`，选“否”完全不动；详见对应小节。
- **厂商与 KMI 条件继续生效**：PIF/TEESimulator 只要已安装且未被 BL 回锁保护跳过就更新；PathMask 必须已安装、厂商符合（非小米/红米且非联发科）且更新包含匹配 KMI 的载荷才更新。若当前包没有本机 KMI 的 PathMask 载荷，只警告并跳过 PathMask（更新模式保持旧版，不中断其他模块）；全新安装同样只跳过 PathMask 并继续安装其余模块。路径清理 Printx_Rubbish 不受厂商/KMI 条件限制；TEE_Auto-ToolBox 只在 BL 回锁保护命中时跳过，不受厂商/KMI 条件限制。
- **挂载元模块不切换**：已安装 NoMount 就只更新 NoMount，已安装 Hybrid Mount 就只更新 Hybrid Mount；不会因为新包/当前内核分界改选而装上另一套元模块，未安装任何挂载元模块也不会在更新模式新增。若准备安装/更新的 NoMount 载荷里没有当前 KMI 的内核模块（`.ko`），也直接跳过 NoMount、其余模块继续，不会改用 Hybrid Mount。
- **禁用状态保留**：被 `disable` 的已安装模块更新后重新写回 `disable` 标记；Pending remove（有 `remove` 标记）不算已安装、不更新。唯一例外是 LSPosed→Zygisk 的 FuseHide 迁移：若 Zygisk FuseHide 之前是被上游 LSP 仲裁自动写入 `disable`，迁移会在关闭 LSPosed 后清掉该标记重新启用它。
- **伪回锁保护依旧保留**：BL 回锁保护命中时，已安装的 PIF、TEESimulator、PathMask、TEE_Auto-ToolBox **也不会被更新**（TEE Auto 的自动 keybox 还会被停用）；Zygisk Next（排除列表仍强制关闭）、HMA-OSS Zygisk、Tosya/I/O Hide 替代模块、FuseHide（含其 LSPosed→Zygisk 迁移）、Printx_Rubbish、已安装的挂载元模块仍照更新/安装。此时 `selection.env` 中 `SKIP_ATTESTATION=1`，并写入 `attestation_skipped`/`update_only`。

更新模式下 `selection.env` 会写 `INSTALL_MODE=update`、`UPDATE_MODE=1`、各 `UPDATE_*` 候选标记，以及实际执行的 `PIF_REQUIRED` / `TEESIM_REQUIRED` / `PATHMASK_REQUIRED` / `MOUNT_SELECTION`，方便核对本次到底更新了什么。这里的动作标记是 0 时表示没执行；`SOTER_ENABLED` 仍表达厂商策略，不代表更新模式写了 Soter 文件。

## 条件选择

### 小米/红米 与 联发科

- 判定「厂商/品牌是小米或红米」时，同时读取 `ro.product.manufacturer`、`ro.product.brand` 及对应的 `vendor/system/odm` 变体；不区分大小写，包含 `Xiaomi`、`Redmi` 即命中。POCO 通常由 Xiaomi 代工，因此 `manufacturer=Xiaomi, brand=POCO` 也会被归到小米系而跳过 PathMask。
- 判定「联发科」时读取 `ro.soc.manufacturer`、`ro.soc.model`、`ro.board.platform`、`ro.hardware`、`ro.hardware.chipname`、`ro.mediatek.platform`、`ro.boot.hardware`、`ro.boot.hardware.platform`、`ro.product.board`，并检查可读的 `/proc/device-tree/compatible`。可识别 `MediaTek`、`MTK`、`MTxxxx`、`Kxxxx` 等写法。

### HMA UID Fake / fgetpriority → Tosya + I/O Hide

- 旧 `hma-uidfake` 和旧 `fgetpriority` 都在安装第一步自动写入 `remove`（无需音量键确认，全新/更新模式均执行；`modules_update/...` 存在也补写），由 KernelSU 下次开机清理；`selection.env` 分别记录 `LEGACY_HMA_UIDFAKE_MARKED`、`LEGACY_FGETPRIORITY_MARKED`。
- 内置 **Tosya v0.7.0-10215**（`03-tosya.zip`，模块 ID `tosya`）替代 fgetpriority。Tosya 上游安装器在没有唯一 KMI 时会要求音量键选择 120 秒；OneKeyHidden 只在 uname 能唯一确定以下 KMI 时调用它：`android12-5.10`、`android13-5.10`、`android13-5.15`、`android14-5.15`、`android14-6.1`、`android15-6.6`、`android16-6.12`、`android17-6.18-kg5`、`android17-6.18-kg6`。不唯一或无匹配（例如 Mi 10 Pro 的 4.19）时直接跳过，避免进入 Tosya 的交互；`TOSYA_KMI` / `TOSYA_SUPPORTED` / `UPDATE_TOSYA` 可在 `selection.env` 查看。
- 新 **I/O Hide v2.0.1**（`11-zygisk_iohide.zip`，模块 ID `zygisk_iohide`）是 Zygisk 模块，所有支持设备都会安装/更新，包括更新模式。
- HMA-OSS Zygisk 和 HMA-OSS 管理器 APK 仍按原规则安装/更新，不受这次替代影响。

### JingMatrix TEESimulator / Kill UID Seccomp 清理

在版本门禁和预检通过后、安装子模块之前：

- 如果 `/data/adb/teesim` 数据目录存在，直接用 `rm -rf` 删除；日志/屏幕会提示成功或失败。
- 扫描 `/data/adb/modules/*/module.prop`，模块 ID 为 `teesim`（来自 https://github.com/JingMatrix/TEESimulator 的 TEESimulator）时，在对应模块目录写入 `remove` 标记；若 `modules_update/teesim` 存在也写入 `remove`。不会动内置的 `tricky_store`（TEESimulator-RS）或其它 TEE 数据。
- `selection.env` 记录 `LEGACY_TEESIM_DATA_REMOVED` 与 `LEGACY_TEESIM_MODULE_MARKED`。
- 同样清理 **Kill UID Seccomp**（模块 ID `fuckgetpriority`，v1.5.6-fix2 的 `module.prop` 中 id 为 `fuckgetpriority`）：若 `/data/adb/fuckgetpriority` 存在则 `rm -rf` 删除；扫描已安装模块的 `id=fuckgetpriority`，写入 `remove` 标记，若存在 `modules_update/fuckgetpriority` 也写入 `remove`。`selection.env` 记录 `LEGACY_UID_SECCOMP_DATA_REMOVED` 与 `LEGACY_UID_SECCOMP_MODULE_MARKED`。

### 临时 Root / 伪回锁保护（BL 回锁）

安装前优先从内核提供的原始启动信息判定 BL 状态，避免被 PIF 的 `resetprop` 欺骗：

- 优先读 `/proc/bootconfig` 的 `androidboot.flash.locked`、`androidboot.vbmeta.device_state`、`androidboot.verifiedbootstate`（支持 `key = value`）。
- 其次读 `/proc/cmdline` 的 `androidboot.*=值`。
- 两者都拿不到任何字段时才回退到 `ro.boot.flash.locked`、`ro.boot.vbmeta.device_state`、`ro.boot.verifiedbootstate`。

值语义：`flash.locked` 的 `1` 是锁定、`0` 是解锁；`vbmeta.device_state` 为 `locked`/`unlocked`；`verifiedbootstate` 的 `green`/`yellow` 是锁定、`orange`/`red` 是解锁。只要出现任一明确解锁信号就判 `unlocked`；否则出现锁定信号判 `locked`；都读不到判 `unknown`。只有 **`locked`** 才可能触发跳过。

同时扫描 `/data/adb/modules/*`（只算没有 `disable`/`remove` 的已启用模块）的 `id` 和 `name`，只把**专门的 BL 隐藏类模块**算入：NoHello/nohello、SUSFS/susfs4ksu、Shamiko/zygisk_shamiko、Zygisk Assistant、BootloaderSpoofer、`bl_hide`/`hide_bl` 类 id，以及名称带 `bootloader spoof/hide`、`隐藏BL`、`BL隐藏`、`回锁` 的模块。`/data/adb/nohello`、`/data/adb/susfs4ksu`、`/data/adb/susfs` 配置目录存在时也视为已安装。

**PIF、TEESimulator、Tricky Store、PIFork、VBMetaFixer 不再算作 BL 隐藏类模块**：它们是证明/属性伪装模块，不是专门的 BL 隐藏模块。区分「真回锁/伪回锁/免解临时 Root」和「PIF 把属性改成 locked」靠的是上面的原始 bootconfig；这样在更新模式下，即使 PIF/TEESim 已安装，伪回锁保护仍然能命中并阻止它们被更新。

判定规则：**`BL_STATE=locked` 且没有已启用的 BL 隐藏类模块** → `SKIP_ATTESTATION=1`，按临时 Root / 伪回锁场景处理：

- 全新安装时跳过安装：Play Integrity Fix、TEESimulator-RS、PathMask、**TEE_Auto-ToolBox**。
- 更新模式时跳过更新：即使 PIF、TEESimulator-RS、PathMask、TEE_Auto-ToolBox 已安装也不更新它们；其他已安装模块照常更新。
- 跳过配置：不写 keybox、不写 Soter 开关、不写 `/data/adb/pif.prop`；`service.sh` 不启动 PIF 的 `autopif` 后台任务。还会停用 TEE_Auto-ToolBox 的自动 keybox：若 `/data/adb/TEE_Auto-ToolBox/rkp/` 中存在 `auto_sign`、`auto_sign.pending` 或 `auto_sign_keybox.xml`，把它们改名为 `*.disabled-by-onekeyhidden`，让它的 boot hook / cron 无法再自动生成或安装 keybox；再次运行且伪回锁保护解除时，若用户没有重新创建同名文件，会自动恢复这些状态。
- **错误安装了本应跳过的模块时询问是否清除**：若 `SKIP_ATTESTATION=1` 且检测到 `playintegrityfix`、`tricky_store`、`pathmask`、`TEE_Auto-ToolBox` 中任一个仍处于已安装（未带 `remove`）状态，额外用音量键询问：「**检测到您错误的安装到了伪回锁不需要的模块，是否清除？**」音量加＝是（给这些模块写入 `remove` 卸载标记），音量减＝否（保留模块），超时或无法读取按键按否处理。只写 KernelSU 的卸载标记，不直接删配置或 keybox 文件。`selection.env` 记录 `GUARD_UNNEEDED_MODULES` 与 `GUARD_UNNEEDED_REMOVE`。
- 若没有确认清除，已有的 PIF/TEESimulator/PathMask/TEE_Auto-ToolBox 模块和配置**不会删除或改写**，只是本次安装不动它们。
- 仍会安装：Zygisk Next、HMA-OSS、Tosya（唯一匹配 KMI 时）、I/O Hide、FuseHide、Printx_Rubbish、NoMount/Hybrid Mount；FuseHide 首启快照仍生效。Zygisk Next 的排除列表策略仍会强制关闭。TEE_Auto-ToolBox 不安装/更新，已有模块不会被删除。

条件矩阵：

| 设备/状态 | PIF | TEESimulator-RS | PathMask | TEE_Auto-ToolBox | TEESimulator Soter 兼容 + 证书链 |
|---|---|---|---|---|---|
| BL 显示回锁且无已启用 BL 隐藏类模块 | 跳过 | 跳过 | 跳过 | 跳过（停用自动 keybox） | 不适用（不写） |
| 未被上一行跳过，且小米/红米 **或** 联发科 | 安装 | 安装 | 不安装 | 安装 | **显式关闭** |
| 未被上一行跳过，且非小米/红米 **且** 非联发科 | 安装 | 安装 | 安装匹配 KMI 的版本 | 安装 | **开启** |

注意：TEESimulator-RS 的 Soter 兼容性原本在缺少 `soter_forge_disabled` 时**默认开启**。因此在仅因小米/红米/联发科而跳过 PathMask 的设备上，会显式写入关闭标记，而不是仅仅「跳过打开」；Soter 证书链写为 `off`。如果整组因 BL 回锁保护被跳过，则完全不触碰这些文件。

### PathMask KMI

优先从 `uname -r` 读取 `androidNN` 分支和 `主版本.次版本`，例如：

- `6.1.75-android14-11-g0c3559bcd85-ab14529422` → `android14-6.1`
- `6.6.30-android15-8-gdeadbeef` → `android15-6.6`
- `6.12.23-android16-2-gdeadbeef` → `android16-6.12`

若内核字符串不带 `androidNN`，才回退为 `ro.build.version.release` 的主版本 + 内核主/次版本。**只接受内置载荷中存在的精确 KMI**，不做近似替换：

| KMI | 内置包 |
|---|---|
| android12-5.10 | ✅ |
| android13-5.10 | ✅ |
| android13-5.15 | ✅ |
| android14-5.15 | ✅ |
| android14-6.1 | ✅ |
| android15-6.6 | ✅ |
| android16-6.12 | ✅ |
| android17-6.18 | ✅ |

#### PathMask 回退确认

本版内置 PathMask **v2.8.3（versionCode 59）**。更新模式下，只有 PathMask 原本已安装、厂商/KMI 条件满足且已安装版本**高于** 2.8.3 时才会触发回退：

1. 询问「**检测到已安装 PathMask `<旧版本>`，本包为 2.8.3，是否回退？**」音量加＝是，音量减/超时/无法读取＝否并跳过 PathMask。
2. 选择回退后再问「**是否清除 PathMask 数据后回退？**」音量加＝先 `rm -rf /data/adb/pathmask` 再回退；音量减/超时/无法读取＝保留数据直接回退。清除发生在调用 `ksud module install` 之前，清除失败会停止回退。

已安装版本不高于 2.8.3 时仍按原规则静默更新，不弹上述询问。`selection.env` 的 `PATHMASK_ROLLBACK`、`PATHMASK_CLEAR_DATA`、`PATHMASK_INSTALLED_VERSION`、`PATHMASK_PAYLOAD_VERSION` 记录选择结果。

如果本机需要 PathMask，但没有匹配 KMI 的内置包，安装器会发出警告并**跳过 PathMask**，继续安装其余模块（`PATHMASK_REQUIRED=0`、`PATHMASK_KMI=`）。可用 `/data/adb/onekeyhidden.conf` 的 `PATHMASK_KMI_OVERRIDE=android14-6.1` 显式指定（仅建议在你确认内核 ABI 匹配时使用）。

### NoMount / Hybrid Mount 的内核分界

你的原始需求里「内核版本大于等于……安装 NoMount」没有写具体数字。这里默认取 **5.10**，因为随附的 NoMount v2.4.0 内置 LKM 的最低标准 GKI 支持就是 5.10，而 Hybrid Mount 还带 android-4.14 后端。

- 内核 `>= 5.10` → NoMount (`nomount`)
- 内核 `< 5.10` → Hybrid Mount (`hybrid_mount`)
- 比较的是内核数字主/次版本，不是字符串；`6.10` 比 `6.6` 大。

NoMount 的 LKM 名称带 KMI；如果内置 `08-nomount.zip` 缺少当前 KMI 的 `.ko`，安装器会在调用 `ksud` 前跳过 NoMount（不会触发其上游安装器的 abort），`selection.env` 记 `MOUNT_SELECTION=none`。Tosya 同样只在 KMI 唯一匹配时安装，否则跳过。Hybrid Mount 由自身处理多种后端，不在此 KMI 跳过规则内。

如果想把分界改为例如 6.6，在**再次刷入前**创建 `/data/adb/onekeyhidden.conf`：

```sh
NOMOUNT_MIN_KERNEL=6.6
```

同一配置文件也可以调 PIF 后台任务（默认值就够用）：

```sh
PIF_RETRIES=5
PIF_RETRY_DELAY=20
PIF_WAIT_SECONDS=180
PIF_NETWORK_WAIT_SECONDS=300
```

改阈值不需要重新构建 ZIP；重新刷一遍 OneStepHidden 即可按新阈值选择挂载元模块。注意一次只能有一个元模块生效，如果设备已有别的元模块，最后一步可能被 KernelSU 拒绝，前 7 个模块仍已安装。

## 刷完后自动写入的配置

以下字段均按随附版本的代码核实，不是猜测的「同名开关」。

### Zygisk Next

在 `/data/adb/zygisksu/`：

| 文件 | 写入值 | 对应界面 |
|---|---|---|
| `memory_type` | `1` | 内存隐藏方式 → 匿名内存 |
| `denylist_enforce` | `0` | 排除列表策略 → 关闭 (`disabled`) |
| `denylist_policy` | `0` | 「非 Root 应用作为排除列表」→ 关闭 |

`denylist_enforce` 与 `denylist_policy` 在全新、更新、BL 回锁保护下都会强制写为 `0` 并校验，`selection.env` 记录 `ZYGISK_DENYLIST_FORCE=disabled`；`memory_type=1` 只在全新安装配置时写入，更新模式不改 `memory_type`。这些文件是 Zygisk Next WebUI 自己使用的持久化标志；重启后由 `zygiskd` 读取。

### TEESimulator-RS

- 将 OneStepHidden 内置的 `keybox.xml`（来自工作区 `261218/keybox.xml`）以原子替换方式放到 `/data/adb/tricky_store/keybox.xml`，权限 `0600`，并校验字节一致。需求里的 `tricy_store` 是少了个 `k`；TEESimulator 实际只读 `/data/adb/tricky_store/`，所以写到正确目录。
- 将 `/data/adb/tricky_store/keybox_update.conf` 的 `enabled` 默认写为 `0`，即关闭 WebUI「证书自动更新 → 启动自动更新」。TEESimulator-RS 上游缺省是 `enabled=1`，这里必须显式关闭，避免启动后后台更新器替换我们刚注入的 keybox.xml。文件不存在时写入安全默认（注释 + `enabled=0`）；文件已存在时只替换/补齐 `enabled=0`，删除重复 enabled 行，保留 `source`、`custom_url`、`interval_hours`、`last_check_epoch`、`installed_sha256` 等其他键，权限 `0600`。此安全项在全新安装和更新模式都生效（BL 回锁保护跳过 TEESimulator 时不触碰），并在 `selection.env` 记录 `TEESIM_KEYBOX_AUTOUPDATE=disabled`。
- 条件成立时写：`soter_forge=1`、`soter_forge_toggle=1`、`soter_certs=on`，并删除 `soter_forge_disabled`。
- 条件不成立时写：`soter_forge_disabled=1`、`soter_forge_toggle=0`、`soter_certs=off`，并删除 `soter_forge`。

### Play Integrity Fix

- 若 `/data/adb/pif.prop` 不存在，则先复制 PIF 包内自带的 `pif.prop` 作为初始模板；若已存在则保留现有内容，只改下面两项。写入 `spoofVendingSdk=true`，**同时写 `spoofVendingBuild=false`**：PIF 的 `zygisk.cpp` 是 `if (spoofVendingBuild) … else if (spoofVendingSdk)`，默认模板的 `spoofVendingBuild=true` 会让 Spoof Sdk 完全不执行；关掉前者，Spoof Sdk 才真正生效。
- 首次开机的 `service.sh` 会在后台调用 PIF 自己的 `/data/adb/modules/playintegrityfix/autopif.sh`，从官方列表随机挑选一个最新的 Pixel Canary 机型，并把新指纹/机型/安全补丁写进 `/data/adb/pif.prop`。`autopif.sh` 会保留 `spoofVendingSdk`，OneStepHidden 在运行前后及成功后都会再校验它为 `true`。
- 等系统启动完成后，会先等网络被探测为可用（最多 300 秒；优先看 `dumpsys connectivity` 的 `VALIDATED`，否则探测公共地址）。即使探测超时，也仍会照常尝试 `autopif.sh`，避免因 ICMP/连通性验证被拦而误放弃。之后最多尝试 5 次、间隔 20 秒。全部失败时不会标记成功，下一次开机会自动重试；此时预置的 `spoofVendingSdk=true` 仍然保留，但指纹可能还是旧模板。日志在 `/data/adb/onekeyhidden/pif.log`。
- 除了为让 Spoof Sdk 生效而关闭的 `spoofVendingBuild`，模板原有的其余开关不改。
- PIF 上游说明：`spoofVendingSdk` 只在 Android 13 及以上对 Play Store 生效；在 Android 12 上即使开关已打开也不会改变 Play Store 的 SDK 版本。

### FuseHide

在注入的 MediaProvider 进程读取配置前，写入设备保护存储下的 `shared_prefs/hide_config_snapshot.xml`；如果设备安装了可选的 FuseHide 管理器，也同时写它的 `shared_prefs/hide_config.xml`，避免管理器里的旧配置反过来覆盖。覆盖的 MediaProvider 包名：

- `com.android.providers.media.module`
- `com.google.android.providers.media.module`

两个开关都设为 `true`：

| 配置键 | 中文界面 |
|---|---|
| `enable_hide_all_root_entries` | 隐藏所有一级目录 |
| `enable_hide_all_public_root_entries` | 隐藏公共存储卷根目录条目 |

其余字段保留该版本源码默认值（一级隐藏例外仍为 `Android / DCIM / Document / Download / Movies / Pictures`，默认隐藏包与包专属规则也保留）。也就是说「隐藏所有」是打开那个模式的开关，不是清空它内置的可见例外，以免连 `/sdcard/Android/data` 等目录一起破坏。

写入文件会对齐 MediaProvider 的 UID/GID 和权限，并优先从原应用数据目录复制完整 SELinux 上下文（含应用专属的 MLS 类别；取不到上下文时才回退到 `restorecon -R`，不使用会清掉类别的 `-F`）。这一步在首次开机的 `post-fs-data` 阶段完成，并有一次性标记 `fusehide_configured`；之后你在 FuseHide 管理器里改的配置不会被 OneStepHidden 每次开机重置。重新刷入 OneStepHidden 会清除该标记并重新应用。

### FuseHide 的 LSPosed → Zygisk 迁移、正常更新与手动安装

FuseHide 有 LSPosed/libxposed（安装 APK 后在 LSPosed 启用）和独立 Zygisk（刷入 `zygisk_fusehide` 模块）两套后端。同一 MediaProvider 同时启用两套后端会重复 Hook，所以上游 Zygisk 版发现 LSPosed 已启用 FuseHide 时会自动停用自己。本版处理为：

- **检测 LSPosed 版**：读取 `zygisk_fusehide/lsp_scope_enabled`（上游 Zygisk 模块发现 LSPosed 版时留下的仲裁标记），或用 `sqlite3` 查询 `/data/adb/lspd/config/modules_config.db`：`modules` / `modules_state` 中 `io.github.xiaotong6666.fusehide` 启用且 `scope` 包含 MediaProvider（用户 0）。检测在改动任何模块前完成。
- **更新 / 全新安装时检测到 LSPosed 版**：调用 `ksud module install` 覆盖安装内置 Zygisk 版 FuseHide；用 sqlite3 把 LSPosed 数据库的 `modules.enabled` 与 `modules_state.enabled` 设为 0（如果该表存在）；清掉 active / modules_update 下的 `lsp_scope_enabled` 与 FuseHide 自写的 `disable` 标记，让 Zygisk 后端在下次开机重新启用；随后立即调用 `okh_configure_fusehide` 重写 MediaProvider 的设备保护快照与可选的 FuseHide 管理器偏好。安装阶段写不进媒体目标时，会写 `fusehide_reconfigure`，`post-fs-data.sh` 在 `update_only` 仍存在时也会重试一次。若 sqlite3 不存在或数据库不可写，会明确警告并提示手动在 LSPosed 中关闭 FuseHide，仍完成 Zygisk 版覆盖安装与配置。
- **更新模式检测到已安装 Zygisk 版**（`zygisk_fusehide`，未启用 LSPosed 版）：按正常规则更新该模块包，保留已有隐藏配置，不在更新模式重写快照。
- **两者都没有**：更新模式用音量键询问“未检测到零宽修复 是否安装”；音量加＝是（安装 Zygisk FuseHide、设置 `FUSEHIDE_INSTALL_REQUESTED=1` 并立即写入/初始化 FuseHide 配置，写入失败则 `fusehide_reconfigure` 由 post-fs-data 重试），音量减/超时/无法读键＝跳过。`selection.env` 记录 `FUSEHIDE_INSTALL_REQUESTED`。
- 手动确认安装属于更新模式“不新增缺失模块”的明确例外；未确认时仍不新增 FuseHide。
- `selection.env` 会记录 `UPDATE_FUSEHIDE`、`FUSEHIDE_LSP_DETECTED`、`FUSEHIDE_LSP_DISABLED`、`FUSEHIDE_RECONFIGURED`，便于核对实际执行的迁移。

检测和关闭使用 LSPosed 自己的数据库结构；升级 LSPosed 后若表结构变化，会自动退化为警告并请用户手动在 LSPosed 管理器关闭，不建议双后端同时启用。该迁移不受临时 Root / 伪回锁保护限制（伪回锁只跳过 PIF、TEESimulator、PathMask）。

## 首次开机流程

1. KernelSU 把 `modules_update/` 中本次安装的模块移到 `modules/`。
2. `OneStepHidden/post-fs-data.sh`：在 MediaProvider 启动前写 FuseHide 注入快照，成功后写 `fusehide_configured`。
3. `OneStepHidden/service.sh`：若 `update_only` 存在（更新模式），直接退出，不启动 PIF 后台、不改写配置；若 `attestation_skipped` 存在（BL 回锁保护），同样直接退出；否则在 `pif_configured` 不存在时启动后台 `bin/pif-setup.sh`，自己立即返回，不拖慢开机。
4. `pif-setup.sh`：等 `sys.boot_completed=1` 和网络就绪，清空可能干扰随机的 `PRODUCT/MODEL` 环境变量，执行 PIF 的 `autopif.sh`，校验新模板及 `spoofVendingSdk=true`、`spoofVendingBuild=false`，成功后写 `pif_configured`；失败写 `pif.failed`，下次开机再试。

状态目录 `/data/adb/onekeyhidden/`：

| 文件 | 含义 |
|---|---|
| `install.log` | 本次安装、配置、FuseHide 启动日志 |
| `install.log.prev` | 上一次安装日志（若存在） |
| `selection.env` | 内核、厂商、BL 状态/BL 隐藏模块、是否跳过证明栈、PathMask、Soter、挂载选择 |
| `install.complete` | 子模块安装及初始配置已完成 |
| `update_only` | 本次是更新模式；首启脚本据此不写普通配置、不启动 PIF（FuseHide 迁移有 `fusehide_reconfigure` 时例外） |
| `attestation_skipped` | BL 回锁保护已触发；`service.sh` 据此不启动 PIF 任务 |
| `fusehide_configured` | FuseHide 首启快照已写 |
| `fusehide_reconfigure` | LSPosed→Zygisk 迁移时安装阶段未能写快照，待 `post-fs-data.sh` 再试 |
| `pif_configured` / `pif.failed` | PIF 首次联网配置成功 / 最近一次失败原因 |
| `pif.log` | PIF 后台任务每次尝试的日志 |

## 重新安装与卸载

- 已安装 `Printx_Rubbish` 时，重新刷入进入更新模式，只更新已安装模块，不重置一次性标记；除强制关闭 TEESimulator 启动自动更新、用户选择配置 MT，以及 LSPosed→Zygisk 的 FuseHide 迁移外不写其他配置，详见「更新模式」。否则按全新安装重建状态、重置一次性标记并重新写配置。
- 卸载 OneStepHidden **只删除它自己的 `/data/adb/onekeyhidden/` 状态**，不会卸载由它装好的 7～10 个子模块（取决于 BL/厂商条件），也不会删除 keybox、PIF 配置或 FuseHide 快照。子模块请按需在管理器里逐个移除。
- 全新安装时 HMA-OSS 的桌面应用（管理器 APK）由 HMA-OSS 自己的安装器正常安装，OneStepHidden **不阻止、不禁用、不卸载**它：`payload/02-hma_oss_zygisk.zip` 中上游的 `manager.apk`、`customize.d/35-install-manager-app.sh` 与 `pm install --user ... manager.apk` 步骤保持原样。

## GitHub 仓库与 Release 发布

项目内已经带好发布脚手架：`.github/workflows/release.yml`、`scripts/release_meta.py` 和 `CHANGELOG.md`。没有硬编码任何尚不存在的 GitHub 用户名/仓库名，推到任意 `OWNER/REPO` 都能用。

### 首次上传

1. 在 GitHub 新建空仓库（建议 public；KernelSU 的 `updateJson` 需要匿名可读取），例如仓库名 `OneStepHidden`。
2. 在本目录初始化并推送到 `main`。`.gitignore` 会忽略 `dist/`、缓存和本地临时产物，约 39 MB 的二进制由 GitHub Actions 在发布时重新构建。

   ```sh
   git init -b main
   git add .
   git commit -m "release: d3Ck's OneStepHidden v1.0.7fix"
   git remote add origin https://github.com/OWNER/REPO.git
   git push -u origin main
   ```

3. 打开仓库 **Settings → Actions → General → Workflow permissions**，允许 **Read and write permissions**。工作流已声明 `permissions: contents: write`，但仍需仓库允许该权限，否则不能创建 Release 或推送元数据分支。
4. 建议在第一次发版前打开 **Settings → General → Releases → Enable release immutability**。工作流会先创建 draft、上传 ZIP 和 `.sha256`，最后才 publish，顺序兼容不可变发布；发布后的资产不要替换，修错只能发更高的 `versionCode`。
5. `release-meta` 分支不在首次上传内容里，由第一次 Release 工作流自动创建/更新，不要删除它。

### 每次发新版本

1. 修改 `src/module.prop`：`version=v1.0.8`（示例）并把 `versionCode` 增大。当前是 `10007`，以后每次发布必须更大，不能重复或回退。版本号接受 `v数字.数字.数字` 或热修复格式 `v数字.数字.数字fix`。
2. 在 `CHANGELOG.md` 顶部添加同名的二级标题小节，例如 `## v1.0.8 — 2026-01-01`，下面写本版变更。tag 必须和 `module.prop` 的 `version` 完全一致；Release 说明会取这个 tag 对应的小节。
3. 提交并推送到 `main`，然后打 tag 并推送：

   ```sh
   git add src/module.prop CHANGELOG.md
   git commit -m "release: v1.0.8"
   git push origin main
   git tag v1.0.8
   git push origin v1.0.8
   ```

推送 `v*` tag 后，[release.yml](.github/workflows/release.yml) 会自动：

1. 用真实仓库 `OWNER/REPO` 构建 `dist/OneStepHidden-<tag>.zip`，并在 ZIP 的 `module.prop` 中注入 `updateJson`。
2. 跑完整测试（包、Release 元数据、选型单测、模拟安装/首启流程）；任一失败都不会发版。
3. 生成 `update.json` 与只包含当前版本内容的 Release 说明。
4. `gh release create --draft` → 上传 ZIP 和 `.sha256` → `gh release edit --draft=false --latest`。每个 Release 只有一个 `.zip` 资产。
5. 发布成功后更新滚动分支 `release-meta` 中的 `update.json`。

发布后的 Release 资产示例：`OneStepHidden-v1.0.8.zip`、`OneStepHidden-v1.0.8.zip.sha256`，以及内置 MT 管理器的 `OneStepHidden-v1.0.8-withMT.zip`、`OneStepHidden-v1.0.8-withMT.zip.sha256`。`update.json` 指向默认版；更新检查文件位于：

```text
https://raw.githubusercontent.com/OWNER/REPO/release-meta/update.json
```

`update.json` 内容示例：

```json
{
  "version": "v1.0.8",
  "versionCode": 10008,
  "zipUrl": "https://github.com/OWNER/REPO/releases/download/v1.0.8/OneStepHidden-v1.0.8.zip",
  "changelog": "https://raw.githubusercontent.com/OWNER/REPO/v1.0.8/CHANGELOG.md"
}
```

Release ZIP 里的 `module.prop` 会带上 `updateJson=https://raw.githubusercontent.com/OWNER/REPO/release-meta/update.json`，已安装用户可在 KernelSU 管理器里检查更新。`changelog` 指向该 tag 自带的 `CHANGELOG.md`，所以历史版本说明不会随之后提交变化。

本地直接构建（不带 `--repo`）现在也会自动写入官方仓库的 `updateJson`，与 GitHub Release 工作流保持一致：

```powershell
python build.py
python tests\test_release.py
```

默认仓库固定为 `JiejueAwA/OneStepHidden`，生成的本地 ZIP 内 `module.prop` 会带：

```properties
updateJson=https://raw.githubusercontent.com/JiejueAwA/OneStepHidden/release-meta/update.json
```

也可以在 fork 或测试时显式覆盖：`python build.py --repo OWNER/REPO`；或者设置环境变量 `ONESTEPHIDDEN_REPO` / `GITHUB_REPOSITORY`。优先级为 `--repo` > `ONESTEPHIDDEN_REPO` > `GITHUB_REPOSITORY` > `JiejueAwA/OneStepHidden`。GitHub Actions 里会传真实 `GITHUB_REPOSITORY`，不需要手工修改 `module.prop` 的仓库地址。只有测试中显式构造空 repo 的 ZIP 才会没有 `updateJson`，`scripts/release_meta.py` 会拒绝这类包作为正式 Release 资产。

### 云更新的边界（本轮未实现模块内自更新）

上面的脚手架走的是 **KernelSU 管理器原生更新**路线：已安装模块的 `module.prop` 带 `updateJson`，管理器自行对比 `versionCode`、显示更新并下载 Release ZIP。模块脚本本身不联网检查 OneStepHidden 新版本，也不从 GitHub 拉取子模块载荷；PIF 的 `autopif` 只更新它自己的机型模板。

如果以后要落地「模块内部主动云更新」（例如在安装器或 action 按钮里请求 GitHub latest、下载、按当前已安装子集更新），需要先确定真实仓库和触发方式，再实现这些环节：发布时同时产出版本/SHA-256 清单；模块用固定 GitHub 仓库 URL 拉取清单和 ZIP；下载到临时目录、校验 SHA-256 后调用 `ksud module install`；更新时仍只更新已安装子集（已安装 Zygisk FuseHide 正常更新、LSPosed 版则迁移，伪回锁保护保留），任何下载/校验失败都回退本包离线载荷。**当前代码没有写这部分联网自更新，等你确认仓库后再做。**

## 开发、构建与测试

目录结构：

```text
OneKeyHidden/
├─ build.py                    # 校验载荷并生成可刷 ZIP（本地默认也注入官方 updateJson，可 --repo 覆盖）
├─ README.md
├─ CHANGELOG.md                 # 每个版本一节，同时作为 Release 说明来源
├─ .github/workflows/release.yml # tag → 构建/测试 → draft 上传 → publish → 更新 update.json
├─ scripts/release_meta.py      # 生成 update.json、校验 ZIP 与 tag、提取当前版本说明
├─ scripts/prepare_printx_payload.py # 从原始 Printx 包重打包出非交互载荷并固定源哈希
├─ src/
│  ├─ module.prop
│  ├─ customize.sh              # 预检、按序调用 ksud、写配置
│  ├─ post-fs-data.sh           # FuseHide 首启快照
│  ├─ service.sh                # 启动 PIF 后台任务；BL 回锁保护时直接跳过
│  ├─ uninstall.sh
│  ├─ bin/common.sh             # 条件检测、KMI/内核、校验、通用函数
│  ├─ bin/fusehide.sh           # FuseHide SharedPreferences/权限/SELinux
│  ├─ bin/pif-setup.sh          # PIF 联网、重试、验证
│  └─ assets/                   # FuseHide 两份配置模板
├─ payload/
│  ├─ SHA256SUMS
│  ├─ 01-zygisksu.zip … 09-hybrid_mount.zip
│  ├─ 10-tee_auto_toolbox.zip   # TEE_Auto-ToolBox v1.0
│  ├─ 06-printx_rubbish.zip     # Printx_Rubbish 非交互重打包
│  ├─ pathmask/                 # 8 个 KMI 版本
│  └─ keybox.xml
├─ mt/MT2.26.13.apk             # MT Manager APK；只由 --with-mt 打进 withMT 变体
├─ tests/
│  ├─ test_selection.sh
│  ├─ test_install.sh
│  ├─ test_package.py
│  └─ test_release.py
└─ dist/                        # 可刷 ZIP 及 .sha256
```

构建命令（在 `OneKeyHidden` 目录）：

```powershell
python build.py
python build.py --with-mt
python tests\test_package.py
python tests\test_release.py
```

`python build.py` 生成默认版 `dist/OneStepHidden-<version>.zip`（不含 MT APK）；`python build.py --with-mt` 另外生成 `dist/OneStepHidden-<version>-withMT.zip`（含 `mt/MT2.26.13.apk`）。本地默认也注入官方 `updateJson`。Release 工作流会同时构建并上传两套 ZIP 与各自的 `.sha256`；`update.json` 指向默认版，MT 管理器是否内置不影响 KernelSU 的版本更新检查。

或使用当前环境自带的 Python。Linux/Git Bash 下：

```sh
bash tests/test_selection.sh
bash tests/test_install.sh
```

`test_package.py` 默认**不重建**产物，而是直接检查 `dist/` 与当前 `src/`、`README.md` 是否逐字节一致，避免陈旧 ZIP 蒙混过关；需要临时重建设置时可加 `--rebuild`。`test_release.py` 用临时目录测试默认/withMT 两种构建（默认不含 MT APK、withMT 含且 SHA-256 正确）、`update.json`、版本说明提取、tag 匹配、校验和篡改拒绝等。其余测试覆盖：MT 管理器音量键选择（音量加安装并配置、音量减跳过、已安装时只改 `mt2_path` 不重装、已有偏好保留、默认官网下载/校验、withMT 离线使用包内 APK）、TEESimulator `keybox_update.conf` 缺省/已有配置的 `enabled=0` 合并（保留其他键、去重、幂等，全新安装生效、更新模式作为安全例外生效、BL 跳过时不写）、TEE_Auto-ToolBox 的安装与更新（只装不写配置；伪回锁时跳过并停用/恢复自动 keybox）、GitHub 最新 Release 版本门禁（低于时打开 browser、拒绝安装且不改状态；查询失败时警告并继续）、NyaZygisk/ReZygisk 的识别与 `remove` 标记（NyaZygisk 的 `zygisksu` ID 不误判为普通 Zygisk Next，Shamiko 等不误标，标记后继续安装）、厂商/联发科判定、BL 原始 bootconfig/cmdline 优先与 ro.boot 回退、BL 隐藏类模块识别（PIF/TEESim 不算专门 BL 隐藏模块、禁用的 Shamiko 不算）、临时 Root/伪回锁在全新安装与更新模式下均跳过 TEESim/PIF/PathMask、更新模式一般只更新已安装子集、Printx/ToolBox 例外始终更新、Zygisk FuseHide 正常更新且保留配置、LSPosed FuseHide 覆盖安装/禁用/重配置迁移、HMA-OSS 管理器 APK 安装步骤保留、其余配置不重写、旧挂载变体不切换、禁用标记保留、无匹配 KMI 载荷时保留旧 PathMask、Printx_Rubbish 始终安装且原交互安装器被移除、KMI 解析、内核阈值边界、属性文件编辑、19 个载荷的 SHA-256、条件开关、安装顺序、子模块失败的 fail-fast、FuseHide 快照内容与一次性标记（含 BL 跳过时仍生效）、PIF 首次成功/前两次失败后成功/全部失败/联网探测超时仍继续、`spoofVendingSdk=true` 与 `spoofVendingBuild=false`、`service.sh` 后台启动与跳过、卸载只清理自身状态，以及最终 ZIP 的 CRC/路径/源码一致性/嵌套载荷校验。

## 工作区日期目录约定（后续更新）

工作区里的源包按日期目录迭代，后续更新取名称日期最近的目录（`yymmdd`，当前是 `261219`）：

- `yymmdd`：自带 KernelSU nightlyRelease 管理器；`yymmdd/COMMON/` 放各子模块载荷。
- `yymmdd-NoManager`：不带 MT 管理器和管理器的版本。
- `yymmdd-SukiCI`：自带 SukiNova nightlyRelease 管理器。

OneStepHidden 不需要把上述管理器 APK 打进自己的包里，所以任选日期最新的合适目录取 `COMMON/` 载荷即可（它们不改变载荷文件）。后续每次只拿本次要更新的子模块 ZIP 替换对应 `payload/` 文件、同步 `payload/SHA256SUMS`、提升 `src/module.prop` 版本，再跑构建/测试/发布。NoMount 位于 `COMMON/Mount/`；v1.0.3 用的是 `261219/COMMON/Mount/NoMount-v2.4.0-release-875.zip`（原包未改，SHA-256 `4cdba64f9ae475de7b9cae0a698f22f8637cc70a8d47526c298a215da40ad8ce`）。

## 已验证与未验证

以下机型均已用 OneStepHidden v1.0.7fix 完成真机实测并全部通过：

| 机型 | 系统 | 内核 |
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

未验证：上表之外的机型、系统版本与内核组合尚未逐一真机验证。首次使用请保留日志，并确保有可恢复的 boot 镜像。
