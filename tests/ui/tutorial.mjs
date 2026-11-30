// 첫 실행 튜토리얼: 처음 열면 뜨는지, 6단계를 앞뒤로 오가는지, 마치면 다시 안 뜨는지, 설정에서 다시 볼 수 있는지
// 데모 서버에서 돌릴 것(실제 설정을 바꾸지 않게): ./omm demo 8766 → node tests/ui/tutorial.mjs http://127.0.0.1:8766/ <캡처 폴더>
import fs from "node:fs";
const [, , url, outDir] = process.argv, sleep = ms => new Promise(r => setTimeout(r, ms));
let t; for (let i = 0; i < 50 && !t; i++) { try { t = await (await fetch("http://127.0.0.1:9333/json/list")).json(); } catch { await sleep(200); } }
const ws = new WebSocket(t.find(x => x.type === "page").webSocketDebuggerUrl); await new Promise(r => ws.addEventListener("open", r));
let id = 0; const pend = new Map(), errors = [];
ws.addEventListener("message", e => { const m = JSON.parse(e.data); if (m.id && pend.has(m.id)) { pend.get(m.id)(m.result); pend.delete(m.id); } if (m.method === "Runtime.exceptionThrown") errors.push(m.params.exceptionDetails.exception?.description); });
const send = (method, params = {}) => new Promise(r => { const i = ++id; pend.set(i, r); ws.send(JSON.stringify({id: i, method, params})); });
const js = async e => (await send("Runtime.evaluate", {expression: e, returnByValue: true, awaitPromise: true})).result?.value;
const shot = name => send("Page.captureScreenshot", {format: "png"}).then(r => fs.writeFileSync(`${outDir}/${name}.png`, Buffer.from(r.data, "base64")));
const key = k => js(`$("tour").dispatchEvent(new KeyboardEvent("keydown", {key: ${JSON.stringify(k)}, bubbles: true}))`);
const state = () => js(`({open: !$("tour").hidden, step: tour.i, title: $("tourTitle")?.textContent, next: $("tourNext").textContent, rows: [...document.querySelectorAll("#tourBody .ci .st")].map(s => s.className.replace("st ", ""))})`);
const ok = (cond, what) => { console.log((cond ? "ok   " : "FAIL ") + what); if (!cond) process.exitCode = 1; };

await send("Runtime.enable");
await send("Emulation.setDeviceMetricsOverride", {width: 1280, height: 820, deviceScaleFactor: 1, mobile: false});
await send("Page.navigate", {url}); await sleep(1200);
await js(`api("/settings", {tutorial_done: false})`); await send("Page.reload"); await sleep(1500);  // 처음 실행 상태로
let s = await state();
ok(s.open && s.step === 0, "opens on first launch at step 1");
// 화면 배치: 사이드바와 대화 영역이 위아래로 쌓이지 않고 나란히(머리 태그가 깨지면 무너짐)
ok(await js(`(() => { const a = $("side").getBoundingClientRect(), m = $("main").getBoundingClientRect(); return a.top < 5 && m.top < 5 && a.right <= m.left + 1 && m.right >= innerWidth - 1; })()`), "sidebar and chat sit side by side");
await shot("tour-1-welcome");
const seen = [s.title];
for (let i = 1; i < 6; i++) {
  await js(`$("tourNext").click()`); await sleep(i === 3 ? 900 : 2300);  // 권한·카톡 단계는 상태 확인을 기다림
  s = await state(); seen.push(s.title);
  await shot(`tour-${i + 1}`);
  if (i === 1) ok(s.rows.length === 2 && s.rows.every(r => r === "ok"), "permissions step shows live status (" + s.rows.join(",") + ")");
  if (i === 2) ok(s.rows.length === 3 && !s.rows.includes("wait"), "KakaoTalk step resolves every row (" + s.rows.join(",") + ")");
  if (i === 4) {
    await js(`document.querySelector('.tour-themes button[data-theme="claude"]').click()`); await sleep(300);
    ok(await js(`document.body.dataset.theme`) === "claude", "picking a look applies it at once");
    await shot("tour-5-look-claude");
    await js(`document.querySelector('.tour-themes button[data-theme="code"]').click()`); await sleep(200);
  }
}
console.log("steps:", seen.join(" → "));
ok(seen.length === 6 && new Set(seen).size === 6 && s.next === "Start messaging", "six distinct steps, last button says Start messaging");
await key("ArrowLeft"); await sleep(300);
ok((await state()).step === 4, "← goes back a step");
await key("ArrowRight"); await sleep(300);
await js(`$("tourNext").click()`); await sleep(500);
ok(!(await state()).open, "Start messaging closes it");
ok((await js(`api("/settings").then(d => d.tutorial_done)`)) === true, "finishing saves tutorial_done");
await send("Page.reload"); await sleep(1800);
ok(!(await state()).open, "does not open again after reload");
await js(`$("tourAgain").click()`); await sleep(800);
ok((await state()).open && (await state()).step === 0, "Settings → Tutorial → Show again reopens it");
await key("Escape"); await sleep(300);
ok(!(await state()).open, "Esc closes it");
await send("Emulation.setDeviceMetricsOverride", {width: 620, height: 700, deviceScaleFactor: 1, mobile: false});
await js(`$("tourAgain").click()`); await sleep(800);
ok(await js(`(() => { const r = document.querySelector(".tour-card").getBoundingClientRect(); return r.left >= 0 && r.right <= innerWidth && r.bottom <= innerHeight; })()`), "fits a narrow window");
await shot("tour-narrow");
await key("Escape");
console.log("js errors:", errors.length ? errors : "none");
process.exit();
