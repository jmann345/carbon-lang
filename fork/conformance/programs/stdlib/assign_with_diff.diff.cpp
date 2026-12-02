// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential oracle for assign_with_diff.carbon.

#include <cstdio>

struct Meter {
  int reading;
  int writes;

  static auto Make(int initial) -> Meter { return Meter{initial, 0}; }

  auto AssignInt(int other) -> void {
    reading = other * 2;
    writes = writes + 1;
  }

  auto AssignMeter(const Meter& other) -> void {
    reading = other.reading + 5;
    writes = writes + 10;
  }
};

static auto NextStep(int& state) -> int {
  state = (state * 53 + 29) % 251;
  return state;
}

auto main() -> int {
  int seed = 11;
  Meter m1 = Meter::Make(NextStep(seed));
  Meter m2 = Meter::Make(NextStep(seed));

  for (int i = 0; i < 5; ++i) {
    const int x = NextStep(seed);
    const int y = NextStep(seed);

    m1.AssignInt(x);
    m2.AssignMeter(m1);
    std::printf("%d\n", m1.reading);
    std::printf("%d\n", m2.reading);

    m1.AssignInt(y);
    m2.AssignMeter(m1);
    std::printf("%d\n", m1.reading);
    std::printf("%d\n", m2.reading);

    int sum = 0;
    sum = m1.reading + m2.reading;
    std::printf("%d\n", sum);
  }

  std::printf("%d\n", m1.writes);
  std::printf("%d\n", m2.writes);
  return 0;
}
