// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/import/constexpr_with_constant_args.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/import/constexpr_with_constant_args.carbon

// --- default_args.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
constexpr int Three() { return 3; }
constexpr int Sum(int a, int b = 1, int c = Three()) { return a + b + c; }
constexpr bool IsFive(int a = 5) { return a == 5; }
constexpr double Scaled(double a, double b = 2.5) { return a * b; }
template <typename T> constexpr T Next(T a, T b = T(1)) { return a + b; }
''';

// The default arguments are part of the constant.
var from_two: array(i32, Cpp.Sum(1, 2)) = (1, 2, 3, 4, 5, 6);
var from_one: array(i32, Cpp.Sum(1)) = (1, 2, 3, 4, 5);
var from_template: array(i32, Cpp.Next(1 as i32)) = (1, 2);

//@dump-sem-ir-begin
fn Call() -> bool {
  let unused scaled: f64 = Cpp.Scaled(4.0);
  return Cpp.IsFive();
}
//@dump-sem-ir-end

// --- unsupported_results.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Point {
  constexpr Point(int x, int y = 2) : x(x), y(y) {}
  int x;
  int y;
};
struct Named : Point { using Point::Point; };

constexpr void Nothing(int) {}
constexpr Point MakePoint(int x, int y = 4) { return Point(x, y); }
constexpr const char* _Nonnull Name(int) { return "name"; }
constexpr const int* _Nullable Null(int) { return nullptr; }

void TakeName(const char* _Nonnull);
''';

// No constant of Carbon has these values, so the calls happen at run time.
fn Call() {
  Cpp.Nothing(1);
  let unused a: Cpp.Point = Cpp.MakePoint(1);
  let unused b: Cpp.Point = Cpp.MakePoint(1, 2);
  let unused c: Cpp.Point = Cpp.Point.Point(1);
  let unused d: Cpp.Point = 1;
  let unused e: Cpp.Named = Cpp.Named.Named(1);
  Cpp.TakeName(Cpp.Name(1));
  let unused null: Core.Optional(const i32*) = Cpp.Null(1);
}

// --- unsupported_variables.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Point { int x; int y; };
constexpr Point point = {1, 2};
constexpr const char* _Nonnull name = "name";
constexpr const int* _Nullable null = nullptr;

void TakePoint(Point);
void TakeName(const char* _Nonnull);
void TakeNull(const int* _Nullable);
''';

// These are read at run time, too.
fn Use() {
  Cpp.TakePoint(Cpp.point);
  Cpp.TakeName(Cpp.name);
  Cpp.TakeNull(Cpp.null);
}

// --- fail_unsupported_result_is_no_constant.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Point { int x; int y; };
constexpr Point MakePoint(int x, int y = 4) { return {x, y}; }
''';

// CHECK:STDERR:        ╭─┤ fail_unsupported_result_is_no_constant.carbon:[[@LINE+7]]:24
// CHECK:STDERR: ->     │ var points: array(i32, Cpp.MakePoint(1).y) = (1, 2, 3, 4);
// CHECK:STDERR:        ·                        ━━━━━━━━━┳━━━━━━━━
// CHECK:STDERR:        ·                                 ┗━━┫ error: array bound is not a constant
// CHECK:STDERR:        ·                                    ┃        [InvalidArrayExpr]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
var points: array(i32, Cpp.MakePoint(1).y) = (1, 2, 3, 4);


// --- fail_bad_default_arg_in_template.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
// CHECK:STDERR:        ╭─┤ fail_bad_default_arg_in_template.carbon:[[@LINE+20]]:51
// CHECK:STDERR: ->     │ template <typename T> constexpr T Next(T a, T b = T::nope) noexcept {
// CHECK:STDERR:        ·                                   ┬               ┳
// CHECK:STDERR:        ·                                   │               ┗━━┫ error: type 'int' cannot
// CHECK:STDERR:        ·                                   │                  ┃        be used prior to
// CHECK:STDERR:        ·                                   │                  ┃        '::' because it
// CHECK:STDERR:        ·                                   │                  ┃        has no members
// CHECK:STDERR:        ·                                   │                  ┃        [CppInteropParseError]
// CHECK:STDERR:        ·                                   ╰────────────────────┤ in instantiation of
// CHECK:STDERR:        ·                                                        │ default function
// CHECK:STDERR:        ·                                                        │ argument expression for
// CHECK:STDERR:        ·                                                        │ 'Next<int>' required
// CHECK:STDERR:        ·                                                        │ here
// CHECK:STDERR:        ·                                                        │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   return Cpp.Next(1 as i32);
// CHECK:STDERR:        ·          ─────────┬────────
// CHECK:STDERR:        ·                   ╰──┤ in thunk for C++ function used here [InCppThunk]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
template <typename T> constexpr T Next(T a, T b = T::nope) noexcept {
  return a + b;
}
''';

fn Call() -> i32 {
  return Cpp.Next(1 as i32);
}

// CHECK:STDOUT: --- default_args.carbon = $default_args
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N.586: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Sum.cpp_overload_set.type: type = cpp_overload_set_type @Sum.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Sum.cpp_overload_set.value: %Sum.cpp_overload_set.type = cpp_overload_set_value @Sum.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Next.cpp_overload_set.type: type = cpp_overload_set_type @Next.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Next.cpp_overload_set.value: %Next.cpp_overload_set.type = cpp_overload_set_value @Next.cpp_overload_set [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %Call.type: type = fn_type @Call [concrete]
// CHECK:STDOUT:   %Call: %Call.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %f64.761: type = class_type @Float, @Float(%int_64) [concrete]
// CHECK:STDOUT:   %f64.794: type = float_type %int_64, f64 [concrete]
// CHECK:STDOUT:   %pattern_type.667: type = pattern_type %f64.761 [concrete]
// CHECK:STDOUT:   %scaled.patt: %pattern_type.667 = value_binding_pattern scaled [concrete]
// CHECK:STDOUT:   %Scaled.cpp_overload_set.type: type = cpp_overload_set_type @Scaled.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Scaled.cpp_overload_set.value: %Scaled.cpp_overload_set.type = cpp_overload_set_value @Scaled.cpp_overload_set [concrete]
// CHECK:STDOUT:   %float.a4e: Core.FloatLiteral = float_literal_value 40e-1 [concrete]
// CHECK:STDOUT:   %ptr.6fa: type = ptr_type %f64.761 [concrete]
// CHECK:STDOUT:   %Scaled__carbon_thunk.type: type = fn_type @Scaled__carbon_thunk [concrete]
// CHECK:STDOUT:   %Scaled__carbon_thunk: %Scaled__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.04b: type = facet_type <@ImplicitAs, @ImplicitAs(%f64.761)> [concrete]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.type.409: type = fn_type @Core.FloatLiteral.as.ImplicitAs.impl.Convert, @Core.FloatLiteral.as.ImplicitAs.impl(%N.586) [symbolic]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.81e: %Core.FloatLiteral.as.ImplicitAs.impl.Convert.type.409 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.782: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.c90, @Core.FloatLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.4a8: %ImplicitAs.type.04b = facet_value Core.FloatLiteral, (%ImplicitAs.impl_witness.782) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.e5d: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%f64.761, %ImplicitAs.facet.4a8) [concrete]
// CHECK:STDOUT:   %.97a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.e5d, %ImplicitAs.facet.4a8 [concrete]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.type.420: type = fn_type @Core.FloatLiteral.as.ImplicitAs.impl.Convert, @Core.FloatLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.47d: %Core.FloatLiteral.as.ImplicitAs.impl.Convert.type.420 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %float.a4e, %Core.FloatLiteral.as.ImplicitAs.impl.Convert.47d [concrete]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.FloatLiteral.as.ImplicitAs.impl.Convert.47d, @Core.FloatLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method.8b9: <bound method> = bound_method %float.a4e, %Core.FloatLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %float.78b: %f64.761 = float_value 4 [concrete]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.type.750: type = fn_type @Float.as.Copy.impl.Op, @Float.as.Copy.impl(%N.586) [symbolic]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.037: %Float.as.Copy.impl.Op.type.750 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.d03: <witness> = impl_witness imports.%Copy.impl_witness_table.1dd, @Float.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.facet.e8c: %Copy.type = facet_value %f64.761, (%Copy.impl_witness.d03) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.053: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.e8c) [concrete]
// CHECK:STDOUT:   %.42c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.053, %Copy.facet.e8c [concrete]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.type.506: type = fn_type @Float.as.Copy.impl.Op, @Float.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.547: %Float.as.Copy.impl.Op.type.506 = struct_value () [concrete]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.bound: <bound method> = bound_method %float.78b, %Float.as.Copy.impl.Op.547 [concrete]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Float.as.Copy.impl.Op.547, @Float.as.Copy.impl.Op(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method.ed4: <bound method> = bound_method %float.78b, %Float.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %.664: ref %f64.761 = temporary invalid, %float.78b [concrete]
// CHECK:STDOUT:   %addr: %ptr.6fa = addr_of %.664 [concrete]
// CHECK:STDOUT:   %float.33c: %f64.761 = float_value 10 [concrete]
// CHECK:STDOUT:   %.fa1: ref %f64.761 = temporary invalid, %float.33c [concrete]
// CHECK:STDOUT:   %IsFive.cpp_overload_set.type: type = cpp_overload_set_type @IsFive.cpp_overload_set [concrete]
// CHECK:STDOUT:   %IsFive.cpp_overload_set.value: %IsFive.cpp_overload_set.type = cpp_overload_set_value @IsFive.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.bb2: type = ptr_type bool [concrete]
// CHECK:STDOUT:   %IsFive__carbon_thunk.type: type = fn_type @IsFive__carbon_thunk [concrete]
// CHECK:STDOUT:   %IsFive__carbon_thunk: %IsFive__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Sum = %Sum.cpp_overload_set.value
// CHECK:STDOUT:     .Next = %Next.cpp_overload_set.value
// CHECK:STDOUT:     .Scaled = %Scaled.cpp_overload_set.value
// CHECK:STDOUT:     .IsFive = %IsFive.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Sum.cpp_overload_set.value: %Sum.cpp_overload_set.type = cpp_overload_set_value @Sum.cpp_overload_set [concrete = constants.%Sum.cpp_overload_set.value]
// CHECK:STDOUT:   %Next.cpp_overload_set.value: %Next.cpp_overload_set.type = cpp_overload_set_value @Next.cpp_overload_set [concrete = constants.%Next.cpp_overload_set.value]
// CHECK:STDOUT:   %Scaled.cpp_overload_set.value: %Scaled.cpp_overload_set.type = cpp_overload_set_value @Scaled.cpp_overload_set [concrete = constants.%Scaled.cpp_overload_set.value]
// CHECK:STDOUT:   %Scaled__carbon_thunk.decl: %Scaled__carbon_thunk.type = fn_decl @Scaled__carbon_thunk [concrete = constants.%Scaled__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.9bf: @Core.FloatLiteral.as.ImplicitAs.impl.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.type (%Core.FloatLiteral.as.ImplicitAs.impl.Convert.type.409) = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, loaded [symbolic = @Core.FloatLiteral.as.ImplicitAs.impl.%Core.FloatLiteral.as.ImplicitAs.impl.Convert (constants.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.81e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.c90 = impl_witness_table (%Core.import_ref.9bf), @Core.FloatLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.3ca: @Float.as.Copy.impl.%Float.as.Copy.impl.Op.type (%Float.as.Copy.impl.Op.type.750) = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, loaded [symbolic = @Float.as.Copy.impl.%Float.as.Copy.impl.Op (constants.%Float.as.Copy.impl.Op.037)]
// CHECK:STDOUT:   %Copy.impl_witness_table.1dd = impl_witness_table (%Core.import_ref.3ca), @Float.as.Copy.impl [concrete]
// CHECK:STDOUT:   %IsFive.cpp_overload_set.value: %IsFive.cpp_overload_set.type = cpp_overload_set_value @IsFive.cpp_overload_set [concrete = constants.%IsFive.cpp_overload_set.value]
// CHECK:STDOUT:   %IsFive__carbon_thunk.decl: %IsFive__carbon_thunk.type = fn_decl @IsFive__carbon_thunk [concrete = constants.%IsFive__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Call.decl: %Call.type = fn_decl @Call [concrete = constants.%Call] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc18_14.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc18_14.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc18_14.2: Core.Form = init_form %.loc18_14.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param0
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call() -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref.loc19: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Scaled.ref: %Scaled.cpp_overload_set.type = name_ref Scaled, imports.%Scaled.cpp_overload_set.value [concrete = constants.%Scaled.cpp_overload_set.value]
// CHECK:STDOUT:   %float: Core.FloatLiteral = float_literal_value 40e-1 [concrete = constants.%float.a4e]
// CHECK:STDOUT:   %impl.elem0.loc19_39.1: %.97a = impl_witness_access constants.%ImplicitAs.impl_witness.782, element0 [concrete = constants.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.47d]
// CHECK:STDOUT:   %bound_method.loc19_39.1: <bound method> = bound_method %float, %impl.elem0.loc19_39.1 [concrete = constants.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc19_39.1: <specific function> = specific_function %impl.elem0.loc19_39.1, @Core.FloatLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc19_39.2: <bound method> = bound_method %float, %specific_fn.loc19_39.1 [concrete = constants.%bound_method.8b9]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.call: init %f64.761 = call %bound_method.loc19_39.2(%float) [concrete = constants.%float.78b]
// CHECK:STDOUT:   %.loc19_39.1: %f64.761 = value_of_initializer %Core.FloatLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%float.78b]
// CHECK:STDOUT:   %.loc19_39.2: %f64.761 = converted %float, %.loc19_39.1 [concrete = constants.%float.78b]
// CHECK:STDOUT:   %impl.elem0.loc19_39.2: %.42c = impl_witness_access constants.%Copy.impl_witness.d03, element0 [concrete = constants.%Float.as.Copy.impl.Op.547]
// CHECK:STDOUT:   %bound_method.loc19_39.3: <bound method> = bound_method %.loc19_39.2, %impl.elem0.loc19_39.2 [concrete = constants.%Float.as.Copy.impl.Op.bound]
// CHECK:STDOUT:   %specific_fn.loc19_39.2: <specific function> = specific_function %impl.elem0.loc19_39.2, @Float.as.Copy.impl.Op(constants.%int_64) [concrete = constants.%Float.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc19_39.4: <bound method> = bound_method %.loc19_39.2, %specific_fn.loc19_39.2 [concrete = constants.%bound_method.ed4]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.call: init %f64.761 = call %bound_method.loc19_39.4(%.loc19_39.2) [concrete = constants.%float.78b]
// CHECK:STDOUT:   %.loc19_39.3: ref %f64.761 = temporary_storage
// CHECK:STDOUT:   %.loc19_39.4: ref %f64.761 = temporary %.loc19_39.3, %Float.as.Copy.impl.Op.call [concrete = constants.%.664]
// CHECK:STDOUT:   %addr.loc19_42.1: %ptr.6fa = addr_of %.loc19_39.4 [concrete = constants.%addr]
// CHECK:STDOUT:   %.loc19_42.1: ref %f64.761 = temporary_storage
// CHECK:STDOUT:   %addr.loc19_42.2: %ptr.6fa = addr_of %.loc19_42.1
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Scaled__carbon_thunk.call: init %empty_tuple.type = call imports.%Scaled__carbon_thunk.decl(%addr.loc19_42.1, %addr.loc19_42.2) [concrete = constants.%float.33c]
// CHECK:STDOUT:   %.loc19_42.2: init %f64.761 to %.loc19_42.1 = mark_in_place_init %Scaled__carbon_thunk.call [concrete = constants.%float.33c]
// CHECK:STDOUT:   %.loc19_42.3: ref %f64.761 = temporary %.loc19_42.1, %.loc19_42.2 [concrete = constants.%.fa1]
// CHECK:STDOUT:   %.loc19_42.4: %f64.761 = acquire_value %.loc19_42.3 [concrete = constants.%float.33c]
// CHECK:STDOUT:   %f64.loc19: type = type_literal constants.%f64.761 [concrete = constants.%f64.761]
// CHECK:STDOUT:   %scaled: %f64.761 = wrapper_binding scaled, %.loc19_42.4
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %scaled.patt: %pattern_type.667 = value_binding_pattern scaled [concrete = constants.%scaled.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref.loc20: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %IsFive.ref: %IsFive.cpp_overload_set.type = name_ref IsFive, imports.%IsFive.cpp_overload_set.value [concrete = constants.%IsFive.cpp_overload_set.value]
// CHECK:STDOUT:   %.loc20_21.1: ref bool = temporary_storage
// CHECK:STDOUT:   %addr.loc20: %ptr.bb2 = addr_of %.loc20_21.1
// CHECK:STDOUT:   %IsFive__carbon_thunk.call: init %empty_tuple.type = call imports.%IsFive__carbon_thunk.decl(%addr.loc20) [concrete = constants.%true]
// CHECK:STDOUT:   %.loc20_21.2: init bool to %.loc20_21.1 = mark_in_place_init %IsFive__carbon_thunk.call [concrete = constants.%true]
// CHECK:STDOUT:   return %.loc20_21.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_42.1(%self.param: ref %f64.794) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc19_42.1(%self.param: ref %f64.794) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_42.2(%self.param: ref %f64.761) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc19_42.2(%self.param: ref %f64.761) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @__global_init() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
