// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/method/override_of_var_self.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/method/override_of_var_self.carbon

// --- fail_override.carbon

library "[[@TEST_NAME]]";

base class Base {
  virtual fn Short(var self);
  virtual fn Long(var self: Self);
  virtual fn ByValue(var self);
}

base class Derived {
  extend base: Base;
  // CHECK:STDERR:        ╭─┤ fail_override.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │   virtual fn Short(var self);
  // CHECK:STDERR:        ·   ───┬───────────────────────
  // CHECK:STDERR:        ·      ╰──┤ take `self` or `ref self` here; the override can still take `var self`
  // CHECK:STDERR:        ·         │ [OverrideOfVarSelfHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   override fn Short(var self);
  // CHECK:STDERR:        ·   ━━━━━━┳━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·         ┗━━┫ error: overriding a function that takes `var self` is not supported
  // CHECK:STDERR:        ·            ┃        [OverrideOfVarSelf]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn Short(var self);
  // CHECK:STDERR:        ╭─┤ fail_override.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │   virtual fn Long(var self: Self);
  // CHECK:STDERR:        ·   ───┬────────────────────────────
  // CHECK:STDERR:        ·      ╰──┤ take `self` or `ref self` here; the override can still take `var self`
  // CHECK:STDERR:        ·         │ [OverrideOfVarSelfHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   override fn Long(var self: Derived);
  // CHECK:STDERR:        ·   ━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·         ┗━━┫ error: overriding a function that takes `var self` is not supported
  // CHECK:STDERR:        ·            ┃        [OverrideOfVarSelf]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn Long(var self: Derived);
  // The caller makes the copy, whatever the override takes.
  // CHECK:STDERR:        ╭─┤ fail_override.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │   virtual fn ByValue(var self);
  // CHECK:STDERR:        ·   ───┬─────────────────────────
  // CHECK:STDERR:        ·      ╰──┤ take `self` or `ref self` here; the override can still take `var self`
  // CHECK:STDERR:        ·         │ [OverrideOfVarSelfHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   override fn ByValue(self);
  // CHECK:STDERR:        ·   ━━━━━━┳━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·         ┗━━┫ error: overriding a function that takes `var self` is not supported
  // CHECK:STDERR:        ·            ┃        [OverrideOfVarSelf]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn ByValue(self);
}

// The function is still the one of `Base`.
class MostDerived {
  extend base: Derived;
  // CHECK:STDERR:        ╭─┤ fail_override.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │   virtual fn Short(var self);
  // CHECK:STDERR:        ·   ───┬───────────────────────
  // CHECK:STDERR:        ·      ╰──┤ take `self` or `ref self` here; the override can still take `var self`
  // CHECK:STDERR:        ·         │ [OverrideOfVarSelfHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   override fn Short(ref self);
  // CHECK:STDERR:        ·   ━━━━━━┳━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·         ┗━━┫ error: overriding a function that takes `var self` is not supported
  // CHECK:STDERR:        ·            ┃        [OverrideOfVarSelf]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn Short(ref self);
}

// --- fail_form_var_self.carbon

library "[[@TEST_NAME]]";

// `self:? form(var Self)` is the same parameter as `var self`.
base class Base {
  virtual fn F(self:? form(var Self));
  virtual fn ByValue(self:? form(var Self));
}

base class Derived {
  extend base: Base;
  // CHECK:STDERR:        ╭─┤ fail_form_var_self.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │   virtual fn F(self:? form(var Self));
  // CHECK:STDERR:        ·   ───┬────────────────────────────────
  // CHECK:STDERR:        ·      ╰──┤ take `self` or `ref self` here; the override can still take `var self`
  // CHECK:STDERR:        ·         │ [OverrideOfVarSelfHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   override fn F(self:? form(var Self));
  // CHECK:STDERR:        ·   ━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·         ┗━━┫ error: overriding a function that takes `var self` is not supported
  // CHECK:STDERR:        ·            ┃        [OverrideOfVarSelf]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn F(self:? form(var Self));
  // The caller makes the copy, whatever the override takes.
  // CHECK:STDERR:        ╭─┤ fail_form_var_self.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │   virtual fn ByValue(self:? form(var Self));
  // CHECK:STDERR:        ·   ───┬──────────────────────────────────────
  // CHECK:STDERR:        ·      ╰──┤ take `self` or `ref self` here; the override can still take `var self`
  // CHECK:STDERR:        ·         │ [OverrideOfVarSelfHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   override fn ByValue(self);
  // CHECK:STDERR:        ·   ━━━━━━┳━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·         ┗━━┫ error: overriding a function that takes `var self` is not supported
  // CHECK:STDERR:        ·            ┃        [OverrideOfVarSelf]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn ByValue(self);
}

// --- fail_form_var_self_generic.carbon

library "[[@TEST_NAME]]";

base class Base(T: type) {
  // CHECK:STDERR:        ╭─┤ fail_form_var_self_generic.carbon:[[@LINE+6]]:16
  // CHECK:STDERR: ->     │   virtual fn F(self:? form(var Self)) {}
  // CHECK:STDERR:        ·                ━━━━━━━━━━┳━━━━━━━━━━
  // CHECK:STDERR:        ·                          ┗━━┫ warning: binding `self` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn F(self:? form(var Self)) {}
}

class Derived(T: type) {
  extend base: Base(T);
  // CHECK:STDERR:        ╭─┤ fail_form_var_self_generic.carbon:[[@LINE+18]]:3
  // CHECK:STDERR:        │   virtual fn F(self:? form(var Self)) {}
  // CHECK:STDERR:        ·   ───┬─────────────────────────────────
  // CHECK:STDERR:        ·      ╰──┤ take `self` or `ref self` here; the override can still take `var self`
  // CHECK:STDERR:        ·         │ [OverrideOfVarSelfHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   override fn F(self) {}
  // CHECK:STDERR:        ·   ━━━━━━┳━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·         ┗━━┫ error: overriding a function that takes `var self` is not supported
  // CHECK:STDERR:        ·            ┃        [OverrideOfVarSelf]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_form_var_self_generic.carbon:[[@LINE+6]]:17
  // CHECK:STDERR: ->     │   override fn F(self) {}
  // CHECK:STDERR:        ·                 ━━┳━
  // CHECK:STDERR:        ·                   ┗━━┫ warning: binding `self` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn F(self) {}
}

// --- fail_abstract.carbon

library "[[@TEST_NAME]]";

abstract class Abstract {
  // CHECK:STDERR:        ╭─┤ fail_abstract.carbon:[[@LINE+12]]:21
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
  abstract fn F(var self);
}

class Concrete {
  extend base: Abstract;
  override fn F(var self);
}

// --- fail_generic.carbon

library "[[@TEST_NAME]]";

base class Base(T: type) {
  // CHECK:STDERR:        ╭─┤ fail_generic.carbon:[[@LINE+12]]:20
  // CHECK:STDERR: ->     │   virtual fn F(var self, x: T) {}
  // CHECK:STDERR:        ·                    ━━┳━
  // CHECK:STDERR:        ·                      ┗━━┫ warning: binding `self` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_generic.carbon:[[@LINE+6]]:26
  // CHECK:STDERR: ->     │   virtual fn F(var self, x: T) {}
  // CHECK:STDERR:        ·                          ━━┳━
  // CHECK:STDERR:        ·                            ┗━━┫ warning: binding `x` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn F(var self, x: T) {}
}

class Derived(T: type) {
  extend base: Base(T);
  // CHECK:STDERR:        ╭─┤ fail_generic.carbon:[[@LINE+24]]:3
  // CHECK:STDERR:        │   virtual fn F(var self, x: T) {}
  // CHECK:STDERR:        ·   ───┬──────────────────────────
  // CHECK:STDERR:        ·      ╰──┤ take `self` or `ref self` here; the override can still take `var self`
  // CHECK:STDERR:        ·         │ [OverrideOfVarSelfHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   override fn F(var self, x: T) {}
  // CHECK:STDERR:        ·   ━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·         ┗━━┫ error: overriding a function that takes `var self` is not supported
  // CHECK:STDERR:        ·            ┃        [OverrideOfVarSelf]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_generic.carbon:[[@LINE+12]]:21
  // CHECK:STDERR: ->     │   override fn F(var self, x: T) {}
  // CHECK:STDERR:        ·                     ━━┳━
  // CHECK:STDERR:        ·                       ┗━━┫ warning: binding `self` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_generic.carbon:[[@LINE+6]]:27
  // CHECK:STDERR: ->     │   override fn F(var self, x: T) {}
  // CHECK:STDERR:        ·                           ━━┳━
  // CHECK:STDERR:        ·                             ┗━━┫ warning: binding `x` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn F(var self, x: T) {}
}

// --- library.carbon

library "[[@TEST_NAME]]";

base class Base {
  virtual fn F(var self);
}

// --- fail_import.carbon

library "[[@TEST_NAME]]";

import library "library";

class Derived {
  extend base: Base;
  // CHECK:STDERR:        ╭─┤ fail_import.carbon:[[@LINE+13]]:3
  // CHECK:STDERR: ->     │   override fn F(var self);
  // CHECK:STDERR:        ·   ━━━━━━┳━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·         ┗━━┫ error: overriding a function that takes `var self` is not supported
  // CHECK:STDERR:        ·            ┃        [OverrideOfVarSelf]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ library.carbon
  // CHECK:STDERR:        │   virtual fn F(var self);
  // CHECK:STDERR:        ·   ───┬───────────────────
  // CHECK:STDERR:        ·      ╰──┤ take `self` or `ref self` here; the override can still take `var self`
  // CHECK:STDERR:        ·         │ [OverrideOfVarSelfHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn F(var self);
}

// --- override_with_var_self.carbon

library "[[@TEST_NAME]]";

base class Base {
  virtual fn ByValue(self);
  virtual fn ByRef(ref self);
  // Nothing overrides it.
  virtual fn Var(var self);
}

class Derived {
  extend base: Base;
  impl as Core.Copy {
    // CHECK:STDERR:        ╭─┤ override_with_var_self.carbon:[[@LINE+6]]:11
    // CHECK:STDERR: ->     │     fn Op(self) -> Self { return {.base = {}}; }
    // CHECK:STDERR:        ·           ━━┳━
    // CHECK:STDERR:        ·             ┗━━┫ warning: binding `self` unused [UnusedBinding]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    fn Op(self) -> Self { return {.base = {}}; }
  }
  override fn ByValue(var self);
  override fn ByRef(var self);
}
