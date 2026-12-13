#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
javac -encoding UTF-8 -d "$temp" app/src/main/java/io/github/gpttest/timecount/TimeMath.java scripts/TimeMathTest.java
java -cp "$temp" io.github.gpttest.timecount.TimeMathTest
