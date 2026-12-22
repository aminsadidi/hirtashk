// Draws the game logo and every launcher/store icon with headless Chromium.
// Usage: node tools/brand/make_brand.cjs hero.png OUT_DIR   (hero.png comes from key_hero.py)
// wordmark.json: outlines of «هیرتاشک» shaped with Rubik Black (OFL).
const { chromium } = require('playwright');
const fs = require('fs');
const [hero, out] = process.argv.slice(2);
const HERO = 'data:image/png;base64,' + fs.readFileSync(hero).toString('base64');
const WORD = JSON.parse(fs.readFileSync(__dirname + '/wordmark.json')).join(' ');
const DARK = '#17083f', EDGE = '#1d6be0';

function logo() {
	const p = (fill, w, y) => `<path d="${WORD}" transform="translate(0 ${y})" fill="${fill}" stroke="${fill}" stroke-width="${w}" stroke-linejoin="round"/>`;
	let s = '';
	for (let y = 84; y >= 0; y -= 7) s += p(DARK, 290, y);
	for (let y = 62; y >= 0; y -= 6) s += p(EDGE, 105, y);
	return `<svg id="logo" width="1000" height="520"><defs><linearGradient id="g" gradientUnits="userSpaceOnUse" x1="0" y1="-760" x2="0" y2="230"><stop offset=".1" stop-color="#fff"/><stop offset=".5" stop-color="#ffe64a"/><stop offset=".95" stop-color="#ffb414"/></linearGradient></defs><g id="fit"><g transform="rotate(-4) skewX(-8)">${s}<path d="${WORD}" fill="url(#g)"/></g></g></svg>`;
}

function star(r, n, inner) {
	const pts = [];
	for (let i = 0; i < n * 2; i++) { const a = Math.PI * i / n - Math.PI / 2, q = i % 2 ? r * inner : r; pts.push(`${(Math.cos(a) * q).toFixed(1)},${(Math.sin(a) * q).toFixed(1)}`); }
	return pts.join(' ');
}

// canvas 432: launchers show about the middle 288
const background = `<svg class="full" viewBox="-216 -216 432 432"><defs><radialGradient id="bg" cy=".46"><stop offset="0" stop-color="#6a3fd6"/><stop offset=".6" stop-color="#4a27ae"/><stop offset="1" stop-color="#1a1160"/></radialGradient><radialGradient id="sun"><stop offset="0" stop-color="#c9f6ff"/><stop offset=".45" stop-color="#4cc0ff"/><stop offset=".85" stop-color="#1d6be0"/><stop offset="1" stop-color="#1746b8"/></radialGradient><linearGradient id="rim" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff3b0"/><stop offset=".5" stop-color="#ffc83a"/><stop offset="1" stop-color="#c96f0c"/></linearGradient><radialGradient id="glow"><stop offset=".6" stop-color="#e8ffff" stop-opacity=".5"/><stop offset="1" stop-color="#e8ffff" stop-opacity="0"/></radialGradient></defs>
<rect x="-216" y="-216" width="432" height="432" fill="url(#bg)"/>
${Array.from({ length: 16 }, (_, i) => `<path d="M0 0L-26 -330L26 -330Z" transform="translate(0 -22) rotate(${i * 22.5 + 11.25})" fill="#d9c2ff" opacity=".16"/>`).join('')}
<g transform="translate(0 -22)"><circle r="185" fill="url(#glow)"/><polygon points="${star(146, 12, .86)}" fill="#4a1c04"/><polygon points="${star(142, 12, .86)}" fill="url(#rim)"/><polygon points="${star(130, 12, .86)}" fill="#4a1c04"/><polygon points="${star(127, 12, .86)}" fill="url(#sun)"/><polygon points="${star(112, 12, .83)}" fill="none" stroke="#ffe08a" stroke-opacity=".6" stroke-width="2.5"/></g></svg>`;
const foreground = `<img class="hero" src="${HERO}">`;
const css = `*{margin:0}body{background:transparent}.box{position:relative;width:432px;height:432px;overflow:hidden}.full{position:absolute;inset:0;width:100%;height:100%}
.hero{position:absolute;width:466px;left:-7px;top:10px;filter:contrast(1.08) saturate(1.22) brightness(1.08) drop-shadow(0 0 2.5px #1b0d3c) drop-shadow(0 0 2px #1b0d3c) drop-shadow(0 5px 7px #1b0d3c99)}
.legacy{position:relative;width:300px;height:300px;overflow:hidden;border-radius:66px}.legacy .box{position:absolute;left:-66px;top:-66px}
.rim{position:absolute;inset:0;border-radius:66px;box-shadow:inset 0 0 0 7px #ffd35c,inset 0 0 0 10px #7c3206,inset 0 -46px 46px #1a0d3a80}`;

(async () => {
	const browser = await chromium.launch();
	const shot = async (file, html, w, h, size, opaque) => {
		const page = await browser.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: size / w });
		await page.setContent(`<style>${css}</style>${html}`);
		await page.evaluate(() => {
			const g = document.getElementById('fit');
			if (!g) return;
			const b = g.getBBox({ stroke: true }), m = 190, k = Math.min(1000 / (b.width + 2 * m), 520 / (b.height + 2 * m));
			g.setAttribute('transform', `translate(500 260) scale(${k}) translate(${-b.x - b.width / 2} ${-b.y - b.height / 2})`);
		});
		await page.waitForTimeout(150);
		await page.screenshot({ path: `${out}/${file}`, omitBackground: !opaque });
		await page.close();
	};
	const legacy = `<div class="legacy"><div class="box">${background}${foreground}</div><div class="rim"></div></div>`;
	await Promise.all([
		shot('logo.png', logo(), 1000, 520, 1000),
		shot('icon_foreground.png', `<div class="box">${foreground}</div>`, 432, 432, 432),
		shot('icon_background.png', `<div class="box">${background}</div>`, 432, 432, 432, true),
		shot('icon.png', legacy, 300, 300, 512),
		// stores round the corners themselves
		shot('icon_store.png', legacy.replace('class="legacy"', 'class="legacy" style="border-radius:0"').replace('class="rim"', 'class="rim" style="border-radius:0"'), 300, 300, 512, true),
	]);
	await browser.close();
})();
