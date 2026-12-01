// 인스타 상주 도우미: instagram-cli 설치본의 InstagramClient로 한 번 로그인해 두고 서버(omm serve)의 요청을 처리하며,
// 실시간(MQTT) 연결로 새 메시지를 바로 알린다. 명령마다 instagram-cli를 새로 띄우면 3초씩 걸리고,
// 사용자 이름표가 비어 보낸 사람이 "User_<번호>"로 나오기 때문.
//   node igd.mjs <instagram-cli dist 폴더> <username>
// 입력(한 줄 JSON): {"id":1,"op":"inbox"} | {"id":2,"op":"read","thread":"…","limit":20,"seen":true}
//                   | {"id":3,"op":"send","thread":"…","text":"…"}
// 출력(한 줄 JSON): {"id":1,"data":…} | {"id":1,"error":"…"}
//                   | {"event":"ready","user":"…","inbox":[…]} | {"event":"message","thread":"…","msg":{…}} | {"event":"error","error":"…"}
import fs from "node:fs";
import path from "node:path";
import readline from "node:readline";

const [dir, user] = process.argv.slice(2);
const out = o => process.stdout.write(JSON.stringify(o) + "\n");
const chunk = fs.readdirSync(dir).find(f => f.startsWith("chunk-") && fs.readFileSync(path.join(dir, f), "utf8").includes("initializeRealtime"));
if (!chunk) { out({event: "error", error: "instagram-cli client not found"}); process.exit(1); }
const { b: InstagramClient } = await import(path.join(dir, chunk));
const client = new InstagramClient(user);
const res = await client.loginBySession({initializeRealtime: true});
if (!res?.success) { out({event: "error", error: res?.error || "login failed"}); process.exit(1); }
const me = String(client.ig.state.cookieUserId);

// 사용자 번호 → 표시 이름(이름이 없으면 아이디). instagram-cli의 이름표(userCache)에도 넣어 메시지 변환이 이 이름을 쓰게 함
const nameOf = u => u.full_name || u.username || `User_${u.pk}`;
function learn(users) {
  for (const u of users || []) client.userCache.set(String(u.pk), nameOf(u));
}

async function inbox() {
  const items = await client.ig.feed.directInbox().items();  // 첫 페이지(최근 약 20개)
  for (const t of items) learn(t.users);
  return items.map(t => {
    const others = (t.users || []).filter(u => String(u.pk) !== me);
    return {id: t.thread_id, title: t.thread_title || (others.length ? others.map(nameOf).join(", ") : "You"),
            group: !!t.is_group || others.length > 1, unread: t.read_state === 1,
            last: t.last_permanent_item?.item_id ?? null, ts: Number(t.last_activity_at) / 1000};
  });
}

// instagram-cli가 "[Unsupported Type: xma_clip]"처럼 두는 공유 메시지는 종류만(화면이 "릴스" 등으로 보여 줌)
const KIND = {xma_clip: "reel", clip: "reel", xma_reel_share: "reel", reel_share: "reel", xma_media_share: "post", media_share: "post",
              xma_story_share: "story", story_share: "story", xma_profile: "profile", profile: "profile", voice_media: "voice",
              animated_media: "gif", raven_media: "photo"};
const shared = s => { const u = /^\[Unsupported Type: (\w+)\]$/.exec(s || ""); return u && `[${KIND[u[1]] || "attachment"}]`; };
const text = m => shared(m.text)
  || (m.itemType === "text" ? m.text
    : m.itemType === "link" ? (m.link?.url || m.text || "[link]")
    : m.itemType === "media" ? (m.media?.video_versions ? "[video]" : "[photo]")
    : (m.text || `[${m.itemType}]`));
const norm = m => ({id: m.id, ts: new Date(m.timestamp).toISOString(), me: !!m.isOutgoing,
                    from: m.isOutgoing ? null : client.userCache.get(String(m.userId)) ?? m.username, msg: text(m)});

async function read(thread, limit, seen) {
  // 한 페이지(10여 개, 오래된 것 → 최신)씩: 모자라면 이전 페이지를 더 읽음(맨 위로 올려 더 볼 때 최대 200개)
  let {messages, cursor} = await client.getMessages(thread);
  for (let i = 0; i < 25 && messages.length < limit && cursor; i++) {
    const older = await client.getMessages(thread, cursor);
    messages = [...older.messages, ...messages];
    cursor = older.cursor;
  }
  messages = messages.slice(-limit);
  // 받은편지함 첫 페이지 밖의 사람은 이름표에 없음: 한 번만 프로필을 받아 채움(최대 5명)
  const unknown = [...new Set(messages.filter(m => !m.isOutgoing && !client.userCache.has(String(m.userId))).map(m => String(m.userId)))];
  for (const pk of unknown.slice(0, 5)) {
    try { learn([await client.ig.user.info(pk)]); } catch { /* 이름 없이 둠 */ }
  }
  const last = messages.at(-1);
  if (seen && last && !last.isOutgoing) client.markThreadAsSeen(thread, last.id).catch(() => {});  // 인스타 앱처럼 열면 읽음
  return messages.map(norm);
}

const ops = {
  inbox: () => inbox(),
  read: c => read(c.thread, Math.max(1, Math.min(200, c.limit || 20)), !!c.seen),
  send: c => client.sendMessage(c.thread, c.text).then(() => true),
};

readline.createInterface({input: process.stdin}).on("line", async line => {
  let c;
  try { c = JSON.parse(line); } catch { return; }
  try {
    if (!ops[c.op]) throw new Error("unknown op " + c.op);
    out({id: c.id, data: await ops[c.op](c)});
  } catch (e) {
    out({id: c.id, error: String(e?.message || e).slice(0, 300)});
  }
}).on("close", () => process.exit(0));  // 서버가 끝나면 같이 끝남

client.on("message", m => { if (m?.threadId) out({event: "message", thread: String(m.threadId), msg: norm(m)}); });
client.on("realtimeStatus", s => { if (s === "disconnected" || s === "error") { out({event: "error", error: "realtime " + s}); process.exit(2); } });
// 받은편지함으로 이름표를 채우고 준비 신호에 실어 보냄(서버가 방 목록을 바로 가짐)
out({event: "ready", user, inbox: await inbox().catch(() => null)});
