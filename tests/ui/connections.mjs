// 설정 패널 연결 현황: 항목이 처음부터 모두 "확인 중"으로 보이고, 확인이 끝나는 대로 항목별로 결과가 바뀌는지
// node tests/ui/connections.mjs http://127.0.0.1:8765/ <스크린샷 폴더>   (헤드리스 Chrome이 9333 포트에 떠 있어야 함)
import fs from "node:fs";
const [, , url, outDir] = process.argv, sleep = ms => new Promise(r => setTimeout(r, ms));
let t; for (let i = 0; i < 50 && !t; i++) { try { t = await (await fetch("http://127.0.0.1:9333/json/list")).json(); } catch { await sleep(200); } }
const ws = new WebSocket(t.find(x => x.type === "page").webSocketDebuggerUrl); await new Promise(r => ws.addEventListener("open", r));
let id = 0; const pend = new Map(), errors = [];
ws.addEventListener("message", e => { const m = JSON.parse(e.data); if (m.id && pend.has(m.id)) { pend.get(m.id)(m.result); pend.delete(m.id); } if (m.method === "Runtime.exceptionThrown") errors.push(m.params.exceptionDetails.exception?.description); });
const send = (method, params = {}) => new Promise(r => { const i = ++id; pend.set(i, r); ws.send(JSON.stringify({id: i, method, params})); });
const js = async e => (await send("Runtime.evaluate", {expression: e, returnByValue: true})).result?.value;
const shot = name => send("Page.captureScreenshot", {format: "png"}).then(r => fs.writeFileSync(`${outDir}/${name}.png`, Buffer.from(r.data, "base64")));
await send("Runtime.enable"); await send("Emulation.setDeviceMetricsOverride", {width: 1280, height: 820, deviceScaleFactor: 1, mobile: false});
await send("Page.navigate", {url}); await sleep(800);
await js(`localStorage.setItem('kc.panel', '0')`); await send("Page.reload"); await sleep(800);
// 항목 이름과 상태(wait/ok/bad/opt)만 읽음(설명에는 계정 이름이 들어갈 수 있어 읽지 않음)
const rows = () => js(`[...document.querySelectorAll('#conns .ci')].map(r => [r.querySelector('b').textContent, r.querySelector('.st').className.replace('st ', '')])`);
await js(`document.getElementById('panelbtn').click()`);
const t0 = Date.now(), resolved = {};
let first = null, last = [];
for (let i = 0; i < 600; i++) {
  const now = await rows();
  if (!first && now.length) { first = now; await shot("conn-1-checking"); }
  for (const [title, st] of now) if (st !== "wait" && !(title in resolved)) resolved[title] = [st, Date.now() - t0];
  last = now;
  if (now.length && now.every(([, st]) => st !== "wait") && !(await js(`document.getElementById('recheck').disabled`))) break;
  await sleep(150);
}
await shot("conn-2-done");
console.log("rows at first paint:", first ? first.length : 0, "all checking:", !!first && first.every(([, st]) => st === "wait"));
for (const [title, [st, ms]] of Object.entries(resolved).sort((a, b) => a[1][1] - b[1][1])) console.log(`  ${String(ms).padStart(6)} ms  ${st.padEnd(3)}  ${title}`);
console.log("still checking:", last.filter(([, st]) => st === "wait").map(([title]) => title));
console.log("re-check button:", await js(`document.getElementById('recheck').textContent`));
console.log("js errors:", errors.length ? errors : "none");
process.exit(0);
