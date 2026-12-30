// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/impls/implicit_as_converted_result.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/impls/implicit_as_converted_result.carbon

// --- conversions.h

struct First { int first; };
struct Base { int base; };
struct Derived : First, Base {};
struct PrivateVirtualDerived : First, private virtual Base {};

struct ToInt { operator int() const; };
struct ToFloat { operator double() const; };
struct ToPointer { operator Derived* _Nullable() const; };
struct ToNonnull { operator Derived* _Nonnull() const; };
struct ToAny { template <class T> operator T() const; };
using Array = Derived* _Nullable[2];
struct ToArray { operator Array&() const; };
using NonnullArray = Derived* _Nonnull[2];
struct ToNonnullArray { operator NonnullArray&() const; };
template <class T> struct Holder { operator T() const; };
using PointerHolder = Holder<Derived*>;
struct ToRef { operator Derived&() const; };
struct ToValue { operator Derived() const; };

struct ToExplicitFloat { explicit operator double() const; };
struct ToPrivateValue { operator PrivateVirtualDerived() const; };

// --- scalar.carbon

library "[[@TEST_NAME]]";

import Cpp library "conversions.h";

// Each target type has its own thunk, which converts the result.
fn Scalar(i: Cpp.ToInt, f: Cpp.ToFloat) {
  //@dump-sem-ir-begin
  let _: i32 = i;
  let _: i64 = i;
  let _: bool = i;
  let _: i32 = f;
  var _: i32 = f as i32;
  //@dump-sem-ir-end
}

// --- pointer.carbon

library "[[@TEST_NAME]]";

import Cpp library "conversions.h";

// The result can be null if the function's own result can be.
fn Pointer(p: Cpp.ToPointer, n: Cpp.ToNonnull) {
  //@dump-sem-ir-begin
  let _: Core.Optional(Cpp.Base*) = p;
  let _: Cpp.Base* = n;
  let _: Core.Optional(Cpp.Base*) = n;
  //@dump-sem-ir-end
}

// So can the elements of an array.
fn Array(a: Cpp.ToArray, n: Cpp.ToNonnullArray) {
  //@dump-sem-ir-begin
  let _: Core.Optional(Core.Optional(Cpp.Derived*)*) = a;
  let _: Core.Optional(Cpp.Derived**) = n;
  //@dump-sem-ir-end
}

// --- fail_pointer_can_be_null.carbon

library "[[@TEST_NAME]]";

import Cpp library "conversions.h";

fn SameType(p: Cpp.ToPointer) {
  // CHECK:STDERR:        ╭─┤ fail_pointer_can_be_null.carbon:[[@LINE+9]]:25
  // CHECK:STDERR: ->     │   let _: Cpp.Derived* = p;
  // CHECK:STDERR:        ·                         ┳
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        · ┃        `Core.Optional(Cpp.Derived* as Core.OptionalStorage)` to `Cpp.Derived*`
  // CHECK:STDERR:        · ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let _: Cpp.Derived* = p;
}

fn ToBase(p: Cpp.ToPointer) {
  // CHECK:STDERR:        ╭─┤ fail_pointer_can_be_null.carbon:[[@LINE+9]]:22
  // CHECK:STDERR: ->     │   let _: Cpp.Base* = p;
  // CHECK:STDERR:        ·                      ┳
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        · ┃        `Core.Optional(Cpp.Base* as Core.OptionalStorage)` to `Cpp.Base*`
  // CHECK:STDERR:        · ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let _: Cpp.Base* = p;
}

// The template doesn't say whether the pointer can be null.
fn Template(a: Cpp.ToAny) {
  // CHECK:STDERR:        ╭─┤ fail_pointer_can_be_null.carbon:[[@LINE+9]]:22
  // CHECK:STDERR: ->     │   let _: Cpp.Base* = a;
  // CHECK:STDERR:        ·                      ┳
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        · ┃        `Core.Optional(Cpp.Base* as Core.OptionalStorage)` to `Cpp.Base*`
  // CHECK:STDERR:        · ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let _: Cpp.Base* = a;
}

fn ClassTemplate(h: Cpp.PointerHolder) {
  // CHECK:STDERR:        ╭─┤ fail_pointer_can_be_null.carbon:[[@LINE+9]]:25
  // CHECK:STDERR: ->     │   let _: Cpp.Derived* = h;
  // CHECK:STDERR:        ·                         ┳
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        · ┃        `Core.Optional(Cpp.Derived* as Core.OptionalStorage)` to `Cpp.Derived*`
  // CHECK:STDERR:        · ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let _: Cpp.Derived* = h;
}

fn Array(a: Cpp.ToArray) {
  // CHECK:STDERR:        ╭─┤ fail_pointer_can_be_null.carbon:[[@LINE+10]]:41
  // CHECK:STDERR: ->     │   let _: Core.Optional(Cpp.Derived**) = a;
  // CHECK:STDERR:        ·                                         ┳
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        · ┃        `Core.Optional(Core.Optional(Cpp.Derived* as Core.OptionalStorage)* as Core.OptionalStorage)`
  // CHECK:STDERR:        · ┃        to `Core.Optional(Cpp.Derived** as Core.OptionalStorage)`
  // CHECK:STDERR:        · ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let _: Core.Optional(Cpp.Derived**) = a;
}

// --- class.carbon

library "[[@TEST_NAME]]";

import Cpp library "conversions.h";

// The object that the conversion function returns is converted to its base.
fn Class(r: Cpp.ToRef, v: Cpp.ToValue) {
  //@dump-sem-ir-begin
  let _: Cpp.Base = r;
  let _: Cpp.Base = v;
  var _: Cpp.Base = v;
  //@dump-sem-ir-end
}

// --- fail_rejected_by_cpp.carbon

library "[[@TEST_NAME]]";

import Cpp library "conversions.h";
inline Cpp '''
struct PrivateDerived : First, private Base {};
struct ToPrivatePointer {
  operator PrivateDerived* _Nullable() const;
};
''';

fn Explicit(f: Cpp.ToExplicitFloat) {
  // CHECK:STDERR:        ╭─┤ fail_rejected_by_cpp.carbon:[[@LINE+25]]:16
  // CHECK:STDERR: ->     │   let _: i32 = f as i32;
  // CHECK:STDERR:        ·                ┳━━━━━━━
  // CHECK:STDERR:        ·                ┗━━┫ error: cannot convert expression of type
  // CHECK:STDERR:        ·                   ┃        `Cpp.ToExplicitFloat` to `i32` with `as`
  // CHECK:STDERR:        ·                   ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_rejected_by_cpp.carbon:[[@LINE-13]]:3
  // CHECK:STDERR:        │ struct PrivateDerived : First, private Base {};
  // CHECK:STDERR:        ·                                ──────┬─────
  // CHECK:STDERR:        ·                                      ╰──┤ declared private here
  // CHECK:STDERR:        ·                                         │ [CppInteropParseNote]
  // CHECK:STDERR:        │ struct ToPrivatePointer {
  // CHECK:STDERR: ->     │   operator PrivateDerived* _Nullable() const;
  // CHECK:STDERR:        ·   ┳
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot cast 'PrivateDerived' to its private base class 'Base'
  // CHECK:STDERR:        ·      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   let _: Core.Optional(Cpp.Base*) = p;
  // CHECK:STDERR:        ·                                     ┬
  // CHECK:STDERR:        ·                                     ╰──┤ in thunk for C++ function used here
  // CHECK:STDERR:        ·                                        │ [InCppThunk]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let _: i32 = f as i32;
}

fn PrivatePointer(p: Cpp.ToPrivatePointer) {
  let _: Core.Optional(Cpp.Base*) = p;
}

fn PrivateValue(v: Cpp.ToPrivateValue) {
  // CHECK:STDERR:        ╭─┤ fail_rejected_by_cpp.carbon:[[@LINE+8]]:21
  // CHECK:STDERR: ->     │   let _: Cpp.Base = v;
  // CHECK:STDERR:        ·                     ┳
  // CHECK:STDERR:        ·                     ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·                        ┃        `Cpp.PrivateVirtualDerived` to `Cpp.Base`
  // CHECK:STDERR:        ·                        ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let _: Cpp.Base = v;
}

// CHECK:STDOUT: --- scalar.carbon = $scalar
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %ToInt: type = class_type @ToInt [concrete]
// CHECK:STDOUT:   %ToFloat: type = class_type @ToFloat [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %_.patt.126: %pattern_type.d94 = value_binding_pattern _ [concrete]
// CHECK:STDOUT:   %__carbon_thunk.type.3ddcc3.1: type = fn_type @__carbon_thunk.1 [concrete]
// CHECK:STDOUT:   %__carbon_thunk.30ccc2.1: %__carbon_thunk.type.3ddcc3.1 = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %_.patt.bca: %pattern_type.c0e = value_binding_pattern _ [concrete]
// CHECK:STDOUT:   %__carbon_thunk.type.3ddcc3.2: type = fn_type @__carbon_thunk.2 [concrete]
// CHECK:STDOUT:   %__carbon_thunk.30ccc2.2: %__carbon_thunk.type.3ddcc3.2 = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %_.patt.599: %pattern_type.831 = value_binding_pattern _ [concrete]
// CHECK:STDOUT:   %ptr.bb2: type = ptr_type bool [concrete]
// CHECK:STDOUT:   %__carbon_thunk.type.3ddcc3.3: type = fn_type @__carbon_thunk.3 [concrete]
// CHECK:STDOUT:   %__carbon_thunk.30ccc2.3: %__carbon_thunk.type.3ddcc3.3 = struct_value () [concrete]
// CHECK:STDOUT:   %__carbon_thunk.type.3ddcc3.4: type = fn_type @__carbon_thunk.4 [concrete]
// CHECK:STDOUT:   %__carbon_thunk.30ccc2.4: %__carbon_thunk.type.3ddcc3.4 = struct_value () [concrete]
// CHECK:STDOUT:   %_.patt.f04: %pattern_type.d94 = ref_binding_pattern _ [concrete]
// CHECK:STDOUT:   %_.var_patt: %pattern_type.d94 = var_pattern %_.patt.f04 [concrete]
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
// CHECK:STDOUT:   %__carbon_thunk.decl.20b56e.1: %__carbon_thunk.type.3ddcc3.1 = fn_decl @__carbon_thunk.1 [concrete = constants.%__carbon_thunk.30ccc2.1] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %__carbon_thunk.decl.20b56e.2: %__carbon_thunk.type.3ddcc3.2 = fn_decl @__carbon_thunk.2 [concrete = constants.%__carbon_thunk.30ccc2.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %__carbon_thunk.decl.20b56e.3: %__carbon_thunk.type.3ddcc3.3 = fn_decl @__carbon_thunk.3 [concrete = constants.%__carbon_thunk.30ccc2.3] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %__carbon_thunk.decl.20b56e.4: %__carbon_thunk.type.3ddcc3.4 = fn_decl @__carbon_thunk.4 [concrete = constants.%__carbon_thunk.30ccc2.4] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Scalar(%i.param: %ToInt, %f.param: %ToFloat) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %i.ref.loc9: %ToInt = name_ref i, %i
// CHECK:STDOUT:   %__carbon_thunk.call.loc9: init %i32 = call imports.%__carbon_thunk.decl.20b56e.1(%i.ref.loc9)
// CHECK:STDOUT:   %.loc9_16.1: %i32 = value_of_initializer %__carbon_thunk.call.loc9
// CHECK:STDOUT:   %.loc9_16.2: %i32 = converted %i.ref.loc9, %.loc9_16.1
// CHECK:STDOUT:   %i32.loc9: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %_.loc9: %i32 = wrapper_binding _, %.loc9_16.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %_.patt.loc9: %pattern_type.d94 = value_binding_pattern _ [concrete = constants.%_.patt.126]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %i.ref.loc10: %ToInt = name_ref i, %i
// CHECK:STDOUT:   %__carbon_thunk.call.loc10: init %i64 = call imports.%__carbon_thunk.decl.20b56e.2(%i.ref.loc10)
// CHECK:STDOUT:   %.loc10_16.1: %i64 = value_of_initializer %__carbon_thunk.call.loc10
// CHECK:STDOUT:   %.loc10_16.2: %i64 = converted %i.ref.loc10, %.loc10_16.1
// CHECK:STDOUT:   %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %_.loc10: %i64 = wrapper_binding _, %.loc10_16.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %_.patt.loc10: %pattern_type.c0e = value_binding_pattern _ [concrete = constants.%_.patt.bca]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %i.ref.loc11: %ToInt = name_ref i, %i
// CHECK:STDOUT:   %.loc11_17.1: ref bool = temporary_storage
// CHECK:STDOUT:   %addr: %ptr.bb2 = addr_of %.loc11_17.1
// CHECK:STDOUT:   %__carbon_thunk.call.loc11: init %empty_tuple.type = call imports.%__carbon_thunk.decl.20b56e.3(%i.ref.loc11, %addr)
// CHECK:STDOUT:   %.loc11_17.2: init bool to %.loc11_17.1 = mark_in_place_init %__carbon_thunk.call.loc11
// CHECK:STDOUT:   %.loc11_17.3: init bool = converted %i.ref.loc11, %.loc11_17.2
// CHECK:STDOUT:   %.loc11_17.4: ref bool = temporary %.loc11_17.1, %.loc11_17.3
// CHECK:STDOUT:   %.loc11_17.5: bool = acquire_value %.loc11_17.4
// CHECK:STDOUT:   %.loc11_10: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:   %_.loc11: bool = wrapper_binding _, %.loc11_17.5
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %_.patt.loc11: %pattern_type.831 = value_binding_pattern _ [concrete = constants.%_.patt.599]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %f.ref.loc12: %ToFloat = name_ref f, %f
// CHECK:STDOUT:   %__carbon_thunk.call.loc12: init %i32 = call imports.%__carbon_thunk.decl.20b56e.4(%f.ref.loc12)
// CHECK:STDOUT:   %.loc12_16.1: %i32 = value_of_initializer %__carbon_thunk.call.loc12
// CHECK:STDOUT:   %.loc12_16.2: %i32 = converted %f.ref.loc12, %.loc12_16.1
// CHECK:STDOUT:   %i32.loc12: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %_.loc12: %i32 = wrapper_binding _, %.loc12_16.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %_.patt.loc12: %pattern_type.d94 = value_binding_pattern _ [concrete = constants.%_.patt.126]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %_.var: ref %i32 = var_storage %_.var_patt
// CHECK:STDOUT:   %f.ref.loc13: %ToFloat = name_ref f, %f
// CHECK:STDOUT:   %i32.loc13_21: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %__carbon_thunk.call.loc13: init %i32 = call imports.%__carbon_thunk.decl.20b56e.4(%f.ref.loc13)
// CHECK:STDOUT:   %.loc13_18.1: %i32 = value_of_initializer %__carbon_thunk.call.loc13
// CHECK:STDOUT:   %.loc13_18.2: %i32 = converted %f.ref.loc13, %.loc13_18.1
// CHECK:STDOUT:   %impl.elem0: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc13_18.1: <bound method> = bound_method %.loc13_18.2, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_18.2: <bound method> = bound_method %.loc13_18.2, %specific_fn
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc13_18.2(%.loc13_18.2)
// CHECK:STDOUT:   assign %_.var, %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %i32.loc13_10: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %_.loc13: ref %i32 = wrapper_binding _, %_.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %_.patt.loc13: %pattern_type.d94 = ref_binding_pattern _ [concrete = constants.%_.patt.f04]
// CHECK:STDOUT:     %_.var_patt: %pattern_type.d94 = var_pattern %_.patt.loc13 [concrete = constants.%_.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- pointer.carbon = $pointer
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %ToPointer: type = class_type @ToPointer [concrete]
// CHECK:STDOUT:   %ToNonnull: type = class_type @ToNonnull [concrete]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T.d9f [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.a84: <witness> = lookup_impl_witness %ptr.4f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.753: <witness> = lookup_impl_witness %ptr.4f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.e77: %Destroy.type = facet_value %ptr.4f0, (%SubobjectDestroy.lookup_impl_witness.a84, %DestroyImpl.lookup_impl_witness.753) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.923: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.e77) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.type.0ec: type = fn_type @ptr.as.OptionalStorage.impl.Some, @ptr.as.OptionalStorage.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.28a: %ptr.as.OptionalStorage.impl.Some.type.0ec = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.f09: <witness> = lookup_impl_witness %MaybeUnformed.923, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.6c3: <witness> = lookup_impl_witness %MaybeUnformed.923, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.001: %Destroy.type = facet_value %MaybeUnformed.923, (%SubobjectDestroy.lookup_impl_witness.f09, %DestroyImpl.lookup_impl_witness.6c3) [symbolic]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %ptr.0e0: type = ptr_type %Base [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %pattern_type.cb0: type = pattern_type %ptr.0e0 [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.f1f: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%Base) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.2b9: %OptionalStorage.type = facet_value %ptr.0e0, (%OptionalStorage.impl_witness.f1f) [concrete]
// CHECK:STDOUT:   %Optional.ee5: type = class_type @Optional, @Optional(%OptionalStorage.facet.2b9) [concrete]
// CHECK:STDOUT:   %pattern_type.b5e: type = pattern_type %Optional.ee5 [concrete]
// CHECK:STDOUT:   %_.patt.29c: %pattern_type.b5e = value_binding_pattern _ [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %__carbon_thunk.type.3ddcc3.1: type = fn_type @__carbon_thunk.1 [concrete]
// CHECK:STDOUT:   %__carbon_thunk.30ccc2.1: %__carbon_thunk.type.3ddcc3.1 = struct_value () [concrete]
// CHECK:STDOUT:   %_.patt.298: %pattern_type.cb0 = value_binding_pattern _ [concrete]
// CHECK:STDOUT:   %__carbon_thunk.type.3ddcc3.2: type = fn_type @__carbon_thunk.2 [concrete]
// CHECK:STDOUT:   %__carbon_thunk.30ccc2.2: %__carbon_thunk.type.3ddcc3.2 = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.e40: type = facet_type <@ImplicitAs, @ImplicitAs(%Optional.ee5)> [concrete]
// CHECK:STDOUT:   %OptionalAs.type.ac5: type = facet_type <@OptionalAs, @OptionalAs(%T.b64)> [symbolic]
// CHECK:STDOUT:   %U.61c: %OptionalAs.type.ac5 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.737: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.1f3(%T.b64, %U.61c) [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.644: %U.as_type.as.ImplicitAs.impl.Convert.type.737 = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.type.00b: type = facet_type <@OptionalAs, @OptionalAs(%OptionalStorage.facet.2b9)> [concrete]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.type.61b: type = fn_type @T.as_type.as.OptionalAs.impl.Convert, @T.as_type.as.OptionalAs.impl(%T.b64) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalAs.impl.Convert.33d: %T.as_type.as.OptionalAs.impl.Convert.type.61b = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.impl_witness.a3c: <witness> = impl_witness imports.%OptionalAs.impl_witness_table.867, @T.as_type.as.OptionalAs.impl(%OptionalStorage.facet.2b9) [concrete]
// CHECK:STDOUT:   %OptionalAs.facet: %OptionalAs.type.00b = facet_value %ptr.0e0, (%OptionalAs.impl_witness.a3c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.af6: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.ee9, @U.as_type.as.ImplicitAs.impl.1f3(%OptionalStorage.facet.2b9, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.b62: %ImplicitAs.type.e40 = facet_value %ptr.0e0, (%ImplicitAs.impl_witness.af6) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.de7: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Optional.ee5, %ImplicitAs.facet.b62) [concrete]
// CHECK:STDOUT:   %.d8f: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.de7, %ImplicitAs.facet.b62 [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.6f6: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.1f3(%OptionalStorage.facet.2b9, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.abe: %U.as_type.as.ImplicitAs.impl.Convert.type.6f6 = struct_value () [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %U.as_type.as.ImplicitAs.impl.Convert.abe, @U.as_type.as.ImplicitAs.impl.Convert.2(%OptionalStorage.facet.2b9, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %ToArray: type = class_type @ToArray [concrete]
// CHECK:STDOUT:   %ToNonnullArray: type = class_type @ToNonnullArray [concrete]
// CHECK:STDOUT:   %ptr.976: type = ptr_type %Derived [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.598: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%Derived) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.35d: %OptionalStorage.type = facet_value %ptr.976, (%OptionalStorage.impl_witness.598) [concrete]
// CHECK:STDOUT:   %Optional.398: type = class_type @Optional, @Optional(%OptionalStorage.facet.35d) [concrete]
// CHECK:STDOUT:   %ptr.681: type = ptr_type %Optional.398 [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.c83: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%Optional.398) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.f1c: %OptionalStorage.type = facet_value %ptr.681, (%OptionalStorage.impl_witness.c83) [concrete]
// CHECK:STDOUT:   %Optional.906: type = class_type @Optional, @Optional(%OptionalStorage.facet.f1c) [concrete]
// CHECK:STDOUT:   %pattern_type.e17: type = pattern_type %Optional.906 [concrete]
// CHECK:STDOUT:   %_.patt.d0b: %pattern_type.e17 = value_binding_pattern _ [concrete]
// CHECK:STDOUT:   %__carbon_thunk.type.3ddcc3.3: type = fn_type @__carbon_thunk.3 [concrete]
// CHECK:STDOUT:   %__carbon_thunk.30ccc2.3: %__carbon_thunk.type.3ddcc3.3 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.3aa: type = ptr_type %ptr.976 [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.e0c: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%ptr.976) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.70c: %OptionalStorage.type = facet_value %ptr.3aa, (%OptionalStorage.impl_witness.e0c) [concrete]
// CHECK:STDOUT:   %Optional.e73: type = class_type @Optional, @Optional(%OptionalStorage.facet.70c) [concrete]
// CHECK:STDOUT:   %pattern_type.e8a: type = pattern_type %Optional.e73 [concrete]
// CHECK:STDOUT:   %_.patt.a73: %pattern_type.e8a = value_binding_pattern _ [concrete]
// CHECK:STDOUT:   %__carbon_thunk.type.3ddcc3.4: type = fn_type @__carbon_thunk.4 [concrete]
// CHECK:STDOUT:   %__carbon_thunk.30ccc2.4: %__carbon_thunk.type.3ddcc3.4 = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .ToPointer = %ToPointer.decl
// CHECK:STDOUT:     .ToNonnull = %ToNonnull.decl
// CHECK:STDOUT:     .Base = %Base.decl
// CHECK:STDOUT:     .ToArray = %ToArray.decl
// CHECK:STDOUT:     .ToNonnullArray = %ToNonnullArray.decl
// CHECK:STDOUT:     .Derived = %Derived.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ToPointer.decl: type = class_decl @ToPointer [concrete = constants.%ToPointer] {} {}
// CHECK:STDOUT:   %ToNonnull.decl: type = class_decl @ToNonnull [concrete = constants.%ToNonnull] {} {}
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.99a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.001)]
// CHECK:STDOUT:   %Core.import_ref.e848 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.b2b: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some.type (%ptr.as.OptionalStorage.impl.Some.type.0ec) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some (constants.%ptr.as.OptionalStorage.impl.Some.28a)]
// CHECK:STDOUT:   %Core.import_ref.f17 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.85d72 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.969 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.c1b = impl_witness_table (%Core.import_ref.99a, %Core.import_ref.e848, %Core.import_ref.b2b, %Core.import_ref.f17, %Core.import_ref.85d72, %Core.import_ref.969), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Base.decl: type = class_decl @Base [concrete = constants.%Base] {} {}
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Derived.decl: type = class_decl @Derived [concrete = constants.%Derived] {} {}
// CHECK:STDOUT:   %__carbon_thunk.decl.20b56e.1: %__carbon_thunk.type.3ddcc3.1 = fn_decl @__carbon_thunk.1 [concrete = constants.%__carbon_thunk.30ccc2.1] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %OptionalStorage.facet: %OptionalStorage.type = facet_value constants.%ptr.0e0, (constants.%OptionalStorage.impl_witness.f1f) [concrete = constants.%OptionalStorage.facet.2b9]
// CHECK:STDOUT:     %.loc9: %OptionalStorage.type = converted constants.%ptr.0e0, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.2b9]
// CHECK:STDOUT:     %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.2b9) [concrete = constants.%Optional.ee5]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %__carbon_thunk.decl.20b56e.2: %__carbon_thunk.type.3ddcc3.2 = fn_decl @__carbon_thunk.2 [concrete = constants.%__carbon_thunk.30ccc2.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.19a: @U.as_type.as.ImplicitAs.impl.1f3.%U.as_type.as.ImplicitAs.impl.Convert.type (%U.as_type.as.ImplicitAs.impl.Convert.type.737) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @U.as_type.as.ImplicitAs.impl.1f3.%U.as_type.as.ImplicitAs.impl.Convert (constants.%U.as_type.as.ImplicitAs.impl.Convert.644)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.ee9 = impl_witness_table (%Core.import_ref.19a), @U.as_type.as.ImplicitAs.impl.1f3 [concrete]
// CHECK:STDOUT:   %Core.import_ref.3ef: @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert.type (%T.as_type.as.OptionalAs.impl.Convert.type.61b) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalAs.impl.%T.as_type.as.OptionalAs.impl.Convert (constants.%T.as_type.as.OptionalAs.impl.Convert.33d)]
// CHECK:STDOUT:   %OptionalAs.impl_witness_table.867 = impl_witness_table (%Core.import_ref.3ef), @T.as_type.as.OptionalAs.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %ToArray.decl: type = class_decl @ToArray [concrete = constants.%ToArray] {} {}
// CHECK:STDOUT:   %ToNonnullArray.decl: type = class_decl @ToNonnullArray [concrete = constants.%ToNonnullArray] {} {}
// CHECK:STDOUT:   %__carbon_thunk.decl.20b56e.3: %__carbon_thunk.type.3ddcc3.3 = fn_decl @__carbon_thunk.3 [concrete = constants.%__carbon_thunk.30ccc2.3] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %OptionalStorage.facet.loc18_56.1: %OptionalStorage.type = facet_value constants.%ptr.976, (constants.%OptionalStorage.impl_witness.598) [concrete = constants.%OptionalStorage.facet.35d]
// CHECK:STDOUT:     %.loc18_56.1: %OptionalStorage.type = converted constants.%ptr.976, %OptionalStorage.facet.loc18_56.1 [concrete = constants.%OptionalStorage.facet.35d]
// CHECK:STDOUT:     %Optional.loc18_56.1: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.35d) [concrete = constants.%Optional.398]
// CHECK:STDOUT:     %OptionalStorage.facet.loc18_56.2: %OptionalStorage.type = facet_value constants.%ptr.681, (constants.%OptionalStorage.impl_witness.c83) [concrete = constants.%OptionalStorage.facet.f1c]
// CHECK:STDOUT:     %.loc18_56.2: %OptionalStorage.type = converted constants.%ptr.681, %OptionalStorage.facet.loc18_56.2 [concrete = constants.%OptionalStorage.facet.f1c]
// CHECK:STDOUT:     %Optional.loc18_56.2: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.f1c) [concrete = constants.%Optional.906]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %__carbon_thunk.decl.20b56e.4: %__carbon_thunk.type.3ddcc3.4 = fn_decl @__carbon_thunk.4 [concrete = constants.%__carbon_thunk.30ccc2.4] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %OptionalStorage.facet: %OptionalStorage.type = facet_value constants.%ptr.3aa, (constants.%OptionalStorage.impl_witness.e0c) [concrete = constants.%OptionalStorage.facet.70c]
// CHECK:STDOUT:     %.loc19: %OptionalStorage.type = converted constants.%ptr.3aa, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.70c]
// CHECK:STDOUT:     %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.70c) [concrete = constants.%Optional.e73]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Pointer(%p.param: %ToPointer, %n.param: %ToNonnull) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %ToPointer = name_ref p, %p
// CHECK:STDOUT:   %__carbon_thunk.call.loc9: init %Optional.ee5 = call imports.%__carbon_thunk.decl.20b56e.1(%p.ref)
// CHECK:STDOUT:   %.loc9_37.1: init %Optional.ee5 = converted %p.ref, %__carbon_thunk.call.loc9
// CHECK:STDOUT:   %.loc9_37.2: ref %Optional.ee5 = temporary_storage
// CHECK:STDOUT:   %.loc9_37.3: ref %Optional.ee5 = temporary %.loc9_37.2, %.loc9_37.1
// CHECK:STDOUT:   %.loc9_37.4: %Optional.ee5 = acquire_value %.loc9_37.3
// CHECK:STDOUT:   %.loc9_33.1: type = splice_block %Optional.loc9 [concrete = constants.%Optional.ee5] {
// CHECK:STDOUT:     %Core.ref.loc9: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref.loc9: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %Cpp.ref.loc9: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Base.ref.loc9: type = name_ref Base, imports.%Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:     %ptr.loc9: type = ptr_type %Base.ref.loc9 [concrete = constants.%ptr.0e0]
// CHECK:STDOUT:     %OptionalStorage.facet.loc9: %OptionalStorage.type = facet_value %ptr.loc9, (constants.%OptionalStorage.impl_witness.f1f) [concrete = constants.%OptionalStorage.facet.2b9]
// CHECK:STDOUT:     %.loc9_33.2: %OptionalStorage.type = converted %ptr.loc9, %OptionalStorage.facet.loc9 [concrete = constants.%OptionalStorage.facet.2b9]
// CHECK:STDOUT:     %Optional.loc9: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.2b9) [concrete = constants.%Optional.ee5]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %_.loc9: %Optional.ee5 = wrapper_binding _, %.loc9_37.4
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %_.patt.loc9: %pattern_type.b5e = value_binding_pattern _ [concrete = constants.%_.patt.29c]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %n.ref.loc10: %ToNonnull = name_ref n, %n
// CHECK:STDOUT:   %__carbon_thunk.call.loc10: init %ptr.0e0 = call imports.%__carbon_thunk.decl.20b56e.2(%n.ref.loc10)
// CHECK:STDOUT:   %.loc10_22.1: %ptr.0e0 = value_of_initializer %__carbon_thunk.call.loc10
// CHECK:STDOUT:   %.loc10_22.2: %ptr.0e0 = converted %n.ref.loc10, %.loc10_22.1
// CHECK:STDOUT:   %.loc10_18: type = splice_block %ptr.loc10 [concrete = constants.%ptr.0e0] {
// CHECK:STDOUT:     %Cpp.ref.loc10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Base.ref.loc10: type = name_ref Base, imports.%Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:     %ptr.loc10: type = ptr_type %Base.ref.loc10 [concrete = constants.%ptr.0e0]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %_.loc10: %ptr.0e0 = wrapper_binding _, %.loc10_22.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %_.patt.loc10: %pattern_type.cb0 = value_binding_pattern _ [concrete = constants.%_.patt.298]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %n.ref.loc11: %ToNonnull = name_ref n, %n
// CHECK:STDOUT:   %__carbon_thunk.call.loc11: init %ptr.0e0 = call imports.%__carbon_thunk.decl.20b56e.2(%n.ref.loc11)
// CHECK:STDOUT:   %impl.elem0: %.d8f = impl_witness_access constants.%ImplicitAs.impl_witness.af6, element0 [concrete = constants.%U.as_type.as.ImplicitAs.impl.Convert.abe]
// CHECK:STDOUT:   %bound_method.loc11_37.1: <bound method> = bound_method %__carbon_thunk.call.loc11, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @U.as_type.as.ImplicitAs.impl.Convert.2(constants.%OptionalStorage.facet.2b9, constants.%OptionalAs.facet) [concrete = constants.%U.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_37.2: <bound method> = bound_method %__carbon_thunk.call.loc11, %specific_fn
// CHECK:STDOUT:   %.loc11_37.1: %ptr.0e0 = value_of_initializer %__carbon_thunk.call.loc11
// CHECK:STDOUT:   %.loc11_37.2: %ptr.0e0 = converted %__carbon_thunk.call.loc11, %.loc11_37.1
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.call: init %Optional.ee5 = call %bound_method.loc11_37.2(%.loc11_37.2)
// CHECK:STDOUT:   %.loc11_37.3: init %Optional.ee5 = converted %n.ref.loc11, %U.as_type.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc11_37.4: ref %Optional.ee5 = temporary_storage
// CHECK:STDOUT:   %.loc11_37.5: ref %Optional.ee5 = temporary %.loc11_37.4, %.loc11_37.3
// CHECK:STDOUT:   %.loc11_37.6: %Optional.ee5 = acquire_value %.loc11_37.5
// CHECK:STDOUT:   %.loc11_33.1: type = splice_block %Optional.loc11 [concrete = constants.%Optional.ee5] {
// CHECK:STDOUT:     %Core.ref.loc11: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref.loc11: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %Cpp.ref.loc11: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Base.ref.loc11: type = name_ref Base, imports.%Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:     %ptr.loc11: type = ptr_type %Base.ref.loc11 [concrete = constants.%ptr.0e0]
// CHECK:STDOUT:     %OptionalStorage.facet.loc11: %OptionalStorage.type = facet_value %ptr.loc11, (constants.%OptionalStorage.impl_witness.f1f) [concrete = constants.%OptionalStorage.facet.2b9]
// CHECK:STDOUT:     %.loc11_33.2: %OptionalStorage.type = converted %ptr.loc11, %OptionalStorage.facet.loc11 [concrete = constants.%OptionalStorage.facet.2b9]
// CHECK:STDOUT:     %Optional.loc11: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.2b9) [concrete = constants.%Optional.ee5]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %_.loc11: %Optional.ee5 = wrapper_binding _, %.loc11_37.6
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %_.patt.loc11: %pattern_type.b5e = value_binding_pattern _ [concrete = constants.%_.patt.29c]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11(%self.param: ref %Optional.ee5) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Array(%a.param: %ToArray, %n.param: %ToNonnullArray) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %ToArray = name_ref a, %a
// CHECK:STDOUT:   %__carbon_thunk.call.loc18: init %Optional.906 = call imports.%__carbon_thunk.decl.20b56e.3(%a.ref)
// CHECK:STDOUT:   %.loc18_56.1: init %Optional.906 = converted %a.ref, %__carbon_thunk.call.loc18
// CHECK:STDOUT:   %.loc18_56.2: ref %Optional.906 = temporary_storage
// CHECK:STDOUT:   %.loc18_56.3: ref %Optional.906 = temporary %.loc18_56.2, %.loc18_56.1
// CHECK:STDOUT:   %.loc18_56.4: %Optional.906 = acquire_value %.loc18_56.3
// CHECK:STDOUT:   %.loc18_52.1: type = splice_block %Optional.loc18_52 [concrete = constants.%Optional.906] {
// CHECK:STDOUT:     %Core.ref.loc18_10: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref.loc18_14: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %Core.ref.loc18_24: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref.loc18_28: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %Cpp.ref.loc18: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Derived.ref.loc18: type = name_ref Derived, imports.%Derived.decl [concrete = constants.%Derived]
// CHECK:STDOUT:     %ptr.loc18_49: type = ptr_type %Derived.ref.loc18 [concrete = constants.%ptr.976]
// CHECK:STDOUT:     %OptionalStorage.facet.loc18_50: %OptionalStorage.type = facet_value %ptr.loc18_49, (constants.%OptionalStorage.impl_witness.598) [concrete = constants.%OptionalStorage.facet.35d]
// CHECK:STDOUT:     %.loc18_50: %OptionalStorage.type = converted %ptr.loc18_49, %OptionalStorage.facet.loc18_50 [concrete = constants.%OptionalStorage.facet.35d]
// CHECK:STDOUT:     %Optional.loc18_50: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.35d) [concrete = constants.%Optional.398]
// CHECK:STDOUT:     %ptr.loc18_51: type = ptr_type %Optional.loc18_50 [concrete = constants.%ptr.681]
// CHECK:STDOUT:     %OptionalStorage.facet.loc18_52: %OptionalStorage.type = facet_value %ptr.loc18_51, (constants.%OptionalStorage.impl_witness.c83) [concrete = constants.%OptionalStorage.facet.f1c]
// CHECK:STDOUT:     %.loc18_52.2: %OptionalStorage.type = converted %ptr.loc18_51, %OptionalStorage.facet.loc18_52 [concrete = constants.%OptionalStorage.facet.f1c]
// CHECK:STDOUT:     %Optional.loc18_52: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.f1c) [concrete = constants.%Optional.906]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %_.loc18: %Optional.906 = wrapper_binding _, %.loc18_56.4
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %_.patt.loc18: %pattern_type.e17 = value_binding_pattern _ [concrete = constants.%_.patt.d0b]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %n.ref: %ToNonnullArray = name_ref n, %n
// CHECK:STDOUT:   %__carbon_thunk.call.loc19: init %Optional.e73 = call imports.%__carbon_thunk.decl.20b56e.4(%n.ref)
// CHECK:STDOUT:   %.loc19_41.1: init %Optional.e73 = converted %n.ref, %__carbon_thunk.call.loc19
// CHECK:STDOUT:   %.loc19_41.2: ref %Optional.e73 = temporary_storage
// CHECK:STDOUT:   %.loc19_41.3: ref %Optional.e73 = temporary %.loc19_41.2, %.loc19_41.1
// CHECK:STDOUT:   %.loc19_41.4: %Optional.e73 = acquire_value %.loc19_41.3
// CHECK:STDOUT:   %.loc19_37.1: type = splice_block %Optional.loc19 [concrete = constants.%Optional.e73] {
// CHECK:STDOUT:     %Core.ref.loc19: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref.loc19: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %Cpp.ref.loc19: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Derived.ref.loc19: type = name_ref Derived, imports.%Derived.decl [concrete = constants.%Derived]
// CHECK:STDOUT:     %ptr.loc19_35: type = ptr_type %Derived.ref.loc19 [concrete = constants.%ptr.976]
// CHECK:STDOUT:     %ptr.loc19_36: type = ptr_type %ptr.loc19_35 [concrete = constants.%ptr.3aa]
// CHECK:STDOUT:     %OptionalStorage.facet.loc19: %OptionalStorage.type = facet_value %ptr.loc19_36, (constants.%OptionalStorage.impl_witness.e0c) [concrete = constants.%OptionalStorage.facet.70c]
// CHECK:STDOUT:     %.loc19_37.2: %OptionalStorage.type = converted %ptr.loc19_36, %OptionalStorage.facet.loc19 [concrete = constants.%OptionalStorage.facet.70c]
// CHECK:STDOUT:     %Optional.loc19: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.70c) [concrete = constants.%Optional.e73]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %_.loc19: %Optional.e73 = wrapper_binding _, %.loc19_41.4
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %_.patt.loc19: %pattern_type.e8a = value_binding_pattern _ [concrete = constants.%_.patt.a73]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19(%self.param: ref %Optional.e73) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18(%self.param: ref %Optional.906) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- class.carbon = $class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %ToRef: type = class_type @ToRef [concrete]
// CHECK:STDOUT:   %ToValue: type = class_type @ToValue [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %pattern_type.23c: type = pattern_type %Base [concrete]
// CHECK:STDOUT:   %_.patt.079: %pattern_type.23c = value_binding_pattern _ [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %__carbon_thunk.type: type = fn_type @__carbon_thunk [concrete]
// CHECK:STDOUT:   %__carbon_thunk: %__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.976: type = ptr_type %Derived [concrete]
// CHECK:STDOUT:   %Derived__carbon_thunk.type: type = fn_type @Derived__carbon_thunk [concrete]
// CHECK:STDOUT:   %Derived__carbon_thunk: %Derived__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %_.patt.1b4: %pattern_type.23c = ref_binding_pattern _ [concrete]
// CHECK:STDOUT:   %_.var_patt: %pattern_type.23c = var_pattern %_.patt.1b4 [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Base.Base.type: type = fn_type @Base.Base [concrete]
// CHECK:STDOUT:   %Base.Base: %Base.Base.type = struct_value () [concrete]
// CHECK:STDOUT:   %const.afe: type = const_type %Base [concrete]
// CHECK:STDOUT:   %ptr.749: type = ptr_type %const.afe [concrete]
// CHECK:STDOUT:   %ptr.0e0: type = ptr_type %Base [concrete]
// CHECK:STDOUT:   %Base__carbon_thunk.type: type = fn_type @Base__carbon_thunk [concrete]
// CHECK:STDOUT:   %Base__carbon_thunk: %Base__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Base.Op.type: type = fn_type @Base.Op [concrete]
// CHECK:STDOUT:   %Base.Op: %Base.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.a6e: <witness> = custom_witness (%Base.Op), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.a19: %Copy.type = facet_value %Base, (%custom_witness.a6e) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.431: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.a19) [concrete]
// CHECK:STDOUT:   %.9bc: type = fn_type_with_self_type %Copy.WithSelf.Op.type.431, %Copy.facet.a19 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .ToRef = %ToRef.decl
// CHECK:STDOUT:     .ToValue = %ToValue.decl
// CHECK:STDOUT:     .Base = %Base.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ToRef.decl: type = class_decl @ToRef [concrete = constants.%ToRef] {} {}
// CHECK:STDOUT:   %ToValue.decl: type = class_decl @ToValue [concrete = constants.%ToValue] {} {}
// CHECK:STDOUT:   %Base.decl: type = class_decl @Base [concrete = constants.%Base] {} {}
// CHECK:STDOUT:   %__carbon_thunk.decl: %__carbon_thunk.type = fn_decl @__carbon_thunk [concrete = constants.%__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Derived__carbon_thunk.decl: %Derived__carbon_thunk.type = fn_decl @Derived__carbon_thunk [concrete = constants.%Derived__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Base.Base.decl: %Base.Base.type = fn_decl @Base.Base [concrete = constants.%Base.Base] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Base__carbon_thunk.decl: %Base__carbon_thunk.type = fn_decl @Base__carbon_thunk [concrete = constants.%Base__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Class(%r.param: %ToRef, %v.param: %ToValue) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %r.ref: %ToRef = name_ref r, %r
// CHECK:STDOUT:   %__carbon_thunk.call: ref %Derived = call imports.%__carbon_thunk.decl(%r.ref)
// CHECK:STDOUT:   %.loc9_21.1: ref %Base = class_element_access %__carbon_thunk.call, element1
// CHECK:STDOUT:   %.loc9_21.2: ref %Base = converted %r.ref, %.loc9_21.1
// CHECK:STDOUT:   %.loc9_21.3: %Base = acquire_value %.loc9_21.2
// CHECK:STDOUT:   %.loc9_13: type = splice_block %Base.ref.loc9 [concrete = constants.%Base] {
// CHECK:STDOUT:     %Cpp.ref.loc9: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Base.ref.loc9: type = name_ref Base, imports.%Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %_.loc9: %Base = wrapper_binding _, %.loc9_21.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %_.patt.loc9: %pattern_type.23c = value_binding_pattern _ [concrete = constants.%_.patt.079]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %v.ref.loc10: %ToValue = name_ref v, %v
// CHECK:STDOUT:   %.loc10_21.1: ref %Derived = temporary_storage
// CHECK:STDOUT:   %addr.loc10: %ptr.976 = addr_of %.loc10_21.1
// CHECK:STDOUT:   %Derived__carbon_thunk.call.loc10: init %empty_tuple.type = call imports.%Derived__carbon_thunk.decl(%v.ref.loc10, %addr.loc10)
// CHECK:STDOUT:   %.loc10_21.2: init %Derived to %.loc10_21.1 = mark_in_place_init %Derived__carbon_thunk.call.loc10
// CHECK:STDOUT:   %.loc10_21.3: ref %Derived = temporary %.loc10_21.1, %.loc10_21.2
// CHECK:STDOUT:   %.loc10_21.4: ref %Base = class_element_access %.loc10_21.3, element1
// CHECK:STDOUT:   %.loc10_21.5: ref %Base = converted %v.ref.loc10, %.loc10_21.4
// CHECK:STDOUT:   %.loc10_21.6: %Base = acquire_value %.loc10_21.5
// CHECK:STDOUT:   %.loc10_13: type = splice_block %Base.ref.loc10 [concrete = constants.%Base] {
// CHECK:STDOUT:     %Cpp.ref.loc10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Base.ref.loc10: type = name_ref Base, imports.%Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %_.loc10: %Base = wrapper_binding _, %.loc10_21.6
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %_.patt.loc10: %pattern_type.23c = value_binding_pattern _ [concrete = constants.%_.patt.079]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %_.var: ref %Base = var_storage %_.var_patt
// CHECK:STDOUT:   %v.ref.loc11: %ToValue = name_ref v, %v
// CHECK:STDOUT:   %.loc11_3.1: ref %Derived = temporary_storage
// CHECK:STDOUT:   %addr.loc11_3.1: %ptr.976 = addr_of %.loc11_3.1
// CHECK:STDOUT:   %Derived__carbon_thunk.call.loc11: init %empty_tuple.type = call imports.%Derived__carbon_thunk.decl(%v.ref.loc11, %addr.loc11_3.1)
// CHECK:STDOUT:   %.loc11_3.2: init %Derived to %.loc11_3.1 = mark_in_place_init %Derived__carbon_thunk.call.loc11
// CHECK:STDOUT:   %.loc11_3.3: ref %Derived = temporary %.loc11_3.1, %.loc11_3.2
// CHECK:STDOUT:   %.loc11_3.4: ref %Base = class_element_access %.loc11_3.3, element1
// CHECK:STDOUT:   %.loc11_3.5: ref %Base = converted %v.ref.loc11, %.loc11_3.4
// CHECK:STDOUT:   %.loc11_3.6: %Base = acquire_value %.loc11_3.5
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.9bc = impl_witness_access constants.%custom_witness.a6e, element0 [concrete = constants.%Base.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc11_3.6, %impl.elem0
// CHECK:STDOUT:   %.loc11_3.7: ref %Base = temporary_storage
// CHECK:STDOUT:   %Op.ref: %Base.Base.type = name_ref Op, imports.%Base.Base.decl [concrete = constants.%Base.Base]
// CHECK:STDOUT:   %.loc11_3.8: ref %Base = splice_block %_.var {}
// CHECK:STDOUT:   %.loc11_3.9: ref %Base = value_as_ref %.loc11_3.6
// CHECK:STDOUT:   %addr.loc11_3.2: %ptr.0e0 = addr_of %.loc11_3.9
// CHECK:STDOUT:   %.loc11_3.10: %ptr.749 = as_compatible %addr.loc11_3.2
// CHECK:STDOUT:   %.loc11_3.11: %ptr.749 = converted %addr.loc11_3.2, %.loc11_3.10
// CHECK:STDOUT:   %addr.loc11_3.3: %ptr.0e0 = addr_of %.loc11_3.8
// CHECK:STDOUT:   %Base__carbon_thunk.call: init %empty_tuple.type = call imports.%Base__carbon_thunk.decl(%.loc11_3.11, %addr.loc11_3.3)
// CHECK:STDOUT:   %.loc11_3.12: init %Base to %.loc11_3.8 = mark_in_place_init %Base__carbon_thunk.call
// CHECK:STDOUT:   assign %_.var, %.loc11_3.12
// CHECK:STDOUT:   %.loc11_13: type = splice_block %Base.ref.loc11 [concrete = constants.%Base] {
// CHECK:STDOUT:     %Cpp.ref.loc11: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Base.ref.loc11: type = name_ref Base, imports.%Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %_.loc11: ref %Base = wrapper_binding _, %_.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %_.patt.loc11: %pattern_type.23c = ref_binding_pattern _ [concrete = constants.%_.patt.1b4]
// CHECK:STDOUT:     %_.var_patt: %pattern_type.23c = var_pattern %_.patt.loc11 [concrete = constants.%_.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
