# Changelog

## v1.0.8

- 更新内置 **Zygisk Next** 到 `1.5.4 (905-8e766fa-release)`，版本码 `905`；同步 `01-zygisksu.zip` 与 `payload/SHA256SUMS`。
- 更新内置 **NoMount** 到 `v2.4.1 (900)`，版本码 `900`；同步 `08-nomount.zip` 与 `payload/SHA256SUMS`。

## v1.0.7fix

- **修复版本判断误报**：兼容 `v1.0.7-Wp8JRgRQ` 这类带 8 位 Build 后缀的 GitHub Release tag，`v1.0.7`、`v1.0.7fix` 与对应的带后缀 tag 会按同一版本比较，不再出现「低于 GitHub 最新 Release」或一直显示「检测版本」。
- **修复 /data/adb/modules 为 777 时 Tosya 无法加载**：Viola 的加载链接会拒绝 group/world-writable 的路径，常见报错为 `viola: load: Permission denied (-13)`（退出码 4，而 `verify` 仍能通过）。安装时及每次开机 post-fs-data（Tosya 加载前）若检测到 root 拥有的 `/data/adb/modules` 带组/全局写权限，会自动改为 755，并在日志记录修复；正常权限设备不改动。
- **修复安装步骤计数异常**：目标步骤改为严格按本次实际执行的 ksud 安装动作计算（Zygisk Next、HMA-OSS、PathMask、挂载元模块）；移除已内置/停装模块的遗留计数后，不再提示「实际安装模块 3，目标安装模块 4」。
- **KMI 无法识别时手动选择载荷**：无法自动读取 KMI 时用音量键选择 `4.xx`、`5.10a12`、`5.10a13`、`5.15a13`、`5.15a14`、`6.1a14`、`6.6a15`、`6.12a16`、`6.18a17` 或跳过；选择结果会用于匹配 PathMask / NoMount。选 `4.xx` 时不安装 PathMask，走 4 系内核的 Hybrid Mount 方式。音量加＝确认，音量减＝下一项，超时跳过。
- **KernelSU UAPI < 7 时自动跳过 Zygisk Next**：不让 Zygisk Next 安装器因 UAPI 不足中断整个安装；若没有其他可用的 Zygisk 框架，也自动跳过依赖 Zygisk 的 HMA-OSS。
- **修复 FuseHide 管理器点击无法安装/启动**：从已移除的 07 模块 ZIP 中把管理器 APK 单独打包为 `payload/fusehide-manager.apk`，`webui.sh fusehide-action` 改为安装这个 APK；启动支持直接 Activity 与 MAIN/LAUNCHER Intent 回退。
- **修复 HMA-OSS 管理器不能自动安装**：HMA-OSS 模块安装后检查 `org.frknkrc44.hma_oss`，若未安装则把内嵌 `manager.apk` 解到 `/data/local/tmp`，用 `pm install -r -d --user 0` 安装/升级并检查结果。
- **彻底移除 TEE_Auto-ToolBox**：删除 `payload/10-tee_auto_toolbox.zip` 及清单条目，并移除安装/更新、卸载询问、伪回锁清扫与相关计数变量等运行时代码；内置「RKP 签发设置」保留，兼容沿用原数据目录 `/data/adb/TEE_Auto-ToolBox`。

## v1.0.7

- **内置 Play Integrity Fix [INJECT]**：把原 PIF 运行时放入模块内的 `pif/`，并把 PIF 的 Zygisk 库、脚本与 WebUI 中硬编码的模块路径改到 `/data/adb/modules/onekeyhidden/pif`；配置页新增 **Play Integrity Fix** 开关（默认开启，`pif_enabled`）与说明「弱级隐藏 BL」，其设置页直接嵌入 PIF 原版 WebUI，继续使用原 `pif.prop` 默认配置、`/data/adb/pif.prop` 自定义配置与首次启动 autopif 逻辑。PIF 的 post-fs-data、service 与 pif-setup 已接入 OKH 生命周期，旧的独立 `playintegrityfix` 模块在安装时清理。
- **FuseHide Zygisk 后端内置**：配置页「功能」区新增 **FuseHide**（说明「零宽字符修复」）；Zygisk 入口、`dex/injected.dex` 与 `libfusehide.so` 放入隐藏辅助目录，原 `zygisk_fusehide` 模块清理。点击入口按原模块 Action 逻辑处理：能检测到管理器 App 就直接打开，否则先用随包 APK 安装，再打开。
- **提取「本机 RKP 签发」**：从 TEE_Auto-ToolBox 提取本机 RKP 签发的后端 CLI 与二进制，新增 **RKP 签发设置** 功能入口（说明「欧加真设备专用，用于远程密钥签发」）与二级页：可看设备状态/前置条件，选择协议、是否携带设备指纹、填写可选指纹并发起本机签发。原 `TEE_Auto-ToolBox` 模块清理，RKP 数据目录保留。
- **RKP 签发设置补齐「修复 RKP 服务」**：二级页新增同名按钮，调用原 TEE 后端的 `rkp-device repair` 并展示输出；用于修复 RKP 服务状态。
- **修复 FuseHide 内置后端不生效**：无 `module.prop` 的隐藏 helper 目录会被内核继承为 `adb_data_file` SELinux 上下文，Zygote 无法加载其中 `dex/injected.dex` 和 `libfusehide.so`。安装时对两个 Zygisk helper 目录执行 `chcon -R u:object_r:system_file:s0`；修复后 MediaProvider maps 已确认加载 `libfusehide.so` 与 `injected.dex`。
- 将功能名拼写修正为 **Play Integrity Fix**（原 “Play Internal Fix”）。
- **修复 PIF 前端与后端断连**：PIF 原版 WebUI 在 iframe 中注册 `ksu.exec` 回调，但 KernelSU 的原生回调在主框架 `window` 上执行，iframe 里收不到。现在 iframe 的 `ksu.exec/spawn/toast` 转发给主框架的 `__okhPifExec/__okhPifToast`，并在主框架 bridge 就绪后才懒加载 PIF iframe；已用 http 同源 mock 验证命令回调不再抛错、配置页面正常拿到后端返回值。
- **不再安装/更新 TEE_Auto-ToolBox**：`10-tee_auto_toolbox.zip` 不再参与安装流程，RKP 功能继续由内置的「RKP 签发设置」提供。安装时如果检测到仍装有 `TEE_Auto-ToolBox`，会询问是否卸载：音量加=卸载、音量减=保留，**未按键/超时默认卸载**，卸载通过 KernelSU 的 `remove` 标记完成；选择保留则不再随 OneStepHidden 更新。
- **Play Integrity Fix 设置页增加「工作中」徽标**：与 I/O Hide/Tosya 同款标题状态徽标；`webui.sh status` 读取内部 `pif/module.prop` 的 `Working, module is loaded` 注入状态，开关关闭、未就绪或不可用时显示对应状态，中/繁/英三语同步。
- **内置 TEE Simulator（MapleSU v6.0.41）**：将官方 `FengQiuFQ/TEESimulator-MapleSU` 的 `tricky_store` 扁平运行时嵌入 `ts/`，二级设置页继续由 iframe 展示；功能区新增 **TEE Simulator** 开关（`ts_enabled`，默认开启），副标题「隐藏Bootloader」。只隐藏 TEE Simulator 页面自带的设置齿轮按钮，主题/语言跟随 OKH。`service.sh` 每次开机启动内置 TS，配置数据继续使用 `/data/adb/tricky_store`，不重置原有配置；原独立 `tricky_store` 模块清理。
- **TEE Simulator 剔除联网 KeyBox 自动更新**：内嵌 WebUI 的证书自动更新卡片不再显示也不再请求 `kbu_status`；内嵌 `service.sh` 移除开机 `kbu-tick` 的联网更新分支（写入 `kbu=disabled`）；其余 KeyBox、证书、Soter、作用域和隐藏 Bootloader 配置不变。
- **TEE Simulator 标明工作状态并优化启动**：二级设置页标题旁增加和 I/O Hide/PIF 同款的状态徽标，读取 `ksu_status` 的 `daemon=` 与 `inject=ok` 判断；TS 启动改为在 OKH `service.sh` 内同步等待其短启动器返回，避免状态停在 supervisor。
- **修复软重启后 TEE Simulator 状态卡在 supervisor**：把内嵌 TS 的最终检测/inject 循环从后台子 shell 改为同步执行，并在 OKH `service.sh` 等待 `inject=ok`/`done=1`；KernelSU 软重启测试后 `ts_working=1`。
- **PIF 与 TEE Simulator 语言跟随 OKH**：两个 iframe 加载时带 OKH 解析后的语言（简体/繁体/英文）；切换 OKH 语言后已加载的 iframe 会按新语言重新加载。PIF 映射到 zh-CN/zh-TW/en，TEE Simulator 映射到 zh-CN/en。
- **TEE Simulator 背景透明**：TEE Simulator iframe 页面的 `html/body` 背景改为透明并隐藏装饰性枫叶，`subpage-frame` 去除底色；PIF 仍保留自己的页面背景（透明改写回退）。
- **PIF / TEE Simulator 二级页精简**：隐藏 PIF 内置的「Play Integrity Fix」大标题；隐藏 TEE Simulator 页内自带设置齿轮、刷新按钮、标题、枫叶图标和读取状态占位。TS 设置入口与其二级设置页保留。二级页返回一级页时增加普通右滑平移动画。
- 配置页标题副标题「管理内置功能与 PathMask 自动功能」已删除；进入二级菜单也加入同样的普通平移动画。
- **构建产物清理**：从 `payload/`、`SHA256SUMS`、`build.py` 的必需载荷清单和打包测试中移除 `04-playintegrityfix.zip`、`05-tricky_store.zip`、`07-zygisk_fusehide.zip`；安装器也删除对应的旧子模块安装/更新分支和 FuseHide 安装询问，全部只使用内置运行时。
- **记住 MT 管理器配置选择**：选择结果写入 `/data/adb/onekeyhidden/mt_manager_choice`（成功配置写 `yes`，否则写 `no/timeout/unavailable`），后续更新直接跳过询问；另读取 MT 管理器 SharedPreferences 的当前 `mt2_path`，只要不是官方默认 `/sdcard/MT2` 也同样跳过提示。
- **FuseHide 功能行增加「工作中」指示**：不添加开关，只在原开关位置放一个 49×28px 的同款状态徽标；`webui.sh status` 检查 MediaProvider 的 maps 是否加载 `libfusehide.so`，正常显示工作中，否则显示未就绪。进入/退出二级菜单分别为 28px 的普通平移动画与同款反向动画。
- **内核低于 5.10 时禁用 Tosya 与软重启**：`webui.sh status` 输出 `legacy_kernel=1`，前端禁用这两个开关并显示提示；`webui.sh get/set tosya_enabled` 与 `soft-reboot` 命令在后端同样拒绝开启/执行（仅真机状态生效）。
- **主页信息卡新增字段**：最上方依次增加「OneStepHidden版本号」和「OneStepHidden Build号」，KMI 下方增加「内核版本号」。OneStepHidden Build 由 `build.py` 在每次构建时用密码学安全随机数生成 8 位大小写英文数字，写入随包 `build-id` 并显示在主页。
- **新增「软重启」一键开关**：从 `H:\soft_restart_fix.zip`（v1.2.3）提取 arm64 的 `pid_wrap` 与 `emulated-soft-reboot.sh` 并内置到 OKH。功能区新增 **软重启** 开关，说明「不触发uid计数的软重启」；点击后经 `webui.sh soft-reboot` 调用 KernelSU 的 `ksud soft-reboot`，由内置 hook 执行 PID 回绕修复，不保留可切换状态。
- **伪回锁时永久关闭 PIF / TEE Simulator**：当安装状态为伪回锁（`attestation_skipped`）时，`webui.sh get` 对 `pif_enabled` / `ts_enabled` 固定返回 0，`set 1` 被后端拒绝；主页对应开关被禁用并显示伪回锁保护提示，PIF 的 Zygisk helper、PIF 开机脚本和 TEE Simulator 启动也都被跳过。
- **系统返回键导航**：二级页按返回键回到进入它的页面，一级页按返回键回到主页；页面前进/后退同时维护 URL hash，主界面浏览器历史与返回键保持一致。
- **修复内置 Tosya 首次启动校验失败**：安装器原先对整个 `internal/tosya/bin/*` 执行 `chmod 0755`，连带把 `viola.sha256` 和 `tosya-sync.sha256` 设成可执行；Viola 的目录校验要求 `.sha256` sidecar 不可执行，于是返回 `Invalid argument (-22)` 和「Viola verification failed」，内核模块不会加载。现在只把 `viola`、`tosya-sync` 和根脚本设为可执行，所有 `.sha256` sidecar 固定为 0644。
- **模块设置页增加「工作中」状态标识**：I/O Hide 与 Tosya 设置页标题右侧新增动态徽标；Tosya 由后端 `tosya-info` 实时执行 Viola ping，内核模块已加载即显示“工作中”，同步进度仍由「同步状态」行显示，I/O Hide 按启用状态与内置文件可用性显示，停用/未就绪/不可用分别显示对应文案（中、繁、英三语）。
- **竖屏手机导航样式底栏修复**：移除底部导航的 440px 宽度上限；在小于 900px 的手机竖向布局（含一加平板 Pro 的 808px CSS 竖屏）底栏现在横跨 `100vw - 24px`，最右的“设置”标签可达到屏幕右侧。另给底部标签补上 `touch-action:none`，避免 Android WebView 把横向拖动误判为滚动。

- **主页 KMI 识别改为读取内核名**：webui.sh status 不再用内核主/次版本 + 
o.build.version.release 拼 KMI，而是直接取 uname -r，用其中的 androidNN 分支和内核主/次版本得到如 ndroid14-6.1 的 KMI，并额外输出 kernel= 原始内核名字。KMI 无法识别时主页状态信息卡直接展示原始内核版本（而不是「无法侦测」）。
- 新增 OneStepHidden **WebUI**（`webroot/index.html`、`style.css`、`app.js`）：按 Miuix 官方组件/色板/动画实现 **主页 / 配置 / 设置** 三页。手机端底部 GlassNavigationBar；平板端 GlassNavigationRail 按官方形态实现：展开是起始边 12dp 外边距、250dp 宽、20dp 圆角的悬浮玻璃面板（开关 44dp、行高 42dp、行距 46dp），收起后 morph 为顶部居中的 44dp 纯文字胶囊（仅文字、开关占前置槽位、行高 38dp、按标签宽度压缩/分配槽位，300ms `cubic-bezier(.4,0,.2,1)`）。底部 bar、rail 和分段主题滑块均支持按住拖动、松手吸附；指示器使用 Miuix 双边缘弹簧（leading `.7/.4s`、trailing `.75/.5s`、拖动跟随 `1/.15s`）连续跟手，包含同项拖尾拉伸、跨项切换回弹，按住时按 `glassPressScale` 缩小到 0.9；rail 展开态拖动限制在首尾目标行范围，按 25% → 5% → 1% 分段阻尼并在 24px 内封顶。所有页面与玻璃表面在启动时一并载入，背景图预加载；页面切换不播放会形成 backdrop root 的 transform/opacity 入场动画，切页时实时 backdrop-filter 不会中断。
- 主页：TopAppBar 大标题、纯色状态 Card（工作中 / 已更新但未生效 / 工作异常）与版本检测副标题（当前已经是最新 / 有新版本 / 检测版本）；信息 Card 右侧对齐显示当前管理器、管理器版本、内核 KMI（无法侦测时显示「无法侦测」）。`bin/webui.sh status` 读取模块目录状态、`update` 标记、已安装管理器包与 `dumpsys` versionName、`uname/getprop` KMI；`bin/webui.sh update` 用现有发布查询与版本比较，无网络或无法比较时返回「检测版本」。
- 新增加载 **「解锁后自动热重载 PathMask」** 开关（默认**开启**）的配置页与 PathMask 分组副标题；新增设置页：GlassTabRow segmented 的 `浅色/深色/跟随系统` 主题切换，以及 GlassDropdownPreference 的 `语言 / language`（固定字面标签）语言选择（简体中文 / English / 繁體中文（香港） / 跟随系统）。语言列表按官方 `placeGlassDropdownPopup` 规则锚定行内当前值（12dp 安全边距、200–288dp 约束与内容宽度、44dp 项高、20dp 横向项内边距）。起始矩形取当前值文本的实测宽度 `+2`、高度 `+1`，以文本中心为起点，按官方 arc 双弹簧（尺寸 `.8/.40s`、中心 `.8/.26s`）向左下方展开并带向下回弹；「语言 / language」标题文本保持不动、不淡出不模糊；只有右侧当前值副标题区域（文本和箭头）原地按覆盖进度淡出模糊（10% 开始，85% 完全透明；模糊仅在矩形回到原位时归 0），关闭时原位恢复，退场淡出并模糊；按住语言行越过 8px 触摸阈值后可下滑命中列表项并松手选择，直接按住列表项也可滑动选择。界面完整支持简体中文、繁体中文（香港）与英文。
- **玻璃材质**：页面使用主题纯色背景（验货照片已移除）；所有卡片表面（主页状态大卡、主页信息卡、配置设置卡、设置页 glass 卡片、主题分段轨道）、底部导航栏、导航 rail、语言列表统一改为实时 Frosted Glass；其中状态大卡使用 Frosted Glass 底 + 状态主题色 60% 不透明度遮罩，文字和状态圆点表达状态（参照 liquid-glass.ybouane.com 的 Frosted Glass 预设）：实时 `backdrop-filter: blur(10px) saturate(125%) brightness(1.03)`、主题 tint 和柔和投影；已回滚此前的 6% 缩放折射环、2% 放大、Xiaomi blur80 与 RGB 色散/彩色边缘，不带细描边。材质由浏览器实时采样，不是静态色块或截屏。
- **语言列表动画与滑动指示器**：列表动画整体略放慢（open 尺寸 `.40s` / 中心 `.26s`，close 尺寸 `.26s` / 中心 `.40s`），保留从文本 `textWidth+2 × textHeight+1` 起始矩形向左下方展开及向下回弹；连续打断必须等上一轮至少走到 70%，否则忽略本次请求；补齐跟随选中项和拖动悬停项的列表滑动指示器。
- WebUI 配置扩展为白名单键 `pathmask_auto_reload=1|0`、`theme_mode=system|light|dark`、`language=system|zh-CN|zh-HK|en`，保存在 `/data/adb/onekeyhidden/webui.conf`，保留未知配置行并原子写入；`okh_webui_setting_get/set` 与 `webui.sh get/set` 拒绝未知键和非法值。
- **实现解锁后 PathMask 自动热重载**：新增 `bin/pathmask-autoreload.sh`，`service.sh` 每次开机启动轻量守护；等 `sys.boot_completed=1` 后，以 `sys.user.0.ce_available=true`（首次解锁；失败回退 WMS `showing=false`）判定解锁，随后执行与 PathMask 官方 WebUI「保存并热重载」相同的序列：清理 `load_fail_count` / `load_fail_reason` / `scene_debugfs_watch.stop`，按 `procguard.conf=1` 卸载 procguard，`rmmod pathmask` 后以 `PATHMASK_RESET_FAIL_GUARD=1 PATHMASK_IGNORE_FAIL_GUARD=1 PATHMASK_INITIAL_DELAY_SECONDS=0 PATHMASK_WAIT_SECONDS=5` 运行 PathMask 的 `service.sh`；不写 PathMask 配置。设置关闭、PathMask 缺失/禁用、设置中途关闭会跳过/取消；同一 boot_id 只触发一次，状态记录 `pathmask_autoreload.state`、`install.log` 与 `pathmask_autoreload.last.log`。新增 `tests/test_pathmask_autoreload.sh` 覆盖开关、解锁重载顺序、procguard、失败、超时与去重。
- **KMI 载荷缺失改为跳过，不再中止整个安装**：全新/补装与更新模式下，PathMask 没有当前 KMI 的内置包时警告并跳过（`PATHMASK_REQUIRED=0`、`PATHMASK_KMI=`），其余模块继续；NoMount 为纯 LKM，若 `08-nomount.zip` 没有当前 KMI 的 `.ko`，在调用 `ksud` 前跳过挂载元模块（`MOUNT_SELECTION=none`），避免其上游安装器 `abort`。Tosya 继续仅在唯一匹配 KMI 时安装；Hybrid Mount 由自身处理多后端，不受此规则影响。

- **Tosya 升级为 GitHub v0.8.0 源码构建的自签名 dev 版**：拉取 tag `v0.8.0`（commit `5a955e7fc00faa0f4964da5d43cdd1c3098614b0`）；Viola、tosya-sync 的 module-dir 校验及默认路径改为 `internal/tosya`；NDK r30 重编并 strip 两个用户态程序；9 个 KMI 的 `.ko` 在官方 `ddk-min:*-20261202` DDK 环境中全部重建，`loader digest` 绑定新 Viola；用一次性 P-521 dev 子密钥（fingerprint `6E49B609D961AB28891F6985D303152F452AA29B`）重签 manifest。产物为 `Tosya (Development) / v0.8.0-okh-10220-dev / versionCode 10220`。安装仍生成 `internal/tosya/module.prop.orig`，`post-fs-data.sh`/`service.sh` 直接运行内部路径，不再使用命名空间包装。
- **I/O Hide v2.0.1 内置合并**：Zygisk 库放在模块根 `zygisk/arm64-v8a.so`，配置放 `iohide.conf`（库内硬编码路径已改成 `/data/adb/modules/onekeyhidden/iohide.conf`），配置页有总开关与二级设置页；I/O Hide 的 HTML/CSS/JS 已直接并入主 index（`#iohideApp`），不再用 iframe，按 OneKeyHidden 的 Miuix 色调/Frosted Glass 卡片重排、背景透明；「数值」模式从原生 select 改为语言选择的同一套玻璃下拉控件（同款样式、双弹簧圆弧展开、值文字淡出模糊、指针拖动选择、70% 反向阈值）。
- **Printx_Rubbish v22 内置合并**：`internal/printx` 保存 `PrintX.sh`、service、module.prop 与 cron 目录，路径改为 OneKeyHidden 内部；service.sh 每次开机启动其 cron 服务，不单独安装子模块。
- **旧独立模块一次性清理**：检测到旧 `tosya`、`zygisk_iohide`、`Printx_Rubbish` 时，安装成功后删除它们的 `/data/adb/modules(/…/modules_update)` 目录、`service.d/.tosyacleanup.sh` 和 `/data/media/0/Android/PrintX` 旧配置数据；后续升级不再删除内置配置。
- **更新模式新判定**：`UPDATE_MODE=1` 现在由 `Printx_Rubbish` 已安装 **或** `onekeyhidden` 自身已安装触发；其余已安装子模块更新逻辑不变。
- **Zygisk Next 更新到 903**：`01-zygisksu.zip` 更新为官方 CI pre-release `v1.5.3 (903-ee759c9)`（SHA-256 `df8671f7…`），并同步 payload 清单。
- **WebUI 功能页与动效**：一级配置页新增「功能」分区：I/O Hide 与 Tosya 各带开关和「IO hide设置」「Tosya设置」二级入口，循环清理开关禁用且始终开启；未安装 PathMask 时自动热重载开关禁用并置灰，无匹配 KMI 时 Tosya 开关禁用。子页复用 Miuix/Frosted Glass 风格。
- **触摸拖动与切页动画**：修复主题分段轨道、语言触发器/选项列表与平板 rail 的触摸拖动（补 `touch-action:none`）；一级页切换旧页立即隐藏（不参与动画、无淡出/模糊），仅对新页的 `.content` 层用 Web Animations 从 105% 缩到 100%。手机底栏、平板 rail 和侧栏是 `.content` 外的实时兄弟层，不进入该 transform、不经过 View Transition 快照，缩放期间可继续点击/拖动切页且毛玻璃实时保持，无切页冷却/底栏卡住；PathMask 开关行去掉图标。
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
