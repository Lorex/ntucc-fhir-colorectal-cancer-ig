#!/usr/bin/env bash
# 轉譯 CQL 並以 cql-execution 執行測試個案。
#
# 需求：Java 17 以上、Node 20 以上、curl。不需要先跑 sushi，也不讀寫 ~/.fhir/packages。
#
# 用法：
#   tools/cql-test/run.sh                 執行 tools/cql-test/tests/ 下所有 *.test.js
#   tools/cql-test/run.sh tests/a.test.js 只執行指定的測試檔（路徑相對於 tools/cql-test 或絕對路徑）
#
# 會被轉譯的 CQL：<IG>/input/cql、tools/cql-test/vendor/*/（別的 IG 提供的 library 原始檔副本）、
# CQL_EXTRA_DIRS、tools/cql-test/cql（測試用 library）。
#
# 環境變數：
#   IG_ROOT          IG 根目錄，預設為本腳本上兩層
#   CQL_EXTRA_DIRS   額外的 CQL 原始檔目錄，以冒號分隔
#   JAVA             java 執行檔，預設 java
set -euo pipefail

TOOL="$(cd "$(dirname "$0")" && pwd)"
IG_ROOT="${IG_ROOT:-$(cd "$TOOL/../.." && pwd)}"
WORK="$TOOL/.work"
JAVA="${JAVA:-java}"
CQL_TRANSLATOR_VERSION=3.26.0
COURSIER_URL="https://github.com/coursier/coursier/releases/download/v2.1.25-M26/coursier.jar"
COURSIER_SHA256=97647d0378b877db2552a29caec075de1bae86375f0343ba82cf52d69193eb5e

sha256() { if command -v sha256sum >/dev/null; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }

mkdir -p "$WORK"

# 1. Node 相依套件
#    本 IG 的 Node 相依套件（SUSHI、cql-execution、cql-exec-fhir）統一裝在 ig/tools/node_modules。
if [ ! -d "$TOOL/../node_modules/cql-execution" ]; then
  npm ci --no-audit --no-fund --prefix "$TOOL/.."
fi

# 2. CQL 轉譯器（cql-to-elm），只在第一次下載
if [ ! -s "$WORK/classpath.txt" ]; then
  curl -fsSL -o "$WORK/coursier.jar" "$COURSIER_URL"
  [ "$(sha256 "$WORK/coursier.jar")" = "$COURSIER_SHA256" ] || { echo "coursier.jar 檢查碼不符" >&2; rm -f "$WORK/coursier.jar"; exit 1; }
  "$JAVA" -jar "$WORK/coursier.jar" fetch --classpath "info.cqframework:cql-to-elm-cli:$CQL_TRANSLATOR_VERSION" \
    --force-version ca.uhn.hapi.fhir:hapi-fhir-structures-r5:8.2.0 \
    --force-version ca.uhn.hapi.fhir:hapi-fhir-structures-r4:8.2.0 \
    --force-version ca.uhn.hapi.fhir:hapi-fhir-structures-dstu3:8.2.0 \
    --force-version ca.uhn.hapi.fhir:hapi-fhir-structures-dstu2:8.2.0 \
    --force-version ca.uhn.hapi.fhir:hapi-fhir-structures-hl7org-dstu2:8.2.0 \
    --force-version ca.uhn.hapi.fhir:hapi-fhir-converter:8.2.0 \
    --force-version ca.uhn.hapi.fhir:hapi-fhir-base:8.2.0 > "$WORK/classpath.txt"
fi

# 3. 把所有 CQL 原始檔集中到一個目錄：IG 的 input/cql、額外目錄、測試用 library。
#    include 的命名空間前綴（例如 hl7.fhir.uv.cql.FHIRHelpers、fhir.twcrlf.TWCRLFCommon）在
#    暫存副本中拿掉，讓轉譯器只靠檔名解析 include，不必讀 FHIR 套件快取。原始檔不會被修改。
rm -rf "$WORK/src" "$WORK/elm"
mkdir -p "$WORK/src" "$WORK/elm" "$WORK/home"
stage() {
  local dir="$1" file target
  [ -d "$dir" ] || return 0
  for file in "$dir"/*.cql; do
    [ -e "$file" ] || continue
    target="$WORK/src/$(basename "$file")"
    sed -E 's/^([[:space:]]*include[[:space:]]+)([A-Za-z0-9_]+\.)+([A-Za-z0-9_]+)([[:space:]])/\1\3\4/' "$file" > "$WORK/staged.tmp"
    if [ -e "$target" ] && ! cmp -s "$WORK/staged.tmp" "$target"; then
      echo "CQL 檔名衝突且內容不同：$file" >&2
      exit 1
    fi
    mv "$WORK/staged.tmp" "$target"
  done
}
stage "$IG_ROOT/input/cql"
for dir in "$TOOL"/vendor/*/; do
  stage "${dir%/}"
done
IFS=':' read -r -a extra_dirs <<< "${CQL_EXTRA_DIRS:-}"
for dir in "${extra_dirs[@]}"; do
  [ -n "$dir" ] && stage "$dir"
done
stage "$TOOL/cql"

# FHIRHelpers 4.0.1 的原始檔內建在轉譯器的 quick jar，取出來一起轉譯成 ELM。
quick_jar="$(tr ':' '\n' < "$WORK/classpath.txt" | grep -E '/quick-[^/]*\.jar$' | head -n 1)"
if command -v unzip >/dev/null; then
  unzip -p "$quick_jar" org/hl7/fhir/FHIRHelpers-4.0.1.cql > "$WORK/src/FHIRHelpers.cql"
else
  python3 -I -c 'import sys, zipfile; sys.stdout.buffer.write(zipfile.ZipFile(sys.argv[1]).read("org/hl7/fhir/FHIRHelpers-4.0.1.cql"))' "$quick_jar" > "$WORK/src/FHIRHelpers.cql"
fi
[ -s "$WORK/src/FHIRHelpers.cql" ] || { echo "無法從 $quick_jar 取出 FHIRHelpers-4.0.1.cql" >&2; exit 1; }

# 4. 轉譯。不帶 --root-dir：那個模式會載入 IG 的相依套件，轉譯器內建的套件管理員與新版
#    IG Publisher 的快取版本不同，會把 ~/.fhir/packages 整個清空。-Duser.home 是第二道保險，
#    萬一轉譯器仍去讀套件快取，用的也是 .work/home 底下的獨立目錄。
"$JAVA" -Duser.home="$WORK/home" -cp "$(cat "$WORK/classpath.txt")" org.cqframework.cql.cql2elm.cli.Main \
  --input "$WORK/src" --output "$WORK/elm" --format JSON --signatures Overloads \
  > "$WORK/translate.log" 2>&1 || true
grep -E '^(Error|Warning)|^TRANSLATE' "$WORK/translate.log" | grep -B1 -E '^(Error|Warning)' | grep -v '^--$' || true
if grep -qE '^Error|Translation failed|failed due to errors|ELM generation failed' "$WORK/translate.log"; then
  echo "CQL 轉譯失敗，完整訊息見 $WORK/translate.log" >&2
  exit 1
fi
for file in "$WORK/src"/*.cql; do
  name="$(basename "$file" .cql)"
  [ -s "$WORK/elm/$name.json" ] || { echo "沒有產生 $name 的 ELM，見 $WORK/translate.log" >&2; exit 1; }
done

# 5. 執行測試
cd "$TOOL"
if [ "$#" -gt 0 ]; then
  tests=("$@")
else
  tests=(tests/*.test.js)
fi
node lib/runner.js "$WORK/elm" "${tests[@]}"
