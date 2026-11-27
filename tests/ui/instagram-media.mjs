import fs from "node:fs";
const [, , url, outDir, png, mov, roomPart = ""] = process.argv, sleep = ms => new Promise(r => setTimeout(r, ms));
let t; for (let i = 0; i < 50 && !t; i++) { try { t = await (await fetch("http://127.0.0.1:9333/json/list")).json(); } catch { await sleep(200); } }
const ws = new WebSocket(t.find(x => x.type === "page").webSocketDebuggerUrl); await new Promise(r => ws.addEventListener("open", r));
let id = 0; const pend = new Map(), errors = [];
ws.addEventListener("message", e => { const m = JSON.parse(e.data); if (m.id && pend.has(m.id)) { pend.get(m.id)(m.result); pend.delete(m.id); } if (m.method === "Runtime.exceptionThrown") errors.push(m.params.exceptionDetails.exception?.description); });
const send = (method, params = {}) => new Promise(r => { const i = ++id; pend.set(i, r); ws.send(JSON.stringify({id: i, method, params})); });
const js = async e => (await send("Runtime.evaluate", {expression: e, returnByValue: true, awaitPromise: true})).result?.value;
const shot = async name => { await send("Emulation.setEmulatedMedia", {features: [{name: "prefers-color-scheme", value: "dark"}]}); await sleep(300); fs.writeFileSync(`${outDir}/${name}.png`, Buffer.from((await send("Page.captureScreenshot", {format: "png"})).data, "base64")); };
const waitFor = async (e, ms) => { const end = Date.now() + ms; while (Date.now() < end) { if (await js(e)) return true; await sleep(250); } return false; };
await send("Runtime.enable"); await send("DOM.enable"); await send("Emulation.setDeviceMetricsOverride", {width: 1360, height: 860, deviceScaleFactor: 1, mobile: false});
await send("Page.navigate", {url}); await waitFor(`document.querySelectorAll('.room').length > 0`, 40000);
await js(`fetch('/settings', {method: 'POST', headers: {'X-Token': TOKEN, 'Content-Type': 'application/json'}, body: JSON.stringify({ig_media: false})}).then(() => location.reload())`);
await sleep(1500); await waitFor(`document.querySelectorAll('.room').length > 0`, 40000);
// 1. 패널과 위험 확인
await js(`document.getElementById('panelbtn').click()`); await sleep(200);
await js(`document.getElementById('igmedia').click()`); await sleep(200);
console.log("modal shown:", await js(`!document.getElementById('modal').hidden`), "confirm disabled before checkbox:", await js(`document.getElementById('confirm').disabled`));
await shot("7-risk-modal");
await js(`(() => { const a = document.getElementById('accept'); a.checked = true; a.dispatchEvent(new Event('change')); document.getElementById('confirm').click(); })()`);
await sleep(800);
console.log("switch on:", await js(`document.getElementById('igmedia').classList.contains('on')`), "server:", await js(`fetch('/settings', {headers: {'X-Token': TOKEN}}).then(r => r.json()).then(d => d.ig_media)`));
// 2. 인스타 방에 PNG + MOV 첨부 전송
await js(`document.getElementById('panelbtn').click()`);
await js(`[...document.querySelectorAll('.room')].find(r => r.textContent.includes(${JSON.stringify(roomPart)})).click()`);
await waitFor(`document.querySelectorAll('.col .msg.hist').length > 1`, 60000);
const {root} = await send("DOM.getDocument"); const {nodeId} = await send("DOM.querySelector", {nodeId: root.nodeId, selector: "#file"});
await send("DOM.setFileInputFiles", {nodeId, files: [png, mov]}); await sleep(800);
await js(`(() => { const t = document.getElementById('t'); t.value = '[KakaoClaude 테스트] 인스타 사진·동영상 첨부 전송'; t.dispatchEvent(new Event('input')); document.getElementById('send').click(); })()`);
const ok = await waitFor(`!document.querySelector('.col .status:not(.err)') || document.querySelector('.col .status.err')`, 300000);
console.log("ig send errors:", await js(`[...document.querySelectorAll('.col .status.err')].map(e => e.textContent)`));
await sleep(3000); await shot("8-ig-chat");
// 3. 끄면 다시 막히는지
await js(`document.getElementById('panelbtn').click()`); await js(`document.getElementById('igmedia').click()`); await sleep(800);
console.log("switch off:", !(await js(`document.getElementById('igmedia').classList.contains('on')`)));
console.log("blocked when off:", await js(`(async () => { const r = cur; const d = await upload(r, new File([await (await fetch('data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8/5+hHgAHggJ/PchI7wAAAABJRU5ErkJggg==')).blob()], 'x.png')); return d.error || 'NOT BLOCKED'; })()`));
console.log("js errors:", errors.length ? errors : "none"); process.exit(0);
