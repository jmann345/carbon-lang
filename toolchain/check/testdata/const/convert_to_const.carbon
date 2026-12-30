// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/const/convert_to_const.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/const/convert_to_const.carbon

// A conversion to `const T` that uses the prelude's blanket
// `impl forall [T: type, U: ImplicitAs(T)] U as ImplicitAs(const T)` is done at
// the caller, through `U as ImplicitAs(T)`.

// --- literal.carbon
library "[[@TEST_NAME]]";

fn F() -> const i32 {
  //@dump-sem-ir-begin
  let a: const i32 = 10;
  //@dump-sem-ir-end
  return a;
}

// --- user_impl_wins.carbon
library "[[@TEST_NAME]]";

// A more specific impl of `ImplicitAs(const i32)` is still used.
class C {}
impl C as Core.ImplicitAs(const i32) {
  // CHECK:STDERR:        ╭─┤ user_impl_wins.carbon:[[@LINE+6]]:14
  // CHECK:STDERR: ->     │   fn Convert(self) -> const i32 { return 1; }
  // CHECK:STDERR:        ·              ━━┳━
  // CHECK:STDERR:        ·                ┗━━┫ warning: binding `self` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Convert(self) -> const i32 { return 1; }
}
impl C as Core.ImplicitAs(i32) {
  // CHECK:STDERR:        ╭─┤ user_impl_wins.carbon:[[@LINE+6]]:14
  // CHECK:STDERR: ->     │   fn Convert(self) -> i32 { return 2; }
  // CHECK:STDERR:        ·              ━━┳━
  // CHECK:STDERR:        ·                ┗━━┫ warning: binding `self` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Convert(self) -> i32 { return 2; }
}

fn F(c: C) -> const i32 {
  //@dump-sem-ir-begin
  let x: const i32 = c;
  //@dump-sem-ir-end
  return x;
}

// --- fail_literal_out_of_range.carbon
library "[[@TEST_NAME]]";

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_literal_out_of_range.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   var c: const u8 = -1;
  // CHECK:STDERR:        ·   ━━━━━━━┳━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: negative integer value -1 converted to unsigned type `u8`
  // CHECK:STDERR:        ·             ┃        [NegativeIntInUnsignedType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var c: const u8 = -1;
  // CHECK:STDERR:        ╭─┤ fail_literal_out_of_range.carbon:[[@LINE+19]]:3
  // CHECK:STDERR: ->     │   var d: const u8 = 256;
  // CHECK:STDERR:        ·   ━━━━━━━┳━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: integer value 256 too large for type `u8`
  // CHECK:STDERR:        ·             ┃        [IntTooLargeForType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_literal_out_of_range.carbon:[[@LINE-8]]:7
  // CHECK:STDERR: ->     │   var c: const u8 = -1;
  // CHECK:STDERR:        ·       ━━━━━┳━━━━━
  // CHECK:STDERR:        ·            ┗━━┫ warning: binding `c` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_literal_out_of_range.carbon:[[@LINE+6]]:7
  // CHECK:STDERR: ->     │   var d: const u8 = 256;
  // CHECK:STDERR:        ·       ━━━━━┳━━━━━
  // CHECK:STDERR:        ·            ┗━━┫ warning: binding `d` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var d: const u8 = 256;
}

// --- fail_explicit_as_not_widened.carbon
library "[[@TEST_NAME]]";

// `as` reaches `const T` only from an `ImplicitAs(T)` impl, so an explicit-only
// conversion to `T` does not.
fn F(a: i64) {
  // CHECK:STDERR:        ╭─┤ fail_explicit_as_not_widened.carbon:[[@LINE+14]]:22
  // CHECK:STDERR: ->     │   let b: const i32 = a as const i32;
  // CHECK:STDERR:        ·                      ┳━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                      ┗━━┫ error: cannot convert expression of type `i64` to
  // CHECK:STDERR:        ·                         ┃        `const i32` with `as`
  // CHECK:STDERR:        ·                         ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_explicit_as_not_widened.carbon:[[@LINE+6]]:7
  // CHECK:STDERR: ->     │   let b: const i32 = a as const i32;
  // CHECK:STDERR:        ·       ━━━━━━┳━━━━━
  // CHECK:STDERR:        ·             ┗━━┫ warning: binding `b` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let b: const i32 = a as const i32;
}

// --- fail_struct_not_widened.carbon
library "[[@TEST_NAME]]";

// A struct literal converts to a struct type without an impl, so it does not
// reach `const` of that type.
fn F() {
  // CHECK:STDERR:        ╭─┤ fail_struct_not_widened.carbon:[[@LINE+15]]:28
  // CHECK:STDERR: ->     │   let s: const {.a: i32} = {.a = 3};
  // CHECK:STDERR:        ·                            ┳━━━━━━━
  // CHECK:STDERR:        ·                            ┗━━┫ error: cannot implicitly convert expression of
  // CHECK:STDERR:        ·                               ┃        type `{.a: Core.IntLiteral}` to
  // CHECK:STDERR:        ·                               ┃        `const {.a: i32}`
  // CHECK:STDERR:        ·                               ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_struct_not_widened.carbon:[[@LINE+6]]:7
  // CHECK:STDERR: ->     │   let s: const {.a: i32} = {.a = 3};
  // CHECK:STDERR:        ·       ━━━━━━━━━┳━━━━━━━━
  // CHECK:STDERR:        ·                ┗━━┫ warning: binding `s` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let s: const {.a: i32} = {.a = 3};
}


// --- fail_incomplete_source.carbon
library "[[@TEST_NAME]]";

// The incomplete source type is diagnosed once.
class Inc;
fn F(p: Inc*) {
  // CHECK:STDERR:        ╭─┤ fail_incomplete_source.carbon:[[@LINE+25]]:22
  // CHECK:STDERR:        │ class Inc;
  // CHECK:STDERR:        ·       ─┬─
  // CHECK:STDERR:        ·        ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   let x: const i32 = *p;
  // CHECK:STDERR:        ·                      ━┳
  // CHECK:STDERR:        ·                       ┗━━┫ error: built-in conversion from incomplete type `Inc`
  // CHECK:STDERR:        ·                          ┃        [IncompleteTypeInBuiltinConversion]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_incomplete_source.carbon:[[@LINE+14]]:22
  // CHECK:STDERR: ->     │   let x: const i32 = *p;
  // CHECK:STDERR:        ·                      ┳━
  // CHECK:STDERR:        ·                      ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·                         ┃        `Inc` to `const i32`
  // CHECK:STDERR:        ·                         ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_incomplete_source.carbon:[[@LINE+6]]:7
  // CHECK:STDERR: ->     │   let x: const i32 = *p;
  // CHECK:STDERR:        ·       ━━━━━━┳━━━━━
  // CHECK:STDERR:        ·             ┗━━┫ warning: binding `x` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let x: const i32 = *p;
}

// CHECK:STDOUT: --- literal.carbon = $literal
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %const.003: type = const_type %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.a76: type = pattern_type %const.003 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type.a76 = value_binding_pattern a [concrete]
// CHECK:STDOUT:   %int_10.64f: Core.IntLiteral = int_value 10 [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_10.64f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_10.64f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_10.6a3: %i32 = int_value 10 [concrete]
// CHECK:STDOUT:   %int_10.609: %const.003 = int_value 10 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() -> out %return.param: %const.003 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_10: Core.IntLiteral = int_value 10 [concrete = constants.%int_10.64f]
// CHECK:STDOUT:   %impl.elem0.loc5: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc5_22.1: <bound method> = bound_method %int_10, %impl.elem0.loc5 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc5: <specific function> = specific_function %impl.elem0.loc5, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_22.2: <bound method> = bound_method %int_10, %specific_fn.loc5 [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc5_22.2(%int_10) [concrete = constants.%int_10.6a3]
// CHECK:STDOUT:   %.loc5_22.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_10.6a3]
// CHECK:STDOUT:   %.loc5_22.2: %const.003 = as_compatible %.loc5_22.1 [concrete = constants.%int_10.609]
// CHECK:STDOUT:   %.loc5_22.3: %const.003 = converted %.loc5_22.1, %.loc5_22.2 [concrete = constants.%int_10.609]
// CHECK:STDOUT:   %.loc5_22.4: %const.003 = converted %int_10, %.loc5_22.3 [concrete = constants.%int_10.609]
// CHECK:STDOUT:   %.loc5_10: type = splice_block %const.loc5 [concrete = constants.%const.003] {
// CHECK:STDOUT:     %i32.loc5: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %const.loc5: type = const_type %i32.loc5 [concrete = constants.%const.003]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %a: %const.003 = wrapper_binding a, %.loc5_22.4
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.a76 = value_binding_pattern a [concrete = constants.%a.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_22.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_22.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- user_impl_wins.carbon = $user_impl_wins
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %const.003: type = const_type %i32 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.686: type = facet_type <@ImplicitAs, @ImplicitAs(%const.003)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.8f6: <witness> = impl_witness @C.as.ImplicitAs.impl.7b7.%ImplicitAs.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.a76: type = pattern_type %const.003 [concrete]
// CHECK:STDOUT:   %C.as.ImplicitAs.impl.Convert.type.175: type = fn_type @C.as.ImplicitAs.impl.Convert.loc12 [concrete]
// CHECK:STDOUT:   %C.as.ImplicitAs.impl.Convert.dab: %C.as.ImplicitAs.impl.Convert.type.175 = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.72e: %ImplicitAs.type.686 = facet_value %C, (%ImplicitAs.impl_witness.8f6) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.928: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%const.003, %ImplicitAs.facet.72e) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %x.patt.924: %pattern_type.a76 = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %.f8b: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.928, %ImplicitAs.facet.72e [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%c.param: %C) -> out %return.param: %const.003 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: %C = name_ref c, %c
// CHECK:STDOUT:   %impl.elem0.loc26: %.f8b = impl_witness_access constants.%ImplicitAs.impl_witness.8f6, element0 [concrete = constants.%C.as.ImplicitAs.impl.Convert.dab]
// CHECK:STDOUT:   %bound_method.loc26: <bound method> = bound_method %c.ref, %impl.elem0.loc26
// CHECK:STDOUT:   %C.as.ImplicitAs.impl.Convert.call: init %const.003 = call %bound_method.loc26(%c.ref)
// CHECK:STDOUT:   %.loc26_22.1: %const.003 = value_of_initializer %C.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc26_22.2: %const.003 = converted %c.ref, %.loc26_22.1
// CHECK:STDOUT:   %.loc26_10: type = splice_block %const.loc26 [concrete = constants.%const.003] {
// CHECK:STDOUT:     %i32.loc26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %const.loc26: type = const_type %i32.loc26 [concrete = constants.%const.003]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %x: %const.003 = wrapper_binding x, %.loc26_22.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.a76 = value_binding_pattern x [concrete = constants.%x.patt.924]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc26_22.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc26_22.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc26_22.3(%self.param: ref %const.003) = "no_op";
// CHECK:STDOUT:
