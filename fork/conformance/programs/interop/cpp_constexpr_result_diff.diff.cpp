// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// C++ oracle for cpp_constexpr_result_diff.carbon.

#include <cstdint>
#include <cstdio>

enum class Level : short { Low = 3, High = 4 };
inline short shared = 70;

constexpr short Half(short x) { return x / 2; }
constexpr bool IsLarge(int x) { return x > 5; }
constexpr float HalfOf(float x) { return x / 2; }
constexpr unsigned char Low(int x) { return x % 256; }
constexpr Level LevelOf(int x) { return x > 5 ? Level::High : Level::Low; }
constexpr short* Shared() { return &shared; }

inline int Number(Level level) { return static_cast<int>(level); }

struct Pair {
  std::int16_t a;
  std::int16_t b;
};

static void Print(int n) { std::printf("%d\n", n); }

static void Variables() {
  std::int16_t half = Half(10);
  bool large = IsLarge(10);
  float half_of = HalfOf(9.0F);
  std::uint8_t low = Low(260);
  Level level = LevelOf(10);
  std::int16_t* pointer = Shared();
  Print(half);
  Print(large ? 1 : 0);
  Print(half_of == 4.5F ? 1 : 0);
  Print(low);
  Print(Number(level));
  Print(*pointer);

  half = Half(12);
  large = IsLarge(1);
  level = LevelOf(1);
  Print(half);
  Print(large ? 1 : 0);
  Print(Number(level));
}

static void Fields(std::int16_t n) {
  Pair constant = {Half(20), Half(22)};
  Print(constant.a);
  Print(constant.b);
  Pair mixed = {Half(n), Half(24)};
  Print(mixed.a);
  Print(mixed.b);
}

static std::int16_t ReturnHalf() { return Half(30); }
static bool ReturnLarge() { return IsLarge(30); }
static Level ReturnLevel() { return LevelOf(30); }
static std::int16_t ReturnRuntime(std::int16_t n) { return Half(n); }

template <std::int16_t N>
static std::int16_t InTemplate() {
  std::int16_t half = Half(N);
  Print(half);
  return Half(N);
}

int main() {
  Print(-1);
  Variables();
  Print(-1);
  Fields(18);
  Print(ReturnHalf());
  Print(ReturnLarge() ? 1 : 0);
  Print(Number(ReturnLevel()));
  Print(ReturnRuntime(32));
  Print(InTemplate<40>());
  Print(InTemplate<42>());
  return 0;
}
