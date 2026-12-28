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

// --- temporary_with_destructor.carbon
library "[[@TEST_NAME]]";

// The initializer's temporary is destroyed in `while.cond`, so once for each
// iteration and once at the end.
choice OptInt {
  Some(x: i32),
  None
}

class Owner {
  var n: i32;
  fn Make(n: i32) -> Owner { return {.n = n}; }
  fn Get(self) -> OptInt { return OptInt.Some(self.n); }

  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

//@dump-sem-ir-begin
fn F() {
  while (let .Some(unused n: i32) = Owner.Make(1).Get()) {
  }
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
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.ece0: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.023: type = struct_type {.discriminant: %u1, .payload: %.ece0} [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.bab: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.f70: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.bab) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.d2c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.f70) [concrete]
// CHECK:STDOUT:   %.771: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.d2c, %ImplicitAs.facet.f70 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ba0: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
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
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.002: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.65a: %UInt.as.EqWith.impl.Equal.type.002 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.356: <witness> = impl_witness imports.%EqWith.impl_witness_table.fe4, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.a57: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.356) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ed9: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.a57) [concrete]
// CHECK:STDOUT:   %.b6b: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ed9, %EqWith.facet.a57 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.9d7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.310: %UInt.as.EqWith.impl.Equal.type.9d7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.c9f: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.310, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.c5d: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %AssignWith.type.496: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.b9a: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.749(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.924: %Int.as.AssignWith.impl.Op.type.b9a = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.ffb: <witness> = impl_witness imports.%AssignWith.impl_witness_table.b72, @Int.as.AssignWith.impl.749(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.b5c: %AssignWith.type.496 = facet_value %i32, (%AssignWith.impl_witness.ffb) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.4f8: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.b5c) [concrete]
// CHECK:STDOUT:   %.f25: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.4f8, %AssignWith.facet.b5c [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.d69: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.749(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.bbf: %Int.as.AssignWith.impl.Op.type.d69 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.8e2: <specific function> = specific_function %Int.as.AssignWith.impl.Op.bbf, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffdb: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffdb), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.f9c: @Int.as.AssignWith.impl.749.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.b9a) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.749.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.924)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.b72 = impl_witness_table (%Core.import_ref.f9c), @Int.as.AssignWith.impl.749 [concrete]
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
// CHECK:STDOUT:   %impl.elem0.loc16: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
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
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = value_binding_pattern x [concrete = constants.%x.patt.16f]
// CHECK:STDOUT:     %.loc17_21: %pattern_type.6e0 = tuple_pattern (%x.patt) [concrete = constants.%.3cd]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc17_39.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc17_39.1: <bound method> = bound_method %int_0, %impl.elem0.loc17_39.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc17_39.1: <specific function> = specific_function %impl.elem0.loc17_39.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc17_39.2: <bound method> = bound_method %int_0, %specific_fn.loc17_39.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc17_39.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc17_39.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc17_39.2: %u1 = converted %int_0, %.loc17_39.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc17_39.3: ref %u1 = class_element_access %.loc17_38.2, element0
// CHECK:STDOUT:   %impl.elem0.loc17_39.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc17_39.3: <bound method> = bound_method %.loc17_39.2, %impl.elem0.loc17_39.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc17_39.2: <specific function> = specific_function %impl.elem0.loc17_39.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc17_39.4: <bound method> = bound_method %.loc17_39.2, %specific_fn.loc17_39.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:   %.loc17_39.4: %u1 = acquire_value %.loc17_39.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc17_39.4(%.loc17_39.2, %.loc17_39.4)
// CHECK:STDOUT:   %.loc17_39.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc17_39.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc17_39.5
// CHECK:STDOUT:   if %.loc17_39.6 br !while.body else br !while.done
// CHECK:STDOUT:
// CHECK:STDOUT: !while.body:
// CHECK:STDOUT:   %.loc17_39.7: ref %.ece0 = class_element_access %.loc17_38.2, element1
// CHECK:STDOUT:   %.loc17_39.8: ref %tuple.type.294 = class_element_access %.loc17_39.7, element0
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %.loc17_39.8, element0
// CHECK:STDOUT:   %.loc17_39.9: %i32 = acquire_value %tuple.elem0
// CHECK:STDOUT:   %i32.loc17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %x: %i32 = wrapper_binding x, %.loc17_39.9
// CHECK:STDOUT:   %cur.ref.loc18: ref %i32 = name_ref cur, %cur
// CHECK:STDOUT:   %x.ref: %i32 = name_ref x, %x
// CHECK:STDOUT:   %impl.elem0.loc18: %.f25 = impl_witness_access constants.%AssignWith.impl_witness.ffb, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.bbf]
// CHECK:STDOUT:   %bound_method.loc18_9.1: <bound method> = bound_method %cur.ref.loc18, %impl.elem0.loc18
// CHECK:STDOUT:   %specific_fn.loc18: <specific function> = specific_function %impl.elem0.loc18, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.8e2]
// CHECK:STDOUT:   %bound_method.loc18_9.2: <bound method> = bound_method %cur.ref.loc18, %specific_fn.loc18
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc18_9.2(%cur.ref.loc18, %x.ref)
// CHECK:STDOUT:   br !while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: !while.done:
// CHECK:STDOUT:   %cur.ref.loc20: ref %i32 = name_ref cur, %cur
// CHECK:STDOUT:   %.loc20: %i32 = acquire_value %cur.ref.loc20
// CHECK:STDOUT:   %impl.elem0.loc20: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc20_10.1: <bound method> = bound_method %.loc20, %impl.elem0.loc20
// CHECK:STDOUT:   %specific_fn.loc20: <specific function> = specific_function %impl.elem0.loc20, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc20_10.2: <bound method> = bound_method %.loc20, %specific_fn.loc20
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc20: init %i32 = call %bound_method.loc20_10.2(%.loc20)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call.loc20
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_38.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_38.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_38.3(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_38.4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_38.5(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_38.6(%self.param: ref %.ece0) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_38.7(%self.param: ref %struct_type.discriminant.payload.023) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_38.8(%self.param: ref %OptInt) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- break_continue.carbon = $break_continue
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %OptInt: type = class_type @OptInt [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.ece0: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.023: type = struct_type {.discriminant: %u1, .payload: %.ece0} [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.bab: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.f70: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.bab) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.d2c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.f70) [concrete]
// CHECK:STDOUT:   %.771: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.d2c, %ImplicitAs.facet.f70 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ba0: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %Next.type: type = fn_type @Next [concrete]
// CHECK:STDOUT:   %Next: %Next.type = struct_value () [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %T.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.98b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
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
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %EqWith.type.a25: type = facet_type <@EqWith, @EqWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.002: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.65a: %UInt.as.EqWith.impl.Equal.type.002 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.356: <witness> = impl_witness imports.%EqWith.impl_witness_table.fe4, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.a57: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.356) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ed9: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.a57) [concrete]
// CHECK:STDOUT:   %.b6b: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ed9, %EqWith.facet.a57 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.9d7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.310: %UInt.as.EqWith.impl.Equal.type.9d7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.c9f: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.310, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.c5d: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %AssignWith.type.496: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.b9a: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.749(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.924: %Int.as.AssignWith.impl.Op.type.b9a = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.ffb: <witness> = impl_witness imports.%AssignWith.impl_witness_table.b72, @Int.as.AssignWith.impl.749(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.b5c: %AssignWith.type.496 = facet_value %i32, (%AssignWith.impl_witness.ffb) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.4f8: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.b5c) [concrete]
// CHECK:STDOUT:   %.f25: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.4f8, %AssignWith.facet.b5c [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.d69: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.749(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.bbf: %Int.as.AssignWith.impl.Op.type.d69 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.8e2: <specific function> = specific_function %Int.as.AssignWith.impl.Op.bbf, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.b7a36e.1: type = fn_type @Int.as.EqWith.impl.Equal.3, @Int.as.EqWith.impl.959(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.7347e8.1: %Int.as.EqWith.impl.Equal.type.b7a36e.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.b7a36e.2: type = fn_type @Int.as.EqWith.impl.Equal.4, @Int.as.EqWith.impl.959(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.7347e8.2: %Int.as.EqWith.impl.Equal.type.b7a36e.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.413: <witness> = impl_witness imports.%EqWith.impl_witness_table.8be, @Int.as.EqWith.impl.959(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %EqWith.facet.2fa: %EqWith.type.a25 = facet_value %i32, (%EqWith.impl_witness.413) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.2b5: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(Core.IntLiteral, %EqWith.facet.2fa) [concrete]
// CHECK:STDOUT:   %.9eb: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.2b5, %EqWith.facet.2fa [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.b50576.1: type = fn_type @Int.as.EqWith.impl.Equal.4, @Int.as.EqWith.impl.959(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.f0d628.1: %Int.as.EqWith.impl.Equal.type.b50576.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.b50576.2: type = fn_type @Int.as.EqWith.impl.Equal.3, @Int.as.EqWith.impl.959(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.f0d628.2: %Int.as.EqWith.impl.Equal.type.b50576.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.998a4a.1: <specific function> = specific_function %Int.as.EqWith.impl.Equal.f0d628.2, @Int.as.EqWith.impl.Equal.3(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.998a4a.2: <specific function> = specific_function %Int.as.EqWith.impl.Equal.f0d628.1, @Int.as.EqWith.impl.Equal.4(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.345: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.09c: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT:   %int_5.64b: Core.IntLiteral = int_value 5 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ad9: <bound method> = bound_method %int_5.64b, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.0f0: <bound method> = bound_method %int_5.64b, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_5.708: %i32 = int_value 5 [concrete]
// CHECK:STDOUT:   %AddWith.type.5d6: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.bd5: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.339: %Int.as.AddWith.impl.Op.type.bd5 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.abf: <witness> = impl_witness imports.%AddWith.impl_witness_table.f9e, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.c42: %AddWith.type.5d6 = facet_value %i32, (%AddWith.impl_witness.abf) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.471: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.c42) [concrete]
// CHECK:STDOUT:   %.1f1: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.471, %AddWith.facet.c42 [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.85f: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.e4c: %Int.as.AddWith.impl.Op.type.85f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.453: <specific function> = specific_function %Int.as.AddWith.impl.Op.e4c, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffdb: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffdb), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.f9c: @Int.as.AssignWith.impl.749.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.b9a) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.749.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.924)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.b72 = impl_witness_table (%Core.import_ref.f9c), @Int.as.AssignWith.impl.749 [concrete]
// CHECK:STDOUT:   %Core.import_ref.d74: @Int.as.EqWith.impl.959.%Int.as.EqWith.impl.Equal.type.2 (%Int.as.EqWith.impl.Equal.type.b7a36e.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.959.%Int.as.EqWith.impl.Equal.2 (constants.%Int.as.EqWith.impl.Equal.7347e8.1)]
// CHECK:STDOUT:   %Core.import_ref.c33 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.8be = impl_witness_table (%Core.import_ref.d74, %Core.import_ref.c33), @Int.as.EqWith.impl.959 [concrete]
// CHECK:STDOUT:   %Core.Equal.f30: @Int.as.EqWith.impl.959.%Int.as.EqWith.impl.Equal.type.1 (%Int.as.EqWith.impl.Equal.type.b7a36e.2) = import_ref Core//prelude/types/int, Equal, loaded [symbolic = @Int.as.EqWith.impl.959.%Int.as.EqWith.impl.Equal.1 (constants.%Int.as.EqWith.impl.Equal.7347e8.2)]
// CHECK:STDOUT:   %Core.import_ref.770450.4 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.622: @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.bd5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.339)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.f9e = impl_witness_table (%Core.import_ref.770450.4, %Core.import_ref.622), @Int.as.AddWith.impl.05a [concrete]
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
// CHECK:STDOUT:   %impl.elem0.loc16: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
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
// CHECK:STDOUT:   %impl.elem0.loc17: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc17_3.1: <bound method> = bound_method %int_0.loc17, %impl.elem0.loc17 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc17: <specific function> = specific_function %impl.elem0.loc17, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc17_3.2: <bound method> = bound_method %int_0.loc17, %specific_fn.loc17 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc17: init %i32 = call %bound_method.loc17_3.2(%int_0.loc17) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc17: init %i32 = converted %int_0.loc17, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc17 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   assign %total.var, %.loc17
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
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = value_binding_pattern x [concrete = constants.%x.patt.16f]
// CHECK:STDOUT:     %.loc18_21: %pattern_type.6e0 = tuple_pattern (%x.patt) [concrete = constants.%.3cd]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc18: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc18_39.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc18_39.1: <bound method> = bound_method %int_0.loc18, %impl.elem0.loc18_39.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc18_39.1: <specific function> = specific_function %impl.elem0.loc18_39.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc18_39.2: <bound method> = bound_method %int_0.loc18, %specific_fn.loc18_39.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18: init %u1 = call %bound_method.loc18_39.2(%int_0.loc18) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc18_39.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc18_39.2: %u1 = converted %int_0.loc18, %.loc18_39.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc18_39.3: ref %u1 = class_element_access %.loc18_38.2, element0
// CHECK:STDOUT:   %impl.elem0.loc18_39.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc18_39.3: <bound method> = bound_method %.loc18_39.2, %impl.elem0.loc18_39.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc18_39.2: <specific function> = specific_function %impl.elem0.loc18_39.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc18_39.4: <bound method> = bound_method %.loc18_39.2, %specific_fn.loc18_39.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:   %.loc18_39.4: %u1 = acquire_value %.loc18_39.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc18_39.4(%.loc18_39.2, %.loc18_39.4)
// CHECK:STDOUT:   %.loc18_39.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc18_39.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc18_39.5
// CHECK:STDOUT:   if %.loc18_39.6 br !while.body else br !while.done
// CHECK:STDOUT:
// CHECK:STDOUT: !while.body:
// CHECK:STDOUT:   %.loc18_39.7: ref %.ece0 = class_element_access %.loc18_38.2, element1
// CHECK:STDOUT:   %.loc18_39.8: ref %tuple.type.294 = class_element_access %.loc18_39.7, element0
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %.loc18_39.8, element0
// CHECK:STDOUT:   %.loc18_39.9: %i32 = acquire_value %tuple.elem0
// CHECK:STDOUT:   %i32.loc18: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %x: %i32 = wrapper_binding x, %.loc18_39.9
// CHECK:STDOUT:   %cur.ref.loc19: ref %i32 = name_ref cur, %cur
// CHECK:STDOUT:   %x.ref.loc19: %i32 = name_ref x, %x
// CHECK:STDOUT:   %impl.elem0.loc19: %.f25 = impl_witness_access constants.%AssignWith.impl_witness.ffb, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.bbf]
// CHECK:STDOUT:   %bound_method.loc19_9.1: <bound method> = bound_method %cur.ref.loc19, %impl.elem0.loc19
// CHECK:STDOUT:   %specific_fn.loc19: <specific function> = specific_function %impl.elem0.loc19, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.8e2]
// CHECK:STDOUT:   %bound_method.loc19_9.2: <bound method> = bound_method %cur.ref.loc19, %specific_fn.loc19
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call.loc19: init %empty_tuple.type = call %bound_method.loc19_9.2(%cur.ref.loc19, %x.ref.loc19)
// CHECK:STDOUT:   %x.ref.loc20: %i32 = name_ref x, %x
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %impl.elem0.loc20_11: %.9eb = impl_witness_access constants.%EqWith.impl_witness.413, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.f0d628.2]
// CHECK:STDOUT:   %bound_method.loc20_11.1: <bound method> = bound_method %x.ref.loc20, %impl.elem0.loc20_11
// CHECK:STDOUT:   %specific_fn.loc20_11: <specific function> = specific_function %impl.elem0.loc20_11, @Int.as.EqWith.impl.Equal.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.998a4a.1]
// CHECK:STDOUT:   %bound_method.loc20_11.2: <bound method> = bound_method %x.ref.loc20, %specific_fn.loc20_11
// CHECK:STDOUT:   %.loc20_11: %Int.as.EqWith.impl.Equal.type.b50576.1 = specific_constant imports.%Core.Equal.f30, @Int.as.EqWith.impl.959(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.EqWith.impl.Equal.f0d628.1]
// CHECK:STDOUT:   %Equal.ref.loc20: %Int.as.EqWith.impl.Equal.type.b50576.1 = name_ref Equal, %.loc20_11 [concrete = constants.%Int.as.EqWith.impl.Equal.f0d628.1]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.bound.loc20: <bound method> = bound_method %x.ref.loc20, %Equal.ref.loc20
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.loc20: <specific function> = specific_function %Equal.ref.loc20, @Int.as.EqWith.impl.Equal.4(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.998a4a.2]
// CHECK:STDOUT:   %bound_method.loc20_11.3: <bound method> = bound_method %x.ref.loc20, %Int.as.EqWith.impl.Equal.specific_fn.loc20
// CHECK:STDOUT:   %impl.elem0.loc20_14: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc20_14.1: <bound method> = bound_method %int_3, %impl.elem0.loc20_14 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.345]
// CHECK:STDOUT:   %specific_fn.loc20_14: <specific function> = specific_function %impl.elem0.loc20_14, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc20_14.2: <bound method> = bound_method %int_3, %specific_fn.loc20_14 [concrete = constants.%bound_method.09c]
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
// CHECK:STDOUT:   %impl.elem0.loc23_11: %.9eb = impl_witness_access constants.%EqWith.impl_witness.413, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.f0d628.2]
// CHECK:STDOUT:   %bound_method.loc23_11.1: <bound method> = bound_method %x.ref.loc23, %impl.elem0.loc23_11
// CHECK:STDOUT:   %specific_fn.loc23_11: <specific function> = specific_function %impl.elem0.loc23_11, @Int.as.EqWith.impl.Equal.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.998a4a.1]
// CHECK:STDOUT:   %bound_method.loc23_11.2: <bound method> = bound_method %x.ref.loc23, %specific_fn.loc23_11
// CHECK:STDOUT:   %.loc23_11: %Int.as.EqWith.impl.Equal.type.b50576.1 = specific_constant imports.%Core.Equal.f30, @Int.as.EqWith.impl.959(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.EqWith.impl.Equal.f0d628.1]
// CHECK:STDOUT:   %Equal.ref.loc23: %Int.as.EqWith.impl.Equal.type.b50576.1 = name_ref Equal, %.loc23_11 [concrete = constants.%Int.as.EqWith.impl.Equal.f0d628.1]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.bound.loc23: <bound method> = bound_method %x.ref.loc23, %Equal.ref.loc23
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.loc23: <specific function> = specific_function %Equal.ref.loc23, @Int.as.EqWith.impl.Equal.4(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.998a4a.2]
// CHECK:STDOUT:   %bound_method.loc23_11.3: <bound method> = bound_method %x.ref.loc23, %Int.as.EqWith.impl.Equal.specific_fn.loc23
// CHECK:STDOUT:   %impl.elem0.loc23_14: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc23_14.1: <bound method> = bound_method %int_5, %impl.elem0.loc23_14 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ad9]
// CHECK:STDOUT:   %specific_fn.loc23_14: <specific function> = specific_function %impl.elem0.loc23_14, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc23_14.2: <bound method> = bound_method %int_5, %specific_fn.loc23_14 [concrete = constants.%bound_method.0f0]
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
// CHECK:STDOUT:   %impl.elem1: %.1f1 = impl_witness_access constants.%AddWith.impl_witness.abf, element1 [concrete = constants.%Int.as.AddWith.impl.Op.e4c]
// CHECK:STDOUT:   %bound_method.loc26_19.1: <bound method> = bound_method %total.ref.loc26_13, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc26_19: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.453]
// CHECK:STDOUT:   %bound_method.loc26_19.2: <bound method> = bound_method %total.ref.loc26_13, %specific_fn.loc26_19
// CHECK:STDOUT:   %.loc26_13: %i32 = acquire_value %total.ref.loc26_13
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc26_19.2(%.loc26_13, %x.ref.loc26)
// CHECK:STDOUT:   %impl.elem0.loc26: %.f25 = impl_witness_access constants.%AssignWith.impl_witness.ffb, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.bbf]
// CHECK:STDOUT:   %bound_method.loc26_11.1: <bound method> = bound_method %total.ref.loc26_5, %impl.elem0.loc26
// CHECK:STDOUT:   %specific_fn.loc26_11: <specific function> = specific_function %impl.elem0.loc26, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.8e2]
// CHECK:STDOUT:   %bound_method.loc26_11.2: <bound method> = bound_method %total.ref.loc26_5, %specific_fn.loc26_11
// CHECK:STDOUT:   %.loc26_19.1: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc26_19.2: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc26_19.1
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call.loc26: init %empty_tuple.type = call %bound_method.loc26_11.2(%total.ref.loc26_5, %.loc26_19.2)
// CHECK:STDOUT:   br !while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: !while.done:
// CHECK:STDOUT:   %total.ref.loc28: ref %i32 = name_ref total, %total
// CHECK:STDOUT:   %.loc28: %i32 = acquire_value %total.ref.loc28
// CHECK:STDOUT:   %impl.elem0.loc28: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc28_10.1: <bound method> = bound_method %.loc28, %impl.elem0.loc28
// CHECK:STDOUT:   %specific_fn.loc28: <specific function> = specific_function %impl.elem0.loc28, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc28_10.2: <bound method> = bound_method %.loc28, %specific_fn.loc28
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc28: init %i32 = call %bound_method.loc28_10.2(%.loc28)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call.loc28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_38.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_38.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_38.3(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_38.4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_38.5(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_38.6(%self.param: ref %.ece0) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_38.7(%self.param: ref %struct_type.discriminant.payload.023) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_38.8(%self.param: ref %OptInt) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- var_alternative.carbon = $var_alternative
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %OptInt: type = class_type @OptInt [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.ece0: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.023: type = struct_type {.discriminant: %u1, .payload: %.ece0} [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.bab: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.f70: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.bab) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.d2c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.f70) [concrete]
// CHECK:STDOUT:   %.771: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.d2c, %ImplicitAs.facet.f70 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ba0: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %Next.type: type = fn_type @Next [concrete]
// CHECK:STDOUT:   %Next: %Next.type = struct_value () [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %SubWith.type.4af: type = facet_type <@SubWith, @SubWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.71af51.1: type = fn_type @Int.as.SubWith.impl.Op.2, @Int.as.SubWith.impl.393(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.e9451c.1: %Int.as.SubWith.impl.Op.type.71af51.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.71af51.2: type = fn_type @Int.as.SubWith.impl.Op.3, @Int.as.SubWith.impl.393(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.e9451c.2: %Int.as.SubWith.impl.Op.type.71af51.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubWith.impl_witness.ddd: <witness> = impl_witness imports.%SubWith.impl_witness_table.cfe, @Int.as.SubWith.impl.393(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %SubWith.facet.962: %SubWith.type.4af = facet_value %i32, (%SubWith.impl_witness.ddd) [concrete]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.a2a: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(Core.IntLiteral, %SubWith.facet.962) [concrete]
// CHECK:STDOUT:   %.2e1: type = fn_type_with_self_type %SubWith.WithSelf.Op.type.a2a, %SubWith.facet.962 [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.1d0fca.1: type = fn_type @Int.as.SubWith.impl.Op.3, @Int.as.SubWith.impl.393(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.f0c2ea.1: %Int.as.SubWith.impl.Op.type.1d0fca.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.1d0fca.2: type = fn_type @Int.as.SubWith.impl.Op.2, @Int.as.SubWith.impl.393(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.f0c2ea.2: %Int.as.SubWith.impl.Op.type.1d0fca.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn.ea7552.1: <specific function> = specific_function %Int.as.SubWith.impl.Op.f0c2ea.2, @Int.as.SubWith.impl.Op.2(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn.ea7552.2: <specific function> = specific_function %Int.as.SubWith.impl.Op.f0c2ea.1, @Int.as.SubWith.impl.Op.3(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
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
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.002: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.65a: %UInt.as.EqWith.impl.Equal.type.002 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.356: <witness> = impl_witness imports.%EqWith.impl_witness_table.fe4, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.a57: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.356) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ed9: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.a57) [concrete]
// CHECK:STDOUT:   %.b6b: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ed9, %EqWith.facet.a57 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.9d7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.310: %UInt.as.EqWith.impl.Equal.type.9d7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.c9f: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.310, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.c5d: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %AssignWith.type.496: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.b9a: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.749(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.924: %Int.as.AssignWith.impl.Op.type.b9a = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.ffb: <witness> = impl_witness imports.%AssignWith.impl_witness_table.b72, @Int.as.AssignWith.impl.749(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.b5c: %AssignWith.type.496 = facet_value %i32, (%AssignWith.impl_witness.ffb) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.4f8: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.b5c) [concrete]
// CHECK:STDOUT:   %.f25: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.4f8, %AssignWith.facet.b5c [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.d69: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.749(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.bbf: %Int.as.AssignWith.impl.Op.type.d69 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.8e2: <specific function> = specific_function %Int.as.AssignWith.impl.Op.bbf, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffdb: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffdb), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.62c: @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.type.2 (%Int.as.SubWith.impl.Op.type.71af51.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.2 (constants.%Int.as.SubWith.impl.Op.e9451c.1)]
// CHECK:STDOUT:   %SubWith.impl_witness_table.cfe = impl_witness_table (%Core.import_ref.770450.2, %Core.import_ref.62c), @Int.as.SubWith.impl.393 [concrete]
// CHECK:STDOUT:   %Core.Op.21a: @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.type.1 (%Int.as.SubWith.impl.Op.type.71af51.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.1 (constants.%Int.as.SubWith.impl.Op.e9451c.2)]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.f9c: @Int.as.AssignWith.impl.749.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.b9a) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.749.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.924)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.b72 = impl_witness_table (%Core.import_ref.f9c), @Int.as.AssignWith.impl.749 [concrete]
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
// CHECK:STDOUT:   %impl.elem0.loc18: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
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
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = ref_binding_pattern x [concrete = constants.%x.patt.b20]
// CHECK:STDOUT:     %.loc19_21: %pattern_type.6e0 = tuple_pattern (%x.patt) [concrete = constants.%.9b5]
// CHECK:STDOUT:     %.var_patt: %pattern_type.6e0 = var_pattern %.loc19_21 [concrete = constants.%.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc19_39.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc19_39.1: <bound method> = bound_method %int_0, %impl.elem0.loc19_39.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc19_39.1: <specific function> = specific_function %impl.elem0.loc19_39.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc19_39.2: <bound method> = bound_method %int_0, %specific_fn.loc19_39.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19: init %u1 = call %bound_method.loc19_39.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc19_39.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc19_39.2: %u1 = converted %int_0, %.loc19_39.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc19_39.3: ref %u1 = class_element_access %.loc19_38.2, element0
// CHECK:STDOUT:   %impl.elem0.loc19_39.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc19_39.3: <bound method> = bound_method %.loc19_39.2, %impl.elem0.loc19_39.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc19_39.2: <specific function> = specific_function %impl.elem0.loc19_39.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc19_39.4: <bound method> = bound_method %.loc19_39.2, %specific_fn.loc19_39.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:   %.loc19_39.4: %u1 = acquire_value %.loc19_39.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc19_39.4(%.loc19_39.2, %.loc19_39.4)
// CHECK:STDOUT:   %.loc19_39.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc19_39.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc19_39.5
// CHECK:STDOUT:   if %.loc19_39.6 br !while.body else br !while.done
// CHECK:STDOUT:
// CHECK:STDOUT: !while.body:
// CHECK:STDOUT:   %.loc19_39.7: ref %.ece0 = class_element_access %.loc19_38.2, element1
// CHECK:STDOUT:   %.loc19_39.8: ref %tuple.type.294 = class_element_access %.loc19_39.7, element0
// CHECK:STDOUT:   %.var: ref %tuple.type.294 = var_storage %.var_patt
// CHECK:STDOUT:   %tuple.elem0.loc19_39: ref %i32 = tuple_access %.loc19_39.8, element0
// CHECK:STDOUT:   %.loc19_39.9: %i32 = acquire_value %tuple.elem0.loc19_39
// CHECK:STDOUT:   %impl.elem0.loc19_39.3: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc19_39.5: <bound method> = bound_method %.loc19_39.9, %impl.elem0.loc19_39.3
// CHECK:STDOUT:   %specific_fn.loc19_39.3: <specific function> = specific_function %impl.elem0.loc19_39.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc19_39.6: <bound method> = bound_method %.loc19_39.9, %specific_fn.loc19_39.3
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc19: init %i32 = call %bound_method.loc19_39.6(%.loc19_39.9)
// CHECK:STDOUT:   %.loc19_39.10: init %tuple.type.294 to %.var = tuple_init (%Int.as.Copy.impl.Op.call.loc19)
// CHECK:STDOUT:   %.loc19_10: init %tuple.type.294 = converted %.loc19_39.8, %.loc19_39.10
// CHECK:STDOUT:   assign %.var, %.loc19_10
// CHECK:STDOUT:   %tuple.elem0.loc19_10: ref %i32 = tuple_access %.var, element0
// CHECK:STDOUT:   %i32.loc19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %x: ref %i32 = wrapper_binding x, %tuple.elem0.loc19_10
// CHECK:STDOUT:   %x.ref.loc20_5: ref %i32 = name_ref x, %x
// CHECK:STDOUT:   %x.ref.loc20_9: ref %i32 = name_ref x, %x
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1: %.2e1 = impl_witness_access constants.%SubWith.impl_witness.ddd, element1 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.2]
// CHECK:STDOUT:   %bound_method.loc20_11.1: <bound method> = bound_method %x.ref.loc20_9, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc20_11: <specific function> = specific_function %impl.elem1, @Int.as.SubWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.1]
// CHECK:STDOUT:   %bound_method.loc20_11.2: <bound method> = bound_method %x.ref.loc20_9, %specific_fn.loc20_11
// CHECK:STDOUT:   %.loc20_9: %i32 = acquire_value %x.ref.loc20_9
// CHECK:STDOUT:   %.loc20_11.1: %Int.as.SubWith.impl.Op.type.1d0fca.1 = specific_constant imports.%Core.Op.21a, @Int.as.SubWith.impl.393(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.SubWith.impl.Op.type.1d0fca.1 = name_ref Op, %.loc20_11.1 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.bound: <bound method> = bound_method %.loc20_9, %Op.ref
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.SubWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.2]
// CHECK:STDOUT:   %bound_method.loc20_11.3: <bound method> = bound_method %.loc20_9, %Int.as.SubWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc20_13: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc20_13.1: <bound method> = bound_method %int_1, %impl.elem0.loc20_13 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc20_13: <specific function> = specific_function %impl.elem0.loc20_13, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc20_13.2: <bound method> = bound_method %int_1, %specific_fn.loc20_13 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20: init %i32 = call %bound_method.loc20_13.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc20_13.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc20_13.2: %i32 = converted %int_1, %.loc20_13.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call: init %i32 = call %bound_method.loc20_11.3(%.loc20_9, %.loc20_13.2)
// CHECK:STDOUT:   %impl.elem0.loc20_7: %.f25 = impl_witness_access constants.%AssignWith.impl_witness.ffb, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.bbf]
// CHECK:STDOUT:   %bound_method.loc20_7.1: <bound method> = bound_method %x.ref.loc20_5, %impl.elem0.loc20_7
// CHECK:STDOUT:   %specific_fn.loc20_7: <specific function> = specific_function %impl.elem0.loc20_7, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.8e2]
// CHECK:STDOUT:   %bound_method.loc20_7.2: <bound method> = bound_method %x.ref.loc20_5, %specific_fn.loc20_7
// CHECK:STDOUT:   %.loc20_11.2: %i32 = value_of_initializer %Int.as.SubWith.impl.Op.call
// CHECK:STDOUT:   %.loc20_11.3: %i32 = converted %Int.as.SubWith.impl.Op.call, %.loc20_11.2
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call.loc20: init %empty_tuple.type = call %bound_method.loc20_7.2(%x.ref.loc20_5, %.loc20_11.3)
// CHECK:STDOUT:   %cur.ref.loc21: ref %i32 = name_ref cur, %cur
// CHECK:STDOUT:   %x.ref.loc21: ref %i32 = name_ref x, %x
// CHECK:STDOUT:   %impl.elem0.loc21: %.f25 = impl_witness_access constants.%AssignWith.impl_witness.ffb, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.bbf]
// CHECK:STDOUT:   %bound_method.loc21_9.1: <bound method> = bound_method %cur.ref.loc21, %impl.elem0.loc21
// CHECK:STDOUT:   %specific_fn.loc21: <specific function> = specific_function %impl.elem0.loc21, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.8e2]
// CHECK:STDOUT:   %bound_method.loc21_9.2: <bound method> = bound_method %cur.ref.loc21, %specific_fn.loc21
// CHECK:STDOUT:   %.loc21: %i32 = acquire_value %x.ref.loc21
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call.loc21: init %empty_tuple.type = call %bound_method.loc21_9.2(%cur.ref.loc21, %.loc21)
// CHECK:STDOUT:   br !while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: !while.done:
// CHECK:STDOUT:   %cur.ref.loc23: ref %i32 = name_ref cur, %cur
// CHECK:STDOUT:   %.loc23: %i32 = acquire_value %cur.ref.loc23
// CHECK:STDOUT:   %impl.elem0.loc23: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc23_10.1: <bound method> = bound_method %.loc23, %impl.elem0.loc23
// CHECK:STDOUT:   %specific_fn.loc23: <specific function> = specific_function %impl.elem0.loc23, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc23_10.2: <bound method> = bound_method %.loc23, %specific_fn.loc23
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc23: init %i32 = call %bound_method.loc23_10.2(%.loc23)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call.loc23
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_10.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_10.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_10.3(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_38.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_38.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_38.3(%self.param: ref %.ece0) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_38.4(%self.param: ref %struct_type.discriminant.payload.023) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_38.5(%self.param: ref %OptInt) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- temporary_with_destructor.carbon = $temporary_with_destructor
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
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.ece: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.023: type = struct_type {.discriminant: %u1, .payload: %.ece} [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.bab: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.f70: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.bab) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.d2c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.f70) [concrete]
// CHECK:STDOUT:   %.771: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.d2c, %ImplicitAs.facet.f70 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ba0: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %Owner: type = class_type @Owner [concrete]
// CHECK:STDOUT:   %Owner.Make.type: type = fn_type @Owner.Make [concrete]
// CHECK:STDOUT:   %Owner.Make: %Owner.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Owner.Get.type: type = fn_type @Owner.Get [concrete]
// CHECK:STDOUT:   %Owner.Get: %Owner.Get.type = struct_value () [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f3e: <witness> = impl_witness @Owner.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %n.patt.1b2: %pattern_type.d94 = value_binding_pattern n [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %.9fc: %pattern_type.6e0 = tuple_pattern (%n.patt.1b2) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.002: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.65a: %UInt.as.EqWith.impl.Equal.type.002 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.356: <witness> = impl_witness imports.%EqWith.impl_witness_table.fe4, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.a57: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.356) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ed9: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.a57) [concrete]
// CHECK:STDOUT:   %.b6b: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ed9, %EqWith.facet.a57 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.9d7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.310: %UInt.as.EqWith.impl.Equal.type.9d7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.c9f: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.310, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.c5d: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.10: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_49.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.10: %SubobjectDestroy.WithSelf.Op.type.2cb159.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %Owner, (%DestroyImpl.impl_witness.f3e, %custom_witness.d60edf.10) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   br !while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: !while.cond:
// CHECK:STDOUT:   %Owner.ref: type = name_ref Owner, file.%Owner.decl [concrete = constants.%Owner]
// CHECK:STDOUT:   %Make.ref: %Owner.Make.type = name_ref Make, @Owner.%Owner.Make.decl [concrete = constants.%Owner.Make]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc22_49.1: ref %Owner = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc22_48: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc22_48.1: <bound method> = bound_method %int_1, %impl.elem0.loc22_48 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc22_48: <specific function> = specific_function %impl.elem0.loc22_48, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc22_48.2: <bound method> = bound_method %int_1, %specific_fn.loc22_48 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_48: init %i32 = call %bound_method.loc22_48.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc22_48.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_48 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc22_48.2: %i32 = converted %int_1, %.loc22_48.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Owner.Make.call: init %Owner to %.loc22_49.1 = call %Make.ref(%.loc22_48.2)
// CHECK:STDOUT:   %Get.ref: %Owner.Get.type = name_ref Get, @Owner.%Owner.Get.decl [concrete = constants.%Owner.Get]
// CHECK:STDOUT:   %.loc22_49.2: ref %Owner = temporary %.loc22_49.1, %Owner.Make.call
// CHECK:STDOUT:   %Owner.Get.bound: <bound method> = bound_method %.loc22_49.2, %Get.ref
// CHECK:STDOUT:   %.loc22_55.1: ref %OptInt = temporary_storage
// CHECK:STDOUT:   %.loc22_49.3: %Owner = acquire_value %.loc22_49.2
// CHECK:STDOUT:   %Owner.Get.call: init %OptInt to %.loc22_55.1 = call %Owner.Get.bound(%.loc22_49.3)
// CHECK:STDOUT:   %.loc22_55.2: ref %OptInt = temporary %.loc22_55.1, %Owner.Get.call
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = value_binding_pattern n [concrete = constants.%n.patt.1b2]
// CHECK:STDOUT:     %.loc22_28: %pattern_type.6e0 = tuple_pattern (%n.patt) [concrete = constants.%.9fc]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc22_56.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc22_56.1: <bound method> = bound_method %int_0, %impl.elem0.loc22_56.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc22_56.1: <specific function> = specific_function %impl.elem0.loc22_56.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc22_56.2: <bound method> = bound_method %int_0, %specific_fn.loc22_56.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_56: init %u1 = call %bound_method.loc22_56.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc22_56.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_56 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc22_56.2: %u1 = converted %int_0, %.loc22_56.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc22_56.3: ref %u1 = class_element_access %.loc22_55.2, element0
// CHECK:STDOUT:   %impl.elem0.loc22_56.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc22_56.3: <bound method> = bound_method %.loc22_56.2, %impl.elem0.loc22_56.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc22_56.2: <specific function> = specific_function %impl.elem0.loc22_56.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc22_56.4: <bound method> = bound_method %.loc22_56.2, %specific_fn.loc22_56.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:   %.loc22_56.4: %u1 = acquire_value %.loc22_56.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc22_56.4(%.loc22_56.2, %.loc22_56.4)
// CHECK:STDOUT:   %.loc22_56.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc22_56.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc22_56.5
// CHECK:STDOUT:   if %.loc22_56.6 br !while.body else br !while.done
// CHECK:STDOUT:
// CHECK:STDOUT: !while.body:
// CHECK:STDOUT:   %.loc22_56.7: ref %.ece = class_element_access %.loc22_55.2, element1
// CHECK:STDOUT:   %.loc22_56.8: ref %tuple.type.294 = class_element_access %.loc22_56.7, element0
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %.loc22_56.8, element0
// CHECK:STDOUT:   %.loc22_56.9: %i32 = acquire_value %tuple.elem0
// CHECK:STDOUT:   %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %n: %i32 = wrapper_binding n, %.loc22_56.9
// CHECK:STDOUT:   %Destroy.facet.loc22_49.1: %Destroy.type = facet_value constants.%Owner, (constants.%DestroyImpl.impl_witness.f3e, constants.%custom_witness.d60edf.10) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc22_49.4: %Destroy.type = converted constants.%Owner, %Destroy.facet.loc22_49.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc22_49.2: %Destroy.type = facet_value constants.%Owner, (constants.%DestroyImpl.impl_witness.f3e, constants.%custom_witness.d60edf.10) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc22_49.5: %Destroy.type = converted constants.%Owner, %Destroy.facet.loc22_49.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc22_49.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc22_49.2)
// CHECK:STDOUT:   br !while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: !while.done:
// CHECK:STDOUT:   %Destroy.facet.loc22_49.3: %Destroy.type = facet_value constants.%Owner, (constants.%DestroyImpl.impl_witness.f3e, constants.%custom_witness.d60edf.10) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc22_49.6: %Destroy.type = converted constants.%Owner, %Destroy.facet.loc22_49.3 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc22_49.4: %Destroy.type = facet_value constants.%Owner, (constants.%DestroyImpl.impl_witness.f3e, constants.%custom_witness.d60edf.10) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc22_49.7: %Destroy.type = converted constants.%Owner, %Destroy.facet.loc22_49.4 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc22_49.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc22_49.2)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_55.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_55.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_55.3(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_55.4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_55.5(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_55.6(%self.param: ref %.ece) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_55.7(%self.param: ref %struct_type.discriminant.payload.023) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_55.8(%self.param: ref %OptInt) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_49.1(%self.param: ref %struct_type.n) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_49.2(%self.param: ref %Owner) = "no_op";
// CHECK:STDOUT:
