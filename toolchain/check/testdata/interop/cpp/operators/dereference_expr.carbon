// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/dereference_expr.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/dereference_expr.carbon

// --- cursor.h

struct Cell {
  int value;
};

struct Mutable {
  Cell& operator*();
};

struct ReadOnly {
  const Cell& operator*() const;
};

// --- mutable.carbon

library "[[@TEST_NAME]]";

import Cpp library "cursor.h";

fn Get(ref it: Cpp.Mutable) -> ref Cpp.Cell {
  return *it;
}

// --- fail_value.carbon

library "[[@TEST_NAME]]";

import Cpp library "cursor.h";

fn Read(it: Cpp.Mutable) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_value.carbon:[[@LINE+8]]:12
  // CHECK:STDERR: ->     │   return it->value;
  // CHECK:STDERR:        ·            ┳━
  // CHECK:STDERR:        ·            ┗━━┫ error: cannot apply `->` operator to non-pointer type
  // CHECK:STDERR:        ·               ┃        `Cpp.Mutable`
  // CHECK:STDERR:        ·               ┃        [ArrowOperatorOfNonPointer]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return it->value;
}

// --- fail_const_receiver.carbon

library "[[@TEST_NAME]]";

import Cpp library "cursor.h";

fn Get(p: const Cpp.Mutable*) -> ref Cpp.Cell {
  // CHECK:STDERR:        ╭─┤ fail_const_receiver.carbon:[[@LINE+8]]:10
  // CHECK:STDERR: ->     │   return **p;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot dereference operand of non-pointer type
  // CHECK:STDERR:        ·             ┃        `const Cpp.Mutable`
  // CHECK:STDERR:        ·             ┃        [DerefOfNonPointer]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return **p;
}

// --- fail_const_result.carbon

library "[[@TEST_NAME]]";

import Cpp library "cursor.h";

fn Write(ref it: Cpp.ReadOnly) {
  // CHECK:STDERR:        ╭─┤ fail_const_result.carbon:[[@LINE+6]]:3
  // CHECK:STDERR: ->     │   it->value = 1;
  // CHECK:STDERR:        ·   ━━━━┳━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: expression is not assignable [AssignmentToNonAssignable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  it->value = 1;
}

// --- fail_deleted.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Cursor {
  int& operator*() & = delete;
  const int& operator*() const&;
};
''';

fn Read(ref it: Cpp.Cursor) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_deleted.carbon:[[@LINE+14]]:10
  // CHECK:STDERR:        │   int& operator*() & = delete;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function has been explicitly deleted [CppInteropParseNote]
  // CHECK:STDERR:        │   const int& operator*() const&;
  // CHECK:STDERR:        ·              ┬
  // CHECK:STDERR:        ·              ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return *it;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: overload resolution selected deleted operator '*'
  // CHECK:STDERR:        ·             ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return *it;
}
