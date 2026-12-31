#!/usr/bin/env python3
"""Make the Godot web shell phone-safe: viewport, no scroll/zoom, loading bar, audio unlock."""
from pathlib import Path
import sys

path = Path(sys.argv[1])
html = path.read_text(encoding="utf-8")

html = html.replace(
    '<meta name="viewport" content="width=device-width, user-scalable=no, initial-scale=1.0">',
    '<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no, viewport-fit=cover">',
)
html = html.replace(
    "<title>Cinderborn</title>",
    "<title>Cinderborn</title>\n"
    '\t\t<meta name="apple-mobile-web-app-capable" content="yes">\n'
    '\t\t<meta name="mobile-web-app-capable" content="yes">',
)

css = """
html, body {
	position: fixed;
	inset: 0;
	width: 100%;
	height: 100%;
	height: 100dvh;
	overflow: hidden;
	overscroll-behavior: none;
	touch-action: none;
	background: #12100e;
}
#canvas { touch-action: none; }
#status-splash {
	display: none !important;
}
#status::before {
	content: "Cinderborn";
	font: 42px Georgia, serif;
	color: #f2e6cc;
	letter-spacing: 0.02em;
}
#status-progress {
	position: static;
	display: block;
	width: min(72vw, 420px);
	height: 16px;
	margin: 28px auto 0;
	accent-color: #d7a15a;
}
#load-label {
	margin: 14px 16px 0;
	text-align: center;
	font: 16px sans-serif;
	color: #e8d7b0;
}
"""
if "overscroll-behavior: none" not in html:
    html = html.replace("</style>", css + "\n\t\t</style>")

if 'id="load-label"' not in html:
    html = html.replace(
        '<progress id="status-progress"></progress>',
        '<progress id="status-progress"></progress>\n\t\t\t<div id="load-label">Loading Cinderborn…</div>',
    )

boot = """
		<script>
		(function () {
			const block = (e) => { e.preventDefault(); };
			document.addEventListener('gesturestart', block, { passive: false });
			document.addEventListener('touchmove', block, { passive: false });
			document.addEventListener('dblclick', block, { passive: false });
			window.addEventListener('scroll', () => window.scrollTo(0, 0));
			let askedFullscreen = false;
			const typingNow = () => {
				const active = document.activeElement;
				return !!(active && (active.tagName === 'INPUT' || active.tagName === 'TEXTAREA' || active.isContentEditable));
			};
			const unlock = () => {
				const canvas = document.getElementById('canvas');
				// Keep the canvas focused for play, but do not steal keys from the name field.
				if (canvas && !typingNow()) canvas.focus();
				const AC = window.AudioContext || window.webkitAudioContext;
				if (AC) {
					try {
						if (!window.__cinderAudio) window.__cinderAudio = new AC();
						const ctx = window.__cinderAudio;
						// iOS Safari unlocks only when resume and a buffer start
						// both happen inside the gesture. A later then() is too late.
						const kick = () => {
							const buf = ctx.createBuffer(1, 1, 22050);
							const src = ctx.createBufferSource();
							src.buffer = buf;
							src.connect(ctx.destination);
							src.start(0);
						};
						if (ctx.state === 'suspended') {
							const resumed = ctx.resume();
							if (resumed && resumed.catch) resumed.catch(() => {});
						}
						kick();
					} catch (err) {}
				}
				if (askedFullscreen) return;
				askedFullscreen = true;
				const root = document.documentElement;
				if (root.requestFullscreen && !document.fullscreenElement) {
					root.requestFullscreen().catch(() => {});
				} else if (root.webkitRequestFullscreen && !document.webkitFullscreenElement) {
					root.webkitRequestFullscreen();
				}
			};
			window.__cinderUnlock = unlock;
			window.addEventListener('pointerdown', unlock, { passive: true });
			window.addEventListener('touchstart', unlock, { passive: true });
			window.addEventListener('touchend', unlock, { passive: true });
			window.addEventListener('keydown', unlock, { passive: true });
			// Headless WebKit and some iOS starts reject audio before a gesture.
			// Keep that engine rejection from surfacing as a page error.
			window.addEventListener('unhandledrejection', (event) => {
				const reason = event.reason;
				const msg = String(reason && (reason.message || reason) || '');
				if (msg.includes('Failed to start the audio device')) event.preventDefault();
			});
			const label = document.getElementById('load-label');
			const bar = document.getElementById('status-progress');
			if (bar && label) {
				const paint = () => {
					if (!document.getElementById('load-label')) return;
					// An unset <progress> reports max 1. Wait until Godot assigns the download total.
					if (bar.max > 1 && bar.value >= 0) {
						const pct = Math.max(0, Math.min(100, Math.round((bar.value / bar.max) * 100)));
						label.textContent = 'Loading Cinderborn… ' + pct + '%';
					} else {
						label.textContent = 'Loading Cinderborn…';
					}
				};
				// Godot writes progress onto the element properties, which does not
				// always mutate attributes. Poll so the percentage keeps moving.
				const obs = new MutationObserver(paint);
				obs.observe(bar, { attributes: true });
				const timer = setInterval(() => {
					if (!document.getElementById('status')) {
						clearInterval(timer);
						obs.disconnect();
						return;
					}
					paint();
				}, 200);
				paint();
			}
		})();
		</script>
"""
if "window.__cinderUnlock" not in html:
    html = html.replace("</body>", boot + "\n\t</body>")

path.write_text(html, encoding="utf-8")
print("patched", path)
