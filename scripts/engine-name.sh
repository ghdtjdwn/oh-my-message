#!/bin/sh
# 카카오톡 엔진(openkakao-cli + patches/openkakao-cli) 이름. 패치가 바뀌면 이름도 바뀜.
# install.sh는 이 이름의 미리 빌드한 파일을 GitHub 릴리스(engine)에서 받고, .github/workflows/engine.yml이 그 파일을 올림.
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
echo "openkakao-cli-$(cat "$ROOT/patches/openkakao-cli/TAG")-$(cat "$ROOT"/patches/openkakao-cli/*.patch | shasum -a 256 | cut -c1-12)"
