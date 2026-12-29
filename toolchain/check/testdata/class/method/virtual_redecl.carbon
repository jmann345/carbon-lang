// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/method/virtual_redecl.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/method/virtual_redecl.carbon

// --- outside_class.carbon

library "[[@TEST_NAME]]";

base class Base {
  virtual fn F(self) -> i32;
}
virtual fn Base.F(unused self) -> i32 { return 1; }

class Derived {
  extend base: Base;
  override fn F(self) -> i32;
}
override fn Derived.F(unused self) -> i32 { return 2; }

base class Generic(T: type) {
  virtual fn F(self) -> i32;
}
virtual fn Generic(T: type).F(unused self) -> i32 { return 3; }

// The definition of a member of another class is not a member of the class that
// it is written in.
class Outer {
  base class Inner {
    virtual fn F(self) -> i32;
  }
  virtual fn Inner.F(unused self) -> i32 { return 4; }
  var n: i32;
}
let outer: Outer = {.n = 1};

// --- inside_class.carbon

library "[[@TEST_NAME]]";

// The function has one entry in the vtable.
//@dump-sem-ir-begin
base class Base {
  virtual fn F(self);
  virtual fn F(unused self) {}
}
//@dump-sem-ir-end

// --- api.carbon

library "api";

base class Base {
  virtual fn F(self) -> i32;
  virtual fn G(self) -> i32;
}

// --- fail_api.impl.carbon

impl library "api";

virtual fn Base.F(unused self) -> i32 { return 1; }
fn Base.G(unused self) -> i32 { return 1; }

// --- fail_modifier_differs.carbon

library "[[@TEST_NAME]]";

base class Base {
  virtual fn Missing(self) -> i32;
  fn Added(self) -> i32;
  virtual fn Changed(self) -> i32;
  virtual fn InClass(self) -> i32;
  fn InClass(unused self) -> i32 { return 1; }
}
fn Base.Missing(unused self) -> i32 { return 1; }

virtual fn Base.Added(unused self) -> i32 { return 1; }

override fn Base.Changed(unused self) -> i32 { return 1; }

base class Derived {
  extend base: Base;
  override fn Missing(self) -> i32;
  override fn Changed(self) -> i32;
}
fn Derived.Missing(unused self) -> i32 { return 1; }

virtual fn Derived.Changed(unused self) -> i32 { return 1; }

// --- fail_other_errors.carbon

library "[[@TEST_NAME]]";

abstract class Abstract {
  abstract fn F(self) -> i32;
  abstract fn G(self) -> i32;
}
// The definition is an error with and without the modifier.
abstract fn Abstract.F(unused self) -> i32 { return 1; }

fn Abstract.G(unused self) -> i32 { return 1; }

base class Base {
  virtual fn F(self) -> i32;
}
// These don't redeclare a member.
virtual fn Base.F(self, x: i32) -> i32 { return x; }

virtual fn Base.G(unused self) -> i32 { return 1; }

class Final {
  extend base: Base;
  override fn F(self) -> i32;
}
// `virtual` is not allowed, so it is not compared.
virtual fn Final.F(unused self) -> i32 { return 1; }
