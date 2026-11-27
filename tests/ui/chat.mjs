// Code 탭 디자인 화면 시험: 방 열기 → 밖에서 보낸 메시지가 저절로 뜨는지(푸시) → 첨부 미리보기 → 첨부+텍스트 전송
import fs from "node:fs";
const [, , url, outDir, photo, video, doc, roomName, token] = process.argv;
const port = 9333, sleep = ms => new Promise(r => setTimeout(r, ms));
let targets;
for (let i = 0; i < 50 && !targets; i++) { try { targets = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json(); } catch { await sleep(200); } }
const ws = new WebSocket(targets.find(t => t.type === "page").webSocketDebuggerUrl);
await new Promise(r => ws.addEventListener("open", r));
let id = 0; const pending = new Map(), errors = [];
ws.addEventListener("message", e => {
  const m = JSON.parse(e.data);
  if (m.id && pending.has(m.id)) { pending.get(m.id)(m.result || m.error); pending.delete(m.id); }
  if (m.method === "Runtime.exceptionThrown") errors.push(m.params.exceptionDetails.exception?.description || m.params.exceptionDetails.text);
});
const send = (method, params = {}) => new Promise(r => { const i = ++id; pending.set(i, r); ws.send(JSON.stringify({id: i, method, params})); });
const js = async expr => (await send("Runtime.evaluate", {expression: expr, returnByValue: true, awaitPromise: true})).result?.value;
const shot = async (name, scheme = "dark") => {
  await send("Emulation.setEmulatedMedia", {features: [{name: "prefers-color-scheme", value: scheme}]});
  await sleep(400);
  fs.writeFileSync(`${outDir}/${name}.png`, Buffer.from((await send("Page.captureScreenshot", {format: "png"})).data, "base64"));
};
const waitFor = async (expr, ms = 60000) => { const end = Date.now() + ms; while (Date.now() < end) { if (await js(expr)) return true; await sleep(250); } return false; };

await send("Runtime.enable"); await send("DOM.enable"); await send("Page.enable");
await send("Emulation.setDeviceMetricsOverride", {width: 1280, height: 820, deviceScaleFactor: 1, mobile: false});
await send("Page.navigate", {url});
console.log("rooms loaded:", await waitFor(`document.querySelectorAll('.room').length > 0`, 40000), await js(`document.querySelectorAll('.room').length`));
await shot("1-home-dark"); await shot("1-home-light", "light");

await js(`[...document.querySelectorAll('.room')].find(r => r.textContent === ${JSON.stringify(roomName)}).click()`);
console.log("history loaded:", await waitFor(`document.querySelectorAll('.col .msg.hist').length > 1`, 40000));

// 푸시: 화면 밖(서버 직접)에서 보낸 메시지가 사용자가 아무것도 안 해도 뜨는지, 몇 초 걸리는지
const marker = "[oh-my-message test] push " + Date.now();
const t0 = Date.now();
const r = await (await fetch(url.replace(/\/?(\?.*)?$/, "/send"), {method: "POST", headers: {"X-Token": token, "Content-Type": "application/json"}, body: JSON.stringify({p: "k", room: roomName, text: marker})})).json();
console.log("external send:", JSON.stringify(r));
const appeared = await waitFor(`[...document.querySelectorAll('.col .msg .text')].some(e => e.textContent === ${JSON.stringify(marker)})`, 20000);
console.log("pushed into view:", appeared, "after", Date.now() - t0, "ms (includes the send itself)");

// 첨부 미리보기
const {root} = await send("DOM.getDocument");
const {nodeId} = await send("DOM.querySelector", {nodeId: root.nodeId, selector: "#file"});
await send("DOM.setFileInputFiles", {nodeId, files: [photo, video, doc]});
await waitFor(`document.querySelectorAll('#staged .stage').length === 3`, 5000);
await sleep(800);
console.log("previews:", await js(`({img: !!document.querySelector('#staged img.pv-img')?.naturalWidth, video: document.querySelector('#staged video')?.readyState >= 1, file: document.querySelector('#staged .pv-file .nm')?.textContent, snippet: !!document.querySelector('#staged .pv-text')})`));
await shot("2-staged-dark");

const mine = '[oh-my-message test] attachments ' + Date.now();
await js(`(() => { const t = document.getElementById('t'); t.value = ${JSON.stringify(mine)}; t.dispatchEvent(new Event('input')); document.getElementById('send').click(); })()`);
await sleep(600); await shot("3-sending-dark");
await waitFor(`!document.querySelector('.col .status')`, 180000);
console.log("send errors:", await js(`[...document.querySelectorAll('.col .status.err')].map(e => e.textContent)`));
await sleep(4000);  // 푸시로 다시 읽힌 내 메시지가 중복되지 않는지
console.log("duplicate check (my text count):", await js(`[...document.querySelectorAll('.col .msg .text')].filter(e => e.textContent === ${JSON.stringify(mine)}).length`));
await shot("4-chat-dark"); await shot("4-chat-light", "light");
await js(`document.getElementById('toggle').click()`); await sleep(400); await shot("5-collapsed-dark");
console.log("sidebar width when collapsed:", await js(`document.getElementById('side').getBoundingClientRect().width`));
console.log("js errors:", errors.length ? errors : "none");
process.exit(0);
