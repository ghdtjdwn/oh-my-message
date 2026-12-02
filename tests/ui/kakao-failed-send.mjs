// 실제 카톡에서 실패한 보내기 시험(나와의 채팅에만 보냄): 서버가 띄운 `openkakao-cli local-send`를 도중에 강제 종료해
// 실패를 만들고, 화면이 '보내졌을 수 있음' 경고 → 다시 보내기 → (카톡 입력창에 글이 남았으면) 여기로 옮기고 보내기까지
// 제대로 처리해 메시지가 정확히 한 번 가는지 봄. 시험 메시지 두 개가 나와의 채팅에 남음
//   node tests/ui/kakao-failed-send.mjs http://127.0.0.1:8765/ "<나와의 채팅 이름>" "$TOKEN"
import { spawn } from "node:child_process";
const [, , url, selfName, token] = process.argv, sleep = ms => new Promise(r => setTimeout(r, ms));
const base = url.replace(/\/?(\?.*)?$/, "");
let t; for (let i = 0; i < 50 && !t; i++) { try { t = await (await fetch("http://127.0.0.1:9333/json/list")).json(); } catch { await sleep(200); } }
const ws = new WebSocket(t.find(x => x.type === "page").webSocketDebuggerUrl); await new Promise(r => ws.addEventListener("open", r));
let id = 0; const pend = new Map(), errors = [];
ws.addEventListener("message", e => { const m = JSON.parse(e.data); if (m.id && pend.has(m.id)) { pend.get(m.id)(m.result); pend.delete(m.id); } if (m.method === "Runtime.exceptionThrown") errors.push(m.params.exceptionDetails.text); });
const send = (method, params = {}) => new Promise(r => { const i = ++id; pend.set(i, r); ws.send(JSON.stringify({id: i, method, params})); });
const js = async e => (await send("Runtime.evaluate", {expression: e, returnByValue: true, awaitPromise: true})).result?.value;
const waitFor = async (e, ms = 30000) => { const end = Date.now() + ms; while (Date.now() < end) { if (await js(e)) return true; await sleep(200); } return false; };
const buttons = () => js(`[...document.querySelectorAll('.col .status.err > button')].map(b => b.textContent).join("|")`);
const card = () => js(`[...document.querySelectorAll('.col .status.err .err-what')].map(e => e.textContent).join(" / ")`);
const click = name => js(`[...document.querySelectorAll('.col .status.err > button')].find(b => b.textContent === ${JSON.stringify(name)})?.click(); 1`);
const shownCount = text => js(`[...document.querySelectorAll('.col .msg .text')].filter(e => e.textContent === ${JSON.stringify(text)}).length`);
const inKakao = async text => { const d = await (await fetch(base + "/history?p=k&n=12&room=" + encodeURIComponent(selfName), {headers: {"X-Token": token}})).json(); return (d.messages || []).filter(m => m.me && m.msg === text).length; };
await send("Runtime.enable"); await send("Emulation.setDeviceMetricsOverride", {width: 1280, height: 820, deviceScaleFactor: 1, mobile: false});
await send("Page.navigate", {url});
await waitFor(`document.querySelectorAll('.room').length > 0`);
await js(`api('/settings', {lang: 'en'}).then(() => 1)`); await send("Page.reload"); await waitFor(`document.querySelectorAll('.room').length > 0`);
await js(`openRoom(rooms.find(r => r.p === "k" && r.room === ${JSON.stringify(selfName)})); 1`);
console.log("self chat open:", await waitFor(`document.querySelectorAll('.col .msg.hist').length > 1`, 40000)); await sleep(4000);

for (const killAfter of [1.0, 2.25]) {
  const text = "[oh-my-message test] killed " + killAfter + " " + Date.now();
  // 서버가 띄우는 보내기 프로세스를 기다렸다가 killAfter초 뒤 강제 종료
  const killer = spawn("/bin/sh", ["-c", `i=0; while [ $i -lt 200 ]; do p=$(pgrep -f 'openkakao-cli local-send' | head -1); [ -n "$p" ] && { sleep ${killAfter}; kill -9 $p 2>/dev/null && echo killed || echo gone; exit 0; }; sleep 0.05; i=$((i+1)); done; echo none`]);
  let killed = ""; killer.stdout.on("data", d => killed += d);
  const killerDone = new Promise(r => killer.on("close", r));
  await js(`(() => { const e = $("t"); e.value = ${JSON.stringify(text)}; e.dispatchEvent(new Event("input")); $("send").click(); })()`);
  await waitFor(`!document.querySelector('.col .status:not(.err)')`, 30000);
  await killerDone;
  console.log(`\n== send killed ${killAfter}s in (${killed.trim()}):`);
  const failed = await js(`!!document.querySelector('.col .status.err')`);
  console.log("   error shown:", failed, "|", (await card()).slice(0, 90), "| buttons:", await buttons());
  await sleep(4000);  // 보내졌을 수 있음: 1초 뒤 다시 읽기
  const went = await inKakao(text);
  console.log("   in KakaoTalk after the kill:", went, "time(s) | on screen:", await shownCount(text), "| warning still shown:", await js(`!!document.querySelector('.col .status.err')`));
  if (!await js(`!!document.querySelector('.col .status.err')`)) { console.log("   ok   it had gone out and the warning cleared by itself"); continue; }
  if (went >= 1) {  // 실제로 갔는데 경고가 남음(통째로 다시 그려졌거나 도착이 먼저 잡힘): 닫기로 치움
    await click("Dismiss"); await sleep(1500);
    console.log("   dismissed | on screen:", await shownCount(text), "| in KakaoTalk:", await inKakao(text), (await shownCount(text)) === 1 && (await inKakao(text)) === 1 ? "ok" : "FAIL");
    continue;
  }
  await click((await buttons()).split("|")[0]);  // Send again 또는 Retry
  await waitFor(`!document.querySelector('.col .status:not(.err)')`, 30000); await sleep(800);
  if (await js(`!!document.querySelector('.col .status.err')`)) {
    console.log("   after pressing it:", (await card()).slice(0, 90), "| buttons:", await buttons());
    if ((await buttons()).includes("Move it here and send")) {
      await click("Move it here and send"); await waitFor(`!document.querySelector('.col .status')`, 30000);
      console.log("   moved the leftover draft here and sent | input box now holds the draft:", await js(`$("t").value.length > 0`));
      await js(`$("t").value = ""; $("t").dispatchEvent(new Event("input")); 1`);
    }
  }
  await sleep(4000);
  const a = await inKakao(text), b = await shownCount(text), left = await js(`!!document.querySelector('.col .status')`);
  console.log("   end: in KakaoTalk", a, "time(s) | on screen", b, "| status left:", left, a === 1 && b === 1 && !left ? "ok" : "FAIL");
}
console.log("\njs errors:", errors.length ? errors : "none");
await js(`api('/settings', {lang: 'auto'}).then(() => 1)`);
await js(`goHome(); 1`); await sleep(1000);
process.exit(0);
