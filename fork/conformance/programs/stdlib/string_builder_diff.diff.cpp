// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// C++17 oracle for stdlib/string_builder_diff.carbon.

#include <cstdint>
#include <cstdio>
#include <string>
#include <string_view>

static auto StepSeed(int s) -> int { return (s * 1103 + 12345) % 65521; }

static auto BoolBit(bool b) -> int { return b ? 1 : 0; }

static auto HashStr(std::string_view s) -> int {
  int h = 5381;
  for (std::size_t i = 0; i < s.size(); ++i) {
    h = (h * 33 + static_cast<unsigned char>(s[i])) % 1000003;
  }
  return h;
}

static auto PrintStr(std::string_view s) -> void {
  for (char c : s) {
    std::putchar(static_cast<unsigned char>(c));
  }
  std::putchar('\n');
}

static auto ByteAtU8(std::string_view s, std::uint8_t idx) -> int {
  return static_cast<unsigned char>(s[idx]);
}

auto main() -> int {
  const std::string_view tokens[6] = {"ca", "rb", "on", "01", "Z_", "\xC3\xA9"};
  int state = 4099;

  std::string buf_a;
  std::string buf_b;
  for (int i = 0; i < 10; ++i) {
    state = StepSeed(state);
    buf_a += tokens[state % 6];
    state = StepSeed(state);
    buf_b += tokens[state % 6];
  }

  std::string_view view_a = buf_a;
  std::string_view view_b = buf_b;
  std::printf("%d\n", static_cast<int>(buf_a.size()));
  std::printf("%d\n", static_cast<int>(buf_b.size()));
  std::printf("%d\n", HashStr(view_a));
  std::printf("%d\n", HashStr(view_b));

  std::printf("%d\n", BoolBit(buf_a == buf_b));
  std::printf("%d\n", BoolBit(buf_a != buf_b));
  std::printf("%d\n", BoolBit(buf_a < buf_b));
  std::printf("%d\n", BoolBit(buf_a <= view_a));
  std::printf("%d\n", BoolBit(view_a > buf_b));
  std::printf("%d\n", BoolBit(buf_b >= view_b));

  std::string printable = "xy";
  for (int k = 0; k < 4; ++k) {
    state = StepSeed(state);
    const std::string_view ascii_toks[4] = {"ab", "CD", "78", "-+"};
    printable += ascii_toks[state % 4];
  }
  printable += printable;
  PrintStr(printable);

  std::string wrapped = "[" + printable + "]";
  std::printf("%d\n", static_cast<int>(wrapped.size()));
  std::printf("%d\n", HashStr(wrapped));

  std::string long_buf;
  for (int rep = 0; rep < 20; ++rep) {
    long_buf += "0123456789";
  }
  long_buf += "Q";
  std::uint8_t hi_idx = 200;
  std::printf("%d\n", ByteAtU8(long_buf, hi_idx));
  std::printf("%d\n", ByteAtU8(long_buf, static_cast<std::uint8_t>(199)));
  return 0;
}
