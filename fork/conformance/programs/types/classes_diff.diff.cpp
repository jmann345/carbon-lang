// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// C++17 oracle for types/classes_diff.carbon.

#include <cstdio>

static auto StepSeed(int s) -> int { return (s * 1103 + 12345) % 65521; }

struct Counter {
  int value;
  int step;
  int ops;

  static auto Make(int init, int step) -> Counter { return {init, step, 0}; }

  auto Advance(int delta) -> void {
    value = (value + delta * step) % 100003;
    ++ops;
  }

  auto ScaleStep(int mult) -> void {
    int next_step = (step * mult + 1) % 29;
    step = next_step == 0 ? 1 : next_step;
  }

  auto Digest() const -> int { return value * 7 + step * 13 + ops * 31; }
};

struct DualTracker {
  Counter lo;
  Counter hi;

  static auto Make(int seed) -> DualTracker {
    Counter a = Counter::Make(seed % 97, (seed % 7) + 1);
    Counter b = Counter::Make((seed / 3) % 89, (seed % 5) + 2);
    return {a, b};
  }

  auto Feed(int x) -> void {
    if (x % 2 == 0) {
      lo.Advance(x % 41);
      if (x % 6 == 0) {
        lo.ScaleStep(3);
      }
    } else {
      hi.Advance((x % 37) + 1);
      if (x % 5 == 0) {
        hi.ScaleStep(2);
      }
    }
  }

  auto Checksum() const -> int { return lo.Digest() - hi.Digest(); }
};

static auto MutateCopy(Counter c, int extra) -> int {
  Counter local = c;
  local.Advance(extra);
  local.ScaleStep(5);
  return local.Digest();
}

auto main() -> int {
  int state = 4219;
  DualTracker tracker = DualTracker::Make(state);

  for (int i = 0; i < 24; ++i) {
    state = StepSeed(state);
    tracker.Feed(state);
    if (i % 6 == 5) {
      std::printf("%d\n", tracker.Checksum());
    }
  }

  Counter snap = tracker.lo;
  snap.Advance(19);
  std::printf("%d\n", snap.Digest());
  std::printf("%d\n", tracker.lo.Digest());
  std::printf("%d\n", MutateCopy(tracker.hi, 11));
  std::printf("%d\n", tracker.hi.Digest());
  std::printf("%d\n", tracker.lo.ops);
  std::printf("%d\n", tracker.hi.ops);
  return 0;
}
