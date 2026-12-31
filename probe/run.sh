#!/usr/bin/env bash
# Throwaway probe of the base transfer.
set -uo pipefail
PY=$(ls -d /opt/hostedtoolcache/Python/3.1[2-9]*/x64/bin | sort -V | tail -1)
export PATH="$PY:$PATH"; mkdir -p "$HOME/.cache"
export PYTHONUNBUFFERED=1 CARBON_DEVKIT="$RUNNER_TEMP/kit"
OUT="$RUNNER_TEMP/out"; BIN="$RUNNER_TEMP/bin"; mkdir -p "$OUT" "$BIN"
KIT="python3 -B fork/devkit/kit.py"
python3 -B fork/conformance/runner.py --self-test > "$OUT/selftest.txt" 2>&1; echo "self-test $?" | tee -a "$OUT/selftest.txt"
$KIT build > "$OUT/build.txt" 2>&1; rc=$?; tail -60 "$OUT/build.txt"; [[ $rc == 0 ]] || exit 1
C=$(tail -1 "$OUT/build.txt")
git worktree add -q "$RUNNER_TEMP/trunk" "$(cat probe/base)"
$KIT --repo "$RUNNER_TEMP/trunk" build > "$OUT/build-trunk.txt" 2>&1; T=$(tail -1 "$OUT/build-trunk.txt")
one() { local c=$1 o=$2; shift 2; local objs=() u others v
  for u in "$@"; do others=(); for v in "$@"; do [[ $v == "$u" ]] || others+=("$v"); done
    timeout 120 "$c" compile --output="$BIN/$(basename "$u").o" --output-last-input-only "${others[@]}" "$u" || { echo "[compile $?]"; return; }
    objs+=("$BIN/$(basename "$u").o"); done
  timeout 120 "$c" link --output="$BIN/x.bin" "${objs[@]}" && timeout 20 "$BIN/x.bin"; echo "[exit $?]"; }
for f in probe/x/*.carbon; do n=$(basename "$f" .carbon); one "$T" x "$f" > "$OUT/x_$n.trunk.txt" 2>&1; one "$C" x "$f" > "$OUT/x_$n.head.txt" 2>&1; done
one "$T" x probe/two/lib.carbon probe/two/main.carbon > "$OUT/x_two.trunk.txt" 2>&1; one "$C" x probe/two/lib.carbon probe/two/main.carbon > "$OUT/x_two.head.txt" 2>&1
for g in probe/multi/*/; do n=$(basename "$g"); one "$T" x "$g"lib.carbon "$g"main.carbon > "$OUT/x_multi_$n.trunk.txt" 2>&1; one "$C" x "$g"lib.carbon "$g"main.carbon > "$OUT/x_multi_$n.head.txt" 2>&1; done
one "$T" x fork/conformance/programs/types/replace_unformed_object.carbon > "$OUT/x_unformed_object.trunk.txt" 2>&1
python3 -B probe/matrix.py "$C" "$T" "$BIN/matrix" > "$OUT/matrix.txt" 2>&1; tail -1 "$OUT/matrix.txt"
$KIT update > "$OUT/update.txt" 2>&1; tail -5 "$OUT/update.txt"
git diff -- toolchain > "$OUT/goldens.patch"; git diff --stat -- toolchain
for level in default none speed; do
  a=(--extra-compile-arg=--verify-llvm-ir); [[ $level != default ]] && a+=(--extra-compile-arg=--optimize=$level)
  $KIT conformance "${a[@]}" --out "$BIN/conf-$level" > "$OUT/conformance-$level.txt" 2>&1; echo "$level $?"; tail -9 "$OUT/conformance-$level.txt"
  mkdir -p "$OUT/logs-$level"; cp "$BIN/conf-$level"/logs/*{replace_base,replace_unformed,replace_cpp_base,replace_native_base,assign_through}* "$OUT/logs-$level/" 2>/dev/null
done
exit 0
