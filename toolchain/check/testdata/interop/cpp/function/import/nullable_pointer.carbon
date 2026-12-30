// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/import/nullable_pointer.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/import/nullable_pointer.carbon

// --- slot.h

struct Item {};
struct ToItem { operator Item* _Nullable() const; };
struct ToItemRef { operator Item* _Nullable &() const; };
auto GetItem() -> Item* _Nullable;

template <class T> struct Slot {
  auto Set(T x) -> void;
  auto SetRvalue(T&& x) -> void;
  auto SetLvalue(T& x) -> void;
  auto SetFrom(T* _Nullable x) -> void;
  auto SetNonnull(T _Nonnull x) -> void;
};
using ItemSlot = Slot<Item*>;

// --- nullable.carbon

library "[[@TEST_NAME]]";

import Cpp library "slot.h";

// The importer takes a pointer that a template parameter stands for as
// non-null, but C++ also accepts one that can be null.
fn FromCpp(ref slot: Cpp.ItemSlot, c: Cpp.ToItem) {
  //@dump-sem-ir-begin
  slot.Set(c);
  slot.Set(Cpp.GetItem());
  slot.SetRvalue(c);
  slot.SetRvalue(Cpp.GetItem());
  //@dump-sem-ir-end
}

fn FromCarbon(ref slot: Cpp.ItemSlot, p: Cpp.Item*,
              o: Core.Optional(Cpp.Item*)) {
  //@dump-sem-ir-begin
  slot.Set(p);
  slot.Set(o);
  //@dump-sem-ir-end
  slot.SetNonnull(p);
}

// A reference refers to the pointer itself.
fn Reference(ref slot: Cpp.ItemSlot, ref c: Cpp.ToItemRef, ref p: Cpp.Item*,
             ref o: Core.Optional(Cpp.Item*)) {
  //@dump-sem-ir-begin
  slot.SetLvalue(ref c);
  slot.SetLvalue(ref p);
  slot.SetLvalue(ref o);
  slot.SetFrom(&p);
  slot.SetFrom(&o);
  //@dump-sem-ir-end
}

// --- fail_nonnull.carbon

library "[[@TEST_NAME]]";

import Cpp library "slot.h";

fn FromConversion(ref slot: Cpp.ItemSlot, c: Cpp.ToItem) {
  // CHECK:STDERR:        ╭─┤ fail_nonnull.carbon:[[@LINE+15]]:19
  // CHECK:STDERR: ->     │   slot.SetNonnull(c);
  // CHECK:STDERR:        ·                   ┳
  // CHECK:STDERR:        ·                   ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·                      ┃        `Core.Optional(Cpp.Item* as Core.OptionalStorage)`
  // CHECK:STDERR:        ·                      ┃        to `Cpp.Item*`
  // CHECK:STDERR:        ·                      ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./slot.h
  // CHECK:STDERR:        │   auto SetNonnull(T _Nonnull x) -> void;
  // CHECK:STDERR:        ·                              ┬
  // CHECK:STDERR:        ·                              ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                 │ [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  slot.SetNonnull(c);
}

fn FromFunction(ref slot: Cpp.ItemSlot) {
  // CHECK:STDERR:        ╭─┤ fail_nonnull.carbon:[[@LINE+15]]:19
  // CHECK:STDERR: ->     │   slot.SetNonnull(Cpp.GetItem());
  // CHECK:STDERR:        ·                   ┳━━━━━━━━━━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·                      ┃        `Core.Optional(Cpp.Item* as Core.OptionalStorage)`
  // CHECK:STDERR:        ·                      ┃        to `Cpp.Item*`
  // CHECK:STDERR:        ·                      ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./slot.h
  // CHECK:STDERR:        │   auto SetNonnull(T _Nonnull x) -> void;
  // CHECK:STDERR:        ·                              ┬
  // CHECK:STDERR:        ·                              ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                 │ [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  slot.SetNonnull(Cpp.GetItem());
}

// CHECK:STDOUT: --- nullable.carbon = $nullable
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Slot: type = class_type @Slot [concrete]
// CHECK:STDOUT:   %ToItem: type = class_type @ToItem [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Slot.Set.cpp_overload_set.type: type = cpp_overload_set_type @Slot.Set.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Slot.Set.cpp_overload_set.value: %Slot.Set.cpp_overload_set.type = cpp_overload_set_value @Slot.Set.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Item: type = class_type @Item [concrete]
// CHECK:STDOUT:   %ptr.564: type = ptr_type %Item [concrete]
// CHECK:STDOUT:   %Set__carbon_thunk.type: type = fn_type @Set__carbon_thunk [concrete]
// CHECK:STDOUT:   %Set__carbon_thunk: %Set__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T.d9f [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.a84: <witness> = lookup_impl_witness %ptr.4f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.753: <witness> = lookup_impl_witness %ptr.4f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.e77: %Destroy.type = facet_value %ptr.4f0, (%SubobjectDestroy.lookup_impl_witness.a84, %DestroyImpl.lookup_impl_witness.753) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.923: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.e77) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Copy.type.77b: type = fn_type @ptr.as.OptionalStorage.impl.Copy, @ptr.as.OptionalStorage.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Copy.056: %ptr.as.OptionalStorage.impl.Copy.type.77b = struct_value () [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.type.0ec: type = fn_type @ptr.as.OptionalStorage.impl.Some, @ptr.as.OptionalStorage.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.28a: %ptr.as.OptionalStorage.impl.Some.type.0ec = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.f09: <witness> = lookup_impl_witness %MaybeUnformed.923, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.6c3: <witness> = lookup_impl_witness %MaybeUnformed.923, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.001: %Destroy.type = facet_value %MaybeUnformed.923, (%SubobjectDestroy.lookup_impl_witness.f09, %DestroyImpl.lookup_impl_witness.6c3) [symbolic]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.2dc: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%Item) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.d75: %OptionalStorage.type = facet_value %ptr.564, (%OptionalStorage.impl_witness.2dc) [concrete]
// CHECK:STDOUT:   %Optional.73f: type = class_type @Optional, @Optional(%OptionalStorage.facet.d75) [concrete]
// CHECK:STDOUT:   %__carbon_thunk.type.3ddcc3.1: type = fn_type @__carbon_thunk.1 [concrete]
// CHECK:STDOUT:   %__carbon_thunk.30ccc2.1: %__carbon_thunk.type.3ddcc3.1 = struct_value () [concrete]
// CHECK:STDOUT:   %GetItem.cpp_overload_set.type: type = cpp_overload_set_type @GetItem.cpp_overload_set [concrete]
// CHECK:STDOUT:   %GetItem.cpp_overload_set.value: %GetItem.cpp_overload_set.type = cpp_overload_set_value @GetItem.cpp_overload_set [concrete]
// CHECK:STDOUT:   %GetItem__carbon_thunk.type: type = fn_type @GetItem__carbon_thunk [concrete]
// CHECK:STDOUT:   %GetItem__carbon_thunk: %GetItem__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Slot.SetRvalue.cpp_overload_set.type: type = cpp_overload_set_type @Slot.SetRvalue.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Slot.SetRvalue.cpp_overload_set.value: %Slot.SetRvalue.cpp_overload_set.type = cpp_overload_set_value @Slot.SetRvalue.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.f1f: type = ptr_type %ptr.564 [concrete]
// CHECK:STDOUT:   %SetRvalue__carbon_thunk.type: type = fn_type @SetRvalue__carbon_thunk [concrete]
// CHECK:STDOUT:   %SetRvalue__carbon_thunk: %SetRvalue__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.Copy.impl.Op.type.641: type = fn_type @Optional.as.Copy.impl.Op, @Optional.as.Copy.impl(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.as.Copy.impl.Op.3ec: %Optional.as.Copy.impl.Op.type.641 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.044: <witness> = impl_witness imports.%Copy.impl_witness_table.99e, @Optional.as.Copy.impl(%OptionalStorage.facet.d75) [concrete]
// CHECK:STDOUT:   %Copy.facet.56e: %Copy.type = facet_value %Optional.73f, (%Copy.impl_witness.044) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7af: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.56e) [concrete]
// CHECK:STDOUT:   %.6f5: type = fn_type_with_self_type %Copy.WithSelf.Op.type.7af, %Copy.facet.56e [concrete]
// CHECK:STDOUT:   %Optional.as.Copy.impl.Op.type.f4d: type = fn_type @Optional.as.Copy.impl.Op, @Optional.as.Copy.impl(%OptionalStorage.facet.d75) [concrete]
// CHECK:STDOUT:   %Optional.as.Copy.impl.Op.543: %Optional.as.Copy.impl.Op.type.f4d = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Optional.as.Copy.impl.Op.543, @Optional.as.Copy.impl.Op(%OptionalStorage.facet.d75) [concrete]
// CHECK:STDOUT:   %ToItemRef: type = class_type @ToItemRef [concrete]
// CHECK:STDOUT:   %Slot.SetLvalue.cpp_overload_set.type: type = cpp_overload_set_type @Slot.SetLvalue.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Slot.SetLvalue.cpp_overload_set.value: %Slot.SetLvalue.cpp_overload_set.type = cpp_overload_set_value @Slot.SetLvalue.cpp_overload_set [concrete]
// CHECK:STDOUT:   %SetLvalue__carbon_thunk.type: type = fn_type @SetLvalue__carbon_thunk [concrete]
// CHECK:STDOUT:   %SetLvalue__carbon_thunk: %SetLvalue__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %__carbon_thunk.type.3ddcc3.2: type = fn_type @__carbon_thunk.2 [concrete]
// CHECK:STDOUT:   %__carbon_thunk.30ccc2.2: %__carbon_thunk.type.3ddcc3.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Slot.SetFrom.cpp_overload_set.type: type = cpp_overload_set_type @Slot.SetFrom.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Slot.SetFrom.cpp_overload_set.value: %Slot.SetFrom.cpp_overload_set.type = cpp_overload_set_value @Slot.SetFrom.cpp_overload_set [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.1a7: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%ptr.564) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.1d2: %OptionalStorage.type = facet_value %ptr.f1f, (%OptionalStorage.impl_witness.1a7) [concrete]
// CHECK:STDOUT:   %Optional.f1b: type = class_type @Optional, @Optional(%OptionalStorage.facet.1d2) [concrete]
// CHECK:STDOUT:   %SetFrom__carbon_thunk.type: type = fn_type @SetFrom__carbon_thunk [concrete]
// CHECK:STDOUT:   %SetFrom__carbon_thunk: %SetFrom__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.152: type = facet_type <@ImplicitAs, @ImplicitAs(%Optional.f1b)> [concrete]
// CHECK:STDOUT:   %OptionalAs.type.ac5: type = facet_type <@OptionalAs, @OptionalAs(%T.b64)> [symbolic]
// CHECK:STDOUT:   %U.61c: %OptionalAs.type.ac5 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.737: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.1f3(%T.b64, %U.61c) [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.644: %U.as_type.as.ImplicitAs.impl.Convert.type.737 = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.type.596: type = facet_type <@OptionalAs, @OptionalAs(%OptionalStorage.facet.1d2)> [concrete]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.type.61b: type = fn_type @T.as_type.as.OptionalAs.impl.Convert, @T.as_type.as.OptionalAs.impl(%T.b64) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.33d: %T.as_type.as.OptionalAs.impl.Convert.type.61b = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.impl_witness.595: <witness> = impl_witness imports.%OptionalAs.impl_witness_table.867, @T.as_type.as.OptionalAs.impl(%OptionalStorage.facet.1d2) [concrete]
// CHECK:STDOUT:   %OptionalAs.facet.8c6: %OptionalAs.type.596 = facet_value %ptr.f1f, (%OptionalAs.impl_witness.595) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.89d: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.ee9, @U.as_type.as.ImplicitAs.impl.1f3(%OptionalStorage.facet.1d2, %OptionalAs.facet.8c6) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.115: %ImplicitAs.type.152 = facet_value %ptr.f1f, (%ImplicitAs.impl_witness.89d) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.189: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Optional.f1b, %ImplicitAs.facet.115) [concrete]
// CHECK:STDOUT:   %.3a8: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.189, %ImplicitAs.facet.115 [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.78b: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.1f3(%OptionalStorage.facet.1d2, %OptionalAs.facet.8c6) [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.785: %U.as_type.as.ImplicitAs.impl.Convert.type.78b = struct_value () [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.specific_fn.8da: <specific function> = specific_function %U.as_type.as.ImplicitAs.impl.Convert.785, @U.as_type.as.ImplicitAs.impl.Convert.2(%OptionalStorage.facet.1d2, %OptionalAs.facet.8c6) [concrete]
// CHECK:STDOUT:   %ptr.ab3: type = ptr_type %Optional.73f [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.595: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%Optional.73f) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.1cd: %OptionalStorage.type = facet_value %ptr.ab3, (%OptionalStorage.impl_witness.595) [concrete]
// CHECK:STDOUT:   %Optional.0bc: type = class_type @Optional, @Optional(%OptionalStorage.facet.1cd) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.d38: type = facet_type <@ImplicitAs, @ImplicitAs(%Optional.0bc)> [concrete]
// CHECK:STDOUT:   %OptionalAs.type.7b5: type = facet_type <@OptionalAs, @OptionalAs(%OptionalStorage.facet.1cd)> [concrete]
// CHECK:STDOUT:   %OptionalAs.impl_witness.043: <witness> = impl_witness imports.%OptionalAs.impl_witness_table.867, @T.as_type.as.OptionalAs.impl(%OptionalStorage.facet.1cd) [concrete]
// CHECK:STDOUT:   %OptionalAs.facet.068: %OptionalAs.type.7b5 = facet_value %ptr.ab3, (%OptionalAs.impl_witness.043) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.a7e: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.ee9, @U.as_type.as.ImplicitAs.impl.1f3(%OptionalStorage.facet.1cd, %OptionalAs.facet.068) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.699: %ImplicitAs.type.d38 = facet_value %ptr.ab3, (%ImplicitAs.impl_witness.a7e) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.d81: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Optional.0bc, %ImplicitAs.facet.699) [concrete]
// CHECK:STDOUT:   %.2e4: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.d81, %ImplicitAs.facet.699 [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.ca5: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.1f3(%OptionalStorage.facet.1cd, %OptionalAs.facet.068) [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.d0b: %U.as_type.as.ImplicitAs.impl.Convert.type.ca5 = struct_value () [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.specific_fn.927: <specific function> = specific_function %U.as_type.as.ImplicitAs.impl.Convert.d0b, @U.as_type.as.ImplicitAs.impl.Convert.2(%OptionalStorage.facet.1cd, %OptionalAs.facet.068) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .ItemSlot = %Slot.decl
// CHECK:STDOUT:     .ToItem = %ToItem.decl
// CHECK:STDOUT:     .GetItem = %GetItem.cpp_overload_set.value
// CHECK:STDOUT:     .Item = %Item.decl
// CHECK:STDOUT:     .ToItemRef = %ToItemRef.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Slot.decl: type = class_decl @Slot [concrete = constants.%Slot] {} {}
// CHECK:STDOUT:   %ToItem.decl: type = class_decl @ToItem [concrete = constants.%ToItem] {} {}
// CHECK:STDOUT:   %Slot.Set.cpp_overload_set.value: %Slot.Set.cpp_overload_set.type = cpp_overload_set_value @Slot.Set.cpp_overload_set [concrete = constants.%Slot.Set.cpp_overload_set.value]
// CHECK:STDOUT:   %Item.decl: type = class_decl @Item [concrete = constants.%Item] {} {}
// CHECK:STDOUT:   %Set__carbon_thunk.decl: %Set__carbon_thunk.type = fn_decl @Set__carbon_thunk [concrete = constants.%Set__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.99a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.001)]
// CHECK:STDOUT:   %Core.import_ref.e848 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.b2b: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some.type (%ptr.as.OptionalStorage.impl.Some.type.0ec) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some (constants.%ptr.as.OptionalStorage.impl.Some.28a)]
// CHECK:STDOUT:   %Core.import_ref.f17 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.85d72 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.b1d: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Copy.type (%ptr.as.OptionalStorage.impl.Copy.type.77b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Copy (constants.%ptr.as.OptionalStorage.impl.Copy.056)]
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.c1b = impl_witness_table (%Core.import_ref.99a, %Core.import_ref.e848, %Core.import_ref.b2b, %Core.import_ref.f17, %Core.import_ref.85d72, %Core.import_ref.b1d), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %__carbon_thunk.decl.20b56e.1: %__carbon_thunk.type.3ddcc3.1 = fn_decl @__carbon_thunk.1 [concrete = constants.%__carbon_thunk.30ccc2.1] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %OptionalStorage.facet: %OptionalStorage.type = facet_value constants.%ptr.564, (constants.%OptionalStorage.impl_witness.2dc) [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:     %.loc10: %OptionalStorage.type = converted constants.%ptr.564, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:     %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.d75) [concrete = constants.%Optional.73f]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %GetItem.cpp_overload_set.value: %GetItem.cpp_overload_set.type = cpp_overload_set_value @GetItem.cpp_overload_set [concrete = constants.%GetItem.cpp_overload_set.value]
// CHECK:STDOUT:   %GetItem__carbon_thunk.decl: %GetItem__carbon_thunk.type = fn_decl @GetItem__carbon_thunk [concrete = constants.%GetItem__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %OptionalStorage.facet: %OptionalStorage.type = facet_value constants.%ptr.564, (constants.%OptionalStorage.impl_witness.2dc) [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:     %.loc11: %OptionalStorage.type = converted constants.%ptr.564, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:     %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.d75) [concrete = constants.%Optional.73f]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Slot.SetRvalue.cpp_overload_set.value: %Slot.SetRvalue.cpp_overload_set.type = cpp_overload_set_value @Slot.SetRvalue.cpp_overload_set [concrete = constants.%Slot.SetRvalue.cpp_overload_set.value]
// CHECK:STDOUT:   %SetRvalue__carbon_thunk.decl: %SetRvalue__carbon_thunk.type = fn_decl @SetRvalue__carbon_thunk [concrete = constants.%SetRvalue__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.3e1f: @Optional.as.Copy.impl.%Optional.as.Copy.impl.Op.type (%Optional.as.Copy.impl.Op.type.641) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.Copy.impl.%Optional.as.Copy.impl.Op (constants.%Optional.as.Copy.impl.Op.3ec)]
// CHECK:STDOUT:   %Copy.impl_witness_table.99e = impl_witness_table (%Core.import_ref.3e1f), @Optional.as.Copy.impl [concrete]
// CHECK:STDOUT:   %ToItemRef.decl: type = class_decl @ToItemRef [concrete = constants.%ToItemRef] {} {}
// CHECK:STDOUT:   %Slot.SetLvalue.cpp_overload_set.value: %Slot.SetLvalue.cpp_overload_set.type = cpp_overload_set_value @Slot.SetLvalue.cpp_overload_set [concrete = constants.%Slot.SetLvalue.cpp_overload_set.value]
// CHECK:STDOUT:   %SetLvalue__carbon_thunk.decl: %SetLvalue__carbon_thunk.type = fn_decl @SetLvalue__carbon_thunk [concrete = constants.%SetLvalue__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %__carbon_thunk.decl.20b56e.2: %__carbon_thunk.type.3ddcc3.2 = fn_decl @__carbon_thunk.2 [concrete = constants.%__carbon_thunk.30ccc2.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %OptionalStorage.facet: %OptionalStorage.type = facet_value constants.%ptr.564, (constants.%OptionalStorage.impl_witness.2dc) [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:     %.loc30: %OptionalStorage.type = converted constants.%ptr.564, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:     %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.d75) [concrete = constants.%Optional.73f]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Slot.SetFrom.cpp_overload_set.value: %Slot.SetFrom.cpp_overload_set.type = cpp_overload_set_value @Slot.SetFrom.cpp_overload_set [concrete = constants.%Slot.SetFrom.cpp_overload_set.value]
// CHECK:STDOUT:   %SetFrom__carbon_thunk.decl: %SetFrom__carbon_thunk.type = fn_decl @SetFrom__carbon_thunk [concrete = constants.%SetFrom__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %.loc33_18.1: type = splice_block %Optional [concrete = constants.%Optional.f1b] {
// CHECK:STDOUT:       %OptionalStorage.facet: %OptionalStorage.type = facet_value constants.%ptr.f1f, (constants.%OptionalStorage.impl_witness.1a7) [concrete = constants.%OptionalStorage.facet.1d2]
// CHECK:STDOUT:       %.loc33_18.2: %OptionalStorage.type = converted constants.%ptr.f1f, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.1d2]
// CHECK:STDOUT:       %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.1d2) [concrete = constants.%Optional.f1b]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.19a: @U.as_type.as.ImplicitAs.impl.1f3.%U.as_type.as.ImplicitAs.impl.Convert.type (%U.as_type.as.ImplicitAs.impl.Convert.type.737) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @U.as_type.as.ImplicitAs.impl.1f3.%U.as_type.as.ImplicitAs.impl.Convert (constants.%U.as_type.as.ImplicitAs.impl.Convert.644)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.ee9 = impl_witness_table (%Core.import_ref.19a), @U.as_type.as.ImplicitAs.impl.1f3 [concrete]
// CHECK:STDOUT:   %Core.import_ref.3ef: @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert.type (%T.as_type.as.OptionalAs.impl.Convert.type.61b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert (constants.%T.as_type.as.OptionalAs.impl.Convert.33d)]
// CHECK:STDOUT:   %OptionalAs.impl_witness_table.867 = impl_witness_table (%Core.import_ref.3ef), @T.as_type.as.OptionalAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @FromCpp(%slot.param: ref %Slot, %c.param: %ToItem) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %slot.ref.loc10: ref %Slot = name_ref slot, %slot
// CHECK:STDOUT:   %Set.ref.loc10: %Slot.Set.cpp_overload_set.type = name_ref Set, imports.%Slot.Set.cpp_overload_set.value [concrete = constants.%Slot.Set.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc10: <bound method> = bound_method %slot.ref.loc10, %Set.ref.loc10
// CHECK:STDOUT:   %c.ref.loc10: %ToItem = name_ref c, %c
// CHECK:STDOUT:   %OptionalStorage.facet.loc10: %OptionalStorage.type = facet_value constants.%ptr.564, (constants.%OptionalStorage.impl_witness.2dc) [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:   %.loc10_12.1: %OptionalStorage.type = converted constants.%ptr.564, %OptionalStorage.facet.loc10 [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:   %Optional.loc10: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.d75) [concrete = constants.%Optional.73f]
// CHECK:STDOUT:   %__carbon_thunk.call.loc10: init %Optional.73f = call imports.%__carbon_thunk.decl.20b56e.1(%c.ref.loc10)
// CHECK:STDOUT:   %.loc10_12.2: init %Optional.73f = converted %c.ref.loc10, %__carbon_thunk.call.loc10
// CHECK:STDOUT:   %.loc10_12.3: ref %Optional.73f = temporary_storage
// CHECK:STDOUT:   %.loc10_12.4: ref %Optional.73f = temporary %.loc10_12.3, %.loc10_12.2
// CHECK:STDOUT:   %.loc10_12.5: %Optional.73f = acquire_value %.loc10_12.4
// CHECK:STDOUT:   %.loc10_12.6: %ptr.564 = as_compatible %.loc10_12.5
// CHECK:STDOUT:   %Set__carbon_thunk.call.loc10: init %empty_tuple.type = call imports.%Set__carbon_thunk.decl(%slot.ref.loc10, %.loc10_12.6)
// CHECK:STDOUT:   %slot.ref.loc11: ref %Slot = name_ref slot, %slot
// CHECK:STDOUT:   %Set.ref.loc11: %Slot.Set.cpp_overload_set.type = name_ref Set, imports.%Slot.Set.cpp_overload_set.value [concrete = constants.%Slot.Set.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc11: <bound method> = bound_method %slot.ref.loc11, %Set.ref.loc11
// CHECK:STDOUT:   %Cpp.ref.loc11: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %GetItem.ref.loc11: %GetItem.cpp_overload_set.type = name_ref GetItem, imports.%GetItem.cpp_overload_set.value [concrete = constants.%GetItem.cpp_overload_set.value]
// CHECK:STDOUT:   %GetItem__carbon_thunk.call.loc11: init %Optional.73f = call imports.%GetItem__carbon_thunk.decl()
// CHECK:STDOUT:   %OptionalStorage.facet.loc11: %OptionalStorage.type = facet_value constants.%ptr.564, (constants.%OptionalStorage.impl_witness.2dc) [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:   %.loc11_24.1: %OptionalStorage.type = converted constants.%ptr.564, %OptionalStorage.facet.loc11 [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:   %Optional.loc11: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.d75) [concrete = constants.%Optional.73f]
// CHECK:STDOUT:   %.loc11_24.2: ref %Optional.73f = temporary_storage
// CHECK:STDOUT:   %.loc11_24.3: ref %Optional.73f = temporary %.loc11_24.2, %GetItem__carbon_thunk.call.loc11
// CHECK:STDOUT:   %.loc11_24.4: %Optional.73f = acquire_value %.loc11_24.3
// CHECK:STDOUT:   %.loc11_24.5: %ptr.564 = as_compatible %.loc11_24.4
// CHECK:STDOUT:   %Set__carbon_thunk.call.loc11: init %empty_tuple.type = call imports.%Set__carbon_thunk.decl(%slot.ref.loc11, %.loc11_24.5)
// CHECK:STDOUT:   %slot.ref.loc12: ref %Slot = name_ref slot, %slot
// CHECK:STDOUT:   %SetRvalue.ref.loc12: %Slot.SetRvalue.cpp_overload_set.type = name_ref SetRvalue, imports.%Slot.SetRvalue.cpp_overload_set.value [concrete = constants.%Slot.SetRvalue.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc12_7: <bound method> = bound_method %slot.ref.loc12, %SetRvalue.ref.loc12
// CHECK:STDOUT:   %c.ref.loc12: %ToItem = name_ref c, %c
// CHECK:STDOUT:   %OptionalStorage.facet.loc12: %OptionalStorage.type = facet_value constants.%ptr.564, (constants.%OptionalStorage.impl_witness.2dc) [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:   %.loc12_18.1: %OptionalStorage.type = converted constants.%ptr.564, %OptionalStorage.facet.loc12 [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:   %Optional.loc12: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.d75) [concrete = constants.%Optional.73f]
// CHECK:STDOUT:   %__carbon_thunk.call.loc12: init %Optional.73f = call imports.%__carbon_thunk.decl.20b56e.1(%c.ref.loc12)
// CHECK:STDOUT:   %.loc12_18.2: init %Optional.73f = converted %c.ref.loc12, %__carbon_thunk.call.loc12
// CHECK:STDOUT:   %.loc12_18.3: ref %Optional.73f = temporary_storage
// CHECK:STDOUT:   %.loc12_18.4: ref %Optional.73f = temporary %.loc12_18.3, %.loc12_18.2
// CHECK:STDOUT:   %.loc12_18.5: %Optional.73f = acquire_value %.loc12_18.4
// CHECK:STDOUT:   %impl.elem0: %.6f5 = impl_witness_access constants.%Copy.impl_witness.044, element0 [concrete = constants.%Optional.as.Copy.impl.Op.543]
// CHECK:STDOUT:   %bound_method.loc12_18.1: <bound method> = bound_method %.loc12_18.5, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.Copy.impl.Op(constants.%OptionalStorage.facet.d75) [concrete = constants.%Optional.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc12_18.2: <bound method> = bound_method %.loc12_18.5, %specific_fn
// CHECK:STDOUT:   %Optional.as.Copy.impl.Op.call: init %Optional.73f = call %bound_method.loc12_18.2(%.loc12_18.5)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %addr.loc12: %ptr.f1f = addr_of %.1
// CHECK:STDOUT:   %SetRvalue__carbon_thunk.call.loc12: init %empty_tuple.type = call imports.%SetRvalue__carbon_thunk.decl(%slot.ref.loc12, %addr.loc12)
// CHECK:STDOUT:   %slot.ref.loc13: ref %Slot = name_ref slot, %slot
// CHECK:STDOUT:   %SetRvalue.ref.loc13: %Slot.SetRvalue.cpp_overload_set.type = name_ref SetRvalue, imports.%Slot.SetRvalue.cpp_overload_set.value [concrete = constants.%Slot.SetRvalue.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc13: <bound method> = bound_method %slot.ref.loc13, %SetRvalue.ref.loc13
// CHECK:STDOUT:   %Cpp.ref.loc13: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %GetItem.ref.loc13: %GetItem.cpp_overload_set.type = name_ref GetItem, imports.%GetItem.cpp_overload_set.value [concrete = constants.%GetItem.cpp_overload_set.value]
// CHECK:STDOUT:   %GetItem__carbon_thunk.call.loc13: init %Optional.73f = call imports.%GetItem__carbon_thunk.decl()
// CHECK:STDOUT:   %OptionalStorage.facet.loc13: %OptionalStorage.type = facet_value constants.%ptr.564, (constants.%OptionalStorage.impl_witness.2dc) [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:   %.loc13: %OptionalStorage.type = converted constants.%ptr.564, %OptionalStorage.facet.loc13 [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:   %Optional.loc13: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.d75) [concrete = constants.%Optional.73f]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %addr.loc13: %ptr.f1f = addr_of %.2
// CHECK:STDOUT:   %SetRvalue__carbon_thunk.call.loc13: init %empty_tuple.type = call imports.%SetRvalue__carbon_thunk.decl(%slot.ref.loc13, %addr.loc13)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10(%self.param: ref %Optional.73f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @FromCarbon(%slot.param: ref %Slot, %p.param: %ptr.564, %o.param: %Optional.73f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %slot.ref.loc20: ref %Slot = name_ref slot, %slot
// CHECK:STDOUT:   %Set.ref.loc20: %Slot.Set.cpp_overload_set.type = name_ref Set, imports.%Slot.Set.cpp_overload_set.value [concrete = constants.%Slot.Set.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc20: <bound method> = bound_method %slot.ref.loc20, %Set.ref.loc20
// CHECK:STDOUT:   %p.ref.loc20: %ptr.564 = name_ref p, %p
// CHECK:STDOUT:   %Set__carbon_thunk.call.loc20: init %empty_tuple.type = call imports.%Set__carbon_thunk.decl(%slot.ref.loc20, %p.ref.loc20)
// CHECK:STDOUT:   %slot.ref.loc21: ref %Slot = name_ref slot, %slot
// CHECK:STDOUT:   %Set.ref.loc21: %Slot.Set.cpp_overload_set.type = name_ref Set, imports.%Slot.Set.cpp_overload_set.value [concrete = constants.%Slot.Set.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc21: <bound method> = bound_method %slot.ref.loc21, %Set.ref.loc21
// CHECK:STDOUT:   %o.ref: %Optional.73f = name_ref o, %o
// CHECK:STDOUT:   %OptionalStorage.facet.loc21: %OptionalStorage.type = facet_value constants.%ptr.564, (constants.%OptionalStorage.impl_witness.2dc) [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:   %.loc21_12.1: %OptionalStorage.type = converted constants.%ptr.564, %OptionalStorage.facet.loc21 [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:   %Optional.loc21: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.d75) [concrete = constants.%Optional.73f]
// CHECK:STDOUT:   %.loc21_12.2: %ptr.564 = as_compatible %o.ref
// CHECK:STDOUT:   %Set__carbon_thunk.call.loc21: init %empty_tuple.type = call imports.%Set__carbon_thunk.decl(%slot.ref.loc21, %.loc21_12.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Reference(%slot.param: ref %Slot, %c.param: ref %ToItemRef, %p.param: ref %ptr.564, %o.param: ref %Optional.73f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %slot.ref.loc30: ref %Slot = name_ref slot, %slot
// CHECK:STDOUT:   %SetLvalue.ref.loc30: %Slot.SetLvalue.cpp_overload_set.type = name_ref SetLvalue, imports.%Slot.SetLvalue.cpp_overload_set.value [concrete = constants.%Slot.SetLvalue.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc30: <bound method> = bound_method %slot.ref.loc30, %SetLvalue.ref.loc30
// CHECK:STDOUT:   %c.ref: ref %ToItemRef = name_ref c, %c
// CHECK:STDOUT:   %.loc30_18.1: %ToItemRef = ref_tag %c.ref
// CHECK:STDOUT:   %OptionalStorage.facet.loc30: %OptionalStorage.type = facet_value constants.%ptr.564, (constants.%OptionalStorage.impl_witness.2dc) [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:   %.loc30_18.2: %OptionalStorage.type = converted constants.%ptr.564, %OptionalStorage.facet.loc30 [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:   %Optional.loc30: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.d75) [concrete = constants.%Optional.73f]
// CHECK:STDOUT:   %.loc30_22: %ToItemRef = acquire_value %c.ref
// CHECK:STDOUT:   %__carbon_thunk.call: ref %Optional.73f = call imports.%__carbon_thunk.decl.20b56e.2(%.loc30_22)
// CHECK:STDOUT:   %.loc30_18.3: ref %Optional.73f = converted %.loc30_18.1, %__carbon_thunk.call
// CHECK:STDOUT:   %.loc30_18.4: ref %ptr.564 = as_compatible %.loc30_18.3
// CHECK:STDOUT:   %SetLvalue__carbon_thunk.call.loc30: init %empty_tuple.type = call imports.%SetLvalue__carbon_thunk.decl(%slot.ref.loc30, %.loc30_18.4)
// CHECK:STDOUT:   %slot.ref.loc31: ref %Slot = name_ref slot, %slot
// CHECK:STDOUT:   %SetLvalue.ref.loc31: %Slot.SetLvalue.cpp_overload_set.type = name_ref SetLvalue, imports.%Slot.SetLvalue.cpp_overload_set.value [concrete = constants.%Slot.SetLvalue.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc31: <bound method> = bound_method %slot.ref.loc31, %SetLvalue.ref.loc31
// CHECK:STDOUT:   %p.ref.loc31: ref %ptr.564 = name_ref p, %p
// CHECK:STDOUT:   %.loc31: %ptr.564 = ref_tag %p.ref.loc31
// CHECK:STDOUT:   %SetLvalue__carbon_thunk.call.loc31: init %empty_tuple.type = call imports.%SetLvalue__carbon_thunk.decl(%slot.ref.loc31, %p.ref.loc31)
// CHECK:STDOUT:   %slot.ref.loc32: ref %Slot = name_ref slot, %slot
// CHECK:STDOUT:   %SetLvalue.ref.loc32: %Slot.SetLvalue.cpp_overload_set.type = name_ref SetLvalue, imports.%Slot.SetLvalue.cpp_overload_set.value [concrete = constants.%Slot.SetLvalue.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc32: <bound method> = bound_method %slot.ref.loc32, %SetLvalue.ref.loc32
// CHECK:STDOUT:   %o.ref.loc32: ref %Optional.73f = name_ref o, %o
// CHECK:STDOUT:   %.loc32_18.1: %Optional.73f = ref_tag %o.ref.loc32
// CHECK:STDOUT:   %OptionalStorage.facet.loc32: %OptionalStorage.type = facet_value constants.%ptr.564, (constants.%OptionalStorage.impl_witness.2dc) [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:   %.loc32_18.2: %OptionalStorage.type = converted constants.%ptr.564, %OptionalStorage.facet.loc32 [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:   %Optional.loc32: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.d75) [concrete = constants.%Optional.73f]
// CHECK:STDOUT:   %.loc32_18.3: ref %ptr.564 = as_compatible %o.ref.loc32
// CHECK:STDOUT:   %SetLvalue__carbon_thunk.call.loc32: init %empty_tuple.type = call imports.%SetLvalue__carbon_thunk.decl(%slot.ref.loc32, %.loc32_18.3)
// CHECK:STDOUT:   %slot.ref.loc33: ref %Slot = name_ref slot, %slot
// CHECK:STDOUT:   %SetFrom.ref.loc33: %Slot.SetFrom.cpp_overload_set.type = name_ref SetFrom, imports.%Slot.SetFrom.cpp_overload_set.value [concrete = constants.%Slot.SetFrom.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc33_7: <bound method> = bound_method %slot.ref.loc33, %SetFrom.ref.loc33
// CHECK:STDOUT:   %p.ref.loc33: ref %ptr.564 = name_ref p, %p
// CHECK:STDOUT:   %addr.loc33: %ptr.f1f = addr_of %p.ref.loc33
// CHECK:STDOUT:   %impl.elem0.loc33: %.3a8 = impl_witness_access constants.%ImplicitAs.impl_witness.89d, element0 [concrete = constants.%U.as_type.as.ImplicitAs.impl.Convert.785]
// CHECK:STDOUT:   %bound_method.loc33_16.1: <bound method> = bound_method %addr.loc33, %impl.elem0.loc33
// CHECK:STDOUT:   %specific_fn.loc33: <specific function> = specific_function %impl.elem0.loc33, @U.as_type.as.ImplicitAs.impl.Convert.2(constants.%OptionalStorage.facet.1d2, constants.%OptionalAs.facet.8c6) [concrete = constants.%U.as_type.as.ImplicitAs.impl.Convert.specific_fn.8da]
// CHECK:STDOUT:   %bound_method.loc33_16.2: <bound method> = bound_method %addr.loc33, %specific_fn.loc33
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.call.loc33: init %Optional.f1b = call %bound_method.loc33_16.2(%addr.loc33)
// CHECK:STDOUT:   %.loc33_16.1: init %Optional.f1b = converted %addr.loc33, %U.as_type.as.ImplicitAs.impl.Convert.call.loc33
// CHECK:STDOUT:   %.loc33_16.2: ref %Optional.f1b = temporary_storage
// CHECK:STDOUT:   %.loc33_16.3: ref %Optional.f1b = temporary %.loc33_16.2, %.loc33_16.1
// CHECK:STDOUT:   %.loc33_16.4: %Optional.f1b = acquire_value %.loc33_16.3
// CHECK:STDOUT:   %SetFrom__carbon_thunk.call.loc33: init %empty_tuple.type = call imports.%SetFrom__carbon_thunk.decl(%slot.ref.loc33, %.loc33_16.4)
// CHECK:STDOUT:   %slot.ref.loc34: ref %Slot = name_ref slot, %slot
// CHECK:STDOUT:   %SetFrom.ref.loc34: %Slot.SetFrom.cpp_overload_set.type = name_ref SetFrom, imports.%Slot.SetFrom.cpp_overload_set.value [concrete = constants.%Slot.SetFrom.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc34_7: <bound method> = bound_method %slot.ref.loc34, %SetFrom.ref.loc34
// CHECK:STDOUT:   %o.ref.loc34: ref %Optional.73f = name_ref o, %o
// CHECK:STDOUT:   %addr.loc34: %ptr.ab3 = addr_of %o.ref.loc34
// CHECK:STDOUT:   %OptionalStorage.facet.loc34_16.1: %OptionalStorage.type = facet_value constants.%ptr.564, (constants.%OptionalStorage.impl_witness.2dc) [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:   %.loc34_16.1: %OptionalStorage.type = converted constants.%ptr.564, %OptionalStorage.facet.loc34_16.1 [concrete = constants.%OptionalStorage.facet.d75]
// CHECK:STDOUT:   %Optional.loc34_16.1: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.d75) [concrete = constants.%Optional.73f]
// CHECK:STDOUT:   %OptionalStorage.facet.loc34_16.2: %OptionalStorage.type = facet_value constants.%ptr.ab3, (constants.%OptionalStorage.impl_witness.595) [concrete = constants.%OptionalStorage.facet.1cd]
// CHECK:STDOUT:   %.loc34_16.2: %OptionalStorage.type = converted constants.%ptr.ab3, %OptionalStorage.facet.loc34_16.2 [concrete = constants.%OptionalStorage.facet.1cd]
// CHECK:STDOUT:   %Optional.loc34_16.2: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.1cd) [concrete = constants.%Optional.0bc]
// CHECK:STDOUT:   %impl.elem0.loc34: %.2e4 = impl_witness_access constants.%ImplicitAs.impl_witness.a7e, element0 [concrete = constants.%U.as_type.as.ImplicitAs.impl.Convert.d0b]
// CHECK:STDOUT:   %bound_method.loc34_16.1: <bound method> = bound_method %addr.loc34, %impl.elem0.loc34
// CHECK:STDOUT:   %specific_fn.loc34: <specific function> = specific_function %impl.elem0.loc34, @U.as_type.as.ImplicitAs.impl.Convert.2(constants.%OptionalStorage.facet.1cd, constants.%OptionalAs.facet.068) [concrete = constants.%U.as_type.as.ImplicitAs.impl.Convert.specific_fn.927]
// CHECK:STDOUT:   %bound_method.loc34_16.2: <bound method> = bound_method %addr.loc34, %specific_fn.loc34
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.call.loc34: init %Optional.0bc = call %bound_method.loc34_16.2(%addr.loc34)
// CHECK:STDOUT:   %.loc34_16.3: init %Optional.0bc = converted %addr.loc34, %U.as_type.as.ImplicitAs.impl.Convert.call.loc34
// CHECK:STDOUT:   %.loc34_16.4: ref %Optional.0bc = temporary_storage
// CHECK:STDOUT:   %.loc34_16.5: ref %Optional.0bc = temporary %.loc34_16.4, %.loc34_16.3
// CHECK:STDOUT:   %.loc34_16.6: %Optional.0bc = acquire_value %.loc34_16.5
// CHECK:STDOUT:   %.loc34_16.7: %Optional.f1b = as_compatible %.loc34_16.6
// CHECK:STDOUT:   %SetFrom__carbon_thunk.call.loc34: init %empty_tuple.type = call imports.%SetFrom__carbon_thunk.decl(%slot.ref.loc34, %.loc34_16.7)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc33(%self.param: ref %Optional.f1b) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34(%self.param: ref %Optional.0bc) = "no_op";
// CHECK:STDOUT:
