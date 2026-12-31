// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/virtual_signature.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/virtual_signature.carbon

// C++ numbers the other virtual functions of a class differently if it can't
// have one of them. That is no other error.

// --- fail_unknown_type.carbon
library "[[@TEST_NAME]]";

import Cpp;

base class Shape {
  // CHECK:STDERR:        ╭─┤ fail_unknown_type.carbon:[[@LINE+15]]:48
  // CHECK:STDERR: ->     │   virtual fn Scale(unused self, unused factor: Misspelled) {}
  // CHECK:STDERR:        ·                                                ┳━━━━━━━━━
  // CHECK:STDERR:        ·                                                ┗━━┫ error: name `Misspelled` not
  // CHECK:STDERR:        ·                                                   ┃        found
  // CHECK:STDERR:        ·                                                   ┃        [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_unknown_type.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   virtual fn Scale(unused self, unused factor: Misspelled) {}
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: semantics TODO: `failed to map C++ type to Carbon`
  // CHECK:STDERR:        ·                      ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn Scale(unused self, unused factor: Misspelled) {}
  virtual fn Sides(unused self) -> i32 { return 1; }
}

inline Cpp '''c++
struct Triangle : Carbon::Shape {
  int Sides() const override { return 3; }
};
''';

// --- fail_todo_unsupported_type.carbon
library "[[@TEST_NAME]]";

import Cpp;

base class Shape {
  // CHECK:STDERR:        ╭─┤ fail_todo_unsupported_type.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   virtual fn Scale(unused self, unused factors: (i32, i32)) {}
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: semantics TODO: `failed to map C++ type to Carbon`
  // CHECK:STDERR:        ·                      ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn Scale(unused self, unused factors: (i32, i32)) {}
  virtual fn Sides(unused self) -> i32 { return 1; }
}

inline Cpp '''c++
struct Triangle : Carbon::Shape {
  int Sides() const override { return 3; }
};
''';
