#!/usr/bin/env bash
# Builds the head and trunk with the developer kit and runs probe/programs with
# both, at three optimization levels. Run by .github/workflows/fork_ci.yaml of
# a throwaway branch.
set -uo pipefail
# The default Python, 3.10, rejects a relative link in the kit.
PY=$(ls -d /opt/hostedtoolcache/Python/3.1[2-9]*/x64/bin | sort -V | tail -1)
[[ -n $PY ]] || { echo "no newer Python"; ls /opt/hostedtoolcache/Python; exit 1; }
export PATH="$PY:$PATH"
python3 --version
# Without it, `carbon link` builds the runtimes again each time.
mkdir -p "$HOME/.cache"
export PYTHONUNBUFFERED=1
export CARBON_DEVKIT="$RUNNER_TEMP/kit"
OUT="$RUNNER_TEMP/out"
mkdir -p "$OUT"
git worktree add -q "$RUNNER_TEMP/trunk" origin/trunk
HEAD_C=$(python3 -B fork/devkit/kit.py build | tail -1) || exit 1
TRUNK_C=$(python3 -B fork/devkit/kit.py --repo "$RUNNER_TEMP/trunk" build | tail -1) || exit 1
export HEAD_C TRUNK_C OUT
echo "head compiler: $HEAD_C"; echo "trunk compiler: $TRUNK_C"

one() {  # one <who> <carbon> <level> <program>
  local who=$1 carbon=$2 level=$3 prog=$4 name files=() objects=() f g others log
  name=$(basename "$prog" .carbon)
  log="$OUT/$name.$who.$level"
  if [[ -d $prog ]]; then files=("$prog"/*.carbon); else files=("$prog"); fi
  : > "$log.txt"
  for f in "${files[@]}"; do
    others=(); for g in "${files[@]}"; do [[ $g == "$f" ]] || others+=("$g"); done
    local o; o="$log.$(basename "$f").o"
    if ! timeout 120 "$carbon" compile --verify-llvm-ir ${level:+--optimize=$level} \
      --output="$o" --output-last-input-only "${others[@]}" "$f" >> "$log.txt" 2>&1; then
      echo "COMPILE FAILED" >> "$log.txt"; return
    fi
    timeout 120 "$carbon" compile --phase=lower --dump-llvm-ir ${level:+--optimize=$level} \
      --output-last-input-only "${others[@]}" "$f" > "$log.$(basename "$f").ll" 2>&1
    objects+=("$o")
  done
  timeout 120 "$carbon" link --output="$log.bin" "${objects[@]}" >> "$log.txt" 2>&1 ||
    { echo "LINK FAILED" >> "$log.txt"; return; }
  timeout 20 "$log.bin" >> "$log.txt" 2>&1; echo "[exit $?]" >> "$log.txt"
}
for prog in probe/programs/*; do
  # The other machines only run probe/extra.py, with their SHARD.
  [[ -e $prog && $SHARD == 0 ]] || continue
  name=$(basename "$prog" .carbon)
  for level in debug none speed; do
    one head "$HEAD_C" $level "$prog"
    one trunk "$TRUNK_C" $level "$prog"
    for who in head trunk; do
      echo "=== $name $who $level"; cut -c1-400 "$OUT/$name.$who.$level.txt" | tail -40
    done
  done
done
if [[ -f probe/extra.py ]]; then echo "=== extra"; python3 -B probe/extra.py; fi
rm -f "$OUT"/*.o "$OUT"/*.bin
exit 0
