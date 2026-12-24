// Lays out the launch screen from our own painting with headless Chromium: launch.png (the picture alone, for the moving screen in
// the game) and boot.png (the same with the logo and an empty bar: the engine's very first frame, so the two meet without a jump).
// Usage: node tools/brand/make_launch.cjs heroes.png logo.webp OUT_DIR   (heroes.png: Drive hirtashk-art, big_all_heroes_v01.png)
const { chromium } = require('playwright');
const fs = require('fs');
const [heroes, logo, out] = process.argv.slice(2);
const uri = (f) => `data:image/${f.split('.').pop()};base64,` + fs.readFileSync(f).toString('base64');
const W = 1080, H = 2400, NIGHT = '#0d0a29'; // a 9:16 phone sees y 240..2160
const TOP = 455, WIDE = 1250; // the painting is 2:3; sky goes on above it and night below
const layer = (style) => `<div style="position:absolute;inset:0;${style}"></div>`;
const picture = `
${layer('background:linear-gradient(#0f1a5c 0,#1a4a96 13%,#3f93ad 21%,#6fb0a8 27%,#c9b98a 60%)')}
<img src="${uri(heroes)}" style="position:absolute;left:${(W - WIDE) / 2 - 4}px;top:${TOP}px;width:${WIDE}px;filter:saturate(1.28) contrast(1.1);-webkit-mask-image:linear-gradient(transparent 0,#000 9%)">
${layer('background:radial-gradient(760px 620px at 540px 1130px,#fff0b066 0,transparent 75%);mix-blend-mode:screen')}
${layer(`background:linear-gradient(#0b0f4a99 0,#0b0f4a33 16%,transparent 26%)`)}
${layer(`background:radial-gradient(1000px 1500px at 540px 1250px,transparent 58%,#1a0b4a99 100%)`)}
${layer(`background:linear-gradient(transparent 72%,#170d47b0 82%,${NIGHT}f2 89%,${NIGHT} 95%)`)}`;
// same places as in launch_screen.gd: shares of the 1080x1920 middle
const name = `<img src="${uri(logo)}" style="position:absolute;left:170px;top:268px;width:740px">`;

(async () => {
	const browser = await chromium.launch();
	const shot = async (file, html, scale) => {
		const page = await browser.newPage({ viewport: { width: W, height: H }, deviceScaleFactor: scale });
		await page.setContent(`<style>*{margin:0}body{width:${W}px;height:${H}px;overflow:hidden;position:relative;background:${NIGHT}}</style>${html}`);
		await page.waitForTimeout(400);
		await page.screenshot({ path: `${out}/${file}` });
		await page.close();
	};
	await shot('launch.png', picture, 1);
	await shot('boot.png', picture + name, 720 / W);
	await browser.close();
})();
