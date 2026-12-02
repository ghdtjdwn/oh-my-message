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

// 인스타 실시간 메시지(지금 인스타 방이 열려 있음): 화면에 이미 있는 글과 내용이 같아도 번호(id)가 새것이면 바로 보이고, 같은 번호는 한 번만
const dup = await js(`document.querySelector('.col .msg.hist .text')?.textContent`);
const count = `[...document.querySelectorAll('.col .msg .text')].filter(e => e.textContent === ${JSON.stringify(dup)}).length`;
const before = await js(count);
const live = `es.onmessage({data: JSON.stringify({type: "change", p: "i", room: cur.room, add: [{t: "10:00", from: "x", me: false, msg: ${JSON.stringify(dup)}, id: "live-1"}]})}); 1`;
await js(live);
check("Instagram realtime message with a repeated text shows at once", await js(count) === before + 1);
await js(live);
check("the same realtime message id is not shown twice", await js(count) === before + 1);

// 오래 열어 둔 방: 메시지가 400개를 넘으면 화면에는 300개만 남김
await js(`appendItems(cur, Array.from({length: 420}, (_, i) => ({t: "10:00", from: "x", me: false, msg: "bulk " + i}))); 1`);
check("a long-open chat keeps 300 message nodes", await js(`document.querySelectorAll('.col > .msg').length`) === 300, String(await js(`document.querySelectorAll('.col > .msg').length`)));

// 방을 빠르게 옮겨도 마지막에 고른 방이 그려짐(떠난 방 읽기는 서버가 건너뜀)
const last = await js(`(() => { const ks = rooms.filter(r => r.p === "k"); ks.slice(0, 4).forEach(r => openRoom(r)); return ks[3].title; })()`);
check("rapid switching ends on the last chat", await waitFor(`$("title").textContent === ${JSON.stringify(last)} && document.querySelectorAll('.col .msg.hist').length > 0`), last);
check("no loading indicator left behind", await waitFor(`!document.querySelector('.busy')`, 5000));

// 같은 이름 방(pick이 있음): 서버는 어느 쪽인지 몰라 pick 없이 '다시 읽어라'만 보냄 → 버리지 않고 지금 방을 다시 읽어야 함
await js(`window.__hist = 0; const apiSame = api; window.api = (u, b) => { if (u.startsWith("/history")) window.__hist++; return apiSame(u, b); }; cur.pick = 2; 1`);
await js(`es.onmessage({data: JSON.stringify({type: "change", p: cur.p, room: cur.room, messages: null})}); 1`);
check("a same-name chat re-reads on a change event without pick", await waitFor(`window.__hist === 1`, 3000), String(await js(`window.__hist`)));
await js(`es.onmessage({data: JSON.stringify({type: "change", p: cur.p, room: cur.room, pick: 1, messages: null})}); 1`); await sleep(500);
check("and ignores a change event for the other same-name chat", await js(`window.__hist`) === 1);
await js(`delete cur.pick; window.api = apiSame; 1`);

// 첨부 두 개 중 하나만 실패: 보내진 쪽은 표시해 두었다가, 대화를 통째로 다시 그릴 때 말풍선에서 빠짐(기록에 든 것과 두 번 보이지 않게)
await js(`(async () => { const realUp = upload; window.upload = async (r, f) => f.name === "ok.png" ? {name: "ok.png"} : {error: "nope"};
  const fs = [new File(["x"], "ok.png", {type: "image/png"}), new File(["y"], "bad.png", {type: "image/png"})];
  await deliver(cur, "", fs, mine("", fs)); window.upload = realUp; })()`);
const part = `(() => { const b = document.querySelector('.col > .msg.me:not(.hist)'); return b ? [b.querySelectorAll('.atts > *').length, b.querySelectorAll('.atts > .sent-ok').length, !!b.querySelector('.status.err')] : null; })()`;
check("a partly failed send marks what did go out", JSON.stringify(await js(part)) === "[2,1,true]", JSON.stringify(await js(part)));
await js(`renderHistory(cache.get(key(cur)) || [], cur); 1`);
check("a full redraw keeps only the failed attachment in that bubble", JSON.stringify(await js(part)) === "[1,0,true]", JSON.stringify(await js(part)));
await js(`document.querySelectorAll('.col > .msg.me:not(.hist)').forEach(e => { settled(e); e.remove(); }); pending.length = 0; 1`);

// 일부만 간 말풍선을 닫기: 보내진 첨부는 보낸 메시지로 남고, 못 보낸 것과 경고만 사라짐
await js(`(async () => { const realUp2 = upload; window.upload = async (r, f) => f.name === "ok.png" ? {name: "ok.png"} : {error: "nope"};
  const fs = [new File(["x"], "ok.png", {type: "image/png"}), new File(["y"], "bad.png", {type: "image/png"})];
  await deliver(cur, "", fs, mine("", fs)); window.upload = realUp2; })()`);
await js(`[...document.querySelectorAll('.col .status.err > button')].find(b => b.textContent === "Dismiss").click(); 1`);
check("Dismiss on a partly sent bubble keeps what was sent as a normal message", JSON.stringify(await js(`(() => { const all = [...document.querySelectorAll('.col > .msg.me')]; const b = all[all.length - 1]; return [b.classList.contains("hist"), b.querySelectorAll('.atts > *').length, !!b.querySelector('.status'), document.querySelectorAll('.col > .msg.me:not(.hist)').length]; })()`)) === "[true,1,false,0]");
await js(`pending.length = 0; 1`);

// 다시 시도 버튼: 앞선 전송이 줄 서 있어 화면이 안 바뀔 때 두 번 눌러도 한 번만 다시 보냄
const typeAndSend = t => js(`(() => { const e = $("t"); e.value = ${JSON.stringify("__T__")}; e.dispatchEvent(new Event("input")); $("send").click(); })()`.replace("__T__", t));
await js(`window.__sends = []; window.__reply = () => ({error: "nope"}); const apiSend = api;
  window.api = async (u, b) => { if (u !== "/send") return apiSend(u, b); window.__sends.push(b.text); await new Promise(f => setTimeout(f, 400)); return window.__reply(b); }; 1`);
await typeAndSend("retry once");
check("a failed send shows Retry", await waitFor(`document.querySelector('.col .status.err > button')?.textContent === "Retry"`));
await js(`(() => { const b = document.querySelector('.col .status.err > button'); b.click(); b.click(); })()`); await sleep(1500);
check("clicking Retry twice sends once more, not twice", await js(`window.__sends.length`) === 2, String(await js(`window.__sends.length`)));
await js(`document.querySelectorAll('.col > .msg.me:not(.hist)').forEach(e => { settled(e); e.remove(); }); pending.length = 0; window.__sends = []; 1`);

// 보내졌을 수 있음: 버튼은 '다시 보내기', 다시 읽은 대화에 그 글이 있으면 경고가 사라짐
await js(`window.__reply = () => ({error: "The message may have been sent, but it didn't show up in time. Check the chat in KakaoTalk before sending it again, so it isn't sent twice.", maybe_sent: true}); 1`);
await typeAndSend("maybe gone");
check("a may-have-been-sent result offers Send again, not Retry", await waitFor(`document.querySelector('.col .status.err > button')?.textContent === "Send again"`));
await js(`appendItems(cur, [{t: "10:00", from: null, me: true, msg: "maybe gone"}]); 1`);
check("when the chat shows the message after all, the warning goes away and it is shown once", await js(`!document.querySelector('.col .status.err') && [...document.querySelectorAll('.col .msg .text')].filter(e => e.textContent === "maybe gone").length === 1`));

// 파일은 확실히 실패, 글은 보내졌을 수 있음: 다시 시도는 파일만 다시 보냄(글이 두 번 가지 않게)
await js(`window.__ups = 0; const upMix = upload; window.upload = async (r, f) => { window.__ups++; return {error: "nope"}; }; window.__sends = [];
  (async () => { const fs = [new File(["x"], "bad.png", {type: "image/png"})]; await deliver(cur, "mixed text", fs, mine("mixed text", fs)); })(); 1`);
check("mixed failure shows Retry", await waitFor(`document.querySelector('.col .status.err > button')?.textContent === "Retry"`));
await js(`document.querySelector('.col .status.err > button').click(); 1`); await sleep(1200);
check("Retry re-sends only the file that failed for sure", await js(`window.__ups`) === 2 && await js(`window.__sends.length`) === 1, `uploads ${await js(`window.__ups`)}, text sends ${await js(`window.__sends.length`)}`);
await js(`window.upload = upMix; window.api = apiSend; document.querySelectorAll('.col > .msg.me:not(.hist)').forEach(e => { settled(e); e.remove(); }); pending.length = 0; 1`);

// 닫기: 경고만 남은 말풍선을 다시 보내지 않고 치울 수 있음
await js(`window.__reply = () => ({error: "The message may have been sent, but it didn't show up in time. Check the chat in KakaoTalk before sending it again, so it isn't sent twice.", maybe_sent: true}); window.__sends = [];
  window.api = async (u, b) => { if (u !== "/send") return apiSend(u, b); window.__sends.push(b.text); return window.__reply(b); }; 1`);
await typeAndSend("dismiss me");
check("an uncertain send offers Dismiss next to Send again", await waitFor(`[...document.querySelectorAll('.col .status.err > button')].map(b => b.textContent).join("|") === "Send again|Dismiss"`), String(await js(`[...document.querySelectorAll('.col .status.err > button')].map(b => b.textContent).join("|")`)));
await js(`[...document.querySelectorAll('.col .status.err > button')].find(b => b.textContent === "Dismiss").click(); 1`); await sleep(1300);
check("Dismiss removes the bubble without sending again", await js(`!document.querySelector('.col > .msg.me:not(.hist)') && window.__sends.length === 1 && !(unsent.get(key(cur)) || []).length && !pending.some(p => p.confirm)`), `sends ${await js(`window.__sends.length`)}`);
await js(`window.api = apiSend; pending.length = 0; 1`);

// 보내고 바로 다른 방으로 감 → 그 전송이 실패: 사이드바에 표시되고, 그 방으로 돌아오면 말풍선과 오류·다시 시도가 그대로 있음
await js(`window.__reply = () => ({error: "nope"}); const apiLeave = api;
  window.api = async (u, b) => { if (u !== "/send") return apiLeave(u, b); await new Promise(f => setTimeout(f, 600)); return window.__reply(b); }; 1`);
const home = await js(`key(cur)`);
await typeAndSend("left behind");
await js(`openRoom(rooms.find(r => r.p === "k" && key(r) !== ${JSON.stringify(home)})); 1`); await sleep(1500);
check("a send that fails after you left marks that chat in the sidebar", await js(`!!document.querySelector('#rooms .room.failed')`));
await js(`openRoom(rooms.find(r => key(r) === ${JSON.stringify(home)})); 1`);
check("coming back shows the failed message with its error and Retry", await waitFor(`[...document.querySelectorAll('.col > .msg.me:not(.hist)')].some(b => b.querySelector('.text')?.textContent === "left behind" && b.querySelector('.status.err > button')?.textContent === "Retry")`) && await js(`!document.querySelector('#rooms .room.failed')`));
await js(`window.__reply = () => ({ok: true}); document.querySelector('.col .status.err > button').click(); 1`);
check("Retry from there sends it and the bubble becomes a normal message", await waitFor(`!document.querySelector('.col .status') && !document.querySelector('.col > .msg.me:not(.hist)')`, 5000));
await js(`window.api = apiLeave; pending.length = 0; 1`);

// 첨부 둘: 하나는 확실히 실패, 하나는 보내졌을 수 있음 → 다시 시도는 실패한 것만 보내고, 보내졌을 수 있다는 경고는 그대로 남음
await js(`window.__ups = []; const upHeld = upload; window.__fail = true;
  window.upload = async (r, f) => { window.__ups.push(f.name); return f.name === "maybe.png" ? {error: "may", maybe_sent: true} : window.__fail ? {error: "nope"} : {name: f.name}; };
  (async () => { const fs = [new File(["x"], "maybe.png", {type: "image/png"}), new File(["y"], "bad.png", {type: "image/png"})]; await deliver(cur, "", fs, mine("", fs)); })(); 1`);
check("mixed attachments show Retry", await waitFor(`document.querySelector('.col .status.err > button')?.textContent === "Retry"`));
await js(`window.__fail = false; document.querySelector('.col .status.err > button').click(); 1`);
check("after the retry only the may-have-been-sent warning is left, with Send again", await waitFor(`document.querySelectorAll('.col .status.err .errcard').length === 1 && document.querySelector('.col .status.err > button')?.textContent === "Send again"`, 5000), JSON.stringify(await js(`window.__ups`)));
check("the uncertain attachment was not uploaded again by Retry", JSON.stringify(await js(`window.__ups`)) === '["maybe.png","bad.png","bad.png"]', JSON.stringify(await js(`window.__ups`)));
await js(`window.upload = upHeld; document.querySelectorAll('.col > .msg.me:not(.hist)').forEach(b => { settled(b); b.remove(); }); pending.length = 0; 1`);

// 보내기: 내 메시지가 한 번만 보임
const text = "demo send " + Date.now();
await js(`(() => { const t = $("t"); t.value = ${JSON.stringify(text)}; t.dispatchEvent(new Event("input")); $("send").click(); })()`);
check("sent message appears", await waitFor(`[...document.querySelectorAll('.col .msg .text')].some(e => e.textContent === ${JSON.stringify(text)})`));
check("send finishes without an error", await waitFor(`!document.querySelector('.col .status')`));
await sleep(2500);  // 보낸 뒤 다시 읽혀도 중복되지 않는지
check("sent message shows once", await js(`[...document.querySelectorAll('.col .msg .text')].filter(e => e.textContent === ${JSON.stringify(text)}).length`) === 1);

// 설정: 방을 열어 두는 스위치가 저장되고, 켜면 앱을 떠날 때 서버에 알림
await js(`$("keepwin").click(); 1`);
check("keep-chats-open switch saves", await waitFor(`$("keepwin").classList.contains("on")`) && (await js(`api("/settings").then(d => d.keep_windows)`)) === true);
await js(`window.__leave = 0; const realApi = api; window.api = (u, b) => { if (u === "/leave") window.__leave++; return realApi(u, b); }; window.dispatchEvent(new Event("blur")); 1`);
check("leaving the app reports it when the switch is on", await js(`window.__leave`) === 1);
await js(`$("keepwin").click(); 1`); await waitFor(`!$("keepwin").classList.contains("on")`);
await js(`window.dispatchEvent(new Event("blur")); 1`);
check("and not when it is off", await js(`window.__leave`) === 1);

// 서버에 닿지 못할 때: 브라우저 원문("TypeError: Load failed") 대신 읽을 수 있는 안내. 보내는 중이었으면 '보내졌을 수 있음'
const lost = JSON.parse(await js(`(async () => { const realFetch = window.fetch; window.fetch = () => Promise.reject(new TypeError("Load failed"));
  const a = await api("/rooms"), b = await api("/send", {p: "k", room: "x", text: "y"}), c = await upload({p: "k", room: "x"}, new File(["x"], "a.png"));
  window.fetch = realFetch; return JSON.stringify([a, b, c]); })()`));
check("a lost connection gives readable messages", lost[0].error.startsWith("Lost the connection to oh-my-message") && !lost[0].maybe_sent && lost[1].error.startsWith("Lost the connection while sending") && lost[1].maybe_sent === true && lost[2].maybe_sent === true && !lost.some(x => /TypeError/.test(x.error)));

// 건너뛴 보조 확인 직후 앱으로 돌아옴: '방금 읽음'으로 치지 않고 바로 다시 읽음. 실제로 읽은 직후에는 두 번 읽지 않음
await js(`stopPolling(); 1`);  // 이 묶음은 읽기 횟수를 세므로 15초 주기 확인이 끼어들지 않게 멈춤
await js(`window.__h = []; const apiBack = api; window.__skip = true;
  window.api = async (u, b) => { if (u.startsWith("/history") && !b) { window.__h.push(u.includes("poll=1") ? "poll" : "read"); if (window.__skip) return {skipped: true}; } return apiBack(u, b); }; 1`);
await js(`refresh(cur, true).then(() => { window.__skip = false; window.dispatchEvent(new Event("focus")); document.dispatchEvent(new Event("visibilitychange")); }); 1`);
await sleep(1500);
check("coming back right after a skipped poll reads the chat once", JSON.stringify(await js(`window.__h`)) === '["poll","read"]', JSON.stringify(await js(`window.__h`)));
await js(`window.dispatchEvent(new Event("focus")); 1`); await sleep(600);
check("and not again within two seconds of a real read", (await js(`window.__h.length`)) === 2, JSON.stringify(await js(`window.__h`)));
// 보조 확인이 오가는 도중에 돌아옴: 그 확인이 건너뛰어져도, 끝난 뒤 한 번 더 읽음
await sleep(2200);
await js(`window.__h = []; window.__skip = true;
  window.api = async (u, b) => { if (u.startsWith("/history") && !b) { const poll = u.includes("poll=1"); window.__h.push(poll ? "poll" : "read"); if (poll) { await new Promise(f => setTimeout(f, 300)); return {skipped: true}; } } return apiBack(u, b); };
  refresh(cur, true); setTimeout(() => { window.dispatchEvent(new Event("focus")); document.dispatchEvent(new Event("visibilitychange")); }, 60); 1`);
await sleep(1500);
check("coming back while a poll is in flight reads once after it", JSON.stringify(await js(`window.__h`)) === '["poll","read"]', JSON.stringify(await js(`window.__h`)));
// 읽는 도중에 보조 확인이 겹침: 끝난 뒤의 한 번도 보조 확인으로 감(서버가 사용자가 카톡에 있을 때 건너뛸 수 있게). 진짜 요청이 겹치면 진짜 읽기로
await sleep(2200);
await js(`window.__h = []; window.api = async (u, b) => { if (u.startsWith("/history") && !b) { window.__h.push(u.includes("poll=1") ? "poll" : "read"); await new Promise(f => setTimeout(f, 250)); } return apiBack(u, b); };
  refresh(cur); setTimeout(() => refresh(cur, true), 50); 1`);
await sleep(1500);
check("a poll that overlaps a read is repeated as a poll", JSON.stringify(await js(`window.__h`)) === '["read","poll"]', JSON.stringify(await js(`window.__h`)));
await js(`window.__h = []; refresh(cur, true); setTimeout(() => refresh(cur, true), 40); setTimeout(() => refresh(cur), 80); 1`);
await sleep(1500);
check("a real refresh that overlaps is repeated as a real read", JSON.stringify(await js(`window.__h`)) === '["poll","read"]', JSON.stringify(await js(`window.__h`)));
await js(`startPolling(cur); 1`);
await js(`window.api = apiBack; 1`);

// 홈으로: 대화 영역이 비고 새로 고침 줄도 사라짐
await js(`goHome(); 1`);
check("home hides the refresh row", await js(`!document.querySelector('.reload-row')`));
check("js errors: none", errors.length === 0, errors.join(" | "));
process.exit(failed ? 1 : 0);
