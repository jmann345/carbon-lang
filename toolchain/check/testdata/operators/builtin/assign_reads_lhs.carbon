// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/builtin/assign_reads_lhs.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/builtin/assign_reads_lhs.carbon

// --- struct_literal_out_of_order.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
}

class D {
  var a: C;
  var b: C;
}

fn Make(p: D*) -> C;

fn Rebuild(ref d: D) {
  // The calls read `d`, so they initialize `assign_storage`, not `d`. The first
  // call is evaluated first, so its storage names `assign_storage`. Each call
  // returns to the field that its designator names.
  //@dump-sem-ir-begin
  d = {.b = Make(&d), .a = Make(&d)};
  //@dump-sem-ir-end
}

// --- first_use_of_type.carbon

library "[[@TEST_NAME]]";

fn Assign(t: (i32, i32)*, x: i32*, y: i32*) {
  // Nothing before the assignment needs the type of `*t` to be complete.
  //@dump-sem-ir-begin
  *t = (*y, *x);
  //@dump-sem-ir-end
}

// --- template_converts_right_operand.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
}

class D {
  var n: i32;
  var c: C;
}

impl i32 as Core.ImplicitAs(C) {
  fn Convert(self) -> C;
}

// The left operand does not depend on `T`, so the assignment is performed here,
// and only the conversions are performed in the specific. They initialize the
// `assign_storage` of this function.
fn Assign[template T: type](x: T, ref c: C, ref d: D) {
  //@dump-sem-ir-begin
  c = x as C;
  d = {.n = d.c.n, .c = x as C};
  //@dump-sem-ir-end
}

fn Call(x: i32, ref c: C, ref d: D) {
  Assign(x, ref c, ref d);
}

// --- fail_element_not_copyable.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
}

fn Swap(ref t: (C, C)) {
  // CHECK:STDERR:        ╭─┤ fail_element_not_copyable.carbon:[[@LINE+6]]:8
  // CHECK:STDERR: ->     │   t = (t.1, t.0);
  // CHECK:STDERR:        ·        ━┳━
  // CHECK:STDERR:        ·         ┗━━┫ error: cannot copy value of type `C` [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  t = (t.1, t.0);
}

// CHECK:STDOUT: --- struct_literal_out_of_order.carbon = $struct_literal_out_of_order
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %ptr.d57: type = ptr_type %D [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.b.a.b3d: type = struct_type {.b: %C, .a: %C} [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Rebuild(%d.param: ref %D) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %d.ref.loc20_3: ref %D = name_ref d, %d
// CHECK:STDOUT:   %Make.ref.loc20_13: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %d.ref.loc20_19: ref %D = name_ref d, %d
// CHECK:STDOUT:   %addr.loc20_18: %ptr.d57 = addr_of %d.ref.loc20_19
// CHECK:STDOUT:   %.loc20_36.1: ref %C = splice_block %.loc20_36.5 {
// CHECK:STDOUT:     %.loc20_5.2: ref %D = assign_storage %d.ref.loc20_3
// CHECK:STDOUT:     %.loc20_36.5: ref %C = class_element_access %.loc20_5.2, element1
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Make.call.loc20_20: init %C to %.loc20_36.1 = call %Make.ref.loc20_13(%addr.loc20_18)
// CHECK:STDOUT:   %Make.ref.loc20_28: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %d.ref.loc20_34: ref %D = name_ref d, %d
// CHECK:STDOUT:   %addr.loc20_33: %ptr.d57 = addr_of %d.ref.loc20_34
// CHECK:STDOUT:   %.loc20_36.2: ref %C = class_element_access %.loc20_5.2, element0
// CHECK:STDOUT:   %Make.call.loc20_35: init %C to %.loc20_36.2 = call %Make.ref.loc20_28(%addr.loc20_33)
// CHECK:STDOUT:   %.loc20_36.3: %struct_type.b.a.b3d = struct_literal (%Make.call.loc20_20, %Make.call.loc20_35)
// CHECK:STDOUT:   %.loc20_36.4: init %D to %.loc20_5.2 = class_init (%Make.call.loc20_35, %Make.call.loc20_20)
// CHECK:STDOUT:   %.loc20_5.1: init %D = converted %.loc20_36.3, %.loc20_36.4
// CHECK:STDOUT:   assign %.loc20_5.2, %.loc20_5.1
// CHECK:STDOUT:   finish_assign %d.ref.loc20_3, %.loc20_5.2
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc20_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc20_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_3.3(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc20_3.3(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_3.4(%self.param: ref %D) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc20_3.4(%self.param: ref %D) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- first_use_of_type.carbon = $first_use_of_type
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %ptr.dcb: type = ptr_type %tuple.type.35f [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Assign(%t.param: %ptr.dcb, %x.param: %ptr.a17, %y.param: %ptr.a17) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %t.ref: %ptr.dcb = name_ref t, %t
// CHECK:STDOUT:   %.loc7_3: ref %tuple.type.35f = deref %t.ref
// CHECK:STDOUT:   %y.ref: %ptr.a17 = name_ref y, %y
// CHECK:STDOUT:   %.loc7_9.1: ref %i32 = deref %y.ref
// CHECK:STDOUT:   %x.ref: %ptr.a17 = name_ref x, %x
// CHECK:STDOUT:   %.loc7_13.1: ref %i32 = deref %x.ref
// CHECK:STDOUT:   %.loc7_15.1: %tuple.type.35f = tuple_literal (%.loc7_9.1, %.loc7_13.1)
// CHECK:STDOUT:   %.loc7_9.2: %i32 = acquire_value %.loc7_9.1
// CHECK:STDOUT:   %impl.elem0.loc7_9: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc7_9.1: <bound method> = bound_method %.loc7_9.2, %impl.elem0.loc7_9
// CHECK:STDOUT:   %specific_fn.loc7_9: <specific function> = specific_function %impl.elem0.loc7_9, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_9.2: <bound method> = bound_method %.loc7_9.2, %specific_fn.loc7_9
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc7_9: init %i32 = call %bound_method.loc7_9.2(%.loc7_9.2)
// CHECK:STDOUT:   %.loc7_6.1: ref %tuple.type.35f = assign_storage %.loc7_3
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %.loc7_6.1, element0
// CHECK:STDOUT:   %.loc7_15.2: init %i32 to %tuple.elem0 = in_place_init %Int.as.Copy.impl.Op.call.loc7_9
// CHECK:STDOUT:   %.loc7_13.2: %i32 = acquire_value %.loc7_13.1
// CHECK:STDOUT:   %impl.elem0.loc7_13: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc7_13.1: <bound method> = bound_method %.loc7_13.2, %impl.elem0.loc7_13
// CHECK:STDOUT:   %specific_fn.loc7_13: <specific function> = specific_function %impl.elem0.loc7_13, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_13.2: <bound method> = bound_method %.loc7_13.2, %specific_fn.loc7_13
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc7_13: init %i32 = call %bound_method.loc7_13.2(%.loc7_13.2)
// CHECK:STDOUT:   %tuple.elem1: ref %i32 = tuple_access %.loc7_6.1, element1
// CHECK:STDOUT:   %.loc7_15.3: init %i32 to %tuple.elem1 = in_place_init %Int.as.Copy.impl.Op.call.loc7_13
// CHECK:STDOUT:   %.loc7_15.4: init %tuple.type.35f to %.loc7_6.1 = tuple_init (%.loc7_15.2, %.loc7_15.3)
// CHECK:STDOUT:   %.loc7_6.2: init %tuple.type.35f = converted %.loc7_15.1, %.loc7_15.4
// CHECK:STDOUT:   assign %.loc7_6.1, %.loc7_6.2
// CHECK:STDOUT:   finish_assign %.loc7_3, %.loc7_6.1
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc7_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc7_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_3.3(%self.param: ref %tuple.type.35f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc7_3.3(%self.param: ref %tuple.type.35f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- template_converts_right_operand.carbon = $template_converts_right_operand
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %C.elem: type = unbound_element_type %C, %i32 [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %D.elem.b13: type = unbound_element_type %D, %C [concrete]
// CHECK:STDOUT:   %struct_type.n.c.269: type = struct_type {.n: %i32, .c: %C} [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.a6a: type = facet_type <@ImplicitAs, @ImplicitAs(%C)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.3a3: <witness> = impl_witness @i32.as.ImplicitAs.impl.%ImplicitAs.impl_witness_table [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.a6a = facet_value %i32, (%ImplicitAs.impl_witness.3a3) [concrete]
// CHECK:STDOUT:   %T.patt.f66dc0.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9fe7a.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e6836e.2: type = pattern_type %T.d9fe7a.1 [template]
// CHECK:STDOUT:   %x.param_patt.488: %pattern_type.e6836e.2 = value_param_pattern [template]
// CHECK:STDOUT:   %x.patt.c5e: %pattern_type.e6836e.2 = wrapper_binding_pattern x, %x.param_patt.488 [template]
// CHECK:STDOUT:   %.adf35d.1: %C = splice_inst @Assign.%.loc22_9.3 [template]
// CHECK:STDOUT:   %.aed: %C = splice_inst @Assign.%.loc22_5.4 [template]
// CHECK:STDOUT:   %.fac: %empty_tuple.type = splice_inst @Assign.%.loc22_5.6 [template]
// CHECK:STDOUT:   %.adf35d.2: %C = splice_inst @Assign.%.loc23_27.3 [template]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.722: ref <instruction> = splice_block %.da6f51.2 {
// CHECK:STDOUT:       %.da6f51.2: ref %C = class_element_access @Assign.%.loc23_5.2, element1
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.6da: %C = splice_inst @Assign.%.loc23_31.7 [template]
// CHECK:STDOUT:   %.672: %empty_tuple.type = splice_inst @Assign.%.loc23_31.9 [template]
// CHECK:STDOUT:   %x.param_patt.051: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt.051 [concrete]
// CHECK:STDOUT:   %As.type.8b9: type = facet_type <@As, @As(%C)> [concrete]
// CHECK:STDOUT:   %U.d9f: type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.39eb5b.2: type = facet_type <@ImplicitAs, @ImplicitAs(%U.d9f)> [symbolic]
// CHECK:STDOUT:   %T.b47: %ImplicitAs.type.39eb5b.2 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.As.impl.Convert.type.df6: type = fn_type @T.as_type.as.As.impl.Convert, @T.as_type.as.As.impl(%U.d9f, %T.b47) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.As.impl.Convert.8cc: %T.as_type.as.As.impl.Convert.type.df6 = struct_value () [symbolic]
// CHECK:STDOUT:   %As.impl_witness.321: <witness> = impl_witness imports.%As.impl_witness_table.c70, @T.as_type.as.As.impl(%C, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %As.facet: %As.type.8b9 = facet_value %i32, (%As.impl_witness.321) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.615: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%C, %As.facet) [concrete]
// CHECK:STDOUT:   %.c82: type = fn_type_with_self_type %As.WithSelf.Convert.type.615, %As.facet [concrete]
// CHECK:STDOUT:   %T.as_type.as.As.impl.Convert.type.28b: type = fn_type @T.as_type.as.As.impl.Convert, @T.as_type.as.As.impl(%C, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %T.as_type.as.As.impl.Convert.d88: %T.as_type.as.As.impl.Convert.type.28b = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.As.impl.Convert.specific_fn: <specific function> = specific_function %T.as_type.as.As.impl.Convert.d88, @T.as_type.as.As.impl.Convert(%C, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.94e: init %C = splice_block %T.as_type.as.As.impl.Convert.call.314 {
// CHECK:STDOUT:       %.bc6781.2: %i32 = specific_inst @Assign.%x.ref.loc22, @Assign(%i32)
// CHECK:STDOUT:       %impl.elem0.e65c4b.2: %.c82 = impl_witness_access %As.impl_witness.321, element0 [concrete = %T.as_type.as.As.impl.Convert.d88]
// CHECK:STDOUT:       %bound_method.735e0d.2: <bound method> = bound_method %.bc6781.2, %impl.elem0.e65c4b.2
// CHECK:STDOUT:       %specific_fn.027f8f.2: <specific function> = specific_function %impl.elem0.e65c4b.2, @T.as_type.as.As.impl.Convert(%C, %ImplicitAs.facet) [concrete = %T.as_type.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:       %bound_method.49d849.2: <bound method> = bound_method %.bc6781.2, %specific_fn.027f8f.2
// CHECK:STDOUT:       %.547: ref %C = splice_block @Assign.%.loc22_5.3 {}
// CHECK:STDOUT:       %T.as_type.as.As.impl.Convert.call.314: init %C to %.547 = call %bound_method.49d849.2(%.bc6781.2)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.b47: init %C = splice_block %.94e {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.734: init %C = splice_block %T.as_type.as.As.impl.Convert.call.aa3 {
// CHECK:STDOUT:       %.bc6781.1: %i32 = specific_inst @Assign.%x.ref.loc23, @Assign(%i32)
// CHECK:STDOUT:       %impl.elem0.e65c4b.1: %.c82 = impl_witness_access %As.impl_witness.321, element0 [concrete = %T.as_type.as.As.impl.Convert.d88]
// CHECK:STDOUT:       %bound_method.735e0d.1: <bound method> = bound_method %.bc6781.1, %impl.elem0.e65c4b.1
// CHECK:STDOUT:       %specific_fn.027f8f.1: <specific function> = specific_function %impl.elem0.e65c4b.1, @T.as_type.as.As.impl.Convert(%C, %ImplicitAs.facet) [concrete = %T.as_type.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:       %bound_method.49d849.1: <bound method> = bound_method %.bc6781.1, %specific_fn.027f8f.1
// CHECK:STDOUT:       %.da6f51.1: ref %C = class_element_access @Assign.%.loc23_5.2, element1
// CHECK:STDOUT:       %T.as_type.as.As.impl.Convert.call.aa3: init %C to %.da6f51.1 = call %bound_method.49d849.1(%.bc6781.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.9e2: init %C = splice_block %.734 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.523: @T.as_type.as.As.impl.%T.as_type.as.As.impl.Convert.type (%T.as_type.as.As.impl.Convert.type.df6) = import_ref Core//prelude/operators/as, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.As.impl.%T.as_type.as.As.impl.Convert (constants.%T.as_type.as.As.impl.Convert.8cc)]
// CHECK:STDOUT:   %As.impl_witness_table.c70 = impl_witness_table (%Core.import_ref.523), @T.as_type.as.As.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Assign(%T.loc20_21.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc22_9.3: <instruction> = convert_action %x.ref.loc22, constants.%C, explicit_as [template]
// CHECK:STDOUT:   %.loc22_9.4: %C = splice_inst %.loc22_9.3 [template = %.loc22_9.4 (constants.%.adf35d.1)]
// CHECK:STDOUT:   %.loc22_5.4: <instruction> = initialize_action %.loc22_9.1, constants.%C, %.loc22_5.3, none, false [template]
// CHECK:STDOUT:   %.loc22_5.5: %C = splice_inst %.loc22_5.4 [template = %.loc22_5.5 (constants.%.aed)]
// CHECK:STDOUT:   %.loc22_5.6: <instruction> = destroy_temporaries_action (%.loc22_5.4, %.loc22_9.3), invalid [template]
// CHECK:STDOUT:   %.loc22_5.7: %empty_tuple.type = splice_inst %.loc22_5.6 [template = %.loc22_5.7 (constants.%.fac)]
// CHECK:STDOUT:   %.loc23_27.3: <instruction> = convert_action %x.ref.loc23, constants.%C, explicit_as [template]
// CHECK:STDOUT:   %.loc23_27.4: %C = splice_inst %.loc23_27.3 [template = %.loc23_27.4 (constants.%.adf35d.2)]
// CHECK:STDOUT:   %.loc23_31.7: <instruction> = initialize_action %.loc23_27.1, constants.%C, <unexpected>.inst{{[0-9A-F]+}}.loc23_31, constants.%inst.splice_block.426619.1, true [template]
// CHECK:STDOUT:   %.loc23_31.8: %C = splice_inst %.loc23_31.7 [template = %.loc23_31.8 (constants.%.6da)]
// CHECK:STDOUT:   %.loc23_31.9: <instruction> = destroy_temporaries_action (%.loc23_31.7, %.loc23_27.3), invalid [template]
// CHECK:STDOUT:   %.loc23_31.10: %empty_tuple.type = splice_inst %.loc23_31.9 [template = %.loc23_31.10 (constants.%.672)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @Assign.%T.loc20_21.1 (%T.d9fe7a.1), %c.param: ref %C, %d.param: ref %D) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %c.ref.loc22: ref %C = name_ref c, %c
// CHECK:STDOUT:     %x.ref.loc22: @Assign.%T.loc20_21.1 (%T.d9fe7a.1) = name_ref x, %x
// CHECK:STDOUT:     %C.ref.loc22: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %.loc22_9.1: %C = splice_block %.loc22_9.2 [template = %.loc22_9.4 (constants.%.adf35d.1)] {
// CHECK:STDOUT:       %.loc22_5.3: ref %C = assign_storage %c.ref.loc22
// CHECK:STDOUT:       %.loc22_9.2: %C = splice_inst %.loc22_9.3 [template = %.loc22_9.4 (constants.%.adf35d.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc22_5.1: %C = splice_inst %.loc22_5.4 [template = %.loc22_5.5 (constants.%.aed)]
// CHECK:STDOUT:     assign %.loc22_5.3, %.loc22_5.1
// CHECK:STDOUT:     finish_assign %c.ref.loc22, %.loc22_5.3
// CHECK:STDOUT:     %.loc22_5.2: %empty_tuple.type = splice_inst %.loc22_5.6 [template = %.loc22_5.7 (constants.%.fac)]
// CHECK:STDOUT:     %d.ref.loc23_3: ref %D = name_ref d, %d
// CHECK:STDOUT:     %d.ref.loc23_13: ref %D = name_ref d, %d
// CHECK:STDOUT:     %c.ref.loc23: %D.elem.b13 = name_ref c, @D.%field_decl.loc10 [concrete = @D.%field_decl.loc10]
// CHECK:STDOUT:     %.loc23_14: ref %C = class_element_access %d.ref.loc23_13, element1
// CHECK:STDOUT:     %n.ref: %C.elem = name_ref n, @C.%field_decl [concrete = @C.%field_decl]
// CHECK:STDOUT:     %.loc23_16.1: ref %i32 = class_element_access %.loc23_14, element0
// CHECK:STDOUT:     %x.ref.loc23: @Assign.%T.loc20_21.1 (%T.d9fe7a.1) = name_ref x, %x
// CHECK:STDOUT:     %C.ref.loc23: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %.loc23_27.1: %C = splice_block %.loc23_27.2 [template = %.loc23_27.4 (constants.%.adf35d.2)] {
// CHECK:STDOUT:       %.loc23_5.2: ref %D = assign_storage %d.ref.loc23_3
// CHECK:STDOUT:       %.loc23_27.2: %C = splice_inst %.loc23_27.3 [template = %.loc23_27.4 (constants.%.adf35d.2)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc23_31.1: %struct_type.n.c.269 = struct_literal (%.loc23_16.1, %.loc23_27.1)
// CHECK:STDOUT:     %.loc23_16.2: %i32 = acquire_value %.loc23_16.1
// CHECK:STDOUT:     %impl.elem0: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:     %bound_method.loc23_16.1: <bound method> = bound_method %.loc23_16.2, %impl.elem0
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc23_16.2: <bound method> = bound_method %.loc23_16.2, %specific_fn
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc23_16.2(%.loc23_16.2)
// CHECK:STDOUT:     %.loc23_31.2: ref %i32 = class_element_access %.loc23_5.2, element0
// CHECK:STDOUT:     %.loc23_31.3: init %i32 to %.loc23_31.2 = in_place_init %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:     %.loc23_31.4: %C = splice_inst %.loc23_31.7 [template = %.loc23_31.8 (constants.%.6da)]
// CHECK:STDOUT:     %.loc23_31.5: init %D to %.loc23_5.2 = class_init (%.loc23_31.3, %.loc23_31.4)
// CHECK:STDOUT:     %.loc23_5.1: init %D = converted %.loc23_31.1, %.loc23_31.5
// CHECK:STDOUT:     assign %.loc23_5.2, %.loc23_5.1
// CHECK:STDOUT:     finish_assign %d.ref.loc23_3, %.loc23_5.2
// CHECK:STDOUT:     %.loc23_31.6: %empty_tuple.type = splice_inst %.loc23_31.9 [template = %.loc23_31.10 (constants.%.672)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc22_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc22_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.3(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc22_3.3(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23(%self.param: ref %D) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc23(%self.param: ref %D) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Assign(constants.%T.d9fe7a.1) {
// CHECK:STDOUT:   %T.patt.loc20_21.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc20_21.1 => constants.%T.d9fe7a.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e6836e.2
// CHECK:STDOUT:   %x.param_patt.loc20_30.2 => constants.%x.param_patt.488
// CHECK:STDOUT:   %x.patt.loc20_30.2 => constants.%x.patt.c5e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Assign(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc20_21.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc20_21.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %x.param_patt.loc20_30.2 => constants.%x.param_patt.051
// CHECK:STDOUT:   %x.patt.loc20_30.2 => constants.%x.patt.0f7
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc22_9.3 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc22_9.4 => <not constant>
// CHECK:STDOUT:   %.loc22_5.4 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc22_5.5 => <not constant>
// CHECK:STDOUT:   %.loc22_5.6 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc22_5.7 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc23_27.3 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc23_27.4 => <not constant>
// CHECK:STDOUT:   %.loc23_31.7 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc23_31.8 => <not constant>
// CHECK:STDOUT:   %.loc23_31.9 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc23_31.10 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
