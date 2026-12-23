// Draws the launch pictures with headless Chromium: splash_icon.png (Android's own launch screen shows only its middle circle,
// 2/3 of the width), splash_name.png (the name under it) and boot.png (the engine's launch picture, same medal at the same size).
// Usage: node tools/brand/make_splash.cjs hero.png logo.png OUT_DIR   (hero.png from key_hero.py, logo.png from make_brand.cjs)
const { chromium } = require('playwright');
const fs = require('fs');
const [hero, logo, out] = process.argv.slice(2);
const data = (f, t) => `data:image/${t};base64,` + fs.readFileSync(f).toString('base64');
const HERO = data(hero, 'png'), LOGO = data(logo, logo.endsWith('webp') ? 'webp' : 'png');
const NIGHT = '#0d0a29'; // = boot_splash/bg_color and splash_screen/background_color

function star(r, n, inner) {
	const pts = [];
	for (let i = 0; i < n * 2; i++) { const a = Math.PI * i / n - Math.PI / 2, q = i % 2 ? r * inner : r; pts.push(`${(Math.cos(a) * q).toFixed(1)},${(Math.sin(a) * q).toFixed(1)}`); }
	return pts.join(' ');
}

// 768 wide, centre 0,0; the circle Android cuts has radius 384
const W = 1010, X = -481, Y = -545;
const medal = `<defs>
<linearGradient id="rim" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff3b0"/><stop offset=".45" stop-color="#ffc83a"/><stop offset="1" stop-color="#a9560a"/></linearGradient>
<linearGradient id="rim2" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="#ffe08a"/><stop offset="1" stop-color="#9a4d08"/></linearGradient>
<radialGradient id="sun" cy=".42"><stop offset="0" stop-color="#bff1ff"/><stop offset=".4" stop-color="#46b4ff"/><stop offset=".8" stop-color="#1c5fd2"/><stop offset="1" stop-color="#123a9a"/></radialGradient>
<radialGradient id="foot" cx=".5" cy=".3" r=".75"><stop offset=".62" stop-color="#0d0a29" stop-opacity="0"/><stop offset="1" stop-color="#0d0a29" stop-opacity=".85"/></radialGradient>
<clipPath id="in"><path d="M-300 0L-300 -384L300 -384L300 0L309 0A309 309 0 0 1 -309 0Z"/></clipPath></defs>
<polygon points="${star(378, 16, .93)}" fill="#3a1503"/><polygon points="${star(372, 16, .93)}" fill="url(#rim)"/>
<circle r="334" fill="#3a1503"/><circle r="328" fill="url(#rim2)"/><circle r="314" fill="#3a1503"/><circle r="309" fill="url(#sun)"/>
${Array.from({ length: 24 }, (_, i) => `<path d="M0 0L-15 -309L15 -309Z" transform="rotate(${i * 15})" fill="#fff" opacity=".10"/>`).join('')}
<polygon points="${star(262, 16, .86)}" fill="none" stroke="#ffe08a" stroke-opacity=".5" stroke-width="4"/>
${Array.from({ length: 16 }, (_, i) => `<circle cx="0" cy="-349" r="6.5" transform="rotate(${i * 22.5 + 11.25})" fill="#7ce8ff" stroke="#3a1503" stroke-width="3"/>`).join('')}
<g clip-path="url(#in)"><image href="${HERO}" x="${X}" y="${Y}" width="${W}" height="${W}" style="filter:contrast(1.08) saturate(1.2) brightness(1.08) drop-shadow(0 0 5px #14082e) drop-shadow(0 8px 14px #14082eaa)"/></g>
<circle r="309" fill="url(#foot)"/><path d="M-309 0A309 309 0 0 0 309 0" fill="none" stroke="#3a1503" stroke-width="5"/>`;

const icon = `<svg width="1152" height="1152" viewBox="-576 -576 1152 1152">${medal}</svg>`;
// the engine fits 1080 to the phone's width; Android's circle is 192dp of about 411dp
const K = 1080 * 192 / 411 / 768;
const boot = `<svg width="1080" height="1440" viewBox="-540 -720 1080 1440"><defs>
<radialGradient id="halo"><stop offset="0" stop-color="#5a3cc8" stop-opacity=".95"/><stop offset=".45" stop-color="#33218a" stop-opacity=".6"/><stop offset="1" stop-color="${NIGHT}" stop-opacity="0"/></radialGradient>
<radialGradient id="ray" gradientUnits="userSpaceOnUse" cx="0" cy="0" r="520"><stop offset=".25" stop-color="#b9a2ff" stop-opacity=".26"/><stop offset="1" stop-color="#b9a2ff" stop-opacity="0"/></radialGradient></defs>
<rect x="-540" y="-720" width="1080" height="1440" fill="${NIGHT}"/><circle r="535" fill="url(#halo)"/>
${Array.from({ length: 20 }, (_, i) => `<path d="M0 0L-42 -520L42 -520Z" transform="rotate(${i * 18})" fill="url(#ray)"/>`).join('')}
<g transform="scale(${K})">${medal}</g><image href="${LOGO}" x="-330" y="290" width="660"/></svg>`;

(async () => {
	const browser = await chromium.launch();
	const shot = async (file, html, w, h, opaque) => {
		const page = await browser.newPage({ viewport: { width: w, height: h } });
		await page.setContent(`<style>*{margin:0}body{background:transparent}svg,img{display:block}</style>${html}`);
		await page.waitForTimeout(300);
		await page.screenshot({ path: `${out}/${file}`, omitBackground: !opaque });
		await page.close();
	};
	await Promise.all([
		shot('splash_icon.png', icon, 1152, 1152),
		shot('splash_name.png', `<div style="width:800px;height:320px;display:flex;justify-content:center"><img src="${LOGO}" height="320"></div>`, 800, 320),
		shot('boot.png', boot, 1080, 1440, true),
	]);
	await browser.close();
})();
