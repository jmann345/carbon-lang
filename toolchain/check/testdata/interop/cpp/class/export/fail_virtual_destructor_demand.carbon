// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/fail_virtual_destructor_demand.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/fail_virtual_destructor_demand.carbon

// Both files need the C++ layout for a base conversion. Prepare initializes
// the return slot in another file. Only the second Forward sets the final
// vptr, which requires the virtual destructor and therefore the field body.

// --- partial_result.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Root {
  virtual ~Root() {}
};
template <typename T> struct Field {
  int n;
  ~Field() noexcept {
    static_assert(!__is_same(T, int), "field destructor instantiated");
  }
};
using Probe = Field<int>;
inline void Observe(Root&) {}
''';

base class Layer(T: type) {
  extend base: Cpp.Root;
  var field: T;
}

alias Target = Layer(Cpp.Probe);

fn Inspect(ref x: Target) { Cpp.Observe(ref x); }

fn Prepare() -> partial Target;

fn Forward() -> partial Target { return Prepare(); }

// --- fail_complete_result.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Root {
  virtual ~Root() {}
};
template <typename T> struct Field {
  int n;
  ~Field() noexcept {
    // CHECK:STDERR:        ╭─┤ fail_complete_result.carbon:[[@LINE+15]]:19
    // CHECK:STDERR: ->     │     static_assert(!__is_same(T, int), "field destructor instantiated");
    // CHECK:STDERR:        ·                   ┳━━━━━━━━━━━━━━━━━
    // CHECK:STDERR:        ·                   ┗━━┫ error: static assertion failed due to requirement
    // CHECK:STDERR:        ·                      ┃        '!__is_same(int, int)': field destructor
    // CHECK:STDERR:        ·                      ┃        instantiated
    // CHECK:STDERR:        ·                      ┃        [CppInteropParseError]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR:        │ base class Layer(T: type) {
    // CHECK:STDERR:        ·                           ┬
    // CHECK:STDERR:        ·                           ╰──┤ in instantiation of member function
    // CHECK:STDERR:        ·                              │ 'Field<int>::~Field' requested here
    // CHECK:STDERR:        ·                              │ [CppInteropParseNote]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    static_assert(!__is_same(T, int), "field destructor instantiated");
  }
};
using Probe = Field<int>;
inline void Observe(Root&) {}
''';

base class Layer(T: type) {
  extend base: Cpp.Root;
  var field: T;
}

alias Target = Layer(Cpp.Probe);

fn Inspect(ref x: Target) { Cpp.Observe(ref x); }

fn Prepare() -> partial Target;

fn Forward() -> Target { return Prepare(); }
