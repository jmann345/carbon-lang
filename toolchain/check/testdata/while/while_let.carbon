// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/while/while_let.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/while/while_let.carbon

// while-let (W-012): the loop header re-evaluates the initializer and
// re-tests the pattern each iteration (`while.body`/`while.done`), and the
// bind pass rebinds in the body block; the bindings live in the loop scope.

// --- pop_loop.carbon
library "[[@TEST_NAME]]";

choice OptInt {
  Some(x: i32),
  None
}
fn Next(n: i32) -> OptInt {
  if (n > 0) {
    return OptInt.Some(n - 1);
  }
  return OptInt.None;
}

//@dump-sem-ir-begin
fn F(start: i32) -> i32 {
  var cur: i32 = start;
  while (let .Some(x: i32) = Next(cur)) {
    cur = x;
  }
  return cur;
}
//@dump-sem-ir-end

// --- break_continue.carbon
library "[[@TEST_NAME]]";

choice OptInt {
  Some(x: i32),
  None
}
fn Next(n: i32) -> OptInt {
  if (n > 0) {
    return OptInt.Some(n - 1);
  }
  return OptInt.None;
}

//@dump-sem-ir-begin
fn F(start: i32) -> i32 {
  var cur: i32 = start;
  var total: i32 = 0;
  while (let .Some(x: i32) = Next(cur)) {
    cur = x;
    if (x == 3) {
      break;
    }
    if (x == 5) {
      continue;
    }
    total = total + x;
  }
  return total;
}
//@dump-sem-ir-end

// --- var_alternative.carbon
library "[[@TEST_NAME]]";

// The var-alternative lane in a loop: per-iteration on-demand storage in
// the body block.
choice OptInt {
  Some(x: i32),
  None
}
fn Next(n: i32) -> OptInt {
  if (n > 0) {
    return OptInt.Some(n - 1);
  }
  return OptInt.None;
}

//@dump-sem-ir-begin
fn F(start: i32) -> i32 {
  var cur: i32 = start;
  while (var .Some(x: i32) = Next(cur)) {
    x = x - 1;
    cur = x;
  }
  return cur;
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- pop_loop.carbon = $pop_loop
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %OptInt: type = class_type @OptInt [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.ece: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.023: type = struct_type {.discriminant: %u1, .payload: %.ece} [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ff6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %Next.type: type = fn_type @Next [concrete]
// CHECK:STDOUT:   %Next: %Next.type = struct_value () [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %start.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %start.patt: %pattern_type.d94 = wrapper_binding_pattern start, %start.param_patt [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %cur.patt: %pattern_type.d94 = ref_binding_pattern cur [concrete]
// CHECK:STDOUT:   %cur.var_patt: %pattern_type.d94 = var_pattern %cur.patt [concrete]
// CHECK:STDOUT:   %x.patt.16f: %pattern_type.d94 = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %.3cd: %pattern_type.6e0 = tuple_pattern (%x.patt.16f) [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_38.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_38.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_38.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.af1: %SubobjectDestroy.type = facet_value %.ece, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.271: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.af1) [concrete]
// CHECK:STDOUT:   %Destroy.facet.586: %Destroy.type = facet_value %.ece, (%DestroyImpl.impl_witness.271, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_38.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6f6: %SubobjectDestroy.type = facet_value %OptInt, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d91: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6f6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.a4c: %Destroy.type = facet_value %OptInt, (%DestroyImpl.impl_witness.d91, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.cee: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %AssignWith.type.3ba: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.ff6: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.2d9(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.4b3: %Int.as.AssignWith.impl.Op.type.ff6 = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.422: <witness> = impl_witness imports.%AssignWith.impl_witness_table.802, @Int.as.AssignWith.impl.2d9(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.17c: %AssignWith.type.3ba = facet_value %i32, (%AssignWith.impl_witness.422) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.d8c: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.17c) [concrete]
// CHECK:STDOUT:   %.529: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.d8c, %AssignWith.facet.17c [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.bc6: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.2d9(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.573: %Int.as.AssignWith.impl.Op.type.bc6 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.c40: <specific function> = specific_function %Int.as.AssignWith.impl.Op.573, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.685f1: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685f1), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb9: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb9, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.import_ref.3b9: @Int.as.AssignWith.impl.2d9.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.ff6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.2d9.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.4b3)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.802 = impl_witness_table (%Core.import_ref.3b9), @Int.as.AssignWith.impl.2d9 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %start.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%start.param_patt]
// CHECK:STDOUT:     %start.patt: %pattern_type.d94 = wrapper_binding_pattern start, %start.param_patt [concrete = constants.%start.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc15_21 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc15_21: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc15: Core.Form = init_form %i32.loc15_21 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %start.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc15_13: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %start: %i32 = wrapper_binding start, %start.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%start.param: %i32) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %cur.var: ref %i32 = var_storage %cur.var_patt
// CHECK:STDOUT:   %start.ref: %i32 = name_ref start, %start
// CHECK:STDOUT:   %impl.elem0.loc16: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc16_18.1: <bound method> = bound_method %start.ref, %impl.elem0.loc16
// CHECK:STDOUT:   %specific_fn.loc16: <specific function> = specific_function %impl.elem0.loc16, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc16_18.2: <bound method> = bound_method %start.ref, %specific_fn.loc16
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc16: init %i32 = call %bound_method.loc16_18.2(%start.ref)
// CHECK:STDOUT:   assign %cur.var, %Int.as.Copy.impl.Op.call.loc16
// CHECK:STDOUT:   %i32.loc16: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %cur: ref %i32 = wrapper_binding cur, %cur.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %cur.patt: %pattern_type.d94 = ref_binding_pattern cur [concrete = constants.%cur.patt]
// CHECK:STDOUT:     %cur.var_patt: %pattern_type.d94 = var_pattern %cur.patt [concrete = constants.%cur.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   br !while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: !while.cond:
// CHECK:STDOUT:   %Next.ref: %Next.type = name_ref Next, file.%Next.decl [concrete = constants.%Next]
// CHECK:STDOUT:   %cur.ref.loc17: ref %i32 = name_ref cur, %cur
// CHECK:STDOUT:   %.loc17_38.1: ref %OptInt = temporary_storage
// CHECK:STDOUT:   %.loc17_35: %i32 = acquire_value %cur.ref.loc17
// CHECK:STDOUT:   %Next.call: init %OptInt to %.loc17_38.1 = call %Next.ref(%.loc17_35)
// CHECK:STDOUT:   %.loc17_38.2: ref %OptInt = temporary %.loc17_38.1, %Next.call
// CHECK:STDOUT:   %Destroy.facet.loc17_38.1: %Destroy.type = facet_value constants.%OptInt, (constants.%DestroyImpl.impl_witness.d91, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.a4c]
// CHECK:STDOUT:   %.loc17_38.3: %Destroy.type = converted constants.%OptInt, %Destroy.facet.loc17_38.1 [concrete = constants.%Destroy.facet.a4c]
// CHECK:STDOUT:   %Destroy.facet.loc17_38.2: %Destroy.type = facet_value constants.%OptInt, (constants.%DestroyImpl.impl_witness.d91, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.a4c]
// CHECK:STDOUT:   %.loc17_38.4: %Destroy.type = converted constants.%OptInt, %Destroy.facet.loc17_38.2 [concrete = constants.%Destroy.facet.a4c]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc17: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc17_38.2)
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = value_binding_pattern x [concrete = constants.%x.patt.16f]
// CHECK:STDOUT:     %.loc17_21: %pattern_type.6e0 = tuple_pattern (%x.patt) [concrete = constants.%.3cd]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc17_39.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc17_39.1: <bound method> = bound_method %int_0, %impl.elem0.loc17_39.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837]
// CHECK:STDOUT:   %specific_fn.loc17_39.1: <specific function> = specific_function %impl.elem0.loc17_39.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc17_39.2: <bound method> = bound_method %int_0, %specific_fn.loc17_39.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc17_39.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc17_39.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc17_39.2: %u1 = converted %int_0, %.loc17_39.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc17_39.3: ref %u1 = class_element_access %.loc17_38.2, element0
// CHECK:STDOUT:   %impl.elem0.loc17_39.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc17_39.3: <bound method> = bound_method %.loc17_39.2, %impl.elem0.loc17_39.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc17_39.2: <specific function> = specific_function %impl.elem0.loc17_39.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc17_39.4: <bound method> = bound_method %.loc17_39.2, %specific_fn.loc17_39.2 [concrete = constants.%bound_method.cee]
// CHECK:STDOUT:   %.loc17_39.4: %u1 = acquire_value %.loc17_39.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc17_39.4(%.loc17_39.2, %.loc17_39.4)
// CHECK:STDOUT:   %.loc17_39.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc17_39.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc17_39.5
// CHECK:STDOUT:   if %.loc17_39.6 br !while.body else br !while.done
// CHECK:STDOUT:
// CHECK:STDOUT: !while.body:
// CHECK:STDOUT:   %.loc17_39.7: ref %.ece = class_element_access %.loc17_38.2, element1
// CHECK:STDOUT:   %.loc17_39.8: ref %tuple.type.294 = class_element_access %.loc17_39.7, element0
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %.loc17_39.8, element0
// CHECK:STDOUT:   %.loc17_39.9: %i32 = acquire_value %tuple.elem0
// CHECK:STDOUT:   %i32.loc17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %x: %i32 = wrapper_binding x, %.loc17_39.9
// CHECK:STDOUT:   %cur.ref.loc18: ref %i32 = name_ref cur, %cur
// CHECK:STDOUT:   %x.ref: %i32 = name_ref x, %x
// CHECK:STDOUT:   %impl.elem0.loc18: %.529 = impl_witness_access constants.%AssignWith.impl_witness.422, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.573]
// CHECK:STDOUT:   %bound_method.loc18_9.1: <bound method> = bound_method %cur.ref.loc18, %impl.elem0.loc18
// CHECK:STDOUT:   %specific_fn.loc18: <specific function> = specific_function %impl.elem0.loc18, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.c40]
// CHECK:STDOUT:   %bound_method.loc18_9.2: <bound method> = bound_method %cur.ref.loc18, %specific_fn.loc18
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc18_9.2(%cur.ref.loc18, %x.ref)
// CHECK:STDOUT:   br !while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: !while.done:
// CHECK:STDOUT:   %cur.ref.loc20: ref %i32 = name_ref cur, %cur
// CHECK:STDOUT:   %.loc20: %i32 = acquire_value %cur.ref.loc20
// CHECK:STDOUT:   %impl.elem0.loc20: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc20_10.1: <bound method> = bound_method %.loc20, %impl.elem0.loc20
// CHECK:STDOUT:   %specific_fn.loc20: <specific function> = specific_function %impl.elem0.loc20, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc20_10.2: <bound method> = bound_method %.loc20, %specific_fn.loc20
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc20: init %i32 = call %bound_method.loc20_10.2(%.loc20)
// CHECK:STDOUT:   %Destroy.facet.loc16_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc16_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc16_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc16_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc16_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc16_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%cur.var)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call.loc20
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_38.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_38.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_38.3(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc17_38.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc17_38.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc17_38.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc17_38.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc17_38.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc17_38.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_38.4(%self.param: ref %.ece) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_38.5(%self.param: ref %struct_type.discriminant.payload.023) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc17_38.1: ref %.ece = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc17_38.1: %Destroy.type = facet_value constants.%.ece, (constants.%DestroyImpl.impl_witness.271, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.586]
// CHECK:STDOUT:   %.loc17_38.2: %Destroy.type = converted constants.%.ece, %Destroy.facet.loc17_38.1 [concrete = constants.%Destroy.facet.586]
// CHECK:STDOUT:   %Destroy.facet.loc17_38.2: %Destroy.type = facet_value constants.%.ece, (constants.%DestroyImpl.impl_witness.271, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.586]
// CHECK:STDOUT:   %.loc17_38.3: %Destroy.type = converted constants.%.ece, %Destroy.facet.loc17_38.2 [concrete = constants.%Destroy.facet.586]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc17_38.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc17_38.1)
// CHECK:STDOUT:   %.loc17_38.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc17_38.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc17_38.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc17_38.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc17_38.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc17_38.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc17_38.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc17_38.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc17_38.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_38.6(%self.param: ref %OptInt) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- break_continue.carbon = $break_continue
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %OptInt: type = class_type @OptInt [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.ece: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.023: type = struct_type {.discriminant: %u1, .payload: %.ece} [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ff6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %Next.type: type = fn_type @Next [concrete]
// CHECK:STDOUT:   %Next: %Next.type = struct_value () [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.81c7d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %T.f16: %ImplicitAs.type.81c7d0.1 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.036: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %start.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %start.patt: %pattern_type.d94 = wrapper_binding_pattern start, %start.param_patt [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %cur.patt: %pattern_type.d94 = ref_binding_pattern cur [concrete]
// CHECK:STDOUT:   %cur.var_patt: %pattern_type.d94 = var_pattern %cur.patt [concrete]
// CHECK:STDOUT:   %total.patt: %pattern_type.d94 = ref_binding_pattern total [concrete]
// CHECK:STDOUT:   %total.var_patt: %pattern_type.d94 = var_pattern %total.patt [concrete]
// CHECK:STDOUT:   %x.patt.16f: %pattern_type.d94 = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %.3cd: %pattern_type.6e0 = tuple_pattern (%x.patt.16f) [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc18_38.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc18_38.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc18_38.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.af1: %SubobjectDestroy.type = facet_value %.ece, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.271: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.af1) [concrete]
// CHECK:STDOUT:   %Destroy.facet.586: %Destroy.type = facet_value %.ece, (%DestroyImpl.impl_witness.271, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc18_38.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6f6: %SubobjectDestroy.type = facet_value %OptInt, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d91: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6f6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.a4c: %Destroy.type = facet_value %OptInt, (%DestroyImpl.impl_witness.d91, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.type.61f: type = facet_type <@EqWith, @EqWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.cee: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %AssignWith.type.3ba: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.ff6: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.2d9(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.4b3: %Int.as.AssignWith.impl.Op.type.ff6 = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.422: <witness> = impl_witness imports.%AssignWith.impl_witness_table.802, @Int.as.AssignWith.impl.2d9(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.17c: %AssignWith.type.3ba = facet_value %i32, (%AssignWith.impl_witness.422) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.d8c: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.17c) [concrete]
// CHECK:STDOUT:   %.529: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.d8c, %AssignWith.facet.17c [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.bc6: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.2d9(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.573: %Int.as.AssignWith.impl.Op.type.bc6 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.c40: <specific function> = specific_function %Int.as.AssignWith.impl.Op.573, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.3cf372.1: type = fn_type @Int.as.EqWith.impl.Equal.3, @Int.as.EqWith.impl.de6(%N, %T.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.d05361.1: %Int.as.EqWith.impl.Equal.type.3cf372.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.3cf372.2: type = fn_type @Int.as.EqWith.impl.Equal.4, @Int.as.EqWith.impl.de6(%N, %T.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.d05361.2: %Int.as.EqWith.impl.Equal.type.3cf372.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.77c: <witness> = impl_witness imports.%EqWith.impl_witness_table.091, @Int.as.EqWith.impl.de6(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %EqWith.facet.01b: %EqWith.type.61f = facet_value %i32, (%EqWith.impl_witness.77c) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.777: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(Core.IntLiteral, %EqWith.facet.01b) [concrete]
// CHECK:STDOUT:   %.bcd: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.777, %EqWith.facet.01b [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.17d1e0.1: type = fn_type @Int.as.EqWith.impl.Equal.4, @Int.as.EqWith.impl.de6(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.709df2.1: %Int.as.EqWith.impl.Equal.type.17d1e0.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.17d1e0.2: type = fn_type @Int.as.EqWith.impl.Equal.3, @Int.as.EqWith.impl.de6(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.709df2.2: %Int.as.EqWith.impl.Equal.type.17d1e0.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.e893b0.1: <specific function> = specific_function %Int.as.EqWith.impl.Equal.709df2.2, @Int.as.EqWith.impl.Equal.3(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.e893b0.2: <specific function> = specific_function %Int.as.EqWith.impl.Equal.709df2.1, @Int.as.EqWith.impl.Equal.4(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b3c: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.fb0: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT:   %int_5.64b: Core.IntLiteral = int_value 5 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f65: <bound method> = bound_method %int_5.64b, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.ab2: <bound method> = bound_method %int_5.64b, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_5.708: %i32 = int_value 5 [concrete]
// CHECK:STDOUT:   %AddWith.type.ff2: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.543: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.9b8: %Int.as.AddWith.impl.Op.type.543 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.d3a: <witness> = impl_witness imports.%AddWith.impl_witness_table.174, @Int.as.AddWith.impl.d0c(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.06d: %AddWith.type.ff2 = facet_value %i32, (%AddWith.impl_witness.d3a) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.590: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.06d) [concrete]
// CHECK:STDOUT:   %.abe: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.590, %AddWith.facet.06d [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.e40: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.f9e: %Int.as.AddWith.impl.Op.type.e40 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.3df: <specific function> = specific_function %Int.as.AddWith.impl.Op.f9e, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.685f1: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685f1), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb9: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb9, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.import_ref.3b9: @Int.as.AssignWith.impl.2d9.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.ff6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.2d9.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.4b3)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.802 = impl_witness_table (%Core.import_ref.3b9), @Int.as.AssignWith.impl.2d9 [concrete]
// CHECK:STDOUT:   %Core.import_ref.2f8: @Int.as.EqWith.impl.de6.%Int.as.EqWith.impl.Equal.type.2 (%Int.as.EqWith.impl.Equal.type.3cf372.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.de6.%Int.as.EqWith.impl.Equal.2 (constants.%Int.as.EqWith.impl.Equal.d05361.1)]
// CHECK:STDOUT:   %Core.import_ref.4d3 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.091 = impl_witness_table (%Core.import_ref.2f8, %Core.import_ref.4d3), @Int.as.EqWith.impl.de6 [concrete]
// CHECK:STDOUT:   %Core.Equal.fff: @Int.as.EqWith.impl.de6.%Int.as.EqWith.impl.Equal.type.1 (%Int.as.EqWith.impl.Equal.type.3cf372.2) = import_ref Core//prelude/types/int, Equal, loaded [symbolic = @Int.as.EqWith.impl.de6.%Int.as.EqWith.impl.Equal.1 (constants.%Int.as.EqWith.impl.Equal.d05361.2)]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.4 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.7d7: @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.543) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.9b8)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.174 = impl_witness_table (%Core.import_ref.dcfa65.4, %Core.import_ref.7d7), @Int.as.AddWith.impl.d0c [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %start.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%start.param_patt]
// CHECK:STDOUT:     %start.patt: %pattern_type.d94 = wrapper_binding_pattern start, %start.param_patt [concrete = constants.%start.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc15_21 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc15_21: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc15: Core.Form = init_form %i32.loc15_21 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %start.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc15_13: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %start: %i32 = wrapper_binding start, %start.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%start.param: %i32) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %cur.var: ref %i32 = var_storage %cur.var_patt
// CHECK:STDOUT:   %start.ref: %i32 = name_ref start, %start
// CHECK:STDOUT:   %impl.elem0.loc16: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc16_18.1: <bound method> = bound_method %start.ref, %impl.elem0.loc16
// CHECK:STDOUT:   %specific_fn.loc16: <specific function> = specific_function %impl.elem0.loc16, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc16_18.2: <bound method> = bound_method %start.ref, %specific_fn.loc16
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc16: init %i32 = call %bound_method.loc16_18.2(%start.ref)
// CHECK:STDOUT:   assign %cur.var, %Int.as.Copy.impl.Op.call.loc16
// CHECK:STDOUT:   %i32.loc16: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %cur: ref %i32 = wrapper_binding cur, %cur.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %cur.patt: %pattern_type.d94 = ref_binding_pattern cur [concrete = constants.%cur.patt]
// CHECK:STDOUT:     %cur.var_patt: %pattern_type.d94 = var_pattern %cur.patt [concrete = constants.%cur.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %total.var: ref %i32 = var_storage %total.var_patt
// CHECK:STDOUT:   %int_0.loc17: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc17: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc17_3.1: <bound method> = bound_method %int_0.loc17, %impl.elem0.loc17 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc17: <specific function> = specific_function %impl.elem0.loc17, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc17_3.2: <bound method> = bound_method %int_0.loc17, %specific_fn.loc17 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc17: init %i32 = call %bound_method.loc17_3.2(%int_0.loc17) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc17_3.1: init %i32 = converted %int_0.loc17, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc17 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   assign %total.var, %.loc17_3.1
// CHECK:STDOUT:   %i32.loc17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %total: ref %i32 = wrapper_binding total, %total.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %total.patt: %pattern_type.d94 = ref_binding_pattern total [concrete = constants.%total.patt]
// CHECK:STDOUT:     %total.var_patt: %pattern_type.d94 = var_pattern %total.patt [concrete = constants.%total.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   br !while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: !while.cond:
// CHECK:STDOUT:   %Next.ref: %Next.type = name_ref Next, file.%Next.decl [concrete = constants.%Next]
// CHECK:STDOUT:   %cur.ref.loc18: ref %i32 = name_ref cur, %cur
// CHECK:STDOUT:   %.loc18_38.1: ref %OptInt = temporary_storage
// CHECK:STDOUT:   %.loc18_35: %i32 = acquire_value %cur.ref.loc18
// CHECK:STDOUT:   %Next.call: init %OptInt to %.loc18_38.1 = call %Next.ref(%.loc18_35)
// CHECK:STDOUT:   %.loc18_38.2: ref %OptInt = temporary %.loc18_38.1, %Next.call
// CHECK:STDOUT:   %Destroy.facet.loc18_38.1: %Destroy.type = facet_value constants.%OptInt, (constants.%DestroyImpl.impl_witness.d91, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.a4c]
// CHECK:STDOUT:   %.loc18_38.3: %Destroy.type = converted constants.%OptInt, %Destroy.facet.loc18_38.1 [concrete = constants.%Destroy.facet.a4c]
// CHECK:STDOUT:   %Destroy.facet.loc18_38.2: %Destroy.type = facet_value constants.%OptInt, (constants.%DestroyImpl.impl_witness.d91, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.a4c]
// CHECK:STDOUT:   %.loc18_38.4: %Destroy.type = converted constants.%OptInt, %Destroy.facet.loc18_38.2 [concrete = constants.%Destroy.facet.a4c]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc18: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc18_38.2)
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = value_binding_pattern x [concrete = constants.%x.patt.16f]
// CHECK:STDOUT:     %.loc18_21: %pattern_type.6e0 = tuple_pattern (%x.patt) [concrete = constants.%.3cd]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc18: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc18_39.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc18_39.1: <bound method> = bound_method %int_0.loc18, %impl.elem0.loc18_39.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837]
// CHECK:STDOUT:   %specific_fn.loc18_39.1: <specific function> = specific_function %impl.elem0.loc18_39.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc18_39.2: <bound method> = bound_method %int_0.loc18, %specific_fn.loc18_39.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18: init %u1 = call %bound_method.loc18_39.2(%int_0.loc18) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc18_39.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc18_39.2: %u1 = converted %int_0.loc18, %.loc18_39.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc18_39.3: ref %u1 = class_element_access %.loc18_38.2, element0
// CHECK:STDOUT:   %impl.elem0.loc18_39.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc18_39.3: <bound method> = bound_method %.loc18_39.2, %impl.elem0.loc18_39.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc18_39.2: <specific function> = specific_function %impl.elem0.loc18_39.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc18_39.4: <bound method> = bound_method %.loc18_39.2, %specific_fn.loc18_39.2 [concrete = constants.%bound_method.cee]
// CHECK:STDOUT:   %.loc18_39.4: %u1 = acquire_value %.loc18_39.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc18_39.4(%.loc18_39.2, %.loc18_39.4)
// CHECK:STDOUT:   %.loc18_39.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc18_39.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc18_39.5
// CHECK:STDOUT:   if %.loc18_39.6 br !while.body else br !while.done
// CHECK:STDOUT:
// CHECK:STDOUT: !while.body:
// CHECK:STDOUT:   %.loc18_39.7: ref %.ece = class_element_access %.loc18_38.2, element1
// CHECK:STDOUT:   %.loc18_39.8: ref %tuple.type.294 = class_element_access %.loc18_39.7, element0
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %.loc18_39.8, element0
// CHECK:STDOUT:   %.loc18_39.9: %i32 = acquire_value %tuple.elem0
// CHECK:STDOUT:   %i32.loc18: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %x: %i32 = wrapper_binding x, %.loc18_39.9
// CHECK:STDOUT:   %cur.ref.loc19: ref %i32 = name_ref cur, %cur
// CHECK:STDOUT:   %x.ref.loc19: %i32 = name_ref x, %x
// CHECK:STDOUT:   %impl.elem0.loc19: %.529 = impl_witness_access constants.%AssignWith.impl_witness.422, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.573]
// CHECK:STDOUT:   %bound_method.loc19_9.1: <bound method> = bound_method %cur.ref.loc19, %impl.elem0.loc19
// CHECK:STDOUT:   %specific_fn.loc19: <specific function> = specific_function %impl.elem0.loc19, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.c40]
// CHECK:STDOUT:   %bound_method.loc19_9.2: <bound method> = bound_method %cur.ref.loc19, %specific_fn.loc19
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call.loc19: init %empty_tuple.type = call %bound_method.loc19_9.2(%cur.ref.loc19, %x.ref.loc19)
// CHECK:STDOUT:   %x.ref.loc20: %i32 = name_ref x, %x
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %impl.elem0.loc20_11: %.bcd = impl_witness_access constants.%EqWith.impl_witness.77c, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.709df2.2]
// CHECK:STDOUT:   %bound_method.loc20_11.1: <bound method> = bound_method %x.ref.loc20, %impl.elem0.loc20_11
// CHECK:STDOUT:   %specific_fn.loc20_11: <specific function> = specific_function %impl.elem0.loc20_11, @Int.as.EqWith.impl.Equal.3(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.e893b0.1]
// CHECK:STDOUT:   %bound_method.loc20_11.2: <bound method> = bound_method %x.ref.loc20, %specific_fn.loc20_11
// CHECK:STDOUT:   %.loc20_11: %Int.as.EqWith.impl.Equal.type.17d1e0.1 = specific_constant imports.%Core.Equal.fff, @Int.as.EqWith.impl.de6(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.EqWith.impl.Equal.709df2.1]
// CHECK:STDOUT:   %Equal.ref.loc20: %Int.as.EqWith.impl.Equal.type.17d1e0.1 = name_ref Equal, %.loc20_11 [concrete = constants.%Int.as.EqWith.impl.Equal.709df2.1]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.bound.loc20: <bound method> = bound_method %x.ref.loc20, %Equal.ref.loc20
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.loc20: <specific function> = specific_function %Equal.ref.loc20, @Int.as.EqWith.impl.Equal.4(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.e893b0.2]
// CHECK:STDOUT:   %bound_method.loc20_11.3: <bound method> = bound_method %x.ref.loc20, %Int.as.EqWith.impl.Equal.specific_fn.loc20
// CHECK:STDOUT:   %impl.elem0.loc20_14: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc20_14.1: <bound method> = bound_method %int_3, %impl.elem0.loc20_14 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b3c]
// CHECK:STDOUT:   %specific_fn.loc20_14: <specific function> = specific_function %impl.elem0.loc20_14, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc20_14.2: <bound method> = bound_method %int_3, %specific_fn.loc20_14 [concrete = constants.%bound_method.fb0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20: init %i32 = call %bound_method.loc20_14.2(%int_3) [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc20_14.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc20_14.2: %i32 = converted %int_3, %.loc20_14.1 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call.loc20: init bool = call %bound_method.loc20_11.3(%x.ref.loc20, %.loc20_14.2)
// CHECK:STDOUT:   %.loc20_15.1: bool = value_of_initializer %Int.as.EqWith.impl.Equal.call.loc20
// CHECK:STDOUT:   %.loc20_15.2: bool = converted %Int.as.EqWith.impl.Equal.call.loc20, %.loc20_15.1
// CHECK:STDOUT:   if %.loc20_15.2 br !if.then.loc20 else br !if.else.loc20
// CHECK:STDOUT:
// CHECK:STDOUT: !if.then.loc20:
// CHECK:STDOUT:   br !while.done
// CHECK:STDOUT:
// CHECK:STDOUT: !if.else.loc20:
// CHECK:STDOUT:   %x.ref.loc23: %i32 = name_ref x, %x
// CHECK:STDOUT:   %int_5: Core.IntLiteral = int_value 5 [concrete = constants.%int_5.64b]
// CHECK:STDOUT:   %impl.elem0.loc23_11: %.bcd = impl_witness_access constants.%EqWith.impl_witness.77c, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.709df2.2]
// CHECK:STDOUT:   %bound_method.loc23_11.1: <bound method> = bound_method %x.ref.loc23, %impl.elem0.loc23_11
// CHECK:STDOUT:   %specific_fn.loc23_11: <specific function> = specific_function %impl.elem0.loc23_11, @Int.as.EqWith.impl.Equal.3(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.e893b0.1]
// CHECK:STDOUT:   %bound_method.loc23_11.2: <bound method> = bound_method %x.ref.loc23, %specific_fn.loc23_11
// CHECK:STDOUT:   %.loc23_11: %Int.as.EqWith.impl.Equal.type.17d1e0.1 = specific_constant imports.%Core.Equal.fff, @Int.as.EqWith.impl.de6(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.EqWith.impl.Equal.709df2.1]
// CHECK:STDOUT:   %Equal.ref.loc23: %Int.as.EqWith.impl.Equal.type.17d1e0.1 = name_ref Equal, %.loc23_11 [concrete = constants.%Int.as.EqWith.impl.Equal.709df2.1]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.bound.loc23: <bound method> = bound_method %x.ref.loc23, %Equal.ref.loc23
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.loc23: <specific function> = specific_function %Equal.ref.loc23, @Int.as.EqWith.impl.Equal.4(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.e893b0.2]
// CHECK:STDOUT:   %bound_method.loc23_11.3: <bound method> = bound_method %x.ref.loc23, %Int.as.EqWith.impl.Equal.specific_fn.loc23
// CHECK:STDOUT:   %impl.elem0.loc23_14: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc23_14.1: <bound method> = bound_method %int_5, %impl.elem0.loc23_14 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f65]
// CHECK:STDOUT:   %specific_fn.loc23_14: <specific function> = specific_function %impl.elem0.loc23_14, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc23_14.2: <bound method> = bound_method %int_5, %specific_fn.loc23_14 [concrete = constants.%bound_method.ab2]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23: init %i32 = call %bound_method.loc23_14.2(%int_5) [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc23_14.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23 [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc23_14.2: %i32 = converted %int_5, %.loc23_14.1 [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call.loc23: init bool = call %bound_method.loc23_11.3(%x.ref.loc23, %.loc23_14.2)
// CHECK:STDOUT:   %.loc23_15.1: bool = value_of_initializer %Int.as.EqWith.impl.Equal.call.loc23
// CHECK:STDOUT:   %.loc23_15.2: bool = converted %Int.as.EqWith.impl.Equal.call.loc23, %.loc23_15.1
// CHECK:STDOUT:   if %.loc23_15.2 br !if.then.loc23 else br !if.else.loc23
// CHECK:STDOUT:
// CHECK:STDOUT: !if.then.loc23:
// CHECK:STDOUT:   br !while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: !if.else.loc23:
// CHECK:STDOUT:   %total.ref.loc26_5: ref %i32 = name_ref total, %total
// CHECK:STDOUT:   %total.ref.loc26_13: ref %i32 = name_ref total, %total
// CHECK:STDOUT:   %x.ref.loc26: %i32 = name_ref x, %x
// CHECK:STDOUT:   %impl.elem1: %.abe = impl_witness_access constants.%AddWith.impl_witness.d3a, element1 [concrete = constants.%Int.as.AddWith.impl.Op.f9e]
// CHECK:STDOUT:   %bound_method.loc26_19.1: <bound method> = bound_method %total.ref.loc26_13, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc26_19: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.3df]
// CHECK:STDOUT:   %bound_method.loc26_19.2: <bound method> = bound_method %total.ref.loc26_13, %specific_fn.loc26_19
// CHECK:STDOUT:   %.loc26_13: %i32 = acquire_value %total.ref.loc26_13
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc26_19.2(%.loc26_13, %x.ref.loc26)
// CHECK:STDOUT:   %impl.elem0.loc26: %.529 = impl_witness_access constants.%AssignWith.impl_witness.422, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.573]
// CHECK:STDOUT:   %bound_method.loc26_11.1: <bound method> = bound_method %total.ref.loc26_5, %impl.elem0.loc26
// CHECK:STDOUT:   %specific_fn.loc26_11: <specific function> = specific_function %impl.elem0.loc26, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.c40]
// CHECK:STDOUT:   %bound_method.loc26_11.2: <bound method> = bound_method %total.ref.loc26_5, %specific_fn.loc26_11
// CHECK:STDOUT:   %.loc26_19.1: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc26_19.2: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc26_19.1
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call.loc26: init %empty_tuple.type = call %bound_method.loc26_11.2(%total.ref.loc26_5, %.loc26_19.2)
// CHECK:STDOUT:   br !while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: !while.done:
// CHECK:STDOUT:   %total.ref.loc28: ref %i32 = name_ref total, %total
// CHECK:STDOUT:   %.loc28: %i32 = acquire_value %total.ref.loc28
// CHECK:STDOUT:   %impl.elem0.loc28: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc28_10.1: <bound method> = bound_method %.loc28, %impl.elem0.loc28
// CHECK:STDOUT:   %specific_fn.loc28: <specific function> = specific_function %impl.elem0.loc28, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc28_10.2: <bound method> = bound_method %.loc28, %specific_fn.loc28
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc28: init %i32 = call %bound_method.loc28_10.2(%.loc28)
// CHECK:STDOUT:   %Destroy.facet.loc17_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc17_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc17_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc17_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc17_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc17_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc17: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%total.var)
// CHECK:STDOUT:   %Destroy.facet.loc16_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc16_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc16_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc16_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc16_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc16_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%cur.var)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call.loc28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_38.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_38.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_38.3(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc18_38.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc18_38.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc18_38.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc18_38.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc18_38.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc18_38.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_38.4(%self.param: ref %.ece) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_38.5(%self.param: ref %struct_type.discriminant.payload.023) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc18_38.1: ref %.ece = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc18_38.1: %Destroy.type = facet_value constants.%.ece, (constants.%DestroyImpl.impl_witness.271, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.586]
// CHECK:STDOUT:   %.loc18_38.2: %Destroy.type = converted constants.%.ece, %Destroy.facet.loc18_38.1 [concrete = constants.%Destroy.facet.586]
// CHECK:STDOUT:   %Destroy.facet.loc18_38.2: %Destroy.type = facet_value constants.%.ece, (constants.%DestroyImpl.impl_witness.271, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.586]
// CHECK:STDOUT:   %.loc18_38.3: %Destroy.type = converted constants.%.ece, %Destroy.facet.loc18_38.2 [concrete = constants.%Destroy.facet.586]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc18_38.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc18_38.1)
// CHECK:STDOUT:   %.loc18_38.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc18_38.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc18_38.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc18_38.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc18_38.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc18_38.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc18_38.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc18_38.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc18_38.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_38.6(%self.param: ref %OptInt) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- var_alternative.carbon = $var_alternative
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %OptInt: type = class_type @OptInt [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.ece: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.023: type = struct_type {.discriminant: %u1, .payload: %.ece} [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ff6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %Next.type: type = fn_type @Next [concrete]
// CHECK:STDOUT:   %Next: %Next.type = struct_value () [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.81c7d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %SubWith.type.db1: type = facet_type <@SubWith, @SubWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %U.f16: %ImplicitAs.type.81c7d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.a5952f.1: type = fn_type @Int.as.SubWith.impl.Op.2, @Int.as.SubWith.impl.c31(%N, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.cec7da.1: %Int.as.SubWith.impl.Op.type.a5952f.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.a5952f.2: type = fn_type @Int.as.SubWith.impl.Op.3, @Int.as.SubWith.impl.c31(%N, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.cec7da.2: %Int.as.SubWith.impl.Op.type.a5952f.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubWith.impl_witness.79f: <witness> = impl_witness imports.%SubWith.impl_witness_table.833, @Int.as.SubWith.impl.c31(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %SubWith.facet.ffd: %SubWith.type.db1 = facet_value %i32, (%SubWith.impl_witness.79f) [concrete]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.7a2: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(Core.IntLiteral, %SubWith.facet.ffd) [concrete]
// CHECK:STDOUT:   %.e31: type = fn_type_with_self_type %SubWith.WithSelf.Op.type.7a2, %SubWith.facet.ffd [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.68921c.1: type = fn_type @Int.as.SubWith.impl.Op.3, @Int.as.SubWith.impl.c31(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.d37a9a.1: %Int.as.SubWith.impl.Op.type.68921c.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.68921c.2: type = fn_type @Int.as.SubWith.impl.Op.2, @Int.as.SubWith.impl.c31(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.d37a9a.2: %Int.as.SubWith.impl.Op.type.68921c.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn.4024ef.1: <specific function> = specific_function %Int.as.SubWith.impl.Op.d37a9a.2, @Int.as.SubWith.impl.Op.2(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn.4024ef.2: <specific function> = specific_function %Int.as.SubWith.impl.Op.d37a9a.1, @Int.as.SubWith.impl.Op.3(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.3bd: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %start.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %start.patt: %pattern_type.d94 = wrapper_binding_pattern start, %start.param_patt [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %cur.patt: %pattern_type.d94 = ref_binding_pattern cur [concrete]
// CHECK:STDOUT:   %cur.var_patt: %pattern_type.d94 = var_pattern %cur.patt [concrete]
// CHECK:STDOUT:   %x.patt.b20: %pattern_type.d94 = ref_binding_pattern x [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %.9b5: %pattern_type.6e0 = tuple_pattern (%x.patt.b20) [concrete]
// CHECK:STDOUT:   %.var_patt: %pattern_type.6e0 = var_pattern %.9b5 [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_38.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_38.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_38.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_38.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.af1: %SubobjectDestroy.type = facet_value %.ece, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.271: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.af1) [concrete]
// CHECK:STDOUT:   %Destroy.facet.586: %Destroy.type = facet_value %.ece, (%DestroyImpl.impl_witness.271, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_38.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6f6: %SubobjectDestroy.type = facet_value %OptInt, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d91: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6f6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.a4c: %Destroy.type = facet_value %OptInt, (%DestroyImpl.impl_witness.d91, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.cee: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %AssignWith.type.3ba: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.ff6: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.2d9(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.4b3: %Int.as.AssignWith.impl.Op.type.ff6 = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.422: <witness> = impl_witness imports.%AssignWith.impl_witness_table.802, @Int.as.AssignWith.impl.2d9(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.17c: %AssignWith.type.3ba = facet_value %i32, (%AssignWith.impl_witness.422) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.d8c: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.17c) [concrete]
// CHECK:STDOUT:   %.529: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.d8c, %AssignWith.facet.17c [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.bc6: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.2d9(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.573: %Int.as.AssignWith.impl.Op.type.bc6 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.c40: <specific function> = specific_function %Int.as.AssignWith.impl.Op.573, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f9d: %SubobjectDestroy.type = facet_value %tuple.type.294, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.24d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f9d) [concrete]
// CHECK:STDOUT:   %Destroy.facet.544: %Destroy.type = facet_value %tuple.type.294, (%DestroyImpl.impl_witness.24d, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.685f1: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685f1), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.860: @Int.as.SubWith.impl.c31.%Int.as.SubWith.impl.Op.type.2 (%Int.as.SubWith.impl.Op.type.a5952f.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.SubWith.impl.c31.%Int.as.SubWith.impl.Op.2 (constants.%Int.as.SubWith.impl.Op.cec7da.1)]
// CHECK:STDOUT:   %SubWith.impl_witness_table.833 = impl_witness_table (%Core.import_ref.dcfa65.2, %Core.import_ref.860), @Int.as.SubWith.impl.c31 [concrete]
// CHECK:STDOUT:   %Core.Op.eb5: @Int.as.SubWith.impl.c31.%Int.as.SubWith.impl.Op.type.1 (%Int.as.SubWith.impl.Op.type.a5952f.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.SubWith.impl.c31.%Int.as.SubWith.impl.Op.1 (constants.%Int.as.SubWith.impl.Op.cec7da.2)]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb9: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb9, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.import_ref.3b9: @Int.as.AssignWith.impl.2d9.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.ff6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.2d9.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.4b3)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.802 = impl_witness_table (%Core.import_ref.3b9), @Int.as.AssignWith.impl.2d9 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %start.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%start.param_patt]
// CHECK:STDOUT:     %start.patt: %pattern_type.d94 = wrapper_binding_pattern start, %start.param_patt [concrete = constants.%start.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc17_21 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc17_21: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc17: Core.Form = init_form %i32.loc17_21 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %start.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc17_13: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %start: %i32 = wrapper_binding start, %start.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%start.param: %i32) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %cur.var: ref %i32 = var_storage %cur.var_patt
// CHECK:STDOUT:   %start.ref: %i32 = name_ref start, %start
// CHECK:STDOUT:   %impl.elem0.loc18: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc18_18.1: <bound method> = bound_method %start.ref, %impl.elem0.loc18
// CHECK:STDOUT:   %specific_fn.loc18: <specific function> = specific_function %impl.elem0.loc18, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc18_18.2: <bound method> = bound_method %start.ref, %specific_fn.loc18
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc18: init %i32 = call %bound_method.loc18_18.2(%start.ref)
// CHECK:STDOUT:   assign %cur.var, %Int.as.Copy.impl.Op.call.loc18
// CHECK:STDOUT:   %i32.loc18: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %cur: ref %i32 = wrapper_binding cur, %cur.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %cur.patt: %pattern_type.d94 = ref_binding_pattern cur [concrete = constants.%cur.patt]
// CHECK:STDOUT:     %cur.var_patt: %pattern_type.d94 = var_pattern %cur.patt [concrete = constants.%cur.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   br !while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: !while.cond:
// CHECK:STDOUT:   %Next.ref: %Next.type = name_ref Next, file.%Next.decl [concrete = constants.%Next]
// CHECK:STDOUT:   %cur.ref.loc19: ref %i32 = name_ref cur, %cur
// CHECK:STDOUT:   %.loc19_38.1: ref %OptInt = temporary_storage
// CHECK:STDOUT:   %.loc19_35: %i32 = acquire_value %cur.ref.loc19
// CHECK:STDOUT:   %Next.call: init %OptInt to %.loc19_38.1 = call %Next.ref(%.loc19_35)
// CHECK:STDOUT:   %.loc19_38.2: ref %OptInt = temporary %.loc19_38.1, %Next.call
// CHECK:STDOUT:   %Destroy.facet.loc19_38.1: %Destroy.type = facet_value constants.%OptInt, (constants.%DestroyImpl.impl_witness.d91, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.a4c]
// CHECK:STDOUT:   %.loc19_38.3: %Destroy.type = converted constants.%OptInt, %Destroy.facet.loc19_38.1 [concrete = constants.%Destroy.facet.a4c]
// CHECK:STDOUT:   %Destroy.facet.loc19_38.2: %Destroy.type = facet_value constants.%OptInt, (constants.%DestroyImpl.impl_witness.d91, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.a4c]
// CHECK:STDOUT:   %.loc19_38.4: %Destroy.type = converted constants.%OptInt, %Destroy.facet.loc19_38.2 [concrete = constants.%Destroy.facet.a4c]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_38: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc19_38.2)
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = ref_binding_pattern x [concrete = constants.%x.patt.b20]
// CHECK:STDOUT:     %.loc19_21: %pattern_type.6e0 = tuple_pattern (%x.patt) [concrete = constants.%.9b5]
// CHECK:STDOUT:     %.var_patt: %pattern_type.6e0 = var_pattern %.loc19_21 [concrete = constants.%.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc19_39.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc19_39.1: <bound method> = bound_method %int_0, %impl.elem0.loc19_39.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837]
// CHECK:STDOUT:   %specific_fn.loc19_39.1: <specific function> = specific_function %impl.elem0.loc19_39.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc19_39.2: <bound method> = bound_method %int_0, %specific_fn.loc19_39.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19: init %u1 = call %bound_method.loc19_39.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc19_39.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc19_39.2: %u1 = converted %int_0, %.loc19_39.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc19_39.3: ref %u1 = class_element_access %.loc19_38.2, element0
// CHECK:STDOUT:   %impl.elem0.loc19_39.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc19_39.3: <bound method> = bound_method %.loc19_39.2, %impl.elem0.loc19_39.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc19_39.2: <specific function> = specific_function %impl.elem0.loc19_39.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc19_39.4: <bound method> = bound_method %.loc19_39.2, %specific_fn.loc19_39.2 [concrete = constants.%bound_method.cee]
// CHECK:STDOUT:   %.loc19_39.4: %u1 = acquire_value %.loc19_39.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc19_39.4(%.loc19_39.2, %.loc19_39.4)
// CHECK:STDOUT:   %.loc19_39.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc19_39.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc19_39.5
// CHECK:STDOUT:   if %.loc19_39.6 br !while.body else br !while.done
// CHECK:STDOUT:
// CHECK:STDOUT: !while.body:
// CHECK:STDOUT:   %.loc19_39.7: ref %.ece = class_element_access %.loc19_38.2, element1
// CHECK:STDOUT:   %.loc19_39.8: ref %tuple.type.294 = class_element_access %.loc19_39.7, element0
// CHECK:STDOUT:   %.var: ref %tuple.type.294 = var_storage %.var_patt
// CHECK:STDOUT:   %tuple.elem0.loc19_39: ref %i32 = tuple_access %.loc19_39.8, element0
// CHECK:STDOUT:   %.loc19_39.9: %i32 = acquire_value %tuple.elem0.loc19_39
// CHECK:STDOUT:   %impl.elem0.loc19_39.3: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc19_39.5: <bound method> = bound_method %.loc19_39.9, %impl.elem0.loc19_39.3
// CHECK:STDOUT:   %specific_fn.loc19_39.3: <specific function> = specific_function %impl.elem0.loc19_39.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc19_39.6: <bound method> = bound_method %.loc19_39.9, %specific_fn.loc19_39.3
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc19: init %i32 = call %bound_method.loc19_39.6(%.loc19_39.9)
// CHECK:STDOUT:   %.loc19_39.10: init %tuple.type.294 to %.var = tuple_init (%Int.as.Copy.impl.Op.call.loc19)
// CHECK:STDOUT:   %.loc19_10.1: init %tuple.type.294 = converted %.loc19_39.8, %.loc19_39.10
// CHECK:STDOUT:   assign %.var, %.loc19_10.1
// CHECK:STDOUT:   %tuple.elem0.loc19_10: ref %i32 = tuple_access %.var, element0
// CHECK:STDOUT:   %i32.loc19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %x: ref %i32 = wrapper_binding x, %tuple.elem0.loc19_10
// CHECK:STDOUT:   %x.ref.loc20_5: ref %i32 = name_ref x, %x
// CHECK:STDOUT:   %x.ref.loc20_9: ref %i32 = name_ref x, %x
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1: %.e31 = impl_witness_access constants.%SubWith.impl_witness.79f, element1 [concrete = constants.%Int.as.SubWith.impl.Op.d37a9a.2]
// CHECK:STDOUT:   %bound_method.loc20_11.1: <bound method> = bound_method %x.ref.loc20_9, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc20_11: <specific function> = specific_function %impl.elem1, @Int.as.SubWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.4024ef.1]
// CHECK:STDOUT:   %bound_method.loc20_11.2: <bound method> = bound_method %x.ref.loc20_9, %specific_fn.loc20_11
// CHECK:STDOUT:   %.loc20_9: %i32 = acquire_value %x.ref.loc20_9
// CHECK:STDOUT:   %.loc20_11.1: %Int.as.SubWith.impl.Op.type.68921c.1 = specific_constant imports.%Core.Op.eb5, @Int.as.SubWith.impl.c31(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.SubWith.impl.Op.d37a9a.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.SubWith.impl.Op.type.68921c.1 = name_ref Op, %.loc20_11.1 [concrete = constants.%Int.as.SubWith.impl.Op.d37a9a.1]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.bound: <bound method> = bound_method %.loc20_9, %Op.ref
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.SubWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.4024ef.2]
// CHECK:STDOUT:   %bound_method.loc20_11.3: <bound method> = bound_method %.loc20_9, %Int.as.SubWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc20_13: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc20_13.1: <bound method> = bound_method %int_1, %impl.elem0.loc20_13 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:   %specific_fn.loc20_13: <specific function> = specific_function %impl.elem0.loc20_13, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc20_13.2: <bound method> = bound_method %int_1, %specific_fn.loc20_13 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20: init %i32 = call %bound_method.loc20_13.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc20_13.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc20_13.2: %i32 = converted %int_1, %.loc20_13.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call: init %i32 = call %bound_method.loc20_11.3(%.loc20_9, %.loc20_13.2)
// CHECK:STDOUT:   %impl.elem0.loc20_7: %.529 = impl_witness_access constants.%AssignWith.impl_witness.422, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.573]
// CHECK:STDOUT:   %bound_method.loc20_7.1: <bound method> = bound_method %x.ref.loc20_5, %impl.elem0.loc20_7
// CHECK:STDOUT:   %specific_fn.loc20_7: <specific function> = specific_function %impl.elem0.loc20_7, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.c40]
// CHECK:STDOUT:   %bound_method.loc20_7.2: <bound method> = bound_method %x.ref.loc20_5, %specific_fn.loc20_7
// CHECK:STDOUT:   %.loc20_11.2: %i32 = value_of_initializer %Int.as.SubWith.impl.Op.call
// CHECK:STDOUT:   %.loc20_11.3: %i32 = converted %Int.as.SubWith.impl.Op.call, %.loc20_11.2
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call.loc20: init %empty_tuple.type = call %bound_method.loc20_7.2(%x.ref.loc20_5, %.loc20_11.3)
// CHECK:STDOUT:   %cur.ref.loc21: ref %i32 = name_ref cur, %cur
// CHECK:STDOUT:   %x.ref.loc21: ref %i32 = name_ref x, %x
// CHECK:STDOUT:   %impl.elem0.loc21: %.529 = impl_witness_access constants.%AssignWith.impl_witness.422, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.573]
// CHECK:STDOUT:   %bound_method.loc21_9.1: <bound method> = bound_method %cur.ref.loc21, %impl.elem0.loc21
// CHECK:STDOUT:   %specific_fn.loc21: <specific function> = specific_function %impl.elem0.loc21, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.c40]
// CHECK:STDOUT:   %bound_method.loc21_9.2: <bound method> = bound_method %cur.ref.loc21, %specific_fn.loc21
// CHECK:STDOUT:   %.loc21: %i32 = acquire_value %x.ref.loc21
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call.loc21: init %empty_tuple.type = call %bound_method.loc21_9.2(%cur.ref.loc21, %.loc21)
// CHECK:STDOUT:   %Destroy.facet.loc19_10.1: %Destroy.type = facet_value constants.%tuple.type.294, (constants.%DestroyImpl.impl_witness.24d, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.544]
// CHECK:STDOUT:   %.loc19_10.2: %Destroy.type = converted constants.%tuple.type.294, %Destroy.facet.loc19_10.1 [concrete = constants.%Destroy.facet.544]
// CHECK:STDOUT:   %Destroy.facet.loc19_10.2: %Destroy.type = facet_value constants.%tuple.type.294, (constants.%DestroyImpl.impl_witness.24d, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.544]
// CHECK:STDOUT:   %.loc19_10.3: %Destroy.type = converted constants.%tuple.type.294, %Destroy.facet.loc19_10.2 [concrete = constants.%Destroy.facet.544]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_10: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.var)
// CHECK:STDOUT:   br !while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: !while.done:
// CHECK:STDOUT:   %cur.ref.loc23: ref %i32 = name_ref cur, %cur
// CHECK:STDOUT:   %.loc23: %i32 = acquire_value %cur.ref.loc23
// CHECK:STDOUT:   %impl.elem0.loc23: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc23_10.1: <bound method> = bound_method %.loc23, %impl.elem0.loc23
// CHECK:STDOUT:   %specific_fn.loc23: <specific function> = specific_function %impl.elem0.loc23, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc23_10.2: <bound method> = bound_method %.loc23, %specific_fn.loc23
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc23: init %i32 = call %bound_method.loc23_10.2(%.loc23)
// CHECK:STDOUT:   %Destroy.facet.loc18_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc18_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc18_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc18_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc18_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc18_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc18: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%cur.var)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call.loc23
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_38.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_38.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_38.3(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc19_38.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc19_38.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc19_38.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc19_38.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc19_38.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc19_38.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_38.4(%self.param: ref %.ece) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_38.5(%self.param: ref %struct_type.discriminant.payload.023) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc19_38.1: ref %.ece = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc19_38.1: %Destroy.type = facet_value constants.%.ece, (constants.%DestroyImpl.impl_witness.271, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.586]
// CHECK:STDOUT:   %.loc19_38.2: %Destroy.type = converted constants.%.ece, %Destroy.facet.loc19_38.1 [concrete = constants.%Destroy.facet.586]
// CHECK:STDOUT:   %Destroy.facet.loc19_38.2: %Destroy.type = facet_value constants.%.ece, (constants.%DestroyImpl.impl_witness.271, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.586]
// CHECK:STDOUT:   %.loc19_38.3: %Destroy.type = converted constants.%.ece, %Destroy.facet.loc19_38.2 [concrete = constants.%Destroy.facet.586]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_38.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc19_38.1)
// CHECK:STDOUT:   %.loc19_38.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc19_38.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc19_38.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc19_38.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc19_38.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc19_38.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc19_38.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_38.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc19_38.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_38.6(%self.param: ref %OptInt) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
