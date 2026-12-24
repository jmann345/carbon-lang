// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/function/overload/cpp_param.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/function/overload/cpp_param.carbon

// Members whose parameters have C++ types. A C++ conversion that can't be tried
// for an argument is a conversion that fails, and doesn't report an error.

// --- types.h

struct Point {
  Point(int x);
};

class Private {
  Private(int x);
};

// --- argument_not_mapped.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";

// C++ has no type for these arguments, so they don't convert to a C++ class.
overload fn F(unused x: Cpp.Point) {}
overload fn F(unused x: i256) -> bool { return true; }
overload fn F(unused x: (i256, i32)) -> bool { return true; }

fn Use(n: i256) {
  let unused value: bool = F(n);
  let unused literal: bool = F(0x1_0000_0000_0000_0000_0000_0000_0000_0000_0000);
  let unused element: bool = F((n, 1));
  F(1 as i32);
}

// --- private_constructor.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";

overload fn F(unused x: Cpp.Private) {}
overload fn F(unused x: i32) -> bool { return true; }

fn Use() {
  let unused b: bool = F(1);
}

// --- fail_no_member.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";

overload fn F(x: Cpp.Point);

fn Use(n: i256) {
  // CHECK:STDERR:        ╭─┤ fail_no_member.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ overload fn F(x: Cpp.Point);
  // CHECK:STDERR:        · ┬───────────────────────────
  // CHECK:STDERR:        · ╰──┤ candidate has a parameter its argument cannot implicitly convert to: call
  // CHECK:STDERR:        ·    │ argument of type `i256` is not supported
  // CHECK:STDERR:        ·    │ [OverloadCandidateRejected]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F(n);
  // CHECK:STDERR:        ·   ━━┳━
  // CHECK:STDERR:        ·     ┗━━┫ error: no member of overload set `F` accepts this call
  // CHECK:STDERR:        ·        ┃        [OverloadNoMatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(n);
}

// --- fail_export.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
template <class T> struct Box { T value; Box(int x); };
struct Taker { template <class T, class = decltype(&T::Take)> Taker(T); };
struct Failer { template <class T, class = decltype(&T::Fail)> Failer(T); };
struct Base { template <class T> Base(const T&); };
using Function = void (*)();
''';

class NoCopy { var n: i32; }
class A {
  // CHECK:STDERR:        ╭─┤ fail_export.carbon:[[@LINE+22]]:11
  // CHECK:STDERR: ->     │   fn Take(self, var x: NoCopy) {}
  // CHECK:STDERR:        ·           ━━┳━
  // CHECK:STDERR:        ·             ┗━━┫ warning: binding `self` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_export.carbon:[[@LINE+16]]:21
  // CHECK:STDERR: ->     │   fn Take(self, var x: NoCopy) {}
  // CHECK:STDERR:        ·                     ━━━━┳━━━━
  // CHECK:STDERR:        ·                         ┗━━┫ warning: binding `x` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_export.carbon:[[@LINE+10]]:3
  // CHECK:STDERR: ->     │   fn Take(self, var x: NoCopy) {}
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━┳━━━━┯━━━━━━━━━
  // CHECK:STDERR:        ·                  ┗━━━━━━━┫ error: cannot copy value of type `NoCopy`
  // CHECK:STDERR:        ·                  │    │  ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ·                  ╰─────────┤ argument passed here [InCallArgForVarParam]
  // CHECK:STDERR:        ·                       ╰──────┤ initializing function parameter
  // CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Take(self, var x: NoCopy) {}
}
class B {
  // CHECK:STDERR:        ╭─┤ fail_export.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   fn Fail(self) -> Core.Result(i32, i32);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: exporting `Core.Result(i32, i32)` to C++ requires
  // CHECK:STDERR:        ·      ┃        `#include <carbon/expected.h>` in the C++ code
  // CHECK:STDERR:        ·      ┃        [CppExportResultNeedsExpectedHeader]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Fail(self) -> Core.Result(i32, i32);
}
base class C {
  // CHECK:STDERR:        ╭─┤ fail_export.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   virtual fn Fail(self) -> Core.Result(i32, i64);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: exporting `Core.Result(i32, i64)` to C++ requires
  // CHECK:STDERR:        ·      ┃        `#include <carbon/expected.h>` in the C++ code
  // CHECK:STDERR:        ·      ┃        [CppExportResultNeedsExpectedHeader]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn Fail(self) -> Core.Result(i32, i64);
  class Inner {}
}
base class D {
  // CHECK:STDERR:        ╭─┤ fail_export.carbon:[[@LINE+12]]:3
  // CHECK:STDERR: ->     │   virtual fn Fail(self) -> Core.Result(i64, i32);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: exporting `Core.Result(i64, i32)` to C++ requires
  // CHECK:STDERR:        ·      ┃        `#include <carbon/expected.h>` in the C++ code
  // CHECK:STDERR:        ·      ┃        [CppExportResultNeedsExpectedHeader]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   J(i);
  // CHECK:STDERR:        ·     ┬
  // CHECK:STDERR:        ·     ╰──┤ in completion of type `Cpp.Box` here [InTypeCompletion]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn Fail(self) -> Core.Result(i64, i32);
}
base class E {
  // CHECK:STDERR:        ╭─┤ fail_export.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   virtual fn Fail(self) -> Core.Result(i64, i64);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: exporting `Core.Result(i64, i64)` to C++ requires
  // CHECK:STDERR:        ·      ┃        `#include <carbon/expected.h>` in the C++ code
  // CHECK:STDERR:        ·      ┃        [CppExportResultNeedsExpectedHeader]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn Fail(self) -> Core.Result(i64, i64);
  fn Static();
}

overload fn F(x: Cpp.Taker, y: i8);
overload fn F(x: A, y: i32);
overload fn G(x: Cpp.Failer);
overload fn G(x: B);
overload fn H(x: Cpp.Base);
overload fn H(x: C.Inner);
overload fn J(x: Cpp.Box(D));
overload fn J(x: i64);
overload fn K(x: Cpp.Function);
overload fn K(x: i32);

// Trying a member is the first to need an export of these classes to C++. The
// export is kept, so an error in it is reported, once, and the call is an error.
fn Use(a: A, b: B, c: C.Inner, i: i32) {
  F(a, 300);
  F(a, 300);
  G(b);
  H(c);
  J(i);
  K(E.Static);
}

// --- fail_export_for_sum_type.carbon

library "[[@TEST_NAME]]";

import Cpp;

// The C++ type for the argument is a `std::variant`, which looks into the class
// that its pointer points to. So a method of `D` is exported while the argument
// is mapped to C++, before any conversion is tried.

class D {
  var n: i32;
  // CHECK:STDERR:        ╭─┤ fail_export_for_sum_type.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   fn Fail(self) -> Core.Result(i32, i32);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: exporting `Core.Result(i32, i32)` to C++ requires
  // CHECK:STDERR:        ·      ┃        `#include <carbon/expected.h>` in the C++ code
  // CHECK:STDERR:        ·      ┃        [CppExportResultNeedsExpectedHeader]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Fail(self) -> Core.Result(i32, i32);
}

inline Cpp '''c++
namespace std {
using size_t = __SIZE_TYPE__;
inline namespace __1 {
template <class T> struct remove_pointer { using type = T; };
template <class T> struct remove_pointer<T*> { using type = T; };
template <class T, class = void> struct probe {
  static constexpr int value = 0;
};
template <class T> struct probe<T, decltype(void(&T::Fail))> {
  static constexpr int value = 1;
};
template <typename... Ts> class variant {
 public:
  static constexpr int value =
      probe<typename remove_pointer<__type_pack_element<0, Ts...>>::type>::value;
  int array[value + 1];
  variant() : index_(0) {}
  size_t index() const { return index_; }
  size_t index_;
};
}
}
struct Any { int n; Any(int, int); };
''';

overload fn F(x: Cpp.Any) -> i32 { return x.n; }
overload fn F(unused x: (Core.CppCompat.StdVariant2(D*, i32), i32)) -> i32 {
  return 2;
}

fn Use(v: Core.CppCompat.StdVariant2(D*, i32)) -> i32 {
  return F((v, 1));
}
