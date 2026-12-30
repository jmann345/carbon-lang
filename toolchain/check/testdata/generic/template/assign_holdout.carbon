// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/assign_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/assign_holdout.carbon

// --- non_dependent_struct_literal_two_specifics.carbon
library "[[@TEST_NAME]]";

class Part {
  var n: i32;
  fn Make(n: i32) -> Self { return {.n = n}; }
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n}; }
  }
}

class HolderA { var p: {.a: Part, .b: Part}; var pad: i32; }
class HolderB { var pad: i32; var p: {.a: Part, .b: Part}; }

//@dump-sem-ir-begin
fn SetP[template T: type](ref t: T) {
  t.p = {.a = Part.Make(1), .b = Part.Make(2)};
}
//@dump-sem-ir-end

fn Use(ref a: HolderA, ref b: HolderB) {
  SetP(ref a);
  SetP(ref b);
}

// --- fail_deleted_with_non_dependent_initializer.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct D {
  D(const D&);
  D(D&&);
  auto operator=(const D&) -> D& = delete;
  auto operator=(D&&) -> D& = delete;
  ~D();
  static auto Make() -> D;
};
''';

class Holder {
  var pad: i32;
  var d: Cpp.D;
}

fn SetD[template T: type](ref t: T) {
  t.d = Cpp.D.Make();
}

fn UseConcrete(ref h: Holder) {
  // CHECK:STDERR:        ╭─┤ fail_deleted_with_non_dependent_initializer.carbon:[[@LINE+32]]:7
  // CHECK:STDERR:        │   auto operator=(const D&) -> D& = delete;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function has been explicitly deleted [CppInteropParseNote]
  // CHECK:STDERR:        │   auto operator=(D&&) -> D& = delete;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function has been explicitly deleted [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   h.d = Cpp.D.Make();
  // CHECK:STDERR:        ·       ┳
  // CHECK:STDERR:        ·       ┗━━┫ error: overload resolution selected deleted operator '='
  // CHECK:STDERR:        ·          ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_deleted_with_non_dependent_initializer.carbon:[[@LINE-18]]:7
  // CHECK:STDERR:        │   auto operator=(const D&) -> D& = delete;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function has been explicitly deleted [CppInteropParseNote]
  // CHECK:STDERR:        │   auto operator=(D&&) -> D& = delete;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function has been explicitly deleted [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   t.d = Cpp.D.Make();
  // CHECK:STDERR:        ·       ┳
  // CHECK:STDERR:        ·       ┗━━┫ error: overload resolution selected deleted operator '='
  // CHECK:STDERR:        ·          ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   SetD(ref h);
  // CHECK:STDERR:        ·   ──┬─
  // CHECK:STDERR:        ·     ╰──┤ in monomorphization of `SetD(Holder)` here [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  h.d = Cpp.D.Make();
}

fn UseTemplate(ref h: Holder) {
  SetD(ref h);
}

// CHECK:STDOUT: --- non_dependent_struct_literal_two_specifics.carbon = $non_dependent_struct_literal_two_specifics
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Part: type = class_type @Part [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %Part.Make.type: type = fn_type @Part.Make [concrete]
// CHECK:STDOUT:   %Part.Make: %Part.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %HolderA: type = class_type @HolderA [concrete]
// CHECK:STDOUT:   %struct_type.a.b.86b: type = struct_type {.a: %Part, .b: %Part} [concrete]
// CHECK:STDOUT:   %HolderA.elem.102: type = unbound_element_type %HolderA, %struct_type.a.b.86b [concrete]
// CHECK:STDOUT:   %struct_type.p.pad.4d0: type = struct_type {.p: %struct_type.a.b.86b, .pad: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.904: <witness> = complete_type_witness %struct_type.p.pad.4d0 [concrete]
// CHECK:STDOUT:   %HolderB: type = class_type @HolderB [concrete]
// CHECK:STDOUT:   %HolderB.elem.32d: type = unbound_element_type %HolderB, %struct_type.a.b.86b [concrete]
// CHECK:STDOUT:   %struct_type.pad.p.064: type = struct_type {.pad: %i32, .p: %struct_type.a.b.86b} [concrete]
// CHECK:STDOUT:   %complete_type.123: <witness> = complete_type_witness %struct_type.pad.p.064 [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %T.patt.f66dc0.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9fe7a.2: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e6836e.1: type = pattern_type %T.d9fe7a.2 [template]
// CHECK:STDOUT:   %t.param_patt.7a7: %pattern_type.e6836e.1 = ref_param_pattern [template]
// CHECK:STDOUT:   %t.patt.275: %pattern_type.e6836e.1 = wrapper_binding_pattern t, %t.param_patt.7a7 [template]
// CHECK:STDOUT:   %SetP.type: type = fn_type @SetP [concrete]
// CHECK:STDOUT:   %SetP: %SetP.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.4b7: <witness> = require_complete_type %T.d9fe7a.2 [template]
// CHECK:STDOUT:   %.b75: type = type_of_inst @SetP.%p [template]
// CHECK:STDOUT:   %.60a: %.b75 = splice_inst @SetP.%p [template]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.7df: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %.a73: type = type_of_inst @SetP.%.loc16_7.5 [template]
// CHECK:STDOUT:   %.96e: %.a73 = splice_inst @SetP.%.loc16_7.5 [template]
// CHECK:STDOUT:   %require_complete.cda: <witness> = require_complete_type %.a73 [template]
// CHECK:STDOUT:   %.eab: %.a73 = splice_inst @SetP.%.loc16_7.8 [template]
// CHECK:STDOUT:   %.dec: %empty_tuple.type = splice_inst @SetP.%.loc16_7.10 [template]
// CHECK:STDOUT:   %pattern_type.8cd: type = pattern_type %HolderA [concrete]
// CHECK:STDOUT:   %pattern_type.092: type = pattern_type %HolderB [concrete]
// CHECK:STDOUT:   %t.param_patt.116: %pattern_type.8cd = ref_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.1d6: %pattern_type.8cd = wrapper_binding_pattern t, %t.param_patt.116 [concrete]
// CHECK:STDOUT:   %t.param_patt.f9b: %pattern_type.092 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.722: %pattern_type.092 = wrapper_binding_pattern t, %t.param_patt.f9b [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.a5e: ref %struct_type.a.b.86b = splice_block %.7a0 {
// CHECK:STDOUT:       %.67b: ref %HolderA = specific_inst @SetP.%t.ref, @SetP(%HolderA)
// CHECK:STDOUT:       %p.ref.f4f: %HolderA.elem.102 = name_ref p, @HolderA.%field_decl.loc11_22 [concrete = @HolderA.%field_decl.loc11_22]
// CHECK:STDOUT:       %.7a0: ref %struct_type.a.b.86b = class_element_access %.67b, element0
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.cd9: ref %Part = splice_block %.6a7 {
// CHECK:STDOUT:       %.1a7: ref %struct_type.a.b.86b = assign_storage %.a5e
// CHECK:STDOUT:       %.6a7: ref %Part = struct_access %.1a7, element0
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.struct_access.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.3e8: ref %Part = struct_access %.1a7, element1
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.b9a: ref %struct_type.a.b.86b = splice_block %.a5e {
// CHECK:STDOUT:       %.97f: init %struct_type.a.b.86b to %.1a7 = struct_init (@SetP.%Part.Make.call.loc16_26, @SetP.%Part.Make.call.loc16_45)
// CHECK:STDOUT:       %.a7e: init %struct_type.a.b.86b = converted @SetP.%.loc16_46, %.97f
// CHECK:STDOUT:       assign %.1a7, %.a7e
// CHECK:STDOUT:       finish_assign %.a5e, %.1a7
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type.2c6: <witness> = complete_type_witness %struct_type.a.b.86b [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.298: ref %struct_type.a.b.86b = splice_block %.b9a {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.87f: ref %struct_type.a.b.86b = splice_block %.af0 {
// CHECK:STDOUT:       %.f3a: ref %HolderB = specific_inst @SetP.%t.ref, @SetP(%HolderB)
// CHECK:STDOUT:       %p.ref.77b: %HolderB.elem.32d = name_ref p, @HolderB.%field_decl.loc12_36 [concrete = @HolderB.%field_decl.loc12_36]
// CHECK:STDOUT:       %.af0: ref %struct_type.a.b.86b = class_element_access %.f3a, element1
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.bf4: ref %Part = splice_block %.29c {
// CHECK:STDOUT:       %.261: ref %struct_type.a.b.86b = assign_storage %.87f
// CHECK:STDOUT:       %.29c: ref %Part = struct_access %.261, element0
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.struct_access.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.434: ref %Part = struct_access %.261, element1
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.870: ref %struct_type.a.b.86b = splice_block %.87f {
// CHECK:STDOUT:       %.403: init %struct_type.a.b.86b to %.261 = struct_init (@SetP.%Part.Make.call.loc16_26, @SetP.%Part.Make.call.loc16_45)
// CHECK:STDOUT:       %.69c: init %struct_type.a.b.86b = converted @SetP.%.loc16_46, %.403
// CHECK:STDOUT:       assign %.261, %.69c
// CHECK:STDOUT:       finish_assign %.87f, %.261
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.bc9: ref %struct_type.a.b.86b = splice_block %.870 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.10: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %SetP.decl: %SetP.type = fn_decl @SetP [concrete = constants.%SetP] {
// CHECK:STDOUT:     %T.patt.loc15_19.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc15_19.2 (constants.%T.patt.f66dc0.2)]
// CHECK:STDOUT:     %t.param_patt.loc15_32.1: @SetP.%pattern_type (%pattern_type.e6836e.1) = ref_param_pattern [template = %t.param_patt.loc15_32.2 (constants.%t.param_patt.7a7)]
// CHECK:STDOUT:     %t.patt.loc15_32.1: @SetP.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern t, %t.param_patt.loc15_32.1 [template = %t.patt.loc15_32.2 (constants.%t.patt.275)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc15_21.1: type = splice_block %.loc15_21.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc15_21.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc15_19.2: type = symbolic_binding T, 0, template [template = %T.loc15_19.1 (constants.%T.d9fe7a.2)]
// CHECK:STDOUT:     %t.param: ref @SetP.%T.loc15_19.1 (%T.d9fe7a.2) = ref_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc15_19.2 [template = %T.loc15_19.1 (constants.%T.d9fe7a.2)]
// CHECK:STDOUT:     %t: ref @SetP.%T.loc15_19.1 (%T.d9fe7a.2) = wrapper_binding t, %t.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @SetP(%T.loc15_19.2: type) {
// CHECK:STDOUT:   %T.patt.loc15_19.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc15_19.2 (constants.%T.patt.f66dc0.2)]
// CHECK:STDOUT:   %T.loc15_19.1: type = symbolic_binding T, 0, template [template = %T.loc15_19.1 (constants.%T.d9fe7a.2)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc15_19.1 [template = %pattern_type (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %t.param_patt.loc15_32.2: @SetP.%pattern_type (%pattern_type.e6836e.1) = ref_param_pattern [template = %t.param_patt.loc15_32.2 (constants.%t.param_patt.7a7)]
// CHECK:STDOUT:   %t.patt.loc15_32.2: @SetP.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern t, %t.param_patt.loc15_32.2 [template = %t.patt.loc15_32.2 (constants.%t.patt.275)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc15: <witness> = require_complete_type %T.loc15_19.1 [template = %require_complete.loc15 (constants.%require_complete.4b7)]
// CHECK:STDOUT:   %p: <instruction> = access_member_action %t.ref, p [template]
// CHECK:STDOUT:   %.loc16_4.3: type = type_of_inst %p [template = %.loc16_4.3 (constants.%.b75)]
// CHECK:STDOUT:   %.loc16_4.4: @SetP.%.loc16_4.3 (%.b75) = splice_inst %p [template = %.loc16_4.4 (constants.%.60a)]
// CHECK:STDOUT:   %.loc16_26.2: <instruction> = temporary_storage_action constants.%Part [template]
// CHECK:STDOUT:   %.loc16_45.2: <instruction> = temporary_storage_action constants.%Part [template]
// CHECK:STDOUT:   %.loc16_7.5: <instruction> = assign_action %.loc16_4.2, %.loc16_46 [template]
// CHECK:STDOUT:   %.loc16_7.6: type = type_of_inst %.loc16_7.5 [template = %.loc16_7.6 (constants.%.a73)]
// CHECK:STDOUT:   %.loc16_7.7: @SetP.%.loc16_7.6 (%.a73) = splice_inst %.loc16_7.5 [template = %.loc16_7.7 (constants.%.96e)]
// CHECK:STDOUT:   %require_complete.loc16: <witness> = require_complete_type %.loc16_7.6 [template = %require_complete.loc16 (constants.%require_complete.cda)]
// CHECK:STDOUT:   %.loc16_7.8: <instruction> = convert_to_category_action %.loc16_7.2, discarded [template]
// CHECK:STDOUT:   %.loc16_7.9: @SetP.%.loc16_7.6 (%.a73) = splice_inst %.loc16_7.8 [template = %.loc16_7.9 (constants.%.eab)]
// CHECK:STDOUT:   %.loc16_7.10: <instruction> = destroy_temporaries_action (%.loc16_7.8, %p), invalid [template]
// CHECK:STDOUT:   %.loc16_7.11: %empty_tuple.type = splice_inst %.loc16_7.10 [template = %.loc16_7.11 (constants.%.dec)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: ref @SetP.%T.loc15_19.1 (%T.d9fe7a.2)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %t.ref: ref @SetP.%T.loc15_19.1 (%T.d9fe7a.2) = name_ref t, %t
// CHECK:STDOUT:     %.loc16_4.1: type = type_of_inst %p [template = %.loc16_4.3 (constants.%.b75)]
// CHECK:STDOUT:     %.loc16_4.2: @SetP.%.loc16_4.3 (%.b75) = splice_inst %p [template = %.loc16_4.4 (constants.%.60a)]
// CHECK:STDOUT:     %Part.ref.loc16_15: type = name_ref Part, file.%Part.decl [concrete = constants.%Part]
// CHECK:STDOUT:     %Make.ref.loc16_19: %Part.Make.type = name_ref Make, @Part.%Part.Make.decl [concrete = constants.%Part.Make]
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %.loc16_26.1: ref %Part = splice_inst %.loc16_26.2
// CHECK:STDOUT:     %impl.elem0.loc16_25: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:     %bound_method.loc16_25.1: <bound method> = bound_method %int_1, %impl.elem0.loc16_25 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:     %specific_fn.loc16_25: <specific function> = specific_function %impl.elem0.loc16_25, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc16_25.2: <bound method> = bound_method %int_1, %specific_fn.loc16_25 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_25: init %i32 = call %bound_method.loc16_25.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:     %.loc16_25.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_25 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:     %.loc16_25.2: %i32 = converted %int_1, %.loc16_25.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:     %Part.Make.call.loc16_26: init %Part to %.loc16_26.1 = call %Make.ref.loc16_19(%.loc16_25.2)
// CHECK:STDOUT:     %Part.ref.loc16_34: type = name_ref Part, file.%Part.decl [concrete = constants.%Part]
// CHECK:STDOUT:     %Make.ref.loc16_38: %Part.Make.type = name_ref Make, @Part.%Part.Make.decl [concrete = constants.%Part.Make]
// CHECK:STDOUT:     %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:     %.loc16_45.1: ref %Part = splice_inst %.loc16_45.2
// CHECK:STDOUT:     %impl.elem0.loc16_44: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:     %bound_method.loc16_44.1: <bound method> = bound_method %int_2, %impl.elem0.loc16_44 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f]
// CHECK:STDOUT:     %specific_fn.loc16_44: <specific function> = specific_function %impl.elem0.loc16_44, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc16_44.2: <bound method> = bound_method %int_2, %specific_fn.loc16_44 [concrete = constants.%bound_method.7df]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_44: init %i32 = call %bound_method.loc16_44.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:     %.loc16_44.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_44 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:     %.loc16_44.2: %i32 = converted %int_2, %.loc16_44.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:     %Part.Make.call.loc16_45: init %Part to %.loc16_45.1 = call %Make.ref.loc16_38(%.loc16_44.2)
// CHECK:STDOUT:     %.loc16_46: %struct_type.a.b.86b = struct_literal (%Part.Make.call.loc16_26, %Part.Make.call.loc16_45)
// CHECK:STDOUT:     %.loc16_7.1: type = type_of_inst %.loc16_7.5 [template = %.loc16_7.6 (constants.%.a73)]
// CHECK:STDOUT:     %.loc16_7.2: @SetP.%.loc16_7.6 (%.a73) = splice_inst %.loc16_7.5 [template = %.loc16_7.7 (constants.%.96e)]
// CHECK:STDOUT:     %.loc16_7.3: @SetP.%.loc16_7.6 (%.a73) = splice_inst %.loc16_7.8 [template = %.loc16_7.9 (constants.%.eab)]
// CHECK:STDOUT:     %.loc16_7.4: %empty_tuple.type = splice_inst %.loc16_7.10 [template = %.loc16_7.11 (constants.%.dec)]
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_4.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc16_4.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_4.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc16_4.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_4.3(%self.param: ref %Part) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc16_4.3(%self.param: ref %Part) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_4.4(%self.param: ref %struct_type.a.b.86b) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc16_4.4(%self.param: ref %struct_type.a.b.86b) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SetP(constants.%T.d9fe7a.2) {
// CHECK:STDOUT:   %T.patt.loc15_19.2 => constants.%T.patt.f66dc0.2
// CHECK:STDOUT:   %T.loc15_19.1 => constants.%T.d9fe7a.2
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %t.param_patt.loc15_32.2 => constants.%t.param_patt.7a7
// CHECK:STDOUT:   %t.patt.loc15_32.2 => constants.%t.patt.275
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SetP(constants.%HolderA) {
// CHECK:STDOUT:   %T.patt.loc15_19.2 => constants.%T.patt.f66dc0.2
// CHECK:STDOUT:   %T.loc15_19.1 => constants.%HolderA
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.8cd
// CHECK:STDOUT:   %t.param_patt.loc15_32.2 => constants.%t.param_patt.116
// CHECK:STDOUT:   %t.patt.loc15_32.2 => constants.%t.patt.1d6
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc15 => constants.%complete_type.904
// CHECK:STDOUT:   %p => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc16_4.3 => constants.%struct_type.a.b.86b
// CHECK:STDOUT:   %.loc16_4.4 => <not constant>
// CHECK:STDOUT:   %.loc16_26.2 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc16_45.2 => constants.%inst.struct_access.426619.1
// CHECK:STDOUT:   %.loc16_7.5 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc16_7.6 => constants.%struct_type.a.b.86b
// CHECK:STDOUT:   %.loc16_7.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc16 => constants.%complete_type.2c6
// CHECK:STDOUT:   %.loc16_7.8 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc16_7.9 => <not constant>
// CHECK:STDOUT:   %.loc16_7.10 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc16_7.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SetP(constants.%HolderB) {
// CHECK:STDOUT:   %T.patt.loc15_19.2 => constants.%T.patt.f66dc0.2
// CHECK:STDOUT:   %T.loc15_19.1 => constants.%HolderB
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.092
// CHECK:STDOUT:   %t.param_patt.loc15_32.2 => constants.%t.param_patt.f9b
// CHECK:STDOUT:   %t.patt.loc15_32.2 => constants.%t.patt.722
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc15 => constants.%complete_type.123
// CHECK:STDOUT:   %p => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc16_4.3 => constants.%struct_type.a.b.86b
// CHECK:STDOUT:   %.loc16_4.4 => <not constant>
// CHECK:STDOUT:   %.loc16_26.2 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc16_45.2 => constants.%inst.struct_access.426619.2
// CHECK:STDOUT:   %.loc16_7.5 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc16_7.6 => constants.%struct_type.a.b.86b
// CHECK:STDOUT:   %.loc16_7.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc16 => constants.%complete_type.2c6
// CHECK:STDOUT:   %.loc16_7.8 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc16_7.9 => <not constant>
// CHECK:STDOUT:   %.loc16_7.10 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc16_7.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
