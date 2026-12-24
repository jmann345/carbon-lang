// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   0
//   0
//   0
//   0
//   -7
//   -6
//
// C++ cannot see what is in a choice, but it can copy one, pass it by value and
// store it, as it can with a class of its own (`Twin`). The program prints how
// many of these uses give another value than the one that Carbon stored. Then a
// choice goes from Carbon through C++ and back, by value.

import Core library "io";
import Cpp;

choice Letter { A, B, C }
choice Number { None, Small(n: i32), Pair(a: f64, n: i32) }
choice Long { None, All(a: i64, b: i64, c: i64, n: i32) }
choice Generic(T: type) { None, Some(value: T) }

fn SetLetter(p: Letter*, n: i32) {
  *p = Letter.A;
  if (n == -6) { *p = Letter.B; }
  if (n == -7) { *p = Letter.C; }
}
fn GetLetter(p: Letter*) -> i32 {
  match (*p) {
    case .A => { return -5; }
    case .B => { return -6; }
    case .C => { return -7; }
  }
  return 0;
}
fn MakeLetter(n: i32) -> Letter {
  var letter: Letter = Letter.A;
  SetLetter(&letter, n);
  return letter;
}

fn SetNumber(p: Number*, n: i32) { *p = Number.Pair(1.5, n); }
fn GetNumber(p: Number*) -> i32 {
  match (*p) {
    case .Pair(unused a: f64, n: i32) => { return n; }
    default => { return 0; }
  }
}
fn MakeNumber(n: i32) -> Number { return Number.Pair(1.5, n); }

fn SetLong(p: Long*, n: i32) { *p = Long.All(1, 2, 3, n); }
fn GetLong(p: Long*) -> i32 {
  match (*p) {
    case .All(unused a: i64, unused b: i64, unused c: i64, n: i32) => {
      return n;
    }
    default => { return 0; }
  }
}
fn MakeLong(n: i32) -> Long { return Long.All(1, 2, 3, n); }

fn SetGeneric(p: Generic(i64)*, n: i32) { *p = Generic(i64).Some(n); }
fn GetGeneric(p: Generic(i64)*) -> i32 {
  match (*p) {
    case .Some(value: i64) => { return value as i32; }
    default => { return 0; }
  }
}
fn MakeGeneric(n: i32) -> Generic(i64) { return Generic(i64).Some(n); }

inline Cpp '''c++
#include <optional>
#include <utility>
#include <vector>

class Twin {
 public:
  static Twin Make(int n) { Twin twin; Set(&twin, n); return twin; }
  static void Set(Twin* twin, int n) { twin->n = n; }
  static int Get(Twin* twin) { return twin->n; }
 private:
  int n = 0;
};

template <typename T> __attribute__((noinline)) T PickSecond(T, double, T t) {
  return t;
}

template <typename T>
int CountWrong(T (*make)(int), void (*set)(T*, int), int (*get)(T*)) {
  struct Member { char before; T value; int next; };
  struct Unaligned { [[no_unique_address]] T value; signed char next = 42; };
  int wrong = 0;
  auto check = [&](bool right) { wrong += !right; };
  T first = make(-5), second = make(-6);
  check(get(&first) == -5 && get(&second) == -6);
  T copy = first;
  check(get(&copy) == -5);
  copy = second;
  check(get(&copy) == -6);
  std::swap(first, copy);
  check(get(&first) == -6 && get(&copy) == -5);
  std::swap(first, copy);
  T picked = PickSecond(first, 1.0, second);
  check(get(&picked) == -6);
  Member member{1, first, 42};
  Member member_copy = member;
  check(get(&member_copy.value) == -5 && member_copy.next == 42);
  Unaligned unaligned{first};
  set(&unaligned.value, -6);
  check(get(&unaligned.value) == -6 && unaligned.next == 42);
  std::vector<T> vector;
  for (int i = 0; i < 9; ++i) vector.push_back(i % 2 == 0 ? first : second);
  vector.erase(vector.begin());
  check(get(&vector[0]) == -6 && get(&vector[7]) == -5);
  std::optional<T> optional;
  optional = second;
  check(get(&*optional) == -6);
  auto lambda = [second] { return second; };
  T from_lambda = lambda();
  check(get(&from_lambda) == -6);
  T array[2] = {first, second};
  check(get(&array[1]) == -6);
  return wrong;
}

inline int WrongTwin() { return CountWrong(Twin::Make, Twin::Set, Twin::Get); }
inline int WrongLetter() {
  return CountWrong(Carbon::MakeLetter, Carbon::SetLetter, Carbon::GetLetter);
}
inline int WrongNumber() {
  return CountWrong(Carbon::MakeNumber, Carbon::SetNumber, Carbon::GetNumber);
}
inline int WrongLong() {
  return CountWrong(Carbon::MakeLong, Carbon::SetLong, Carbon::GetLong);
}
inline int WrongGeneric() {
  return CountWrong(Carbon::MakeGeneric, Carbon::SetGeneric,
                    Carbon::GetGeneric);
}
inline Carbon::Letter Return(Carbon::Letter letter) { return letter; }
inline Carbon::Number Return(Carbon::Number number) { return number; }
''';

fn Run() -> i32 {
  Core.Print(Cpp.WrongTwin());
  Core.Print(Cpp.WrongLetter());
  Core.Print(Cpp.WrongNumber());
  Core.Print(Cpp.WrongLong());
  Core.Print(Cpp.WrongGeneric());
  var letter: Letter = Cpp.Return(Letter.C);
  Core.Print(GetLetter(&letter));
  var number: Number = Cpp.Return(MakeNumber(-6));
  Core.Print(GetNumber(&number));
  return 0;
}
