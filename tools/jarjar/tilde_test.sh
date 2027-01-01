#!/bin/bash
# Exercise the merge step without running Jar Jar's bytecode rewriting.
set -eu

runner="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
if [[ -z "${JAVA_HOME:-}" ]]; then
  if [[ "$(uname -s)" == Darwin ]]; then
    JAVA_HOME="$(/usr/libexec/java_home)"
  else
    JAVA_HOME="$(dirname "$(dirname "$(readlink -f "$(command -v jar)")")")"
  fi
fi
export JAVA_HOME
export JARJAR="$TEST_TMPDIR/copy-jar" RULES_FILE="" MERGE_META_INF_FILES=""
export OUTFILE="$TEST_TMPDIR/result.jar"
printf '%s\n' '#!/bin/bash' 'cp "$3" "$4"' > "$JARJAR"
chmod +x "$JARJAR"

mkdir "$TEST_TMPDIR/input"
cd "$TEST_TMPDIR/input"
touch build-data.properties
mkdir -p META-INF/services
printf 'provider\n' > META-INF/services/demo~
printf 'first' > 'test~'
printf 'second' > 'file with spaces~12'
printf 'ordinary' > 'test'
"$JAVA_HOME/bin/jar" cf ../first.jar build-data.properties META-INF/services/demo~ test 'test~' 'file with spaces~12'
bash "$runner" ../first.jar
test "$(unzip -p "$OUTFILE" 'test~')" = first
test "$(unzip -p "$OUTFILE" 'file with spaces~12')" = second
test "$(unzip -p "$OUTFILE" test)" = ordinary
test "$(unzip -p "$OUTFILE" 'META-INF/services/demo~')" = provider

"$JAVA_HOME/bin/jar" cf ../second.jar build-data.properties 'test~'
if bash "$runner" ../first.jar ../second.jar > "$TEST_TMPDIR/log"; then
  echo 'Expected duplicate entries to be rejected' >&2
  exit 1
fi
grep -q 'duplicate files' "$TEST_TMPDIR/log"
