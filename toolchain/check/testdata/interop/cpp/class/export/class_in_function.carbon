// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/class_in_function.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/class_in_function.carbon

// C++ gets a class or function that a function declares, but can't name it.

// --- use.h

template <typename T> void Use(const T&);

template <typename T, typename U> void UseDifferent(const T&, const U&) {
  static_assert(!__is_same(T, U));
}

// --- class_in_function.carbon

library "[[@TEST_NAME]]";

import Cpp library "use.h";

fn F() {
  class Local {}
  Cpp.Use({} as Local);
  if (true) {
    class Local {
      class Member {}
    }
    Cpp.Use({} as Local.Member);
  }
}

fn G() -> auto {
  class Local {}
  return {} as Local;
}

fn H() -> auto {
  class Local {}
  Cpp.UseDifferent({} as Local, G());
  return {} as Local;
}

fn I() {
  Cpp.UseDifferent(G(), H());
}

// --- function_in_function.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
void Call(void (*f)());
''';

fn F() {
  fn G() {}
  Cpp.Call(G);
  Cpp.Call(fn () {});
}

// --- generic_class.carbon

library "[[@TEST_NAME]]";

import Cpp library "use.h";

fn F() {
  class Local(T: type) {}
  Cpp.Use({} as Local(i32));
}

// --- fail_name_in_cpp.carbon

library "[[@TEST_NAME]]";

import Cpp library "use.h";

fn F() {
  class Local {}
  Cpp.Use({} as Local);
}

inline Cpp '''c++
// CHECK:STDERR:        ╭─┤ fail_name_in_cpp.carbon:[[@LINE+7]]:9
// CHECK:STDERR: ->     │ Carbon::Local* local;
// CHECK:STDERR:        · ━━━━━━━╸╻
// CHECK:STDERR:        ·         ┗━━┫ error: no type named 'Local' in namespace 'Carbon'
// CHECK:STDERR:        ·            ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
Carbon::Local* local;
''';

// --- fail_todo_generic_function.carbon

library "[[@TEST_NAME]]";

import Cpp library "use.h";

fn F[T: type](unused x: T*) {
  // CHECK:STDERR:        ╭─┤ fail_todo_generic_function.carbon:[[@LINE+11]]:3
  // CHECK:STDERR: ->     │   class Local {}
  // CHECK:STDERR:        ·   ━━━━┳━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: semantics TODO: `interop with declaration in generic function`
  // CHECK:STDERR:        ·          ┃        [SemanticsTodo]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   F(p);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ in monomorphization of `F(i32)` here [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  class Local {}
  // CHECK:STDERR:        ╭─┤ fail_todo_generic_function.carbon:[[@LINE+11]]:11
  // CHECK:STDERR: ->     │   Cpp.Use({} as Local);
  // CHECK:STDERR:        ·           ━━━━━┳━━━━━
  // CHECK:STDERR:        ·                ┗━━┫ error: call argument of type `Local` is not supported
  // CHECK:STDERR:        ·                   ┃        [CppCallArgTypeNotSupported]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   F(p);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ in monomorphization of `F(i32)` here [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.Use({} as Local);
}

fn G(p: i32*) {
  F(p);
}
