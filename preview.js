/* Full Quire config.lua generator and live Direct2D preview engine */

const DEFAULTS = {
    gapsOut: 14,
    gapsIn: 8,
    defaultColWidth: 1.0,
    smartGaps: true,
    smartBorders: false,
    rounding: 10,
    borderSize: 2,
    fontFamily: "Segoe UI Variable",
    colActive: "#8ab5fa",
    alphaActive: 1.0,
    colInactive: "#303345",
    alphaInactive: 0.6,
    colBg: "#0d0d14",
    alphaBg: 0.92,
    colText: "#e6e6f2",
    colDim: "#8c8ca6",
    inactiveOpacity: 0.9,
    useSecondaryOpacity: false,
    secondaryOpacity: 0.8,
    moveEasing: "spring",
    moveDuration: 0.28,
    stiffness: 170,
    damping: 24,
    mass: 1.0,
    idleMode: "pulse",
    closeAnim: "scale",
    fpsCap: 0,
    padTop: 0,
    padBottom: 0,
    padLeft: 0,
    padRight: 0,
    focusFollowsMouse: false,
    trackpadSpeed: 1.2,
    monitorWorkspaces: "true",
    enableHooks: false,
    enableIsle: true,
    enableMinimap: true,
    enableWsStrip: true,
    scratchpadCmd: "alacritty.exe",
    focusBeam: true,
    rubberBand: true,
    enableTutorial: true,
    jumpKeys: "ASDFJKLGHQWERTYUIOP",
    debug: false,
    wsRules: [],
    rules: ["steam.exe", "taskmgr.exe", "CalculatorApp"],
    autostart: [],
    customAppsEnabled: false,
    apps: [
        { name: "Terminal", path: "wt.exe", badge: "APP" },
        { name: "File Explorer", path: "explorer.exe", badge: "APP" },
        { name: "Task Manager", path: "taskmgr.exe", badge: "SYS" },
    ],
    wsSwitchMod: "Alt",
    wsMoveMod: "Alt+Shift",
    binds: [
        {
            label: "Focus Left",
            key: "Alt+H",
            lua: 'Quire.focus_direction("left")',
        },
        {
            label: "Focus Right",
            key: "Alt+L",
            lua: 'Quire.focus_direction("right")',
        },
        { label: "Focus Up", key: "Alt+K", lua: 'Quire.focus_direction("up")' },
        {
            label: "Focus Down",
            key: "Alt+J",
            lua: 'Quire.focus_direction("down")',
        },
        {
            label: "Move Col Left",
            key: "Alt+Shift+H",
            lua: 'Quire.move_column("left")',
        },
        {
            label: "Move Col Right",
            key: "Alt+Shift+L",
            lua: 'Quire.move_column("right")',
        },
        {
            label: "Move Up in Stack",
            key: "Alt+Shift+K",
            lua: 'Quire.move_window_vertical("up")',
        },
        {
            label: "Move Down in Stack",
            key: "Alt+Shift+J",
            lua: 'Quire.move_window_vertical("down")',
        },
        {
            label: "Consume Window Left",
            key: "Alt+Comma",
            lua: 'Quire.consume_window("left")',
        },
        {
            label: "Expel Window Right",
            key: "Alt+Period",
            lua: 'Quire.expel_window("right")',
        },
        {
            label: "Shrink Column",
            key: "Alt+-",
            lua: "Quire.resize_column(-0.08)",
        },
        {
            label: "Grow Column",
            key: "Alt+=",
            lua: "Quire.resize_column(0.08)",
        },
        {
            label: "Cycle Column Preset",
            key: "Alt+D",
            lua: "Quire.cycle_column_preset()",
        },
        {
            label: "Prev Workspace",
            key: "Alt+Q",
            lua: "Quire.cycle_workspace(-1)",
        },
        {
            label: "Next Workspace",
            key: "Alt+E",
            lua: "Quire.cycle_workspace(1)",
        },
        {
            label: "Move to Left Monitor",
            key: "Alt+Ctrl+H",
            lua: 'Quire.move_window_to_monitor("left")',
        },
        {
            label: "Move to Right Monitor",
            key: "Alt+Ctrl+L",
            lua: 'Quire.move_window_to_monitor("right")',
        },
        {
            label: "Toggle Overview",
            key: "Alt+O",
            lua: "Quire.toggle_overview()",
        },
        {
            label: "Toggle Sticky",
            key: "Alt+P",
            lua: "Quire.toggle_sticky()",
        },
        {
            label: "Toggle Jump Mode",
            key: "Alt+G",
            lua: "Quire.toggle_jump()",
        },
        {
            label: "Toggle Scratchpad",
            key: "Alt+Grave",
            lua: "Quire.toggle_scratchpad()",
        },
        {
            label: "Mark as Scratchpad",
            key: "Alt+Shift+Grave",
            lua: "Quire.mark_scratchpad()",
        },
        {
            label: "Toggle Fullscreen",
            key: "Alt+F",
            lua: "Quire.toggle_fullscreen()",
        },
        {
            label: "Toggle Floating",
            key: "Alt+V",
            lua: "Quire.toggle_floating()",
        },
        {
            label: "Toggle Launcher",
            key: "Alt+Space",
            lua: "Quire.toggle_launcher()",
        },
        {
            label: "Commit Launcher",
            key: "Alt+Return",
            lua: "launcher.commit()",
        },
        {
            label: "Save Session",
            key: "Alt+Shift+S",
            lua: "Quire.save_session()",
        },
        {
            label: "Restore Session",
            key: "Alt+Shift+R",
            lua: "Quire.restore_session()",
        },
        {
            label: "Reload Config",
            key: "Alt+Shift+C",
            lua: "Quire.reload_config()",
        },
        {
            label: "Close Focused",
            key: "Alt+Shift+Q",
            lua: "if Quire.focused_window then Quire.safe_close_window(Quire.focused_window) end",
        },
    ],
    spawns: [],
    focusedWin: 1,
    previewWinCount: 3,
    previewWs: 1,
};

let Store = structuredClone(DEFAULTS);

const PRESETS = {
    default: {},
    minimal: {
        gapsOut: 0,
        gapsIn: 4,
        rounding: 0,
        borderSize: 1,
        smartGaps: true,
        smartBorders: true,
        colActive: "#ffffff",
        colInactive: "#222730",
        inactiveOpacity: 1.0,
        idleMode: "none",
    },
    cyber: {
        gapsOut: 16,
        gapsIn: 10,
        rounding: 12,
        borderSize: 2,
        colActive: "#00f5d4",
        colInactive: "#3b1c5e",
        colBg: "#080512",
        inactiveOpacity: 0.84,
        idleMode: "neon",
        closeAnim: "crt",
        stiffness: 230,
        damping: 20,
    },
    nordic: {
        gapsOut: 14,
        gapsIn: 8,
        rounding: 8,
        borderSize: 2,
        colActive: "#88c0d0",
        colInactive: "#3b4252",
        colBg: "#2e3440",
        colText: "#eceff4",
        colDim: "#9aa4b8",
        inactiveOpacity: 0.92,
        idleMode: "breathe",
        closeAnim: "pop",
    },
    crimson: {
        gapsOut: 12,
        gapsIn: 6,
        rounding: 6,
        borderSize: 2,
        colActive: "#ef4444",
        colInactive: "#2b1b1e",
        colBg: "#0c0708",
        inactiveOpacity: 0.88,
        idleMode: "heartbeat",
        closeAnim: "fold",
    },
};

const AnimState = {
    moveActive: false,
    movePos: 0,
    moveVel: 0,
    moveStart: 0,
    closeActive: false,
    closeStart: 0,
    rafId: null,
};

function hexToRgbaTable(hex, alpha) {
    let c = hex.replace("#", "");
    if (c.length === 3)
        c = c
            .split("")
            .map((x) => x + x)
            .join("");
    const r = (parseInt(c.slice(0, 2), 16) / 255).toFixed(2);
    const g = (parseInt(c.slice(2, 4), 16) / 255).toFixed(2);
    const b = (parseInt(c.slice(4, 6), 16) / 255).toFixed(2);
    const a = parseFloat(alpha).toFixed(2);
    return `{${r}, ${g}, ${b}, ${a}}`;
}

function hexToRgbComponents(hex) {
    let c = hex.replace("#", "");
    if (c.length === 3)
        c = c
            .split("")
            .map((x) => x + x)
            .join("");
    return {
        r: parseInt(c.slice(0, 2), 16),
        g: parseInt(c.slice(2, 4), 16),
        b: parseInt(c.slice(4, 6), 16),
    };
}

function hexToCssRgba(hex, alpha) {
    const { r, g, b } = hexToRgbComponents(hex);
    return `rgba(${r}, ${g}, ${b}, ${alpha})`;
}

function escapeLuaString(str) {
    return String(str).replace(/\\/g, "\\\\").replace(/"/g, '\\"');
}

function evalEasing(name, t) {
    if (t <= 0) return 0;
    if (t >= 1) return 1;
    switch (name) {
        case "linear":
            return t;
        case "ease_in":
            return t * t * t;
        case "ease_out":
            return 1 - Math.pow(1 - t, 3);
        case "ease_in_out":
            return t < 0.5 ? 4 * t * t * t : 0.5 * Math.pow(2 * t - 2, 3) + 1;
        case "expo_out":
            return 1 - Math.pow(2, -10 * t);
        case "circ_out":
            return Math.sqrt(Math.max(0, 1 - Math.pow(t - 1, 2)));
        case "sine":
            return Math.sin(t * Math.PI * 0.5);
        case "back": {
            const c1 = 1.70158;
            const c3 = c1 + 1;
            const inv = t - 1;
            return 1 + c3 * inv * inv * inv + c1 * inv * inv;
        }
        case "bounce": {
            const n1 = 7.5625;
            const d1 = 2.75;
            if (t < 1 / d1) return n1 * t * t;
            if (t < 2 / d1) return n1 * (t -= 1.5 / d1) * t + 0.75;
            if (t < 2.5 / d1) return n1 * (t -= 2.25 / d1) * t + 0.9375;
            return n1 * (t -= 2.625 / d1) * t + 0.984375;
        }
        case "elastic":
            return 1 - Math.pow(2, -4 * t) * Math.cos(t * Math.PI * 1.5);
        default:
            return t;
    }
}

function renderLua() {
    const secOpLine = Store.useSecondaryOpacity
        ? `\nQuire.config.secondary_opacity = ${Store.secondaryOpacity.toFixed(2)}`
        : "";
    const durationLine =
        Store.moveEasing !== "spring"
            ? `\nQuire.config.move_duration = ${Store.moveDuration.toFixed(2)}`
            : "";
    const monitorWsVal =
        Store.monitorWorkspaces === "falsebfw"
            ? '"falsebfw"'
            : Store.monitorWorkspaces;

    const rulesBlock =
        Store.rules.length > 0
            ? `Quire.window_rules.float = {\n${Store.rules.map((r) => `    "${escapeLuaString(r)}"`).join(",\n")}\n}`
            : "Quire.window_rules.float = {}";

    const wsRulesBlock =
        Store.wsRules.length > 0
            ? `\n\nQuire.window_rules.workspaces = {\n${Store.wsRules.map((r) => `    { pattern = "${escapeLuaString(r.pattern)}", workspace = ${r.workspace} }`).join(",\n")}\n}`
            : "";

    const autoBlock =
        Store.autostart.length > 0
            ? `\n\nQuire.autostart = {\n${Store.autostart.map((a) => `    "${escapeLuaString(a)}"`).join(",\n")}\n}`
            : "";

    const appsBlock = Store.customAppsEnabled
        ? `\n\nQuire.apps = {\n${Store.apps.map((a) => `    { name = "${escapeLuaString(a.name)}", path = "${escapeLuaString(a.path)}", badge = "${escapeLuaString(a.badge)}" }`).join(",\n")}\n}`
        : "";

    const bindsLines = Store.binds
        .filter((b) => b.key.trim() !== "")
        .map(
            (b) =>
                `Quire.bind("${escapeLuaString(b.key)}", function() ${b.lua} end)`,
        );

    const spawnLines = Store.spawns
        .filter((s) => s.key.trim() !== "" && s.cmd.trim() !== "")
        .map(
            (s) =>
                `Quire.bind("${escapeLuaString(s.key)}", function() wm.spawn("${escapeLuaString(s.cmd)}") end)`,
        );

    const wsLoop =
        Store.wsSwitchMod.trim() || Store.wsMoveMod.trim()
            ? `\n\nfor i = 1, 9 do\n${Store.wsSwitchMod.trim() ? `    Quire.bind("${escapeLuaString(Store.wsSwitchMod.trim())}+" .. i, function() Quire.switch_workspace(i) end)\n` : ""}${Store.wsMoveMod.trim() ? `    Quire.bind("${escapeLuaString(Store.wsMoveMod.trim())}+" .. i, function() Quire.move_to_workspace(i) end)\n` : ""}end`
            : "";

    const hooksBlock = Store.enableHooks
        ? `\n\nQuire.hooks.on_window_open = function(hwnd, title, class)\n    log("Opened: " .. tostring(title))\nend\n\nQuire.hooks.on_window_close = function(hwnd)\n    log("Closed window")\nend\n\nQuire.hooks.on_window_focus = function(hwnd, title, class)\nend`
        : "";

    const lua = `-- Quire Configuration (%USERPROFILE%\\.quire\\config.lua)

Quire.theme.font_family = "${escapeLuaString(Store.fontFamily)}"
Quire.theme.bg_color = ${hexToRgbaTable(Store.colBg, Store.alphaBg)}
Quire.theme.text_color = ${hexToRgbaTable(Store.colText, 1.0)}
Quire.theme.text_dim = ${hexToRgbaTable(Store.colDim, 0.8)}

Quire.config.fps_cap = ${Store.fpsCap}
Quire.config.gaps_out = ${Store.gapsOut}
Quire.config.gaps_in = ${Store.gapsIn}
Quire.config.padding = { top = ${Store.padTop}, bottom = ${Store.padBottom}, left = ${Store.padLeft}, right = ${Store.padRight} }
Quire.config.default_column_width = ${Store.defaultColWidth.toFixed(2)}
Quire.config.rounding = ${Store.rounding}
Quire.config.border_size = ${Store.borderSize}
Quire.config.border_active = ${hexToRgbaTable(Store.colActive, Store.alphaActive)}
Quire.config.border_inactive = ${hexToRgbaTable(Store.colInactive, Store.alphaInactive)}
Quire.config.inactive_opacity = ${Store.inactiveOpacity.toFixed(2)}${secOpLine}

Quire.config.smart_gaps = ${Store.smartGaps}
Quire.config.smart_borders = ${Store.smartBorders}
Quire.config.focus_follows_mouse = ${Store.focusFollowsMouse}
Quire.config.trackpad_speed = ${Store.trackpadSpeed.toFixed(1)}
Quire.config.monitor_workspaces = ${monitorWsVal}

Quire.config.enable_isle = ${Store.enableIsle}
Quire.config.enable_minimap = ${Store.enableMinimap}
Quire.config.enable_ws_strip = ${Store.enableWsStrip}
Quire.config.scratchpad_cmd = "${escapeLuaString(Store.scratchpadCmd)}"
Quire.config.focus_beam = ${Store.focusBeam}
Quire.config.rubber_band = ${Store.rubberBand}
Quire.config.enable_tutorial = ${Store.enableTutorial}
Quire.config.jump_keys = "${escapeLuaString(Store.jumpKeys)}"
Quire.config.debug = ${Store.debug}

Quire.config.idle_mode = "${Store.idleMode}"
Quire.config.close_anim = "${Store.closeAnim}"
Quire.config.move_easing = "${Store.moveEasing}"${durationLine}
Quire.config.spring = {
    stiffness = ${Store.stiffness},
    damping = ${Store.damping},
    mass = ${Store.mass.toFixed(1)}
}

${rulesBlock}${wsRulesBlock}${autoBlock}${appsBlock}

${bindsLines.join("\n")}${spawnLines.length ? "\n\n" + spawnLines.join("\n") : ""}${wsLoop}${hooksBlock}
`;

    const codeEl = document.getElementById("code-output");
    const countEl = document.getElementById("lua-lines-count");
    if (codeEl) codeEl.textContent = lua;
    if (countEl) countEl.textContent = `${lua.split("\n").length} lines`;
}

function updatePreview() {
    const screen = document.getElementById("preview-screen");
    const ribbon = document.getElementById("prev-ribbon");
    const col1 = document.getElementById("prev-col-1");
    const col2 = document.getElementById("prev-col-2");
    const wins = [
        document.getElementById("prev-win-1"),
        document.getElementById("prev-win-2"),
        document.getElementById("prev-win-3"),
    ];
    const isle = document.getElementById("prev-isle");
    const wsStrip = document.getElementById("prev-ws-strip");
    const minimap = document.getElementById("prev-minimap");

    if (!screen || !ribbon) return;

    const isSingle = Store.previewWinCount === 1;
    const isSmart =
        isSingle && Store.smartGaps && Store.defaultColWidth >= 0.99;
    const effectiveOut = isSmart ? 0 : Store.gapsOut;
    const effectiveIn = isSingle ? 0 : Store.gapsIn;
    const effectiveRound = isSmart ? 0 : Store.rounding;
    const effectiveBorder =
        isSmart && Store.smartBorders ? 0 : Store.borderSize;

    col2.classList.toggle("is-hidden", isSingle);
    wins[2].classList.toggle("is-hidden", Store.previewWinCount < 3);

    if (Store.focusedWin > Store.previewWinCount) {
        Store.focusedWin = 1;
    }

    const pTop = Math.min(48, Math.round(Store.padTop * 0.45));
    const pBottom = Math.min(48, Math.round(Store.padBottom * 0.45));
    const pLeft = Math.min(60, Math.round(Store.padLeft * 0.45));
    const pRight = Math.min(60, Math.round(Store.padRight * 0.45));

    ribbon.style.paddingTop = `${effectiveOut + pTop}px`;
    ribbon.style.paddingRight = `${effectiveOut + pRight}px`;
    ribbon.style.paddingBottom = `${effectiveOut + pBottom}px`;
    ribbon.style.paddingLeft = `${effectiveOut + pLeft}px`;
    ribbon.style.gap = `${effectiveIn}px`;
    col1.style.gap = `${effectiveIn}px`;
    col2.style.gap = `${effectiveIn}px`;

    if (isSingle) {
        col1.style.flex =
            Store.defaultColWidth < 0.99
                ? `0 0 ${Math.max(20, Math.round(Store.defaultColWidth * 100))}%`
                : "1";
    } else {
        const col1Pct = Math.max(
            25,
            Math.min(82, Math.round(Store.defaultColWidth * 70)),
        );
        col1.style.flex = `0 0 ${col1Pct}%`;
        col2.style.flex = "1";
    }

    const activeColorCss = hexToCssRgba(Store.colActive, Store.alphaActive);
    const inactiveColorCss = hexToCssRgba(
        Store.colInactive,
        Store.alphaInactive,
    );
    const bgCss = hexToCssRgba(Store.colBg, Store.alphaBg);

    screen.style.fontFamily = `"${Store.fontFamily}", sans-serif`;

    wins.forEach((w, i) => {
        if (!w) return;
        const isFocused = i === Store.focusedWin - 1;
        w.style.borderRadius = `${effectiveRound}px`;
        w.style.border =
            effectiveBorder > 0
                ? `${effectiveBorder}px solid ${isFocused ? activeColorCss : inactiveColorCss}`
                : "none";
        w.style.backgroundColor = bgCss;
        w.style.opacity =
            isFocused || isSingle ? "1" : String(Store.inactiveOpacity);
        w.style.color = Store.colText;
        w.classList.toggle("is-active", isFocused);
        const hdr = w.querySelector(".win-header");
        if (hdr) hdr.style.color = isFocused ? Store.colText : Store.colDim;

        if (!isFocused || Store.idleMode === "none") {
            w.style.boxShadow = "none";
            if (!AnimState.closeActive || i !== 0) w.style.transform = "";
        }
    });

    if (isle) {
        isle.classList.toggle("is-hidden", !Store.enableIsle);
        isle.style.backgroundColor = bgCss;
        const wsBadge = document.getElementById("prev-isle-ws");
        if (wsBadge) {
            wsBadge.style.color = Store.colActive;
            wsBadge.textContent = `WS ${Store.previewWs}`;
        }
    }

    if (wsStrip) {
        wsStrip.classList.toggle("is-hidden", !Store.enableWsStrip);
        wsStrip.querySelectorAll(".ws-dot").forEach((dot) => {
            const id = parseInt(dot.dataset.ws, 10);
            const isAct = id === Store.previewWs;
            dot.classList.toggle("is-active", isAct);
            dot.style.backgroundColor = isAct ? Store.colActive : "";
        });
    }

    if (minimap) {
        minimap.classList.toggle("is-hidden", !Store.enableMinimap);
        const mmPct = document.getElementById("mm-pct");
        if (mmPct) {
            mmPct.textContent = `${Math.round(Store.defaultColWidth * 100)}%`;
            mmPct.style.color = Store.colActive;
        }
        const mmBlocks = [
            document.getElementById("mm-b1"),
            document.getElementById("mm-b2"),
            document.getElementById("mm-b3"),
        ];
        mmBlocks.forEach((b, idx) => {
            if (!b) return;
            const isAct = idx === Store.focusedWin - 1;
            b.classList.toggle("is-active", isAct);
            b.style.backgroundColor = isAct ? activeColorCss : "";
        });
    }

    document.documentElement.style.setProperty("--accent", Store.colActive);
    renderLua();
}

function renderWsRules() {
    const box = document.getElementById("ws-rules-box");
    if (!box) return;
    box.innerHTML = "";
    Store.wsRules.forEach((rule, idx) => {
        const row = document.createElement("div");
        row.className = "app-item";

        const info = document.createElement("div");
        info.className = "app-item-info";

        const badge = document.createElement("span");
        badge.className = "app-badge";
        badge.textContent = `WS ${rule.workspace}`;

        const pat = document.createElement("span");
        pat.textContent = rule.pattern;

        info.append(badge, pat);

        const del = document.createElement("span");
        del.className = "chip-del";
        del.textContent = "×";
        del.addEventListener("click", () => {
            Store.wsRules.splice(idx, 1);
            renderWsRules();
            renderLua();
        });

        row.append(info, del);
        box.appendChild(row);
    });
}

function tickPreviewAnimations(nowMs) {
    const nowSec = nowMs / 1000;
    const activeWin = document.getElementById(`prev-win-${Store.focusedWin}`);
    const win1 = document.getElementById("prev-win-1");

    if (
        activeWin &&
        Store.idleMode !== "none" &&
        !(AnimState.closeActive && Store.focusedWin === 1)
    ) {
        const isSingle = Store.previewWinCount === 1;
        const borderW =
            isSingle && Store.smartGaps && Store.smartBorders
                ? 0
                : Store.borderSize;
        if (borderW > 0) {
            const rgb = hexToRgbComponents(Store.colActive);
            let r = rgb.r,
                g = rgb.g,
                b = rgb.b,
                a = Store.alphaActive;
            let ox = 0,
                oy = 0;

            if (Store.idleMode === "pulse") {
                const wave = (Math.sin(nowSec * 3.2) + 1) * 0.5;
                a *= 0.6 + wave * 0.4;
            } else if (Store.idleMode === "breathe") {
                const val =
                    (Math.exp(Math.sin(nowSec * 2.2)) - 0.36787944) * 0.425;
                a *= 0.5 + val * 0.5;
            } else if (Store.idleMode === "rainbow") {
                const hue = (nowSec * 90) % 360;
                activeWin.style.borderColor = `hsla(${hue.toFixed(0)}, 85%, 62%, ${a})`;
                activeWin.style.boxShadow = `0 0 12px hsla(${hue.toFixed(0)}, 85%, 62%, 0.35)`;
            } else if (Store.idleMode === "neon") {
                const spike = Math.sin(nowSec * 24) > 0.92 ? 0.25 : 0;
                a = Math.min(1, a + Math.sin(nowSec * 8) * 0.15 + spike);
                r = Math.min(255, r + spike * 128);
                g = Math.min(255, g + spike * 128);
                b = Math.min(255, b + spike * 128);
            } else if (Store.idleMode === "heartbeat") {
                const cycle = nowSec % 1.15;
                let sc = 0;
                if (cycle < 0.14)
                    sc = Math.sin((cycle / 0.14) * Math.PI) * 0.38;
                else if (cycle > 0.2 && cycle < 0.34)
                    sc = Math.sin(((cycle - 0.2) / 0.14) * Math.PI) * 0.2;
                a = Math.min(1, a + sc);
            } else if (Store.idleMode === "flash") {
                const boost = Math.sin(nowSec * 6) > 0.75 ? 64 : 0;
                r = Math.min(255, r + boost);
                g = Math.min(255, g + boost);
                b = Math.min(255, b + boost);
            } else if (Store.idleMode === "shake") {
                ox = Math.round(Math.sin(nowSec * 28) * 1.5);
                oy = Math.round(Math.cos(nowSec * 24) * 1.5);
            } else if (Store.idleMode === "wobble") {
                ox = Math.round(Math.sin(nowSec * 3.8) * 2.0);
                oy = Math.round(Math.cos(nowSec * 2.9) * 1.5);
            }

            if (Store.idleMode !== "rainbow") {
                activeWin.style.borderColor = `rgba(${Math.round(r)}, ${Math.round(g)}, ${Math.round(b)}, ${a.toFixed(2)})`;
                activeWin.style.boxShadow = `0 0 10px rgba(${Math.round(r)}, ${Math.round(g)}, ${Math.round(b)}, ${(a * 0.25).toFixed(2)})`;
            }
            if (ox !== 0 || oy !== 0) {
                activeWin.style.transform = `translate(${ox}px, ${oy}px)`;
            }
        }
    }

    if (AnimState.moveActive) {
        const ribbon = document.getElementById("prev-ribbon");
        if (Store.moveEasing === "spring") {
            const dt = Math.min((nowMs - AnimState.lastMoveMs) / 1000, 0.033);
            AnimState.lastMoveMs = nowMs;
            for (let i = 0; i < 4; i++) {
                const force =
                    -Store.stiffness * AnimState.movePos -
                    Store.damping * AnimState.moveVel;
                AnimState.moveVel += (force / Store.mass) * (dt / 4);
                AnimState.movePos += AnimState.moveVel * (dt / 4);
            }
            ribbon.style.transform = `translateX(${AnimState.movePos.toFixed(2)}px)`;
            if (
                Math.abs(AnimState.movePos) < 0.15 &&
                Math.abs(AnimState.moveVel) < 0.15
            ) {
                AnimState.moveActive = false;
                ribbon.style.transform = "";
            }
        } else {
            const p = Math.min(
                1,
                (nowMs - AnimState.moveStart) / (Store.moveDuration * 1000),
            );
            const e = evalEasing(Store.moveEasing, p);
            const offset = -56 * (1 - e);
            ribbon.style.transform = `translateX(${offset.toFixed(2)}px)`;
            if (p >= 1) {
                AnimState.moveActive = false;
                ribbon.style.transform = "";
            }
        }
    }

    if (AnimState.closeActive && win1) {
        const p = Math.min(1, (nowMs - AnimState.closeStart) / 360);
        const e = 1 - Math.pow(1 - p, 3);
        if (Store.closeAnim === "none") {
            win1.style.opacity = "0";
        } else if (Store.closeAnim === "slide") {
            win1.style.transform = `translateY(${Math.round(e * e * 220)}px)`;
            win1.style.opacity = String(1 - e);
        } else if (Store.closeAnim === "pop") {
            win1.style.transform = `scale(${(1 - e * 0.18).toFixed(3)})`;
            win1.style.opacity = String(1 - e * e);
        } else if (Store.closeAnim === "crt") {
            if (e < 0.6) {
                win1.style.transform = `scaleY(${Math.max(0.02, 1 - e / 0.6).toFixed(3)})`;
            } else {
                const p2 = (e - 0.6) / 0.4;
                win1.style.transform = `scaleY(0.02) scaleX(${Math.max(0.02, 1 - p2).toFixed(3)})`;
                win1.style.opacity = String(1 - p2);
            }
        } else if (Store.closeAnim === "fold") {
            win1.style.transform = `scaleX(${Math.max(0, 1 - e).toFixed(3)})`;
            win1.style.opacity = String(1 - e);
        } else {
            win1.style.transform = `scale(${Math.max(0, 1 - e).toFixed(3)})`;
            win1.style.opacity = String(1 - e);
        }

        if (p >= 1) {
            AnimState.closeActive = false;
            setTimeout(() => {
                win1.style.transform = "";
                updatePreview();
            }, 120);
        }
    }

    AnimState.rafId = requestAnimationFrame(tickPreviewAnimations);
}

function syncControlsFromStore() {
    const mapVal = {
        "cfg-gaps-out": [Store.gapsOut, "val-gaps-out", "px"],
        "cfg-gaps-in": [Store.gapsIn, "val-gaps-in", "px"],
        "cfg-col-width": [
            Store.defaultColWidth,
            "val-col-width",
            "",
            (v) => Number(v).toFixed(2),
        ],
        "cfg-rounding": [Store.rounding, "val-rounding", "px"],
        "cfg-border": [Store.borderSize, "val-border", "px"],
        "cfg-alpha-active": [
            Store.alphaActive,
            "val-alpha-active",
            "",
            (v) => Number(v).toFixed(2),
        ],
        "cfg-alpha-inactive": [
            Store.alphaInactive,
            "val-alpha-inactive",
            "",
            (v) => Number(v).toFixed(2),
        ],
        "cfg-alpha-bg": [
            Store.alphaBg,
            "val-alpha-bg",
            "",
            (v) => Number(v).toFixed(2),
        ],
        "cfg-inactive-opacity": [
            Store.inactiveOpacity,
            "val-inactive-opacity",
            "",
            (v) => Number(v).toFixed(2),
        ],
        "cfg-secondary-opacity": [
            Store.secondaryOpacity,
            "val-secondary-opacity",
            "",
            (v) => Number(v).toFixed(2),
        ],
        "cfg-move-duration": [
            Store.moveDuration,
            "val-move-duration",
            "s",
            (v) => Number(v).toFixed(2),
        ],
        "cfg-stiffness": [Store.stiffness, "val-stiffness", ""],
        "cfg-damping": [Store.damping, "val-damping", ""],
        "cfg-mass": [Store.mass, "val-mass", "", (v) => Number(v).toFixed(1)],
        "cfg-trackpad-speed": [
            Store.trackpadSpeed,
            "val-trackpad-speed",
            "",
            (v) => Number(v).toFixed(1),
        ],
    };

    Object.entries(mapVal).forEach(([id, [val, tagId, unit, fmt]]) => {
        const el = document.getElementById(id);
        const tag = document.getElementById(tagId);
        if (el) el.value = val;
        if (tag) tag.textContent = (fmt ? fmt(val) : val) + unit;
    });

    const checks = {
        "cfg-smart-gaps": Store.smartGaps,
        "cfg-smart-borders": Store.smartBorders,
        "cfg-use-secondary-opacity": Store.useSecondaryOpacity,
        "cfg-focus-mouse": Store.focusFollowsMouse,
        "cfg-enable-hooks": Store.enableHooks,
        "cfg-enable-isle": Store.enableIsle,
        "cfg-enable-minimap": Store.enableMinimap,
        "cfg-enable-ws-strip": Store.enableWsStrip,
        "cfg-focus-beam": Store.focusBeam,
        "cfg-rubber-band": Store.rubberBand,
        "cfg-enable-tutorial": Store.enableTutorial,
        "cfg-debug": Store.debug,
        "cfg-custom-apps": Store.customAppsEnabled,
    };
    Object.entries(checks).forEach(([id, val]) => {
        const el = document.getElementById(id);
        if (el) el.checked = Boolean(val);
    });

    const secSlider = document.getElementById("cfg-secondary-opacity");
    if (secSlider) secSlider.disabled = !Store.useSecondaryOpacity;

    const appsEditor = document.getElementById("apps-editor");
    if (appsEditor)
        appsEditor.classList.toggle("is-disabled", !Store.customAppsEnabled);

    const selects = {
        "cfg-move-easing": Store.moveEasing,
        "cfg-idle-mode": Store.idleMode,
        "cfg-close-anim": Store.closeAnim,
        "cfg-fps-cap": String(Store.fpsCap),
        "cfg-monitor-ws": String(Store.monitorWorkspaces),
        "cfg-font-family": Store.fontFamily,
        "cfg-scratchpad-cmd": Store.scratchpadCmd,
        "cfg-jump-keys": Store.jumpKeys,
        "cfg-ws-switch-mod": Store.wsSwitchMod,
        "cfg-ws-move-mod": Store.wsMoveMod,
    };
    Object.entries(selects).forEach(([id, val]) => {
        const el = document.getElementById(id);
        if (el) el.value = val;
    });
    const pads = {
        "cfg-pad-top": Store.padTop,
        "cfg-pad-bottom": Store.padBottom,
        "cfg-pad-left": Store.padLeft,
        "cfg-pad-right": Store.padRight,
    };
    Object.entries(pads).forEach(([id, val]) => {
        const el = document.getElementById(id);
        if (el) el.value = val;
    });

    const colors = [
        ["cfg-col-active", Store.colActive, "hex-active"],
        ["cfg-col-inactive", Store.colInactive, "hex-inactive"],
        ["cfg-col-bg", Store.colBg, "hex-bg"],
        ["cfg-col-text", Store.colText, "hex-text"],
        ["cfg-col-dim", Store.colDim, "hex-dim"],
    ];
    colors.forEach(([id, val, tagId]) => {
        const el = document.getElementById(id);
        const tag = document.getElementById(tagId);
        if (el) el.value = val;
        if (tag) tag.textContent = val;
    });

    const durField = document.getElementById("duration-field");
    if (durField)
        durField.classList.toggle("is-hidden", Store.moveEasing === "spring");

    document.querySelectorAll(".width-preset").forEach((btn) => {
        btn.classList.toggle(
            "is-active",
            Math.abs(parseFloat(btn.dataset.val) - Store.defaultColWidth) <
                0.02,
        );
    });

    renderRules();
    renderWsRules();
    renderAutostart();
    renderApps();
    renderBinds();
    renderSpawns();
    updatePreview();
}

function renderChips(boxId, list, onRemove) {
    const box = document.getElementById(boxId);
    if (!box) return;
    box.innerHTML = "";
    list.forEach((item, idx) => {
        const chip = document.createElement("span");
        chip.className = "chip";
        const text = document.createTextNode(item + " ");
        const del = document.createElement("span");
        del.className = "chip-del";
        del.textContent = "×";
        del.addEventListener("click", () => onRemove(idx));
        chip.append(text, del);
        box.appendChild(chip);
    });
}

function renderRules() {
    renderChips("rules-box", Store.rules, (idx) => {
        Store.rules.splice(idx, 1);
        renderRules();
        renderLua();
    });
}

function renderAutostart() {
    renderChips("auto-box", Store.autostart, (idx) => {
        Store.autostart.splice(idx, 1);
        renderAutostart();
        renderLua();
    });
}

function renderApps() {
    const box = document.getElementById("apps-box");
    if (!box) return;
    box.innerHTML = "";
    Store.apps.forEach((app, idx) => {
        const row = document.createElement("div");
        row.className = "app-item";

        const info = document.createElement("div");
        info.className = "app-item-info";

        const badge = document.createElement("span");
        badge.className = "app-badge";
        badge.textContent = app.badge;

        const name = document.createElement("span");
        name.textContent = app.name;

        const path = document.createElement("span");
        path.className = "app-path";
        path.textContent = app.path;

        info.append(badge, name, path);

        const del = document.createElement("span");
        del.className = "chip-del";
        del.textContent = "×";
        del.addEventListener("click", () => {
            Store.apps.splice(idx, 1);
            renderApps();
            renderLua();
        });

        row.append(info, del);
        box.appendChild(row);
    });
}

function renderSpawns() {
    const box = document.getElementById("spawns-box");
    if (!box) return;
    box.innerHTML = "";
    Store.spawns.forEach((s, idx) => {
        const row = document.createElement("div");
        row.className = "app-item";

        const info = document.createElement("div");
        info.className = "app-item-info";

        const badge = document.createElement("span");
        badge.className = "app-badge";
        badge.textContent = s.key;

        const cmd = document.createElement("span");
        cmd.className = "app-path";
        cmd.textContent = s.cmd;

        info.append(badge, cmd);

        const del = document.createElement("span");
        del.className = "chip-del";
        del.textContent = "×";
        del.addEventListener("click", () => {
            Store.spawns.splice(idx, 1);
            renderSpawns();
            renderLua();
        });

        row.append(info, del);
        box.appendChild(row);
    });
}

function keyEventToQuireCombo(e) {
    const mods = [];
    if (e.metaKey) mods.push("Win");
    if (e.ctrlKey) mods.push("Ctrl");
    if (e.altKey) mods.push("Alt");
    if (e.shiftKey) mods.push("Shift");

    const ignore = new Set(["Control", "Alt", "Shift", "Meta", "OS"]);
    if (ignore.has(e.key)) return null;

    const specialMap = {
        ArrowLeft: "Left",
        ArrowRight: "Right",
        ArrowUp: "Up",
        ArrowDown: "Down",
        Enter: "Return",
        " ": "Space",
        Tab: "Tab",
        Escape: "Escape",
        "`": "Grave",
        "~": "Grave",
        "-": "-",
        "=": "=",
        "[": "[",
        "]": "]",
        ",": "Comma",
        ".": "Period",
        "/": "Slash",
        ";": "Semicolon",
    };

    let keyName =
        specialMap[e.key] || (e.key.length === 1 ? e.key.toUpperCase() : e.key);
    return [...mods, keyName].join("+");
}

function renderBinds(filterText = "") {
    const box = document.getElementById("binds-box");
    if (!box) return;
    box.innerHTML = "";
    const q = filterText.trim().toLowerCase();

    Store.binds.forEach((b, idx) => {
        if (
            q &&
            !b.label.toLowerCase().includes(q) &&
            !b.key.toLowerCase().includes(q)
        )
            return;

        const row = document.createElement("div");
        row.className = "bind-row";

        const label = document.createElement("span");
        label.className = "bind-label";
        label.textContent = b.label;

        const controls = document.createElement("div");
        controls.className = "bind-controls";

        const input = document.createElement("input");
        input.type = "text";
        input.className = "bind-input";
        input.value = b.key;
        input.addEventListener("input", (e) => {
            Store.binds[idx].key = e.target.value.trim();
            renderLua();
        });

        const rec = document.createElement("button");
        rec.type = "button";
        rec.className = "rec-btn";
        rec.textContent = "Rec";
        rec.addEventListener("click", () => {
            rec.classList.add("is-recording");
            rec.textContent = "...";
            const handler = (ev) => {
                ev.preventDefault();
                ev.stopPropagation();
                const combo = keyEventToQuireCombo(ev);
                if (combo) {
                    Store.binds[idx].key = combo;
                    input.value = combo;
                    rec.classList.remove("is-recording");
                    rec.textContent = "Rec";
                    window.removeEventListener("keydown", handler, true);
                    renderLua();
                }
            };
            window.addEventListener("keydown", handler, true);
        });

        controls.append(input, rec);
        row.append(label, controls);
        box.appendChild(row);
    });
}

function initControls() {
    const ranges = [
        ["cfg-gaps-out", "gapsOut", "val-gaps-out", "px", false],
        ["cfg-gaps-in", "gapsIn", "val-gaps-in", "px", false],
        ["cfg-col-width", "defaultColWidth", "val-col-width", "", true, 2],
        ["cfg-rounding", "rounding", "val-rounding", "px", false],
        ["cfg-border", "borderSize", "val-border", "px", false],
        ["cfg-alpha-active", "alphaActive", "val-alpha-active", "", true, 2],
        [
            "cfg-alpha-inactive",
            "alphaInactive",
            "val-alpha-inactive",
            "",
            true,
            2,
        ],
        ["cfg-alpha-bg", "alphaBg", "val-alpha-bg", "", true, 2],
        [
            "cfg-inactive-opacity",
            "inactiveOpacity",
            "val-inactive-opacity",
            "",
            true,
            2,
        ],
        [
            "cfg-secondary-opacity",
            "secondaryOpacity",
            "val-secondary-opacity",
            "",
            true,
            2,
        ],
        [
            "cfg-move-duration",
            "moveDuration",
            "val-move-duration",
            "s",
            true,
            2,
        ],
        ["cfg-stiffness", "stiffness", "val-stiffness", "", false],
        ["cfg-damping", "damping", "val-damping", "", false],
        ["cfg-mass", "mass", "val-mass", "", true, 1],
        [
            "cfg-trackpad-speed",
            "trackpadSpeed",
            "val-trackpad-speed",
            "",
            true,
            1,
        ],
    ];

    ranges.forEach(([id, prop, tagId, unit, isFloat, decimals]) => {
        const el = document.getElementById(id);
        const tag = document.getElementById(tagId);
        if (!el || !tag) return;
        el.addEventListener("input", (e) => {
            const val = isFloat
                ? parseFloat(e.target.value)
                : parseInt(e.target.value, 10);
            Store[prop] = val;
            tag.textContent = (decimals ? val.toFixed(decimals) : val) + unit;
            if (prop === "defaultColWidth") {
                document.querySelectorAll(".width-preset").forEach((btn) => {
                    btn.classList.toggle(
                        "is-active",
                        Math.abs(parseFloat(btn.dataset.val) - val) < 0.02,
                    );
                });
            }
            updatePreview();
        });
    });

    document.querySelectorAll(".width-preset").forEach((btn) => {
        btn.addEventListener("click", () => {
            const val = parseFloat(btn.dataset.val);
            Store.defaultColWidth = val;
            document.getElementById("cfg-col-width").value = val;
            document.getElementById("val-col-width").textContent =
                val.toFixed(2);
            document
                .querySelectorAll(".width-preset")
                .forEach((b) => b.classList.remove("is-active"));
            btn.classList.add("is-active");
            updatePreview();
        });
    });

    const boolFields = [
        ["cfg-smart-gaps", "smartGaps"],
        ["cfg-smart-borders", "smartBorders"],
        ["cfg-focus-mouse", "focusFollowsMouse"],
        ["cfg-enable-hooks", "enableHooks"],
        ["cfg-enable-isle", "enableIsle"],
        ["cfg-enable-minimap", "enableMinimap"],
        ["cfg-enable-ws-strip", "enableWsStrip"],
        ["cfg-focus-beam", "focusBeam"],
        ["cfg-rubber-band", "rubberBand"],
        ["cfg-enable-tutorial", "enableTutorial"],
        ["cfg-debug", "debug"],
    ];
    boolFields.forEach(([id, prop]) => {
        const el = document.getElementById(id);
        if (!el) return;
        el.addEventListener("change", (e) => {
            Store[prop] = e.target.checked;
            updatePreview();
        });
    });

    [
        ["cfg-pad-top", "padTop"],
        ["cfg-pad-bottom", "padBottom"],
        ["cfg-pad-left", "padLeft"],
        ["cfg-pad-right", "padRight"],
    ].forEach(([id, prop]) => {
        document.getElementById(id)?.addEventListener("input", (e) => {
            const val = Math.max(
                0,
                Math.min(200, parseInt(e.target.value, 10) || 0),
            );
            Store[prop] = val;
            updatePreview();
        });
    });

    document
        .getElementById("cfg-use-secondary-opacity")
        ?.addEventListener("change", (e) => {
            Store.useSecondaryOpacity = e.target.checked;
            const slider = document.getElementById("cfg-secondary-opacity");
            if (slider) slider.disabled = !Store.useSecondaryOpacity;
            renderLua();
        });

    document
        .getElementById("cfg-custom-apps")
        ?.addEventListener("change", (e) => {
            Store.customAppsEnabled = e.target.checked;
            document
                .getElementById("apps-editor")
                ?.classList.toggle("is-disabled", !Store.customAppsEnabled);
            renderLua();
        });

    const colors = [
        ["cfg-col-active", "colActive", "hex-active"],
        ["cfg-col-inactive", "colInactive", "hex-inactive"],
        ["cfg-col-bg", "colBg", "hex-bg"],
        ["cfg-col-text", "colText", "hex-text"],
        ["cfg-col-dim", "colDim", "hex-dim"],
    ];
    colors.forEach(([id, prop, tagId]) => {
        const el = document.getElementById(id);
        const tag = document.getElementById(tagId);
        if (!el || !tag) return;
        el.addEventListener("input", (e) => {
            Store[prop] = e.target.value;
            tag.textContent = e.target.value;
            updatePreview();
        });
    });

    document
        .getElementById("cfg-move-easing")
        ?.addEventListener("change", (e) => {
            Store.moveEasing = e.target.value;
            document
                .getElementById("duration-field")
                ?.classList.toggle("is-hidden", Store.moveEasing === "spring");
            renderLua();
        });

    document
        .getElementById("cfg-idle-mode")
        ?.addEventListener("change", (e) => {
            Store.idleMode = e.target.value;
            updatePreview();
        });

    document
        .getElementById("cfg-close-anim")
        ?.addEventListener("change", (e) => {
            Store.closeAnim = e.target.value;
            renderLua();
        });

    document.getElementById("cfg-fps-cap")?.addEventListener("change", (e) => {
        Store.fpsCap = parseInt(e.target.value, 10);
        renderLua();
    });

    document
        .getElementById("cfg-monitor-ws")
        ?.addEventListener("change", (e) => {
            Store.monitorWorkspaces = e.target.value;
            renderLua();
        });

    document
        .getElementById("cfg-font-family")
        ?.addEventListener("input", (e) => {
            Store.fontFamily = e.target.value;
            updatePreview();
        });

    document
        .getElementById("cfg-scratchpad-cmd")
        ?.addEventListener("input", (e) => {
            Store.scratchpadCmd = e.target.value;
            renderLua();
        });

    document
        .getElementById("cfg-jump-keys")
        ?.addEventListener("input", (e) => {
            Store.jumpKeys = e.target.value;
            renderLua();
        });

    document
        .getElementById("cfg-ws-switch-mod")
        ?.addEventListener("input", (e) => {
            Store.wsSwitchMod = e.target.value;
            renderLua();
        });

    document
        .getElementById("cfg-ws-move-mod")
        ?.addEventListener("input", (e) => {
            Store.wsMoveMod = e.target.value;
            renderLua();
        });

    document.getElementById("bind-search")?.addEventListener("input", (e) => {
        renderBinds(e.target.value);
    });

    document.getElementById("cycle-focus")?.addEventListener("click", () => {
        Store.focusedWin = (Store.focusedWin % Store.previewWinCount) + 1;
        updatePreview();
    });

    document.getElementById("toggle-wins")?.addEventListener("click", (e) => {
        Store.previewWinCount =
            Store.previewWinCount === 3
                ? 1
                : Store.previewWinCount === 1
                  ? 2
                  : 3;
        e.target.textContent = `Windows: ${Store.previewWinCount}`;
        updatePreview();
    });

    [1, 2, 3].forEach((idx) => {
        document
            .getElementById(`prev-win-${idx}`)
            ?.addEventListener("click", () => {
                Store.focusedWin = idx;
                updatePreview();
            });
    });

    document.querySelectorAll("#prev-ws-strip .ws-dot").forEach((dot) => {
        dot.addEventListener("click", () => {
            Store.previewWs = parseInt(dot.dataset.ws, 10);
            updatePreview();
        });
    });

    document
        .getElementById("test-spring-btn")
        ?.addEventListener("click", () => {
            AnimState.movePos = -64;
            AnimState.moveVel = 0;
            AnimState.moveStart = performance.now();
            AnimState.lastMoveMs = AnimState.moveStart;
            AnimState.moveActive = true;
        });

    document.getElementById("test-close-btn")?.addEventListener("click", () => {
        AnimState.closeStart = performance.now();
        AnimState.closeActive = true;
    });

    document
        .getElementById("preset-select")
        ?.addEventListener("change", (e) => {
            const preset = PRESETS[e.target.value];
            if (!preset) return;
            Store = {
                ...structuredClone(DEFAULTS),
                ...structuredClone(preset),
            };
            syncControlsFromStore();
        });

    document.getElementById("reset-btn")?.addEventListener("click", () => {
        Store = structuredClone(DEFAULTS);
        const ps = document.getElementById("preset-select");
        if (ps) ps.value = "default";
        syncControlsFromStore();
    });

    document.getElementById("copy-btn")?.addEventListener("click", () => {
        const text = document.getElementById("code-output").textContent;
        navigator.clipboard.writeText(text).then(() => {
            const btn = document.getElementById("copy-btn");
            const prev = btn.textContent;
            btn.textContent = "Copied";
            setTimeout(() => {
                btn.textContent = prev;
            }, 1400);
        });
    });

    document.getElementById("download-btn")?.addEventListener("click", () => {
        const text = document.getElementById("code-output").textContent;
        const blob = new Blob([text], { type: "text/plain;charset=utf-8" });
        const url = URL.createObjectURL(blob);
        const a = document.createElement("a");
        a.href = url;
        a.download = "config.lua";
        a.click();
        URL.revokeObjectURL(url);
    });

    document.querySelectorAll(".cat-tab").forEach((tab) => {
        tab.addEventListener("click", () => {
            const cat = tab.dataset.cat;
            document
                .querySelectorAll(".cat-tab")
                .forEach((t) => t.classList.remove("is-active"));
            tab.classList.add("is-active");
            document
                .querySelectorAll(".controls-panel .group")
                .forEach((grp) => {
                    grp.classList.toggle(
                        "is-hidden",
                        cat !== "all" && grp.dataset.cat !== cat,
                    );
                });
        });
    });
}

function initLists() {
    const ruleInput = document.getElementById("rule-input");
    const addRule = () => {
        const val = ruleInput.value.trim();
        if (!val || Store.rules.includes(val)) return;
        Store.rules.push(val);
        ruleInput.value = "";
        renderRules();
        renderLua();
    };
    document.getElementById("rule-add")?.addEventListener("click", addRule);
    ruleInput?.addEventListener("keydown", (e) => {
        if (e.key === "Enter") addRule();
    });

    document.querySelectorAll(".quick-rule").forEach((btn) => {
        btn.addEventListener("click", () => {
            const val = btn.dataset.val;
            if (!Store.rules.includes(val)) {
                Store.rules.push(val);
                renderRules();
                renderLua();
            }
        });
    });

    const wsRulePattern = document.getElementById("ws-rule-pattern");
    const wsRuleNum = document.getElementById("ws-rule-num");
    const addWsRule = () => {
        const pattern = wsRulePattern.value.trim();
        const workspace = parseInt(wsRuleNum.value, 10) || 1;
        if (!pattern) return;
        if (
            !Store.wsRules.some(
                (r) => r.pattern === pattern && r.workspace === workspace,
            )
        ) {
            Store.wsRules.push({ pattern, workspace });
            wsRulePattern.value = "";
            renderWsRules();
            renderLua();
        }
    };
    document
        .getElementById("ws-rule-add")
        ?.addEventListener("click", addWsRule);
    wsRulePattern?.addEventListener("keydown", (e) => {
        if (e.key === "Enter") addWsRule();
    });

    document.querySelectorAll(".quick-ws-rule").forEach((btn) => {
        btn.addEventListener("click", () => {
            const pattern = btn.dataset.pattern;
            const workspace = parseInt(btn.dataset.ws, 10) || 1;
            if (
                !Store.wsRules.some(
                    (r) => r.pattern === pattern && r.workspace === workspace,
                )
            ) {
                Store.wsRules.push({ pattern, workspace });
                renderWsRules();
                renderLua();
            }
        });
    });

    const autoInput = document.getElementById("auto-input");
    const addAuto = () => {
        const val = autoInput.value.trim();
        if (!val || Store.autostart.includes(val)) return;
        Store.autostart.push(val);
        autoInput.value = "";
        renderAutostart();
        renderLua();
    };
    document.getElementById("auto-add")?.addEventListener("click", addAuto);
    autoInput?.addEventListener("keydown", (e) => {
        if (e.key === "Enter") addAuto();
    });

    const appName = document.getElementById("app-name");
    const appPath = document.getElementById("app-path");
    const appBadge = document.getElementById("app-badge");
    const addApp = () => {
        const name = appName.value.trim();
        const path = appPath.value.trim();
        const badge = appBadge.value;
        if (!name || !path) return;
        Store.apps.push({ name, path, badge });
        appName.value = "";
        appPath.value = "";
        renderApps();
        renderLua();
    };
    document.getElementById("app-add")?.addEventListener("click", addApp);
    appPath?.addEventListener("keydown", (e) => {
        if (e.key === "Enter") addApp();
    });

    const spawnKey = document.getElementById("spawn-key");
    const spawnCmd = document.getElementById("spawn-cmd");
    const addSpawn = () => {
        const key = spawnKey.value.trim();
        const cmd = spawnCmd.value.trim();
        if (!key || !cmd) return;
        Store.spawns.push({ key, cmd });
        spawnKey.value = "";
        spawnCmd.value = "";
        renderSpawns();
        renderLua();
    };
    document.getElementById("spawn-add")?.addEventListener("click", addSpawn);
    spawnCmd?.addEventListener("keydown", (e) => {
        if (e.key === "Enter") addSpawn();
    });
}

document.addEventListener("DOMContentLoaded", () => {
    initControls();
    initLists();
    syncControlsFromStore();
    AnimState.rafId = requestAnimationFrame(tickPreviewAnimations);
});
