// Cuentas y guardado en la nube de Velo de Éter. No sabe nada del juego: guarda y devuelve un documento por usuario.
// Lo inserta tools/web/build_web.py en la página; autoload/cloud_save.gd habla con window.CloudSave.
//
// PARA ACTIVAR LA NUBE: pega aquí los datos de tu proyecto de Firebase (Configuración del proyecto → Tus apps → Web).
// La apiKey web de Firebase no es secreta: lo que protege los datos son las reglas de tools/web/firestore.rules.
// Mientras apiKey esté vacía funciona en modo local: las cuentas viven solo en este navegador.
const firebaseConfig = {
	apiKey: '',
	authDomain: '',
	projectId: '',
	appId: '',
};

const CloudSaveManager = (() => {
	const SESSION = 'velo.sesion', MOCK = 'velo.nube';
	const FIREBASE_SDK = 'https://www.gstatic.com/firebasejs/10.12.2/';
	const TIMEOUT = 12000;

	// --- Errores: el resto del código solo lanza códigos; aquí se vuelven frases. -----------------------------------
	const MESSAGES = {
		EMAIL_EXISTS: 'Ese correo ya está registrado', EMAIL_NOT_FOUND: 'No hay ninguna cuenta con ese correo', INVALID_PASSWORD: 'Contraseña incorrecta',
		INVALID_LOGIN_CREDENTIALS: 'Correo o contraseña incorrecta', INVALID_EMAIL: 'Ese correo no es válido', MISSING_PASSWORD: 'Escribe tu contraseña',
		WEAK_PASSWORD: 'La contraseña necesita al menos 6 caracteres', USER_DISABLED: 'Esa cuenta está desactivada', TOO_MANY_ATTEMPTS_TRY_LATER: 'Demasiados intentos. Espera unos minutos',
		OFFLINE: 'Sin conexión, cargando guardado local', SESSION: 'Tu sesión caducó: vuelve a entrar', DENIED: 'La nube rechazó el guardado', CONFLICT: 'Hay una partida más nueva en la nube',
		CANCELLED: 'Entrada con Google cancelada', NO_GOOGLE: 'Google estará disponible cuando se conecte la nube', NO_RESET: 'En modo local no se puede enviar el correo: crea otra cuenta',
	};
	class CloudError extends Error { constructor(code) { super(code); this.code = code; } }
	const fail = (code) => { throw new CloudError(code); };

	const store = {
		read: (key, fallback) => { try { return JSON.parse(localStorage.getItem(key)) ?? fallback; } catch (e) { return fallback; } },
		write: (key, value) => { try { value === null ? localStorage.removeItem(key) : localStorage.setItem(key, JSON.stringify(value)); } catch (e) { /* modo privado o sin espacio */ } },
	};
	const hex = (bytes) => Array.from(new Uint8Array(bytes), (n) => n.toString(16).padStart(2, '0')).join('');
	const checkEmail = (email) => { const clean = String(email || '').trim().toLowerCase(); return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(clean) ? clean : fail('INVALID_EMAIL'); };
	const checkPassword = (password) => (String(password || '').length >= 6 ? String(password) : fail('WEAK_PASSWORD'));

	// --- Proveedor local: mismo contrato que Firebase, en localStorage. ---------------------------------------------
	const localProvider = {
		name: 'local',
		async _hash(password, salt) {
			const key = await crypto.subtle.importKey('raw', new TextEncoder().encode(password), 'PBKDF2', false, ['deriveBits']);
			return hex(await crypto.subtle.deriveBits({ name: 'PBKDF2', hash: 'SHA-256', salt: new TextEncoder().encode(salt), iterations: 60000 }, key, 256));
		},
		async register(email, password) {
			const data = store.read(MOCK, { accounts: {}, docs: {} });
			if (Object.hasOwn(data.accounts, email)) fail('EMAIL_EXISTS');
			const salt = hex(crypto.getRandomValues(new Uint8Array(16)));
			const uid = 'local' + hex(crypto.getRandomValues(new Uint8Array(12)));
			data.accounts[email] = { uid, salt, hash: await this._hash(password, salt) };
			store.write(MOCK, data);
			return { uid, email };
		},
		async login(email, password) {
			const accounts = store.read(MOCK, { accounts: {}, docs: {} }).accounts;
			if (!Object.hasOwn(accounts, email)) fail('EMAIL_NOT_FOUND');
			if (await this._hash(password, accounts[email].salt) !== accounts[email].hash) fail('INVALID_PASSWORD');
			return { uid: accounts[email].uid, email };
		},
		async google() { fail('NO_GOOGLE'); },
		async reset() { fail('NO_RESET'); },
		async pull(session) { return store.read(MOCK, { docs: {} }).docs[session.uid] || null; },
		async push(session, doc, version) {
			const data = store.read(MOCK, { accounts: {}, docs: {} });
			const now = data.docs[session.uid];
			if ((now ? now.version : '') !== version) fail('CONFLICT');
			const next = { doc, version: String(Date.now()) + hex(crypto.getRandomValues(new Uint8Array(3))) };
			data.docs[session.uid] = next;
			store.write(MOCK, data);
			return next.version;
		},
	};

	// --- Firebase por su API REST: Auth + Firestore sin descargar el SDK (el juego ya pesa bastante). ----------------
	const request = async (url, options = {}) => {
		const stop = new AbortController();
		const timer = setTimeout(() => stop.abort(), TIMEOUT);
		let answer;
		try { answer = await fetch(url, { ...options, signal: stop.signal }); } catch (e) { fail('OFFLINE'); } finally { clearTimeout(timer); }
		const body = await answer.json().catch(() => ({}));
		return { status: answer.status, body };
	};
	// JSON <-> valores tipados de Firestore. Una lista dentro de otra no está permitida: va envuelta en { _lista }.
	const encode = (value, inList = false) => {
		if (value === null || value === undefined) return { nullValue: null };
		if (typeof value === 'boolean') return { booleanValue: value };
		if (typeof value === 'number') return Number.isSafeInteger(value) ? { integerValue: String(value) } : { doubleValue: value };
		if (typeof value === 'string') return { stringValue: value };
		if (Array.isArray(value)) return inList ? { mapValue: { fields: { _lista: encode(value) } } } : { arrayValue: { values: value.map((entry) => encode(entry, true)) } };
		return { mapValue: { fields: Object.fromEntries(Object.entries(value).map(([key, entry]) => [key, encode(entry)])) } };
	};
	const decode = (value) => {
		if ('integerValue' in value) return Number(value.integerValue);
		if ('doubleValue' in value) return Number(value.doubleValue);
		if ('arrayValue' in value) return (value.arrayValue.values || []).map(decode);
		if ('mapValue' in value) {
			const out = Object.fromEntries(Object.entries(value.mapValue.fields || {}).map(([key, entry]) => [key, decode(entry)]));
			return Array.isArray(out._lista) && Object.keys(out).length === 1 ? out._lista : out;
		}
		return value.stringValue ?? value.booleanValue ?? value.timestampValue ?? null;
	};
	const firebaseProvider = {
		name: 'firebase',
		_session: (body, email) => ({ uid: body.localId || body.user_id, email: body.email || email, token: body.idToken || body.id_token, refresh: body.refreshToken || body.refresh_token, until: Date.now() + (Number(body.expiresIn || body.expires_in) - 60) * 1000 }),
		async _auth(action, payload) {
			const { status, body } = await request(`https://identitytoolkit.googleapis.com/v1/accounts:${action}?key=${firebaseConfig.apiKey}`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(payload) });
			if (status !== 200) fail(String(body.error && body.error.message || 'OFFLINE').split(' ')[0]);
			return body;
		},
		async register(email, password) { return this._session(await this._auth('signUp', { email, password, returnSecureToken: true }), email); },
		async login(email, password) { return this._session(await this._auth('signInWithPassword', { email, password, returnSecureToken: true }), email); },
		async reset(email) { await this._auth('sendOobCode', { requestType: 'PASSWORD_RESET', email }); },
		// Solo aquí hace falta el SDK oficial: abre la ventana de Google. Se descarga al pulsar el botón.
		async google() {
			let user;
			try {
				const [{ initializeApp, getApps }, auth] = await Promise.all([import(FIREBASE_SDK + 'firebase-app.js'), import(FIREBASE_SDK + 'firebase-auth.js')]);
				const app = getApps()[0] || initializeApp(firebaseConfig);
				user = (await auth.signInWithPopup(auth.getAuth(app), new auth.GoogleAuthProvider())).user;
			} catch (e) { fail(/popup|cancel/.test(e.code || '') ? 'CANCELLED' : 'OFFLINE'); }
			return { uid: user.uid, email: user.email, token: await user.getIdToken(), refresh: user.refreshToken, until: Date.now() + 3300000 };
		},
		async _token(session) {
			if (session.until > Date.now()) return session.token;
			const { status, body } = await request(`https://securetoken.googleapis.com/v1/token?key=${firebaseConfig.apiKey}`, { method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded' }, body: 'grant_type=refresh_token&refresh_token=' + encodeURIComponent(session.refresh) });
			if (status !== 200) fail('SESSION');
			Object.assign(session, this._session(body, session.email));
			if (current && current.uid === session.uid) store.write(SESSION, session);
			return session.token;
		},
		_url: (session) => `https://firestore.googleapis.com/v1/projects/${firebaseConfig.projectId}/databases/(default)/documents/users/${session.uid}`,
		_check(status, body) {
			if (status === 200) return;
			const kind = body.error && body.error.status;
			if (status === 409 || status === 412 || kind === 'FAILED_PRECONDITION' || kind === 'ALREADY_EXISTS') fail('CONFLICT');
			fail(status === 401 ? 'SESSION' : status === 403 ? 'DENIED' : 'OFFLINE');
		},
		async pull(session) {
			const { status, body } = await request(this._url(session), { headers: { Authorization: 'Bearer ' + await this._token(session) } });
			if (status === 404) return null;
			this._check(status, body);
			return { doc: decode({ mapValue: { fields: body.fields } }), version: body.updateTime };
		},
		// La condición impide pisar lo que otro aparato haya guardado mientras tanto.
		async push(session, doc, version) {
			const only = version ? 'currentDocument.updateTime=' + encodeURIComponent(version) : 'currentDocument.exists=false';
			const { status, body } = await request(`${this._url(session)}?${only}`, { method: 'PATCH', headers: { Authorization: 'Bearer ' + await this._token(session), 'Content-Type': 'application/json' }, body: JSON.stringify({ fields: encode(doc).mapValue.fields }) });
			this._check(status, body);
			return body.updateTime;
		},
	};

	// --- Lo que usa el juego. Para otro servicio (Supabase…) basta otro proveedor con estas mismas funciones. ---------
	const provider = firebaseConfig.apiKey && firebaseConfig.projectId ? firebaseProvider : localProvider;
	let current = store.read(SESSION, null);
	if (current && (current.provider !== provider.name || !current.uid)) current = null;
	const enter = (session) => { current = { ...session, provider: provider.name }; store.write(SESSION, current); return { uid: current.uid, email: current.email }; };
	const signed = () => current || fail('SESSION');

	const actions = {
		register: async ({ email, password }) => enter(await provider.register(checkEmail(email), checkPassword(password))),
		login: async ({ email, password }) => enter(await provider.login(checkEmail(email), password ? String(password) : fail('MISSING_PASSWORD'))),
		google: async () => enter(await provider.google()),
		reset: async ({ email }) => { await provider.reset(checkEmail(email)); return {}; },
		logout: async () => { current = null; store.write(SESSION, null); return {}; },
		pull: async () => { const found = await provider.pull(signed()); return found ? { found: true, ...found } : { found: false }; },
		push: async ({ doc, version }) => ({ version: await provider.push(signed(), doc, version || '') }),
	};
	return {
		provider: provider.name,
		session: () => (current ? { uid: current.uid, email: current.email } : {}),
		// Siempre contesta: { ok: true, ... } o { ok: false, code, message }.
		async run(action, args) {
			try { return { ok: true, ...await actions[action](args || {}) }; } catch (e) {
				const code = e.code && MESSAGES[e.code] ? e.code : 'OFFLINE';
				return { ok: false, code, message: MESSAGES[code] };
			}
		},
	};
})();

if (typeof window !== 'undefined') window.CloudSave = {
	provider: () => CloudSaveManager.provider,
	session: () => JSON.stringify(CloudSaveManager.session()),
	run: (action, args, done) => { CloudSaveManager.run(action, JSON.parse(args)).then((result) => done(JSON.stringify(result))); },
};
if (typeof module !== 'undefined') module.exports = { CloudSaveManager };
