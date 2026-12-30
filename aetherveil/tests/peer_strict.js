// Servidor PeerJS local tan estricto como el público: corta a quien no use la forma exacta de su librería (medida el 2026-12-30).
//   node tests/peer_strict.js [puerto]      (necesita `npm install peer`)
const FIELDS = { ANSWER: ['sdp', 'type', 'connectionId', 'browser'], CANDIDATE: ['candidate', 'type', 'connectionId'] };
const ok = (m) => {
	const p = m.payload || {}, extra = FIELDS[m.type] && Object.keys(p).some((k) => !FIELDS[m.type].includes(k));
	if (extra) return false;
	const base = p.type === 'data' && typeof p.connectionId === 'string';
	if (m.type === 'HEARTBEAT') return true;
	if (m.type === 'OFFER') return base && p.sdp && p.sdp.type === 'offer' && /^v=0[\s\S]*m=/.test(p.sdp.sdp) && typeof p.label === 'string' && typeof p.serialization === 'string';
	if (m.type === 'ANSWER') return base && p.sdp && p.sdp.type === 'answer' && /^v=0[\s\S]*m=/.test(p.sdp.sdp);
	if (m.type === 'CANDIDATE') return base && p.candidate && typeof p.candidate.candidate === 'string';
	return false;
};
module.exports = (port, lib = 'peer') => {
	const { EventEmitter } = require('events');
	const { WebSocketServer } = require(require.resolve('ws', { paths: [require.resolve(lib)] }));
	return require(lib).PeerServer({ port, host: '127.0.0.1', path: '/', createWebSocketServer: (options) => {
		const real = new WebSocketServer(options);
		const offers = new Set(), here = new Set();
		real.on('connection', (socket, request) => {
			const me = new URL(request.url, 'http://x').searchParams.get('id');
			here.add(me);
			socket.on('close', () => here.delete(me));
			const emit = socket.emit.bind(socket);
			socket.emit = (name, ...args) => {
				if (name === 'message' && !ok(JSON.parse(args[0]))) { console.log('MENSAJE NO VÁLIDO', String(args[0]).slice(0, 200)); socket.close(1008); return true; }
				if (name === 'message') { // Como el público: una oferta ya entregada no se entrega otra vez.
					const m = JSON.parse(args[0]), id = m.type === 'OFFER' && m.payload.connectionId;
					if (id && offers.has(id)) return true;
					if (id && here.has(m.dst)) offers.add(id);
				}
				return emit(name, ...args);
			};
		});
		return real;
	} });
};
if (require.main === module) module.exports(+process.argv[2] || 9100);
