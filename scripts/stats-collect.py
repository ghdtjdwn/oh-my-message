#!/usr/bin/env python3
"""GitHub 방문·복제·유입·릴리스 다운로드 수를 <폴더>/stats.json에 합쳐 쌓고 STATS.md 요약을 씀.
.github/workflows/stats.yml이 하루 한 번 돌림. 손으로: GH_TOKEN=… python3 scripts/stats-collect.py <폴더>"""
import json, os, subprocess, sys, datetime

REPO = "ghdtjdwn/oh-my-message"


def api(path, token):
    env = dict(os.environ, GH_TOKEN=token)
    r = subprocess.run(["gh", "api", f"repos/{REPO}/{path}".rstrip("/")], capture_output=True, text=True, env=env)
    if r.returncode:
        print(f"skip {path}: {r.stderr.strip()[:200]}")
        return None
    return json.loads(r.stdout)


def merge(old, new):
    """같은 날 값은 큰 쪽(14일 창이 겹쳐도 한 번만 셈)."""
    for k, v in new.items():
        o = old.get(k)
        old[k] = v if not o or v["count"] >= o["count"] else o
    return old


def main(out):
    path = os.path.join(out, "stats.json")
    data = json.load(open(path)) if os.path.exists(path) else {}
    today = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d")
    traffic = os.environ.get("TRAFFIC_TOKEN") or os.environ.get("GH_TOKEN", "")
    for kind in ("views", "clones"):
        r = api(f"traffic/{kind}", traffic)
        if r:
            days = {d["timestamp"][:10]: {"count": d["count"], "uniques": d["uniques"]} for d in r[kind]}
            data[kind] = dict(sorted(merge(data.get(kind, {}), days).items()))
    for kind in ("referrers", "paths"):
        r = api(f"traffic/popular/{kind}", traffic)
        if r is not None:
            data.setdefault(kind, {})[today] = r  # 최근 14일 합계를 날마다 기록
    rel = api("releases?per_page=100", os.environ.get("GH_TOKEN", ""))
    if rel:
        data.setdefault("downloads", {})[today] = {
            f"{x['tag_name']}/{a['name']}": a["download_count"] for x in rel for a in x["assets"]}
    repo = api("", os.environ.get("GH_TOKEN", ""))
    if repo:
        data.setdefault("repo", {})[today] = {k: repo[k] for k in ("stargazers_count", "forks_count", "subscribers_count", "open_issues_count")}
    json.dump(data, open(path, "w"), ensure_ascii=False, indent=1)
    open(os.path.join(out, "STATS.md"), "w").write(summary(data))
    print(summary(data))


def summary(data):
    L = ["# oh-my-message 통계", ""]
    for kind, name in (("views", "방문"), ("clones", "복제(설치할 때 생김)")):
        d = data.get(kind, {})
        if d:
            L.append(f"- {name}: {sum(v['count'] for v in d.values())}회, 날짜별 고유 합 {sum(v['uniques'] for v in d.values())} ({min(d)}~{max(d)})")
    dl = data.get("downloads", {})
    if dl:
        last = dl[max(dl)]
        s = lambda pre: sum(v for k, v in last.items() if k.startswith(pre))
        L.append(f"- 설치 {last.get('stats/install', 0)} · 업데이트 {last.get('stats/update', 0)} · 제거 {last.get('stats/uninstall', 0)} · 엔진 다운로드 {s('engine/')} ({max(dl)})")
    rp = data.get("repo", {})
    if rp:
        r = rp[max(rp)]
        L.append(f"- 별 {r['stargazers_count']} · 포크 {r['forks_count']} · 관심 {r['subscribers_count']} · 열린 이슈 {r['open_issues_count']}")
    ref = data.get("referrers", {})
    if ref and ref[max(ref)]:
        L += ["", f"유입 경로(최근 14일, {max(ref)})", ""] + [f"- {x['referrer']}: {x['count']}회 / {x['uniques']}명" for x in ref[max(ref)]]
    d = data.get("views", {})
    if d:
        L += ["", "| 날짜 | 방문 | 고유 | 복제 | 복제 고유 |", "|---|---|---|---|---|"]
        c = data.get("clones", {})
        for day in sorted(set(d) | set(c), reverse=True)[:60]:
            v, k = d.get(day, {}), c.get(day, {})
            L.append(f"| {day} | {v.get('count', 0)} | {v.get('uniques', 0)} | {k.get('count', 0)} | {k.get('uniques', 0)} |")
    return "\n".join(L) + "\n"


if __name__ == "__main__":
    main(sys.argv[1])
