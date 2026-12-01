// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// C++17 oracle for core_io_print_str_diff.carbon.

#include <cstdio>
#include <string>

static auto PrintStr(const std::string& s) -> void {
  std::fwrite(s.data(), 1, s.size(), stdout);
}

static auto EmitPattern(int steps, int seed) -> int {
  std::string buf;
  int state = seed;
  for (int i = 0; i < steps; ++i) {
    state = (state * 37 + 13) % 97;
    if (state % 3 == 0) {
      buf += "alpha-";
    } else if (state % 3 == 1) {
      buf += "beta:";
    } else {
      buf += "gamma/";
    }
  }
  PrintStr(buf);
  PrintStr("\n");
  return static_cast<int>(buf.size());
}

auto main() -> int {
  PrintStr("core-io-begin\n");
  PrintStr("");

  int n1 = EmitPattern(5, 7);
  int n2 = EmitPattern(8, 29);
  std::printf("%d\n", n1);
  std::printf("%d\n", n2);
  std::printf("%d\n", -1);

  PrintStr("core-io-end\n");
  return 0;
}
