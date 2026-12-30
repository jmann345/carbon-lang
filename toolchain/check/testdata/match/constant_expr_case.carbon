// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// TODO: Extend the "int" min_prelude to support basic integer operations, so we
// can use it here.
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/constant_expr_case.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/constant_expr_case.carbon

// Constant integer expression patterns (plan RF-4): a `case` expression is
// admitted whenever its value is a concrete constant integer, so constant
// arithmetic works the same way as a plain literal. Each comparison still
// evaluates the expression `==` the scrutinee, in that operand order.
//@dump-sem-ir-begin
fn F(x: i32) -> i32 {
  match (x) {
    case 2 + 3 => { return 1; }
    case -(4 * 4) => { return 2; }
    default => { return 0; }
  }
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- constant_expr_case.carbon = $constant_expr_case
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %x.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %AddWith.type.4f7: type = facet_type <@AddWith, @AddWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness: <witness> = impl_witness imports.%AddWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %AddWith.facet: %AddWith.type.4f7 = facet_value Core.IntLiteral, (%AddWith.impl_witness) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.4e2: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(Core.IntLiteral, %AddWith.facet) [concrete]
// CHECK:STDOUT:   %.f1f: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.4e2, %AddWith.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.AddWith.impl.Op.type: type = fn_type @Core.IntLiteral.as.AddWith.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.AddWith.impl.Op: %Core.IntLiteral.as.AddWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.AddWith.impl.Op.bound: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.AddWith.impl.Op [concrete]
// CHECK:STDOUT:   %int_5.64b: Core.IntLiteral = int_value 5 [concrete]
// CHECK:STDOUT:   %EqWith.type.4ba: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %T.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.113c2b.1: type = fn_type @T.as_type.as.EqWith.impl.Equal.1, @T.as_type.as.EqWith.impl(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.618b63.1: %T.as_type.as.EqWith.impl.Equal.type.113c2b.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.113c2b.2: type = fn_type @T.as_type.as.EqWith.impl.Equal.2, @T.as_type.as.EqWith.impl(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.618b63.2: %T.as_type.as.EqWith.impl.Equal.type.113c2b.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.f0b: <witness> = impl_witness imports.%EqWith.impl_witness_table.470, @T.as_type.as.EqWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %EqWith.facet.60d: %EqWith.type.4ba = facet_value Core.IntLiteral, (%EqWith.impl_witness.f0b) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.39d: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.60d) [concrete]
// CHECK:STDOUT:   %.2bd: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.39d, %EqWith.facet.60d [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.6e3f2a.1: type = fn_type @T.as_type.as.EqWith.impl.Equal.2, @T.as_type.as.EqWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.3e1d9b.1: %T.as_type.as.EqWith.impl.Equal.type.6e3f2a.1 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.6e3f2a.2: type = fn_type @T.as_type.as.EqWith.impl.Equal.1, @T.as_type.as.EqWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.3e1d9b.2: %T.as_type.as.EqWith.impl.Equal.type.6e3f2a.2 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.bf971c.1: <bound method> = bound_method %int_5.64b, %T.as_type.as.EqWith.impl.Equal.3e1d9b.2 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.a5bac3.1: <specific function> = specific_function %T.as_type.as.EqWith.impl.Equal.3e1d9b.2, @T.as_type.as.EqWith.impl.Equal.1(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %bound_method.3b5071.1: <bound method> = bound_method %int_5.64b, %T.as_type.as.EqWith.impl.Equal.specific_fn.a5bac3.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.bf971c.2: <bound method> = bound_method %int_5.64b, %T.as_type.as.EqWith.impl.Equal.3e1d9b.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.a5bac3.2: <specific function> = specific_function %T.as_type.as.EqWith.impl.Equal.3e1d9b.1, @T.as_type.as.EqWith.impl.Equal.2(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %bound_method.3b5071.2: <bound method> = bound_method %int_5.64b, %T.as_type.as.EqWith.impl.Equal.specific_fn.a5bac3.2 [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ad9: <bound method> = bound_method %int_5.64b, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.0f0: <bound method> = bound_method %int_5.64b, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_5.708: %i32 = int_value 5 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %int_4: Core.IntLiteral = int_value 4 [concrete]
// CHECK:STDOUT:   %MulWith.type.438: type = facet_type <@MulWith, @MulWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %MulWith.impl_witness: <witness> = impl_witness imports.%MulWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %MulWith.facet: %MulWith.type.438 = facet_value Core.IntLiteral, (%MulWith.impl_witness) [concrete]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type.e6c: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(Core.IntLiteral, %MulWith.facet) [concrete]
// CHECK:STDOUT:   %.7f9: type = fn_type_with_self_type %MulWith.WithSelf.Op.type.e6c, %MulWith.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.MulWith.impl.Op.type: type = fn_type @Core.IntLiteral.as.MulWith.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.MulWith.impl.Op: %Core.IntLiteral.as.MulWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.MulWith.impl.Op.bound: <bound method> = bound_method %int_4, %Core.IntLiteral.as.MulWith.impl.Op [concrete]
// CHECK:STDOUT:   %int_16: Core.IntLiteral = int_value 16 [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness imports.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value Core.IntLiteral, (%Negate.impl_witness) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.43b: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [concrete]
// CHECK:STDOUT:   %.325: type = fn_type_with_self_type %Negate.WithSelf.Op.type.43b, %Negate.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.type: type = fn_type @Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op: %Core.IntLiteral.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound: <bound method> = bound_method %int_16, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-16.8e1: Core.IntLiteral = int_value -16 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.6f6a08.1: <bound method> = bound_method %int_-16.8e1, %T.as_type.as.EqWith.impl.Equal.3e1d9b.2 [concrete]
// CHECK:STDOUT:   %bound_method.b5634b.1: <bound method> = bound_method %int_-16.8e1, %T.as_type.as.EqWith.impl.Equal.specific_fn.a5bac3.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.6f6a08.2: <bound method> = bound_method %int_-16.8e1, %T.as_type.as.EqWith.impl.Equal.3e1d9b.1 [concrete]
// CHECK:STDOUT:   %bound_method.b5634b.2: <bound method> = bound_method %int_-16.8e1, %T.as_type.as.EqWith.impl.Equal.specific_fn.a5bac3.2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.72f: <bound method> = bound_method %int_-16.8e1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.0e5: <bound method> = bound_method %int_-16.8e1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_-16.304: %i32 = int_value -16 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.7df: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.98b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.abd97d.1 = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.c5c0: %Core.IntLiteral.as.AddWith.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.AddWith.impl.Op]
// CHECK:STDOUT:   %AddWith.impl_witness_table = impl_witness_table (%Core.import_ref.abd97d.1, %Core.import_ref.c5c0), @Core.IntLiteral.as.AddWith.impl.708 [concrete]
// CHECK:STDOUT:   %Core.import_ref.bfd: @T.as_type.as.EqWith.impl.%T.as_type.as.EqWith.impl.Equal.type.2 (%T.as_type.as.EqWith.impl.Equal.type.113c2b.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.EqWith.impl.%T.as_type.as.EqWith.impl.Equal.2 (constants.%T.as_type.as.EqWith.impl.Equal.618b63.1)]
// CHECK:STDOUT:   %Core.import_ref.9be = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.470 = impl_witness_table (%Core.import_ref.bfd, %Core.import_ref.9be), @T.as_type.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Core.Equal.2c0: @T.as_type.as.EqWith.impl.%T.as_type.as.EqWith.impl.Equal.type.1 (%T.as_type.as.EqWith.impl.Equal.type.113c2b.2) = import_ref Core//prelude/types/int, Equal, loaded [symbolic = @T.as_type.as.EqWith.impl.%T.as_type.as.EqWith.impl.Equal.1 (constants.%T.as_type.as.EqWith.impl.Equal.618b63.2)]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd97d.2 = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.4ac: %Core.IntLiteral.as.MulWith.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.MulWith.impl.Op]
// CHECK:STDOUT:   %MulWith.impl_witness_table = impl_witness_table (%Core.import_ref.abd97d.2, %Core.import_ref.4ac), @Core.IntLiteral.as.MulWith.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd97d.3 = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.900: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd97d.3, %Core.import_ref.900), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %x.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%x.param_patt]
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt [concrete = constants.%x.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc20_17 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc20_17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc20: Core.Form = init_form %i32.loc20_17 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %x.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc20_9: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %x: %i32 = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%x.param: %i32) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref: %i32 = name_ref x, %x
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt.loc22: %pattern_type.dc0 = expr_pattern %.loc22_12.5 [concrete] in {
// CHECK:STDOUT:       %int_2.loc22: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:       %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3]
// CHECK:STDOUT:       %impl.elem1.loc22: %.f1f = impl_witness_access constants.%AddWith.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.AddWith.impl.Op]
// CHECK:STDOUT:       %bound_method.loc22_12.3: <bound method> = bound_method %int_2.loc22, %impl.elem1.loc22 [concrete = constants.%Core.IntLiteral.as.AddWith.impl.Op.bound]
// CHECK:STDOUT:       %Core.IntLiteral.as.AddWith.impl.Op.call: init Core.IntLiteral = call %bound_method.loc22_12.3(%int_2.loc22, %int_3) [concrete = constants.%int_5.64b]
// CHECK:STDOUT:       %.loc22_12.4: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.AddWith.impl.Op.call [concrete = constants.%int_5.64b]
// CHECK:STDOUT:       %.loc22_12.5: Core.IntLiteral = converted %Core.IntLiteral.as.AddWith.impl.Op.call, %.loc22_12.4 [concrete = constants.%int_5.64b]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc22_12.1: Core.IntLiteral = splice_block %.loc22_12.5 [concrete = constants.%int_5.64b] {
// CHECK:STDOUT:     %int_2.loc22: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:     %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3]
// CHECK:STDOUT:     %impl.elem1.loc22: %.f1f = impl_witness_access constants.%AddWith.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.AddWith.impl.Op]
// CHECK:STDOUT:     %bound_method.loc22_12.3: <bound method> = bound_method %int_2.loc22, %impl.elem1.loc22 [concrete = constants.%Core.IntLiteral.as.AddWith.impl.Op.bound]
// CHECK:STDOUT:     %Core.IntLiteral.as.AddWith.impl.Op.call: init Core.IntLiteral = call %bound_method.loc22_12.3(%int_2.loc22, %int_3) [concrete = constants.%int_5.64b]
// CHECK:STDOUT:     %.loc22_12.4: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.AddWith.impl.Op.call [concrete = constants.%int_5.64b]
// CHECK:STDOUT:     %.loc22_12.5: Core.IntLiteral = converted %Core.IntLiteral.as.AddWith.impl.Op.call, %.loc22_12.4 [concrete = constants.%int_5.64b]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %impl.elem0.loc22_16: %.2bd = impl_witness_access constants.%EqWith.impl_witness.f0b, element0 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.3e1d9b.2]
// CHECK:STDOUT:   %bound_method.loc22_16.1: <bound method> = bound_method %.loc22_12.1, %impl.elem0.loc22_16 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.bf971c.1]
// CHECK:STDOUT:   %specific_fn.loc22_16: <specific function> = specific_function %impl.elem0.loc22_16, @T.as_type.as.EqWith.impl.Equal.1(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.a5bac3.1]
// CHECK:STDOUT:   %bound_method.loc22_16.2: <bound method> = bound_method %.loc22_12.1, %specific_fn.loc22_16 [concrete = constants.%bound_method.3b5071.1]
// CHECK:STDOUT:   %.loc22_16.1: %T.as_type.as.EqWith.impl.Equal.type.6e3f2a.1 = specific_constant imports.%Core.Equal.2c0, @T.as_type.as.EqWith.impl(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.3e1d9b.1]
// CHECK:STDOUT:   %Equal.ref.loc22: %T.as_type.as.EqWith.impl.Equal.type.6e3f2a.1 = name_ref Equal, %.loc22_16.1 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.3e1d9b.1]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.loc22: <bound method> = bound_method %.loc22_12.1, %Equal.ref.loc22 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.bf971c.2]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.loc22: <specific function> = specific_function %Equal.ref.loc22, @T.as_type.as.EqWith.impl.Equal.2(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.a5bac3.2]
// CHECK:STDOUT:   %bound_method.loc22_16.3: <bound method> = bound_method %.loc22_12.1, %T.as_type.as.EqWith.impl.Equal.specific_fn.loc22 [concrete = constants.%bound_method.3b5071.2]
// CHECK:STDOUT:   %impl.elem0.loc22_12: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc22_12.1: <bound method> = bound_method %.loc22_12.1, %impl.elem0.loc22_12 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ad9]
// CHECK:STDOUT:   %specific_fn.loc22_12: <specific function> = specific_function %impl.elem0.loc22_12, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc22_12.2: <bound method> = bound_method %.loc22_12.1, %specific_fn.loc22_12 [concrete = constants.%bound_method.0f0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_12: init %i32 = call %bound_method.loc22_12.2(%.loc22_12.1) [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc22_12.2: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_12 [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc22_12.3: %i32 = converted %.loc22_12.1, %.loc22_12.2 [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call.loc22: init bool = call %bound_method.loc22_16.3(%.loc22_12.3, %x.ref)
// CHECK:STDOUT:   %.loc22_16.2: bool = value_of_initializer %T.as_type.as.EqWith.impl.Equal.call.loc22
// CHECK:STDOUT:   %.loc22_16.3: bool = converted %T.as_type.as.EqWith.impl.Equal.call.loc22, %.loc22_16.2
// CHECK:STDOUT:   if %.loc22_16.3 br !match.case.then.loc22 else br !match.case.else.loc22
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc22:
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc22_29: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc22_29.1: <bound method> = bound_method %int_1, %impl.elem0.loc22_29 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc22_29: <specific function> = specific_function %impl.elem0.loc22_29, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc22_29.2: <bound method> = bound_method %int_1, %specific_fn.loc22_29 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_29: init %i32 = call %bound_method.loc22_29.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc22_29: init %i32 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_29 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc22_29
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc22:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt.loc23: %pattern_type.dc0 = expr_pattern %.loc23_10.5 [concrete] in {
// CHECK:STDOUT:       %int_4.loc23_12: Core.IntLiteral = int_value 4 [concrete = constants.%int_4]
// CHECK:STDOUT:       %int_4.loc23_16: Core.IntLiteral = int_value 4 [concrete = constants.%int_4]
// CHECK:STDOUT:       %impl.elem1.loc23_14: %.7f9 = impl_witness_access constants.%MulWith.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.MulWith.impl.Op]
// CHECK:STDOUT:       %bound_method.loc23_14: <bound method> = bound_method %int_4.loc23_12, %impl.elem1.loc23_14 [concrete = constants.%Core.IntLiteral.as.MulWith.impl.Op.bound]
// CHECK:STDOUT:       %Core.IntLiteral.as.MulWith.impl.Op.call: init Core.IntLiteral = call %bound_method.loc23_14(%int_4.loc23_12, %int_4.loc23_16) [concrete = constants.%int_16]
// CHECK:STDOUT:       %impl.elem1.loc23_10: %.325 = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:       %bound_method.loc23_10.3: <bound method> = bound_method %Core.IntLiteral.as.MulWith.impl.Op.call, %impl.elem1.loc23_10 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound]
// CHECK:STDOUT:       %.loc23_14.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.MulWith.impl.Op.call [concrete = constants.%int_16]
// CHECK:STDOUT:       %.loc23_14.2: Core.IntLiteral = converted %Core.IntLiteral.as.MulWith.impl.Op.call, %.loc23_14.1 [concrete = constants.%int_16]
// CHECK:STDOUT:       %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc23_10.3(%.loc23_14.2) [concrete = constants.%int_-16.8e1]
// CHECK:STDOUT:       %.loc23_10.4: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-16.8e1]
// CHECK:STDOUT:       %.loc23_10.5: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc23_10.4 [concrete = constants.%int_-16.8e1]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc23_10.1: Core.IntLiteral = splice_block %.loc23_10.5 [concrete = constants.%int_-16.8e1] {
// CHECK:STDOUT:     %int_4.loc23_12: Core.IntLiteral = int_value 4 [concrete = constants.%int_4]
// CHECK:STDOUT:     %int_4.loc23_16: Core.IntLiteral = int_value 4 [concrete = constants.%int_4]
// CHECK:STDOUT:     %impl.elem1.loc23_14: %.7f9 = impl_witness_access constants.%MulWith.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.MulWith.impl.Op]
// CHECK:STDOUT:     %bound_method.loc23_14: <bound method> = bound_method %int_4.loc23_12, %impl.elem1.loc23_14 [concrete = constants.%Core.IntLiteral.as.MulWith.impl.Op.bound]
// CHECK:STDOUT:     %Core.IntLiteral.as.MulWith.impl.Op.call: init Core.IntLiteral = call %bound_method.loc23_14(%int_4.loc23_12, %int_4.loc23_16) [concrete = constants.%int_16]
// CHECK:STDOUT:     %impl.elem1.loc23_10: %.325 = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:     %bound_method.loc23_10.3: <bound method> = bound_method %Core.IntLiteral.as.MulWith.impl.Op.call, %impl.elem1.loc23_10 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound]
// CHECK:STDOUT:     %.loc23_14.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.MulWith.impl.Op.call [concrete = constants.%int_16]
// CHECK:STDOUT:     %.loc23_14.2: Core.IntLiteral = converted %Core.IntLiteral.as.MulWith.impl.Op.call, %.loc23_14.1 [concrete = constants.%int_16]
// CHECK:STDOUT:     %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc23_10.3(%.loc23_14.2) [concrete = constants.%int_-16.8e1]
// CHECK:STDOUT:     %.loc23_10.4: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-16.8e1]
// CHECK:STDOUT:     %.loc23_10.5: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc23_10.4 [concrete = constants.%int_-16.8e1]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %impl.elem0.loc23_19: %.2bd = impl_witness_access constants.%EqWith.impl_witness.f0b, element0 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.3e1d9b.2]
// CHECK:STDOUT:   %bound_method.loc23_19.1: <bound method> = bound_method %.loc23_10.1, %impl.elem0.loc23_19 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.6f6a08.1]
// CHECK:STDOUT:   %specific_fn.loc23_19: <specific function> = specific_function %impl.elem0.loc23_19, @T.as_type.as.EqWith.impl.Equal.1(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.a5bac3.1]
// CHECK:STDOUT:   %bound_method.loc23_19.2: <bound method> = bound_method %.loc23_10.1, %specific_fn.loc23_19 [concrete = constants.%bound_method.b5634b.1]
// CHECK:STDOUT:   %.loc23_19.1: %T.as_type.as.EqWith.impl.Equal.type.6e3f2a.1 = specific_constant imports.%Core.Equal.2c0, @T.as_type.as.EqWith.impl(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.3e1d9b.1]
// CHECK:STDOUT:   %Equal.ref.loc23: %T.as_type.as.EqWith.impl.Equal.type.6e3f2a.1 = name_ref Equal, %.loc23_19.1 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.3e1d9b.1]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.loc23: <bound method> = bound_method %.loc23_10.1, %Equal.ref.loc23 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.6f6a08.2]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.loc23: <specific function> = specific_function %Equal.ref.loc23, @T.as_type.as.EqWith.impl.Equal.2(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.a5bac3.2]
// CHECK:STDOUT:   %bound_method.loc23_19.3: <bound method> = bound_method %.loc23_10.1, %T.as_type.as.EqWith.impl.Equal.specific_fn.loc23 [concrete = constants.%bound_method.b5634b.2]
// CHECK:STDOUT:   %impl.elem0.loc23_10: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc23_10.1: <bound method> = bound_method %.loc23_10.1, %impl.elem0.loc23_10 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.72f]
// CHECK:STDOUT:   %specific_fn.loc23_10: <specific function> = specific_function %impl.elem0.loc23_10, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc23_10.2: <bound method> = bound_method %.loc23_10.1, %specific_fn.loc23_10 [concrete = constants.%bound_method.0e5]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_10: init %i32 = call %bound_method.loc23_10.2(%.loc23_10.1) [concrete = constants.%int_-16.304]
// CHECK:STDOUT:   %.loc23_10.2: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_10 [concrete = constants.%int_-16.304]
// CHECK:STDOUT:   %.loc23_10.3: %i32 = converted %.loc23_10.1, %.loc23_10.2 [concrete = constants.%int_-16.304]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call.loc23: init bool = call %bound_method.loc23_19.3(%.loc23_10.3, %x.ref)
// CHECK:STDOUT:   %.loc23_19.2: bool = value_of_initializer %T.as_type.as.EqWith.impl.Equal.call.loc23
// CHECK:STDOUT:   %.loc23_19.3: bool = converted %T.as_type.as.EqWith.impl.Equal.call.loc23, %.loc23_19.2
// CHECK:STDOUT:   if %.loc23_19.3 br !match.case.then.loc23 else br !match.case.else.loc23
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc23:
// CHECK:STDOUT:   %int_2.loc23: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem0.loc23_32: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc23_32.1: <bound method> = bound_method %int_2.loc23, %impl.elem0.loc23_32 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f]
// CHECK:STDOUT:   %specific_fn.loc23_32: <specific function> = specific_function %impl.elem0.loc23_32, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc23_32.2: <bound method> = bound_method %int_2.loc23, %specific_fn.loc23_32 [concrete = constants.%bound_method.7df]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_32: init %i32 = call %bound_method.loc23_32.2(%int_2.loc23) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc23_32: init %i32 = converted %int_2.loc23, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_32 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   return %.loc23_32
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc23:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc24: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc24_26.1: <bound method> = bound_method %int_0, %impl.elem0.loc24 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc24: <specific function> = specific_function %impl.elem0.loc24, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc24_26.2: <bound method> = bound_method %int_0, %specific_fn.loc24 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24: init %i32 = call %bound_method.loc24_26.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc24: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_12.1(%self.param: ref Core.IntLiteral) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_12.2(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_12.3(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_16(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
