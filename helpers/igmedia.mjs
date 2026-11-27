// 인스타 DM으로 사진·동영상 보내기 (실험 기능, 기본 꺼짐).
// instagram-cli 2.1.0이 쓰는 direct_v2/threads/broadcast/configure_photo|configure_video 는 인스타가 폐기해 404가 난다.
// instagrapi(2026-05 캡처)가 정리한 새 흐름을 instagram-cli의 같은 로그인 세션·기기 정보로 그대로 따른다:
//   사진: rupload.facebook.com/messenger_image 업로드 → direct_v2/threads/broadcast/photo_attachment/
//   동영상: rupload.facebook.com/messenger_video 오프셋 조회·업로드 → direct_v2/threads/broadcast/raven_attachment/?video=1
// 사용: node igmedia.mjs <instagram-cli dist> <사용자> <스레드 id> <파일> photo|video [가로 세로 길이초]
// 출력: 성공이면 {"ok":true}, 실패면 {"error": "..."} 한 줄. 사진은 JPEG, 동영상은 H.264 mp4여야 함(서버가 변환해서 넘김).
import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";

const [dir, user, thread, file, kind, w = "720", h = "1280", dur = "1"] = process.argv.slice(2);
const done = obj => { console.log(JSON.stringify(obj)); process.exit(obj.ok ? 0 : 1); };
const fail = msg => done({error: String(msg).slice(0, 400)});

try {
  if (!/^\d+$/.test(thread || "")) fail("thread id must be numeric");
  const chunk = fs.readdirSync(dir).find(f => f.startsWith("chunk-") && fs.readFileSync(path.join(dir, f), "utf8").includes("initializeRealtime"));
  if (!chunk) fail("instagram-cli client not found");
  const {b: InstagramClient} = await import(path.join(dir, chunk));
  const client = new InstagramClient(user);
  const login = await client.loginBySession({initializeRealtime: false});
  if (!login?.success) fail(login?.error || "Instagram session not found: instagram-cli auth login");
  const ig = client.ig, st = ig.state;
  if (!st.authorization) fail("this instagram-cli session has no mobile authorization token; log in again");
  const uid = String(st.cookieUserId);
  const cookie = k => { try { return st.extractCookieValue(k); } catch { return null; } };
  // rupload 쪽은 인스타 모바일 전용 헤더를 거부하므로 instagrapi가 확인한 목록만 보냄
  const headers = {
    authorization: st.authorization, "ig-intended-user-id": uid, "ig-u-ds-user-id": uid,
    "accept-language": "en-US", priority: "u=6, i", "user-agent": st.appUserAgent,
    "x-fb-client-ip": "True", "x-fb-friendly-name": "undefined:media-upload", "x-fb-http-engine": "Tigon/MNS/TCP",
    "x-fb-request-analytics-tags": '{"network_tags":{"product":"567067343352427","surface":"undefined","request_category":"media_upload","purpose":"none","retry_attempt":"0"}}',
    "x-fb-rmd": "state=URL_ELIGIBLE", "x-fb-server-cluster": "True", "x-tigon-is-retry": "False", "x-ig-salt-ids": "51052545",
  };
  const mid = cookie("mid"), rur = cookie("rur");
  if (mid) headers["x-mid"] = mid;
  if (rur) headers["ig-u-rur"] = rur;
  const bytes = fs.readFileSync(file);
  const token = () => String(6800011111111111111n + BigInt(Math.floor(Math.random() * 88888888888888)) * 1000n);
  const mediaId = async res => {
    const text = await res.text();
    if (!res.ok) fail(`upload failed: ${res.status} ${text.slice(0, 200)}`);
    try { return String(JSON.parse(text).media_id); } catch { fail(`upload response has no media_id: ${text.slice(0, 200)}`); }
  };
  const api = async (url, form) => {
    try {
      const res = await ig.request.send({url, method: "POST", form});
      return res.body;
    } catch (e) {
      fail(`send failed: ${e?.response?.statusCode || ""} ${JSON.stringify(e?.response?.body || e?.message || e).slice(0, 300)}`);
    }
  };

  if (kind === "photo") {
    const entity = `fb_uploader_${Date.now()}`;
    const url = `https://rupload.facebook.com/messenger_image/${entity}`;
    const id = await mediaId(await fetch(url, {method: "POST", body: bytes, headers: {
      ...headers, image_type: "FILE_ATTACHMENT", "content-type": "application/octet-stream", offset: "0",
      "x-entity-length": String(bytes.length), "x-entity-name": entity, "x-entity-type": "image/jpeg"}}));
    const t = token();
    const body = await api("/api/v1/direct_v2/threads/broadcast/photo_attachment/", {
      _uuid: st.uuid, device_id: st.deviceId, action: "send_item", is_x_transport_forward: "false", is_shh_mode: "0",
      thread_ids: `[${thread}]`, send_attribution: "inbox", client_context: t, attachment_fbid: id, mutation_token: t,
      allow_full_aspect_ratio: "true", btt_dual_send: "false", is_ae_dual_send: "false", offline_threading_id: t});
    done(body?.status === "ok" ? {ok: true} : {error: JSON.stringify(body).slice(0, 300)});
  } else if (kind === "video") {
    const hex = crypto.randomBytes(16).toString("hex"), ms = Date.now();
    const entity = `${hex}-0-${bytes.length}-${ms}-${ms}`;
    const uploadId = String(Math.floor(1e11 + Math.random() * 9e11));
    const url = `https://rupload.facebook.com/messenger_video/${entity}`;
    const vh = {...headers, video_type: "FILE_ATTACHMENT", "segment-start-offset": "0", "segment-type": "3",
      ephemeral_media_view_mode: "2", ig_raven_metadata: "{}", x_fb_video_waterfall_id: `${uploadId}_${hex.slice(0, 12).toUpperCase()}_Mixed_0`};
    const probe = await fetch(url, {headers: vh});
    if (!probe.ok) fail(`upload offset failed: ${probe.status} ${(await probe.text()).slice(0, 200)}`);
    const offset = Number((await probe.json().catch(() => ({}))).offset || 0);
    const id = await mediaId(await fetch(url, {method: "POST", body: bytes.subarray(offset), headers: {
      ...vh, "content-type": "application/octet-stream", offset: String(offset),
      "x-entity-length": String(bytes.length), "x-entity-name": entity, "x-entity-type": "video/mp4"}}));
    const t = token(), now = Math.floor(Date.now() / 1000), width = Number(w), height = Number(h), length = Number(dur) || 1;
    const data = {
      _uuid: st.uuid, device_id: st.deviceId, recipient_users: "[]", view_mode: "permanent", has_camera_metadata: "1",
      camera_entry_point: "3", thread_ids: JSON.stringify([String(thread)]), reshare_mode: "allow_reshare", original_media_type: "2",
      send_attribution: "direct_composer", client_context: t, camera_session_id: crypto.randomUUID(), attachment_fbid: id,
      include_e2ee_mentioned_user_list: "1", hide_from_profile_grid: "false", timezone_offset: "0", client_shared_at: String(now),
      configure_mode: "2", source_type: "3", camera_position: "back", video_result: id, _uid: uid,
      composition_id: crypto.randomUUID(), mutation_token: t, creation_surface: "camera", has_ig_camera_edits: "false",
      capture_type: "normal", audience: "default", upload_id: uploadId, client_timestamp: String(now),
      media_transformation_info: JSON.stringify({width: String(width), height: String(height), x_transform: "0", y_transform: "0", zoom: "1.0", rotation: "0.0", background_coverage: "0.0"}),
      clips: [{length, source_type: "3", camera_position: "back"}], poster_frame_index: 0, length, audio_muted: false,
      edits: {filter_type: 0, filter_strength: 1.0}, extra: {source_width: width, source_height: height},
      device: {manufacturer: "Google", model: "sdk_gphone_arm64", android_version: 30, android_release: "11"},
    };
    const body = await api("/api/v1/direct_v2/threads/broadcast/raven_attachment/?video=1", {signed_body: "SIGNATURE." + JSON.stringify(data)});
    done(body?.status === "ok" ? {ok: true} : {error: JSON.stringify(body).slice(0, 300)});
  } else {
    fail("kind must be photo or video");
  }
} catch (e) {
  fail(e?.message || e);
}
