// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/field/static_generic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/field/static_generic.carbon

// --- fail_todo_generic_class.carbon
library "[[@TEST_NAME]]";

// Each specific should have a variable of its own.
class C(T: type) {
  // CHECK:STDERR:        ╭─┤ fail_todo_generic_class.carbon:[[@LINE+7]]:10
  // CHECK:STDERR: ->     │   static var n: i32 = 0;
  // CHECK:STDERR:        ·          ━━━━━┳━━━━
  // CHECK:STDERR:        ·               ┗━━┫ error: semantics TODO: `static member variable in generic`
  // CHECK:STDERR:        ·                  ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  static var n: i32 = 0;
}

fn F() {
  C(()).n = 1;
  C({}).n = 2;
}

// --- fail_todo_dependent_type.carbon
library "[[@TEST_NAME]]";

class C(T: Core.Copy) {
  // CHECK:STDERR:        ╭─┤ fail_todo_dependent_type.carbon:[[@LINE+7]]:10
  // CHECK:STDERR: ->     │   static var x: T;
  // CHECK:STDERR:        ·          ━━━━┳━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: semantics TODO: `static member variable in generic`
  // CHECK:STDERR:        ·                 ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  static var x: T;
}

// --- fail_todo_member_of_generic_class.carbon
library "[[@TEST_NAME]]";

class C(T: type) {
  class Inner {
    // CHECK:STDERR:        ╭─┤ fail_todo_member_of_generic_class.carbon:[[@LINE+7]]:12
    // CHECK:STDERR: ->     │     static var n: i32 = 0;
    // CHECK:STDERR:        ·            ━━━━━┳━━━━
    // CHECK:STDERR:        ·                 ┗━━┫ error: semantics TODO: `static member variable in generic`
    // CHECK:STDERR:        ·                    ┃        [SemanticsTodo]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    static var n: i32 = 0;
  }
}

// --- fail_todo_class_in_generic_function.carbon
library "[[@TEST_NAME]]";

fn F[T: type](x: T*) {
  class C {
    // CHECK:STDERR:        ╭─┤ fail_todo_class_in_generic_function.carbon:[[@LINE+7]]:12
    // CHECK:STDERR: ->     │     static var n: i32 = 0;
    // CHECK:STDERR:        ·            ━━━━━┳━━━━
    // CHECK:STDERR:        ·                 ┗━━┫ error: semantics TODO: `static member variable in generic`
    // CHECK:STDERR:        ·                    ┃        [SemanticsTodo]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    static var n: i32 = 0;
  }
  C.n = 1;
}

// --- fail_todo_class_in_generic_impl.carbon
library "[[@TEST_NAME]]";

interface I { fn F(); }

impl forall [T: type] T as I {
  fn F() {
    class C {
      // CHECK:STDERR:        ╭─┤ fail_todo_class_in_generic_impl.carbon:[[@LINE+7]]:14
      // CHECK:STDERR: ->     │       static var n: i32 = 0;
      // CHECK:STDERR:        ·              ━━━━┳━━━━━
      // CHECK:STDERR:        ·                  ┗━━┫ error: semantics TODO: `static member variable in generic`
      // CHECK:STDERR:        ·                     ┃        [SemanticsTodo]
      // CHECK:STDERR:        ╰────
      // CHECK:STDERR:
      static var n: i32 = 0;
    }
    C.n = 1;
  }
}

// --- fail_todo_template.carbon
library "[[@TEST_NAME]]";

class C(template T: type) {
  // CHECK:STDERR:        ╭─┤ fail_todo_template.carbon:[[@LINE+7]]:10
  // CHECK:STDERR: ->     │   static var n: i32 = 0;
  // CHECK:STDERR:        ·          ━━━━━┳━━━━
  // CHECK:STDERR:        ·               ┗━━┫ error: semantics TODO: `static member variable in generic`
  // CHECK:STDERR:        ·                  ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  static var n: i32 = 0;
}

// --- fail_todo_named_by_cpp.carbon
library "[[@TEST_NAME]]";

import Cpp;

class C(T: type) {
  // CHECK:STDERR:        ╭─┤ fail_todo_named_by_cpp.carbon:[[@LINE+7]]:10
  // CHECK:STDERR: ->     │   static var n: i32 = 0;
  // CHECK:STDERR:        ·          ━━━━━┳━━━━
  // CHECK:STDERR:        ·               ┗━━┫ error: semantics TODO: `static member variable in generic`
  // CHECK:STDERR:        ·                  ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  static var n: i32 = 0;
}

inline Cpp '''
int F() { return Carbon::C<int>::n; }
''';

// --- class_in_function.carbon
library "[[@TEST_NAME]]";

fn F() {
  class C {
    static var n: i32 = 0;
  }
  C.n = 1;
}
