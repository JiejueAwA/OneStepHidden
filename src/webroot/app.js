(() => {
    "use strict";

    const MODULE_DIR = "/data/adb/modules/onekeyhidden";
    const HELPER = `${MODULE_DIR}/bin/webui.sh`;
    const SETTING_KEYS = {
        autoReload: "pathmask_auto_reload",
        iohide: "iohide_enabled",
        tosya: "tosya_enabled",
        pif: "pif_enabled",
        ts: "ts_enabled",
        theme: "theme_mode",
        language: "language"
    };
    const PAGES = ["home", "config", "settings"];
    const THEMES = ["light", "dark", "system"];
    const LANGUAGES = ["system", "zh-CN", "zh-HK", "en"];

    const TRANSLATIONS = {
        "zh-CN": {
            "nav.home": "主页",
            "nav.config": "配置",
            "nav.settings": "设置",
            "home.title": "主页",
            "home.note": "状态由 OneStepHidden 本地模块与 GitHub 最新版本自动检测。",
            "info.manager": "当前管理器",
            "info.managerVersion": "管理器版本",
            "info.kmi": "内核KMI",
            "info.stepVersion": "OneStepHidden版本号",
            "info.buildId": "OneStepHidden Build号",
            "info.kernelVersion": "内核版本号",
            "info.unknown": "无法侦测",
            "config.title": "配置",
            "config.subtitle": "管理内置功能与 PathMask 自动功能",
            "config.features": "功能",
            "config.featuresHint": "内置模块",
            "config.iohide": "I/O Hide",
            "config.iohideDesc": "解决 Lsposed检测",
            "config.iohideSettings": "IO hide设置",
            "config.tosya": "Tosya",
            "config.tosyaDesc": "解决 隐藏应用列表（2）检测",
            "config.tosyaSettings": "Tosya设置",
            "config.pif": "Play Integrity Fix",
            "config.pifDesc": "弱级隐藏 BL",
            "config.pifSettings": "Play Integrity Fix 设置",
            "config.pifUnavailable": "当前版本未内置 Play Integrity Fix · 无法开启",
            "config.teesimulator": "TEE Simulator",
            "config.teesimulatorDesc": "隐藏Bootloader",
            "config.teesimulatorSettings": "TEE Simulator 设置",
            "config.teesimulatorUnavailable": "当前版本未内置 TEE Simulator · 无法开启",
            "config.fakeRelockLocked": "伪回锁保护：PIF 与 TEE Simulator 已永久关闭",
            "config.legacyKernelLocked": "内核低于 5.10：Tosya 与软重启不可用",
            "config.fusehide": "FuseHide",
            "config.fusehideDesc": "零宽字符修复",
            "config.fusehideSettings": "打开 FuseHide",
            "config.rkp": "RKP 签发设置",
            "config.rkpDesc": "欧加真设备专用，用于远程密钥签发",
            "config.rkpOpen": "打开 RKP 签发设置",
            "config.softReboot": "软重启",
            "config.softRebootDesc": "不触发uid计数的软重启",
            "softReboot.busy": "正在软重启…",
            "softReboot.failed": "软重启失败",
            "rkp.status": "设备状态",
            "rkp.protocol": "签发协议",
            "rkp.protocolAuto": "自动",
            "rkp.includeFingerprint": "在 CSR 中包含设备指纹",
            "rkp.fingerprint": "设备指纹（可选）",
            "rkp.provision": "开始本机 RKP 签发",
            "rkp.loading": "读取中…",
            "rkp.ready": "设备就绪",
            "rkp.blocked": "设备不满足条件",
            "rkp.error": "读取状态失败",
            "rkp.busy": "正在签发…",
            "rkp.done": "签发完成",
            "rkp.failed": "签发失败",
            "rkp.confirm": "将向本机 KeyMint TA 发起 RKP 签发并提交给 Google，生成的文件包含私钥。是否继续？",
            "rkp.needsConfirm": "需要确认后继续",
            "rkp.repair": "修复 RKP 服务",
            "rkp.repairRunning": "正在修复 RKP 服务…",
            "rkp.repairDone": "RKP 服务修复完成",
            "rkp.repairFailed": "RKP 服务修复失败",
            "config.printx": "循环清理",
            "config.printxDesc": "清理废弃文件",
            "config.alwaysOn": "始终开启",
            "config.pathmaskUnavailable": "未安装 PathMask · 无法开启",
            "config.tosyaUnavailable": "当前设备没有匹配的 Tosya 内核模块 · 无法开启",
            "config.iohideUnavailable": "当前版本未内置 I/O Hide · 无法开启",
            "tosya.version": "版本",
            "tosya.kmi": "已选 KMI",
            "tosya.sync": "同步状态",
            "tosya.note": "Tosya 内核模块与 HMA 同步日志：",
            "tosya.empty": "暂无日志",
            "module.working": "工作中",
            "module.notReady": "未就绪",
            "module.off": "已停用",
            "module.unavailable": "不可用",
            "config.groupHint": "自动热重载",
            "config.autoReload": "解锁后自动热重载 PathMask",
            "config.autoReloadDesc": "每次开机完成锁屏解锁后自动触发一次 PathMask 热重载。",
            "config.note": "默认开启。修改后立即保存，并在下一次开机解锁时生效。",
            "config.stateOn": "已开启 · 每次解锁后自动热重载",
            "config.stateOff": "已关闭 · 解锁后不再自动热重载",
            "config.stateLoading": "正在读取设置…",
            "config.stateSaving": "正在保存…",
            "config.stateFailed": "读取设置失败，请重新打开 WebUI",
            "config.stateUnavailable": "请在 KernelSU / SukiSU 管理器中打开本页面",
            "settings.title": "设置",
            "settings.appearance": "外观",
            "settings.theme": "主题模式",
            "settings.light": "浅色",
            "settings.dark": "深色",
            "settings.system": "跟随系统",
            "settings.languageSection": "语言",
            "settings.followSystem": "跟随系统",
            "settings.note": "外观与语言偏好保存在 OneStepHidden 的本地配置中。",
            "status.working": "工作中",
            "status.pending": "已更新但未生效",
            "status.error": "工作异常",
            "update.latest": "{version} 当前已经是最新",
            "update.available": "{version} 有新版本",
            "update.unknown": "{version} 检测版本",
            "manager.sukisu": "SukiSU",
            "manager.kernelsu": "KernelSU",
            "manager.kernelsu_next": "KernelSU Next",
            "manager.finalsu": "FinalSU",
            "manager.folkpatch": "FolkPatch",
            "manager.apatch": "APatch",
            "manager.unknown": "无法侦测",
            "toast.on": "已开启 · 下次解锁后自动热重载 PathMask",
            "toast.off": "已关闭 · 不再自动热重载 PathMask",
            "toast.featureOn": "已开启，重启后生效",
            "toast.featureOff": "已关闭，重启后生效",
            "toast.saveFailed": "保存失败：{message}",
            "toast.themeLight": "已切换为浅色",
            "toast.themeDark": "已切换为深色",
            "toast.themeSystem": "已跟随系统主题",
            "toast.languageChanged": "语言已切换",
            "rail.toggle": "折叠或展开导航栏"
        },
        "zh-HK": {
            "nav.home": "主頁",
            "nav.config": "配置",
            "nav.settings": "設定",
            "home.title": "主頁",
            "home.note": "狀態由 OneStepHidden 本地模組與 GitHub 最新版本自動檢測。",
            "info.manager": "目前管理器",
            "info.managerVersion": "管理器版本",
            "info.kmi": "核心 KMI",
            "info.stepVersion": "OneStepHidden版本號",
            "info.buildId": "OneStepHidden Build號",
            "info.kernelVersion": "核心版本號",
            "info.unknown": "無法偵測",
            "config.title": "配置",
            "config.subtitle": "管理內建功能與 PathMask 自動功能",
            "config.features": "功能",
            "config.featuresHint": "內建模組",
            "config.iohide": "I/O Hide",
            "config.iohideDesc": "解決 Lsposed檢測",
            "config.iohideSettings": "IO hide設定",
            "config.tosya": "Tosya",
            "config.tosyaDesc": "解決 隱藏應用列表（2）檢測",
            "config.tosyaSettings": "Tosya設定",
            "config.pif": "Play Integrity Fix",
            "config.pifDesc": "弱級隱藏 BL",
            "config.pifSettings": "Play Integrity Fix 設定",
            "config.pifUnavailable": "目前版本未內建 Play Integrity Fix · 無法開啟",
            "config.teesimulator": "TEE Simulator",
            "config.teesimulatorDesc": "隱藏Bootloader",
            "config.teesimulatorSettings": "TEE Simulator 設定",
            "config.teesimulatorUnavailable": "目前版本未內建 TEE Simulator · 無法開啟",
            "config.fakeRelockLocked": "偽回鎖保護：PIF 與 TEE Simulator 已永久關閉",
            "config.legacyKernelLocked": "核心低於 5.10：Tosya 與軟重啟不可用",
            "config.fusehide": "FuseHide",
            "config.fusehideDesc": "零寬字元修復",
            "config.fusehideSettings": "開啟 FuseHide",
            "config.rkp": "RKP 簽發設定",
            "config.rkpDesc": "歐加真裝置專用，用於遠端金鑰簽發",
            "config.rkpOpen": "開啟 RKP 簽發設定",
            "config.softReboot": "軟重啟",
            "config.softRebootDesc": "不觸發uid計數的軟重啟",
            "softReboot.busy": "正在軟重啟…",
            "softReboot.failed": "軟重啟失敗",
            "rkp.status": "裝置狀態",
            "rkp.protocol": "簽發協議",
            "rkp.protocolAuto": "自動",
            "rkp.includeFingerprint": "在 CSR 中包含裝置指紋",
            "rkp.fingerprint": "裝置指紋（可選）",
            "rkp.provision": "開始本機 RKP 簽發",
            "rkp.loading": "讀取中…",
            "rkp.ready": "裝置就緒",
            "rkp.blocked": "裝置不符合條件",
            "rkp.error": "讀取狀態失敗",
            "rkp.busy": "正在簽發…",
            "rkp.done": "簽發完成",
            "rkp.failed": "簽發失敗",
            "rkp.confirm": "將向本機 KeyMint TA 發起 RKP 簽發並提交給 Google，產生的檔案包含私鑰。是否繼續？",
            "rkp.needsConfirm": "需要確認後繼續",
            "rkp.repair": "修復 RKP 服務",
            "rkp.repairRunning": "正在修復 RKP 服務…",
            "rkp.repairDone": "RKP 服務修復完成",
            "rkp.repairFailed": "RKP 服務修復失敗",
            "config.printx": "循環清理",
            "config.printxDesc": "清理廢棄檔案",
            "config.alwaysOn": "始終開啟",
            "config.pathmaskUnavailable": "未安裝 PathMask · 無法開啟",
            "config.tosyaUnavailable": "目前裝置沒有符合的 Tosya 內核模組 · 無法開啟",
            "config.iohideUnavailable": "目前版本未內建 I/O Hide · 無法開啟",
            "tosya.version": "版本",
            "tosya.kmi": "已選 KMI",
            "tosya.sync": "同步狀態",
            "tosya.note": "Tosya 內核模組與 HMA 同步日誌：",
            "tosya.empty": "暫無日誌",
            "module.working": "工作中",
            "module.notReady": "未就緒",
            "module.off": "已停用",
            "module.unavailable": "不可用",
            "config.groupHint": "自動熱重載",
            "config.autoReload": "解鎖後自動熱重載 PathMask",
            "config.autoReloadDesc": "每次開機完成鎖屏解鎖後自動觸發一次 PathMask 熱重載。",
            "config.note": "預設開啟。修改後會立即儲存，並在下一次開機解鎖時生效。",
            "config.stateOn": "已開啟 · 每次解鎖後自動熱重載",
            "config.stateOff": "已關閉 · 解鎖後不再自動熱重載",
            "config.stateLoading": "正在讀取設定…",
            "config.stateSaving": "正在儲存…",
            "config.stateFailed": "讀取設定失敗，請重新開啟 WebUI",
            "config.stateUnavailable": "請在 KernelSU / SukiSU 管理器中開啟本頁面",
            "settings.title": "設定",
            "settings.appearance": "外觀",
            "settings.theme": "主題模式",
            "settings.light": "淺色",
            "settings.dark": "深色",
            "settings.system": "跟隨系統",
            "settings.languageSection": "語言",
            "settings.followSystem": "跟隨系統",
            "settings.note": "外觀與語言偏好會儲存在 OneStepHidden 的本地設定中。",
            "status.working": "工作中",
            "status.pending": "已更新但未生效",
            "status.error": "工作異常",
            "update.latest": "{version} 目前已是最新",
            "update.available": "{version} 有新版本",
            "update.unknown": "{version} 檢查版本",
            "manager.sukisu": "SukiSU",
            "manager.kernelsu": "KernelSU",
            "manager.kernelsu_next": "KernelSU Next",
            "manager.finalsu": "FinalSU",
            "manager.folkpatch": "FolkPatch",
            "manager.apatch": "APatch",
            "manager.unknown": "無法偵測",
            "toast.on": "已開啟 · 下次解鎖後自動熱重載 PathMask",
            "toast.off": "已關閉 · 不再自動熱重載 PathMask",
            "toast.featureOn": "已開啟，重新啟動後生效",
            "toast.featureOff": "已關閉，重新啟動後生效",
            "toast.saveFailed": "儲存失敗：{message}",
            "toast.themeLight": "已切換為淺色",
            "toast.themeDark": "已切換為深色",
            "toast.themeSystem": "已跟隨系統主題",
            "toast.languageChanged": "語言已切換",
            "rail.toggle": "摺疊或展開導覽列"
        },
        "en": {
            "nav.home": "Home",
            "nav.config": "Config",
            "nav.settings": "Settings",
            "home.title": "Home",
            "home.note": "Status is checked automatically from the local OneStepHidden module and the latest GitHub version.",
            "info.manager": "Current manager",
            "info.managerVersion": "Manager version",
            "info.kmi": "Kernel KMI",
            "info.stepVersion": "OneStepHidden version",
            "info.buildId": "OneStepHidden Build",
            "info.kernelVersion": "Kernel version",
            "info.unknown": "Unable to detect",
            "config.title": "Config",
            "config.subtitle": "Manage built-in features and PathMask automation",
            "config.features": "Features",
            "config.featuresHint": "Built-in modules",
            "config.iohide": "I/O Hide",
            "config.iohideDesc": "Bypass LSPosed detection",
            "config.iohideSettings": "IO hide settings",
            "config.tosya": "Tosya",
            "config.tosyaDesc": "Bypass Hide My Applist (2) detection",
            "config.tosyaSettings": "Tosya settings",
            "config.pif": "Play Integrity Fix",
            "config.pifDesc": "Weak-level bootloader hiding",
            "config.pifSettings": "Play Integrity Fix settings",
            "config.pifUnavailable": "Play Integrity Fix is not bundled in this build · cannot enable",
            "config.teesimulator": "TEE Simulator",
            "config.teesimulatorDesc": "Hide Bootloader",
            "config.teesimulatorSettings": "TEE Simulator settings",
            "config.teesimulatorUnavailable": "TEE Simulator is not bundled in this build · cannot enable",
            "config.fakeRelockLocked": "Fake relock protection: PIF and TEE Simulator are permanently off",
            "config.legacyKernelLocked": "Kernel older than 5.10: Tosya and soft reboot unavailable",
            "config.fusehide": "FuseHide",
            "config.fusehideDesc": "Zero-width character fix",
            "config.fusehideSettings": "Open FuseHide",
            "config.rkp": "RKP signing settings",
            "config.rkpDesc": "For OnePlus/OPPO/Realme devices only — remote key attestation",
            "config.rkpOpen": "Open RKP signing settings",
            "config.softReboot": "Soft reboot",
            "config.softRebootDesc": "Soft reboot without triggering UID counters",
            "softReboot.busy": "Soft rebooting…",
            "softReboot.failed": "Soft reboot failed",
            "rkp.status": "Device status",
            "rkp.protocol": "Signing protocol",
            "rkp.protocolAuto": "Automatic",
            "rkp.includeFingerprint": "Include device fingerprint in CSR",
            "rkp.fingerprint": "Device fingerprint (optional)",
            "rkp.provision": "Start local RKP signing",
            "rkp.loading": "Loading…",
            "rkp.ready": "Device ready",
            "rkp.blocked": "Requirements not met",
            "rkp.error": "Failed to read status",
            "rkp.busy": "Signing…",
            "rkp.done": "Signing complete",
            "rkp.failed": "Signing failed",
            "rkp.confirm": "This invokes the local KeyMint TA for RKP signing and submits the result to Google. The generated files contain a private key. Continue?",
            "rkp.needsConfirm": "Confirmation required",
            "rkp.repair": "Repair RKP service",
            "rkp.repairRunning": "Repairing RKP service…",
            "rkp.repairDone": "RKP service repaired",
            "rkp.repairFailed": "Failed to repair RKP service",
            "config.printx": "Loop cleanup",
            "config.printxDesc": "Clean up obsolete files",
            "config.alwaysOn": "Always on",
            "config.pathmaskUnavailable": "PathMask is not installed · cannot enable",
            "config.tosyaUnavailable": "No matching Tosya kernel module for this device · cannot enable",
            "config.iohideUnavailable": "I/O Hide is not bundled in this build · cannot enable",
            "tosya.version": "Version",
            "tosya.kmi": "Selected KMI",
            "tosya.sync": "Sync state",
            "tosya.note": "Tosya kernel module and HMA sync log:",
            "tosya.empty": "No log yet",
            "module.working": "Working",
            "module.notReady": "Not ready",
            "module.off": "Disabled",
            "module.unavailable": "Unavailable",
            "config.groupHint": "Auto reload",
            "config.autoReload": "Auto-reload PathMask after unlock",
            "config.autoReloadDesc": "Reload PathMask once after each boot when the lock screen is unlocked.",
            "config.note": "Default on. Changes are saved immediately and take effect at the next unlock after boot.",
            "config.stateOn": "On · auto-reload after each unlock",
            "config.stateOff": "Off · auto-reload disabled",
            "config.stateLoading": "Reading settings…",
            "config.stateSaving": "Saving…",
            "config.stateFailed": "Could not read settings. Reopen the WebUI.",
            "config.stateUnavailable": "Open this page from KernelSU / SukiSU Manager.",
            "settings.title": "Settings",
            "settings.appearance": "Appearance",
            "settings.theme": "Theme",
            "settings.light": "Light",
            "settings.dark": "Dark",
            "settings.system": "Follow system",
            "settings.languageSection": "Language",
            "settings.followSystem": "Follow system",
            "settings.note": "Appearance and language preferences are stored locally by OneStepHidden.",
            "status.working": "Working",
            "status.pending": "Updated — not active yet",
            "status.error": "Not working properly",
            "update.latest": "{version} is up to date",
            "update.available": "{version} update available",
            "update.unknown": "{version} checking version",
            "manager.sukisu": "SukiSU",
            "manager.kernelsu": "KernelSU",
            "manager.kernelsu_next": "KernelSU Next",
            "manager.finalsu": "FinalSU",
            "manager.folkpatch": "FolkPatch",
            "manager.apatch": "APatch",
            "manager.unknown": "Unable to detect",
            "toast.on": "On · PathMask will auto-reload after the next unlock",
            "toast.off": "Off · PathMask auto-reload disabled",
            "toast.featureOn": "Enabled · takes effect after reboot",
            "toast.featureOff": "Disabled · takes effect after reboot",
            "toast.saveFailed": "Save failed: {message}",
            "toast.themeLight": "Switched to light",
            "toast.themeDark": "Switched to dark",
            "toast.themeSystem": "Following system theme",
            "toast.languageChanged": "Language changed",
            "rail.toggle": "Collapse or expand navigation"
        }
    };

    const state = {
        settings: {
            autoReload: true,
            iohide: true,
            tosya: true,
            pif: true,
            ts: true,
            theme: "system",
            language: "system"
        },
        status: {
            state: "working",
            version: "",
            build: "",
            manager: "unknown",
            managerVersion: "",
            kmi: "",
            kernel: "",
            pathmaskInstalled: true,
            tosyaAvailable: true,
            iohideAvailable: true,
            pifAvailable: true,
            tsAvailable: true,
            fakeRelock: false,
            legacyKernel: false,
            tosyaWorking: null,
            pifWorking: null,
            tsWorking: null
            , fusehideWorking: null
        },
        updateRelation: "unknown",
        language: "zh-CN",
        activePage: "home",
        backendReady: false,
        settingsReady: false,
        togglingAutoReload: false,
        togglingIohide: false,
        togglingTosya: false,
        togglingPif: false,
        togglingTs: false,
        softRebootBusy: false,
        savingTheme: false,
        savingLanguage: false
    };

    const el = {
        appShell: document.getElementById("appShell"),
        railToggle: document.getElementById("railToggle"),
        statusCard: document.getElementById("statusCard"),
        statusTitle: document.getElementById("statusTitle"),
        statusSubtitle: document.getElementById("statusSubtitle"),
        managerValue: document.getElementById("managerValue"),
        managerVersionValue: document.getElementById("managerVersionValue"),
        kmiValue: document.getElementById("kmiValue"),
        stepVersionValue: document.getElementById("stepVersionValue"),
        buildIdValue: document.getElementById("buildIdValue"),
        kernelVersionValue: document.getElementById("kernelVersionValue"),
        autoReloadSwitch: document.getElementById("autoReloadSwitch"),
        autoReloadState: document.getElementById("autoReloadState"),
        settingDot: document.getElementById("settingDot"),
        iohideSwitch: document.getElementById("iohideSwitch"),
        iohideEntry: document.getElementById("iohideEntry"),
        tosyaSwitch: document.getElementById("tosyaSwitch"),
        tosyaEntry: document.getElementById("tosyaEntry"),
        pifEntry: document.getElementById("pifEntry"),
        pifSwitch: document.getElementById("pifSwitch"),
        pifBack: document.getElementById("pifBack"),
        pifFrame: document.getElementById("pifFrame"),
        tsSwitch: document.getElementById("tsSwitch"),
        tsEntry: document.getElementById("tsEntry"),
        tsBack: document.getElementById("tsBack"),
        tsFrame: document.getElementById("tsFrame"),
        softRebootSwitch: document.getElementById("softRebootSwitch"),
        fusehideEntry: document.getElementById("fusehideEntry"),
        fusehideWorking: document.getElementById("fusehideWorking"),
        rkpEntry: document.getElementById("rkpEntry"),
        rkpBack: document.getElementById("rkpBack"),
        rkpStatus: document.getElementById("rkpStatus"),
        rkpProtocol: document.getElementById("rkpProtocol"),
        rkpIncludeFingerprint: document.getElementById("rkpIncludeFingerprint"),
        rkpFingerprint: document.getElementById("rkpFingerprint"),
        rkpProvision: document.getElementById("rkpProvision"),
        rkpRepair: document.getElementById("rkpRepair"),
        rkpLog: document.getElementById("rkpLog"),
        iohideBack: document.getElementById("iohideBack"),
        tosyaBack: document.getElementById("tosyaBack"),
        tosyaVersion: document.getElementById("tosyaVersion"),
        tosyaKmi: document.getElementById("tosyaKmi"),
        tosyaState: document.getElementById("tosyaState"),
        tosyaLog: document.getElementById("tosyaLog"),
        iohideWorking: document.getElementById("iohideWorking"),
        tosyaWorking: document.getElementById("tosyaWorking"),
        pifWorking: document.getElementById("pifWorking"),
        tsWorkingPage: document.getElementById("tsWorkingPage"),
        themeSegmented: document.getElementById("themeSegmented"),
        themeIndicator: document.querySelector("#themeSegmented .segment-indicator"),
        languagePreference: document.getElementById("languagePreference"),
        languageTrigger: document.getElementById("languageTrigger"),
        languageValue: document.getElementById("languageValue"),
        languageValueHost: document.querySelector("#languageTrigger .dropdown-pref-value"),
        languageMenu: document.getElementById("languageMenu"),
        languageOptions: document.getElementById("languageOptions"),
        languageSlider: document.getElementById("languageSlider"),
        bottomBar: document.getElementById("bottomNavigation"),
        bottomIndicator: document.getElementById("bottomNavIndicator"),
        bottomButtons: Array.from(document.querySelectorAll(".bottom-nav-item")),
        railNav: document.querySelector(".rail-nav"),
        railIndicator: document.getElementById("railIndicator"),
        railButtons: Array.from(document.querySelectorAll(".rail-nav .nav-item")),
        toast: document.getElementById("toast")
    };

    let toastTimer = 0;
    let languageMenuOpen = false;
    let languageArc = null;
    let languageDrag = null;
    let suppressLanguageClick = false;
    let suppressLanguageOptionClick = false;
    let themeRequest = 0;
    let languageRequest = 0;
    let themeWriteChain = Promise.resolve();
    let languageWriteChain = Promise.resolve();
    let bottomDrag = null;
    let suppressBottomClick = false;
    let railDrag = null;
    let suppressRailClick = false;
    let activeSubpage = null;
    let okhHistoryReady = false;
    let pageAnimationArmed = false;
    let pageScaleAnimation = null;
    let tabDrag = null;
    let suppressSegmentClick = false;

    function t(key, vars) {
        const dict = TRANSLATIONS[state.language] || TRANSLATIONS.en;
        let value = dict[key] || TRANSLATIONS.en[key] || key;
        if (vars) {
            Object.keys(vars).forEach((name) => {
                value = value.replace(`{${name}}`, String(vars[name]));
            });
        }
        return value;
    }

    function resolveLanguage(preference) {
        if (preference !== "system") return preference;
        const languages = (navigator.languages && navigator.languages.length)
            ? navigator.languages
            : [navigator.language || "en"];
        for (const raw of languages) {
            const lang = String(raw).toLowerCase();
            if (lang.startsWith("zh-hk") || lang.startsWith("zh-mo") || lang.startsWith("zh-tw") || lang.includes("hant")) {
                return "zh-HK";
            }
            if (lang.startsWith("zh")) return "zh-CN";
            if (lang.startsWith("en")) return "en";
        }
        return "en";
    }

    function getBridge() {
        if (typeof window !== "undefined" && window.ksu && typeof window.ksu.exec === "function") {
            return window.ksu;
        }
        if (typeof ksu !== "undefined" && ksu && typeof ksu.exec === "function") {
            return ksu;
        }
        return null;
    }

    function shellQuote(value) {
        return `'${String(value).replace(/'/g, "'\\''")}'`;
    }

    function execShell(command, timeoutMs = 15000) {
        const bridge = getBridge();
        if (!bridge) {
            return Promise.reject(new Error("KernelSU WebUI API 不可用"));
        }
        return new Promise((resolve, reject) => {
            const callbackName = `okh_webui_${Date.now()}_${Math.random().toString(16).slice(2)}`;
            let settled = false;
            const timer = window.setTimeout(() => {
                if (settled) return;
                settled = true;
                delete window[callbackName];
                reject(new Error("命令执行超时"));
            }, timeoutMs);

            window[callbackName] = (errno, stdout, stderr) => {
                if (settled) return;
                settled = true;
                window.clearTimeout(timer);
                delete window[callbackName];
                if (errno && Number(errno) !== 0) {
                    const error = new Error(String(stderr || stdout || `命令失败：${errno}`).trim());
                    error.errno = errno;
                    reject(error);
                    return;
                }
                resolve(String(stdout || ""));
            };

            try {
                bridge.exec(command, JSON.stringify({}), callbackName);
            } catch (firstError) {
                try {
                    bridge.exec(command, callbackName);
                } catch (secondError) {
                    if (settled) return;
                    settled = true;
                    window.clearTimeout(timer);
                    delete window[callbackName];
                    reject(secondError);
                }
            }
        });
    }

    function parseKeyValues(output) {
        const values = {};
        String(output || "").split(/\r?\n/).forEach((line) => {
            const index = line.indexOf("=");
            if (index > 0) values[line.slice(0, index).trim()] = line.slice(index + 1).trim();
        });
        return values;
    }

    // I/O Hide's embedded page runs in an iframe; give it a callback-free
    // bridge to the same KernelSU exec API used by this page.
    window.__okhExec = async (command, timeoutMs = 15000) => {
        try {
            return { errno: 0, stdout: await execShell(command, timeoutMs), stderr: "" };
        } catch (error) {
            return { errno: error.errno || 1, stdout: "", stderr: String(error.message || error) };
        }
    };

    // PIF's WebUI invokes the legacy callback-based KernelSU bridge from an
    // iframe. Android WebView callbacks resolve against the top-level window,
    // so the iframe registers a callback there but it never fires. Route its
    // exec/spawn calls through the top frame, where the KSU bridge lives.
    window.__okhPifExec = async (command, optionsJson) => {
        let options = {};
        try { options = JSON.parse(optionsJson || "{}") || {}; } catch (error) { options = {}; }
        let wrapped = String(command);
        if (options.env && typeof options.env.PATH === "string" && options.env.PATH) {
            const path = options.env.PATH.replace(/\\/g, "\\\\").replace(/"/g, "\\\"")
                .replace(/`/g, "\\`");
            wrapped = `export PATH="${path}"; ${wrapped}`;
        }
        return window.__okhExec(wrapped, 30000);
    };
    window.__okhPifToast = (message) => {
        showToast(String(message));
    };

    function showToast(message) {
        el.toast.textContent = message;
        el.toast.classList.add("is-visible");
        window.clearTimeout(toastTimer);
        toastTimer = window.setTimeout(() => {
            el.toast.classList.remove("is-visible");
        }, 2600);
    }

    async function getSetting(key) {
        const output = await execShell(`sh ${shellQuote(HELPER)} get ${shellQuote(key)}`);
        return output.trim();
    }

    async function setSetting(key, value) {
        await execShell(`sh ${shellQuote(HELPER)} set ${shellQuote(key)} ${shellQuote(value)}`);
    }

    function applyTheme() {
        document.documentElement.dataset.theme = THEMES.includes(state.settings.theme)
            ? state.settings.theme
            : "system";
        el.themeSegmented.dataset.selected = state.settings.theme;
        el.themeSegmented.querySelectorAll("[data-theme-value]").forEach((button) => {
            const selected = button.dataset.themeValue === state.settings.theme;
            button.classList.toggle("is-selected", selected);
            button.setAttribute("aria-checked", selected ? "true" : "false");
        });
        animateTabToSlot(Math.max(0, THEMES.indexOf(state.settings.theme)));
    }

    function renderAutoReload() {
        const busy = state.togglingAutoReload || !state.settingsReady;
        const unavailable = state.status.pathmaskInstalled === false;
        el.autoReloadSwitch.setAttribute("aria-checked", state.settings.autoReload && !unavailable ? "true" : "false");
        el.autoReloadSwitch.disabled = busy || !state.backendReady || unavailable;
        el.settingDot.classList.toggle("is-on", state.settings.autoReload && !unavailable);
        el.autoReloadState.textContent = state.togglingAutoReload
            ? t("config.stateSaving")
            : unavailable
                ? t("config.pathmaskUnavailable")
                : (state.settings.autoReload ? t("config.stateOn") : t("config.stateOff"));
        el.autoReloadSwitch.setAttribute("aria-label", t("config.autoReload"));
        el.autoReloadSwitch.title = unavailable ? t("config.pathmaskUnavailable") : "";
    }

    function renderFeatureSwitches() {
        const ready = state.settingsReady && state.backendReady;
        const iohideAvailable = state.status.iohideAvailable !== false;
        const tosyaAvailable = state.status.tosyaAvailable !== false;
        const fakeRelock = state.status.fakeRelock === true;
        const legacyKernel = state.status.legacyKernel === true;
        el.iohideSwitch.setAttribute("aria-checked", state.settings.iohide && iohideAvailable ? "true" : "false");
        el.iohideSwitch.disabled = state.togglingIohide || !ready || !iohideAvailable;
        el.iohideSwitch.title = iohideAvailable ? "" : t("config.iohideUnavailable");
        el.tosyaSwitch.setAttribute("aria-checked", state.settings.tosya && tosyaAvailable && !legacyKernel ? "true" : "false");
        el.tosyaSwitch.disabled = state.togglingTosya || !ready || !tosyaAvailable || legacyKernel;
        el.tosyaSwitch.title = legacyKernel ? t("config.legacyKernelLocked")
            : (tosyaAvailable ? "" : t("config.tosyaUnavailable"));
        const pifAvailable = state.status.pifAvailable !== false;
        el.pifSwitch.setAttribute("aria-checked", state.settings.pif && pifAvailable && !fakeRelock ? "true" : "false");
        el.pifSwitch.disabled = state.togglingPif || !ready || !pifAvailable || fakeRelock;
        el.pifSwitch.title = fakeRelock ? t("config.fakeRelockLocked")
            : (pifAvailable ? "" : t("config.pifUnavailable"));
        const tsAvailable = state.status.tsAvailable !== false;
        el.tsSwitch.setAttribute("aria-checked", state.settings.ts && tsAvailable && !fakeRelock ? "true" : "false");
        el.tsSwitch.disabled = state.togglingTs || !ready || !tsAvailable || fakeRelock;
        el.tsSwitch.title = fakeRelock ? t("config.fakeRelockLocked")
            : (tsAvailable ? "" : t("config.teesimulatorUnavailable"));
        el.softRebootSwitch.disabled = state.softRebootBusy || !ready || legacyKernel;
        el.softRebootSwitch.title = legacyKernel ? t("config.legacyKernelLocked") : "";
        renderModuleBadges();
    }

    function renderModuleBadges() {
        if (!el.iohideWorking || !el.tosyaWorking || !el.pifWorking || !el.tsWorkingPage || !el.fusehideWorking) return;
        if (!state.settingsReady || !state.backendReady) {
            el.iohideWorking.hidden = true;
            el.tosyaWorking.hidden = true;
            el.pifWorking.hidden = true;
            if (el.tsWorkingPage) el.tsWorkingPage.hidden = true;
            el.fusehideWorking.hidden = true;
            return;
        }
        const show = (node, mode) => {
            node.hidden = false;
            node.dataset.state = mode;
            node.textContent = t(`module.${mode}`);
        };
        show(el.iohideWorking, state.status.iohideAvailable === false
            ? "unavailable"
            : (state.settings.iohide ? "working" : "off"));
        if (state.status.tosyaAvailable === false) {
            show(el.tosyaWorking, "unavailable");
        } else if (!state.settings.tosya) {
            show(el.tosyaWorking, "off");
        } else if (state.status.tosyaWorking === true) {
            show(el.tosyaWorking, "working");
        } else if (state.status.tosyaWorking === false) {
            show(el.tosyaWorking, "notReady");
        } else {
            el.tosyaWorking.hidden = true;
        }
        if (state.status.pifAvailable === false) {
            show(el.pifWorking, "unavailable");
        } else if (!state.settings.pif) {
            show(el.pifWorking, "off");
        } else if (state.status.pifWorking === true) {
            show(el.pifWorking, "working");
        } else if (state.status.pifWorking === false) {
            show(el.pifWorking, "notReady");
        } else {
            el.pifWorking.hidden = true;
        }
        let tsMode = null;
        if (state.status.tsAvailable === false) tsMode = "unavailable";
        else if (!state.settings.ts) tsMode = "off";
        else if (state.status.tsWorking === true) tsMode = "working";
        else if (state.status.tsWorking === false) tsMode = "notReady";
        if (tsMode) {
            show(el.tsWorkingPage, tsMode);
        } else {
            el.tsWorkingPage.hidden = true;
        }
        if (state.status.fusehideWorking === true) {
            show(el.fusehideWorking, "working");
        } else if (state.status.fusehideWorking === false) {
            show(el.fusehideWorking, "notReady");
        } else {
            el.fusehideWorking.hidden = true;
        }
    }

    function renderStatus() {
        const status = state.status;
        const stateKey = ["working", "pending", "error"].includes(status.state) ? status.state : "error";
        el.statusCard.dataset.state = stateKey;
        el.statusTitle.textContent = t(`status.${stateKey}`);
        const version = status.version || "v?";
        el.statusSubtitle.textContent = t(`update.${state.updateRelation === "latest" || state.updateRelation === "available" ? state.updateRelation : "unknown"}`, { version });

        const managerKey = `manager.${status.manager || "unknown"}`;
        el.managerValue.textContent = TRANSLATIONS[state.language][managerKey] || TRANSLATIONS.en[managerKey] || t("info.unknown");
        el.managerVersionValue.textContent = status.managerVersion || t("info.unknown");
        el.kmiValue.textContent = status.kmi || status.kernel || t("info.unknown");
        el.stepVersionValue.textContent = status.version || "—";
        el.buildIdValue.textContent = status.build || "—";
        el.kernelVersionValue.textContent = status.kernel || t("info.unknown");
    }

    function languageValueLabel(preference) {
        if (preference === "system") return t("settings.followSystem");
        if (preference === "zh-CN") return "简体中文";
        if (preference === "zh-HK") return "繁體中文（香港）";
        if (preference === "en") return "English";
        return t("settings.followSystem");
    }

    function renderLanguage() {
        el.languageValue.textContent = languageValueLabel(state.settings.language);
        el.languageMenu.querySelectorAll("[data-language-value]").forEach((button) => {
            const selected = button.dataset.languageValue === state.settings.language;
            button.setAttribute("aria-selected", selected ? "true" : "false");
        });
        if (languageMenuOpen) {
            el.languageOptions.classList.remove("is-hovering");
            updateLanguageSlider(null, true);
        }
    }

    /*
     * Port of GlassNavigationBar's two-edge spring indicator
     * (GlassNavigationBar.kt + GlassMotion.kt + NavigationDragTarget.kt).
     * Leading edge: damping .7, response .4s. Trailing edge: damping .75, response .5s.
     * During a same-item drag both edges use the critically damped follow spring
     * (damping 1, response .15s).
     */
    const NAV_LEADING = { damping: 0.7, response: 0.4 };
    const NAV_TRAILING = { damping: 0.75, response: 0.5 };
    const NAV_DRAG_FOLLOW = { damping: 1, response: 0.15 };
    const bottomSpring = {
        left: 0,
        right: 0,
        velocityLeft: 0,
        velocityRight: 0,
        targetLeft: 0,
        targetRight: 0,
        leftSpec: NAV_LEADING,
        rightSpec: NAV_TRAILING,
        raf: 0,
        lastTime: 0,
        initialized: false
    };

    function setSpringTarget(target, side, newTarget, spec, immediate) {
        const capitalized = side.charAt(0).toUpperCase() + side.slice(1);
        target[`target${capitalized}`] = newTarget;
        target[`${side}Spec`] = spec;
        if (immediate) {
            target[side] = newTarget;
            target[`velocity${capitalized}`] = 0;
        }
    }

    function renderBottomSpring() {
        const width = el.bottomBar.getBoundingClientRect().width;
        if (!width) return;
        const min = 3;
        const max = width - 3;
        const left = Math.min(max, Math.max(min, bottomSpring.left));
        const right = Math.min(max, Math.max(left, bottomSpring.right));
        el.bottomIndicator.style.transform = `translateX(${left}px)`;
        el.bottomIndicator.style.width = `${Math.max(0, right - left)}px`;
    }

    function stepBottomSpring(now) {
        bottomSpring.raf = 0;
        if (!bottomSpring.initialized) return;
        if (!bottomSpring.lastTime) bottomSpring.lastTime = now;
        const dt = Math.min(0.032, Math.max(0, (now - bottomSpring.lastTime) / 1000));
        bottomSpring.lastTime = now;
        const substeps = Math.max(1, Math.ceil(dt / 0.006));
        const h = dt / substeps;
        let active = false;

        ["left", "right"].forEach((side) => {
            const spec = bottomSpring[`${side}Spec`];
            const omega = (Math.PI * 2) / spec.response;
            const stiffness = omega * omega;
            const damping = 2 * spec.damping * omega;
            const velocityKey = `velocity${side.charAt(0).toUpperCase()}${side.slice(1)}`;
            let value = bottomSpring[side];
            let velocity = bottomSpring[velocityKey];
            const targetValue = bottomSpring[`target${side.charAt(0).toUpperCase()}${side.slice(1)}`];
            for (let i = 0; i < substeps; i++) {
                const acceleration = -stiffness * (value - targetValue) - damping * velocity;
                velocity += acceleration * h;
                value += velocity * h;
            }
            const still = Math.abs(value - targetValue) < 0.02 && Math.abs(velocity) < 0.5;
            if (still) {
                value = targetValue;
                velocity = 0;
            } else {
                active = true;
            }
            bottomSpring[side] = value;
            bottomSpring[velocityKey] = velocity;
        });
        renderBottomSpring();
        if (active) {
            bottomSpring.raf = window.requestAnimationFrame(stepBottomSpring);
        } else {
            bottomSpring.lastTime = 0;
        }
    }

    function animateBottomIndicatorTo(newLeft, newRight, leftSpec, rightSpec, immediate) {
        setSpringTarget(bottomSpring, "left", newLeft, leftSpec, immediate);
        setSpringTarget(bottomSpring, "right", newRight, rightSpec, immediate);
        bottomSpring.initialized = true;
        if (immediate) {
            bottomSpring.velocityLeft = 0;
            bottomSpring.velocityRight = 0;
            renderBottomSpring();
            return;
        }
        if (!bottomSpring.raf) {
            bottomSpring.lastTime = 0;
            bottomSpring.raf = window.requestAnimationFrame(stepBottomSpring);
        }
    }

    function animateBottomToSlot(index, immediate) {
        const width = el.bottomBar.getBoundingClientRect().width;
        if (!width) return;
        const slotWidth = Math.max(0, (width - 16) / 3);
        const targetLeft = 3 + index * slotWidth;
        const targetRight = targetLeft + slotWidth + 10;
        if (!bottomSpring.initialized) immediate = true;
        const leftSpec = targetLeft <= bottomSpring.left ? NAV_LEADING : NAV_TRAILING;
        const rightSpec = targetLeft > bottomSpring.left ? NAV_LEADING : NAV_TRAILING;
        animateBottomIndicatorTo(targetLeft, targetRight, leftSpec, rightSpec, Boolean(immediate));
    }

    function navigationDragTarget(left, width, minLeft, maxRight, delta, changedItem) {
        const clampLeft = Math.min(Math.max(left, minLeft), Math.max(minLeft, maxRight - width));
        const end = clampLeft + width;
        const trail = changedItem ? 0 : Math.min(Math.abs(delta) * 4, 60);
        return {
            left: delta > 0 && end < maxRight ? clampLeft - trail : clampLeft,
            right: delta < 0 && clampLeft > minLeft ? end + trail : end,
            following: !changedItem,
            movingRight: delta > 0
        };
    }

    /*
     * GlassSegmentedTabRow uses the same two-edge springs as the navigation bar,
     * but its indicator slot is the tab itself (no 5dp overhang):
     * inner width = track width - 2 * TrackPadding (3dp), tab gap = 8dp.
     */
    const tabSpring = {
        left: 0,
        right: 0,
        velocityLeft: 0,
        velocityRight: 0,
        targetLeft: 0,
        targetRight: 0,
        leftSpec: NAV_LEADING,
        rightSpec: NAV_TRAILING,
        raf: 0,
        lastTime: 0,
        initialized: false
    };

    function renderTabSpring() {
        const rect = el.themeSegmented.getBoundingClientRect();
        if (!rect.width) return;
        const min = 0;
        const max = Math.max(0, rect.width - 6);
        const left = Math.min(max, Math.max(min, tabSpring.left));
        const right = Math.min(max, Math.max(left, tabSpring.right));
        el.themeIndicator.style.left = `${3 + left}px`;
        el.themeIndicator.style.width = `${Math.max(0, right - left)}px`;
    }

    function stepTabSpring(now) {
        tabSpring.raf = 0;
        if (!tabSpring.initialized) return;
        if (!tabSpring.lastTime) tabSpring.lastTime = now;
        const dt = Math.min(0.032, Math.max(0, (now - tabSpring.lastTime) / 1000));
        tabSpring.lastTime = now;
        const substeps = Math.max(1, Math.ceil(dt / 0.006));
        const h = dt / substeps;
        let active = false;
        ["left", "right"].forEach((side) => {
            const capitalized = side.charAt(0).toUpperCase() + side.slice(1);
            const spec = tabSpring[`${side}Spec`];
            const omega = (Math.PI * 2) / spec.response;
            const stiffness = omega * omega;
            const damping = 2 * spec.damping * omega;
            const velocityKey = `velocity${capitalized}`;
            let value = tabSpring[side];
            let velocity = tabSpring[velocityKey];
            const targetValue = tabSpring[`target${capitalized}`];
            for (let i = 0; i < substeps; i++) {
                const acceleration = -stiffness * (value - targetValue) - damping * velocity;
                velocity += acceleration * h;
                value += velocity * h;
            }
            const still = Math.abs(value - targetValue) < 0.02 && Math.abs(velocity) < 0.5;
            if (still) {
                value = targetValue;
                velocity = 0;
            } else {
                active = true;
            }
            tabSpring[side] = value;
            tabSpring[velocityKey] = velocity;
        });
        renderTabSpring();
        if (active) {
            tabSpring.raf = window.requestAnimationFrame(stepTabSpring);
        } else {
            tabSpring.lastTime = 0;
        }
    }

    function animateTabIndicatorTo(newLeft, newRight, leftSpec, rightSpec, immediate) {
        setSpringTarget(tabSpring, "left", newLeft, leftSpec, immediate);
        setSpringTarget(tabSpring, "right", newRight, rightSpec, immediate);
        tabSpring.initialized = true;
        if (immediate) {
            tabSpring.velocityLeft = 0;
            tabSpring.velocityRight = 0;
            renderTabSpring();
            return;
        }
        if (!tabSpring.raf) {
            tabSpring.lastTime = 0;
            tabSpring.raf = window.requestAnimationFrame(stepTabSpring);
        }
    }

    function animateTabToSlot(index, immediate) {
        const rect = el.themeSegmented.getBoundingClientRect();
        if (!rect.width) return;
        const innerWidth = rect.width - 6;
        const slotWidth = (innerWidth - 16) / 3;
        if (slotWidth <= 0) return;
        const targetLeft = index * (slotWidth + 8);
        const targetRight = targetLeft + slotWidth;
        if (!tabSpring.initialized) immediate = true;
        const leftSpec = targetLeft <= tabSpring.left ? NAV_LEADING : NAV_TRAILING;
        const rightSpec = targetLeft > tabSpring.left ? NAV_LEADING : NAV_TRAILING;
        animateTabIndicatorTo(targetLeft, targetRight, leftSpec, rightSpec, Boolean(immediate));
    }

    function updateTabIndicator() {
        animateTabToSlot(Math.max(0, THEMES.indexOf(state.settings.theme)));
    }

    function tabIndexAtLocal(localX, innerWidth) {
        const slotWidth = Math.max(1, (innerWidth - 16) / 3);
        return Math.min(2, Math.max(0, Math.floor(localX / (slotWidth + 8))));
    }

    /*
     * GlassNavigationRail uses the same two-edge indicator springs as the bar:
     * expanded -> edges are top/bottom; collapsed -> edges are left/right.
     * This drives both clicks and drag settling, so the expanded rail never
     * falls back to a coarse CSS transition.
     */
    const railSpring = {
        left: 0,
        right: 0,
        velocityLeft: 0,
        velocityRight: 0,
        targetLeft: 0,
        targetRight: 0,
        leftSpec: NAV_LEADING,
        rightSpec: NAV_TRAILING,
        horizontal: false,
        crossStart: 0,
        crossSize: 0,
        raf: 0,
        lastTime: 0,
        initialized: false
    };

    function renderRailSpring() {
        const style = el.railIndicator.style;
        if (railSpring.horizontal) {
            style.left = `${railSpring.left}px`;
            style.width = `${Math.max(0, railSpring.right - railSpring.left)}px`;
            style.top = `${railSpring.crossStart}px`;
            style.height = `${railSpring.crossSize}px`;
        } else {
            style.top = `${railSpring.left}px`;
            style.height = `${Math.max(0, railSpring.right - railSpring.left)}px`;
            style.left = `${railSpring.crossStart}px`;
            style.width = `${railSpring.crossSize}px`;
        }
    }

    function stopRailSpringAnimation() {
        if (railSpring.raf) window.cancelAnimationFrame(railSpring.raf);
        railSpring.raf = 0;
        railSpring.lastTime = 0;
    }

    function stepRailSpring(now) {
        railSpring.raf = 0;
        if (!railSpring.initialized) return;
        if (!railSpring.lastTime) railSpring.lastTime = now;
        const dt = Math.min(0.032, Math.max(0, (now - railSpring.lastTime) / 1000));
        railSpring.lastTime = now;
        const substeps = Math.max(1, Math.ceil(dt / 0.006));
        const h = dt / substeps;
        let active = false;
        ["left", "right"].forEach((side) => {
            const capitalized = side.charAt(0).toUpperCase() + side.slice(1);
            const spec = railSpring[`${side}Spec`];
            const omega = (Math.PI * 2) / spec.response;
            const stiffness = omega * omega;
            const damping = 2 * spec.damping * omega;
            const velocityKey = `velocity${capitalized}`;
            let value = railSpring[side];
            let velocity = railSpring[velocityKey];
            const targetValue = railSpring[`target${capitalized}`];
            for (let i = 0; i < substeps; i++) {
                const acceleration = -stiffness * (value - targetValue) - damping * velocity;
                velocity += acceleration * h;
                value += velocity * h;
            }
            const still = Math.abs(value - targetValue) < 0.02 && Math.abs(velocity) < 0.5;
            if (still) {
                value = targetValue;
                velocity = 0;
            } else {
                active = true;
            }
            railSpring[side] = value;
            railSpring[velocityKey] = velocity;
        });
        renderRailSpring();
        if (active) {
            railSpring.raf = window.requestAnimationFrame(stepRailSpring);
        } else {
            railSpring.lastTime = 0;
        }
    }

    function animateRailIndicatorTo(newLeft, newRight, leftSpec, rightSpec, horizontal, crossStart, crossSize, immediate) {
        if (railSpring.horizontal !== horizontal || !railSpring.initialized) immediate = true;
        railSpring.horizontal = horizontal;
        railSpring.crossStart = crossStart;
        railSpring.crossSize = crossSize;
        setSpringTarget(railSpring, "left", newLeft, leftSpec, immediate);
        setSpringTarget(railSpring, "right", newRight, rightSpec, immediate);
        railSpring.initialized = true;
        if (immediate) {
            railSpring.velocityLeft = 0;
            railSpring.velocityRight = 0;
            renderRailSpring();
            return;
        }
        if (!railSpring.raf) {
            railSpring.lastTime = 0;
            railSpring.raf = window.requestAnimationFrame(stepRailSpring);
        }
    }

    function positionRailIndicator(index, immediate) {
        if (railDrag && railDrag.moved) return;
        const button = el.railButtons[index];
        if (!button) return;
        const navRect = el.railNav.getBoundingClientRect();
        const buttonRect = button.getBoundingClientRect();
        if (!navRect.height || !navRect.width || !buttonRect.height || !buttonRect.width) return;
        const horizontal = el.appShell.classList.contains("is-rail-collapsed");
        const targetLeft = horizontal ? buttonRect.left - navRect.left : buttonRect.top - navRect.top;
        const targetRight = targetLeft + (horizontal ? buttonRect.width : buttonRect.height);
        const leftSpec = targetLeft <= railSpring.left ? NAV_LEADING : NAV_TRAILING;
        const rightSpec = targetLeft > railSpring.left ? NAV_LEADING : NAV_TRAILING;
        const crossStart = horizontal ? buttonRect.top - navRect.top : buttonRect.left - navRect.left;
        const crossSize = horizontal ? buttonRect.height : buttonRect.width;
        animateRailIndicatorTo(targetLeft, targetRight, leftSpec, rightSpec, horizontal, crossStart, crossSize, Boolean(immediate));
    }

    /*
     * Collapsed rail sizing from GlassNavigationRail.kt:
     * collapsedWidth = min(8 + toggleBox(44) + endPadding(3) + Σ(labelWidth + 34),
     *                     max(192, viewportWidth - 2 * 81), viewportWidth).
     * Each destination slot grows proportionally to label width + 34dp.
     */
    function updateRailCollapsedWidth() {
        const weights = el.railButtons.map((button) => {
            const label = button.querySelector(".nav-label");
            return Math.max(0, label ? label.scrollWidth : 0) + 34;
        });
        el.railButtons.forEach((button, index) => {
            button.style.setProperty("--rail-slot-grow", String(Math.max(1, weights[index])));
        });
        const needed = 8 + 44 + 3 + weights.reduce((sum, width) => sum + width, 0);
        const viewportWidth = document.documentElement.clientWidth || window.innerWidth;
        const maxAllowed = Math.min(viewportWidth, Math.max(192, viewportWidth - 162));
        const collapsedWidth = Math.max(0, Math.min(needed, maxAllowed));
        el.appShell.style.setProperty("--rail-collapsed-width", `${collapsedWidth}px`);
    }

    function updateNavIndicators(page = state.activePage) {
        const index = Math.max(0, PAGES.indexOf(page));
        if (!bottomDrag) animateBottomToSlot(index);
        positionRailIndicator(index);
    }

    function hydrateGlassSurfaces() {
        document.querySelectorAll(
            ".status-card, .info-card, .settings-card, .glass-preference-card, .glass-segmented, .glass-rail, .glass-bottom-bar"
        ).forEach((surface) => {
            surface.classList.add("glass-surface");
        });
    }

    function iframeLanguage(kind) {
        if (state.language === "zh-HK") return kind === "pif" ? "zh-TW" : "zh-CN";
        return state.language === "zh-CN" ? "zh-CN" : "en";
    }

    function iframeHref(kind) {
        return `./${kind}/index.html?lang=${encodeURIComponent(iframeLanguage(kind))}`;
    }

    function syncIframeLanguage() {
        if (el.pifFrame && el.pifFrame.getAttribute("src")) {
            const next = iframeHref("pif");
            if (el.pifFrame.getAttribute("src") !== next) el.pifFrame.setAttribute("src", next);
        }
        if (el.tsFrame && el.tsFrame.getAttribute("src")) {
            const next = iframeHref("ts");
            if (el.tsFrame.getAttribute("src") !== next) el.tsFrame.setAttribute("src", next);
        }
    }

    function applyLanguage() {
        document.documentElement.lang = state.language === "zh-HK" ? "zh-HK" : state.language;
        document.querySelectorAll("[data-i18n]").forEach((node) => {
            node.textContent = t(node.dataset.i18n);
        });
        document.getElementById("languageValue").textContent = languageValueLabel(state.settings.language);
        el.railToggle.setAttribute("aria-label", t("rail.toggle"));
        el.themeSegmented.setAttribute("aria-label", t("settings.theme"));
        renderStatus();
        renderAutoReload();
        renderFeatureSwitches();
        renderLanguage();
        updateRailCollapsedWidth();
        syncIframeLanguage();
    }

    function applyPage(page) {
        activeSubpage = null;
        state.activePage = page;
        document.querySelectorAll("[data-subpage]").forEach((panel) => {
            panel.hidden = true;
            panel.classList.remove("is-active");
        });
        document.querySelectorAll("[data-page-panel]").forEach((panel) => {
            const active = panel.dataset.pagePanel === page;
            panel.hidden = !active;
            panel.classList.toggle("is-active", active);
        });
        document.querySelectorAll("[data-nav]").forEach((button) => {
            const active = button.dataset.nav === page;
            button.classList.toggle("is-active", active);
            if (active) {
                button.setAttribute("aria-current", "page");
            } else {
                button.removeAttribute("aria-current");
            }
        });
        window.scrollTo({ top: 0, behavior: "auto" });
        window.requestAnimationFrame(() => {
            updateNavIndicators(page);
            updateTabIndicator();
        });
    }

    function setPage(page) {
        if (!PAGES.includes(page)) return;
        const changed = page !== state.activePage;
        applyPage(page);
        if (okhHistoryReady) {
            const current = history.state;
            const isTopLevel = current && current.okhNav && current.page === page && !current.subpage;
            if (!isTopLevel) {
                const next = {okhNav: true, page, subpage: null};
                // Home is always one back step beneath the single top-level page.
                // Changing between Config and Settings replaces that top-level slot.
                if (current && current.okhNav && current.page === "home" && !current.subpage) {
                    history.pushState(next, "", `#${page}`);
                } else {
                    history.replaceState(next, "", `#${page}`);
                }
            }
        }
        if (!pageAnimationArmed || !changed) return;
        if (window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
        const content = document.querySelector(".content");
        if (pageScaleAnimation) pageScaleAnimation.cancel();
        // Only the live .content layer scales; the nav bars are siblings and
        // never enter this transform, so they stay interactive and keep their
        // own backdrop blur for the whole animation.
        pageScaleAnimation = content.animate(
            [{ transform: "scale(1.05)" }, { transform: "scale(1)" }],
            { duration: 340, easing: "cubic-bezier(0.22, 0.85, 0.25, 1)", id: "okh-page-zoom" }
        );
        const animation = pageScaleAnimation;
        animation.onfinish = () => {
            if (pageScaleAnimation === animation) pageScaleAnimation = null;
        };
    }

    function openSubpage(name, fromHistory = false) {
        if (!["iohide", "tosya", "pif", "rkp", "ts"].includes(name)) return;
        activeSubpage = name;
        document.querySelectorAll("[data-page-panel]").forEach((panel) => {
            panel.hidden = true;
            panel.classList.remove("is-active");
        });
        document.querySelectorAll("[data-subpage]").forEach((panel) => {
            const active = panel.dataset.subpage === name;
            panel.hidden = !active;
            panel.classList.toggle("is-active", active);
            if (active && !fromHistory) {
                panel.classList.remove("okh-slide-in");
                void panel.offsetWidth;
                panel.classList.add("okh-slide-in");
                window.setTimeout(() => panel.classList.remove("okh-slide-in"), 260);
            } else if (!active) {
                panel.classList.remove("okh-slide-in");
            }
        });
        window.scrollTo({ top: 0, behavior: "auto" });
        if (name === "tosya") void loadTosyaInfo();
        if (name === "iohide" && typeof window.__okhReloadIohide === "function") {
            void window.__okhReloadIohide();
            if (typeof window.__okhReloadIohideVersion === "function") void window.__okhReloadIohideVersion();
        }
        if (name === "rkp") void loadRkpStatus();
        if (name === "pif" && el.pifFrame && !el.pifFrame.getAttribute("src")) {
            el.pifFrame.setAttribute("src", iframeHref("pif"));
        }
        if (name === "ts" && el.tsFrame && !el.tsFrame.getAttribute("src")) {
            el.tsFrame.setAttribute("src", iframeHref("ts"));
        }
        if (okhHistoryReady && !fromHistory) {
            history.pushState({okhNav: true, page: state.activePage, subpage: name}, "", `#${state.activePage}`);
        }
    }

    let subpageLeaving = false;

    function leaveSubpageAnimated(callback) {
        if (subpageLeaving) return;
        const panel = activeSubpage
            ? document.querySelector(`[data-subpage="${activeSubpage}"]`)
            : null;
        if (!panel) {
            callback();
            return;
        }
        subpageLeaving = true;
        let finished = false;
        const finish = () => {
            if (finished) return;
            finished = true;
            subpageLeaving = false;
            panel.classList.remove("subpage-leaving");
            callback();
        };
        panel.classList.add("subpage-leaving");
        panel.addEventListener("animationend", finish, {once: true});
        window.setTimeout(finish, 240);
    }

    function closeSubpage() {
        if (!activeSubpage) return;
        if (okhHistoryReady && history.state && history.state.subpage) {
            history.back();
            return;
        }
        leaveSubpageAnimated(() => setPage(state.activePage));
    }

    async function loadTosyaInfo() {
        try {
            const output = await execShell(`sh ${shellQuote(HELPER)} tosya-info`);
            const values = parseKeyValues(output);
            el.tosyaVersion.textContent = values.version || "—";
            el.tosyaKmi.textContent = values.kmi || "—";
            el.tosyaState.textContent = values.state || "—";
            state.status.tosyaWorking = values.kernel_ok === "1";
            renderModuleBadges();
        } catch (error) {
            el.tosyaVersion.textContent = "—";
            el.tosyaKmi.textContent = "—";
            el.tosyaState.textContent = t("config.stateFailed");
            state.status.tosyaWorking = null;
            renderModuleBadges();
        }
        try {
            const log = await execShell("tail -n 16 '/data/adb/modules/onekeyhidden/internal/tosya/state/sync.log' 2>/dev/null || true");
            el.tosyaLog.textContent = log.trim() || t("tosya.empty");
        } catch (error) {
            el.tosyaLog.textContent = t("tosya.empty");
        }
    }

    async function runFusehideAction() {
        try {
            const output = await execShell(`sh ${shellQuote(HELPER)} fusehide-action`, 120000);
            showToast(output.trim() || "FuseHide");
        } catch (error) {
            showToast(t("toast.saveFailed", { message: error.message || String(error) }));
        }
    }

    async function triggerSoftReboot() {
        if (state.softRebootBusy || state.status.legacyKernel === true) return;
        state.softRebootBusy = true;
        el.softRebootSwitch.disabled = true;
        el.softRebootSwitch.setAttribute("aria-checked", "true");
        showToast(t("softReboot.busy"));
        try {
            await execShell(`sh ${shellQuote(HELPER)} soft-reboot`, 120000);
        } catch (error) {
            showToast(t("softReboot.failed"));
        } finally {
            state.softRebootBusy = false;
            el.softRebootSwitch.disabled = !state.settingsReady || !state.backendReady ||
                state.status.legacyKernel === true;
            el.softRebootSwitch.setAttribute("aria-checked", "false");
        }
    }

    function parseRkpJson(output) {
        const text = String(output || "").trim();
        const start = text.lastIndexOf("\n{");
        const payload = JSON.parse(start >= 0 ? text.slice(start + 1) : text);
        if (!payload || payload.ok !== true) {
            const message = payload && payload.error && (payload.error.message || payload.error.code);
            throw new Error(message || "RKP backend error");
        }
        return payload;
    }

    async function loadRkpStatus() {
        el.rkpStatus.textContent = t("rkp.loading");
        el.rkpProvision.disabled = true;
        try {
            const output = await execShell(`sh ${shellQuote(HELPER)} rkp status`);
            const data = parseRkpJson(output).data || {};
            const blockers = Array.isArray(data.blockers) ? data.blockers : [];
            el.rkpStatus.textContent = data.prerequisites_met && !blockers.length
                ? t("rkp.ready")
                : t("rkp.blocked");
            el.rkpProvision.disabled = !data.prerequisites_met || blockers.length > 0;
            if (data.fingerprint && !el.rkpFingerprint.placeholder) el.rkpFingerprint.placeholder = data.fingerprint;
            for (const [name, key] of [["v1", "v1_available"], ["v2", "v2_available"], ["v1-native", "v1_native_available"]]) {
                const option = el.rkpProtocol.querySelector(`option[value="${name}"]`);
                if (option) option.disabled = data[key] === false;
            }
            el.rkpLog.textContent = JSON.stringify({
                prerequisites_met: data.prerequisites_met,
                blockers,
                v1_available: data.v1_available,
                v2_available: data.v2_available,
                v1_native_available: data.v1_native_available,
                fingerprint: data.fingerprint
            }, null, 2);
        } catch (error) {
            el.rkpStatus.textContent = t("rkp.error");
            el.rkpLog.textContent = `RKP: ${error.message || String(error)}`;
        }
    }

    async function provisionRkp() {
        if (el.rkpProvision.disabled) return;
        if (!window.confirm(t("rkp.confirm"))) return;
        const protocol = el.rkpProtocol.value;
        const fingerprint = el.rkpFingerprint.value.trim();
        el.rkpProvision.disabled = true;
        el.rkpStatus.textContent = t("rkp.busy");
        try {
            const output = await execShell(
                `sh ${shellQuote(HELPER)} rkp provision ${shellQuote(protocol)} ${shellQuote(fingerprint)}`,
                300000
            );
            const data = parseRkpJson(output).data || {};
            el.rkpStatus.textContent = t("rkp.done");
            el.rkpLog.textContent = JSON.stringify(data, null, 2).slice(0, 24000);
            showToast(t("rkp.done"));
        } catch (error) {
            el.rkpStatus.textContent = t("rkp.failed");
            el.rkpLog.textContent = `RKP: ${error.message || String(error)}`;
            showToast(t("rkp.failed"));
        }
    }

    async function repairRkp() {
        if (el.rkpRepair.disabled) return;
        el.rkpRepair.disabled = true;
        el.rkpStatus.textContent = t("rkp.repairRunning");
        try {
            const output = await execShell(`sh ${shellQuote(HELPER)} rkp repair`, 180000);
            const data = parseRkpJson(output).data || {};
            el.rkpStatus.textContent = t("rkp.repairDone");
            el.rkpLog.textContent = (data.output || JSON.stringify(data, null, 2)).slice(0, 24000);
            showToast(t("rkp.repairDone"));
        } catch (error) {
            el.rkpStatus.textContent = t("rkp.repairFailed");
            el.rkpLog.textContent = `RKP: ${error.message || String(error)}`;
            showToast(t("rkp.repairFailed"));
        } finally {
            el.rkpRepair.disabled = false;
        }
    }

    async function loadStatus() {
        try {
            const output = await execShell(`sh ${shellQuote(HELPER)} status`);
            const values = parseKeyValues(output);
            state.status.state = values.state || "error";
            state.status.version = values.version || "";
            state.status.build = values.build || "";
            state.status.manager = values.manager || "unknown";
            state.status.managerVersion = values.manager_version || "";
            state.status.kmi = values.kmi || "";
            state.status.kernel = values.kernel || "";
            state.status.pathmaskInstalled = values.pathmask_installed !== "0";
            state.status.tosyaAvailable = values.tosya_available === "1";
            state.status.iohideAvailable = values.iohide_available === "1";
            state.status.pifAvailable = values.pif_available === "1";
            state.status.pifWorking = values.pif_working === "1";
            state.status.tsAvailable = values.ts_available === "1";
            state.status.tsWorking = values.ts_working === "1";
            state.status.fusehideWorking = values.fusehide_working === "1";
            state.status.fakeRelock = values.fake_relock === "1";
            state.status.legacyKernel = values.legacy_kernel === "1";
            state.updateRelation = "unknown";
            renderStatus();
            renderAutoReload();
            renderFeatureSwitches();
        } catch (error) {
            state.status.state = "error";
            state.status.manager = "unknown";
            state.status.managerVersion = "";
            state.status.kmi = "";
            state.status.kernel = "";
            state.updateRelation = "unknown";
            renderStatus();
            return;
        }
        try {
            const output = await execShell(`sh ${shellQuote(HELPER)} update`, 45000);
            const values = parseKeyValues(output);
            state.updateRelation = ["latest", "available", "unknown"].includes(values.relation)
                ? values.relation
                : "unknown";
        } catch (error) {
            state.updateRelation = "unknown";
        }
        renderStatus();
    }

    async function loadSettings() {
        if (!getBridge()) {
            state.backendReady = false;
            return;
        }
        state.backendReady = true;
        try {
            const autoReload = await getSetting(SETTING_KEYS.autoReload);
            const iohide = await getSetting(SETTING_KEYS.iohide);
            const tosya = await getSetting(SETTING_KEYS.tosya);
            const pif = await getSetting(SETTING_KEYS.pif);
            const ts = await getSetting(SETTING_KEYS.ts);
            const theme = await getSetting(SETTING_KEYS.theme);
            const language = await getSetting(SETTING_KEYS.language);
            state.settings.autoReload = autoReload !== "0";
            state.settings.iohide = iohide !== "0";
            state.settings.tosya = tosya !== "0";
            state.settings.pif = pif !== "0";
            state.settings.ts = ts !== "0";
            state.settings.theme = THEMES.includes(theme) ? theme : "system";
            state.settings.language = LANGUAGES.includes(language) ? language : "system";
            state.language = resolveLanguage(state.settings.language);
            state.settingsReady = true;
            applyTheme();
            applyLanguage();
        } catch (error) {
            state.settingsReady = false;
            state.backendReady = false;
            el.autoReloadState.textContent = t("config.stateFailed");
            el.autoReloadSwitch.disabled = true;
        }
    }

    async function toggleAutoReload() {
        if (!state.settingsReady || !state.backendReady || state.togglingAutoReload) return;
        if (state.status.pathmaskInstalled === false) return;
        const previous = state.settings.autoReload;
        const next = !previous;
        state.togglingAutoReload = true;
        renderAutoReload();
        try {
            await setSetting(SETTING_KEYS.autoReload, next ? "1" : "0");
            const verified = await getSetting(SETTING_KEYS.autoReload);
            if ((verified === "1") !== next) throw new Error("写入后校验失败");
            state.settings.autoReload = next;
            state.togglingAutoReload = false;
            renderAutoReload();
            showToast(t(next ? "toast.on" : "toast.off"));
        } catch (error) {
            state.settings.autoReload = previous;
            state.togglingAutoReload = false;
            renderAutoReload();
            showToast(t("toast.saveFailed", { message: error.message }));
        }
    }

    async function toggleFeature(feature) {
        if (!["iohide", "tosya", "pif", "ts"].includes(feature)) return;
        if (!state.settingsReady || !state.backendReady) return;
        if (feature === "iohide" && state.status.iohideAvailable === false) return;
        if (feature === "tosya" && (state.status.tosyaAvailable === false || state.status.legacyKernel === true)) return;
        if (feature === "pif" && state.status.pifAvailable === false) return;
        if (feature === "ts" && state.status.tsAvailable === false) return;
        const busyKey = feature === "iohide" ? "togglingIohide"
            : feature === "tosya" ? "togglingTosya"
            : feature === "pif" ? "togglingPif" : "togglingTs";
        if (state[busyKey]) return;
        const previous = state.settings[feature];
        const next = !previous;
        state[busyKey] = true;
        state.settings[feature] = next;
        renderFeatureSwitches();
        try {
            await setSetting(SETTING_KEYS[feature], next ? "1" : "0");
            const verified = await getSetting(SETTING_KEYS[feature]);
            if ((verified === "1") !== next) throw new Error("写入后校验失败");
            state[busyKey] = false;
            renderFeatureSwitches();
            if (feature === "iohide" && typeof window.__okhReloadIohide === "function") {
                void window.__okhReloadIohide();
            }
            if (feature === "tosya") void loadTosyaInfo();
            if (feature === "pif") void loadStatus();
            if (feature === "ts") void loadStatus();
            showToast(t(next ? "toast.featureOn" : "toast.featureOff"));
        } catch (error) {
            state.settings[feature] = previous;
            state[busyKey] = false;
            renderFeatureSwitches();
            showToast(t("toast.saveFailed", { message: error.message }));
        }
    }

    async function setTheme(theme) {
        if (!THEMES.includes(theme) || theme === state.settings.theme) return;
        const previous = state.settings.theme;
        const request = ++themeRequest;
        state.settings.theme = theme;
        applyTheme();
        if (!state.backendReady) {
            showToast(t("toast.saveFailed", { message: "WebUI bridge unavailable" }));
            return;
        }
        state.savingTheme = true;
        themeWriteChain = themeWriteChain.then(async () => {
            // A newer press during this animation supersedes this write.
            if (request !== themeRequest) return;
            await setSetting(SETTING_KEYS.theme, theme);
            const verified = await getSetting(SETTING_KEYS.theme);
            if (request !== themeRequest) return;
            if (verified !== theme) throw new Error("写入后校验失败");
            showToast(t(`toast.theme${theme.charAt(0).toUpperCase()}${theme.slice(1)}`));
        }).catch((error) => {
            if (request !== themeRequest) return;
            state.settings.theme = previous;
            applyTheme();
            showToast(t("toast.saveFailed", { message: error.message }));
        }).finally(() => {
            if (request === themeRequest) state.savingTheme = false;
        });
    }

    async function setLanguage(preference) {
        if (!LANGUAGES.includes(preference) || preference === state.settings.language) return;
        const previous = state.settings.language;
        const request = ++languageRequest;
        state.settings.language = preference;
        state.language = resolveLanguage(preference);
        applyLanguage();
        if (!state.backendReady) {
            showToast(t("toast.saveFailed", { message: "WebUI bridge unavailable" }));
            return;
        }
        state.savingLanguage = true;
        languageWriteChain = languageWriteChain.then(async () => {
            if (request !== languageRequest) return;
            await setSetting(SETTING_KEYS.language, preference);
            const verified = await getSetting(SETTING_KEYS.language);
            if (request !== languageRequest) return;
            if (verified !== preference) throw new Error("写入后校验失败");
            showToast(t("toast.languageChanged"));
        }).catch((error) => {
            if (request !== languageRequest) return;
            state.settings.language = previous;
            state.language = resolveLanguage(previous);
            applyLanguage();
            showToast(t("toast.saveFailed", { message: error.message }));
        }).finally(() => {
            if (request === languageRequest) state.savingLanguage = false;
        });
    }

    /*
     * Port of GlassDropdownPopup's arc transition from GlassDropdownPopup.kt +
     * GlassMotion.kt. The panel does not simply fade in place:
     *  - it starts at the measured value text rectangle, textWidth + 2 by textHeight + 1,
     *  - size (.8/.35s in) and centre (.8/.22s in) travel on separate springs,
     *  - corners morph from 4dp to 24dp, fade is 50ms in / 200ms out,
     *  - the whole value/subtitle region fades only from 10% coverage (fully at 85%)
     *    and blurs back to zero only at the original text position.
     */
    function makeArcSpring(value, velocity, target, damping, response) {
        return { value, velocity, target, damping, response };
    }

    function stepArcSpring(spring, dt) {
        const omega = (Math.PI * 2) / spring.response;
        const stiffness = omega * omega;
        const damping = 2 * spring.damping * omega;
        const substeps = Math.max(1, Math.ceil(dt / 0.006));
        const h = dt / substeps;
        for (let i = 0; i < substeps; i++) {
            const acceleration = -stiffness * (spring.value - spring.target) - damping * spring.velocity;
            spring.velocity += acceleration * h;
            spring.value += spring.velocity * h;
        }
        if (Math.abs(spring.value - spring.target) < 0.001 && Math.abs(spring.velocity) < 0.015) {
            spring.value = spring.target;
            spring.velocity = 0;
            return false;
        }
        return true;
    }

    function resetLanguageMenuStyles() {
        const props = [
            "position", "left", "top", "right", "width", "height", "minWidth",
            "transform", "transformOrigin", "opacity", "filter", "borderRadius", "willChange"
        ];
        props.forEach((prop) => { el.languageMenu.style[prop] = ""; });
    }

    function updateLanguageSlider(targetOption, animate) {
        if (!el.languageSlider || !el.languageOptions) return;
        const option = targetOption
            || el.languageMenu.querySelector('.dropdown-option[aria-selected="true"]')
            || el.languageMenu.querySelector(".dropdown-option");
        if (!option) return;
        // Layout offsets are unaffected by the menu's arc transform, unlike
        // getBoundingClientRect(), so the slider stays correctly sized while
        // the list is still scale/morph-animating.
        const top = option.offsetTop;
        const left = option.offsetLeft;
        if (!animate) el.languageSlider.style.transition = "none";
        el.languageSlider.style.left = `${left}px`;
        el.languageSlider.style.width = `${option.offsetWidth}px`;
        el.languageSlider.style.right = "auto";
        el.languageSlider.style.transform = `translateY(${top}px)`;
        el.languageSlider.style.height = `${option.offsetHeight}px`;
        if (!animate) {
            void el.languageSlider.offsetHeight;
            el.languageSlider.style.transition = "";
        }
    }

    function measureLanguageGeometry() {
        const menu = el.languageMenu;
        // Fixed descendants are positioned relative to the nearest backdrop-filter
        // ancestor, so measure in place and then portal the popup to <body>.
        if (menu.parentElement !== el.languagePreference) {
            el.languagePreference.appendChild(menu);
        }
        resetLanguageMenuStyles();
        menu.hidden = false;
        const targetRect = menu.getBoundingClientRect();
        // Start from the actual current-value text rectangle, expanded by the
        // Miuix anchor border: textWidth + 2 by textHeight + 1.
        el.languageTrigger.style.opacity = "";
        el.languageTrigger.style.filter = "";
        el.languageTrigger.style.transform = "";
        el.languageValueHost.style.opacity = "";
        el.languageValueHost.style.filter = "";
        el.languageValueHost.style.transform = "";
        const textRect = el.languageValue.getBoundingClientRect();
        const valueHost = el.languageValue.closest(".dropdown-pref-value") || el.languageValue;
        const valueRect = valueHost.getBoundingClientRect();
        const endWidth = Math.max(1, targetRect.width);
        const endHeight = Math.max(1, targetRect.height);
        const startWidth = Math.max(1, textRect.width + 2);
        const startHeight = Math.max(1, textRect.height + 1);
        const startRatio = startHeight / startWidth;
        const endRatio = endHeight / endWidth;
        const viewportWidth = document.documentElement.clientWidth || window.innerWidth;
        const viewportHeight = document.documentElement.clientHeight || window.innerHeight;
        const safeMargin = 12;
        // GlassDropdownPopup.placeGlassDropdownPopup(): anchor to the value on
        // both axes, aligned to the nearest window edge, then clamp to safe area.
        const wantedLeft = valueRect.left + valueRect.width / 2 <= viewportWidth / 2
            ? valueRect.left
            : valueRect.right - endWidth;
        const minLeft = safeMargin;
        const maxLeft = Math.max(minLeft, viewportWidth - endWidth - safeMargin);
        const endLeft = Math.min(maxLeft, Math.max(minLeft, wantedLeft));
        const minTop = Math.max(0, Math.min(safeMargin, valueRect.top));
        const below = viewportHeight - safeMargin - valueRect.top;
        const above = valueRect.bottom - minTop;
        const alignTop = endHeight <= below || below >= above;
        const wantedTop = alignTop ? valueRect.top : valueRect.bottom - endHeight;
        const maxTop = Math.max(minTop, viewportHeight - endHeight - safeMargin);
        const endTop = Math.min(maxTop, Math.max(minTop, wantedTop));
        const endCenterX = endLeft + endWidth / 2;
        const endCenterY = endTop + endHeight / 2;
        const startCenterX = textRect.left + textRect.width / 2;
        const startCenterY = textRect.top + textRect.height / 2;

        // Pin the panel to its measured window rect; all motion is applied as a
        // transform around its centre, exactly by the arcFrame() geometry.
        menu.style.position = "fixed";
        menu.style.left = `${endLeft}px`;
        menu.style.top = `${endTop}px`;
        menu.style.right = "auto";
        menu.style.width = `${endWidth}px`;
        menu.style.height = `${endHeight}px`;
        menu.style.minWidth = "0";
        menu.style.transformOrigin = "center center";
        menu.style.willChange = "transform, opacity, filter";
        document.body.appendChild(menu);
        el.languageOptions.scrollTop = 0;
        updateLanguageSlider(null, false);
        return {
            endWidth, endHeight, endRatio, endCenterX, endCenterY,
            endLeft, endTop, alignTop,
            startWidth, startHeight, startRatio, startCenterX, startCenterY
        };
    }

    function renderLanguageArc(arc) {
        const rawSize = arc.size.value;
        const size = rawSize;
        const position = arc.position.value;
        const width = arc.startWidth + (arc.endWidth - arc.startWidth) * size;
        const ratio = arc.startRatio + (arc.endRatio - arc.startRatio) * size;
        const height = ratio * width;
        const centerX = arc.startCenterX + (arc.endCenterX - arc.startCenterX) * position;
        const centerY = arc.startCenterY + (arc.endCenterY - arc.startCenterY) * position;
        const dx = centerX - arc.endCenterX;
        const dy = centerY - arc.endCenterY;
        const sx = width / arc.endWidth;
        const sy = height / arc.endHeight;
        const menu = el.languageMenu;
        menu.style.transform = `translate(${dx}px, ${dy}px) scale(${sx}, ${sy})`;
        const radius = 4 + (24 - 4) * Math.min(1, Math.max(0, size));
        menu.style.borderRadius = `${radius}px`;
        const fade = arc.opening
            ? Math.min(1, arc.elapsed / 0.05)
            : Math.max(0, 1 - arc.elapsed / 0.2);
        menu.style.opacity = String(rawSize <= 0.1 ? 0 : fade);
        menu.style.filter = arc.opening
            ? "none"
            : `blur(${Math.max(0, 1 - Math.min(1, Math.max(0, rawSize))) * 30}px)`;
        // Only the right-hand current-value subtitle area (text + arrow) fades
        // in place; the 语言 / language title never moves, fades or blurs.
        // Fade is driven by list coverage: no fade before 10%, fully faded at
        // 85%. Blur returns to 0 only when the rect is back at its origin.
        const cover = Math.min(1, Math.max(0, rawSize));
        const fadeLinear = Math.min(1, Math.max(0, (cover - 0.10) / 0.75));
        const fadeProgress = fadeLinear * fadeLinear * (3 - 2 * fadeLinear);
        const blurLinear = Math.min(1, Math.max(0, cover / 0.85));
        const blurProgress = blurLinear * blurLinear;
        el.languageValueHost.style.opacity = String(1 - fadeProgress);
        el.languageValueHost.style.filter = `blur(${blurProgress * 7}px)`;
        el.languageTrigger.style.transform = "";
        el.languageValueHost.style.transform = "";
    }

    function finishLanguageArc(arc) {
        if (languageArc !== arc) return;
        if (arc.opening) {
            el.languageMenu.style.transform = "none";
            el.languageMenu.style.borderRadius = "24px";
            el.languageMenu.style.opacity = "1";
            el.languageMenu.style.filter = "none";
            el.languageValueHost.style.opacity = "0";
            el.languageValueHost.style.filter = "blur(7px)";
            el.languageValueHost.style.transform = "";
        } else {
            el.languageMenu.hidden = true;
            resetLanguageMenuStyles();
            el.languagePreference.appendChild(el.languageMenu);
            el.languageValueHost.style.opacity = "";
            el.languageValueHost.style.filter = "";
            el.languageValueHost.style.transform = "";
        }
        languageArc = null;
    }

    function stepLanguageArc(now) {
        const arc = languageArc;
        if (!arc) return;
        arc.raf = 0;
        if (!arc.lastTime) arc.lastTime = now;
        const dt = Math.min(0.032, Math.max(0, (now - arc.lastTime) / 1000));
        arc.lastTime = now;
        arc.elapsed += dt;
        const sizeActive = stepArcSpring(arc.size, dt);
        const positionActive = stepArcSpring(arc.position, dt);
        renderLanguageArc(arc);
        if (sizeActive || positionActive) {
            arc.raf = window.requestAnimationFrame(stepLanguageArc);
        } else {
            finishLanguageArc(arc);
        }
    }

    function setLanguageMenu(open) {
        if (open === languageMenuOpen) return true;
        const wasOpen = languageMenuOpen;
        const previousArc = languageArc;
        if (previousArc) {
            const progress = previousArc.opening
                ? Math.min(previousArc.size.value, previousArc.position.value)
                : 1 - Math.max(previousArc.size.value, previousArc.position.value);
            // An arc can only be redirected after the previous run passed 70%;
            // earlier taps are ignored so the surface never flickers near its anchor.
            if (progress < 0.70) return false;
        }
        if (previousArc && previousArc.raf) window.cancelAnimationFrame(previousArc.raf);
        const startSize = previousArc ? previousArc.size.value : (wasOpen ? 1 : 0);
        const startPosition = previousArc ? previousArc.position.value : (wasOpen ? 1 : 0);
        const startSizeVelocity = previousArc ? previousArc.size.velocity : 0;
        const startPositionVelocity = previousArc ? previousArc.position.velocity : 0;

        languageMenuOpen = open;
        el.languageTrigger.setAttribute("aria-expanded", open ? "true" : "false");
        const geometry = measureLanguageGeometry();
        const sizeSpring = makeArcSpring(
            startSize, startSizeVelocity, open ? 1 : 0, 0.8, open ? 0.40 : 0.26
        );
        // Miuix arcPosition: the centre travels faster than the bounds while
        // opening (response .22 vs .35), which produces the little downward
        // jump and overshoot rebound; the exit reverses the two responses.
        const positionSpring = makeArcSpring(
            startPosition, startPositionVelocity, open ? 1 : 0, 0.8, open ? 0.26 : 0.40
        );
        const arc = Object.assign(geometry, {
            size: sizeSpring,
            position: positionSpring,
            opening: open,
            elapsed: 0,
            lastTime: 0,
            raf: 0
        });
        languageArc = arc;
        renderLanguageArc(arc);
        if (!open && startSize === 0) {
            finishLanguageArc(arc);
            return true;
        }
        arc.raf = window.requestAnimationFrame(stepLanguageArc);
        return true;
    }

    document.querySelectorAll("[data-nav]").forEach((button) => {
        button.addEventListener("click", () => {
            if (button.classList.contains("bottom-nav-item") && suppressBottomClick) {
                suppressBottomClick = false;
                return;
            }
            if (button.closest(".rail-nav") && suppressRailClick) {
                suppressRailClick = false;
                return;
            }
            setPage(button.dataset.nav);
        });
    });

    el.railToggle.addEventListener("click", () => {
        updateRailCollapsedWidth();
        el.appShell.classList.toggle("is-rail-collapsed");
        window.setTimeout(() => updateNavIndicators(), 340);
        window.requestAnimationFrame(() => updateNavIndicators());
    });

    el.autoReloadSwitch.addEventListener("click", toggleAutoReload);
    el.iohideSwitch.addEventListener("click", () => void toggleFeature("iohide"));
    el.tosyaSwitch.addEventListener("click", () => void toggleFeature("tosya"));
    el.iohideEntry.addEventListener("click", () => openSubpage("iohide"));
    el.tosyaEntry.addEventListener("click", () => openSubpage("tosya"));
    el.pifEntry.addEventListener("click", () => openSubpage("pif"));
    el.rkpEntry.addEventListener("click", () => openSubpage("rkp"));
    el.fusehideEntry.addEventListener("click", () => void runFusehideAction());
    el.pifBack.addEventListener("click", closeSubpage);
    el.tsBack.addEventListener("click", closeSubpage);
    el.rkpBack.addEventListener("click", closeSubpage);
    el.pifSwitch.addEventListener("click", () => void toggleFeature("pif"));
    el.tsEntry.addEventListener("click", () => openSubpage("ts"));
    el.tsSwitch.addEventListener("click", () => void toggleFeature("ts"));
    el.softRebootSwitch.addEventListener("click", () => void triggerSoftReboot());
    el.rkpProvision.addEventListener("click", () => void provisionRkp());
    el.rkpRepair.addEventListener("click", () => void repairRkp());
    el.iohideBack.addEventListener("click", closeSubpage);
    el.tosyaBack.addEventListener("click", closeSubpage);

    el.themeSegmented.querySelectorAll("[data-theme-value]").forEach((button) => {
        button.addEventListener("click", () => {
            if (suppressSegmentClick) {
                suppressSegmentClick = false;
                return;
            }
            void setTheme(button.dataset.themeValue);
        });
    });

    function languageOptionAtPoint(x, y) {
        const hit = document.elementFromPoint(x, y);
        if (!hit || typeof hit.closest !== "function") return null;
        const option = hit.closest(".dropdown-option");
        return option && el.languageMenu.contains(option) ? option : null;
    }

    function updateLanguageDrag(event) {
        if (!languageDrag || event.pointerId !== languageDrag.pointerId) return;
        if (Math.hypot(event.clientX - languageDrag.startX, event.clientY - languageDrag.startY) > 8) {
            languageDrag.moved = true;
        }
        // A tap on the trigger only opens the list. Only after crossing the
        // touch-slop threshold does the pointer start testing list items;
        // direct presses inside the list hit-test immediately.
        const option = (languageDrag.source === "menu" || languageDrag.moved)
            ? languageOptionAtPoint(event.clientX, event.clientY)
            : null;
        if (option === languageDrag.hovered) return;
        if (languageDrag.hovered) languageDrag.hovered.classList.remove("is-drag-hover");
        languageDrag.hovered = option;
        if (option) option.classList.add("is-drag-hover");
        el.languageOptions.classList.toggle("is-hovering", Boolean(option));
        updateLanguageSlider(option, true);
    }

    function chooseLanguage(preference) {
        if (setLanguageMenu(false) !== false) void setLanguage(preference);
    }

    function startLanguageDrag(event, source, closeOnTap) {
        languageDrag = {
            pointerId: event.pointerId,
            source,
            closeOnTap: Boolean(closeOnTap),
            startX: event.clientX,
            startY: event.clientY,
            hovered: null,
            moved: false
        };
    }

    function finishLanguageDrag(event, cancelled) {
        if (!languageDrag || event.pointerId !== languageDrag.pointerId) return;
        const drag = languageDrag;
        const hovered = drag.hovered;
        languageDrag = null;
        if (hovered) hovered.classList.remove("is-drag-hover");
        el.languageOptions.classList.remove("is-hovering");
        updateLanguageSlider(null, true);
        if (!cancelled && drag.source === "menu") {
            suppressLanguageOptionClick = true;
            window.setTimeout(() => { suppressLanguageOptionClick = false; }, 20);
        }
        if (!cancelled && hovered) {
            chooseLanguage(hovered.dataset.languageValue);
        } else if (!cancelled && drag.source === "trigger" && drag.closeOnTap) {
            setLanguageMenu(false);
        }
        if (drag.source === "trigger") {
            window.setTimeout(() => { suppressLanguageClick = false; }, 20);
        }
    }

    el.languageTrigger.addEventListener("click", (event) => {
        event.stopPropagation();
        if (suppressLanguageClick) {
            suppressLanguageClick = false;
            return;
        }
        setLanguageMenu(!languageMenuOpen);
    });
    el.languageTrigger.addEventListener("pointerdown", (event) => {
        if (event.button !== undefined && event.button !== 0) return;
        if (event.isPrimary === false) return;
        const wasOpen = languageMenuOpen;
        if (!wasOpen) setLanguageMenu(true);
        suppressLanguageClick = true;
        startLanguageDrag(event, "trigger", wasOpen);
        try { el.languageTrigger.setPointerCapture(event.pointerId); } catch (error) { /* optional */ }
    });
    el.languageTrigger.addEventListener("pointermove", updateLanguageDrag);
    el.languageTrigger.addEventListener("pointerup", (event) => finishLanguageDrag(event, false));
    el.languageTrigger.addEventListener("pointercancel", (event) => finishLanguageDrag(event, true));

    el.languageMenu.addEventListener("pointerdown", (event) => {
        if (event.button !== undefined && event.button !== 0) return;
        if (event.isPrimary === false) return;
        if (!languageMenuOpen) return;
        startLanguageDrag(event, "menu", false);
        try { el.languageMenu.setPointerCapture(event.pointerId); } catch (error) { /* optional */ }
        updateLanguageDrag(event);
    });
    el.languageMenu.addEventListener("pointermove", updateLanguageDrag);
    el.languageMenu.addEventListener("pointerup", (event) => finishLanguageDrag(event, false));
    el.languageMenu.addEventListener("pointercancel", (event) => finishLanguageDrag(event, true));

    el.languageMenu.querySelectorAll("[data-language-value]").forEach((button) => {
        button.addEventListener("click", () => {
            if (suppressLanguageOptionClick) {
                suppressLanguageOptionClick = false;
                return;
            }
            chooseLanguage(button.dataset.languageValue);
        });
    });
    document.addEventListener("click", (event) => {
        if (!el.languagePreference.contains(event.target) && !el.languageMenu.contains(event.target)) {
            setLanguageMenu(false);
        }
    });
    document.addEventListener("keydown", (event) => {
        if (event.key === "Escape") setLanguageMenu(false);
    });

    el.railNav.addEventListener("pointerdown", () => el.railNav.classList.add("is-pressed"));
    ["pointerup", "pointercancel", "pointerleave"].forEach((name) => {
        el.railNav.addEventListener(name, () => el.railNav.classList.remove("is-pressed"));
    });

    function finishTabDrag(cancelled) {
        if (!tabDrag) return;
        const drag = tabDrag;
        tabDrag = null;
        el.themeSegmented.classList.remove("is-pressed");
        if (cancelled) {
            animateTabToSlot(Math.max(0, THEMES.indexOf(state.settings.theme)));
            return;
        }
        const innerWidth = Math.max(0, el.themeSegmented.getBoundingClientRect().width - 6);
        const releaseIndex = tabIndexAtLocal(drag.selectionX, innerWidth);
        if (drag.moved) {
            suppressSegmentClick = true;
            window.setTimeout(() => { suppressSegmentClick = false; }, 20);
        }
        void setTheme(THEMES[releaseIndex]);
    }

    el.themeSegmented.addEventListener("pointerdown", (event) => {
        if (event.button !== undefined && event.button !== 0) return;
        if (event.isPrimary === false) return;
        const rect = el.themeSegmented.getBoundingClientRect();
        if (!rect.width) return;
        const innerWidth = rect.width - 6;
        const slotWidth = (innerWidth - 16) / 3;
        if (slotWidth <= 0) return;
        const localX = event.clientX - rect.left - 3;
        const index = tabIndexAtLocal(localX, innerWidth);
        const pressedLeft = index * (slotWidth + 8);
        tabDrag = {
            pointerId: event.pointerId,
            downX: localX,
            lastX: event.clientX,
            selectionX: localX,
            current: index,
            index,
            pressedLeft,
            slotWidth,
            grabOffset: Number.NaN,
            moved: false
        };
        try { el.themeSegmented.setPointerCapture(event.pointerId); } catch (error) { /* optional */ }
        el.themeSegmented.classList.add("is-pressed");
        const leftSpec = pressedLeft <= tabSpring.left ? NAV_LEADING : NAV_TRAILING;
        const rightSpec = pressedLeft > tabSpring.left ? NAV_LEADING : NAV_TRAILING;
        animateTabIndicatorTo(pressedLeft, pressedLeft + slotWidth, leftSpec, rightSpec);
    });
    el.themeSegmented.addEventListener("pointermove", (event) => {
        if (!tabDrag || event.pointerId !== tabDrag.pointerId) return;
        const rect = el.themeSegmented.getBoundingClientRect();
        if (!rect.width) return;
        const innerWidth = rect.width - 6;
        const localX = event.clientX - rect.left - 3;
        const delta = event.clientX - tabDrag.lastX;
        tabDrag.lastX = event.clientX;
        tabDrag.selectionX += delta;
        if (!tabDrag.moved && Math.abs(tabDrag.selectionX - tabDrag.downX) < 4) {
            const next = tabIndexAtLocal(tabDrag.selectionX, innerWidth);
            tabDrag.current = next;
            tabDrag.index = next;
            return;
        }
        tabDrag.moved = true;
        if (Number.isNaN(tabDrag.grabOffset)) {
            tabDrag.grabOffset = tabDrag.downX - tabDrag.pressedLeft;
        }
        const activeSlot = Math.max(0, (innerWidth - 16) / 3);
        if (activeSlot <= 0) return;
        const maxLeft = Math.max(0, innerWidth - activeSlot);
        const chipLeft = Math.min(maxLeft, Math.max(0, localX - tabDrag.grabOffset));
        const next = tabIndexAtLocal(tabDrag.selectionX, innerWidth);
        const target = navigationDragTarget(
            chipLeft, activeSlot, 0, innerWidth, delta, next !== tabDrag.current
        );
        if (target.following) {
            animateTabIndicatorTo(target.left, target.right, NAV_DRAG_FOLLOW, NAV_DRAG_FOLLOW);
        } else {
            const leftSpec = target.movingRight ? NAV_TRAILING : NAV_LEADING;
            const rightSpec = target.movingRight ? NAV_LEADING : NAV_TRAILING;
            animateTabIndicatorTo(target.left, target.right, leftSpec, rightSpec);
        }
        tabDrag.current = next;
        tabDrag.index = next;
    });
    el.themeSegmented.addEventListener("pointerup", (event) => {
        if (!tabDrag || event.pointerId !== tabDrag.pointerId) return;
        finishTabDrag(false);
    });
    el.themeSegmented.addEventListener("pointercancel", (event) => {
        if (!tabDrag || event.pointerId !== tabDrag.pointerId) return;
        finishTabDrag(true);
    });

    function bottomIndexAtLocal(localX, width) {
        const slotWidth = Math.max(1, (width - 16) / 3);
        return Math.min(2, Math.max(0, Math.floor((localX - 8) / slotWidth)));
    }

    function finishBottomDrag(cancelled) {
        if (!bottomDrag) return;
        const drag = bottomDrag;
        bottomDrag = null;
        const rect = el.bottomBar.getBoundingClientRect();
        el.bottomBar.classList.remove("is-pressed", "is-dragging");
        if (cancelled) {
            animateBottomToSlot(Math.max(0, PAGES.indexOf(state.activePage)));
            return;
        }
        const releaseIndex = bottomIndexAtLocal(drag.selectionX, rect.width);
        if (drag.moved) {
            suppressBottomClick = true;
            window.setTimeout(() => { suppressBottomClick = false; }, 20);
        }
        setPage(PAGES[releaseIndex]);
    }

    el.bottomBar.addEventListener("pointerdown", (event) => {
        if (event.button !== undefined && event.button !== 0) return;
        if (event.isPrimary === false) return;
        const rect = el.bottomBar.getBoundingClientRect();
        if (!rect.width) return;
        const localX = event.clientX - rect.left;
        const index = bottomIndexAtLocal(localX, rect.width);
        const slotWidth = (rect.width - 16) / 3;
        const pressedLeft = 3 + index * slotWidth;
        bottomDrag = {
            pointerId: event.pointerId,
            downX: localX,
            lastX: event.clientX,
            selectionX: localX,
            current: index,
            index,
            pressedLeft,
            slotWidth,
            grabOffset: Number.NaN,
            moved: false
        };
        try { el.bottomBar.setPointerCapture(event.pointerId); } catch (error) { /* optional */ }
        el.bottomBar.classList.add("is-pressed", "is-dragging");
        // Pressing squeezes the indicator onto the touched destination before dragging begins.
        animateBottomToSlot(index);
    });
    el.bottomBar.addEventListener("pointermove", (event) => {
        if (!bottomDrag || event.pointerId !== bottomDrag.pointerId) return;
        const rect = el.bottomBar.getBoundingClientRect();
        if (!rect.width) return;
        const localX = event.clientX - rect.left;
        const delta = event.clientX - bottomDrag.lastX;
        bottomDrag.lastX = event.clientX;
        bottomDrag.selectionX += delta;
        if (!bottomDrag.moved && Math.abs(bottomDrag.selectionX - bottomDrag.downX) < 4) return;
        bottomDrag.moved = true;
        if (Number.isNaN(bottomDrag.grabOffset)) {
            bottomDrag.grabOffset = bottomDrag.downX - bottomDrag.pressedLeft;
        }
        const width = rect.width;
        const slotWidth = Math.max(0, (width - 16) / 3);
        const chipWidth = slotWidth + 10;
        const maxLeft = Math.max(0, width - chipWidth);
        const chipLeft = Math.min(maxLeft, Math.max(0, localX - bottomDrag.grabOffset));
        const next = bottomIndexAtLocal(bottomDrag.selectionX, width);
        const target = navigationDragTarget(chipLeft, chipWidth, 0, width, delta, next !== bottomDrag.current);
        if (target.following) {
            animateBottomIndicatorTo(target.left, target.right, NAV_DRAG_FOLLOW, NAV_DRAG_FOLLOW);
        } else {
            const leftSpec = target.movingRight ? NAV_TRAILING : NAV_LEADING;
            const rightSpec = target.movingRight ? NAV_LEADING : NAV_TRAILING;
            animateBottomIndicatorTo(target.left, target.right, leftSpec, rightSpec);
        }
        bottomDrag.current = next;
        bottomDrag.index = next;
    });
    el.bottomBar.addEventListener("pointerup", (event) => {
        if (!bottomDrag || event.pointerId !== bottomDrag.pointerId) return;
        finishBottomDrag(false);
    });
    el.bottomBar.addEventListener("pointercancel", (event) => {
        if (!bottomDrag || event.pointerId !== bottomDrag.pointerId) return;
        finishBottomDrag(true);
    });

    function railIndexAtPoint(clientX, clientY, horizontal) {
        let index = 0;
        for (let i = 0; i < el.railButtons.length; i++) {
            const rect = el.railButtons[i].getBoundingClientRect();
            if (horizontal ? clientX >= rect.left : clientY >= rect.top) index = i;
        }
        return index;
    }

    /*
     * Rail overscroll resistance, in the requested 25% -> 5% -> 1% stages.
     * First 24px outside the destination range moves at 25%, the next 24px at
     * 5%, and any further pull is heavily damped at 1% and capped, so the
     * indicator can never be pulled unboundedly down the empty rail area.
     */
    function dampRailOverscroll(distance) {
        let remaining = Math.max(0, distance);
        let result = 0;
        const first = Math.min(remaining, 24);
        result += first * 0.25;
        remaining -= first;
        const second = Math.min(remaining, 24);
        result += second * 0.05;
        remaining -= second;
        result += Math.min(remaining, 400) * 0.01;
        return Math.min(result, 24);
    }

    function finishRailDrag(cancelled) {
        if (!railDrag) return;
        const drag = railDrag;
        railDrag = null;
        el.railNav.classList.remove("is-pressed", "is-dragging");
        const finalIndex = cancelled ? Math.max(0, PAGES.indexOf(state.activePage)) : drag.index;
        positionRailIndicator(finalIndex);
        if (!cancelled) {
            if (drag.moved) {
                suppressRailClick = true;
            window.setTimeout(() => { suppressRailClick = false; }, 20);
            }
            setPage(PAGES[drag.index]);
        }
    }

    el.railNav.addEventListener("pointerdown", (event) => {
        if (event.button !== undefined && event.button !== 0) return;
        if (event.isPrimary === false) return;
        const horizontal = el.appShell.classList.contains("is-rail-collapsed");
        const index = railIndexAtPoint(event.clientX, event.clientY, horizontal);
        const navRect = el.railNav.getBoundingClientRect();
        const pressedButton = el.railButtons[index].getBoundingClientRect();
        railDrag = {
            pointerId: event.pointerId,
            horizontal,
            startY: event.clientY,
            startX: event.clientX,
            startIndex: index,
            index,
            current: index,
            lastX: event.clientX,
            lastY: event.clientY,
            moved: false,
            pressedTop: pressedButton.top - navRect.top,
            pressedLeft: pressedButton.left - navRect.left,
            slotHeight: pressedButton.height,
            slotWidth: pressedButton.width,
            grabOffset: Number.NaN
        };
        try { el.railNav.setPointerCapture(event.pointerId); } catch (error) { /* optional */ }
        el.railNav.classList.add("is-pressed");
        el.railNav.classList.remove("is-dragging");
        positionRailIndicator(index);
    });
    el.railNav.addEventListener("pointermove", (event) => {
        if (!railDrag || event.pointerId !== railDrag.pointerId) return;
        const navRect = el.railNav.getBoundingClientRect();
        if (!navRect.height || !navRect.width) return;
        const horizontal = railDrag.horizontal;
        const coordinate = horizontal ? event.clientX - navRect.left : event.clientY - navRect.top;
        const startCoordinate = horizontal ? railDrag.startX - navRect.left : railDrag.startY - navRect.top;
        const pressedCoordinate = horizontal ? railDrag.pressedLeft : railDrag.pressedTop;
        if (!railDrag.moved && Math.abs(coordinate - startCoordinate) < 4) return;
        railDrag.moved = true;
        el.railNav.classList.add("is-dragging");
        if (Number.isNaN(railDrag.grabOffset)) {
            railDrag.grabOffset = startCoordinate - pressedCoordinate;
        }
        const delta = horizontal ? event.clientX - railDrag.lastX : event.clientY - railDrag.lastY;
        railDrag.lastX = event.clientX;
        railDrag.lastY = event.clientY;
        const slotLength = horizontal ? railDrag.slotWidth : railDrag.slotHeight;
        let rangeStart;
        let rangeEnd;
        if (horizontal) {
            rangeStart = 0;
            rangeEnd = navRect.width;
        } else {
            const firstButton = el.railButtons[0].getBoundingClientRect();
            const lastButton = el.railButtons[el.railButtons.length - 1].getBoundingClientRect();
            rangeStart = firstButton.top - navRect.top;
            rangeEnd = lastButton.bottom - navRect.top;
        }
        const maxOffset = Math.max(rangeStart, rangeEnd - slotLength);
        const rawOffset = coordinate - railDrag.grabOffset;
        let offset = rawOffset;
        if (rawOffset < rangeStart) {
            offset = rangeStart - dampRailOverscroll(rangeStart - rawOffset);
        } else if (rawOffset > maxOffset) {
            offset = maxOffset + dampRailOverscroll(rawOffset - maxOffset);
        }
        const center = offset + slotLength / 2;
        let nextIndex = 0;
        el.railButtons.forEach((button, position) => {
            const rect = button.getBoundingClientRect();
            const relativeCenter = horizontal
                ? rect.left - navRect.left + rect.width / 2
                : rect.top - navRect.top + rect.height / 2;
            if (center >= relativeCenter) nextIndex = position;
        });
        const insideRange = rawOffset >= rangeStart && rawOffset <= maxOffset;
        const target = insideRange
            ? navigationDragTarget(offset, slotLength, rangeStart, rangeEnd, delta, nextIndex !== railDrag.current)
            : { left: offset, right: offset + slotLength, following: true, movingRight: delta > 0 };
        const crossStart = horizontal ? railDrag.pressedTop : railDrag.pressedLeft;
        const crossSize = horizontal ? railDrag.slotHeight : railDrag.slotWidth;
        if (target.following) {
            animateRailIndicatorTo(target.left, target.right, NAV_DRAG_FOLLOW, NAV_DRAG_FOLLOW, horizontal, crossStart, crossSize);
        } else {
            const leftSpec = target.movingRight ? NAV_TRAILING : NAV_LEADING;
            const rightSpec = target.movingRight ? NAV_LEADING : NAV_TRAILING;
            animateRailIndicatorTo(target.left, target.right, leftSpec, rightSpec, horizontal, crossStart, crossSize);
        }
        railDrag.current = nextIndex;
        railDrag.index = nextIndex;
    });
    el.railNav.addEventListener("pointerup", (event) => {
        if (!railDrag || event.pointerId !== railDrag.pointerId) return;
        finishRailDrag(false);
    });
    el.railNav.addEventListener("pointercancel", (event) => {
        if (!railDrag || event.pointerId !== railDrag.pointerId) return;
        finishRailDrag(true);
    });

    window.addEventListener("resize", () => window.requestAnimationFrame(() => {
        updateRailCollapsedWidth();
        updateNavIndicators();
        updateTabIndicator();
    }));
    if (typeof ResizeObserver === "function") {
        const resizeObserver = new ResizeObserver(() => {
            updateNavIndicators();
            updateTabIndicator();
        });
        resizeObserver.observe(el.bottomBar);
        resizeObserver.observe(el.railNav);
        resizeObserver.observe(el.themeSegmented);
    }

    window.addEventListener("popstate", (event) => {
        if (!okhHistoryReady) return;
        const nav = event.state;
        if (nav && nav.okhNav && PAGES.includes(nav.page)) {
        if (nav.subpage && ["iohide", "tosya", "pif", "rkp", "ts"].includes(nav.subpage)) {
                if (state.activePage !== nav.page) applyPage(nav.page);
                openSubpage(nav.subpage, true);
            } else if (activeSubpage) {
                leaveSubpageAnimated(() => applyPage(nav.page));
            } else {
                applyPage(nav.page);
            }
        } else if (state.activePage !== "home" || activeSubpage) {
            if (activeSubpage) leaveSubpageAnimated(() => applyPage("home"));
            else applyPage("home");
        }
    });

    hydrateGlassSurfaces();
    const initialPageRaw = (window.location.hash || "").replace(/^#/, "");
    const initialPage = PAGES.includes(initialPageRaw) ? initialPageRaw : "home";
    setPage(initialPage);
    okhHistoryReady = true;
    history.replaceState({okhNav: true, page: "home", subpage: null}, "", "#home");
    if (initialPage !== "home") {
        history.pushState({okhNav: true, page: initialPage, subpage: null}, "", `#${initialPage}`);
    }
    pageAnimationArmed = true;
    applyTheme();
    applyLanguage();
    renderStatus();
    window.requestAnimationFrame(() => updateNavIndicators());
    if (!getBridge()) {
        el.autoReloadState.textContent = t("config.stateUnavailable");
        el.statusTitle.textContent = t("status.error");
        el.statusSubtitle.textContent = t("update.unknown", { version: "v?" });
        return;
    }
    void loadSettings().then(() => {
        if (state.settingsReady) {
            renderAutoReload();
            renderFeatureSwitches();
        }
    });
    void loadStatus();
})();
