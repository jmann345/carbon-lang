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
// CHECK:STDOUT:   %pattern_type.f3d: type = pattern_type %Wide [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T.d9f [symbolic]
// CHECK:STDOUT:   %w.patt.f4a: %pattern_type.f3d = ref_binding_pattern w [concrete]
// CHECK:STDOUT:   %w.var_patt: %pattern_type.f3d = var_pattern %w.patt.f4a [concrete]
// CHECK:STDOUT:   %MakeWide.cpp_overload_set.type: type = cpp_overload_set_type @MakeWide.cpp_overload_set [concrete]
// CHECK:STDOUT:   %MakeWide.cpp_overload_set.value: %MakeWide.cpp_overload_set.type = cpp_overload_set_value @MakeWide.cpp_overload_set [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %ptr.567: type = ptr_type %Wide [concrete]
// CHECK:STDOUT:   %MakeWide__carbon_thunk.type: type = fn_type @MakeWide__carbon_thunk [concrete]
// CHECK:STDOUT:   %MakeWide__carbon_thunk: %MakeWide__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Use.cpp_overload_set.type: type = cpp_overload_set_type @Use.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Use.cpp_overload_set.value: %Use.cpp_overload_set.type = cpp_overload_set_value @Use.cpp_overload_set [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.a84: <witness> = lookup_impl_witness %ptr.4f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.753: <witness> = lookup_impl_witness %ptr.4f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.e77: %Destroy.type = facet_value %ptr.4f0, (%SubobjectDestroy.lookup_impl_witness.a84, %DestroyImpl.lookup_impl_witness.753) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.923: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.e77) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.type.0ec: type = fn_type @ptr.as.OptionalStorage.impl.Some, @ptr.as.OptionalStorage.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.28a: %ptr.as.OptionalStorage.impl.Some.type.0ec = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.f09: <witness> = lookup_impl_witness %MaybeUnformed.923, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.6c3: <witness> = lookup_impl_witness %MaybeUnformed.923, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.001: %Destroy.type = facet_value %MaybeUnformed.923, (%SubobjectDestroy.lookup_impl_witness.f09, %DestroyImpl.lookup_impl_witness.6c3) [symbolic]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.767: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%Wide) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.6f3: %OptionalStorage.type = facet_value %ptr.567, (%OptionalStorage.impl_witness.767) [concrete]
// CHECK:STDOUT:   %Optional.fd8: type = class_type @Optional, @Optional(%OptionalStorage.facet.6f3) [concrete]
// CHECK:STDOUT:   %Use__carbon_thunk.type: type = fn_type @Use__carbon_thunk [concrete]
// CHECK:STDOUT:   %Use__carbon_thunk: %Use__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.65c: type = facet_type <@ImplicitAs, @ImplicitAs(%Optional.fd8)> [concrete]
// CHECK:STDOUT:   %OptionalAs.type.ac5: type = facet_type <@OptionalAs, @OptionalAs(%T.b64)> [symbolic]
// CHECK:STDOUT:   %U.61c: %OptionalAs.type.ac5 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.737: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.1f3(%T.b64, %U.61c) [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.644: %U.as_type.as.ImplicitAs.impl.Convert.type.737 = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.type.a66: type = facet_type <@OptionalAs, @OptionalAs(%OptionalStorage.facet.6f3)> [concrete]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.type.61b: type = fn_type @T.as_type.as.OptionalAs.impl.Convert, @T.as_type.as.OptionalAs.impl(%T.b64) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.33d: %T.as_type.as.OptionalAs.impl.Convert.type.61b = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.impl_witness.c7a: <witness> = impl_witness imports.%OptionalAs.impl_witness_table.867, @T.as_type.as.OptionalAs.impl(%OptionalStorage.facet.6f3) [concrete]
// CHECK:STDOUT:   %OptionalAs.facet: %OptionalAs.type.a66 = facet_value %ptr.567, (%OptionalAs.impl_witness.c7a) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.fd3: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.ee9, @U.as_type.as.ImplicitAs.impl.1f3(%OptionalStorage.facet.6f3, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.80f: %ImplicitAs.type.65c = facet_value %ptr.567, (%ImplicitAs.impl_witness.fd3) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.17c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Optional.fd8, %ImplicitAs.facet.80f) [concrete]
// CHECK:STDOUT:   %.6c4: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.17c, %ImplicitAs.facet.80f [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.bbc: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.1f3(%OptionalStorage.facet.6f3, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.2fd: %U.as_type.as.ImplicitAs.impl.Convert.type.bbc = struct_value () [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %U.as_type.as.ImplicitAs.impl.Convert.2fd, @U.as_type.as.ImplicitAs.impl.Convert.2(%OptionalStorage.facet.6f3, %OptionalAs.facet) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Use.cpp_overload_set.value: %Use.cpp_overload_set.type = cpp_overload_set_value @Use.cpp_overload_set [concrete = constants.%Use.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.import_ref.99a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.001)]
// CHECK:STDOUT:   %Core.import_ref.e848 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.b2b: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some.type (%ptr.as.OptionalStorage.impl.Some.type.0ec) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some (constants.%ptr.as.OptionalStorage.impl.Some.28a)]
// CHECK:STDOUT:   %Core.import_ref.f17 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.85d72 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.969 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.c1b = impl_witness_table (%Core.import_ref.99a, %Core.import_ref.e848, %Core.import_ref.b2b, %Core.import_ref.f17, %Core.import_ref.85d72, %Core.import_ref.969), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Use__carbon_thunk.decl: %Use__carbon_thunk.type = fn_decl @Use__carbon_thunk [concrete = constants.%Use__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %.loc30_20.1: type = splice_block %Optional [concrete = constants.%Optional.fd8] {
// CHECK:STDOUT:       %OptionalStorage.facet: %OptionalStorage.type = facet_value constants.%ptr.567, (constants.%OptionalStorage.impl_witness.767) [concrete = constants.%OptionalStorage.facet.6f3]
// CHECK:STDOUT:       %.loc30_20.2: %OptionalStorage.type = converted constants.%ptr.567, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.6f3]
// CHECK:STDOUT:       %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.6f3) [concrete = constants.%Optional.fd8]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.19a: @U.as_type.as.ImplicitAs.impl.1f3.%U.as_type.as.ImplicitAs.impl.Convert.type (%U.as_type.as.ImplicitAs.impl.Convert.type.737) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @U.as_type.as.ImplicitAs.impl.1f3.%U.as_type.as.ImplicitAs.impl.Convert (constants.%U.as_type.as.ImplicitAs.impl.Convert.644)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.ee9 = impl_witness_table (%Core.import_ref.19a), @U.as_type.as.ImplicitAs.impl.1f3 [concrete]
// CHECK:STDOUT:   %Core.import_ref.3ef: @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert.type (%T.as_type.as.OptionalAs.impl.Convert.type.61b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert (constants.%T.as_type.as.OptionalAs.impl.Convert.33d)]
// CHECK:STDOUT:   %OptionalAs.impl_witness_table.867 = impl_witness_table (%Core.import_ref.3ef), @T.as_type.as.OptionalAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %w.var: ref %Wide = var_storage %w.var_patt
// CHECK:STDOUT:   %Cpp.ref.loc29: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %MakeWide.ref: %MakeWide.cpp_overload_set.type = name_ref MakeWide, imports.%MakeWide.cpp_overload_set.value [concrete = constants.%MakeWide.cpp_overload_set.value]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc29_3: ref %Wide = splice_block %w.var {}
// CHECK:STDOUT:   %impl.elem0.loc29: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc29_30.1: <bound method> = bound_method %int_1, %impl.elem0.loc29 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc29: <specific function> = specific_function %impl.elem0.loc29, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc29_30.2: <bound method> = bound_method %int_1, %specific_fn.loc29 [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc29_30.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc29_30.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc29_30.2: %i32 = converted %int_1, %.loc29_30.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %addr.loc29: %ptr.567 = addr_of %.loc29_3
// CHECK:STDOUT:   %MakeWide__carbon_thunk.call: init %empty_tuple.type = call imports.%MakeWide__carbon_thunk.decl(%.loc29_30.2, %addr.loc29)
// CHECK:STDOUT:   %.loc29_31: init %Wide to %.loc29_3 = mark_in_place_init %MakeWide__carbon_thunk.call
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
// CHECK:STDOUT:   %impl.elem0.loc30: %.6c4 = impl_witness_access constants.%ImplicitAs.impl_witness.fd3, element0 [concrete = constants.%U.as_type.as.ImplicitAs.impl.Convert.2fd]
// CHECK:STDOUT:   %bound_method.loc30_18.1: <bound method> = bound_method %addr.loc30, %impl.elem0.loc30
// CHECK:STDOUT:   %specific_fn.loc30: <specific function> = specific_function %impl.elem0.loc30, @U.as_type.as.ImplicitAs.impl.Convert.2(constants.%OptionalStorage.facet.6f3, constants.%OptionalAs.facet) [concrete = constants.%U.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc30_18.2: <bound method> = bound_method %addr.loc30, %specific_fn.loc30
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.call: init %Optional.fd8 = call %bound_method.loc30_18.2(%addr.loc30)
// CHECK:STDOUT:   %.loc30_18.1: init %Optional.fd8 = converted %addr.loc30, %U.as_type.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc30_18.2: ref %Optional.fd8 = temporary_storage
// CHECK:STDOUT:   %.loc30_18.3: ref %Optional.fd8 = temporary %.loc30_18.2, %.loc30_18.1
// CHECK:STDOUT:   %.loc30_18.4: %Optional.fd8 = acquire_value %.loc30_18.3
// CHECK:STDOUT:   %Use__carbon_thunk.call: init %i32 = call imports.%Use__carbon_thunk.decl(%.loc30_18.4)
// CHECK:STDOUT:   return %Use__carbon_thunk.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc30(%self.param: ref %Optional.fd8) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc30(%self.param: ref %Optional.fd8) = "no_op";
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
