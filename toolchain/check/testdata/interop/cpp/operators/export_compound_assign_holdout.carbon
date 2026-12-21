// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_compound_assign_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_compound_assign_holdout.carbon

// --- generic_derived_cpp_class.carbon
library "[[@TEST_NAME]]";

import Cpp;

base class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value += n; }
}

inline Cpp '''
struct D : Carbon::Meters {};
inline D MakeD(int v) { return {Carbon::Meters::Make(v)}; }
''';

fn Accumulate[T: Core.AddAssignWith(i32)](ref t: T, n: i32) {
  t += n;
}

// No Carbon impl has `Self` `Cpp.D`, so the witness comes from C++, which
// reaches the base's export by a derived-to-base conversion of the object.
fn Run() -> i32 {
  var d: Cpp.D = Cpp.MakeD(40);
  //@dump-sem-ir-begin
  Accumulate(ref d, 2);
  //@dump-sem-ir-end
  return d.value;
}

// --- generic_carbon_class_cpp_operand.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct X { int v; };
inline X MakeX(int v) { return {v}; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddAssignWith(Cpp.X) {
  fn Op(ref self, x: Cpp.X) { self.value += x.v; }
}

inline Cpp '''
inline int AddInCpp(int a, int b) {
  Carbon::Meters m = Carbon::Meters::Make(a);
  m += MakeX(b);
  return m.value;
}
''';

fn AccumulateX[T: Core.AddAssignWith(Cpp.X)](ref t: T, x: Cpp.X) {
  t += x;
}

// C++ used `m += x` above, so impl lookup also asks C++. The `&`-qualified
// export is not viable for a Carbon object, so the Carbon impl's witness is
// used.
fn Run() -> i32 {
  var m: Meters = Meters.Make(1);
  //@dump-sem-ir-begin
  AccumulateX(ref m, Cpp.MakeX(2));
  //@dump-sem-ir-end
  return m.value + Cpp.AddInCpp(30, 12);
}

// --- fail_impl_missing_op.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

// CHECK:STDERR:        ╭─┤ fail_impl_missing_op.carbon:[[@LINE+13]]:1
// CHECK:STDERR: ->     │ impl Meters as Core.AddAssignWith(i32) {}
// CHECK:STDERR:        · ━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·      ┗━━┫ error: missing implementation of Op in impl of interface AddAssignWith
// CHECK:STDERR:        ·         ┃        [ImplMissingFunction]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/arithmetic.carbon
// CHECK:STDERR:        │   fn Op(ref self, other: Other);
// CHECK:STDERR:        ·   ───────────────┬──────────────
// CHECK:STDERR:        ·                  ╰──┤ associated function Op declared here
// CHECK:STDERR:        ·                     │ [AssociatedFunctionHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl Meters as Core.AddAssignWith(i32) {}

inline Cpp '''
inline void AddWithBrokenImpl() {
  Carbon::Meters m = Carbon::Meters::Make(1);
  // CHECK:STDERR:        ╭─┤ fail_impl_missing_op.carbon:[[@LINE+6]]:5
  // CHECK:STDERR: ->     │   m += 2;
  // CHECK:STDERR:        ·   ─ ┳  ─
  // CHECK:STDERR:        ·     ┗━━┫ error: no viable overloaded '+=' [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  m += 2;
}
''';

// CHECK:STDOUT: --- generic_derived_cpp_class.carbon = $generic_derived_cpp_class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.1ad: type = facet_type <@AddAssignWith, @AddAssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %Accumulate.type: type = fn_type @Accumulate [concrete]
// CHECK:STDOUT:   %Accumulate: %Accumulate.type = struct_value () [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %Meters.Op.type: type = fn_type @Meters.Op [concrete]
// CHECK:STDOUT:   %Meters.Op: %Meters.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.558: <witness> = custom_witness (%Meters.Op), @AddAssignWith, @AddAssignWith(%i32) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.f21: %AddAssignWith.type.1ad = facet_value %D, (%custom_witness.558) [concrete]
// CHECK:STDOUT:   %Accumulate.specific_fn: <specific function> = specific_function %Accumulate, @Accumulate(%AddAssignWith.facet.f21) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8a6: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.a55: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Accumulate.ref: %Accumulate.type = name_ref Accumulate, file.%Accumulate.decl [concrete = constants.%Accumulate]
// CHECK:STDOUT:   %d.ref.loc28: ref %D = name_ref d, %d
// CHECK:STDOUT:   %.loc28_14: %D = ref_tag %d.ref.loc28
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AddAssignWith.facet.loc28_22.1: %AddAssignWith.type.1ad = facet_value constants.%D, (constants.%custom_witness.558) [concrete = constants.%AddAssignWith.facet.f21]
// CHECK:STDOUT:   %.loc28_22.1: %AddAssignWith.type.1ad = converted constants.%D, %AddAssignWith.facet.loc28_22.1 [concrete = constants.%AddAssignWith.facet.f21]
// CHECK:STDOUT:   %AddAssignWith.facet.loc28_22.2: %AddAssignWith.type.1ad = facet_value constants.%D, (constants.%custom_witness.558) [concrete = constants.%AddAssignWith.facet.f21]
// CHECK:STDOUT:   %.loc28_22.2: %AddAssignWith.type.1ad = converted constants.%D, %AddAssignWith.facet.loc28_22.2 [concrete = constants.%AddAssignWith.facet.f21]
// CHECK:STDOUT:   %Accumulate.specific_fn: <specific function> = specific_function %Accumulate.ref, @Accumulate(constants.%AddAssignWith.facet.f21) [concrete = constants.%Accumulate.specific_fn]
// CHECK:STDOUT:   %impl.elem0.loc28: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc28_21.1: <bound method> = bound_method %int_2, %impl.elem0.loc28 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8a6]
// CHECK:STDOUT:   %specific_fn.loc28: <specific function> = specific_function %impl.elem0.loc28, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc28_21.2: <bound method> = bound_method %int_2, %specific_fn.loc28 [concrete = constants.%bound_method.a55]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc28: init %i32 = call %bound_method.loc28_21.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc28_21.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc28 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc28_21.2: %i32 = converted %int_2, %.loc28_21.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %Accumulate.call: init %empty_tuple.type = call %Accumulate.specific_fn(%d.ref.loc28, %.loc28_21.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_carbon_class_cpp_operand.carbon = $generic_carbon_class_cpp_operand
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.04b: type = facet_type <@AddAssignWith, @AddAssignWith(%X)> [concrete]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.dab: <witness> = impl_witness @Meters.as.AddAssignWith.impl.%AddAssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.0d8: %AddAssignWith.type.04b = facet_value %Meters, (%AddAssignWith.impl_witness.dab) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %AccumulateX.type: type = fn_type @AccumulateX [concrete]
// CHECK:STDOUT:   %AccumulateX: %AccumulateX.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %MakeX.cpp_overload_set.type: type = cpp_overload_set_type @MakeX.cpp_overload_set [concrete]
// CHECK:STDOUT:   %MakeX.cpp_overload_set.value: %MakeX.cpp_overload_set.type = cpp_overload_set_value @MakeX.cpp_overload_set [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %ptr.ca1: type = ptr_type %X [concrete]
// CHECK:STDOUT:   %MakeX__carbon_thunk.type: type = fn_type @MakeX__carbon_thunk [concrete]
// CHECK:STDOUT:   %MakeX__carbon_thunk: %MakeX__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8a6: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.a55: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %AccumulateX.specific_fn: <specific function> = specific_function %AccumulateX, @AccumulateX(%AddAssignWith.facet.0d8) [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %X.cpp_destructor.type: type = fn_type @X.cpp_destructor [concrete]
// CHECK:STDOUT:   %X.cpp_destructor: %X.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.fe1: <witness> = custom_witness (%X.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.87a: %SubobjectDestroy.type = facet_value %X, (%custom_witness.fe1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.63f: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.87a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7b9: %Destroy.type = facet_value %X, (%DestroyImpl.impl_witness.63f, %custom_witness.fe1) [concrete]
// CHECK:STDOUT:   %AddInCpp.cpp_overload_set.type: type = cpp_overload_set_type @AddInCpp.cpp_overload_set [concrete]
// CHECK:STDOUT:   %AddInCpp.cpp_overload_set.value: %AddInCpp.cpp_overload_set.type = cpp_overload_set_value @AddInCpp.cpp_overload_set [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .X = %X.decl
// CHECK:STDOUT:     .MakeX = %MakeX.cpp_overload_set.value
// CHECK:STDOUT:     .AddInCpp = %AddInCpp.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %X.decl: type = class_decl @X [concrete = constants.%X] {} {}
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %MakeX.cpp_overload_set.value: %MakeX.cpp_overload_set.type = cpp_overload_set_value @MakeX.cpp_overload_set [concrete = constants.%MakeX.cpp_overload_set.value]
// CHECK:STDOUT:   %MakeX__carbon_thunk.decl: %MakeX__carbon_thunk.type = fn_decl @MakeX__carbon_thunk [concrete = constants.%MakeX__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %AddInCpp.cpp_overload_set.value: %AddInCpp.cpp_overload_set.type = cpp_overload_set_value @AddInCpp.cpp_overload_set [concrete = constants.%AddInCpp.cpp_overload_set.value]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AccumulateX.ref: %AccumulateX.type = name_ref AccumulateX, file.%AccumulateX.decl [concrete = constants.%AccumulateX]
// CHECK:STDOUT:   %m.ref.loc37: ref %Meters = name_ref m, %m
// CHECK:STDOUT:   %.loc37_15: %Meters = ref_tag %m.ref.loc37
// CHECK:STDOUT:   %Cpp.ref.loc37: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %MakeX.ref: %MakeX.cpp_overload_set.type = name_ref MakeX, imports.%MakeX.cpp_overload_set.value [concrete = constants.%MakeX.cpp_overload_set.value]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc37_33.1: ref %X = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc37: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc37_32.1: <bound method> = bound_method %int_2, %impl.elem0.loc37 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8a6]
// CHECK:STDOUT:   %specific_fn.loc37: <specific function> = specific_function %impl.elem0.loc37, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc37_32.2: <bound method> = bound_method %int_2, %specific_fn.loc37 [concrete = constants.%bound_method.a55]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc37: init %i32 = call %bound_method.loc37_32.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc37_32.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc37 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc37_32.2: %i32 = converted %int_2, %.loc37_32.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %addr: %ptr.ca1 = addr_of %.loc37_33.1
// CHECK:STDOUT:   %MakeX__carbon_thunk.call: init %empty_tuple.type = call imports.%MakeX__carbon_thunk.decl(%.loc37_32.2, %addr)
// CHECK:STDOUT:   %.loc37_33.2: init %X to %.loc37_33.1 = mark_in_place_init %MakeX__carbon_thunk.call
// CHECK:STDOUT:   %AddAssignWith.facet.loc37_34.1: %AddAssignWith.type.04b = facet_value constants.%Meters, (constants.%AddAssignWith.impl_witness.dab) [concrete = constants.%AddAssignWith.facet.0d8]
// CHECK:STDOUT:   %.loc37_34.1: %AddAssignWith.type.04b = converted constants.%Meters, %AddAssignWith.facet.loc37_34.1 [concrete = constants.%AddAssignWith.facet.0d8]
// CHECK:STDOUT:   %AddAssignWith.facet.loc37_34.2: %AddAssignWith.type.04b = facet_value constants.%Meters, (constants.%AddAssignWith.impl_witness.dab) [concrete = constants.%AddAssignWith.facet.0d8]
// CHECK:STDOUT:   %.loc37_34.2: %AddAssignWith.type.04b = converted constants.%Meters, %AddAssignWith.facet.loc37_34.2 [concrete = constants.%AddAssignWith.facet.0d8]
// CHECK:STDOUT:   %AccumulateX.specific_fn: <specific function> = specific_function %AccumulateX.ref, @AccumulateX(constants.%AddAssignWith.facet.0d8) [concrete = constants.%AccumulateX.specific_fn]
// CHECK:STDOUT:   %.loc37_33.3: ref %X = temporary %.loc37_33.1, %.loc37_33.2
// CHECK:STDOUT:   %.loc37_33.4: %X = acquire_value %.loc37_33.3
// CHECK:STDOUT:   %AccumulateX.call: init %empty_tuple.type = call %AccumulateX.specific_fn(%m.ref.loc37, %.loc37_33.4)
// CHECK:STDOUT:   %Destroy.facet.loc37_33.1: %Destroy.type = facet_value constants.%X, (constants.%DestroyImpl.impl_witness.63f, constants.%custom_witness.fe1) [concrete = constants.%Destroy.facet.7b9]
// CHECK:STDOUT:   %.loc37_33.5: %Destroy.type = converted constants.%X, %Destroy.facet.loc37_33.1 [concrete = constants.%Destroy.facet.7b9]
// CHECK:STDOUT:   %Destroy.facet.loc37_33.2: %Destroy.type = facet_value constants.%X, (constants.%DestroyImpl.impl_witness.63f, constants.%custom_witness.fe1) [concrete = constants.%Destroy.facet.7b9]
// CHECK:STDOUT:   %.loc37_33.6: %Destroy.type = converted constants.%X, %Destroy.facet.loc37_33.2 [concrete = constants.%Destroy.facet.7b9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc37: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc37_33.3)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
