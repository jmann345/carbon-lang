// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/delayed_action_cleanup_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/delayed_action_cleanup_holdout.carbon

// --- class_completed_in_statement.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

// Completing `Box(Cpp.C)` inside `F`'s statement evaluates the class's
// definition block there, with no deduced return type involved. The temporary
// that `T.Make()` makes in the field's type must not be cleaned up by `F`.
class Box(template T: type) {
  var n: typeof(T.Make().Get());
}

fn F() -> i32 {
  //@dump-sem-ir-begin
  let b: Box(Cpp.C) = {.n = 1};
  //@dump-sem-ir-end
  return b.n;
}

// --- fail_error_in_specific_formed_in_caller.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

// The specific fails after its first action made a temporary, while `F`'s
// statement holds a temporary of its own.
fn Bad[template T: type](ref a: T) -> auto {
  T.Make().Missing();
  return a.Get();
}

fn F(ref c: Cpp.C) -> i32 {
  //@dump-sem-ir-begin
  // CHECK:STDERR:        ╭─┤ fail_error_in_specific_formed_in_caller.carbon:[[@LINE+13]]:37
  // CHECK:STDERR:        │   T.Make().Missing();
  // CHECK:STDERR:        ·   ────────┬───────
  // CHECK:STDERR:        ·           ╰──┤ member name `Missing` not found in `Cpp.C`
  // CHECK:STDERR:        ·              │ [MemberNameNotFoundInInstScope]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   let n: i32 = Cpp.C.Make().Get() + Bad(ref c);
  // CHECK:STDERR:        ·                                     ┳━━━━━━━━━
  // CHECK:STDERR:        ·                                     ┗━━┫ error: unable to monomorphize specific
  // CHECK:STDERR:        ·                                        ┃        `Bad(Cpp.C)`
  // CHECK:STDERR:        ·                                        ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let n: i32 = Cpp.C.Make().Get() + Bad(ref c);
  //@dump-sem-ir-end
  return n;
}

// --- pack_iterations_formed_in_caller.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

interface HasV {
  fn V(self) -> i32;
}

impl i32 as HasV {
  fn V(self) -> i32 { return self; }
}

fn Consume(n: i32, v: i32);

// Forming the specific inside `F`'s statement evaluates the definition block
// again for each element of the pack (`TryEvalPackIterationsForSpecific`), so
// `U.Make()` makes a temporary per element there.
fn Pack[template U: type, ... each T: HasV](ref u: U, ... each x: each T) -> auto {
  ... Consume(U.Make().Get(), each x.V());
  return u.Get();
}

fn F(ref c: Cpp.C) -> i32 {
  //@dump-sem-ir-begin
  let n: i32 = Pack(ref c, 1 as i32, 2 as i32);
  //@dump-sem-ir-end
  return n;
}

// CHECK:STDOUT: --- class_completed_in_statement.carbon = $class_completed_in_statement
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Box.type: type = parameterized_class_name_type @Box [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Box.generic: %Box.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %Box.897: type = class_type @Box, @Box(%C) [concrete]
// CHECK:STDOUT:   %Box.elem.7bd: type = unbound_element_type %Box.897, %i32 [concrete]
// CHECK:STDOUT:   %struct_type.n.4d4: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %pattern_type.2ba: type = pattern_type %Box.897 [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.2ba = value_binding_pattern b [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %struct_type.n.44a: type = struct_type {.n: Core.IntLiteral} [concrete]
// CHECK:STDOUT:   %struct: %struct_type.n.44a = struct_value (%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.3bd: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Box.val: %Box.897 = struct_value (%int_1.68a) [concrete]
// CHECK:STDOUT:   %.ff5: ref %Box.897 = temporary invalid, %Box.val [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_30.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_30.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4d6: %SubobjectDestroy.type = facet_value %Box.897, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b36: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.4d6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c41: %Destroy.type = facet_value %Box.897, (%DestroyImpl.impl_witness.b36, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .C = %C.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.decl: type = class_decl @C [concrete = constants.%C] {} {}
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc22_30.1: %struct_type.n.44a = struct_literal (%int_1) [concrete = constants.%struct]
// CHECK:STDOUT:   %impl.elem0.loc22: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc22_30.1: <bound method> = bound_method %int_1, %impl.elem0.loc22 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc22: <specific function> = specific_function %impl.elem0.loc22, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc22_30.2: <bound method> = bound_method %int_1, %specific_fn.loc22 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc22_30.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc22_30.2: init %i32 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc22_30.3: ref %Box.897 = temporary_storage
// CHECK:STDOUT:   %.loc22_30.4: ref %i32 = class_element_access %.loc22_30.3, element0
// CHECK:STDOUT:   %.loc22_30.5: init %i32 to %.loc22_30.4 = in_place_init %.loc22_30.2 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc22_30.6: init %Box.897 to %.loc22_30.3 = class_init (%.loc22_30.5) [concrete = constants.%Box.val]
// CHECK:STDOUT:   %.loc22_30.7: init %Box.897 = converted %.loc22_30.1, %.loc22_30.6 [concrete = constants.%Box.val]
// CHECK:STDOUT:   %.loc22_30.8: ref %Box.897 = temporary %.loc22_30.3, %.loc22_30.7 [concrete = constants.%.ff5]
// CHECK:STDOUT:   %.loc22_30.9: %Box.897 = acquire_value %.loc22_30.8 [concrete = constants.%Box.val]
// CHECK:STDOUT:   %.loc22_19: type = splice_block %Box [concrete = constants.%Box.897] {
// CHECK:STDOUT:     %Box.ref: %Box.type = name_ref Box, file.%Box.decl [concrete = constants.%Box.generic]
// CHECK:STDOUT:     %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %C.ref: type = name_ref C, imports.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %Box: type = class_type @Box, @Box(constants.%C) [concrete = constants.%Box.897]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b: %Box.897 = wrapper_binding b, %.loc22_30.9
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.2ba = value_binding_pattern b [concrete = constants.%b.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc22_30.1: %Destroy.type = facet_value constants.%Box.897, (constants.%DestroyImpl.impl_witness.b36, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.c41]
// CHECK:STDOUT:   %.loc22_30.10: %Destroy.type = converted constants.%Box.897, %Destroy.facet.loc22_30.1 [concrete = constants.%Destroy.facet.c41]
// CHECK:STDOUT:   %Destroy.facet.loc22_30.2: %Destroy.type = facet_value constants.%Box.897, (constants.%DestroyImpl.impl_witness.b36, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.c41]
// CHECK:STDOUT:   %.loc22_30.11: %Destroy.type = converted constants.%Box.897, %Destroy.facet.loc22_30.2 [concrete = constants.%Destroy.facet.c41]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc22_30.8)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_30.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_30.2(%self.param: ref %struct_type.n.4d4) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc22_30.1: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc22_30.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc22_30.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc22_30.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc22_30.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc22_30.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc22_30.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc22_30.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_30.3(%self.param: ref %Box.897) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %n.ref: %Box.elem.7bd = name_ref n, @Box.%field_decl [concrete = @Box.%field_decl]
// CHECK:STDOUT:   %.loc22_30.1: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc22_30.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc22_30.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc22_30.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc22_30.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc22_30.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc22_30.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc22_30.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_error_in_specific_formed_in_caller.carbon = $fail_error_in_specific_formed_in_caller
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Bad.type: type = fn_type @Bad [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Bad: %Bad.type = struct_value () [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = value_binding_pattern n [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.type: type = cpp_overload_set_type @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.0a2: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk.type: type = fn_type @Make__carbon_thunk [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk: %Make__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %C.Get.cpp_overload_set.type: type = cpp_overload_set_type @C.Get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Get.cpp_overload_set.value: %C.Get.cpp_overload_set.type = cpp_overload_set_value @C.Get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Get__carbon_thunk.type: type = fn_type @Get__carbon_thunk [concrete]
// CHECK:STDOUT:   %Get__carbon_thunk: %Get__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Bad.specific_fn: <specific function> = specific_function %Bad, @Bad(%C) [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %C.cpp_destructor.type: type = fn_type @C.cpp_destructor [concrete]
// CHECK:STDOUT:   %C.cpp_destructor: %C.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.fe1: <witness> = custom_witness (%C.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.e40: %SubobjectDestroy.type = facet_value %C, (%custom_witness.fe1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.eb3: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.e40) [concrete]
// CHECK:STDOUT:   %Destroy.facet.4e04ce.1: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.eb3, %custom_witness.fe1) [concrete]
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
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .C = %C.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.decl: type = class_decl @C [concrete = constants.%C] {} {}
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete = constants.%C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   %Make__carbon_thunk.decl: %Make__carbon_thunk.type = fn_decl @Make__carbon_thunk [concrete = constants.%Make__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.Get.cpp_overload_set.value: %C.Get.cpp_overload_set.type = cpp_overload_set_value @C.Get.cpp_overload_set [concrete = constants.%C.Get.cpp_overload_set.value]
// CHECK:STDOUT:   %Get__carbon_thunk.decl: %Get__carbon_thunk.type = fn_decl @Get__carbon_thunk [concrete = constants.%Get__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.7d7: @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.543) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.9b8)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.174 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.7d7), @Int.as.AddWith.impl.d0c [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%c.param: ref %C) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref.loc35: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %C.ref.loc35: type = name_ref C, imports.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:   %Make.ref: %C.Make.cpp_overload_set.type = name_ref Make, imports.%C.Make.cpp_overload_set.value [concrete = constants.%C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   %.loc35_27.1: ref %C = temporary_storage
// CHECK:STDOUT:   %addr: %ptr.0a2 = addr_of %.loc35_27.1
// CHECK:STDOUT:   %Make__carbon_thunk.call: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl(%addr)
// CHECK:STDOUT:   %.loc35_27.2: init %C to %.loc35_27.1 = mark_in_place_init %Make__carbon_thunk.call
// CHECK:STDOUT:   %.loc35_27.3: ref %C = temporary %.loc35_27.1, %.loc35_27.2
// CHECK:STDOUT:   %Get.ref: %C.Get.cpp_overload_set.type = name_ref Get, imports.%C.Get.cpp_overload_set.value [concrete = constants.%C.Get.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc35_28: <bound method> = bound_method %.loc35_27.3, %Get.ref
// CHECK:STDOUT:   %.loc35_27.4: %C = acquire_value %.loc35_27.3
// CHECK:STDOUT:   %Get__carbon_thunk.call: init %i32 = call imports.%Get__carbon_thunk.decl(%.loc35_27.4)
// CHECK:STDOUT:   %Bad.ref: %Bad.type = name_ref Bad, file.%Bad.decl [concrete = constants.%Bad]
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %.loc35_41: %C = ref_tag %c.ref
// CHECK:STDOUT:   %Bad.specific_fn: <specific function> = specific_function %Bad.ref, @Bad(constants.%C) [concrete = constants.%Bad.specific_fn]
// CHECK:STDOUT:   %Bad.call: init %i32 = call %Bad.specific_fn(%c.ref)
// CHECK:STDOUT:   %impl.elem1: %.abe = impl_witness_access constants.%AddWith.impl_witness.d3a, element1 [concrete = constants.%Int.as.AddWith.impl.Op.f9e]
// CHECK:STDOUT:   %bound_method.loc35_35.1: <bound method> = bound_method %Get__carbon_thunk.call, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc35: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.3df]
// CHECK:STDOUT:   %bound_method.loc35_35.2: <bound method> = bound_method %Get__carbon_thunk.call, %specific_fn.loc35
// CHECK:STDOUT:   %.loc35_33.1: %i32 = value_of_initializer %Get__carbon_thunk.call
// CHECK:STDOUT:   %.loc35_33.2: %i32 = converted %Get__carbon_thunk.call, %.loc35_33.1
// CHECK:STDOUT:   %.loc35_46.1: %i32 = value_of_initializer %Bad.call
// CHECK:STDOUT:   %.loc35_46.2: %i32 = converted %Bad.call, %.loc35_46.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc35_35.2(%.loc35_33.2, %.loc35_46.2)
// CHECK:STDOUT:   %.loc35_35.1: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc35_35.2: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc35_35.1
// CHECK:STDOUT:   %i32.loc35: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %n: %i32 = wrapper_binding n, %.loc35_35.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = value_binding_pattern n [concrete = constants.%n.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc35_27.1: %Destroy.type = facet_value constants.%C, (constants.%DestroyImpl.impl_witness.eb3, constants.%custom_witness.fe1) [concrete = constants.%Destroy.facet.4e04ce.1]
// CHECK:STDOUT:   %.loc35_27.5: %Destroy.type = converted constants.%C, %Destroy.facet.loc35_27.1 [concrete = constants.%Destroy.facet.4e04ce.1]
// CHECK:STDOUT:   %Destroy.facet.loc35_27.2: %Destroy.type = facet_value constants.%C, (constants.%DestroyImpl.impl_witness.eb3, constants.%custom_witness.fe1) [concrete = constants.%Destroy.facet.4e04ce.1]
// CHECK:STDOUT:   %.loc35_27.6: %Destroy.type = converted constants.%C, %Destroy.facet.loc35_27.2 [concrete = constants.%Destroy.facet.4e04ce.1]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc35_27.3)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- pack_iterations_formed_in_caller.carbon = $pack_iterations_formed_in_caller
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasV.type: type = facet_type <@HasV> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %HasV.impl_witness: <witness> = impl_witness @i32.as.HasV.impl.%HasV.impl_witness_table [concrete]
// CHECK:STDOUT:   %HasV.facet: %HasV.type = facet_value %i32, (%HasV.impl_witness) [concrete]
// CHECK:STDOUT:   %Pack.type: type = fn_type @Pack [concrete]
// CHECK:STDOUT:   %Pack: %Pack.type = struct_value () [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %n.patt.1b2: %pattern_type.d94 = value_binding_pattern n [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %As.type.b93: type = facet_type <@As, @As(%i32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.396: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.753(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.84a: %Core.IntLiteral.as.As.impl.Convert.type.396 = struct_value () [symbolic]
// CHECK:STDOUT:   %As.impl_witness.e09: <witness> = impl_witness imports.%As.impl_witness_table.1c2, @Core.IntLiteral.as.As.impl.753(%int_32) [concrete]
// CHECK:STDOUT:   %As.facet: %As.type.b93 = facet_value Core.IntLiteral, (%As.impl_witness.e09) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.2be: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%i32, %As.facet) [concrete]
// CHECK:STDOUT:   %.979: type = fn_type_with_self_type %As.WithSelf.Convert.type.2be, %As.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.2b0: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.753(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.94f: %Core.IntLiteral.as.As.impl.Convert.type.2b0 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound.022: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.As.impl.Convert.94f [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.As.impl.Convert.94f, @Core.IntLiteral.as.As.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.5c4: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound.c48: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.As.impl.Convert.94f [concrete]
// CHECK:STDOUT:   %bound_method.c61: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %pack_type.8f6: type = pack_type type, %int_2.ecc [concrete]
// CHECK:STDOUT:   %.49c: %pack_type.8f6 = pack_value (%i32, %i32) [concrete]
// CHECK:STDOUT:   %pack_type.c7c: type = pack_type %HasV.type, %int_2.ecc [concrete]
// CHECK:STDOUT:   %.5d4b: %pack_type.c7c = pack_value (%HasV.facet, %HasV.facet) [concrete]
// CHECK:STDOUT:   %pack_type.d65: type = pack_type %.5d4b, %int_2.ecc [concrete]
// CHECK:STDOUT:   %Pack.specific_fn: <specific function> = specific_function %Pack, @Pack(%C, %int_2.ecc, %.5d4b) [concrete]
// CHECK:STDOUT:   %.1bd: %pack_type.d65 = pack_value (%int_1.68a, %int_2.2e0) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.9e0: @Core.IntLiteral.as.As.impl.753.%Core.IntLiteral.as.As.impl.Convert.type (%Core.IntLiteral.as.As.impl.Convert.type.396) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.As.impl.753.%Core.IntLiteral.as.As.impl.Convert (constants.%Core.IntLiteral.as.As.impl.Convert.84a)]
// CHECK:STDOUT:   %As.impl_witness_table.1c2 = impl_witness_table (%Core.import_ref.9e0), @Core.IntLiteral.as.As.impl.753 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%c.param: ref %C) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Pack.ref: %Pack.type = name_ref Pack, file.%Pack.decl [concrete = constants.%Pack]
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %.loc33_21: %C = ref_tag %c.ref
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %i32.loc33_33: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %impl.elem0.loc33_30: %.979 = impl_witness_access constants.%As.impl_witness.e09, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.94f]
// CHECK:STDOUT:   %bound_method.loc33_30.1: <bound method> = bound_method %int_1, %impl.elem0.loc33_30 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound.022]
// CHECK:STDOUT:   %specific_fn.loc33_30: <specific function> = specific_function %impl.elem0.loc33_30, @Core.IntLiteral.as.As.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc33_30.2: <bound method> = bound_method %int_1, %specific_fn.loc33_30 [concrete = constants.%bound_method.5c4]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call.loc33_30: init %i32 = call %bound_method.loc33_30.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc33_30.1: %i32 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call.loc33_30 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc33_30.2: %i32 = converted %int_1, %.loc33_30.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %int_2.loc33_38: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %i32.loc33_43: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %impl.elem0.loc33_40: %.979 = impl_witness_access constants.%As.impl_witness.e09, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.94f]
// CHECK:STDOUT:   %bound_method.loc33_40.1: <bound method> = bound_method %int_2.loc33_38, %impl.elem0.loc33_40 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound.c48]
// CHECK:STDOUT:   %specific_fn.loc33_40: <specific function> = specific_function %impl.elem0.loc33_40, @Core.IntLiteral.as.As.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc33_40.2: <bound method> = bound_method %int_2.loc33_38, %specific_fn.loc33_40 [concrete = constants.%bound_method.c61]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call.loc33_40: init %i32 = call %bound_method.loc33_40.2(%int_2.loc33_38) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc33_40.1: %i32 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call.loc33_40 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc33_40.2: %i32 = converted %int_2.loc33_38, %.loc33_40.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc33_30.3: %tuple.type.35f = pack_literal (%.loc33_30.2, %.loc33_40.2)
// CHECK:STDOUT:   %int_2.loc33_46.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc33_46.1: %pack_type.8f6 = pack_value (constants.%i32, constants.%i32) [concrete = constants.%.49c]
// CHECK:STDOUT:   %int_2.loc33_46.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc33_46.2: %pack_type.8f6 = pack_value (constants.%i32, constants.%i32) [concrete = constants.%.49c]
// CHECK:STDOUT:   %HasV.facet.loc33_46.1: %HasV.type = facet_value constants.%i32, (constants.%HasV.impl_witness) [concrete = constants.%HasV.facet]
// CHECK:STDOUT:   %.loc33_46.3: %HasV.type = converted constants.%i32, %HasV.facet.loc33_46.1 [concrete = constants.%HasV.facet]
// CHECK:STDOUT:   %HasV.facet.loc33_46.2: %HasV.type = facet_value constants.%i32, (constants.%HasV.impl_witness) [concrete = constants.%HasV.facet]
// CHECK:STDOUT:   %.loc33_46.4: %HasV.type = converted constants.%i32, %HasV.facet.loc33_46.2 [concrete = constants.%HasV.facet]
// CHECK:STDOUT:   %.loc33_46.5: %pack_type.c7c = pack_value (%.loc33_46.3, %.loc33_46.4) [concrete = constants.%.5d4b]
// CHECK:STDOUT:   %.loc33_46.6: %pack_type.c7c = converted constants.%.49c, %.loc33_46.5 [concrete = constants.%.5d4b]
// CHECK:STDOUT:   %Pack.specific_fn: <specific function> = specific_function %Pack.ref, @Pack(constants.%C, constants.%int_2.ecc, constants.%.5d4b) [concrete = constants.%Pack.specific_fn]
// CHECK:STDOUT:   %.loc33_30.4: %pack_type.d65 = pack_value (%.loc33_30.2, %.loc33_40.2) [concrete = constants.%.1bd]
// CHECK:STDOUT:   %.loc33_30.5: %pack_type.d65 = converted %.loc33_30.3, %.loc33_30.4 [concrete = constants.%.1bd]
// CHECK:STDOUT:   %Pack.call: init %i32 = call %Pack.specific_fn(%c.ref, %.loc33_30.5)
// CHECK:STDOUT:   %.loc33_46.7: %i32 = value_of_initializer %Pack.call
// CHECK:STDOUT:   %.loc33_46.8: %i32 = converted %Pack.call, %.loc33_46.7
// CHECK:STDOUT:   %i32.loc33_10: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %n: %i32 = wrapper_binding n, %.loc33_46.8
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = value_binding_pattern n [concrete = constants.%n.patt.1b2]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
