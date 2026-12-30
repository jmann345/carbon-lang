// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/named_constraint/template_constraint_compound_access.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/named_constraint/template_constraint_compound_access.carbon

// Compound member access through a `template constraint` requirement
// (`x.(HasGet.Get)`) binds the base type's OWN member after the structural
// check; there is no witness table (fork decision F-010 / SC-1,
// fork/structural/plan.md D-SC-4, §1.B.3).

// --- compound.carbon
library "[[@TEST_NAME]]";

template constraint HasGet {
  fn Get(self) -> i32;
}

class C {
  fn Get(unused self) -> i32 { return 1; }
}

//@dump-sem-ir-begin
fn F[template T: HasGet](x: T) -> i32 { return x.(HasGet.Get)(); }

fn Test(c: C) -> i32 { return F(c); }
//@dump-sem-ir-end

// --- fail_compound_unsatisfied.carbon
library "[[@TEST_NAME]]";

// The binding itself is unconstrained, so the compound access is what checks
// the base type against `HasGet`.
template constraint HasGet {
  fn Get(self) -> i32;
}

class D {
  // CHECK:STDERR:        ╭─┤ fail_compound_unsatisfied.carbon:[[@LINE+6]]:12
  // CHECK:STDERR: ->     │   fn Other(self) -> i32 { return 0; }
  // CHECK:STDERR:        ·            ━━┳━
  // CHECK:STDERR:        ·              ┗━━┫ warning: binding `self` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Other(self) -> i32 { return 0; }
}

// CHECK:STDERR:        ╭─┤ fail_compound_unsatisfied.carbon:[[@LINE+21]]:46
// CHECK:STDERR:        │   fn Get(self) -> i32;
// CHECK:STDERR:        ·      ─┬─
// CHECK:STDERR:        ·       ╰──┤ requirement declared here [StructuralRequirementHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn F[template T: type](x: T) -> i32 { return x.(HasGet.Get)(); }
// CHECK:STDERR:        ·                                              ┳━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                              ┗━━┫ error: cannot convert type `D`
// CHECK:STDERR:        ·                                              │  ┃        into type implementing
// CHECK:STDERR:        ·                                              │  ┃        `HasGet`
// CHECK:STDERR:        ·                                              │  ┃        [ConversionFailureTypeToFacet]
// CHECK:STDERR:        ·                                              ╰────┤ type `D` has no member named
// CHECK:STDERR:        ·                                                   │ `Get` required by template
// CHECK:STDERR:        ·                                                   │ constraint `HasGet`
// CHECK:STDERR:        ·                                                   │ [StructuralMemberMissing]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   return F(d);
// CHECK:STDERR:        ·          ┬
// CHECK:STDERR:        ·          ╰──┤ in monomorphization of `F(D)` here [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F[template T: type](x: T) -> i32 { return x.(HasGet.Get)(); }

fn Test(d: D) -> i32 {
  return F(d);
}

// --- assoc_fn_compound.carbon
library "[[@TEST_NAME]]";

// An associated-function requirement through compound access: the base itself,
// a type or a facet, is converted to the constraint, as for an interface's
// non-instance member (fill round 2, review finding MAJOR-1).
template constraint HasMake {
  fn Make() -> Self;
}

class C {
  fn Make() -> C { return {}; }
}

//@dump-sem-ir-begin
fn ViaT(template T: HasMake) -> T { return T.(HasMake.Make)(); }

fn ViaType() -> C { return C.(HasMake.Make)(); }

fn ViaFacet() -> C { return (C as HasMake).(HasMake.Make)(); }

fn Test() -> C { return ViaT(C); }
//@dump-sem-ir-end

// --- fail_assoc_fn_compound_unsatisfied.carbon
library "[[@TEST_NAME]]";

// The negative of `assoc_fn_compound`: the type base `D` is converted to the
// constraint and fails, with `ConversionFailureTypeToFacet`,
// `StructuralMemberMissing` and `StructuralRequirementHere` at the compound
// access (fill round 2, review finding MAJOR-1; comment added at fill round 3,
// review finding F9).
template constraint HasMake {
  fn Make() -> Self;
}

class D {}

fn Test() -> D {
  // CHECK:STDERR:        ╭─┤ fail_assoc_fn_compound_unsatisfied.carbon:[[@LINE+14]]:10
  // CHECK:STDERR:        │   fn Make() -> Self;
  // CHECK:STDERR:        ·      ──┬─
  // CHECK:STDERR:        ·        ╰──┤ requirement declared here [StructuralRequirementHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return D.(HasMake.Make)();
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot convert type `D` into type implementing `HasMake`
  // CHECK:STDERR:        ·          │  ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ·          ╰────┤ type `D` has no member named `Make` required by template
  // CHECK:STDERR:        ·               │ constraint `HasMake`
  // CHECK:STDERR:        ·               │ [StructuralMemberMissing]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return D.(HasMake.Make)();
}

// --- checked_generic_name.carbon
library "[[@TEST_NAME]]";

// A requirement named through its facet type is a value of the concrete
// `StructuralRequirementType` (D-SC-20 as amended at fill round 5; until then
// its `Self` was `.Self` of the constraint's facet type): naming it in a
// checked generic attaches nothing to that generic's eval block, and in a
// non-generic function the compound access is not template-dependent (fill
// round 1, fix 2; fill round 2, review findings F3 / F4). `G` names it as the
// member of a compound access, since naming it as a statement is a value use
// (fill round 4, review finding BLOCKER-1; requirement-call
// `fail_requirement_as_value`).
template constraint HasGet {
  fn Get(self) -> i32;
}

class C {
  fn Get(unused self) -> i32 { return 1; }
}

//@dump-sem-ir-begin
fn G[T: type](unused x: T, c: C) -> i32 { return c.(HasGet.Get)(); }

fn Test(c: C) -> i32 {
  return G(c, c) + c.(HasGet.Get)();
}
//@dump-sem-ir-end


// --- requirement_typeof.carbon
library "[[@TEST_NAME]]";

// `typeof` of a requirement named with no self type is a concrete type with no
// values (D-SC-20 as amended at fill round 5, review 1 finding BLOCKER-2 and
// review 2 finding BLOCKER-1), as upstream's `typeof(I.F)` is the concrete
// `AssociatedEntityType`: it can be used as a type, including in a pointer, a
// field, an impl's self type and a generic argument, and through a generic
// constraint it depends on the constraint's arguments. Its value uses are
// requirement-call `fail_requirement_typeof_value`; lowering is
// lower/testdata/template/template_constraint.carbon, `requirement_typeof`.
template constraint HasN {
  fn N() -> i32;
}

template constraint Has(X: type) {
  fn N() -> X;
}

interface Z {
  fn F() -> i32;
}

//@dump-sem-ir-begin
fn TypeOnly(unused T: type) -> i32 { return 1; }

fn Pointer(unused p: typeof(HasN.N)*) {}

class W {
  var f: typeof(HasN.N);
}

impl typeof(HasN.N) as Z {
  fn F() -> i32 { return 9; }
}

fn Generic[T: type](unused x: T, unused p: typeof(Has(T).N)*) {}

fn Run() -> i32 {
  return TypeOnly(typeof(HasN.N)) + typeof(HasN.N).(Z.F)();
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- compound.carbon = $compound
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasGet.type: type = facet_type <@HasGet> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.98b: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %C.Get.type: type = fn_type @C.Get [concrete]
// CHECK:STDOUT:   %C.Get: %C.Get.type = struct_value () [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.38c: type = pattern_type %HasGet.type [concrete]
// CHECK:STDOUT:   %T.patt.eeb: %pattern_type.38c = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.a41: %HasGet.type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %T.as_type.74b: type = facet_access_type %T.a41 [template]
// CHECK:STDOUT:   %pattern_type.5ea965.2: type = pattern_type %T.as_type.74b [template]
// CHECK:STDOUT:   %x.param_patt.ac1: %pattern_type.5ea965.2 = value_param_pattern [template]
// CHECK:STDOUT:   %x.patt.9fd: %pattern_type.5ea965.2 = wrapper_binding_pattern x, %x.param_patt.ac1 [template]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.6bf: <witness> = require_complete_type %T.as_type.74b [template]
// CHECK:STDOUT:   %HasGet.WithSelf.Get.requirement.type: type = structural_requirement_type @HasGet.WithSelf.Get [concrete]
// CHECK:STDOUT:   %HasGet.WithSelf.Get.requirement: %HasGet.WithSelf.Get.requirement.type = struct_value () [concrete]
// CHECK:STDOUT:   %.8cb: type = type_of_inst @F.%.loc12_49.3 [template]
// CHECK:STDOUT:   %.c23: %.8cb = splice_inst @F.%.loc12_49.3 [template]
// CHECK:STDOUT:   %.3a3: type = type_of_inst @F.%.loc12_63.3 [template]
// CHECK:STDOUT:   %.e29: %.3a3 = splice_inst @F.%.loc12_63.3 [template]
// CHECK:STDOUT:   %.25d: %i32 = splice_inst @F.%.loc12_64.3 [template]
// CHECK:STDOUT:   %.b34: %empty_tuple.type = splice_inst @F.%.loc12_64.5 [template]
// CHECK:STDOUT:   %c.param_patt: %pattern_type.98b = value_param_pattern [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.98b = wrapper_binding_pattern c, %c.param_patt [concrete]
// CHECK:STDOUT:   %Test.type: type = fn_type @Test [concrete]
// CHECK:STDOUT:   %Test: %Test.type = struct_value () [concrete]
// CHECK:STDOUT:   %HasGet.facet.de59a6.1: %HasGet.type = facet_value %C, () [concrete]
// CHECK:STDOUT:   %x.param_patt.0f9: %pattern_type.98b = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.953: %pattern_type.98b = wrapper_binding_pattern x, %x.param_patt.0f9 [concrete]
// CHECK:STDOUT:   %F.specific_fn: <specific function> = specific_function %F, @F(%HasGet.facet.de59a6.1) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.815: <bound method> = splice_block %C.Get.bound {
// CHECK:STDOUT:       %.b40: %C = specific_inst @F.%x.ref, @F(%HasGet.facet.de59a6.1)
// CHECK:STDOUT:       %HasGet.facet.de59a6.2: %HasGet.type = facet_value %C, () [concrete = %HasGet.facet.de59a6.1]
// CHECK:STDOUT:       %.75a: %HasGet.type = converted %C, %HasGet.facet.de59a6.2 [concrete = %HasGet.facet.de59a6.1]
// CHECK:STDOUT:       %Get.ref: %C.Get.type = name_ref Get, @C.%C.Get.decl [concrete = %C.Get]
// CHECK:STDOUT:       %C.Get.bound: <bound method> = bound_method %.b40, %Get.ref
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.call: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %C.Get.call: init %i32 = call %.815(%.b40)
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.d5d: init %i32 = splice_block %C.Get.call {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %T.patt.loc12_16.1: %pattern_type.38c = symbolic_binding_pattern T, 0, template [template = %T.patt.loc12_16.2 (constants.%T.patt.eeb)]
// CHECK:STDOUT:     %x.param_patt.loc12_27.1: @F.%pattern_type (%pattern_type.5ea965.2) = value_param_pattern [template = %x.param_patt.loc12_27.2 (constants.%x.param_patt.ac1)]
// CHECK:STDOUT:     %x.patt.loc12_27.1: @F.%pattern_type (%pattern_type.5ea965.2) = wrapper_binding_pattern x, %x.param_patt.loc12_27.1 [template = %x.patt.loc12_27.2 (constants.%x.patt.9fd)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc12_35: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %.loc12_18: type = splice_block %HasGet.ref.loc12_18 [concrete = constants.%HasGet.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %HasGet.ref.loc12_18: type = name_ref HasGet, file.%HasGet.decl [concrete = constants.%HasGet.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc12_16.2: %HasGet.type = symbolic_binding T, 0, template [template = %T.loc12_16.1 (constants.%T.a41)]
// CHECK:STDOUT:     %x.param: @F.%T.as_type.loc12_29.1 (%T.as_type.74b) = value_param call_param0
// CHECK:STDOUT:     %.loc12_29.1: type = splice_block %.loc12_29.2 [template = %T.as_type.loc12_29.1 (constants.%T.as_type.74b)] {
// CHECK:STDOUT:       %T.ref: %HasGet.type = name_ref T, %T.loc12_16.2 [template = %T.loc12_16.1 (constants.%T.a41)]
// CHECK:STDOUT:       %T.as_type.loc12_29.2: type = facet_access_type %T.ref [template = %T.as_type.loc12_29.1 (constants.%T.as_type.74b)]
// CHECK:STDOUT:       %.loc12_29.2: type = converted %T.ref, %T.as_type.loc12_29.2 [template = %T.as_type.loc12_29.1 (constants.%T.as_type.74b)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @F.%T.as_type.loc12_29.1 (%T.as_type.74b) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Test.decl: %Test.type = fn_decl @Test [concrete = constants.%Test] {
// CHECK:STDOUT:     %c.param_patt: %pattern_type.98b = value_param_pattern [concrete = constants.%c.param_patt]
// CHECK:STDOUT:     %c.patt: %pattern_type.98b = wrapper_binding_pattern c, %c.param_patt [concrete = constants.%c.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc14_18: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %c.param: %C = value_param call_param0
// CHECK:STDOUT:     %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %c: %C = wrapper_binding c, %c.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc12_16.2: %HasGet.type) {
// CHECK:STDOUT:   %T.patt.loc12_16.2: %pattern_type.38c = symbolic_binding_pattern T, 0, template [template = %T.patt.loc12_16.2 (constants.%T.patt.eeb)]
// CHECK:STDOUT:   %T.loc12_16.1: %HasGet.type = symbolic_binding T, 0, template [template = %T.loc12_16.1 (constants.%T.a41)]
// CHECK:STDOUT:   %T.as_type.loc12_29.1: type = facet_access_type %T.loc12_16.1 [template = %T.as_type.loc12_29.1 (constants.%T.as_type.74b)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.as_type.loc12_29.1 [template = %pattern_type (constants.%pattern_type.5ea965.2)]
// CHECK:STDOUT:   %x.param_patt.loc12_27.2: @F.%pattern_type (%pattern_type.5ea965.2) = value_param_pattern [template = %x.param_patt.loc12_27.2 (constants.%x.param_patt.ac1)]
// CHECK:STDOUT:   %x.patt.loc12_27.2: @F.%pattern_type (%pattern_type.5ea965.2) = wrapper_binding_pattern x, %x.param_patt.loc12_27.2 [template = %x.patt.loc12_27.2 (constants.%x.patt.9fd)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.as_type.loc12_29.1 [template = %require_complete (constants.%require_complete.6bf)]
// CHECK:STDOUT:   %.loc12_49.3: <instruction> = compound_member_access_action %x.ref, %Get.ref [template]
// CHECK:STDOUT:   %.loc12_49.4: type = type_of_inst %.loc12_49.3 [template = %.loc12_49.4 (constants.%.8cb)]
// CHECK:STDOUT:   %.loc12_49.5: @F.%.loc12_49.4 (%.8cb) = splice_inst %.loc12_49.3 [template = %.loc12_49.5 (constants.%.c23)]
// CHECK:STDOUT:   %.loc12_63.3: <instruction> = call_action (%.loc12_49.2), false [template]
// CHECK:STDOUT:   %.loc12_63.4: type = type_of_inst %.loc12_63.3 [template = %.loc12_63.4 (constants.%.3a3)]
// CHECK:STDOUT:   %.loc12_63.5: @F.%.loc12_63.4 (%.3a3) = splice_inst %.loc12_63.3 [template = %.loc12_63.5 (constants.%.e29)]
// CHECK:STDOUT:   %.loc12_64.3: <instruction> = convert_action %.loc12_63.2, constants.%i32, initializing [template]
// CHECK:STDOUT:   %.loc12_64.4: %i32 = splice_inst %.loc12_64.3 [template = %.loc12_64.4 (constants.%.25d)]
// CHECK:STDOUT:   %.loc12_64.5: <instruction> = destroy_temporaries_action (%.loc12_64.3, %.loc12_63.3, %.loc12_49.3), invalid [template]
// CHECK:STDOUT:   %.loc12_64.6: %empty_tuple.type = splice_inst %.loc12_64.5 [template = %.loc12_64.6 (constants.%.b34)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @F.%T.as_type.loc12_29.1 (%T.as_type.74b)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: @F.%T.as_type.loc12_29.1 (%T.as_type.74b) = name_ref x, %x
// CHECK:STDOUT:     %HasGet.ref.loc12_51: type = name_ref HasGet, file.%HasGet.decl [concrete = constants.%HasGet.type]
// CHECK:STDOUT:     %Get.ref: %HasGet.WithSelf.Get.requirement.type = name_ref Get, constants.%HasGet.WithSelf.Get.requirement [concrete = constants.%HasGet.WithSelf.Get.requirement]
// CHECK:STDOUT:     %.loc12_49.1: type = type_of_inst %.loc12_49.3 [template = %.loc12_49.4 (constants.%.8cb)]
// CHECK:STDOUT:     %.loc12_49.2: @F.%.loc12_49.4 (%.8cb) = splice_inst %.loc12_49.3 [template = %.loc12_49.5 (constants.%.c23)]
// CHECK:STDOUT:     %.loc12_63.1: type = type_of_inst %.loc12_63.3 [template = %.loc12_63.4 (constants.%.3a3)]
// CHECK:STDOUT:     %.loc12_63.2: @F.%.loc12_63.4 (%.3a3) = splice_inst %.loc12_63.3 [template = %.loc12_63.5 (constants.%.e29)]
// CHECK:STDOUT:     %.loc12_64.1: %i32 = splice_inst %.loc12_64.3 [template = %.loc12_64.4 (constants.%.25d)]
// CHECK:STDOUT:     %.loc12_64.2: %empty_tuple.type = splice_inst %.loc12_64.5 [template = %.loc12_64.6 (constants.%.b34)]
// CHECK:STDOUT:     return %.loc12_64.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test(%c.param: %C) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %F.type = name_ref F, file.%F.decl [concrete = constants.%F]
// CHECK:STDOUT:   %c.ref: %C = name_ref c, %c
// CHECK:STDOUT:   %HasGet.facet.loc14_34.1: %HasGet.type = facet_value constants.%C, () [concrete = constants.%HasGet.facet.de59a6.1]
// CHECK:STDOUT:   %.loc14_34.1: %HasGet.type = converted constants.%C, %HasGet.facet.loc14_34.1 [concrete = constants.%HasGet.facet.de59a6.1]
// CHECK:STDOUT:   %HasGet.facet.loc14_34.2: %HasGet.type = facet_value constants.%C, () [concrete = constants.%HasGet.facet.de59a6.1]
// CHECK:STDOUT:   %.loc14_34.2: %HasGet.type = converted constants.%C, %HasGet.facet.loc14_34.2 [concrete = constants.%HasGet.facet.de59a6.1]
// CHECK:STDOUT:   %F.specific_fn: <specific function> = specific_function %F.ref, @F(constants.%HasGet.facet.de59a6.1) [concrete = constants.%F.specific_fn]
// CHECK:STDOUT:   %F.call: init %i32 = call %F.specific_fn(%c.ref)
// CHECK:STDOUT:   return %F.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.a41) {
// CHECK:STDOUT:   %T.patt.loc12_16.2 => constants.%T.patt.eeb
// CHECK:STDOUT:   %T.loc12_16.1 => constants.%T.a41
// CHECK:STDOUT:   %T.as_type.loc12_29.1 => constants.%T.as_type.74b
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.5ea965.2
// CHECK:STDOUT:   %x.param_patt.loc12_27.2 => constants.%x.param_patt.ac1
// CHECK:STDOUT:   %x.patt.loc12_27.2 => constants.%x.patt.9fd
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%HasGet.facet.de59a6.1) {
// CHECK:STDOUT:   %T.patt.loc12_16.2 => constants.%T.patt.eeb
// CHECK:STDOUT:   %T.loc12_16.1 => constants.%HasGet.facet.de59a6.1
// CHECK:STDOUT:   %T.as_type.loc12_29.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.98b
// CHECK:STDOUT:   %x.param_patt.loc12_27.2 => constants.%x.param_patt.0f9
// CHECK:STDOUT:   %x.patt.loc12_27.2 => constants.%x.patt.953
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.357
// CHECK:STDOUT:   %.loc12_49.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc12_49.4 => <bound method>
// CHECK:STDOUT:   %.loc12_49.5 => <not constant>
// CHECK:STDOUT:   %.loc12_63.3 => constants.%inst.call
// CHECK:STDOUT:   %.loc12_63.4 => constants.%i32
// CHECK:STDOUT:   %.loc12_63.5 => <not constant>
// CHECK:STDOUT:   %.loc12_64.3 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc12_64.4 => <not constant>
// CHECK:STDOUT:   %.loc12_64.5 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc12_64.6 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- assoc_fn_compound.carbon = $assoc_fn_compound
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasMake.type: type = facet_type <@HasMake> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %.a44: Core.Form = init_form %C [concrete]
// CHECK:STDOUT:   %pattern_type.98b: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %return.param_patt.89a: %pattern_type.98b = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.e4a: %pattern_type.98b = return_slot_pattern %return.param_patt.89a, %C [concrete]
// CHECK:STDOUT:   %C.Make.type: type = fn_type @C.Make [concrete]
// CHECK:STDOUT:   %C.Make: %C.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.fdd: type = pattern_type %HasMake.type [concrete]
// CHECK:STDOUT:   %T.patt: %pattern_type.fdd = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T: %HasMake.type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %T.as_type: type = facet_access_type %T [template]
// CHECK:STDOUT:   %.41a0ca.2: Core.Form = init_form %T.as_type [template]
// CHECK:STDOUT:   %pattern_type.3b8e4e.2: type = pattern_type %T.as_type [template]
// CHECK:STDOUT:   %return.param_patt.07b8b9.2: %pattern_type.3b8e4e.2 = out_param_pattern [template]
// CHECK:STDOUT:   %return.patt.2b75bc.2: %pattern_type.3b8e4e.2 = return_slot_pattern %return.param_patt.07b8b9.2, %T.as_type [template]
// CHECK:STDOUT:   %ViaT.type: type = fn_type @ViaT [concrete]
// CHECK:STDOUT:   %ViaT: %ViaT.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.as_type [template]
// CHECK:STDOUT:   %HasMake.WithSelf.Make.requirement.type: type = structural_requirement_type @HasMake.WithSelf.Make [concrete]
// CHECK:STDOUT:   %HasMake.WithSelf.Make.requirement: %HasMake.WithSelf.Make.requirement.type = struct_value () [concrete]
// CHECK:STDOUT:   %.8cb: type = type_of_inst @ViaT.%.loc15_45.3 [template]
// CHECK:STDOUT:   %.c23: %.8cb = splice_inst @ViaT.%.loc15_45.3 [template]
// CHECK:STDOUT:   %.3a3: type = type_of_inst @ViaT.%.loc15_61.3 [template]
// CHECK:STDOUT:   %.e29: %.3a3 = splice_inst @ViaT.%.loc15_61.3 [template]
// CHECK:STDOUT:   %.e40: %T.as_type = splice_inst @ViaT.%.loc15_62.3 [template]
// CHECK:STDOUT:   %.120: %empty_tuple.type = splice_inst @ViaT.%.loc15_62.5 [template]
// CHECK:STDOUT:   %ViaType.type: type = fn_type @ViaType [concrete]
// CHECK:STDOUT:   %ViaType: %ViaType.type = struct_value () [concrete]
// CHECK:STDOUT:   %HasMake.facet: %HasMake.type = facet_value %C, () [concrete]
// CHECK:STDOUT:   %ViaFacet.type: type = fn_type @ViaFacet [concrete]
// CHECK:STDOUT:   %ViaFacet: %ViaFacet.type = struct_value () [concrete]
// CHECK:STDOUT:   %Test.type: type = fn_type @Test [concrete]
// CHECK:STDOUT:   %Test: %Test.type = struct_value () [concrete]
// CHECK:STDOUT:   %ViaT.specific_fn: <specific function> = specific_function %ViaT, @ViaT(%HasMake.facet) [concrete]
// CHECK:STDOUT:   %inst.name_ref: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Make.ref: %C.Make.type = name_ref Make, @C.%C.Make.decl [concrete = %C.Make]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.922: init %C = splice_block %C.Make.call {
// CHECK:STDOUT:       %.b6d: ref %C = specific_inst @ViaT.%return.param, @ViaT(%HasMake.facet)
// CHECK:STDOUT:       %C.Make.call: init %C to %.b6d = call %C.Make()
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.2f2: init %C = splice_block %.922 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %ViaT.decl: %ViaT.type = fn_decl @ViaT [concrete = constants.%ViaT] {
// CHECK:STDOUT:     %T.patt.loc15_19.1: %pattern_type.fdd = symbolic_binding_pattern T, 0, template [template = %T.patt.loc15_19.2 (constants.%T.patt)]
// CHECK:STDOUT:     %return.param_patt.loc15_33.1: @ViaT.%pattern_type (%pattern_type.3b8e4e.2) = out_param_pattern [template = %return.param_patt.loc15_33.2 (constants.%return.param_patt.07b8b9.2)]
// CHECK:STDOUT:     %return.patt.loc15_30.1: @ViaT.%pattern_type (%pattern_type.3b8e4e.2) = return_slot_pattern %return.param_patt.loc15_33.1, %.loc15_33.2 [template = %return.patt.loc15_30.2 (constants.%return.patt.2b75bc.2)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref.loc15_33: %HasMake.type = name_ref T, %T.loc15_19.2 [template = %T.loc15_19.1 (constants.%T)]
// CHECK:STDOUT:     %T.as_type.loc15_33.2: type = facet_access_type %T.ref.loc15_33 [template = %T.as_type.loc15_33.1 (constants.%T.as_type)]
// CHECK:STDOUT:     %.loc15_33.2: type = converted %T.ref.loc15_33, %T.as_type.loc15_33.2 [template = %T.as_type.loc15_33.1 (constants.%T.as_type)]
// CHECK:STDOUT:     %.loc15_33.3: Core.Form = init_form %.loc15_33.2 [template = %.loc15_33.1 (constants.%.41a0ca.2)]
// CHECK:STDOUT:     %.loc15_21: type = splice_block %HasMake.ref.loc15_21 [concrete = constants.%HasMake.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %HasMake.ref.loc15_21: type = name_ref HasMake, file.%HasMake.decl [concrete = constants.%HasMake.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc15_19.2: %HasMake.type = symbolic_binding T, 0, template [template = %T.loc15_19.1 (constants.%T)]
// CHECK:STDOUT:     %return.param: ref @ViaT.%T.as_type.loc15_33.1 (%T.as_type) = out_param call_param0
// CHECK:STDOUT:     %return: ref @ViaT.%T.as_type.loc15_33.1 (%T.as_type) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ViaType.decl: %ViaType.type = fn_decl @ViaType [concrete = constants.%ViaType] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.98b = out_param_pattern [concrete = constants.%return.param_patt.89a]
// CHECK:STDOUT:     %return.patt: %pattern_type.98b = return_slot_pattern %return.param_patt, %C.ref.loc17_17 [concrete = constants.%return.patt.e4a]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %C.ref.loc17_17: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %.loc17_17.2: Core.Form = init_form %C.ref.loc17_17 [concrete = constants.%.a44]
// CHECK:STDOUT:     %return.param: ref %C = out_param call_param0
// CHECK:STDOUT:     %return: ref %C = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ViaFacet.decl: %ViaFacet.type = fn_decl @ViaFacet [concrete = constants.%ViaFacet] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.98b = out_param_pattern [concrete = constants.%return.param_patt.89a]
// CHECK:STDOUT:     %return.patt: %pattern_type.98b = return_slot_pattern %return.param_patt, %C.ref.loc19_18 [concrete = constants.%return.patt.e4a]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %C.ref.loc19_18: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %.loc19_18.2: Core.Form = init_form %C.ref.loc19_18 [concrete = constants.%.a44]
// CHECK:STDOUT:     %return.param: ref %C = out_param call_param0
// CHECK:STDOUT:     %return: ref %C = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Test.decl: %Test.type = fn_decl @Test [concrete = constants.%Test] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.98b = out_param_pattern [concrete = constants.%return.param_patt.89a]
// CHECK:STDOUT:     %return.patt: %pattern_type.98b = return_slot_pattern %return.param_patt, %C.ref.loc21_14 [concrete = constants.%return.patt.e4a]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %C.ref.loc21_14: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %.loc21_14.2: Core.Form = init_form %C.ref.loc21_14 [concrete = constants.%.a44]
// CHECK:STDOUT:     %return.param: ref %C = out_param call_param0
// CHECK:STDOUT:     %return: ref %C = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @ViaT(%T.loc15_19.2: %HasMake.type) {
// CHECK:STDOUT:   %T.patt.loc15_19.2: %pattern_type.fdd = symbolic_binding_pattern T, 0, template [template = %T.patt.loc15_19.2 (constants.%T.patt)]
// CHECK:STDOUT:   %T.loc15_19.1: %HasMake.type = symbolic_binding T, 0, template [template = %T.loc15_19.1 (constants.%T)]
// CHECK:STDOUT:   %T.as_type.loc15_33.1: type = facet_access_type %T.loc15_19.1 [template = %T.as_type.loc15_33.1 (constants.%T.as_type)]
// CHECK:STDOUT:   %.loc15_33.1: Core.Form = init_form %T.as_type.loc15_33.1 [template = %.loc15_33.1 (constants.%.41a0ca.2)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.as_type.loc15_33.1 [template = %pattern_type (constants.%pattern_type.3b8e4e.2)]
// CHECK:STDOUT:   %return.param_patt.loc15_33.2: @ViaT.%pattern_type (%pattern_type.3b8e4e.2) = out_param_pattern [template = %return.param_patt.loc15_33.2 (constants.%return.param_patt.07b8b9.2)]
// CHECK:STDOUT:   %return.patt.loc15_30.2: @ViaT.%pattern_type (%pattern_type.3b8e4e.2) = return_slot_pattern %return.param_patt.loc15_33.2, %T.as_type.loc15_33.1 [template = %return.patt.loc15_30.2 (constants.%return.patt.2b75bc.2)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.as_type.loc15_33.1 [template = %require_complete (constants.%require_complete)]
// CHECK:STDOUT:   %.loc15_45.3: <instruction> = compound_member_access_action %T.ref.loc15_44, %Make.ref [template]
// CHECK:STDOUT:   %.loc15_45.4: type = type_of_inst %.loc15_45.3 [template = %.loc15_45.4 (constants.%.8cb)]
// CHECK:STDOUT:   %.loc15_45.5: @ViaT.%.loc15_45.4 (%.8cb) = splice_inst %.loc15_45.3 [template = %.loc15_45.5 (constants.%.c23)]
// CHECK:STDOUT:   %.loc15_61.3: <instruction> = call_action (%.loc15_45.2), false [template]
// CHECK:STDOUT:   %.loc15_61.4: type = type_of_inst %.loc15_61.3 [template = %.loc15_61.4 (constants.%.3a3)]
// CHECK:STDOUT:   %.loc15_61.5: @ViaT.%.loc15_61.4 (%.3a3) = splice_inst %.loc15_61.3 [template = %.loc15_61.5 (constants.%.e29)]
// CHECK:STDOUT:   %.loc15_62.3: <instruction> = initialize_action %.loc15_61.2, %T.as_type.loc15_33.1, %return.param, none, false [template]
// CHECK:STDOUT:   %.loc15_62.4: @ViaT.%T.as_type.loc15_33.1 (%T.as_type) = splice_inst %.loc15_62.3 [template = %.loc15_62.4 (constants.%.e40)]
// CHECK:STDOUT:   %.loc15_62.5: <instruction> = destroy_temporaries_action (%.loc15_62.3, %.loc15_61.3, %.loc15_45.3), invalid [template]
// CHECK:STDOUT:   %.loc15_62.6: %empty_tuple.type = splice_inst %.loc15_62.5 [template = %.loc15_62.6 (constants.%.120)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() -> out %return.param: @ViaT.%T.as_type.loc15_33.1 (%T.as_type) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %T.ref.loc15_44: %HasMake.type = name_ref T, %T.loc15_19.2 [template = %T.loc15_19.1 (constants.%T)]
// CHECK:STDOUT:     %HasMake.ref.loc15_47: type = name_ref HasMake, file.%HasMake.decl [concrete = constants.%HasMake.type]
// CHECK:STDOUT:     %Make.ref: %HasMake.WithSelf.Make.requirement.type = name_ref Make, constants.%HasMake.WithSelf.Make.requirement [concrete = constants.%HasMake.WithSelf.Make.requirement]
// CHECK:STDOUT:     %.loc15_45.1: type = type_of_inst %.loc15_45.3 [template = %.loc15_45.4 (constants.%.8cb)]
// CHECK:STDOUT:     %.loc15_45.2: @ViaT.%.loc15_45.4 (%.8cb) = splice_inst %.loc15_45.3 [template = %.loc15_45.5 (constants.%.c23)]
// CHECK:STDOUT:     %.loc15_61.1: type = type_of_inst %.loc15_61.3 [template = %.loc15_61.4 (constants.%.3a3)]
// CHECK:STDOUT:     %.loc15_61.2: @ViaT.%.loc15_61.4 (%.3a3) = splice_inst %.loc15_61.3 [template = %.loc15_61.5 (constants.%.e29)]
// CHECK:STDOUT:     %.loc15_62.1: @ViaT.%T.as_type.loc15_33.1 (%T.as_type) = splice_inst %.loc15_62.3 [template = %.loc15_62.4 (constants.%.e40)]
// CHECK:STDOUT:     %.loc15_62.2: %empty_tuple.type = splice_inst %.loc15_62.5 [template = %.loc15_62.6 (constants.%.120)]
// CHECK:STDOUT:     return %.loc15_62.1 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @ViaType() -> out %return.param: %C {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %C.ref.loc17_28: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:   %HasMake.ref: type = name_ref HasMake, file.%HasMake.decl [concrete = constants.%HasMake.type]
// CHECK:STDOUT:   %Make.ref.loc17_38: %HasMake.WithSelf.Make.requirement.type = name_ref Make, constants.%HasMake.WithSelf.Make.requirement [concrete = constants.%HasMake.WithSelf.Make.requirement]
// CHECK:STDOUT:   %HasMake.facet: %HasMake.type = facet_value %C.ref.loc17_28, () [concrete = constants.%HasMake.facet]
// CHECK:STDOUT:   %.loc17_29: %HasMake.type = converted %C.ref.loc17_28, %HasMake.facet [concrete = constants.%HasMake.facet]
// CHECK:STDOUT:   %Make.ref.loc17_29: %C.Make.type = name_ref Make, @C.%C.Make.decl [concrete = constants.%C.Make]
// CHECK:STDOUT:   %.loc17_17.1: ref %C = splice_block %return.param {}
// CHECK:STDOUT:   %C.Make.call: init %C to %.loc17_17.1 = call %Make.ref.loc17_29()
// CHECK:STDOUT:   return %C.Make.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @ViaFacet() -> out %return.param: %C {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %C.ref.loc19_30: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:   %HasMake.ref.loc19_35: type = name_ref HasMake, file.%HasMake.decl [concrete = constants.%HasMake.type]
// CHECK:STDOUT:   %HasMake.facet: %HasMake.type = facet_value %C.ref.loc19_30, () [concrete = constants.%HasMake.facet]
// CHECK:STDOUT:   %.loc19_32: %HasMake.type = converted %C.ref.loc19_30, %HasMake.facet [concrete = constants.%HasMake.facet]
// CHECK:STDOUT:   %HasMake.ref.loc19_45: type = name_ref HasMake, file.%HasMake.decl [concrete = constants.%HasMake.type]
// CHECK:STDOUT:   %Make.ref.loc19_52: %HasMake.WithSelf.Make.requirement.type = name_ref Make, constants.%HasMake.WithSelf.Make.requirement [concrete = constants.%HasMake.WithSelf.Make.requirement]
// CHECK:STDOUT:   %Make.ref.loc19_43: %C.Make.type = name_ref Make, @C.%C.Make.decl [concrete = constants.%C.Make]
// CHECK:STDOUT:   %.loc19_18.1: ref %C = splice_block %return.param {}
// CHECK:STDOUT:   %C.Make.call: init %C to %.loc19_18.1 = call %Make.ref.loc19_43()
// CHECK:STDOUT:   return %C.Make.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() -> out %return.param: %C {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %ViaT.ref: %ViaT.type = name_ref ViaT, file.%ViaT.decl [concrete = constants.%ViaT]
// CHECK:STDOUT:   %C.ref.loc21_30: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:   %HasMake.facet: %HasMake.type = facet_value %C.ref.loc21_30, () [concrete = constants.%HasMake.facet]
// CHECK:STDOUT:   %.loc21_31: %HasMake.type = converted %C.ref.loc21_30, %HasMake.facet [concrete = constants.%HasMake.facet]
// CHECK:STDOUT:   %ViaT.specific_fn: <specific function> = specific_function %ViaT.ref, @ViaT(constants.%HasMake.facet) [concrete = constants.%ViaT.specific_fn]
// CHECK:STDOUT:   %.loc21_14.1: ref %C = splice_block %return.param {}
// CHECK:STDOUT:   %ViaT.call: init %C to %.loc21_14.1 = call %ViaT.specific_fn()
// CHECK:STDOUT:   return %ViaT.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ViaT(constants.%T) {
// CHECK:STDOUT:   %T.patt.loc15_19.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc15_19.1 => constants.%T
// CHECK:STDOUT:   %T.as_type.loc15_33.1 => constants.%T.as_type
// CHECK:STDOUT:   %.loc15_33.1 => constants.%.41a0ca.2
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.3b8e4e.2
// CHECK:STDOUT:   %return.param_patt.loc15_33.2 => constants.%return.param_patt.07b8b9.2
// CHECK:STDOUT:   %return.patt.loc15_30.2 => constants.%return.patt.2b75bc.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ViaT(constants.%HasMake.facet) {
// CHECK:STDOUT:   %T.patt.loc15_19.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc15_19.1 => constants.%HasMake.facet
// CHECK:STDOUT:   %T.as_type.loc15_33.1 => constants.%C
// CHECK:STDOUT:   %.loc15_33.1 => constants.%.a44
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.98b
// CHECK:STDOUT:   %return.param_patt.loc15_33.2 => constants.%return.param_patt.89a
// CHECK:STDOUT:   %return.patt.loc15_30.2 => constants.%return.patt.e4a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type
// CHECK:STDOUT:   %.loc15_45.3 => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc15_45.4 => constants.%C.Make.type
// CHECK:STDOUT:   %.loc15_45.5 => constants.%C.Make
// CHECK:STDOUT:   %.loc15_61.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc15_61.4 => constants.%C
// CHECK:STDOUT:   %.loc15_61.5 => <not constant>
// CHECK:STDOUT:   %.loc15_62.3 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc15_62.4 => <not constant>
// CHECK:STDOUT:   %.loc15_62.5 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc15_62.6 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- checked_generic_name.carbon = $checked_generic_name
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasGet.type: type = facet_type <@HasGet> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.98b: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %C.Get.type: type = fn_type @C.Get [concrete]
// CHECK:STDOUT:   %C.Get: %C.Get.type = struct_value () [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.e6836e.2: type = pattern_type %T.d9f [symbolic]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %x.param_patt.488: %pattern_type.e6836e.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.c5e: %pattern_type.e6836e.2 = wrapper_binding_pattern x, %x.param_patt.488 [symbolic]
// CHECK:STDOUT:   %c.param_patt: %pattern_type.98b = value_param_pattern [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.98b = wrapper_binding_pattern c, %c.param_patt [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.4b7: <witness> = require_complete_type %T.d9f [symbolic]
// CHECK:STDOUT:   %HasGet.WithSelf.Get.requirement.type: type = structural_requirement_type @HasGet.WithSelf.Get [concrete]
// CHECK:STDOUT:   %HasGet.WithSelf.Get.requirement: %HasGet.WithSelf.Get.requirement.type = struct_value () [concrete]
// CHECK:STDOUT:   %HasGet.facet: %HasGet.type = facet_value %C, () [concrete]
// CHECK:STDOUT:   %Test.type: type = fn_type @Test [concrete]
// CHECK:STDOUT:   %Test: %Test.type = struct_value () [concrete]
// CHECK:STDOUT:   %x.param_patt.0f9: %pattern_type.98b = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.953: %pattern_type.98b = wrapper_binding_pattern x, %x.param_patt.0f9 [concrete]
// CHECK:STDOUT:   %G.specific_fn: <specific function> = specific_function %G, @G(%C) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.770450.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.622: @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.bd5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.339)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.f9e = impl_witness_table (%Core.import_ref.770450.1, %Core.import_ref.622), @Int.as.AddWith.impl.05a [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {
// CHECK:STDOUT:     %T.patt.loc21_7.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc21_7.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:     %x.param_patt.loc21_23.1: @G.%pattern_type (%pattern_type.e6836e.2) = value_param_pattern [symbolic = %x.param_patt.loc21_23.2 (constants.%x.param_patt.488)]
// CHECK:STDOUT:     %x.patt.loc21_23.1: @G.%pattern_type (%pattern_type.e6836e.2) = wrapper_binding_pattern x, %x.param_patt.loc21_23.1 [symbolic = %x.patt.loc21_23.2 (constants.%x.patt.c5e)]
// CHECK:STDOUT:     %c.param_patt: %pattern_type.98b = value_param_pattern [concrete = constants.%c.param_patt]
// CHECK:STDOUT:     %c.patt: %pattern_type.98b = wrapper_binding_pattern c, %c.param_patt [concrete = constants.%c.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc21_37: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %.loc21_9.1: type = splice_block %.loc21_9.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc21_9.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc21_7.2: type = symbolic_binding T, 0 [symbolic = %T.loc21_7.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %x.param: @G.%T.loc21_7.1 (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc21_7.2 [symbolic = %T.loc21_7.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %x: @G.%T.loc21_7.1 (%T.d9f) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %c.param: %C = value_param call_param1
// CHECK:STDOUT:     %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %c: %C = wrapper_binding c, %c.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param2
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Test.decl: %Test.type = fn_decl @Test [concrete = constants.%Test] {
// CHECK:STDOUT:     %c.param_patt: %pattern_type.98b = value_param_pattern [concrete = constants.%c.param_patt]
// CHECK:STDOUT:     %c.patt: %pattern_type.98b = wrapper_binding_pattern c, %c.param_patt [concrete = constants.%c.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc23: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %c.param: %C = value_param call_param0
// CHECK:STDOUT:     %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %c: %C = wrapper_binding c, %c.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @G(%T.loc21_7.2: type) {
// CHECK:STDOUT:   %T.patt.loc21_7.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc21_7.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc21_7.1: type = symbolic_binding T, 0 [symbolic = %T.loc21_7.1 (constants.%T.d9f)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc21_7.1 [symbolic = %pattern_type (constants.%pattern_type.e6836e.2)]
// CHECK:STDOUT:   %x.param_patt.loc21_23.2: @G.%pattern_type (%pattern_type.e6836e.2) = value_param_pattern [symbolic = %x.param_patt.loc21_23.2 (constants.%x.param_patt.488)]
// CHECK:STDOUT:   %x.patt.loc21_23.2: @G.%pattern_type (%pattern_type.e6836e.2) = wrapper_binding_pattern x, %x.param_patt.loc21_23.2 [symbolic = %x.patt.loc21_23.2 (constants.%x.patt.c5e)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.loc21_7.1 [symbolic = %require_complete (constants.%require_complete.4b7)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @G.%T.loc21_7.1 (%T.d9f), %c.param: %C) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %c.ref: %C = name_ref c, %c
// CHECK:STDOUT:     %HasGet.ref: type = name_ref HasGet, file.%HasGet.decl [concrete = constants.%HasGet.type]
// CHECK:STDOUT:     %Get.ref.loc21_59: %HasGet.WithSelf.Get.requirement.type = name_ref Get, constants.%HasGet.WithSelf.Get.requirement [concrete = constants.%HasGet.WithSelf.Get.requirement]
// CHECK:STDOUT:     %HasGet.facet: %HasGet.type = facet_value constants.%C, () [concrete = constants.%HasGet.facet]
// CHECK:STDOUT:     %.loc21_51: %HasGet.type = converted constants.%C, %HasGet.facet [concrete = constants.%HasGet.facet]
// CHECK:STDOUT:     %Get.ref.loc21_51: %C.Get.type = name_ref Get, @C.%C.Get.decl [concrete = constants.%C.Get]
// CHECK:STDOUT:     %C.Get.bound: <bound method> = bound_method %c.ref, %Get.ref.loc21_51
// CHECK:STDOUT:     %C.Get.call: init %i32 = call %C.Get.bound(%c.ref)
// CHECK:STDOUT:     return %C.Get.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test(%c.param: %C) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %G.ref: %G.type = name_ref G, file.%G.decl [concrete = constants.%G]
// CHECK:STDOUT:   %c.ref.loc24_12: %C = name_ref c, %c
// CHECK:STDOUT:   %c.ref.loc24_15: %C = name_ref c, %c
// CHECK:STDOUT:   %G.specific_fn: <specific function> = specific_function %G.ref, @G(constants.%C) [concrete = constants.%G.specific_fn]
// CHECK:STDOUT:   %G.call: init %i32 = call %G.specific_fn(%c.ref.loc24_12, %c.ref.loc24_15)
// CHECK:STDOUT:   %c.ref.loc24_20: %C = name_ref c, %c
// CHECK:STDOUT:   %HasGet.ref: type = name_ref HasGet, file.%HasGet.decl [concrete = constants.%HasGet.type]
// CHECK:STDOUT:   %Get.ref.loc24_29: %HasGet.WithSelf.Get.requirement.type = name_ref Get, constants.%HasGet.WithSelf.Get.requirement [concrete = constants.%HasGet.WithSelf.Get.requirement]
// CHECK:STDOUT:   %HasGet.facet: %HasGet.type = facet_value constants.%C, () [concrete = constants.%HasGet.facet]
// CHECK:STDOUT:   %.loc24_21: %HasGet.type = converted constants.%C, %HasGet.facet [concrete = constants.%HasGet.facet]
// CHECK:STDOUT:   %Get.ref.loc24_21: %C.Get.type = name_ref Get, @C.%C.Get.decl [concrete = constants.%C.Get]
// CHECK:STDOUT:   %C.Get.bound: <bound method> = bound_method %c.ref.loc24_20, %Get.ref.loc24_21
// CHECK:STDOUT:   %C.Get.call: init %i32 = call %C.Get.bound(%c.ref.loc24_20)
// CHECK:STDOUT:   %impl.elem1: %.1f1 = impl_witness_access constants.%AddWith.impl_witness.abf, element1 [concrete = constants.%Int.as.AddWith.impl.Op.e4c]
// CHECK:STDOUT:   %bound_method.loc24_18.1: <bound method> = bound_method %G.call, %impl.elem1
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.453]
// CHECK:STDOUT:   %bound_method.loc24_18.2: <bound method> = bound_method %G.call, %specific_fn
// CHECK:STDOUT:   %.loc24_16.1: %i32 = value_of_initializer %G.call
// CHECK:STDOUT:   %.loc24_16.2: %i32 = converted %G.call, %.loc24_16.1
// CHECK:STDOUT:   %.loc24_35.1: %i32 = value_of_initializer %C.Get.call
// CHECK:STDOUT:   %.loc24_35.2: %i32 = converted %C.Get.call, %.loc24_35.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc24_18.2(%.loc24_16.2, %.loc24_35.2)
// CHECK:STDOUT:   return %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_16.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_16.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @G(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc21_7.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc21_7.1 => constants.%T.d9f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e6836e.2
// CHECK:STDOUT:   %x.param_patt.loc21_23.2 => constants.%x.param_patt.488
// CHECK:STDOUT:   %x.patt.loc21_23.2 => constants.%x.patt.c5e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @G(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc21_7.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc21_7.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.98b
// CHECK:STDOUT:   %x.param_patt.loc21_23.2 => constants.%x.param_patt.0f9
// CHECK:STDOUT:   %x.patt.loc21_23.2 => constants.%x.patt.953
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.357
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- requirement_typeof.carbon = $requirement_typeof
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasN.type: type = facet_type <@HasN> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %Has.type.9ba: type = generic_named_constaint_type @Has [concrete]
// CHECK:STDOUT:   %empty_struct: %Has.type.9ba = struct_value () [concrete]
// CHECK:STDOUT:   %Z.type: type = facet_type <@Z> [concrete]
// CHECK:STDOUT:   %Z.assoc_type: type = assoc_entity_type @Z [concrete]
// CHECK:STDOUT:   %assoc0.e45: %Z.assoc_type = assoc_entity element0, @Z.WithSelf.%Z.WithSelf.F.decl [concrete]
// CHECK:STDOUT:   %T.param_patt: %pattern_type.e48 = value_param_pattern [concrete]
// CHECK:STDOUT:   %T.patt.60a: %pattern_type.e48 = wrapper_binding_pattern T, %T.param_patt [concrete]
// CHECK:STDOUT:   %TypeOnly.type: type = fn_type @TypeOnly [concrete]
// CHECK:STDOUT:   %TypeOnly: %TypeOnly.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.e6836e.3: type = pattern_type %T.d9f [symbolic]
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
// CHECK:STDOUT:   %HasN.WithSelf.N.requirement.type: type = structural_requirement_type @HasN.WithSelf.N [concrete]
// CHECK:STDOUT:   %HasN.WithSelf.N.requirement: %HasN.WithSelf.N.requirement.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.c09: type = ptr_type %HasN.WithSelf.N.requirement.type [concrete]
// CHECK:STDOUT:   %pattern_type.b12: type = pattern_type %ptr.c09 [concrete]
// CHECK:STDOUT:   %p.param_patt.75d: %pattern_type.b12 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt.b0c: %pattern_type.b12 = wrapper_binding_pattern p, %p.param_patt.75d [concrete]
// CHECK:STDOUT:   %Pointer.type: type = fn_type @Pointer [concrete]
// CHECK:STDOUT:   %Pointer: %Pointer.type = struct_value () [concrete]
// CHECK:STDOUT:   %W: type = class_type @W [concrete]
// CHECK:STDOUT:   %W.elem: type = unbound_element_type %W, %HasN.WithSelf.N.requirement.type [concrete]
// CHECK:STDOUT:   %struct_type.f: type = struct_type {.f: %HasN.WithSelf.N.requirement.type} [concrete]
// CHECK:STDOUT:   %complete_type.304: <witness> = complete_type_witness %struct_type.f [concrete]
// CHECK:STDOUT:   %.e63: <witness> = impl_self_witness %HasN.WithSelf.N.requirement.type, @Z [symbolic_self]
// CHECK:STDOUT:   %Z.impl_witness: <witness> = impl_witness @HasN.WithSelf.N.requirement.type.as.Z.impl.%Z.impl_witness_table [concrete]
// CHECK:STDOUT:   %HasN.WithSelf.N.requirement.type.as.Z.impl.F.type: type = fn_type @HasN.WithSelf.N.requirement.type.as.Z.impl.F [concrete]
// CHECK:STDOUT:   %HasN.WithSelf.N.requirement.type.as.Z.impl.F: %HasN.WithSelf.N.requirement.type.as.Z.impl.F.type = struct_value () [concrete]
// CHECK:STDOUT:   %Z.facet: %Z.type = facet_value %HasN.WithSelf.N.requirement.type, (%Z.impl_witness) [concrete]
// CHECK:STDOUT:   %Z.WithSelf.F.type.6d8: type = fn_type @Z.WithSelf.F, @Z.WithSelf(%Z.facet) [concrete]
// CHECK:STDOUT:   %int_9.988: Core.IntLiteral = int_value 9 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.e26: <bound method> = bound_method %int_9.988, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.9e5: <bound method> = bound_method %int_9.988, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_9.607: %i32 = int_value 9 [concrete]
// CHECK:STDOUT:   %x.param_patt: %pattern_type.e6836e.3 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt: %pattern_type.e6836e.3 = wrapper_binding_pattern x, %x.param_patt [symbolic]
// CHECK:STDOUT:   %Has.type.88331a.2: type = facet_type <@Has, @Has(%T.d9f)> [symbolic]
// CHECK:STDOUT:   %require_complete.fbb: <witness> = require_complete_type %Has.type.88331a.2 [symbolic]
// CHECK:STDOUT:   %Has.WithSelf.N.requirement.type: type = structural_requirement_type @Has.WithSelf.N, @Has(%T.d9f) [symbolic]
// CHECK:STDOUT:   %Has.WithSelf.N.requirement: %Has.WithSelf.N.requirement.type = struct_value () [symbolic]
// CHECK:STDOUT:   %ptr.753: type = ptr_type %Has.WithSelf.N.requirement.type [symbolic]
// CHECK:STDOUT:   %pattern_type.dc4: type = pattern_type %ptr.753 [symbolic]
// CHECK:STDOUT:   %p.param_patt.56e: %pattern_type.dc4 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %p.patt.258c62.1: %pattern_type.dc4 = wrapper_binding_pattern p, %p.param_patt.56e [symbolic]
// CHECK:STDOUT:   %p.patt.258c62.2: %pattern_type.dc4 = wrapper_binding_pattern p, %p.param_patt.56e [symbolic]
// CHECK:STDOUT:   %Generic.type: type = fn_type @Generic [concrete]
// CHECK:STDOUT:   %Generic: %Generic.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.4b7: <witness> = require_complete_type %T.d9f [symbolic]
// CHECK:STDOUT:   %require_complete.f4f: <witness> = require_complete_type %ptr.753 [symbolic]
// CHECK:STDOUT:   %Run.type: type = fn_type @Run [concrete]
// CHECK:STDOUT:   %Run: %Run.type = struct_value () [concrete]
// CHECK:STDOUT:   %.228: type = fn_type_with_self_type %Z.WithSelf.F.type.6d8, %Z.facet [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.622: @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.bd5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.339)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.f9e = impl_witness_table (%Core.import_ref.770450.1, %Core.import_ref.622), @Int.as.AddWith.impl.05a [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %TypeOnly.decl: %TypeOnly.type = fn_decl @TypeOnly [concrete = constants.%TypeOnly] {
// CHECK:STDOUT:     %T.param_patt: %pattern_type.e48 = value_param_pattern [concrete = constants.%T.param_patt]
// CHECK:STDOUT:     %T.patt: %pattern_type.e48 = wrapper_binding_pattern T, %T.param_patt [concrete = constants.%T.patt.60a]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc24_32: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %T.param: type = value_param call_param0
// CHECK:STDOUT:     %.loc24_23: type = type_literal type [concrete = type]
// CHECK:STDOUT:     %T: type = wrapper_binding T, %T.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Pointer.decl: %Pointer.type = fn_decl @Pointer [concrete = constants.%Pointer] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.b12 = value_param_pattern [concrete = constants.%p.param_patt.75d]
// CHECK:STDOUT:     %p.patt: %pattern_type.b12 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt.b0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %p.param: %ptr.c09 = value_param call_param0
// CHECK:STDOUT:     %.loc26_36: type = splice_block %ptr [concrete = constants.%ptr.c09] {
// CHECK:STDOUT:       %.loc26_35: type = type_of %N.ref [concrete = constants.%HasN.WithSelf.N.requirement.type] in {
// CHECK:STDOUT:         %HasN.ref: type = name_ref HasN, file.%HasN.decl [concrete = constants.%HasN.type]
// CHECK:STDOUT:         %N.ref: %HasN.WithSelf.N.requirement.type = name_ref N, constants.%HasN.WithSelf.N.requirement [concrete = constants.%HasN.WithSelf.N.requirement]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %ptr: type = ptr_type %.loc26_35 [concrete = constants.%ptr.c09]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.c09 = wrapper_binding p, %p.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %W.decl: type = class_decl @W [concrete = constants.%W] {} {}
// CHECK:STDOUT:   impl_decl @HasN.WithSelf.N.requirement.type.as.Z.impl [concrete] {} {
// CHECK:STDOUT:     %.loc32: type = type_of %N.ref [concrete = constants.%HasN.WithSelf.N.requirement.type] in {
// CHECK:STDOUT:       %HasN.ref: type = name_ref HasN, file.%HasN.decl [concrete = constants.%HasN.type]
// CHECK:STDOUT:       %N.ref: %HasN.WithSelf.N.requirement.type = name_ref N, constants.%HasN.WithSelf.N.requirement [concrete = constants.%HasN.WithSelf.N.requirement]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Z.ref: type = name_ref Z, file.%Z.decl [concrete = constants.%Z.type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc32: <witness> = impl_self_witness @HasN.WithSelf.N.requirement.type.as.Z.impl.%.loc32, @Z [symbolic_self = constants.%.e63]
// CHECK:STDOUT:   %Generic.decl: %Generic.type = fn_decl @Generic [concrete = constants.%Generic] {
// CHECK:STDOUT:     %T.patt.loc36_13.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc36_13.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:     %x.param_patt.loc36_29.1: @Generic.%pattern_type.loc36_29 (%pattern_type.e6836e.3) = value_param_pattern [symbolic = %x.param_patt.loc36_29.2 (constants.%x.param_patt)]
// CHECK:STDOUT:     %x.patt.loc36_29.1: @Generic.%pattern_type.loc36_29 (%pattern_type.e6836e.3) = wrapper_binding_pattern x, %x.param_patt.loc36_29.1 [symbolic = %x.patt.loc36_29.2 (constants.%x.patt)]
// CHECK:STDOUT:     %p.param_patt.loc36_42.1: @Generic.%pattern_type.loc36_42 (%pattern_type.dc4) = value_param_pattern [symbolic = %p.param_patt.loc36_42.2 (constants.%p.param_patt.56e)]
// CHECK:STDOUT:     %p.patt.loc36_42.1: @Generic.%pattern_type.loc36_42 (%pattern_type.dc4) = wrapper_binding_pattern p, %p.param_patt.loc36_42.1 [symbolic = %p.patt.loc36_42.2 (constants.%p.patt.258c62.1)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc36_15.1: type = splice_block %.loc36_15.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc36_15.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc36_13.2: type = symbolic_binding T, 0 [symbolic = %T.loc36_13.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %x.param: @Generic.%T.loc36_13.1 (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %T.ref.loc36_31: type = name_ref T, %T.loc36_13.2 [symbolic = %T.loc36_13.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %x: @Generic.%T.loc36_13.1 (%T.d9f) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %p.param: @Generic.%ptr.loc36_60.1 (%ptr.753) = value_param call_param1
// CHECK:STDOUT:     %.loc36_60: type = splice_block %ptr.loc36_60.2 [symbolic = %ptr.loc36_60.1 (constants.%ptr.753)] {
// CHECK:STDOUT:       %.loc36_59: type = type_of %N.ref [symbolic = %Has.WithSelf.N.requirement.type (constants.%Has.WithSelf.N.requirement.type)] in {
// CHECK:STDOUT:         %Has.ref: %Has.type.9ba = name_ref Has, file.%Has.decl [concrete = constants.%empty_struct]
// CHECK:STDOUT:         %T.ref.loc36_55: type = name_ref T, %T.loc36_13.2 [symbolic = %T.loc36_13.1 (constants.%T.d9f)]
// CHECK:STDOUT:         %Has.type.loc36_56.2: type = facet_type <@Has, @Has(constants.%T.d9f)> [symbolic = %Has.type.loc36_56.1 (constants.%Has.type.88331a.2)]
// CHECK:STDOUT:         %N.ref: @Generic.%Has.WithSelf.N.requirement.type (%Has.WithSelf.N.requirement.type) = name_ref N, constants.%Has.WithSelf.N.requirement [symbolic = %Has.WithSelf.N.requirement (constants.%Has.WithSelf.N.requirement)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %ptr.loc36_60.2: type = ptr_type %.loc36_59 [symbolic = %ptr.loc36_60.1 (constants.%ptr.753)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: @Generic.%ptr.loc36_60.1 (%ptr.753) = wrapper_binding p, %p.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Run.decl: %Run.type = fn_decl @Run [concrete = constants.%Run] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc38: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @HasN.WithSelf.N.requirement.type.as.Z.impl: %.loc32 as %Z.ref {
// CHECK:STDOUT:   %HasN.WithSelf.N.requirement.type.as.Z.impl.F.decl: %HasN.WithSelf.N.requirement.type.as.Z.impl.F.type = fn_decl @HasN.WithSelf.N.requirement.type.as.Z.impl.F [concrete = constants.%HasN.WithSelf.N.requirement.type.as.Z.impl.F] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc33_13: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Z.impl_witness_table = impl_witness_table (%HasN.WithSelf.N.requirement.type.as.Z.impl.F.decl), @HasN.WithSelf.N.requirement.type.as.Z.impl [concrete]
// CHECK:STDOUT:   %Z.impl_witness: <witness> = impl_witness %Z.impl_witness_table [concrete = constants.%Z.impl_witness]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .F = %HasN.WithSelf.N.requirement.type.as.Z.impl.F.decl
// CHECK:STDOUT:   extend %Z.ref
// CHECK:STDOUT:   witness = %Z.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @W {
// CHECK:STDOUT:   %field_decl: %W.elem = field_decl f, element0, %.loc29 [concrete] in {
// CHECK:STDOUT:     %.loc29: type = type_of %N.ref [concrete = constants.%HasN.WithSelf.N.requirement.type] in {
// CHECK:STDOUT:       %HasN.ref: type = name_ref HasN, file.%HasN.decl [concrete = constants.%HasN.type]
// CHECK:STDOUT:       %N.ref: %HasN.WithSelf.N.requirement.type = name_ref N, constants.%HasN.WithSelf.N.requirement [concrete = constants.%HasN.WithSelf.N.requirement]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.f [concrete = constants.%complete_type.304]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%W
// CHECK:STDOUT:   .HasN = <poisoned>
// CHECK:STDOUT:   .f = %field_decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TypeOnly(%T.param: type) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc24_46.1: <bound method> = bound_method %int_1, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc24_46.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc24_46.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc24_46: init %i32 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc24_46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Pointer(%p.param: %ptr.c09) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @HasN.WithSelf.N.requirement.type.as.Z.impl.F() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_9: Core.IntLiteral = int_value 9 [concrete = constants.%int_9.988]
// CHECK:STDOUT:   %impl.elem0: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc33_27.1: <bound method> = bound_method %int_9, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.e26]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc33_27.2: <bound method> = bound_method %int_9, %specific_fn [concrete = constants.%bound_method.9e5]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc33_27.2(%int_9) [concrete = constants.%int_9.607]
// CHECK:STDOUT:   %.loc33_27: init %i32 = converted %int_9, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_9.607]
// CHECK:STDOUT:   return %.loc33_27
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Generic(%T.loc36_13.2: type) {
// CHECK:STDOUT:   %T.patt.loc36_13.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc36_13.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc36_13.1: type = symbolic_binding T, 0 [symbolic = %T.loc36_13.1 (constants.%T.d9f)]
// CHECK:STDOUT:   %pattern_type.loc36_29: type = pattern_type %T.loc36_13.1 [symbolic = %pattern_type.loc36_29 (constants.%pattern_type.e6836e.3)]
// CHECK:STDOUT:   %x.param_patt.loc36_29.2: @Generic.%pattern_type.loc36_29 (%pattern_type.e6836e.3) = value_param_pattern [symbolic = %x.param_patt.loc36_29.2 (constants.%x.param_patt)]
// CHECK:STDOUT:   %x.patt.loc36_29.2: @Generic.%pattern_type.loc36_29 (%pattern_type.e6836e.3) = wrapper_binding_pattern x, %x.param_patt.loc36_29.2 [symbolic = %x.patt.loc36_29.2 (constants.%x.patt)]
// CHECK:STDOUT:   %Has.type.loc36_56.1: type = facet_type <@Has, @Has(%T.loc36_13.1)> [symbolic = %Has.type.loc36_56.1 (constants.%Has.type.88331a.2)]
// CHECK:STDOUT:   %require_complete.loc36_57: <witness> = require_complete_type %Has.type.loc36_56.1 [symbolic = %require_complete.loc36_57 (constants.%require_complete.fbb)]
// CHECK:STDOUT:   %Has.WithSelf.N.requirement.type: type = structural_requirement_type @Has.WithSelf.N, @Has(%T.loc36_13.1) [symbolic = %Has.WithSelf.N.requirement.type (constants.%Has.WithSelf.N.requirement.type)]
// CHECK:STDOUT:   %Has.WithSelf.N.requirement: @Generic.%Has.WithSelf.N.requirement.type (%Has.WithSelf.N.requirement.type) = struct_value () [symbolic = %Has.WithSelf.N.requirement (constants.%Has.WithSelf.N.requirement)]
// CHECK:STDOUT:   %ptr.loc36_60.1: type = ptr_type %Has.WithSelf.N.requirement.type [symbolic = %ptr.loc36_60.1 (constants.%ptr.753)]
// CHECK:STDOUT:   %pattern_type.loc36_42: type = pattern_type %ptr.loc36_60.1 [symbolic = %pattern_type.loc36_42 (constants.%pattern_type.dc4)]
// CHECK:STDOUT:   %p.param_patt.loc36_42.2: @Generic.%pattern_type.loc36_42 (%pattern_type.dc4) = value_param_pattern [symbolic = %p.param_patt.loc36_42.2 (constants.%p.param_patt.56e)]
// CHECK:STDOUT:   %p.patt.loc36_42.2: @Generic.%pattern_type.loc36_42 (%pattern_type.dc4) = wrapper_binding_pattern p, %p.param_patt.loc36_42.2 [symbolic = %p.patt.loc36_42.2 (constants.%p.patt.258c62.1)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc36_29: <witness> = require_complete_type %T.loc36_13.1 [symbolic = %require_complete.loc36_29 (constants.%require_complete.4b7)]
// CHECK:STDOUT:   %require_complete.loc36_42: <witness> = require_complete_type %ptr.loc36_60.1 [symbolic = %require_complete.loc36_42 (constants.%require_complete.f4f)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @Generic.%T.loc36_13.1 (%T.d9f), %p.param: @Generic.%ptr.loc36_60.1 (%ptr.753)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %TypeOnly.ref: %TypeOnly.type = name_ref TypeOnly, file.%TypeOnly.decl [concrete = constants.%TypeOnly]
// CHECK:STDOUT:   %.loc39_32: type = type_of %N.ref.loc39_30 [concrete = constants.%HasN.WithSelf.N.requirement.type] in {
// CHECK:STDOUT:     %HasN.ref.loc39_26: type = name_ref HasN, file.%HasN.decl [concrete = constants.%HasN.type]
// CHECK:STDOUT:     %N.ref.loc39_30: %HasN.WithSelf.N.requirement.type = name_ref N, constants.%HasN.WithSelf.N.requirement [concrete = constants.%HasN.WithSelf.N.requirement]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %TypeOnly.call: init %i32 = call %TypeOnly.ref(%.loc39_32)
// CHECK:STDOUT:   %.loc39_50: type = type_of %N.ref.loc39_48 [concrete = constants.%HasN.WithSelf.N.requirement.type] in {
// CHECK:STDOUT:     %HasN.ref.loc39_44: type = name_ref HasN, file.%HasN.decl [concrete = constants.%HasN.type]
// CHECK:STDOUT:     %N.ref.loc39_48: %HasN.WithSelf.N.requirement.type = name_ref N, constants.%HasN.WithSelf.N.requirement [concrete = constants.%HasN.WithSelf.N.requirement]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Z.ref: type = name_ref Z, file.%Z.decl [concrete = constants.%Z.type]
// CHECK:STDOUT:   %F.ref: %Z.assoc_type = name_ref F, @Z.WithSelf.%assoc0 [concrete = constants.%assoc0.e45]
// CHECK:STDOUT:   %Z.facet: %Z.type = facet_value %.loc39_50, (constants.%Z.impl_witness) [concrete = constants.%Z.facet]
// CHECK:STDOUT:   %.loc39_51: %Z.type = converted %.loc39_50, %Z.facet [concrete = constants.%Z.facet]
// CHECK:STDOUT:   %impl.elem0: %.228 = impl_witness_access constants.%Z.impl_witness, element0 [concrete = constants.%HasN.WithSelf.N.requirement.type.as.Z.impl.F]
// CHECK:STDOUT:   %HasN.WithSelf.N.requirement.type.as.Z.impl.F.call: init %i32 = call %impl.elem0()
// CHECK:STDOUT:   %impl.elem1: %.1f1 = impl_witness_access constants.%AddWith.impl_witness.abf, element1 [concrete = constants.%Int.as.AddWith.impl.Op.e4c]
// CHECK:STDOUT:   %bound_method.loc39_35.1: <bound method> = bound_method %TypeOnly.call, %impl.elem1
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.453]
// CHECK:STDOUT:   %bound_method.loc39_35.2: <bound method> = bound_method %TypeOnly.call, %specific_fn
// CHECK:STDOUT:   %.loc39_33.1: %i32 = value_of_initializer %TypeOnly.call
// CHECK:STDOUT:   %.loc39_33.2: %i32 = converted %TypeOnly.call, %.loc39_33.1
// CHECK:STDOUT:   %.loc39_58.1: %i32 = value_of_initializer %HasN.WithSelf.N.requirement.type.as.Z.impl.F.call
// CHECK:STDOUT:   %.loc39_58.2: %i32 = converted %HasN.WithSelf.N.requirement.type.as.Z.impl.F.call, %.loc39_58.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc39_35.2(%.loc39_33.2, %.loc39_58.2)
// CHECK:STDOUT:   return %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc39_33.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc39_33.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Generic(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc36_13.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc36_13.1 => constants.%T.d9f
// CHECK:STDOUT:   %pattern_type.loc36_29 => constants.%pattern_type.e6836e.3
// CHECK:STDOUT:   %x.param_patt.loc36_29.2 => constants.%x.param_patt
// CHECK:STDOUT:   %x.patt.loc36_29.2 => constants.%x.patt
// CHECK:STDOUT:   %Has.type.loc36_56.1 => constants.%Has.type.88331a.2
// CHECK:STDOUT:   %require_complete.loc36_57 => constants.%require_complete.fbb
// CHECK:STDOUT:   %Has.WithSelf.N.requirement.type => constants.%Has.WithSelf.N.requirement.type
// CHECK:STDOUT:   %Has.WithSelf.N.requirement => constants.%Has.WithSelf.N.requirement
// CHECK:STDOUT:   %ptr.loc36_60.1 => constants.%ptr.753
// CHECK:STDOUT:   %pattern_type.loc36_42 => constants.%pattern_type.dc4
// CHECK:STDOUT:   %p.param_patt.loc36_42.2 => constants.%p.param_patt.56e
// CHECK:STDOUT:   %p.patt.loc36_42.2 => constants.%p.patt.258c62.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
