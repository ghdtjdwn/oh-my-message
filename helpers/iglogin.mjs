// 인스타 로그인 도우미: instagram-cli 설치본의 InstagramClient로 로그인한다. 2단계 인증(인증 앱·SMS·백업 코드),
// 이메일·전화 보안 코드, 보안 확인(checkpoint) 코드는 로그인 요청 뒤에야 오므로 같은 클라이언트를 살려 둔 채 코드를 받는다.
// 비밀번호는 실행 인자가 아니라 표준 입력으로 받는다(같은 Mac의 ps에 보이지 않게).
//   node iglogin.mjs <instagram-cli dist 폴더>
// 입력(한 줄 JSON): {"op":"login","username":"…","password":"…"} | {"op":"code","code":"…"}
// 출력(한 줄 JSON): {"status":"success","user":"…"} | {"status":"code","message":"…"} | {"status":"error","error":"…"}
import fs from "node:fs";
import path from "node:path";
import readline from "node:readline";

const [dir] = process.argv.slice(2);
const out = o => process.stdout.write(JSON.stringify(o) + "\n");
const chunk = fs.readdirSync(dir).find(f => f.startsWith("chunk-") && fs.readFileSync(path.join(dir, f), "utf8").includes("submitLoginCode"));
if (!chunk) { out({status: "error", error: "instagram-cli client not found"}); process.exit(1); }
const { b: InstagramClient } = await import(path.join(dir, chunk));
const msg = e => (e instanceof Error ? e.message : String(e)).slice(0, 300);

let client, user, mode;  // mode: 코드를 기다리는 종류("two_step" | "challenge")

// 로그인 결과가 성공이어도 세션이 실제로 쓰이는지 확인(저장된 계정 이름만 보고 성공이라 하지 않음)
async function verified() {
  try {
    await client.ig.account.currentUser();
    return {status: "success", user};
  } catch (e) {
    return {status: "error", error: "Logged in, but Instagram rejected the session: " + msg(e)};
  }
}

async function challenge() {
  try {
    await client.startChallenge();  // 인스타가 고른 방법(이메일·SMS)으로 코드를 보냄
  } catch (e) {
    return {status: "error", error: "Instagram wants to confirm this login. Open the Instagram app on your phone, tap \"This was me\" if it asks, then log in again here. (" + msg(e) + ")"};
  }
  mode = "challenge";
  return {status: "code", message: "Instagram sent a security code to your email or phone. Enter it below."};
}

async function outcome(r) {
  if (r.success) return verified();
  if (r.verificationMessage) { mode = "two_step"; return {status: "code", message: r.verificationMessage}; }
  if (r.checkpointError) return challenge();
  return {status: "error", error: r.error || "Login failed."};
}

async function handle(o) {
  if (o.op === "login") {
    user = String(o.username || "").trim().replace(/^@/, "");
    client = new InstagramClient(user);
    await client.configManager.initialize();  // 로그인 성공 시 설정 파일에 계정을 쓰므로 기존 설정부터 읽음
    mode = undefined;
    return outcome(await client.login(user, String(o.password || ""), {initializeRealtime: false}));
  }
  if (o.op === "code") {
    const code = String(o.code || "").replace(/[\s-]+/g, "");
    if (!client || !mode) return {status: "error", error: "No login in progress. Log in again."};
    if (!/^\d{6,8}$/.test(code)) return {status: "code", message: "Enter the 6-digit code (or an 8-digit backup code)."};
    // 틀린 코드면 같은 단계에 머묾(인스타가 대기 상태를 유지하므로 다시 입력 가능)
    const r = mode === "challenge" ? await client.sendChallengeCode(code) : await client.submitLoginCode(code);
    if (r.success) return verified();
    return {status: "code", message: "That code didn't work: " + (r.error || "try again") + ". Enter the latest code."};
  }
  return {status: "error", error: "unknown op"};
}

for await (const line of readline.createInterface({input: process.stdin})) {
  let r;
  try {
    r = await handle(JSON.parse(line));
  } catch (e) {
    r = {status: "error", error: msg(e)};
  }
  out(r);
  if (r.status !== "code") break;  // 성공·실패면 끝냄. 코드를 기다릴 때만 살아 있음
}
process.exit(0);
