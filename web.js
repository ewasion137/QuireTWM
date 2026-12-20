const Ribbon = {
  currentX: 0,
  targetX: 0,
  velocity: 0,
  stiffness: 170,
  damping: 24,
  mass: 1.0,
  activeCol: 0,
  activeRow: 0,
  rafId: null,
  lastTime: 0,
  presets: ['col-large', 'col-medium', 'col-half'],
  labels: {
    'col-large': '100%',
    'col-medium': '66%',
    'col-half': '50%'
  }
};

function solveSpring(curr, vel, target, stiffness, damping, mass, dt) {
  if (dt <= 0) return { pos: curr, vel };

  const diff = curr - target;
  if (Math.abs(diff) < 0.15 && Math.abs(vel) < 0.15) {
    return { pos: target, vel: 0 };
  }

  dt = Math.min(dt, 0.033);
  mass = Math.max(0.05, mass);
  damping = Math.max(0.1, damping);
  stiffness = Math.max(1.0, stiffness);

  const omega0 = Math.sqrt(stiffness / mass);
  const zeta = damping / (2.0 * Math.sqrt(stiffness * mass));

  if (zeta < 0.999) {
    const omegaD = omega0 * Math.sqrt(1.0 - zeta * zeta);
    const decay = Math.exp(-zeta * omega0 * dt);
    const cosVal = Math.cos(omegaD * dt);
    const sinVal = Math.sin(omegaD * dt);
    const c1 = diff;
    const c2 = (vel + zeta * omega0 * diff) / omegaD;

    return {
      pos: target + decay * (c1 * cosVal + c2 * sinVal),
      vel: decay * ((vel * cosVal) - (c1 * omegaD + zeta * omega0 * c2) * sinVal)
    };
  }

  const decay = Math.exp(-omega0 * dt);
  const c1 = diff;
  const c2 = vel + omega0 * diff;
  return {
    pos: target + decay * (c1 + c2 * dt),
    vel: decay * (c2 - (c1 + c2 * dt) * omega0)
  };
}

function initIntro() {
    const overlay = document.getElementById("intro-overlay");
    const emblem = document.getElementById("intro-emblem");
    const slot = document.getElementById("intro-emblem-slot");
    const targetLogo = document.querySelector(".brand-logo");
    const skipBtn = document.getElementById("intro-skip");
    const replayBtn = document.getElementById("replay-intro-btn");

    if (!overlay || !emblem || !slot || !targetLogo) {
        document.body.classList.remove("is-intro-active");
        document.body.classList.add("is-ready");
        return;
    }

    const reduced = window.matchMedia(
        "(prefers-reduced-motion: reduce)",
    ).matches;
    if (reduced) {
        overlay.classList.add("is-gone");
        document.body.classList.remove("is-intro-active");
        document.body.classList.add("is-ready");
        return;
    }

    let timers = [];

    const clearTimers = () => {
        timers.forEach(clearTimeout);
        timers = [];
    };

    const placeEmblemInSlot = () => {
        const r = slot.getBoundingClientRect();
        emblem.style.transition = "none";
        emblem.style.left = `${r.left}px`;
        emblem.style.top = `${r.top}px`;
        emblem.style.width = `${r.width}px`;
        emblem.style.height = `${r.height}px`;
        emblem.style.transform = "scale(1.12)";
        void emblem.offsetWidth;
        emblem.style.transition = "";
    };

    const skipIntro = () => {
        clearTimers();
        overlay.classList.add("is-gone");
        overlay.classList.remove("phase-boot", "phase-fly");
        document.body.classList.remove("is-intro-active", "is-intro-flying");
        document.body.classList.add("is-ready");
    };

    const flyToNavbar = () => {
        const fromRect = slot.getBoundingClientRect();
        const toRect = targetLogo.getBoundingClientRect();

        const dx =
            toRect.left +
            toRect.width / 2 -
            (fromRect.left + fromRect.width / 2);
        const dy =
            toRect.top +
            toRect.height / 2 -
            (fromRect.top + fromRect.height / 2);
        const scale = toRect.width / fromRect.width;

        document.body.classList.remove("is-intro-active");
        document.body.classList.add("is-intro-flying", "is-ready");
        overlay.classList.add("phase-fly");

        emblem.style.transform = `translate3d(${dx}px, ${dy}px, 0) scale(${scale})`;

        timers.push(
            setTimeout(() => {
                document.body.classList.remove("is-intro-flying");
                overlay.classList.add("is-gone");
                overlay.classList.remove("phase-boot", "phase-fly");
            }, 480),
        );
    };

    const playIntro = () => {
        clearTimers();
        window.scrollTo({ top: 0, behavior: "instant" });
        document.body.classList.remove("is-ready", "is-intro-flying");
        document.body.classList.add("is-intro-active");

        overlay.classList.remove("is-gone", "phase-boot", "phase-fly");
        placeEmblemInSlot();

        timers.push(
            setTimeout(() => {
                overlay.classList.add("phase-boot");
                emblem.style.transform = "scale(1)";
            }, 20),
        );

        timers.push(setTimeout(flyToNavbar, 470));
    };

    skipBtn?.addEventListener("click", skipIntro);
    overlay.addEventListener("click", (e) => {
        if (e.target === overlay) skipIntro();
    });

    window.addEventListener("keydown", (e) => {
        if (!document.body.classList.contains("is-intro-active")) return;
        if (e.key === "Escape" || e.key === " " || e.key === "Enter") {
            e.preventDefault();
            skipIntro();
        }
    });

    replayBtn?.addEventListener("click", playIntro);
    playIntro();
}

function initBackgroundRibbons() {
    const field = document.getElementById("bg-ribbon-field");
    if (!field) return;

    const rowSpecs = [
        {
            speed: -15,
            cols: [
                { w: 340, count: 1 },
                { w: 250, count: 2 },
                { w: 390, count: 1 },
                { w: 220, count: 1 },
                { w: 310, count: 2 },
                { w: 270, count: 1 },
                { w: 360, count: 1 },
                { w: 240, count: 2 },
                { w: 320, count: 1 },
            ],
        },
        {
            speed: 13,
            cols: [
                { w: 290, count: 1 },
                { w: 370, count: 1 },
                { w: 230, count: 2 },
                { w: 330, count: 1 },
                { w: 260, count: 1 },
                { w: 380, count: 2 },
                { w: 240, count: 1 },
                { w: 310, count: 1 },
                { w: 280, count: 1 },
            ],
        },
        {
            speed: -11,
            cols: [
                { w: 360, count: 1 },
                { w: 240, count: 2 },
                { w: 310, count: 1 },
                { w: 280, count: 1 },
                { w: 400, count: 1 },
                { w: 230, count: 2 },
                { w: 330, count: 1 },
                { w: 260, count: 1 },
                { w: 300, count: 1 },
            ],
        },
        {
            speed: 16,
            cols: [
                { w: 260, count: 2 },
                { w: 350, count: 1 },
                { w: 290, count: 1 },
                { w: 380, count: 1 },
                { w: 240, count: 2 },
                { w: 320, count: 1 },
                { w: 270, count: 1 },
                { w: 340, count: 1 },
                { w: 250, count: 1 },
            ],
        },
        {
            speed: -14,
            cols: [
                { w: 310, count: 1 },
                { w: 270, count: 2 },
                { w: 380, count: 1 },
                { w: 230, count: 1 },
                { w: 340, count: 1 },
                { w: 290, count: 2 },
                { w: 360, count: 1 },
                { w: 250, count: 1 },
                { w: 300, count: 1 },
            ],
        },
    ];

    const buildGroup = (cols) => {
        const group = document.createElement("div");
        group.className = "bg-ribbon-group";

        cols.forEach((colSpec) => {
            const col = document.createElement("div");
            col.className = "bg-col";
            col.style.width = `${colSpec.w}px`;

            for (let k = 0; k < colSpec.count; k++) {
                const win = document.createElement("div");
                win.className = "bg-win";
                col.appendChild(win);
            }

            group.appendChild(col);
        });

        return group;
    };

    const tracks = rowSpecs.map((spec) => {
        const row = document.createElement("div");
        row.className = "bg-ribbon-row";

        const track = document.createElement("div");
        track.className = "bg-ribbon-track";

        const groupA = buildGroup(spec.cols);
        const groupB = buildGroup(spec.cols);

        track.append(groupA, groupB);
        row.appendChild(track);
        field.appendChild(row);

        return {
            row,
            track,
            groupA,
            speed: spec.speed,
            offset: 0,
            groupWidth: 0,
            rowLeft: 0,
            rowTop: 0,
            rowBottom: 0,
            wins: [],
        };
    });

    // Cache relative window boxes once per resize so hover detection causes zero layout thrashing per frame
    const measureGeometry = () => {
        tracks.forEach((item) => {
            const prevTransform = item.track.style.transform;
            item.track.style.transform = "translate3d(0px, 0, 0)";

            const rowRect = item.row.getBoundingClientRect();
            const trackRect = item.track.getBoundingClientRect();
            item.rowLeft = rowRect.left;
            item.rowTop = rowRect.top;
            item.rowBottom = rowRect.bottom;
            item.groupWidth = item.groupA.offsetWidth;

            if (item.speed > 0 && item.offset === 0) {
                item.offset = -item.groupWidth;
            }

            item.wins = Array.from(item.track.querySelectorAll(".bg-win")).map(
                (el) => {
                    const r = el.getBoundingClientRect();
                    return {
                        el,
                        left: r.left - trackRect.left,
                        right: r.right - trackRect.left,
                        top: r.top - rowRect.top,
                        bottom: r.bottom - rowRect.top,
                    };
                },
            );

            item.track.style.transform = prevTransform;
        });
    };

    const mouse = { x: -9999, y: -9999, active: false };
    let activeLitEl = null;

    window.addEventListener(
        "mousemove",
        (e) => {
            mouse.x = e.clientX;
            mouse.y = e.clientY;
            mouse.active = true;
        },
        { passive: true },
    );

    document.addEventListener("mouseleave", () => {
        mouse.active = false;
        if (activeLitEl) {
            activeLitEl.classList.remove("is-lit");
            activeLitEl = null;
        }
    });

    window.addEventListener("resize", measureGeometry);
    measureGeometry();

    const reduced = window.matchMedia(
        "(prefers-reduced-motion: reduce)",
    ).matches;
    let lastMs = performance.now();

    const tick = (nowMs) => {
        const dt = Math.min((nowMs - lastMs) / 1000, 0.05);
        lastMs = nowMs;

        let nextLitEl = null;

        for (let i = 0; i < tracks.length; i++) {
            const item = tracks[i];
            if (!reduced && item.groupWidth > 0) {
                item.offset += item.speed * dt;
                if (item.speed < 0 && item.offset <= -item.groupWidth) {
                    item.offset += item.groupWidth;
                } else if (item.speed > 0 && item.offset >= 0) {
                    item.offset -= item.groupWidth;
                }
                item.track.style.transform = `translate3d(${item.offset.toFixed(2)}px, 0, 0)`;
            }

            if (
                mouse.active &&
                mouse.y >= item.rowTop &&
                mouse.y <= item.rowBottom
            ) {
                const localX = mouse.x - item.rowLeft - item.offset;
                const localY = mouse.y - item.rowTop;

                for (let j = 0; j < item.wins.length; j++) {
                    const w = item.wins[j];
                    if (
                        localX >= w.left &&
                        localX <= w.right &&
                        localY >= w.top &&
                        localY <= w.bottom
                    ) {
                        nextLitEl = w.el;
                        break;
                    }
                }
            }
        }

        if (nextLitEl !== activeLitEl) {
            if (activeLitEl) activeLitEl.classList.remove("is-lit");
            if (nextLitEl) nextLitEl.classList.add("is-lit");
            activeLitEl = nextLitEl;
        }

        requestAnimationFrame(tick);
    };

    requestAnimationFrame(tick);
}

function initScrollReveals() {
  const blocks = document.querySelectorAll('.reveal-block');
  if (!blocks.length) return;

  if (!('IntersectionObserver' in window)) {
    blocks.forEach(b => b.classList.add('is-visible'));
    return;
  }

  const observer = new IntersectionObserver(entries => {
    entries.forEach(entry => {
      if (entry.isIntersecting) {
        entry.target.classList.add('is-visible');
        observer.unobserve(entry.target);
      }
    });
  }, { threshold: 0.12 });

  blocks.forEach(b => observer.observe(b));
}

function initTapeSimulator() {
  const stage = document.getElementById('stage');
  const track = document.getElementById('track');
  const counter = document.getElementById('viewport-counter');
  const widthLabel = document.getElementById('viewport-width');
  const cols = Array.from(document.querySelectorAll('.tape-column'));

  if (!stage || !track || cols.length === 0) return;

  function syncColumnWidths() {
    const innerW = Math.max(240, stage.clientWidth - 28);
    track.style.setProperty('--w-100', `${innerW}px`);
    track.style.setProperty('--w-66', `${Math.round(innerW * 0.66)}px`);
    track.style.setProperty('--w-50', `${Math.round(innerW * 0.50)}px`);
  }

  function startLoop() {
    if (Ribbon.rafId !== null) return;
    Ribbon.lastTime = performance.now();
    Ribbon.rafId = requestAnimationFrame(step);
  }

  function step(now) {
    const dt = Math.min((now - Ribbon.lastTime) / 1000, 0.05);
    Ribbon.lastTime = now;

    const res = solveSpring(
      Ribbon.currentX,
      Ribbon.velocity,
      Ribbon.targetX,
      Ribbon.stiffness,
      Ribbon.damping,
      Ribbon.mass,
      dt
    );

    Ribbon.currentX = res.pos;
    Ribbon.velocity = res.vel;
    track.style.transform = `translate3d(${-Ribbon.currentX}px, 0, 0)`;

    if (Ribbon.currentX === Ribbon.targetX && Ribbon.velocity === 0) {
      Ribbon.rafId = null;
      return;
    }

    Ribbon.rafId = requestAnimationFrame(step);
  }

  function setFocus(colIdx, rowIdx = Ribbon.activeRow, instant = false) {
    Ribbon.activeCol = Math.max(0, Math.min(cols.length - 1, colIdx));
    const targetCol = cols[Ribbon.activeCol];
    const colWins = Array.from(targetCol.querySelectorAll('.app-window'));
    Ribbon.activeRow = Math.max(0, Math.min(colWins.length - 1, rowIdx));

    cols.forEach((c, ci) => {
      c.querySelectorAll('.app-window').forEach((win, ri) => {
        const isActive = ci === Ribbon.activeCol && ri === Ribbon.activeRow;
        win.classList.toggle('active', isActive);
      });
    });

    const stageWidth = stage.clientWidth;
    const colLeft = targetCol.offsetLeft;
    const colWidth = targetCol.clientWidth;
    const maxScroll = Math.max(0, track.scrollWidth - stageWidth);

    let desiredX = colLeft - (stageWidth - colWidth) / 2;
    desiredX = Math.max(0, Math.min(maxScroll, desiredX));

    Ribbon.targetX = desiredX;
    if (instant) {
      Ribbon.currentX = desiredX;
      Ribbon.velocity = 0;
      track.style.transform = `translate3d(${-desiredX}px, 0, 0)`;
    } else {
      startLoop();
    }

    if (counter) {
      counter.textContent = colWins.length > 1
        ? `Col ${Ribbon.activeCol + 1} of ${cols.length} · Win ${Ribbon.activeRow + 1}/${colWins.length}`
        : `Col ${Ribbon.activeCol + 1} of ${cols.length}`;
    }

    if (widthLabel) {
      const match = Ribbon.presets.find(p => targetCol.classList.contains(p)) || 'col-medium';
      widthLabel.textContent = `Width: ${Ribbon.labels[match]}`;
    }
  }

  function moveInStack(stepDir) {
    const colWins = cols[Ribbon.activeCol].querySelectorAll('.app-window');
    if (colWins.length <= 1) return;
    const nextRow = (Ribbon.activeRow + stepDir + colWins.length) % colWins.length;
    setFocus(Ribbon.activeCol, nextRow);
  }

  function cyclePreset() {
    const current = cols[Ribbon.activeCol];
    const found = Ribbon.presets.findIndex(p => current.classList.contains(p));
    const nextPreset = Ribbon.presets[(found + 1) % Ribbon.presets.length];

    Ribbon.presets.forEach(p => current.classList.remove(p));
    current.classList.add(nextPreset);

    requestAnimationFrame(() => setFocus(Ribbon.activeCol, Ribbon.activeRow));
    setTimeout(() => setFocus(Ribbon.activeCol, Ribbon.activeRow), 230);
  }

  document.getElementById('btn-left')?.addEventListener('click', () => setFocus(Ribbon.activeCol - 1));
  document.getElementById('btn-right')?.addEventListener('click', () => setFocus(Ribbon.activeCol + 1));
  document.getElementById('btn-stack')?.addEventListener('click', () => moveInStack(1));
  document.getElementById('btn-preset')?.addEventListener('click', cyclePreset);

  cols.forEach((col, ci) => {
    col.querySelectorAll('.app-window').forEach((win, ri) => {
      win.addEventListener('click', () => setFocus(ci, ri));
    });
  });

  window.addEventListener('keydown', e => {
    if (document.body.classList.contains('is-intro-active')) return;
    if (e.ctrlKey || e.metaKey || e.altKey) return;
    if (e.target.closest('video, input, textarea, select, [contenteditable]')) return;

    const key = e.key.toLowerCase();
    if (key === 'h' || key === 'arrowleft') setFocus(Ribbon.activeCol - 1);
    else if (key === 'l' || key === 'arrowright') setFocus(Ribbon.activeCol + 1);
    else if (key === 'j') moveInStack(1);
    else if (key === 'k') moveInStack(-1);
    else if (key === 'd') cyclePreset();
  });

  window.addEventListener('resize', () => {
    syncColumnWidths();
    setFocus(Ribbon.activeCol, Ribbon.activeRow, true);
  });

  syncColumnWidths();
  setFocus(0, 0, true);
}

function initVideoPreview() {
  const video = document.getElementById('preview-video');
  const fallback = document.getElementById('video-fallback');
  if (!video) return;

  video.addEventListener('error', () => {
    video.classList.add('is-hidden');
    if (fallback) fallback.classList.remove('is-hidden');
  }, true);
}

async function initLatestRelease() {
  const heroBtn = document.getElementById('hero-download-btn');
  const heroLabel = document.getElementById('hero-download-label');
  const navBtn = document.getElementById('nav-download-btn');
  const versionTag = document.getElementById('nav-version-tag');
  const releaseMeta = document.getElementById('release-meta');
  const releaseLink = document.getElementById('video-release-link');

  try {
    const res = await fetch('https://api.github.com/repos/ewasion137/QuireTWM/releases/latest', {
      headers: { Accept: 'application/vnd.github+json' }
    });
    if (!res.ok) return;
    const data = await res.json();

    if (data.tag_name && versionTag) {
      versionTag.textContent = data.tag_name.replace(/^v/i, '');
    }
    if (data.html_url && releaseLink) {
      releaseLink.href = data.html_url;
    }

    const assets = Array.isArray(data.assets) ? data.assets : [];
    const preferred =
      assets.find(a => /\.exe$/i.test(a.name)) ||
      assets.find(a => /\.msi$/i.test(a.name)) ||
      assets.find(a => /\.zip$/i.test(a.name)) ||
      assets[0];

    if (preferred?.browser_download_url) {
      if (heroBtn) heroBtn.href = preferred.browser_download_url;
      if (navBtn) navBtn.href = preferred.browser_download_url;
      if (heroLabel && data.tag_name) {
        heroLabel.textContent = `Download ${data.tag_name}`;
      }
      if (releaseMeta) {
        const sizeMb = (preferred.size / (1024 * 1024)).toFixed(2);
        releaseMeta.textContent = `${preferred.name} · ${sizeMb} MB · MIT License`;
      }
    }
  } catch {
    // Keep static /releases/latest fallback URL when offline or rate-limited
  }
}

document.addEventListener('DOMContentLoaded', () => {
  initIntro();
  initBackgroundRibbons();
  initScrollReveals();
  initTapeSimulator();
  initVideoPreview();
  initLatestRelease();
});
