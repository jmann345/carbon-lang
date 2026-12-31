// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/method/override_default_value.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/method/override_default_value.carbon

// --- default_value.carbon

library "[[@TEST_NAME]]";

base class Base {
  virtual fn F(self, a: i32, b: i32 = 4);
  virtual fn Parts(self, (a: i32 = 1, b: i32 = 2), var c: i32 = 3);
}

class Derived {
  extend base: Base;
  override fn F(unused self, unused a: i32, unused b: i32) {}
}

class WithDefaults {
  extend base: Base;
  override fn F(unused self, unused a: i32, unused b: i32 = 5) {}
  override fn Parts(unused self, (unused a: i32 = 1, unused b: i32 = 2),
                    var unused c: i32 = 3) {}
}

fn Call(p: Base*) {
  p->F(1);
  p->Parts((1, 2));
}

// --- fail_error_in_pattern.carbon

library "[[@TEST_NAME]]";

base class Base {
  // CHECK:STDERR:        ╭─┤ fail_error_in_pattern.carbon:[[@LINE+7]]:34
  // CHECK:STDERR: ->     │   virtual fn F(self, (a: i32, b: UndefinedInBase), c: i32 = 4);
  // CHECK:STDERR:        ·                                  ━━━┳━━━━━━━━━━━
  // CHECK:STDERR:        ·                                     ┗━━┫ error: name `UndefinedInBase` not found
  // CHECK:STDERR:        ·                                        ┃        [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn F(self, (a: i32, b: UndefinedInBase), c: i32 = 4);
}

class Derived {
  extend base: Base;
  // CHECK:STDERR:        ╭─┤ fail_error_in_pattern.carbon:[[@LINE+7]]:56
  // CHECK:STDERR: ->     │   override fn F(unused self, (unused a: i32, unused b: UndefinedInDerived),
  // CHECK:STDERR:        ·                                                        ━━━━━━━━━┳━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: name `UndefinedInDerived` not found [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn F(unused self, (unused a: i32, unused b: UndefinedInDerived),
                unused c: i32 = 4) {}
}
