// 실제 카톡에서 '보냈는데 결과를 못 받은' 보내기 시험(나와의 채팅에만 보냄, 서버를 한 번 껐다 켬: 에이전트가 다시 띄움)
//   node tests/ui/server-gone-send.mjs http://127.0.0.1:8765/ "<나와의 채팅 이름>" "$TOKEN"
// 보내는 도중 서버가 꺼짐 → 카톡은 보내지만 화면은 결과를 못 받음. 경고가 뜨고, 대화를 다시 읽으면 경고가 사라지고 한 번만 보여야 함
import { execSync } from "node:child_process";
const [, , url, selfName, token] = process.argv, sleep = ms => new Promise(r => setTimeout(r, ms));
const base = url.replace(/\/?(\?.*)?$/, "");
let t; for (let i = 0; i < 50 && !t; i++) { try { t = await (await fetch("http://127.0.0.1:9333/json/list")).json(); } catch { await sleep(200); } }
const ws = new WebSocket(t.find(x => x.type === "page").webSocketDebuggerUrl); await new Promise(r => ws.addEventListener("open", r));
let id = 0; const pend = new Map(), errors = [];
ws.addEventListener("message", e => { const m = JSON.parse(e.data); if (m.id && pend.has(m.id)) { pend.get(m.id)(m.result); pend.delete(m.id); } if (m.method === "Runtime.exceptionThrown") errors.push(m.params.exceptionDetails.text); });
const send = (method, params = {}) => new Promise(r => { const i = ++id; pend.set(i, r); ws.send(JSON.stringify({id: i, method, params})); });
const js = async e => (await send("Runtime.evaluate", {expression: e, returnByValue: true, awaitPromise: true})).result?.value;
const waitFor = async (e, ms = 30000) => { const end = Date.now() + ms; while (Date.now() < end) { if (await js(e)) return true; await sleep(200); } return false; };
const inKakao = async text => { try { const d = await (await fetch(base + "/history?p=k&n=12&room=" + encodeURIComponent(selfName), {headers: {"X-Token": token}})).json(); return (d.messages || []).filter(m => m.me && m.msg === text).length; } catch { return -1; } };
const shownCount = text => js(`[...document.querySelectorAll('.col .msg .text')].filter(e => e.textContent === ${JSON.stringify(text)}).length`);
await send("Runtime.enable"); await send("Emulation.setDeviceMetricsOverride", {width: 1280, height: 820, deviceScaleFactor: 1, mobile: false});
await send("Page.navigate", {url}); await waitFor(`document.querySelectorAll('.room').length > 0`);
await js(`api('/settings', {lang: 'en'}).then(() => 1)`); await send("Page.reload"); await waitFor(`document.querySelectorAll('.room').length > 0`);
await js(`openRoom(rooms.find(r => r.p === "k" && r.room === ${JSON.stringify(selfName)})); 1`);
console.log("self chat open:", await waitFor(`document.querySelectorAll('.col .msg.hist').length > 1`, 40000)); await sleep(4000);
const text = "[oh-my-message test] server gone " + Date.now();
await js(`(() => { const e = $("t"); e.value = ${JSON.stringify(text)}; e.dispatchEvent(new Event("input")); $("send").click(); })()`);
await sleep(800);
execSync(`pkill -TERM -f 'python.*omm serve'`); console.log("server stopped 0.8 s into the send");
const warned = await waitFor(`!!document.querySelector('.col .status.err')`, 15000);
console.log("warning shown:", warned, "|", String(await js(`[...document.querySelectorAll('.col .status.err .err-what')].map(e => e.textContent).join(" / ")`)).slice(0, 80), "| buttons:", await js(`[...document.querySelectorAll('.col .status.err > button')].map(b => b.textContent).join("|")`));
for (let i = 0; i < 60; i++) { try { if ((await fetch(base + "/")).ok) break; } catch {} await sleep(500); }
await sleep(5000);
console.log("server back | message in KakaoTalk:", await inKakao(text), "time(s)");
await js(`refresh(cur); 1`);
const cleared = await waitFor(`!document.querySelector('.col .status.err')`, 25000);
console.log(cleared ? "ok  " : "FAIL", "after the chat was read again the warning cleared | on screen:", await shownCount(text), "| in KakaoTalk:", await inKakao(text), "| unsent bubbles left:", await js(`document.querySelectorAll('.col > .msg.me:not(.hist)').length`));
console.log("js errors:", errors.length ? errors : "none");
await js(`api('/settings', {lang: 'auto'}).then(() => 1)`); await js(`goHome(); 1`); await sleep(800);
process.exit(0);
