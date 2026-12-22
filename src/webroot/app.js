(() => {
    "use strict";

    const MODULE_DIR = "/data/adb/modules/onekeyhidden";
    const HELPER = `${MODULE_DIR}/bin/webui.sh`;
    const SETTING_KEY = "pathmask_auto_reload";

    const switchEl = document.getElementById("autoReloadSwitch");
    const stateEl = document.getElementById("autoReloadState");
    const dotEl = document.getElementById("settingDot");
    const bridgeStatusEl = document.getElementById("bridgeStatus");
    const versionEl = document.getElementById("moduleVersion");
    const toastEl = document.getElementById("toast");

    let enabled = true;
    let ready = false;
    let busy = false;
    let toastTimer = 0;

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

    function execShell(command) {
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
            }, 15000);

            window[callbackName] = (errno, stdout, stderr) => {
                if (settled) return;
                settled = true;
                window.clearTimeout(timer);
                delete window[callbackName];
                if (errno && Number(errno) !== 0) {
                    const message = String(stderr || stdout || `命令失败：${errno}`).trim();
                    const error = new Error(message);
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

    function showToast(message) {
        toastEl.textContent = message;
        toastEl.classList.add("is-visible");
        window.clearTimeout(toastTimer);
        toastTimer = window.setTimeout(() => {
            toastEl.classList.remove("is-visible");
        }, 2600);
    }

    function setBridgeStatus(label, kind) {
        bridgeStatusEl.textContent = label;
        bridgeStatusEl.classList.remove("is-ready", "is-error");
        if (kind) bridgeStatusEl.classList.add(kind);
    }

    function renderState(label) {
        switchEl.setAttribute("aria-checked", enabled ? "true" : "false");
        switchEl.disabled = busy || !ready;
        dotEl.classList.toggle("is-on", enabled);
        stateEl.textContent = label || (enabled
            ? "已开启 · 每次解锁后自动热重载"
            : "已关闭 · 解锁后不再自动热重载");
    }

    async function readSetting() {
        const output = await execShell(`sh ${shellQuote(HELPER)} get ${shellQuote(SETTING_KEY)}`);
        const value = output.trim();
        if (value === "1") return true;
        if (value === "0") return false;
        throw new Error("设置返回值无效");
    }

    async function writeSetting(next) {
        await execShell(`sh ${shellQuote(HELPER)} set ${shellQuote(SETTING_KEY)} ${next ? "1" : "0"}`);
        const verified = await readSetting();
        if (verified !== next) {
            throw new Error("写入后校验失败");
        }
    }

    async function loadVersion() {
        try {
            const version = (await execShell(`sed -n 's/^version=//p' ${shellQuote(`${MODULE_DIR}/module.prop`)} | head -n 1`)).trim();
            if (version) versionEl.textContent = version;
        } catch (error) {
            // Version display is optional; the settings flow must still work.
        }
    }

    async function initialize() {
        if (!getBridge()) {
            ready = false;
            enabled = true;
            renderState("请在 KernelSU / SukiSU 管理器中打开本页面");
            setBridgeStatus("未连接", "is-error");
            return;
        }

        setBridgeStatus("已连接", "is-ready");
        try {
            enabled = await readSetting();
            ready = true;
            renderState();
            void loadVersion();
        } catch (error) {
            ready = false;
            setBridgeStatus("读取失败", "is-error");
            renderState("读取设置失败，请重新打开 WebUI");
            showToast(`读取失败：${error.message}`);
        }
    }

    switchEl.addEventListener("click", async () => {
        if (!ready || busy) return;
        const next = !enabled;
        busy = true;
        renderState("正在保存…");
        try {
            await writeSetting(next);
            enabled = next;
            busy = false;
            renderState();
            showToast(enabled
                ? "已开启 · 下次解锁后自动热重载 PathMask"
                : "已关闭 · 不再自动热重载 PathMask");
        } catch (error) {
            busy = false;
            renderState();
            showToast(`保存失败：${error.message}`);
        }
    });

    initialize();
})();
