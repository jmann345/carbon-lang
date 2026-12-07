// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/union.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/union.carbon

// A Carbon `union` exports to C++ as a genuine union (docs/design/unions.md,
// "Exporting Carbon unions to C++"; fork/unions/plan.md UN-2, D-UN-8): the
// record is created with `TagTypeKind::Union`, Carbon supplies the layout
// (size and alignment from the `CustomLayoutType` block, offset zero for every
// field), no `final` attribute and no destructor declaration are attached, and
// methods export as for classes. The `static_assert`s are the layout arbiter:
// they run in the embedded Clang, so a wrong tag kind fails `__is_union` and a
// layout disagreement fails `sizeof`/`alignof`, both as compile failures of
// this test. Passing an exported union by value INTO C++ is probed separately
// in union_by_value.carbon.

// --- exported.carbon
library "[[@TEST_NAME]]";
import Cpp;

union Wide {
  var lo: i32;
  var both: i64;
  fn Low(self) -> i32 { return self.lo; }
}

inline Cpp '''
static_assert(__is_union(Carbon::Wide), "kind");
static_assert(sizeof(Carbon::Wide) == 8 && alignof(Carbon::Wide) == 8,
              "layout");

int Use(Carbon::Wide* w) {
  w->lo = 3;
  return w->Low();
}

Carbon::Wide MakeWide(int v) {
  Carbon::Wide w;
  w.lo = v;
  return w;
}
''';

fn F() -> i32 {
  //@dump-sem-ir-begin
  var w: Wide = Cpp.MakeWide(1);
  return Cpp.Use(&w);
  //@dump-sem-ir-end
}

// --- static_method.carbon
library "[[@TEST_NAME]]";
import Cpp;

// The union as a C++ name scope (`Carbon::Wide::Zero`), the entry the UN-1
// placeholder guarded in `ExportNameScopeToCpp`.
union Wide {
  var lo: i32;
  var both: i64;
  fn Zero() -> i32 { return 0; }
}

inline Cpp '''
int CallZero() { return Carbon::Wide::Zero(); }
''';

fn F() -> i32 {
  //@dump-sem-ir-begin
  return Cpp.CallZero();
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- exported.carbon = $exported
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Wide: type = class_type @Wide [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Wide.elem.98a: type = unbound_element_type %Wide, %i32 [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Wide.elem.185: type = unbound_element_type %Wide, %i64 [concrete]
// CHECK:STDOUT:   %pattern_type.f3d: type = pattern_type %Wide [concrete]
// CHECK:STDOUT:   %.277: type = custom_layout_type {size=8, align=8, .lo@0: %i32, .both@0: %i64} [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.e8f: type = ptr_type %T.67d [symbolic]
// CHECK:STDOUT:   %w.patt.f4a: %pattern_type.f3d = ref_binding_pattern w [concrete]
// CHECK:STDOUT:   %w.var_patt: %pattern_type.f3d = var_pattern %w.patt.f4a [concrete]
// CHECK:STDOUT:   %MakeWide.cpp_overload_set.type: type = cpp_overload_set_type @MakeWide.cpp_overload_set [concrete]
// CHECK:STDOUT:   %MakeWide.cpp_overload_set.value: %MakeWide.cpp_overload_set.type = cpp_overload_set_value @MakeWide.cpp_overload_set [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %ptr.567: type = ptr_type %Wide [concrete]
// CHECK:STDOUT:   %MakeWide__carbon_thunk.type: type = fn_type @MakeWide__carbon_thunk [concrete]
// CHECK:STDOUT:   %MakeWide__carbon_thunk: %MakeWide__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Use.cpp_overload_set.type: type = cpp_overload_set_type @Use.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Use.cpp_overload_set.value: %Use.cpp_overload_set.type = cpp_overload_set_value @Use.cpp_overload_set [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.220e40.1: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.61e: <witness> = lookup_impl_witness %ptr.e8f, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.18b: <witness> = lookup_impl_witness %ptr.e8f, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.5f3: %Destroy.type = facet_value %ptr.e8f, (%SubobjectDestroy.lookup_impl_witness.61e, %DestroyImpl.lookup_impl_witness.18b) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.dac: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.5f3) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.type.b0c: type = fn_type @ptr.as.OptionalStorage.impl.Some, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.bf1: %ptr.as.OptionalStorage.impl.Some.type.b0c = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.b24: <witness> = lookup_impl_witness %MaybeUnformed.dac, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.9d7: <witness> = lookup_impl_witness %MaybeUnformed.dac, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.3db: %Destroy.type = facet_value %MaybeUnformed.dac, (%SubobjectDestroy.lookup_impl_witness.b24, %DestroyImpl.lookup_impl_witness.9d7) [symbolic]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.777: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.110, @ptr.as.OptionalStorage.impl(%Wide) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.31a: %OptionalStorage.type = facet_value %ptr.567, (%OptionalStorage.impl_witness.777) [concrete]
// CHECK:STDOUT:   %Optional.92f: type = class_type @Optional, @Optional(%OptionalStorage.facet.31a) [concrete]
// CHECK:STDOUT:   %Use__carbon_thunk.type: type = fn_type @Use__carbon_thunk [concrete]
// CHECK:STDOUT:   %Use__carbon_thunk: %Use__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.55d: type = facet_type <@ImplicitAs, @ImplicitAs(%Optional.92f)> [concrete]
// CHECK:STDOUT:   %OptionalAs.type.5bd: type = facet_type <@OptionalAs, @OptionalAs(%T.220e40.1)> [symbolic]
// CHECK:STDOUT:   %U.c66: %OptionalAs.type.5bd = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.c47: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.0c0(%T.220e40.1, %U.c66) [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.f83: %U.as_type.as.ImplicitAs.impl.Convert.type.c47 = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.type.851: type = facet_type <@OptionalAs, @OptionalAs(%OptionalStorage.facet.31a)> [concrete]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.type.b2a: type = fn_type @T.as_type.as.OptionalAs.impl.Convert, @T.as_type.as.OptionalAs.impl(%T.220e40.1) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.c36: %T.as_type.as.OptionalAs.impl.Convert.type.b2a = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.impl_witness.db5: <witness> = impl_witness imports.%OptionalAs.impl_witness_table.98f, @T.as_type.as.OptionalAs.impl(%OptionalStorage.facet.31a) [concrete]
// CHECK:STDOUT:   %OptionalAs.facet: %OptionalAs.type.851 = facet_value %ptr.567, (%OptionalAs.impl_witness.db5) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.944: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.653, @U.as_type.as.ImplicitAs.impl.0c0(%OptionalStorage.facet.31a, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.094: %ImplicitAs.type.55d = facet_value %ptr.567, (%ImplicitAs.impl_witness.944) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6f6: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Optional.92f, %ImplicitAs.facet.094) [concrete]
// CHECK:STDOUT:   %.ef6e: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6f6, %ImplicitAs.facet.094 [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.896: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.0c0(%OptionalStorage.facet.31a, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.63e: %U.as_type.as.ImplicitAs.impl.Convert.type.896 = struct_value () [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %U.as_type.as.ImplicitAs.impl.Convert.63e, @U.as_type.as.ImplicitAs.impl.Convert.2(%OptionalStorage.facet.31a, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc30 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.54c: %SubobjectDestroy.type = facet_value %Optional.92f, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.9ac: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.54c) [concrete]
// CHECK:STDOUT:   %Destroy.facet.ddc: %Destroy.type = facet_value %Optional.92f, (%custom_witness.b80ef6.4, %DestroyImpl.impl_witness.9ac) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc29_3.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.5: %SubobjectDestroy.WithSelf.Op.type.6870fd.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc29_3.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc29_3.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.0fb: %SubobjectDestroy.type = facet_value %i64, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.92e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.0fb) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e95: %Destroy.type = facet_value %i64, (%custom_witness.b80ef6.6, %DestroyImpl.impl_witness.92e) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.046: %Destroy.type = facet_value %i32, (%custom_witness.b80ef6.5, %DestroyImpl.impl_witness.077) [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.8d5: %SubobjectDestroy.type = facet_value %Wide, (%custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d3a: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a5e, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.8d5) [concrete]
// CHECK:STDOUT:   %Destroy.facet.f02: %Destroy.type = facet_value %Wide, (%custom_witness.b80ef6.8, %DestroyImpl.impl_witness.d3a) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .MakeWide = %MakeWide.cpp_overload_set.value
// CHECK:STDOUT:     .Use = %Use.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MakeWide.cpp_overload_set.value: %MakeWide.cpp_overload_set.type = cpp_overload_set_value @MakeWide.cpp_overload_set [concrete = constants.%MakeWide.cpp_overload_set.value]
// CHECK:STDOUT:   %MakeWide__carbon_thunk.decl: %MakeWide__carbon_thunk.type = fn_decl @MakeWide__carbon_thunk [concrete = constants.%MakeWide__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.e474: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e474), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Use.cpp_overload_set.value: %Use.cpp_overload_set.type = cpp_overload_set_value @Use.cpp_overload_set [concrete = constants.%Use.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.import_ref.11c: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.3db)]
// CHECK:STDOUT:   %Core.import_ref.814 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.470: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some.type (%ptr.as.OptionalStorage.impl.Some.type.b0c) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some (constants.%ptr.as.OptionalStorage.impl.Some.bf1)]
// CHECK:STDOUT:   %Core.import_ref.322 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.0e8 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.713 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.110 = impl_witness_table (%Core.import_ref.11c, %Core.import_ref.814, %Core.import_ref.470, %Core.import_ref.322, %Core.import_ref.0e8, %Core.import_ref.713), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d0: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a5e = impl_witness_table (%Core.import_ref.74d0), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Use__carbon_thunk.decl: %Use__carbon_thunk.type = fn_decl @Use__carbon_thunk [concrete = constants.%Use__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %.loc30_20.1: type = splice_block %Optional [concrete = constants.%Optional.92f] {
// CHECK:STDOUT:       %OptionalStorage.facet: %OptionalStorage.type = facet_value constants.%ptr.567, (constants.%OptionalStorage.impl_witness.777) [concrete = constants.%OptionalStorage.facet.31a]
// CHECK:STDOUT:       %.loc30_20.2: %OptionalStorage.type = converted constants.%ptr.567, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.31a]
// CHECK:STDOUT:       %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.31a) [concrete = constants.%Optional.92f]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.098: @U.as_type.as.ImplicitAs.impl.0c0.%U.as_type.as.ImplicitAs.impl.Convert.type (%U.as_type.as.ImplicitAs.impl.Convert.type.c47) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @U.as_type.as.ImplicitAs.impl.0c0.%U.as_type.as.ImplicitAs.impl.Convert (constants.%U.as_type.as.ImplicitAs.impl.Convert.f83)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.653 = impl_witness_table (%Core.import_ref.098), @U.as_type.as.ImplicitAs.impl.0c0 [concrete]
// CHECK:STDOUT:   %Core.import_ref.49b: @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert.type (%T.as_type.as.OptionalAs.impl.Convert.type.b2a) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert (constants.%T.as_type.as.OptionalAs.impl.Convert.c36)]
// CHECK:STDOUT:   %OptionalAs.impl_witness_table.98f = impl_witness_table (%Core.import_ref.49b), @T.as_type.as.OptionalAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %w.var: ref %Wide = var_storage %w.var_patt
// CHECK:STDOUT:   %Cpp.ref.loc29: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %MakeWide.ref: %MakeWide.cpp_overload_set.type = name_ref MakeWide, imports.%MakeWide.cpp_overload_set.value [concrete = constants.%MakeWide.cpp_overload_set.value]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc29_3.1: ref %Wide = splice_block %w.var {}
// CHECK:STDOUT:   %impl.elem0.loc29: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc29_30.1: <bound method> = bound_method %int_1, %impl.elem0.loc29 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc29: <specific function> = specific_function %impl.elem0.loc29, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc29_30.2: <bound method> = bound_method %int_1, %specific_fn.loc29 [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc29_30.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc29_30.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc29_30.2: %i32 = converted %int_1, %.loc29_30.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %addr.loc29: %ptr.567 = addr_of %.loc29_3.1
// CHECK:STDOUT:   %MakeWide__carbon_thunk.call: init %empty_tuple.type = call imports.%MakeWide__carbon_thunk.decl(%.loc29_30.2, %addr.loc29)
// CHECK:STDOUT:   %.loc29_31: init %Wide to %.loc29_3.1 = mark_in_place_init %MakeWide__carbon_thunk.call
// CHECK:STDOUT:   assign %w.var, %.loc29_31
// CHECK:STDOUT:   %Wide.ref: type = name_ref Wide, file.%Wide.decl [concrete = constants.%Wide]
// CHECK:STDOUT:   %w: ref %Wide = wrapper_binding w, %w.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %w.patt: %pattern_type.f3d = ref_binding_pattern w [concrete = constants.%w.patt.f4a]
// CHECK:STDOUT:     %w.var_patt: %pattern_type.f3d = var_pattern %w.patt [concrete = constants.%w.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref.loc30: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Use.ref: %Use.cpp_overload_set.type = name_ref Use, imports.%Use.cpp_overload_set.value [concrete = constants.%Use.cpp_overload_set.value]
// CHECK:STDOUT:   %w.ref: ref %Wide = name_ref w, %w
// CHECK:STDOUT:   %addr.loc30: %ptr.567 = addr_of %w.ref
// CHECK:STDOUT:   %impl.elem0.loc30: %.ef6e = impl_witness_access constants.%ImplicitAs.impl_witness.944, element0 [concrete = constants.%U.as_type.as.ImplicitAs.impl.Convert.63e]
// CHECK:STDOUT:   %bound_method.loc30_18.1: <bound method> = bound_method %addr.loc30, %impl.elem0.loc30
// CHECK:STDOUT:   %specific_fn.loc30: <specific function> = specific_function %impl.elem0.loc30, @U.as_type.as.ImplicitAs.impl.Convert.2(constants.%OptionalStorage.facet.31a, constants.%OptionalAs.facet) [concrete = constants.%U.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc30_18.2: <bound method> = bound_method %addr.loc30, %specific_fn.loc30
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.call: init %Optional.92f = call %bound_method.loc30_18.2(%addr.loc30)
// CHECK:STDOUT:   %.loc30_18.1: init %Optional.92f = converted %addr.loc30, %U.as_type.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc30_18.2: ref %Optional.92f = temporary_storage
// CHECK:STDOUT:   %.loc30_18.3: ref %Optional.92f = temporary %.loc30_18.2, %.loc30_18.1
// CHECK:STDOUT:   %.loc30_18.4: %Optional.92f = acquire_value %.loc30_18.3
// CHECK:STDOUT:   %Use__carbon_thunk.call: init %i32 = call imports.%Use__carbon_thunk.decl(%.loc30_18.4)
// CHECK:STDOUT:   %Destroy.facet.loc30_18.1: %Destroy.type = facet_value constants.%Optional.92f, (constants.%custom_witness.b80ef6.4, constants.%DestroyImpl.impl_witness.9ac) [concrete = constants.%Destroy.facet.ddc]
// CHECK:STDOUT:   %.loc30_18.5: %Destroy.type = converted constants.%Optional.92f, %Destroy.facet.loc30_18.1 [concrete = constants.%Destroy.facet.ddc]
// CHECK:STDOUT:   %Destroy.facet.loc30_18.2: %Destroy.type = facet_value constants.%Optional.92f, (constants.%custom_witness.b80ef6.4, constants.%DestroyImpl.impl_witness.9ac) [concrete = constants.%Destroy.facet.ddc]
// CHECK:STDOUT:   %.loc30_18.6: %Destroy.type = converted constants.%Optional.92f, %Destroy.facet.loc30_18.2 [concrete = constants.%Destroy.facet.ddc]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc30: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc30_18.3)
// CHECK:STDOUT:   %Destroy.facet.loc29_3.1: %Destroy.type = facet_value constants.%Wide, (constants.%custom_witness.b80ef6.8, constants.%DestroyImpl.impl_witness.d3a) [concrete = constants.%Destroy.facet.f02]
// CHECK:STDOUT:   %.loc29_3.2: %Destroy.type = converted constants.%Wide, %Destroy.facet.loc29_3.1 [concrete = constants.%Destroy.facet.f02]
// CHECK:STDOUT:   %Destroy.facet.loc29_3.2: %Destroy.type = facet_value constants.%Wide, (constants.%custom_witness.b80ef6.8, constants.%DestroyImpl.impl_witness.d3a) [concrete = constants.%Destroy.facet.f02]
// CHECK:STDOUT:   %.loc29_3.3: %Destroy.type = converted constants.%Wide, %Destroy.facet.loc29_3.2 [concrete = constants.%Destroy.facet.f02]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc29: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%w.var)
// CHECK:STDOUT:   return %Use__carbon_thunk.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc30(%self.param: ref %Optional.92f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc29_3.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc29_3.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc29_3.3(%self.param: ref %.277) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc29_3.4(%self.param: ref %Wide) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %both.ref: %Wide.elem.185 = name_ref both, @Wide.%field_decl.loc6 [concrete = @Wide.%field_decl.loc6]
// CHECK:STDOUT:   %.loc29_3.1: ref %i64 = class_element_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc29_3.1: %Destroy.type = facet_value constants.%i64, (constants.%custom_witness.b80ef6.6, constants.%DestroyImpl.impl_witness.92e) [concrete = constants.%Destroy.facet.e95]
// CHECK:STDOUT:   %.loc29_3.2: %Destroy.type = converted constants.%i64, %Destroy.facet.loc29_3.1 [concrete = constants.%Destroy.facet.e95]
// CHECK:STDOUT:   %Destroy.facet.loc29_3.2: %Destroy.type = facet_value constants.%i64, (constants.%custom_witness.b80ef6.6, constants.%DestroyImpl.impl_witness.92e) [concrete = constants.%Destroy.facet.e95]
// CHECK:STDOUT:   %.loc29_3.3: %Destroy.type = converted constants.%i64, %Destroy.facet.loc29_3.2 [concrete = constants.%Destroy.facet.e95]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc29_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc29_3.1)
// CHECK:STDOUT:   %lo.ref: %Wide.elem.98a = name_ref lo, @Wide.%field_decl.loc5 [concrete = @Wide.%field_decl.loc5]
// CHECK:STDOUT:   %.loc29_3.4: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc29_3.3: %Destroy.type = facet_value constants.%i32, (constants.%custom_witness.b80ef6.5, constants.%DestroyImpl.impl_witness.077) [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:   %.loc29_3.5: %Destroy.type = converted constants.%i32, %Destroy.facet.loc29_3.3 [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:   %Destroy.facet.loc29_3.4: %Destroy.type = facet_value constants.%i32, (constants.%custom_witness.b80ef6.5, constants.%DestroyImpl.impl_witness.077) [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:   %.loc29_3.6: %Destroy.type = converted constants.%i32, %Destroy.facet.loc29_3.4 [concrete = constants.%Destroy.facet.046]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc29_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc29_3.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- static_method.carbon = $static_method
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %CallZero.cpp_overload_set.type: type = cpp_overload_set_type @CallZero.cpp_overload_set [concrete]
// CHECK:STDOUT:   %CallZero.cpp_overload_set.value: %CallZero.cpp_overload_set.type = cpp_overload_set_value @CallZero.cpp_overload_set [concrete]
// CHECK:STDOUT:   %CallZero__carbon_thunk.type: type = fn_type @CallZero__carbon_thunk [concrete]
// CHECK:STDOUT:   %CallZero__carbon_thunk: %CallZero__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .CallZero = %CallZero.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %CallZero.cpp_overload_set.value: %CallZero.cpp_overload_set.type = cpp_overload_set_value @CallZero.cpp_overload_set [concrete = constants.%CallZero.cpp_overload_set.value]
// CHECK:STDOUT:   %CallZero__carbon_thunk.decl: %CallZero__carbon_thunk.type = fn_decl @CallZero__carbon_thunk [concrete = constants.%CallZero__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %CallZero.ref: %CallZero.cpp_overload_set.type = name_ref CallZero, imports.%CallZero.cpp_overload_set.value [concrete = constants.%CallZero.cpp_overload_set.value]
// CHECK:STDOUT:   %CallZero__carbon_thunk.call: init %i32 = call imports.%CallZero__carbon_thunk.decl()
// CHECK:STDOUT:   return %CallZero__carbon_thunk.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
