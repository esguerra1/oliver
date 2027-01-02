// Dos amigos en celulares emulados: invitar con un toque, aceptar y escribir en el chat con el campo de la página.
//   node tools/test/friends.js [local|real]     Capturas en $VELO_TMP/shots/w_*.png
const {chromium,devices}=require('playwright');const http=require('http'),fs=require('fs'),path=require('path');
const ROOT=path.resolve(__dirname,'../..'),TMP=process.env.VELO_TMP||path.join(process.env.TMPDIR||'/tmp','velo'),S=path.join(TMP,'shots')+'/',D=path.join(ROOT,'export/web'),PEER=path.join(TMP,'peer/node_modules/peer');
fs.mkdirSync(S,{recursive:true});
const real=process.argv[2]==='real';
const T={'.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.json':'application/json','.png':'image/png','.mp3':'audio/mpeg'};
http.createServer((q,r)=>{const f=path.join(D,q.url.split('?')[0]==='/'?'index.html':q.url.split('?')[0]);if(!fs.existsSync(f)){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':T[path.extname(f)]||'application/octet-stream'});fs.createReadStream(f).pipe(r)}).listen(8126);
if(!real)require(ROOT+'/tests/peer_strict.js')(9100,PEER);
const link='0123456789abcdef0123456789abcdef',card=(n,r)=>({n,r,l:4,p:'',pl:1,w:[],k:{}});
const save=(me,him,race)=>JSON.stringify({version:2,name:me.split('#')[0],race,level:4,saved_at:1,seenGuides:{path:true},social:{tag:me,friends:{[him]:{link,card:card(him.split('#')[0],'galid')}}}});
(async()=>{const t0=Date.now(),say=(...x)=>console.log(((Date.now()-t0)/1000).toFixed(1),...x);
const open=async(me,him,race)=>{const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage','--disable-features=WebRtcHideLocalIpsWithMdns']});const c=await b.newContext({...devices['Pixel 7 landscape'],deviceScaleFactor:1,ignoreHTTPSErrors:true});const p=await c.newPage();p.ws=[];
p.on('websocket',w=>{const u=w.url().slice(0,60);p.ws.push(u);let n=0;w.on('framereceived',()=>{if(!n++)say(me,'recibe de',u)});w.on('socketerror',e=>say(me,'ERR',u,e))});p.on('console',m=>{if(m.type()==='error')say(me,m.text().slice(0,300))});p.on('pageerror',e=>say(me,'PAGE',e.message));p.on('crash',()=>say('CRASH'));
await p.addInitScript(s=>localStorage.getItem('velo.partida')||localStorage.setItem('velo.partida',s),save(me,him,race));
await p.goto('http://localhost:8126/'+(real?'':'?servidor=ws://localhost:9100&relevo=ws://localhost:9101/mqtt'));await p.waitForTimeout(6500);
const v=p.viewportSize(),k=v.height/270,W=v.width/k,ox=(W-480)/2;const cdp=await c.newCDPSession(p);
p.tap=async(x,y,menu)=>{const q={x:(menu?x+ox:x)*k,y:y*k,id:0};await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[q]});await p.waitForTimeout(120);await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]})};p.W=W;p.k=k;await p.tap(240,135,true);await p.waitForTimeout(2600);await p.tap(316,194,true);await p.waitForTimeout(700);return p};
const [a,b]=await Promise.all([open('Ana#0001','Beto#0002','cinderforged'),open('Beto#0002','Ana#0001','galid')]);
const st=p=>p.evaluate(()=>Velo.playing+' '+Velo.room());
await a.tap(354,209,true);await a.waitForTimeout(5000);say('ana',await st(a));
// «Saltar» la conversación de Lyra; después, el primer toque cierra el regalo diario, que se abre solo
await a.tap(a.W/2+197,174);await a.waitForTimeout(2500);
await a.tap(8,200);await a.waitForTimeout(700);await a.tap(a.W-17,15);await a.waitForTimeout(900);await a.screenshot({path:S+'w_menu.png'});await a.tap(a.W/2+57,96);await a.waitForTimeout(3000);await a.screenshot({path:S+'w_lista.png'});
// el botón «Invitar» de la primera fila
const cx=a.W/2;await a.tap(cx+133,94);await a.waitForTimeout(1800);await b.screenshot({path:S+'w_invita.png'});await a.screenshot({path:S+'w_lista2.png'});
const bx=b.W/2;await b.tap(bx+63,14);await b.waitForTimeout(8000);say('beto',await st(b));await b.screenshot({path:S+'w_dentro.png'});await b.tap(bx+197,174);await b.waitForTimeout(2500);
// chat: abrir y escribir con el campo de la página
await a.tap(cx+187,40);await a.waitForTimeout(500);
await b.tap(8,200);await b.waitForTimeout(700);await b.tap(b.W-43,15);await b.waitForTimeout(900);await b.screenshot({path:S+'w_chat0.png'});await b.tap(bx-60,223);await b.waitForTimeout(600);
const size=()=>b.evaluate(()=>{const c=document.querySelector('canvas');return c.width+'x'+c.height+' '+JSON.stringify(c.getBoundingClientRect().toJSON())});const s0=await size();
say('campo',await b.evaluate(()=>!!document.querySelector('.velo-ask input')&&document.activeElement.tagName));await b.keyboard.type('Hola Ana, ¿listos?');await b.screenshot({path:S+'w_campo.png'});await b.keyboard.press('Enter');await b.waitForTimeout(900);say('lienzo igual',s0===await size(),s0);
await Promise.all([a.screenshot({path:S+'w_ana.png'}),b.screenshot({path:S+'w_beto.png'})]);say(a.ws.join(' '));process.exit(0)})();
