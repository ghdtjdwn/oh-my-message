// 데모 서버(`./omm demo`) 화면 시험: 카톡·인스타 방 열기 → 새로 고침 → 방 빠르게 옮기기 → 보내기. 진짜 카톡·인스타는 건드리지 않음
//   node tests/ui/demo-chat.mjs http://127.0.0.1:8766/
const [, , url] = process.argv, sleep = ms => new Promise(r => setTimeout(r, ms));
let t; for (let i = 0; i < 50 && !t; i++) { try { t = await (await fetch("http://127.0.0.1:9333/json/list")).json(); } catch { await sleep(200); } }
const ws = new WebSocket(t.find(x => x.type === "page").webSocketDebuggerUrl); await new Promise(r => ws.addEventListener("open", r));
let id = 0; const pend = new Map(), errors = [];
ws.addEventListener("message", e => {
  const m = JSON.parse(e.data);
  if (m.id && pend.has(m.id)) { pend.get(m.id)(m.result); pend.delete(m.id); }
  if (m.method === "Runtime.exceptionThrown") errors.push(m.params.exceptionDetails.exception?.description || m.params.exceptionDetails.text);
});
const send = (method, params = {}) => new Promise(r => { const i = ++id; pend.set(i, r); ws.send(JSON.stringify({id: i, method, params})); });
const js = async e => (await send("Runtime.evaluate", {expression: e, returnByValue: true, awaitPromise: true})).result?.value;
const waitFor = async (e, ms = 15000) => { const end = Date.now() + ms; while (Date.now() < end) { if (await js(e)) return true; await sleep(150); } return false; };
let failed = 0;
const check = (name, ok, extra = "") => { if (!ok) failed++; console.log(ok ? "ok  " : "FAIL", name, extra); };

await send("Runtime.enable"); await send("Emulation.setDeviceMetricsOverride", {width: 1280, height: 820, deviceScaleFactor: 1, mobile: false});
await send("Page.navigate", {url}); await sleep(500);
await js(`api('/settings', {tutorial_done: true, onboarded: true, lang: 'en'}).then(() => 1)`); await send("Page.reload");
check("rooms load", await waitFor(`document.querySelectorAll('.room').length > 0`));

for (const p of ["k", "i"]) {
  const name = p === "k" ? "KakaoTalk" : "Instagram";
  await js(`openRoom(rooms.find(r => r.p === ${JSON.stringify(p)})); 1`);
  check(`${name} chat shows messages`, await waitFor(`document.querySelectorAll('.col .msg.hist').length > 0 && !document.querySelector('.col .errcard')`));
  check(`${name} refresh row shows the checked time`, await waitFor(`/\\d\\d:\\d\\d/.test(document.querySelector('.reload-at')?.textContent || '')`));
  await js(`$("reload").click(); 1`);
  check(`${name} manual refresh ends with a check and no error`, await waitFor(`$("reload").classList.contains("done")`) && await js(`!($("toast") && !$("toast").hidden)`));
}

// 방을 빠르게 옮겨도 마지막에 고른 방이 그려짐(떠난 방 읽기는 서버가 건너뜀)
const last = await js(`(() => { const ks = rooms.filter(r => r.p === "k"); ks.slice(0, 4).forEach(r => openRoom(r)); return ks[3].title; })()`);
check("rapid switching ends on the last chat", await waitFor(`$("title").textContent === ${JSON.stringify(last)} && document.querySelectorAll('.col .msg.hist').length > 0`), last);
check("no loading indicator left behind", await waitFor(`!document.querySelector('.busy')`, 5000));

// 보내기: 내 메시지가 한 번만 보임
const text = "demo send " + Date.now();
await js(`(() => { const t = $("t"); t.value = ${JSON.stringify(text)}; t.dispatchEvent(new Event("input")); $("send").click(); })()`);
check("sent message appears", await waitFor(`[...document.querySelectorAll('.col .msg .text')].some(e => e.textContent === ${JSON.stringify(text)})`));
check("send finishes without an error", await waitFor(`!document.querySelector('.col .status')`));
await sleep(2500);  // 보낸 뒤 다시 읽혀도 중복되지 않는지
check("sent message shows once", await js(`[...document.querySelectorAll('.col .msg .text')].filter(e => e.textContent === ${JSON.stringify(text)}).length`) === 1);

// 홈으로: 대화 영역이 비고 새로 고침 줄도 사라짐
await js(`goHome(); 1`);
check("home hides the refresh row", await js(`!document.querySelector('.reload-row')`));
check("js errors: none", errors.length === 0, errors.join(" | "));
process.exit(failed ? 1 : 0);
