// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/array/bound_values.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/array/bound_values.carbon

// --- addition.carbon

library "[[@TEST_NAME]]";

var a:
//@dump-sem-ir-begin
    array(i32, 1 + 2)
//@dump-sem-ir-end
    = (1, 2, 3);
let b: array(i32, 3)* = &a;

// --- unsigned.carbon

library "[[@TEST_NAME]]";

var a:
//@dump-sem-ir-begin
    array(i32, 3 as u32)
//@dump-sem-ir-end
    = (1, 2, 3);
let b: array(i32, 3)* = &a;

// --- fail_global.carbon

library "[[@TEST_NAME]]";

// A global has a constant address, but its value is not constant.
var n: i32 = 2;
// CHECK:STDERR:        ╭─┤ fail_global.carbon:[[@LINE+7]]:22
// CHECK:STDERR: ->     │ alias A = array(i32, n);
// CHECK:STDERR:        ·                      ┳
// CHECK:STDERR:        ·                      ┗━━┫ error: array bound is not a constant
// CHECK:STDERR:        ·                         ┃        [InvalidArrayExpr]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
alias A = array(i32, n);

// --- fail_conversion.carbon

library "[[@TEST_NAME]]";

class Count { adapt i32; }
impl Count as Core.ImplicitAs(Core.IntLiteral) {
  fn Convert(unused self) -> Core.IntLiteral { return 2; }
}

// The source is constant, but the result of the conversion is not.
// CHECK:STDERR:        ╭─┤ fail_conversion.carbon:[[@LINE+7]]:22
// CHECK:STDERR: ->     │ alias A = array(i32, (7 as i32) as Count);
// CHECK:STDERR:        ·                      ━━━━━━━━━┳━━━━━━━━━
// CHECK:STDERR:        ·                               ┗━━┫ error: array bound is not a constant
// CHECK:STDERR:        ·                                  ┃        [InvalidArrayExpr]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
alias A = array(i32, (7 as i32) as Count);

// --- fail_generic_conversion.carbon

library "[[@TEST_NAME]]";

// The constraint promises a conversion, but doesn't promise that it can be
// evaluated at compile time. A type with a runtime conversion satisfies it.
class Slow { adapt {}; }
impl Slow as Core.ImplicitAs(Core.IntLiteral) {
  fn Convert(unused self) -> Core.IntLiteral { return 2; }
}

fn Add[T: Core.ImplicitAs(Core.IntLiteral)](
    // CHECK:STDERR:        ╭─┤ fail_generic_conversion.carbon:[[@LINE+8]]:42
    // CHECK:STDERR: ->     │     generic width: T, values: array(i32, width)) -> i32 {
    // CHECK:STDERR:        ·                                          ┳━━━━
    // CHECK:STDERR:        ·                                          ┗━━┫ error: array bound is not a
    // CHECK:STDERR:        ·                                             ┃        constant
    // CHECK:STDERR:        ·                                             ┃        [InvalidArrayExpr]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    generic width: T, values: array(i32, width)) -> i32 {
  return values[0] + values[1];
}

fn Use() -> i32 { return Add({} as Slow, (20, 22)); }

// --- fail_negative.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_negative.carbon:[[@LINE+7]]:19
// CHECK:STDERR: ->     │ var a: array(i32, -1);
// CHECK:STDERR:        ·                   ━┳
// CHECK:STDERR:        ·                    ┗━━┫ error: array bound of -1 is negative
// CHECK:STDERR:        ·                       ┃        [ArrayBoundNegative]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
var a: array(i32, -1);

// --- fail_overflow.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_overflow.carbon:[[@LINE+7]]:19
// CHECK:STDERR: ->     │ var a: array(i32, 39999999999999999993);
// CHECK:STDERR:        ·                   ━━┳━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                     ┗━━┫ error: array bound of 39999999999999999993 is too large
// CHECK:STDERR:        ·                        ┃        [ArrayBoundTooLarge]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
var a: array(i32, 39999999999999999993);

// --- fail_invalid_type_with_overflow.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_invalid_type_with_overflow.carbon:[[@LINE+8]]:14
// CHECK:STDERR: ->     │ var b: array(1, 39999999999999999993);
// CHECK:STDERR:        ·              ┳
// CHECK:STDERR:        ·              ┗━━┫ error: cannot implicitly convert non-type value of type
// CHECK:STDERR:        ·                 ┃        `Core.IntLiteral` to `type`
// CHECK:STDERR:        ·                 ┃        [ConversionFailureNonTypeToFacet]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
var b: array(1, 39999999999999999993);

// CHECK:STDOUT: --- addition.carbon = $addition
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %AddWith.type.4f7: type = facet_type <@AddWith, @AddWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness: <witness> = impl_witness imports.%AddWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %AddWith.facet: %AddWith.type.4f7 = facet_value Core.IntLiteral, (%AddWith.impl_witness) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.4e2: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(Core.IntLiteral, %AddWith.facet) [concrete]
// CHECK:STDOUT:   %.f1f: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.4e2, %AddWith.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.AddWith.impl.Op.type: type = fn_type @Core.IntLiteral.as.AddWith.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.AddWith.impl.Op: %Core.IntLiteral.as.AddWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.AddWith.impl.Op.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.AddWith.impl.Op [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %Array.95c: type = class_type @Array, @Array(%i32, %int_3.1ba) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.c5c: %Core.IntLiteral.as.AddWith.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.AddWith.impl.Op]
// CHECK:STDOUT:   %AddWith.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.c5c), @Core.IntLiteral.as.AddWith.impl.708 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %.loc6_21: type = splice_block %Array.loc6 [concrete = constants.%Array.95c] {
// CHECK:STDOUT:     %i32.loc6: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:     %impl.elem1: %.f1f = impl_witness_access constants.%AddWith.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.AddWith.impl.Op]
// CHECK:STDOUT:     %bound_method: <bound method> = bound_method %int_1, %impl.elem1 [concrete = constants.%Core.IntLiteral.as.AddWith.impl.Op.bound]
// CHECK:STDOUT:     %Core.IntLiteral.as.AddWith.impl.Op.call: init Core.IntLiteral = call %bound_method(%int_1, %int_2) [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:     %.loc6_18.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.AddWith.impl.Op.call [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:     %.loc6_18.2: Core.IntLiteral = converted %Core.IntLiteral.as.AddWith.impl.Op.call, %.loc6_18.1 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:     %Array.loc6: type = class_type @Array, @Array(constants.%i32, constants.%int_3.1ba) [concrete = constants.%Array.95c]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @__global_init() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- unsigned.carbon = $unsigned
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %u32: type = class_type @UInt, @UInt(%int_32) [concrete]
// CHECK:STDOUT:   %As.type.705: type = facet_type <@As, @As(%u32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.efd: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.c2b(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.0be: %Core.IntLiteral.as.As.impl.Convert.type.efd = struct_value () [symbolic]
// CHECK:STDOUT:   %From.fe9: Core.IntLiteral = symbolic_binding From, 0 [symbolic]
// CHECK:STDOUT:   %As.impl_witness.7c1: <witness> = impl_witness imports.%As.impl_witness_table.544, @Core.IntLiteral.as.As.impl.c2b(%int_32) [concrete]
// CHECK:STDOUT:   %As.facet: %As.type.705 = facet_value Core.IntLiteral, (%As.impl_witness.7c1) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.c36: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%u32, %As.facet) [concrete]
// CHECK:STDOUT:   %.55b: type = fn_type_with_self_type %As.WithSelf.Convert.type.c36, %As.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.c50: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.c2b(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.434: %Core.IntLiteral.as.As.impl.Convert.type.c50 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.As.impl.Convert.434 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.As.impl.Convert.434, @Core.IntLiteral.as.As.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.bd59: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_3.d32: %u32 = int_value 3 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.7af: type = facet_type <@ImplicitAs, @ImplicitAs(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %UInt.as.ImplicitAs.impl.Convert.type.f5c: type = fn_type @UInt.as.ImplicitAs.impl.Convert.1, @UInt.as.ImplicitAs.impl.1a1(%From.fe9) [symbolic]
// CHECK:STDOUT:   %UInt.as.ImplicitAs.impl.Convert.b13: %UInt.as.ImplicitAs.impl.Convert.type.f5c = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.194: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.fb8, @UInt.as.ImplicitAs.impl.1a1(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.5e3: %ImplicitAs.type.7af = facet_value %u32, (%ImplicitAs.impl_witness.194) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.7f2: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(Core.IntLiteral, %ImplicitAs.facet.5e3) [concrete]
// CHECK:STDOUT:   %.775: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.7f2, %ImplicitAs.facet.5e3 [concrete]
// CHECK:STDOUT:   %UInt.as.ImplicitAs.impl.Convert.type.400: type = fn_type @UInt.as.ImplicitAs.impl.Convert.1, @UInt.as.ImplicitAs.impl.1a1(%int_32) [concrete]
// CHECK:STDOUT:   %UInt.as.ImplicitAs.impl.Convert.ec2: %UInt.as.ImplicitAs.impl.Convert.type.400 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_3.d32, %UInt.as.ImplicitAs.impl.Convert.ec2 [concrete]
// CHECK:STDOUT:   %UInt.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %UInt.as.ImplicitAs.impl.Convert.ec2, @UInt.as.ImplicitAs.impl.Convert.1(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.e22: <bound method> = bound_method %int_3.d32, %UInt.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %Array.95c: type = class_type @Array, @Array(%i32, %int_3.1ba) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ef0: @Core.IntLiteral.as.As.impl.c2b.%Core.IntLiteral.as.As.impl.Convert.type (%Core.IntLiteral.as.As.impl.Convert.type.efd) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.As.impl.c2b.%Core.IntLiteral.as.As.impl.Convert (constants.%Core.IntLiteral.as.As.impl.Convert.0be)]
// CHECK:STDOUT:   %As.impl_witness_table.544 = impl_witness_table (%Core.import_ref.ef0), @Core.IntLiteral.as.As.impl.c2b [concrete]
// CHECK:STDOUT:   %Core.import_ref.aca: @UInt.as.ImplicitAs.impl.1a1.%UInt.as.ImplicitAs.impl.Convert.type (%UInt.as.ImplicitAs.impl.Convert.type.f5c) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.ImplicitAs.impl.1a1.%UInt.as.ImplicitAs.impl.Convert (constants.%UInt.as.ImplicitAs.impl.Convert.b13)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.fb8 = impl_witness_table (%Core.import_ref.aca), @UInt.as.ImplicitAs.impl.1a1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %.loc6_24: type = splice_block %Array.loc6 [concrete = constants.%Array.95c] {
// CHECK:STDOUT:     %i32.loc6: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %int_3.loc6: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:     %u32: type = type_literal constants.%u32 [concrete = constants.%u32]
// CHECK:STDOUT:     %impl.elem0.loc6_18.1: %.55b = impl_witness_access constants.%As.impl_witness.7c1, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.434]
// CHECK:STDOUT:     %bound_method.loc6_18.1: <bound method> = bound_method %int_3.loc6, %impl.elem0.loc6_18.1 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound]
// CHECK:STDOUT:     %specific_fn.loc6_18.1: <specific function> = specific_function %impl.elem0.loc6_18.1, @Core.IntLiteral.as.As.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc6_18.2: <bound method> = bound_method %int_3.loc6, %specific_fn.loc6_18.1 [concrete = constants.%bound_method.bd59]
// CHECK:STDOUT:     %Core.IntLiteral.as.As.impl.Convert.call: init %u32 = call %bound_method.loc6_18.2(%int_3.loc6) [concrete = constants.%int_3.d32]
// CHECK:STDOUT:     %.loc6_18.1: %u32 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call [concrete = constants.%int_3.d32]
// CHECK:STDOUT:     %.loc6_18.2: %u32 = converted %int_3.loc6, %.loc6_18.1 [concrete = constants.%int_3.d32]
// CHECK:STDOUT:     %impl.elem0.loc6_18.2: %.775 = impl_witness_access constants.%ImplicitAs.impl_witness.194, element0 [concrete = constants.%UInt.as.ImplicitAs.impl.Convert.ec2]
// CHECK:STDOUT:     %bound_method.loc6_18.3: <bound method> = bound_method %.loc6_18.2, %impl.elem0.loc6_18.2 [concrete = constants.%UInt.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:     %specific_fn.loc6_18.2: <specific function> = specific_function %impl.elem0.loc6_18.2, @UInt.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%UInt.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc6_18.4: <bound method> = bound_method %.loc6_18.2, %specific_fn.loc6_18.2 [concrete = constants.%bound_method.e22]
// CHECK:STDOUT:     %UInt.as.ImplicitAs.impl.Convert.call: init Core.IntLiteral = call %bound_method.loc6_18.4(%.loc6_18.2) [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:     %.loc6_18.3: Core.IntLiteral = value_of_initializer %UInt.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:     %.loc6_18.4: Core.IntLiteral = converted %.loc6_18.2, %.loc6_18.3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:     %Array.loc6: type = class_type @Array, @Array(constants.%i32, constants.%int_3.1ba) [concrete = constants.%Array.95c]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @__global_init() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
