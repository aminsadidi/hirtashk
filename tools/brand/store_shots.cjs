// The store page picture 8-sahne-bazi (slide 1_battle; 1080x1920) from real game screens. Pictures 1-7 were composed from the same paintings and cards.
// Usage: node tools/brand/store_shots.cjs RAW_DIR OUT_DIR   (RAW_DIR holds the 720x1600 screenshots named below)
const { chromium } = require('playwright');
const fs = require('fs');
const root = __dirname + '/../../assets/';
const [raw, out] = process.argv.slice(2);
const uri = (f) => `data:image/${f.split('.').pop().replace('jpg', 'jpeg')};base64,` + fs.readFileSync(f).toString('base64');
const font = 'data:font/ttf;base64,' + fs.readFileSync(root + 'fonts/lalezar/Lalezar-Regular.ttf').toString('base64');
// [output, screenshot, headline, second line, painting, painting css]
const SLIDES = [
	['1_battle', 'battle', 'سه سنگر، شش نوبت', 'هر دو هم‌زمان و پنهانی کارت می‌گذارید', 'art/prologue/hirtashk_fg.webp', 'right:-190px;bottom:-60px;width:700px'],
	['2_story', 'story', 'نام‌ها را پس بگیر', 'چهار فصل و ۲۸ خوان', null, ''],
	['3_cards', 'cards', 'پهلوانانِ ایران در دست تو', '۳۹ کارت، سه دسته‌ی جدا', 'art/cards/arash_fg.webp', 'left:-170px;bottom:-60px;width:620px'],
	['4_league', 'league', 'هر ماه یک لیگ تازه', 'از رده‌ی سفالی تا سیمرغ', 'art/cards/simorgh_fg.webp', 'right:-190px;bottom:-60px;width:640px;-webkit-mask-image:linear-gradient(90deg,transparent,#000 12%)'],
	['5_tales', 'tales', 'هر شب، ادامه‌ی یک قصه', 'سه قصه‌ی نقاشی‌شده از شاهنامه', null, ''],
	['6_book', 'book', 'با هر برد، نامی زنده می‌شود', 'دفتر یاد پهلوانان', 'art/cards/kaveh_fg.webp', 'left:-190px;bottom:-60px;width:620px'],
];
const css = `@font-face{font-family:L;src:url(${font})}*{margin:0;box-sizing:border-box}
body{overflow:hidden}.page{width:1080px;height:1920px;overflow:hidden;position:relative;font-family:L;background:radial-gradient(circle at 50% 38%,#6a3fd6,#3a1f96 45%,#120a3c 100%)}
.rays{position:absolute;inset:-400px;background:repeating-conic-gradient(from 4deg at 50% 45%,#ffffff12 0 8deg,transparent 8deg 22deg)}
h1,h2{direction:rtl}h1{position:absolute;top:70px;left:0;right:0;text-align:center;font-weight:400;font-size:104px;line-height:1.15;color:#ffd75e;paint-order:stroke;-webkit-text-stroke:16px #1a0b45;text-shadow:0 8px 0 #1a0b45}
h2{position:absolute;top:214px;left:0;right:0;text-align:center;font-weight:400;font-size:50px;color:#fff;paint-order:stroke;-webkit-text-stroke:10px #1a0b45}
.phone{position:absolute;top:330px;left:178px;width:724px;border-radius:52px;border:10px solid #ffc94d;box-shadow:0 0 0 5px #5a2a06,0 30px 80px #000a;overflow:hidden}
.phone img{width:100%;display:block}.hero{position:absolute;filter:drop-shadow(0 0 6px #160838) drop-shadow(0 14px 26px #000a)}`;
(async () => {
	const browser = await chromium.launch();
	const page = await browser.newPage({ viewport: { width: 1080, height: 1920 } });
	for (const [name, shot, h1, h2, art, place] of SLIDES) {
		await page.setContent(`<style>${css}</style><div class="page"><div class="rays"></div><h1>${h1}</h1><h2>${h2}</h2><div class="phone"><img src="${uri(`${raw}/${shot}.png`)}"></div>${art ? `<img class="hero" style="${place}" src="${uri(root + art)}">` : ''}</div>`);
		await page.evaluate(() => document.fonts.ready);
		await page.screenshot({ path: `${out}/${name}.jpg`, type: 'jpeg', quality: 90 });
	}
	await browser.close();
})();
