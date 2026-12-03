#!/bin/sh
# 지금까지 쌓인 통계 보기: stats-data 브랜치의 요약(하루 한 번 갱신)과 지금 값. gh 로그인 필요.
#   ./scripts/stats.sh
R=ghdtjdwn/oh-my-message
gh api "repos/$R/contents/STATS.md?ref=stats-data" -H "Accept: application/vnd.github.raw" 2>/dev/null || echo "(아직 쌓인 기록 없음: Actions의 stats 워크플로가 하루 한 번 만듦)"
echo; echo "## 지금"
gh api "repos/$R/releases" --jq '.[]|.tag_name as $t|.assets[]|"- \($t)/\(.name): \(.download_count)"'
gh api "repos/$R/traffic/views" --jq '"- 방문(14일): \(.count)회 / \(.uniques)명"' 2>/dev/null
gh api "repos/$R/traffic/clones" --jq '"- 복제(14일): \(.count)회 / \(.uniques)곳"' 2>/dev/null
gh api "repos/$R/traffic/popular/referrers" --jq '.[]|"- 유입 \(.referrer): \(.count)회 / \(.uniques)명"' 2>/dev/null
