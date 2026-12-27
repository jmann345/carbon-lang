// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/method/fail_virtual_var_self.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/method/fail_virtual_var_self.carbon

// --- fail_virtual.carbon

library "[[@TEST_NAME]]";

base class Base {
  // CHECK:STDERR:        ╭─┤ fail_virtual.carbon:[[@LINE+9]]:20
  // CHECK:STDERR: ->     │   virtual fn Short(var self);
  // CHECK:STDERR:        ·                    ┳━━━━━━━
  // CHECK:STDERR:        ·                    ┗━━┫ error: `var self` is not supported in a virtual
  // CHECK:STDERR:        ·                       ┃        function; take `self` or `ref self`, and copy it
  // CHECK:STDERR:        ·                       ┃        in the body, such as `var copy: Self = self;`
  // CHECK:STDERR:        ·                       ┃        [VirtualVarSelf]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn Short(var self);
  // CHECK:STDERR:        ╭─┤ fail_virtual.carbon:[[@LINE+9]]:19
  // CHECK:STDERR: ->     │   virtual fn Long(var self: Self);
  // CHECK:STDERR:        ·                   ┳━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: `var self` is not supported in a virtual function;
  // CHECK:STDERR:        ·                      ┃        take `self` or `ref self`, and copy it in the
  // CHECK:STDERR:        ·                      ┃        body, such as `var copy: Self = self;`
  // CHECK:STDERR:        ·                      ┃        [VirtualVarSelf]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn Long(var self: Self);
}

class Derived {
  extend base: Base;
  // CHECK:STDERR:        ╭─┤ fail_virtual.carbon:[[@LINE+9]]:21
  // CHECK:STDERR: ->     │   override fn Short(var self);
  // CHECK:STDERR:        ·                     ┳━━━━━━━
  // CHECK:STDERR:        ·                     ┗━━┫ error: `var self` is not supported in a virtual
  // CHECK:STDERR:        ·                        ┃        function; take `self` or `ref self`, and copy it
  // CHECK:STDERR:        ·                        ┃        in the body, such as `var copy: Self = self;`
  // CHECK:STDERR:        ·                        ┃        [VirtualVarSelf]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn Short(var self);
  // CHECK:STDERR:        ╭─┤ fail_virtual.carbon:[[@LINE+9]]:20
  // CHECK:STDERR: ->     │   override fn Long(var self: Derived);
  // CHECK:STDERR:        ·                    ┳━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                    ┗━━┫ error: `var self` is not supported in a virtual
  // CHECK:STDERR:        ·                       ┃        function; take `self` or `ref self`, and copy it
  // CHECK:STDERR:        ·                       ┃        in the body, such as `var copy: Self = self;`
  // CHECK:STDERR:        ·                       ┃        [VirtualVarSelf]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn Long(var self: Derived);
}

// --- fail_abstract.carbon

library "[[@TEST_NAME]]";

abstract class Abstract {
  // CHECK:STDERR:        ╭─┤ fail_abstract.carbon:[[@LINE+21]]:21
  // CHECK:STDERR:        │ abstract class Abstract {
  // CHECK:STDERR:        · ────────────┬────────────
  // CHECK:STDERR:        ·             ╰──┤ class was declared abstract here [ClassAbstractHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   abstract fn F(var self);
  // CHECK:STDERR:        ·                     ┳━━━
  // CHECK:STDERR:        ·                     ┗━━┫ error: binding pattern has abstract type `Abstract` in
  // CHECK:STDERR:        ·                        ┃        `var` pattern
  // CHECK:STDERR:        ·                        ┃        [AbstractTypeInVarPattern]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_abstract.carbon:[[@LINE+9]]:17
  // CHECK:STDERR: ->     │   abstract fn F(var self);
  // CHECK:STDERR:        ·                 ┳━━━━━━━
  // CHECK:STDERR:        ·                 ┗━━┫ error: `var self` is not supported in a virtual function;
  // CHECK:STDERR:        ·                    ┃        take `self` or `ref self`, and copy it in the body,
  // CHECK:STDERR:        ·                    ┃        such as `var copy: Self = self;`
  // CHECK:STDERR:        ·                    ┃        [VirtualVarSelf]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  abstract fn F(var self);
}

class Concrete {
  extend base: Abstract;
  // CHECK:STDERR:        ╭─┤ fail_abstract.carbon:[[@LINE+9]]:17
  // CHECK:STDERR: ->     │   override fn F(var self);
  // CHECK:STDERR:        ·                 ┳━━━━━━━
  // CHECK:STDERR:        ·                 ┗━━┫ error: `var self` is not supported in a virtual function;
  // CHECK:STDERR:        ·                    ┃        take `self` or `ref self`, and copy it in the body,
  // CHECK:STDERR:        ·                    ┃        such as `var copy: Self = self;`
  // CHECK:STDERR:        ·                    ┃        [VirtualVarSelf]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn F(var self);
}

// --- other_self.carbon

library "[[@TEST_NAME]]";

base class Base {
  virtual fn Value(self);
  virtual fn Ref(ref self);
  // This is not a virtual function.
  fn Var(var self);
}
