// ¿Llega el sonido al altavoz en la web?   node tools/test/sound.js [carpeta]
// Mide lo que entra en la salida del navegador, no lo que el juego cree que suena: los efectos estuvieron mudos sin que nada fallara.
const { chromium } = require('playwright'), http = require('http'), fs = require('fs'), path = require('path');
const dir = process.argv[2] || path.join(__dirname, '../../../velo'), PORT = 8640;
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.png': 'image/png', '.mp3': 'audio/mpeg' };
http.createServer((ask, reply) => {
	const file = path.join(dir, ask.url.split('?')[0].replace(/\/$/, '/index.html'));
	if (!fs.existsSync(file)) { reply.writeHead(404); return reply.end(); }
	reply.writeHead(200, { 'content-type': types[path.extname(file)] || 'application/octet-stream' });
	reply.end(file.endsWith('index.html') ? fs.readFileSync(file, 'utf8').replace('"args":[]', '"args":["--","--touch","--no-save","--hub"]') : fs.readFileSync(file));
}).listen(PORT);
(async () => {
	const browser = await chromium.launch({ args: ['--autoplay-policy=no-user-gesture-required', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
	const page = await browser.newPage();
	await page.addInitScript(() => {
		window.peaks = {};
		const connect = AudioNode.prototype.connect;
		AudioNode.prototype.connect = function (target, ...rest) {
			if (target === this.context.destination) {
				const name = this.constructor.name, ear = this.context.createAnalyser(), data = new Float32Array(ear.fftSize);
				connect.call(this, ear);
				setInterval(() => { ear.getFloatTimeDomainData(data); peaks[name] = Math.max(peaks[name] || 0, ...data.map(Math.abs)); }, 40);
			}
			return connect.call(this, target, ...rest);
		};
	});
	await page.goto(`http://localhost:${PORT}/`);
	await page.waitForTimeout(18000);
	const peaks = await page.evaluate(() => peaks);
	const heard = (name) => (peaks[name] || 0) > 0.01, ok = heard('DynamicsCompressorNode') && heard('GainNode');
	console.log(ok ? 'OK     efectos y música llegan al altavoz' : 'FALLA  no llega sonido al altavoz', JSON.stringify(peaks));
	process.exit(ok ? 0 : 1);
})();
