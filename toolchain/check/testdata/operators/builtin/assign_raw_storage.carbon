// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/builtin/assign_raw_storage.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/builtin/assign_raw_storage.carbon

// --- fail_deleted_copy.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct AssignOnly {
  int n;
  AssignOnly(const AssignOnly&) = delete;
  auto operator=(const AssignOnly&) -> AssignOnly&;
};
''';

// The live assignment is valid. The next statement requires a copy
// constructor even though an assignment operator is available.
fn F(ref live: Cpp.AssignOnly, ref raw: Core.MaybeUnformed(Cpp.AssignOnly),
     src: Cpp.AssignOnly) {
  live = src;
  // CHECK:STDERR:        ╭─┤ fail_deleted_copy.carbon:[[@LINE+8]]:34
  // CHECK:STDERR: ->     │   raw unsafe as Cpp.AssignOnly = src;
  // CHECK:STDERR:        ·                                  ┳━━
  // CHECK:STDERR:        ·                                  ┗━━┫ error: cannot copy value of type
  // CHECK:STDERR:        ·                                     ┃        `Cpp.AssignOnly`
  // CHECK:STDERR:        ·                                     ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  raw unsafe as Cpp.AssignOnly = src;
}

// --- fail_checked_assignment_only.carbon

library "[[@TEST_NAME]]";

// The assignment witness suffices only for the first statement.
fn F[T: Core.Assign & Core.Destroy](
    ref live: T, ref raw: Core.MaybeUnformed(T), src: T) {
  live = src;
  // CHECK:STDERR:        ╭─┤ fail_checked_assignment_only.carbon:[[@LINE+7]]:21
  // CHECK:STDERR: ->     │   raw unsafe as T = src;
  // CHECK:STDERR:        ·                     ━┳━
  // CHECK:STDERR:        ·                      ┗━━┫ error: cannot copy value of type `T`
  // CHECK:STDERR:        ·                         ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  raw unsafe as T = src;
}

// --- fail_template_assignment_only.carbon

library "[[@TEST_NAME]]";

class Digit {
  var n: i32;
  impl as Core.AssignWith(i32) {
    fn Op(ref self, n: i32) { self.n = n; }
  }
}

// Replaying the second statement needs an implicit conversion from i32.
fn Set[template T: Core.Destroy](
    ref live: T, ref raw: Core.MaybeUnformed(T), n: i32) {
  live = n;
  // CHECK:STDERR:        ╭─┤ fail_template_assignment_only.carbon:[[@LINE+12]]:3
  // CHECK:STDERR: ->     │   raw unsafe as T = n;
  // CHECK:STDERR:        ·   ━━━━━┳━━━━━━━━━━━━━
  // CHECK:STDERR:        ·        ┗━━┫ error: cannot implicitly convert expression of type `i32` to `Digit`
  // CHECK:STDERR:        ·           ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   Set(ref d, ref raw, 2);
  // CHECK:STDERR:        ·   ─┬─
  // CHECK:STDERR:        ·    ╰──┤ in monomorphization of `Set(Digit as Core.Destroy)` here
  // CHECK:STDERR:        ·       │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  raw unsafe as T = n;
}

fn Use(ref d: Digit, ref raw: Core.MaybeUnformed(Digit)) {
  Set(ref d, ref raw, 2);
}
