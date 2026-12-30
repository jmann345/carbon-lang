// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/impls/assign_with_edge_cases.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/impls/assign_with_edge_cases.carbon

// --- types.h

struct NoConversion {};

// Nothing instantiates `R<short>` before the query in
// `uninstantiated_class_operand.carbon`.
template <typename T>
struct R {
  auto operator=(const R&) -> R&;
};
using RShort = R<short>;

struct FromRShort {
  auto operator=(const R<short>&) -> FromRShort&;
};

struct ByValue {
  ByValue(const ByValue&);
  ~ByValue();
  auto operator=(ByValue) -> ByValue&;
};

struct Copyable {
  auto operator=(const Copyable&) -> Copyable&;
};

// --- generic.carbon

library "[[@TEST_NAME]]";

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  dst = src;
}

fn AssignFrom[U: type, T: Core.AssignWith(U)](ref dst: T, src: U) {
  dst = src;
}

interface IsAssignableFrom(U: type) {
  let Result: bool;
}

final impl forall [U: type, T: Core.AssignWith(U)] T as IsAssignableFrom(U)
    where .Result = true {}
impl forall [U: type, T: type] T as IsAssignableFrom(U)
    where .Result = false {}

fn AssertAssignableFrom(generic U: type,
                        unused generic T: IsAssignableFrom(U)
                            where .Result = true) {}

// --- carbon_generic_class_operand.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

class Box(T: type) {
  var v: T;
}

impl Cpp.NoConversion as Core.AssignWith(Box(i32)) {
  fn Op(unused ref self, unused other: Box(i32)) {}
}

fn F(ref a: Cpp.NoConversion, b: Box(i32)) {
  //@dump-sem-ir-begin
  AssignFrom(ref a, b);
  //@dump-sem-ir-end
}

// --- uninstantiated_class_operand.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

fn F() {
  //@dump-sem-ir-begin
  AssertAssignableFrom(Cpp.RShort, Cpp.FromRShort);
  //@dump-sem-ir-end
}

// --- by_value_operator.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

fn F(ref a: Cpp.ByValue, b: Cpp.ByValue) {
  //@dump-sem-ir-begin
  AssignSame(ref a, b);
  //@dump-sem-ir-end
}

// --- fail_error_operand.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

// CHECK:STDERR:        ╭─┤ fail_error_operand.carbon:[[@LINE+7]]:30
// CHECK:STDERR: ->     │ fn F(ref a: Cpp.Copyable, b: Undeclared) {
// CHECK:STDERR:        ·                              ━━━━━┳━━━━
// CHECK:STDERR:        ·                                   ┗━━┫ error: name `Undeclared` not found
// CHECK:STDERR:        ·                                      ┃        [NameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(ref a: Cpp.Copyable, b: Undeclared) {
  AssignFrom(ref a, b);
}

// CHECK:STDOUT: --- carbon_generic_class_operand.carbon = $carbon_generic_class_operand
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %NoConversion: type = class_type @NoConversion [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Box.c70: type = class_type @Box, @Box(%i32) [concrete]
// CHECK:STDOUT:   %AssignWith.type.1e3: type = facet_type <@AssignWith, @AssignWith(%Box.c70)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.453: <witness> = impl_witness @NoConversion.as.AssignWith.impl.%AssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %AssignWith.facet.32a: %AssignWith.type.1e3 = facet_value %NoConversion, (%AssignWith.impl_witness.453) [concrete]
// CHECK:STDOUT:   %AssignFrom.type: type = fn_type @AssignFrom [concrete]
// CHECK:STDOUT:   %AssignFrom: %AssignFrom.type = struct_value () [concrete]
// CHECK:STDOUT:   %AssignFrom.specific_fn: <specific function> = specific_function %AssignFrom, @AssignFrom(%Box.c70, %AssignWith.facet.32a) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.AssignFrom: %AssignFrom.type = import_ref Main//generic, AssignFrom, loaded [concrete = constants.%AssignFrom]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: ref %NoConversion, %b.param: %Box.c70) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %AssignFrom.ref: %AssignFrom.type = name_ref AssignFrom, imports.%Main.AssignFrom [concrete = constants.%AssignFrom]
// CHECK:STDOUT:   %a.ref: ref %NoConversion = name_ref a, %a
// CHECK:STDOUT:   %.loc17_14: %NoConversion = ref_tag %a.ref
// CHECK:STDOUT:   %b.ref: %Box.c70 = name_ref b, %b
// CHECK:STDOUT:   %AssignWith.facet: %AssignWith.type.1e3 = facet_value constants.%NoConversion, (constants.%AssignWith.impl_witness.453) [concrete = constants.%AssignWith.facet.32a]
// CHECK:STDOUT:   %.loc17_22: %AssignWith.type.1e3 = converted constants.%NoConversion, %AssignWith.facet [concrete = constants.%AssignWith.facet.32a]
// CHECK:STDOUT:   %AssignFrom.specific_fn: <specific function> = specific_function %AssignFrom.ref, @AssignFrom(constants.%Box.c70, constants.%AssignWith.facet.32a) [concrete = constants.%AssignFrom.specific_fn]
// CHECK:STDOUT:   %AssignFrom.call: init %empty_tuple.type = call %AssignFrom.specific_fn(%a.ref, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- uninstantiated_class_operand.carbon = $uninstantiated_class_operand
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %AssertAssignableFrom.type: type = fn_type @AssertAssignableFrom [concrete]
// CHECK:STDOUT:   %AssertAssignableFrom: %AssertAssignableFrom.type = struct_value () [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %R: type = class_type @R [concrete]
// CHECK:STDOUT:   %FromRShort: type = class_type @FromRShort [concrete]
// CHECK:STDOUT:   %IsAssignableFrom.type.95c: type = facet_type <@IsAssignableFrom, @IsAssignableFrom(%R)> [concrete]
// CHECK:STDOUT:   %.Self.eca: %IsAssignableFrom.type.95c = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.48b: bool = rewrite_target %.Self.eca, @IsAssignableFrom, @IsAssignableFrom(%R), element0 [symbolic_self]
// CHECK:STDOUT:   %IsAssignableFrom_where.type.4b6: type = facet_type <@IsAssignableFrom, @IsAssignableFrom(%R) where %rewrite.elem0.48b = %true> [concrete]
// CHECK:STDOUT:   %AssignWith.type.6c3: type = facet_type <@AssignWith, @AssignWith(%R)> [concrete]
// CHECK:STDOUT:   %FromRShort.Op.type: type = fn_type @FromRShort.Op [concrete]
// CHECK:STDOUT:   %FromRShort.Op: %FromRShort.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.276: <witness> = custom_witness (%FromRShort.Op), @AssignWith, @AssignWith(%R) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.28e: %AssignWith.type.6c3 = facet_value %FromRShort, (%custom_witness.276) [concrete]
// CHECK:STDOUT:   %IsAssignableFrom.impl_witness.a8a: <witness> = impl_witness imports.%IsAssignableFrom.impl_witness_table.d6e, @T.as_type.as.IsAssignableFrom.impl(%R, %AssignWith.facet.28e) [concrete]
// CHECK:STDOUT:   %facet_value: %IsAssignableFrom_where.type.4b6 = facet_value %FromRShort, (%IsAssignableFrom.impl_witness.a8a) [concrete]
// CHECK:STDOUT:   %AssertAssignableFrom.specific_fn: <specific function> = specific_function %AssertAssignableFrom, @AssertAssignableFrom(%R, %facet_value) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.AssertAssignableFrom: %AssertAssignableFrom.type = import_ref Main//generic, AssertAssignableFrom, loaded [concrete = constants.%AssertAssignableFrom]
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .RShort = %R.decl
// CHECK:STDOUT:     .FromRShort = %FromRShort.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %R.decl: type = class_decl @R [concrete = constants.%R] {} {}
// CHECK:STDOUT:   %FromRShort.decl: type = class_decl @FromRShort [concrete = constants.%FromRShort] {} {}
// CHECK:STDOUT:   %Main.import_ref.84c: bool = import_ref Main//generic, loc17_5, loaded [concrete = constants.%true]
// CHECK:STDOUT:   %IsAssignableFrom.impl_witness_table.d6e = impl_witness_table (%Main.import_ref.84c), @T.as_type.as.IsAssignableFrom.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %AssertAssignableFrom.ref: %AssertAssignableFrom.type = name_ref AssertAssignableFrom, imports.%Main.AssertAssignableFrom [concrete = constants.%AssertAssignableFrom]
// CHECK:STDOUT:   %Cpp.ref.loc9_24: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %RShort.ref: type = name_ref RShort, imports.%R.decl [concrete = constants.%R]
// CHECK:STDOUT:   %Cpp.ref.loc9_36: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %FromRShort.ref: type = name_ref FromRShort, imports.%FromRShort.decl [concrete = constants.%FromRShort]
// CHECK:STDOUT:   %facet_value: %IsAssignableFrom_where.type.4b6 = facet_value constants.%FromRShort, (constants.%IsAssignableFrom.impl_witness.a8a) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc9: %IsAssignableFrom_where.type.4b6 = converted constants.%FromRShort, %facet_value [concrete = constants.%facet_value]
// CHECK:STDOUT:   %AssertAssignableFrom.specific_fn: <specific function> = specific_function %AssertAssignableFrom.ref, @AssertAssignableFrom(constants.%R, constants.%facet_value) [concrete = constants.%AssertAssignableFrom.specific_fn]
// CHECK:STDOUT:   %AssertAssignableFrom.call: init %empty_tuple.type = call %AssertAssignableFrom.specific_fn()
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- by_value_operator.carbon = $by_value_operator
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %ByValue: type = class_type @ByValue [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %AssignSame.type: type = fn_type @AssignSame [concrete]
// CHECK:STDOUT:   %AssignSame: %AssignSame.type = struct_value () [concrete]
// CHECK:STDOUT:   %Assign.type: type = facet_type <@Assign> [concrete]
// CHECK:STDOUT:   %ByValue.Op.type: type = fn_type @ByValue.Op [concrete]
// CHECK:STDOUT:   %ByValue.Op: %ByValue.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.ddb: <witness> = custom_witness (%ByValue.Op), @AssignWith, @AssignWith(%ByValue) [concrete]
// CHECK:STDOUT:   %Assign.facet: %Assign.type = facet_value %ByValue, (%custom_witness.ddb) [concrete]
// CHECK:STDOUT:   %AssignSame.specific_fn: <specific function> = specific_function %AssignSame, @AssignSame(%Assign.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.AssignSame: %AssignSame.type = import_ref Main//generic, AssignSame, loaded [concrete = constants.%AssignSame]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: ref %ByValue, %b.param: %ByValue) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %AssignSame.ref: %AssignSame.type = name_ref AssignSame, imports.%Main.AssignSame [concrete = constants.%AssignSame]
// CHECK:STDOUT:   %a.ref: ref %ByValue = name_ref a, %a
// CHECK:STDOUT:   %.loc9_14: %ByValue = ref_tag %a.ref
// CHECK:STDOUT:   %b.ref: %ByValue = name_ref b, %b
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Assign.facet.loc9_22.1: %Assign.type = facet_value constants.%ByValue, (constants.%custom_witness.ddb) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc9_22.1: %Assign.type = converted constants.%ByValue, %Assign.facet.loc9_22.1 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc9_22.2: %Assign.type = facet_value constants.%ByValue, (constants.%custom_witness.ddb) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc9_22.2: %Assign.type = converted constants.%ByValue, %Assign.facet.loc9_22.2 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc9_22.3: %Assign.type = facet_value constants.%ByValue, (constants.%custom_witness.ddb) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc9_22.3: %Assign.type = converted constants.%ByValue, %Assign.facet.loc9_22.3 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc9_22.4: %Assign.type = facet_value constants.%ByValue, (constants.%custom_witness.ddb) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc9_22.4: %Assign.type = converted constants.%ByValue, %Assign.facet.loc9_22.4 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %AssignSame.specific_fn: <specific function> = specific_function %AssignSame.ref, @AssignSame(constants.%Assign.facet) [concrete = constants.%AssignSame.specific_fn]
// CHECK:STDOUT:   %AssignSame.call: init %empty_tuple.type = call %AssignSame.specific_fn(%a.ref, %b.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
