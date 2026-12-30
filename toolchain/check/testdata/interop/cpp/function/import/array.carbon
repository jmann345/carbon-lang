// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/import/array.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/import/array.carbon

// In C++, `const` in the type of an array belongs to the elements. As for other
// types, the Carbon type of a parameter `const T&` is not `const`.

// --- const_array.h

auto TakesConstArray(const int (&a)[2]) -> void;
auto TakesNestedConstArray(const int (&a)[2][3]) -> void;
auto TakesConstArrayOfPointers(int* _Nonnull const (&a)[2]) -> void;
auto TakesConstArrayOfNullable(int* _Nullable const (&a)[2]) -> void;

using Pair = int[2];
auto TakesConstPair(const Pair& a) -> void;

using ConstPointer = int* _Nonnull const;
auto TakesConstPointer(ConstPointer& p) -> void;

template <class T, unsigned long N>
auto TakesAnyArray(const T (&a)[N]) -> void;

// --- call_const_array.carbon

library "[[@TEST_NAME]]";

import Cpp library "const_array.h";

fn F(a: array(i32, 2), nested: array(array(i32, 3), 2),
     pointers: array(i32*, 2), nullable: array(Core.Optional(i32*), 2)) {
  //@dump-sem-ir-begin
  Cpp.TakesConstArray(a);
  Cpp.TakesNestedConstArray(nested);
  Cpp.TakesConstArrayOfPointers(pointers);
  Cpp.TakesConstArrayOfNullable(nullable);
  Cpp.TakesConstPair(a);
  Cpp.TakesAnyArray(a);
  Cpp.TakesAnyArray(pointers);
  //@dump-sem-ir-end
}

fn FromTuple() {
  Cpp.TakesConstArray((1, 2));
  Cpp.TakesNestedConstArray(((1, 2, 3), (4, 5, 6)));
  Cpp.TakesConstPair((1, 2));
}

// The `const` of an alias is removed too, and the `_Nonnull` below it is kept.
fn Pointer(p: i32*) {
  Cpp.TakesConstPointer(p);
}

// --- fail_const_array_size.carbon

library "[[@TEST_NAME]]";

import Cpp library "const_array.h";

fn F(a: array(i32, 3)) {
  // CHECK:STDERR:        ╭─┤ fail_const_array_size.carbon:[[@LINE+15]]:3
  // CHECK:STDERR: ->     │   Cpp.TakesConstArray(a);
  // CHECK:STDERR:        ·   ━━━━━━━━━┳━━━━━━━━━
  // CHECK:STDERR:        ·            ┗━━┫ error: no matching function for call to 'TakesConstArray'
  // CHECK:STDERR:        ·               ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./const_array.h
  // CHECK:STDERR:        │ auto TakesConstArray(const int (&a)[2]) -> void;
  // CHECK:STDERR:        ·      ┬               ┬────────────────
  // CHECK:STDERR:        ·      ╰──────────────────┤ candidate function not viable [CppInteropParseNote]
  // CHECK:STDERR:        ·                      ╰────┤ no known conversion from 'int[3]' to 'const int[2]'
  // CHECK:STDERR:        ·                           │ for 1st argument
  // CHECK:STDERR:        ·                           │ [CppInteropParseNoteReason]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.TakesConstArray(a);
}

// --- fail_todo_const_unknown_size.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''
auto TakesUnknownSize(const int (&a)[]) -> void;
''';

fn F(a: array(i32, 2)) {
  // C++20 allows this call.
  // CHECK:STDERR:        ╭─┤ fail_todo_const_unknown_size.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   Cpp.TakesUnknownSize(a);
  // CHECK:STDERR:        ·   ━━━━┳━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: semantics TODO: `Unsupported: parameter type: const int (&)[]`
  // CHECK:STDERR:        ·          ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.TakesUnknownSize(a);
}

// CHECK:STDOUT: --- call_const_array.carbon = $call_const_array
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Array.641: type = class_type @Array, @Array(%i32, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %Array.95c: type = class_type @Array, @Array(%i32, %int_3.1ba) [concrete]
// CHECK:STDOUT:   %Array.09a: type = class_type @Array, @Array(%Array.95c, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %Array.fab: type = class_type @Array, @Array(%ptr.a17, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T.d9f [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.a84: <witness> = lookup_impl_witness %ptr.4f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.753: <witness> = lookup_impl_witness %ptr.4f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.e77: %Destroy.type = facet_value %ptr.4f0, (%SubobjectDestroy.lookup_impl_witness.a84, %DestroyImpl.lookup_impl_witness.753) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.923: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.e77) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.f09: <witness> = lookup_impl_witness %MaybeUnformed.923, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.6c3: <witness> = lookup_impl_witness %MaybeUnformed.923, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.001: %Destroy.type = facet_value %MaybeUnformed.923, (%SubobjectDestroy.lookup_impl_witness.f09, %DestroyImpl.lookup_impl_witness.6c3) [symbolic]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.cde: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%i32) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet: %OptionalStorage.type = facet_value %ptr.a17, (%OptionalStorage.impl_witness.cde) [concrete]
// CHECK:STDOUT:   %Optional.ceb: type = class_type @Optional, @Optional(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %Array.ad0: type = class_type @Array, @Array(%Optional.ceb, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %TakesConstArray.cpp_overload_set.type: type = cpp_overload_set_type @TakesConstArray.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakesConstArray.cpp_overload_set.value: %TakesConstArray.cpp_overload_set.type = cpp_overload_set_value @TakesConstArray.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const.6df: type = const_type %Array.641 [concrete]
// CHECK:STDOUT:   %ptr.d41: type = ptr_type %const.6df [concrete]
// CHECK:STDOUT:   %TakesConstArray__carbon_thunk.type: type = fn_type @TakesConstArray__carbon_thunk [concrete]
// CHECK:STDOUT:   %TakesConstArray__carbon_thunk: %TakesConstArray__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.ace: type = ptr_type %Array.641 [concrete]
// CHECK:STDOUT:   %TakesNestedConstArray.cpp_overload_set.type: type = cpp_overload_set_type @TakesNestedConstArray.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakesNestedConstArray.cpp_overload_set.value: %TakesNestedConstArray.cpp_overload_set.type = cpp_overload_set_value @TakesNestedConstArray.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const.ca4: type = const_type %Array.09a [concrete]
// CHECK:STDOUT:   %ptr.b1c: type = ptr_type %const.ca4 [concrete]
// CHECK:STDOUT:   %TakesNestedConstArray__carbon_thunk.type: type = fn_type @TakesNestedConstArray__carbon_thunk [concrete]
// CHECK:STDOUT:   %TakesNestedConstArray__carbon_thunk: %TakesNestedConstArray__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.615: type = ptr_type %Array.09a [concrete]
// CHECK:STDOUT:   %TakesConstArrayOfPointers.cpp_overload_set.type: type = cpp_overload_set_type @TakesConstArrayOfPointers.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakesConstArrayOfPointers.cpp_overload_set.value: %TakesConstArrayOfPointers.cpp_overload_set.type = cpp_overload_set_value @TakesConstArrayOfPointers.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const.d12: type = const_type %Array.fab [concrete]
// CHECK:STDOUT:   %ptr.60a: type = ptr_type %const.d12 [concrete]
// CHECK:STDOUT:   %TakesConstArrayOfPointers__carbon_thunk.type: type = fn_type @TakesConstArrayOfPointers__carbon_thunk [concrete]
// CHECK:STDOUT:   %TakesConstArrayOfPointers__carbon_thunk: %TakesConstArrayOfPointers__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.976: type = ptr_type %Array.fab [concrete]
// CHECK:STDOUT:   %TakesConstArrayOfNullable.cpp_overload_set.type: type = cpp_overload_set_type @TakesConstArrayOfNullable.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakesConstArrayOfNullable.cpp_overload_set.value: %TakesConstArrayOfNullable.cpp_overload_set.type = cpp_overload_set_value @TakesConstArrayOfNullable.cpp_overload_set [concrete]
// CHECK:STDOUT:   %const.0cf: type = const_type %Array.ad0 [concrete]
// CHECK:STDOUT:   %ptr.f4e: type = ptr_type %const.0cf [concrete]
// CHECK:STDOUT:   %TakesConstArrayOfNullable__carbon_thunk.type: type = fn_type @TakesConstArrayOfNullable__carbon_thunk [concrete]
// CHECK:STDOUT:   %TakesConstArrayOfNullable__carbon_thunk: %TakesConstArrayOfNullable__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.27d: type = ptr_type %Array.ad0 [concrete]
// CHECK:STDOUT:   %TakesConstPair.cpp_overload_set.type: type = cpp_overload_set_type @TakesConstPair.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakesConstPair.cpp_overload_set.value: %TakesConstPair.cpp_overload_set.type = cpp_overload_set_value @TakesConstPair.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakesConstPair__carbon_thunk.type: type = fn_type @TakesConstPair__carbon_thunk [concrete]
// CHECK:STDOUT:   %TakesConstPair__carbon_thunk: %TakesConstPair__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %TakesAnyArray.cpp_overload_set.type: type = cpp_overload_set_type @TakesAnyArray.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakesAnyArray.cpp_overload_set.value: %TakesAnyArray.cpp_overload_set.type = cpp_overload_set_value @TakesAnyArray.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakesAnyArray__carbon_thunk.type.e12299.1: type = fn_type @TakesAnyArray__carbon_thunk.1 [concrete]
// CHECK:STDOUT:   %TakesAnyArray__carbon_thunk.a29f81.1: %TakesAnyArray__carbon_thunk.type.e12299.1 = struct_value () [concrete]
// CHECK:STDOUT:   %TakesAnyArray__carbon_thunk.type.e12299.2: type = fn_type @TakesAnyArray__carbon_thunk.2 [concrete]
// CHECK:STDOUT:   %TakesAnyArray__carbon_thunk.a29f81.2: %TakesAnyArray__carbon_thunk.type.e12299.2 = struct_value () [concrete]
// CHECK:STDOUT:   %TakesConstPointer.cpp_overload_set.type: type = cpp_overload_set_type @TakesConstPointer.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakesConstPointer.cpp_overload_set.value: %TakesConstPointer.cpp_overload_set.type = cpp_overload_set_value @TakesConstPointer.cpp_overload_set [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .TakesConstArray = %TakesConstArray.cpp_overload_set.value
// CHECK:STDOUT:     .TakesNestedConstArray = %TakesNestedConstArray.cpp_overload_set.value
// CHECK:STDOUT:     .TakesConstArrayOfPointers = %TakesConstArrayOfPointers.cpp_overload_set.value
// CHECK:STDOUT:     .TakesConstArrayOfNullable = %TakesConstArrayOfNullable.cpp_overload_set.value
// CHECK:STDOUT:     .TakesConstPair = %TakesConstPair.cpp_overload_set.value
// CHECK:STDOUT:     .TakesAnyArray = %TakesAnyArray.cpp_overload_set.value
// CHECK:STDOUT:     .TakesConstPointer = %TakesConstPointer.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.99a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.001)]
// CHECK:STDOUT:   %Core.import_ref.e848 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.48b = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f17 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.85d72 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.969 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.c1b = impl_witness_table (%Core.import_ref.99a, %Core.import_ref.e848, %Core.import_ref.48b, %Core.import_ref.f17, %Core.import_ref.85d72, %Core.import_ref.969), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %TakesConstArray.cpp_overload_set.value: %TakesConstArray.cpp_overload_set.type = cpp_overload_set_value @TakesConstArray.cpp_overload_set [concrete = constants.%TakesConstArray.cpp_overload_set.value]
// CHECK:STDOUT:   %TakesConstArray__carbon_thunk.decl: %TakesConstArray__carbon_thunk.type = fn_decl @TakesConstArray__carbon_thunk [concrete = constants.%TakesConstArray__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %TakesNestedConstArray.cpp_overload_set.value: %TakesNestedConstArray.cpp_overload_set.type = cpp_overload_set_value @TakesNestedConstArray.cpp_overload_set [concrete = constants.%TakesNestedConstArray.cpp_overload_set.value]
// CHECK:STDOUT:   %TakesNestedConstArray__carbon_thunk.decl: %TakesNestedConstArray__carbon_thunk.type = fn_decl @TakesNestedConstArray__carbon_thunk [concrete = constants.%TakesNestedConstArray__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %TakesConstArrayOfPointers.cpp_overload_set.value: %TakesConstArrayOfPointers.cpp_overload_set.type = cpp_overload_set_value @TakesConstArrayOfPointers.cpp_overload_set [concrete = constants.%TakesConstArrayOfPointers.cpp_overload_set.value]
// CHECK:STDOUT:   %TakesConstArrayOfPointers__carbon_thunk.decl: %TakesConstArrayOfPointers__carbon_thunk.type = fn_decl @TakesConstArrayOfPointers__carbon_thunk [concrete = constants.%TakesConstArrayOfPointers__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %TakesConstArrayOfNullable.cpp_overload_set.value: %TakesConstArrayOfNullable.cpp_overload_set.type = cpp_overload_set_value @TakesConstArrayOfNullable.cpp_overload_set [concrete = constants.%TakesConstArrayOfNullable.cpp_overload_set.value]
// CHECK:STDOUT:   %TakesConstArrayOfNullable__carbon_thunk.decl: %TakesConstArrayOfNullable__carbon_thunk.type = fn_decl @TakesConstArrayOfNullable__carbon_thunk [concrete = constants.%TakesConstArrayOfNullable__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %TakesConstPair.cpp_overload_set.value: %TakesConstPair.cpp_overload_set.type = cpp_overload_set_value @TakesConstPair.cpp_overload_set [concrete = constants.%TakesConstPair.cpp_overload_set.value]
// CHECK:STDOUT:   %TakesConstPair__carbon_thunk.decl: %TakesConstPair__carbon_thunk.type = fn_decl @TakesConstPair__carbon_thunk [concrete = constants.%TakesConstPair__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %TakesAnyArray.cpp_overload_set.value: %TakesAnyArray.cpp_overload_set.type = cpp_overload_set_value @TakesAnyArray.cpp_overload_set [concrete = constants.%TakesAnyArray.cpp_overload_set.value]
// CHECK:STDOUT:   %TakesAnyArray__carbon_thunk.decl.f9465c.1: %TakesAnyArray__carbon_thunk.type.e12299.1 = fn_decl @TakesAnyArray__carbon_thunk.1 [concrete = constants.%TakesAnyArray__carbon_thunk.a29f81.1] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %TakesAnyArray__carbon_thunk.decl.f9465c.2: %TakesAnyArray__carbon_thunk.type.e12299.2 = fn_decl @TakesAnyArray__carbon_thunk.2 [concrete = constants.%TakesAnyArray__carbon_thunk.a29f81.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %TakesConstPointer.cpp_overload_set.value: %TakesConstPointer.cpp_overload_set.type = cpp_overload_set_value @TakesConstPointer.cpp_overload_set [concrete = constants.%TakesConstPointer.cpp_overload_set.value]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: %Array.641, %nested.param: %Array.09a, %pointers.param: %Array.fab, %nullable.param: %Array.ad0) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref.loc9: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %TakesConstArray.ref: %TakesConstArray.cpp_overload_set.type = name_ref TakesConstArray, imports.%TakesConstArray.cpp_overload_set.value [concrete = constants.%TakesConstArray.cpp_overload_set.value]
// CHECK:STDOUT:   %a.ref.loc9: %Array.641 = name_ref a, %a
// CHECK:STDOUT:   %.loc9_23: ref %Array.641 = value_as_ref %a.ref.loc9
// CHECK:STDOUT:   %addr.loc9: %ptr.ace = addr_of %.loc9_23
// CHECK:STDOUT:   %.loc9_24.1: %ptr.d41 = as_compatible %addr.loc9
// CHECK:STDOUT:   %.loc9_24.2: %ptr.d41 = converted %addr.loc9, %.loc9_24.1
// CHECK:STDOUT:   %TakesConstArray__carbon_thunk.call: init %empty_tuple.type = call imports.%TakesConstArray__carbon_thunk.decl(%.loc9_24.2)
// CHECK:STDOUT:   %Cpp.ref.loc10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %TakesNestedConstArray.ref: %TakesNestedConstArray.cpp_overload_set.type = name_ref TakesNestedConstArray, imports.%TakesNestedConstArray.cpp_overload_set.value [concrete = constants.%TakesNestedConstArray.cpp_overload_set.value]
// CHECK:STDOUT:   %nested.ref: %Array.09a = name_ref nested, %nested
// CHECK:STDOUT:   %.loc10_29: ref %Array.09a = value_as_ref %nested.ref
// CHECK:STDOUT:   %addr.loc10: %ptr.615 = addr_of %.loc10_29
// CHECK:STDOUT:   %.loc10_35.1: %ptr.b1c = as_compatible %addr.loc10
// CHECK:STDOUT:   %.loc10_35.2: %ptr.b1c = converted %addr.loc10, %.loc10_35.1
// CHECK:STDOUT:   %TakesNestedConstArray__carbon_thunk.call: init %empty_tuple.type = call imports.%TakesNestedConstArray__carbon_thunk.decl(%.loc10_35.2)
// CHECK:STDOUT:   %Cpp.ref.loc11: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %TakesConstArrayOfPointers.ref: %TakesConstArrayOfPointers.cpp_overload_set.type = name_ref TakesConstArrayOfPointers, imports.%TakesConstArrayOfPointers.cpp_overload_set.value [concrete = constants.%TakesConstArrayOfPointers.cpp_overload_set.value]
// CHECK:STDOUT:   %pointers.ref.loc11: %Array.fab = name_ref pointers, %pointers
// CHECK:STDOUT:   %.loc11_33: ref %Array.fab = value_as_ref %pointers.ref.loc11
// CHECK:STDOUT:   %addr.loc11: %ptr.976 = addr_of %.loc11_33
// CHECK:STDOUT:   %.loc11_41.1: %ptr.60a = as_compatible %addr.loc11
// CHECK:STDOUT:   %.loc11_41.2: %ptr.60a = converted %addr.loc11, %.loc11_41.1
// CHECK:STDOUT:   %TakesConstArrayOfPointers__carbon_thunk.call: init %empty_tuple.type = call imports.%TakesConstArrayOfPointers__carbon_thunk.decl(%.loc11_41.2)
// CHECK:STDOUT:   %Cpp.ref.loc12: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %TakesConstArrayOfNullable.ref: %TakesConstArrayOfNullable.cpp_overload_set.type = name_ref TakesConstArrayOfNullable, imports.%TakesConstArrayOfNullable.cpp_overload_set.value [concrete = constants.%TakesConstArrayOfNullable.cpp_overload_set.value]
// CHECK:STDOUT:   %nullable.ref: %Array.ad0 = name_ref nullable, %nullable
// CHECK:STDOUT:   %.loc12_33: ref %Array.ad0 = value_as_ref %nullable.ref
// CHECK:STDOUT:   %addr.loc12: %ptr.27d = addr_of %.loc12_33
// CHECK:STDOUT:   %.loc12_41.1: %ptr.f4e = as_compatible %addr.loc12
// CHECK:STDOUT:   %.loc12_41.2: %ptr.f4e = converted %addr.loc12, %.loc12_41.1
// CHECK:STDOUT:   %TakesConstArrayOfNullable__carbon_thunk.call: init %empty_tuple.type = call imports.%TakesConstArrayOfNullable__carbon_thunk.decl(%.loc12_41.2)
// CHECK:STDOUT:   %Cpp.ref.loc13: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %TakesConstPair.ref: %TakesConstPair.cpp_overload_set.type = name_ref TakesConstPair, imports.%TakesConstPair.cpp_overload_set.value [concrete = constants.%TakesConstPair.cpp_overload_set.value]
// CHECK:STDOUT:   %a.ref.loc13: %Array.641 = name_ref a, %a
// CHECK:STDOUT:   %.loc13_22: ref %Array.641 = value_as_ref %a.ref.loc13
// CHECK:STDOUT:   %addr.loc13: %ptr.ace = addr_of %.loc13_22
// CHECK:STDOUT:   %.loc13_23.1: %ptr.d41 = as_compatible %addr.loc13
// CHECK:STDOUT:   %.loc13_23.2: %ptr.d41 = converted %addr.loc13, %.loc13_23.1
// CHECK:STDOUT:   %TakesConstPair__carbon_thunk.call: init %empty_tuple.type = call imports.%TakesConstPair__carbon_thunk.decl(%.loc13_23.2)
// CHECK:STDOUT:   %Cpp.ref.loc14: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %TakesAnyArray.ref.loc14: %TakesAnyArray.cpp_overload_set.type = name_ref TakesAnyArray, imports.%TakesAnyArray.cpp_overload_set.value [concrete = constants.%TakesAnyArray.cpp_overload_set.value]
// CHECK:STDOUT:   %a.ref.loc14: %Array.641 = name_ref a, %a
// CHECK:STDOUT:   %.loc14_21: ref %Array.641 = value_as_ref %a.ref.loc14
// CHECK:STDOUT:   %addr.loc14: %ptr.ace = addr_of %.loc14_21
// CHECK:STDOUT:   %.loc14_22.1: %ptr.d41 = as_compatible %addr.loc14
// CHECK:STDOUT:   %.loc14_22.2: %ptr.d41 = converted %addr.loc14, %.loc14_22.1
// CHECK:STDOUT:   %TakesAnyArray__carbon_thunk.call.loc14: init %empty_tuple.type = call imports.%TakesAnyArray__carbon_thunk.decl.f9465c.1(%.loc14_22.2)
// CHECK:STDOUT:   %Cpp.ref.loc15: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %TakesAnyArray.ref.loc15: %TakesAnyArray.cpp_overload_set.type = name_ref TakesAnyArray, imports.%TakesAnyArray.cpp_overload_set.value [concrete = constants.%TakesAnyArray.cpp_overload_set.value]
// CHECK:STDOUT:   %pointers.ref.loc15: %Array.fab = name_ref pointers, %pointers
// CHECK:STDOUT:   %.loc15_21: ref %Array.fab = value_as_ref %pointers.ref.loc15
// CHECK:STDOUT:   %addr.loc15: %ptr.976 = addr_of %.loc15_21
// CHECK:STDOUT:   %.loc15_29.1: %ptr.60a = as_compatible %addr.loc15
// CHECK:STDOUT:   %.loc15_29.2: %ptr.60a = converted %addr.loc15, %.loc15_29.1
// CHECK:STDOUT:   %TakesAnyArray__carbon_thunk.call.loc15: init %empty_tuple.type = call imports.%TakesAnyArray__carbon_thunk.decl.f9465c.2(%.loc15_29.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
