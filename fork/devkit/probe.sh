#!/usr/bin/env bash
#
# Part of the Carbon Language project, under the Apache License v2.0 with LLVM
# Exceptions. See /LICENSE for license information.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# Records what Bazel's build of the toolchain looks like on disk, as the input
# for writing the packer. Not kept: the packer replaces it.
set -euo pipefail
OUT="$1"
mkdir -p "$OUT"
SCOPE='//toolchain/... + //common/... + //testing/...'
./scripts/run_bazel.py query "kind('cc_(binary|test) rule', $SCOPE)" \
  --output=label_kind > "$OUT/targets.txt"
./scripts/run_bazel.py build \
  //toolchain/testing:file_test //toolchain/install:carbon-busybox \
  //toolchain/install:install_data
./scripts/run_bazel.py info > "$OUT/info.txt"
./scripts/run_bazel.py aquery --output=jsonproto --include_commandline \
  --include_param_files \
  'mnemonic("Cpp.*", deps(//toolchain/testing:file_test + //toolchain/install:carbon-busybox))' \
  > "$OUT/aquery.json"
./scripts/run_bazel.py aquery --output=jsonproto --include_commandline \
  --include_param_files \
  "mnemonic('CppLink', kind('cc_(binary|test) rule', $SCOPE))" \
  > "$OUT/links.json"
ROOT="$(./scripts/run_bazel.py info execution_root)"
(cd "$ROOT" && find -L bazel-out/k8-fastbuild/bin \
  \( -name '*.a' -o -name '*.lo' -o -name '*.o' -o -name '*.params' \
  -o -name '*.h' -o -name '*.inc' -o -name '*.def' -o -name '*.cppmap' \
  -o -name '*.pcm' \) -printf '%s %p\n' 2>/dev/null) > "$OUT/files.txt" || true
ls -lL "$ROOT/bazel-out/k8-fastbuild/bin/toolchain/testing/" > "$OUT/ls.txt"
ls -lL "$ROOT/bazel-out/k8-fastbuild/bin/toolchain/install/" >> "$OUT/ls.txt"
ls -l "$ROOT" >> "$OUT/ls.txt"
du -shL "$HOME/llvm" >> "$OUT/ls.txt"
ls -l "$HOME/llvm" "$HOME/llvm/lib" "$HOME/llvm/include" >> "$OUT/ls.txt"
clang++ -v -x c++ -E /dev/null > /dev/null 2> "$OUT/clang-v.txt"
df -h > "$OUT/df.txt"
(cd "$OUT" && zstd -q --rm aquery.json links.json files.txt && ls -l)
