// Prueba tools/web/CloudSaveManager.js: modo local y Firebase con un servidor de mentira.   node tests/cloud_node.js
const fs = require('fs'), path = require('path'), assert = require('assert');
const source = fs.readFileSync(path.join(__dirname, '../tools/web/CloudSaveManager.js'), 'utf8');
const storage = () => { const kept = new Map(); return { getItem: (k) => (kept.has(k) ? kept.get(k) : null), setItem: (k, v) => kept.set(k, String(v)), removeItem: (k) => kept.delete(k) }; };
const load = (code, local, fetcher) => { const module = { exports: {} }; new Function('module', 'localStorage', 'fetch', code)(module, local, fetcher); return module.exports.CloudSaveManager; };
let good = 0;
const check = (ok, what) => { assert(ok, what); good++; console.log('  OK    ' + what); };
(async () => {
	const disk = storage();
	let cloud = load(source, disk);
	check(cloud.provider === 'local', 'sin apiKey, modo local');
	check((await cloud.run('register', { email: 'malo', password: '123456' })).message === 'Ese correo no es válido', 'correo inválido');
	check((await cloud.run('register', { email: 'ana@x.es', password: '123' })).message.includes('6 caracteres'), 'contraseña corta');
	const ana = await cloud.run('register', { email: ' Ana@X.es ', password: 'secreto1' });
	check(ana.ok && ana.email === 'ana@x.es', 'registro');
	check(!JSON.stringify(disk.getItem('velo.nube')).includes('secreto1'), 'la contraseña no se guarda en claro');
	check((await cloud.run('register', { email: 'ana@x.es', password: 'otra123' })).message === 'Ese correo ya está registrado', 'correo repetido');
	check((await cloud.run('pull')).found === false, 'cuenta nueva sin partida');
	const first = await cloud.run('push', { doc: { a: 1 }, version: '' });
	check(first.ok, 'primer guardado');
	check((await cloud.run('push', { doc: { a: 2 }, version: 'vieja' })).code === 'CONFLICT', 'no pisa una versión más nueva');
	cloud = load(source, disk);
	check(cloud.session().uid === ana.uid && (await cloud.run('pull')).doc.a === 1, 'la sesión y la partida siguen al recargar');
	await cloud.run('logout');
	check((await cloud.run('pull')).code === 'SESSION' && (await cloud.run('login', { email: 'ana@x.es', password: 'nones' })).message === 'Contraseña incorrecta', 'contraseña incorrecta');
	check((await cloud.run('login', { email: 'ana@x.es', password: 'secreto1' })).uid === ana.uid, 'y entra con la buena');

	// Firebase de mentira.
	const docs = {}, calls = []; let online = true, serial = 0;
	const answer = (status, body) => ({ status, json: async () => body });
	const server = async (url, options = {}) => {
		if (!online) throw new TypeError('sin red');
		calls.push(url);
		const body = options.body && options.body[0] === '{' ? JSON.parse(options.body) : null;
		if (url.includes('accounts:signUp')) return body.email === 'ya@x.es' ? answer(400, { error: { message: 'EMAIL_EXISTS' } }) : answer(200, { localId: 'U1', email: body.email, idToken: 'T', refreshToken: 'R', expiresIn: '30' });
		if (url.includes('signInWithPassword')) return answer(400, { error: { message: 'INVALID_LOGIN_CREDENTIALS' } });
		if (url.includes('securetoken')) return answer(200, { user_id: 'U1', id_token: 'T2', refresh_token: 'R2', expires_in: '3600' });
		if (options.headers.Authorization !== 'Bearer T2') return answer(401, {});
		const now = docs.U1, wanted = new URL(url).searchParams;
		if (options.method !== 'PATCH') return now ? answer(200, now) : answer(404, {});
		if (now ? wanted.get('currentDocument.updateTime') !== now.updateTime : wanted.get('currentDocument.exists') !== 'false') return answer(400, { error: { status: 'FAILED_PRECONDITION' } });
		docs.U1 = { fields: body.fields, updateTime: '2026-01-01T00:00:0' + ++serial + 'Z' };
		return answer(200, docs.U1);
	};
	const live = source.replace("apiKey: ''", "apiKey: 'K'").replace("projectId: ''", "projectId: 'P'");
	const fire = load(live, storage(), server);
	check(fire.provider === 'firebase', 'con apiKey, Firebase');
	check((await fire.run('register', { email: 'ya@x.es', password: '123456' })).message === 'Ese correo ya está registrado', 'error de Firebase traducido');
	check((await fire.run('register', { email: 'b@x.es', password: '123456' })).uid === 'U1', 'registro en Firebase');
	const doc = { n: 5, f: 1.5, s: 'ñ', b: true, z: null, list: [1, [2, 3], { x: [] }], deep: { 'a.b': { c: [{}] } } };
	const pushed = await fire.run('push', { doc, version: '' });
	check(pushed.ok && calls.some((u) => u.includes('securetoken')), 'guarda, y renueva el permiso caducado');
	assert.deepStrictEqual((await fire.run('pull')).doc, doc); check(true, 'el documento vuelve idéntico');
	check((await fire.run('push', { doc, version: '' })).code === 'CONFLICT', 'conflicto entre aparatos');
	online = false;
	check((await fire.run('push', { doc, version: pushed.version })).message === 'Sin conexión, cargando guardado local', 'sin conexión');
	console.log(good + ' OK');
})().catch((e) => { console.log('FALLA ' + e.message); process.exit(1); });
