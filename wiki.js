function initCopyButtons() {
    document.querySelectorAll("pre").forEach((pre) => {
        const wrap = document.createElement("div");
        wrap.className = "pre-wrap";
        pre.parentNode.insertBefore(wrap, pre);
        wrap.appendChild(pre);

        const btn = document.createElement("button");
        btn.type = "button";
        btn.className = "copy-code-btn";
        btn.textContent = "Copy";

        btn.addEventListener("click", () => {
            const code =
                pre.querySelector("code")?.textContent || pre.textContent;
            navigator.clipboard.writeText(code).then(() => {
                btn.textContent = "Copied";
                setTimeout(() => {
                    btn.textContent = "Copy";
                }, 1200);
            });
        });

        wrap.appendChild(btn);
    });
}

function initScrollSpy() {
    const sections = Array.from(document.querySelectorAll(".wiki-section"));
    const links = Array.from(document.querySelectorAll(".side-link"));
    if (!sections.length || !links.length) return;

    const setActive = (id) => {
        links.forEach((link) => {
            link.classList.toggle(
                "is-active",
                link.getAttribute("href") === `#${id}`,
            );
        });
    };

    const observer = new IntersectionObserver(
        (entries) => {
            const visible = entries.find((e) => e.isIntersecting);
            if (visible) setActive(visible.target.id);
        },
        { rootMargin: "-80px 0px -65% 0px", threshold: 0.01 },
    );

    sections.forEach((sec) => observer.observe(sec));
}

function initSearchFilter() {
    const input = document.getElementById("wiki-search");
    if (!input) return;

    const sections = Array.from(document.querySelectorAll(".wiki-section"));
    const links = Array.from(document.querySelectorAll(".side-link"));

    window.addEventListener("keydown", (e) => {
        if (e.key === "/" && !e.target.closest("input, textarea")) {
            e.preventDefault();
            input.focus();
        } else if (e.key === "Escape" && document.activeElement === input) {
            input.value = "";
            input.dispatchEvent(new Event("input"));
            input.blur();
        }
    });

    input.addEventListener("input", () => {
        const q = input.value.trim().toLowerCase();

        sections.forEach((sec) => {
            const rows = Array.from(sec.querySelectorAll("tbody tr"));
            if (!q) {
                sec.classList.remove("is-hidden");
                rows.forEach((r) => r.classList.remove("is-dimmed"));
                return;
            }

            const secMatch = sec.textContent.toLowerCase().includes(q);
            sec.classList.toggle("is-hidden", !secMatch);

            if (secMatch && rows.length) {
                const anyRowMatch = rows.some((r) =>
                    r.textContent.toLowerCase().includes(q),
                );
                rows.forEach((r) => {
                    const match =
                        !anyRowMatch || r.textContent.toLowerCase().includes(q);
                    r.classList.toggle("is-dimmed", !match);
                });
            }
        });

        links.forEach((link) => {
            if (!q) {
                link.classList.remove("is-hidden");
                return;
            }
            const targetId = link.getAttribute("href")?.slice(1);
            const targetSec = targetId
                ? document.getElementById(targetId)
                : null;
            const visible =
                targetSec && !targetSec.classList.contains("is-hidden");
            link.classList.toggle("is-hidden", !visible);
        });
    });
}

document.addEventListener("DOMContentLoaded", () => {
    initCopyButtons();
    initScrollSpy();
    initSearchFilter();
});
