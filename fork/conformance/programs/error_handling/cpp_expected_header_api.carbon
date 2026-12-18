// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   12
//   99
//   1
//   1
//   7
//   101
//
// The C++ API of the installed `<carbon/expected.h>` beyond `has_value`,
// `value`, `error` and `rethrow`: constant evaluation of its members, the
// implicit converting constructors, `value_or`, `operator==`/`!=`,
// `expected<void, E>::success()`, and `Exception::has_exception()`/`ptr()`
// against the exceptions-enabled C++ the toolchain compiles. Inputs are
// runtime-selected (`RuntimeSeed(x) = x + 20`); hand-derived: `Same(12)` and
// `Same(-6)` -> 1; `OrDefault(12)` -> 12, `OrDefault(-6)` -> 99;
// `UnitSame(4)` and `UnitSame(7)` -> 1; `ViaPtr(7)` -> 7, `ViaPtr(-5)` -> 101
// ('e', the second byte of "negative"). Any negative output is a broken path.

import Core library "io";
import Cpp;

// `.Failure(-n)` for a negative input.
fn Parse(n: i32) -> Core.Result(i32, i32) {
  if (n < 0) { return Core.Result(i32, i32).Failure(0 - n); }
  return Core.Result(i32, i32).Success(n);
}

// `.Success(())` for an even input, `.Failure(n)` for an odd one.
fn Check(n: i32) -> Core.Result((), i32) {
  if ((n / 2) * 2 == n) { return Core.Result((), i32).Success(()); }
  return Core.Result((), i32).Failure(n);
}

// Declared before the C++ block so `Carbon::Catching` is exportable there;
// defined after it so `Cpp.Throws` is visible in the body.
fn Catching(n: i32) -> Core.Result(i32, Cpp.Exception);

inline Cpp '''
#include <carbon/expected.h>

#include <exception>
#include <stdexcept>
#include <type_traits>

// Constant evaluation, including the `-> void` members.
constexpr Carbon::expected<int, int> kOk = 7;
constexpr Carbon::expected<int, int> kBad = Carbon::unexpected<int>(3);
static_assert(kOk.has_value() && kOk.value() == 7 && *kOk == 7);
static_assert(!kBad.has_value() && kBad.error() == 3);
static_assert(kOk.value_or(42) == 7 && kBad.value_or(42) == 42);
static_assert(kOk == Carbon::expected<int, int>(7) && kOk != kBad);
constexpr auto UnitFailure() -> bool {
  Carbon::expected<void, int> u = Carbon::unexpected<int>(5);
  u.value();
  return !u && u.error() == 5;
}
static_assert(UnitFailure());

// The converting constructors stay implicit.
static_assert(std::is_convertible_v<int, Carbon::expected<int, int>>);
static_assert(std::is_convertible_v<Carbon::unexpected<int>,
                                    Carbon::expected<int, int>>);
static_assert(std::is_convertible_v<Carbon::unexpected<int>,
                                    Carbon::expected<void, int>>);

inline auto Make(int n) -> Carbon::expected<int, int> {
  if (n < 0) {
    return Carbon::unexpected<int>(0 - n);
  }
  return n;
}

// 1 when C++'s own value equals the one Carbon wrote.
inline auto Same(int n) -> int {
  Carbon::expected<int, int> theirs = Carbon::Parse(n);
  Carbon::expected<int, int> mine = Make(n);
  return (theirs == mine && !(theirs != mine)) ? 1 : 0;
}

inline auto OrDefault(int n) -> int { return Carbon::Parse(n).value_or(99); }

inline auto UnitSame(int n) -> int {
  Carbon::expected<void, int> theirs = Carbon::Check(n);
  Carbon::expected<void, int> mine = Carbon::expected<void, int>::success();
  if (n % 2 != 0) {
    mine = Carbon::unexpected<int>(n);
  }
  if (theirs) {
    theirs.value();
  }
  return (theirs == mine && !(theirs != mine)) ? 1 : 0;
}

inline int Throws(int n) {
  if (n < 0) throw std::runtime_error("negative");
  return n;
}

inline auto ViaPtr(int n) -> int {
  Carbon::Exception none{nullptr};
  if (none.has_exception() || none.ptr()) {
    return -5;
  }
  Carbon::expected<int, Carbon::Exception> r = Carbon::Catching(n);
  if (r) {
    return r.value();
  }
  if (!r.error().has_exception()) {
    return -2;
  }
  std::exception_ptr p = r.error().ptr();
  if (!p) {
    return -3;
  }
  if (p != r.error().ptr()) {
    return -4;
  }
  try {
    std::rethrow_exception(p);
  } catch (const std::runtime_error& e) {
    return e.what()[1];
  }
  return -1;
}
''';

fn Catching(n: i32) -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.Throws(n)?);
}

fn RuntimeSeed(x: i32) -> i32 { return x + 20; }

fn Run() -> i32 {
  Core.Print(Cpp.Same(RuntimeSeed(-8)));
  Core.Print(Cpp.Same(RuntimeSeed(-26)));
  Core.Print(Cpp.OrDefault(RuntimeSeed(-8)));
  Core.Print(Cpp.OrDefault(RuntimeSeed(-26)));
  Core.Print(Cpp.UnitSame(RuntimeSeed(-16)));
  Core.Print(Cpp.UnitSame(RuntimeSeed(-13)));
  Core.Print(Cpp.ViaPtr(RuntimeSeed(-13)));
  Core.Print(Cpp.ViaPtr(RuntimeSeed(-25)));
  return 0;
}
