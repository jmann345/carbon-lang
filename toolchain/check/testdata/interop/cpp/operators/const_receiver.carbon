// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/const_receiver.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/const_receiver.carbon

// --- fail_mutable_operator.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Counter {
  int operator-(int);
  int operator-();
  bool operator==(int);
  bool operator!=(int);
};
''';

// None of the operators can be called on a const object.
// CHECK:STDERR:        ╭─┤ fail_mutable_operator.carbon:[[@LINE+14]]:47
// CHECK:STDERR: ->     │ fn Sub(c: const Cpp.Counter*) -> i32 { return *c - (3 as i32); }
// CHECK:STDERR:        ·                                               ┳━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                               ┗━━┫ error: cannot access member
// CHECK:STDERR:        ·                                                  ┃        of interface
// CHECK:STDERR:        ·                                                  ┃        `Core.SubWith(i32)` in
// CHECK:STDERR:        ·                                                  ┃        type
// CHECK:STDERR:        ·                                                  ┃        `const Cpp.Counter`
// CHECK:STDERR:        ·                                                  ┃        that does not
// CHECK:STDERR:        ·                                                  ┃        implement that
// CHECK:STDERR:        ·                                                  ┃        interface
// CHECK:STDERR:        ·                                                  ┃        [MissingImplInMemberAccess]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Sub(c: const Cpp.Counter*) -> i32 { return *c - (3 as i32); }
// CHECK:STDERR:        ╭─┤ fail_mutable_operator.carbon:[[@LINE+13]]:47
// CHECK:STDERR: ->     │ fn Neg(c: const Cpp.Counter*) -> i32 { return -*c; }
// CHECK:STDERR:        ·                                               ┳━━
// CHECK:STDERR:        ·                                               ┗━━┫ error: cannot access member
// CHECK:STDERR:        ·                                                  ┃        of interface
// CHECK:STDERR:        ·                                                  ┃        `Core.Negate` in type
// CHECK:STDERR:        ·                                                  ┃        `const Cpp.Counter`
// CHECK:STDERR:        ·                                                  ┃        that does not
// CHECK:STDERR:        ·                                                  ┃        implement that
// CHECK:STDERR:        ·                                                  ┃        interface
// CHECK:STDERR:        ·                                                  ┃        [MissingImplInMemberAccess]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Neg(c: const Cpp.Counter*) -> i32 { return -*c; }
// CHECK:STDERR:        ╭─┤ fail_mutable_operator.carbon:[[@LINE+14]]:50
// CHECK:STDERR: ->     │ fn Equal(c: const Cpp.Counter*) -> bool { return *c == (3 as i32); }
// CHECK:STDERR:        ·                                                  ┳━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                                  ┗━━┫ error: cannot access
// CHECK:STDERR:        ·                                                     ┃        member of interface
// CHECK:STDERR:        ·                                                     ┃        `Core.EqWith(i32)`
// CHECK:STDERR:        ·                                                     ┃        in type
// CHECK:STDERR:        ·                                                     ┃        `const Cpp.Counter`
// CHECK:STDERR:        ·                                                     ┃        that does not
// CHECK:STDERR:        ·                                                     ┃        implement that
// CHECK:STDERR:        ·                                                     ┃        interface
// CHECK:STDERR:        ·                                                     ┃        [MissingImplInMemberAccess]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Equal(c: const Cpp.Counter*) -> bool { return *c == (3 as i32); }

// --- fail_mutable_specific.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Counter { int operator+(int); };
''';

// CHECK:STDERR:        ╭─┤ fail_mutable_specific.carbon:[[@LINE+19]]:49
// CHECK:STDERR: ->     │ fn Add[template T: type](p: T*) -> i32 { return *p + (1 as i32); }
// CHECK:STDERR:        ·                                                 ┳━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                                 ┗━━┫ error: cannot access member
// CHECK:STDERR:        ·                                                    ┃        of interface
// CHECK:STDERR:        ·                                                    ┃        `Core.AddWith(i32)`
// CHECK:STDERR:        ·                                                    ┃        in type
// CHECK:STDERR:        ·                                                    ┃        `const Cpp.Counter`
// CHECK:STDERR:        ·                                                    ┃        that does not
// CHECK:STDERR:        ·                                                    ┃        implement that
// CHECK:STDERR:        ·                                                    ┃        interface
// CHECK:STDERR:        ·                                                    ┃        [MissingImplInMemberAccess]
// CHECK:STDERR:        │ fn Use(p: const Cpp.Counter*) -> i32 { return Add(p); }
// CHECK:STDERR:        ·                                               ┬──
// CHECK:STDERR:        ·                                               ╰──┤ in monomorphization of
// CHECK:STDERR:        ·                                                  │ `Add(const Cpp.Counter)` here
// CHECK:STDERR:        ·                                                  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Add[template T: type](p: T*) -> i32 { return *p + (1 as i32); }
fn Use(p: const Cpp.Counter*) -> i32 { return Add(p); }

// --- const_overload.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Counter {
  int operator+(int) &;
  bool operator+(int) const &;
};
''';

// The result type tells the two overloads apart.
fn View(p: const Cpp.Counter*) -> bool { return *p + (1 as i32); }
