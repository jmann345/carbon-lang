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
constexpr int Sum(int a, int b = 1, int c = 1) { return a + b + c; }
constexpr bool IsFive(int a = 5) { return a == 5; }
constexpr double Scaled(double a, double b = 2.5) { return a * b; }
template <typename T> constexpr T Next(T a, T b = T(1)) { return a + b; }
''';

var all: array(i32, Cpp.Sum(1, 2, 3)) = (1, 2, 3, 4, 5, 6);

// These calls happen at run time.
//@dump-sem-ir-begin
fn Call() -> bool {
  let unused scaled: f64 = Cpp.Scaled(4.0);
  Cpp.Sum(1);
  Cpp.Next(1 as i32);
  return Cpp.IsFive();
}
//@dump-sem-ir-end

// --- fail_todo_default_args_in_constant.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
constexpr int Sum(int a, int b = 1) { return a + b; }
''';

// TODO: This is a constant in C++.
// CHECK:STDERR:        ╭─┤ fail_todo_default_args_in_constant.carbon:[[@LINE+7]]:21
// CHECK:STDERR: ->     │ var two: array(i32, Cpp.Sum(1)) = (1, 2);
// CHECK:STDERR:        ·                     ━━━━━┳━━━━
// CHECK:STDERR:        ·                          ┗━━┫ error: array bound is not a constant
// CHECK:STDERR:        ·                             ┃        [InvalidArrayExpr]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
var two: array(i32, Cpp.Sum(1)) = (1, 2);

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


// --- pointers.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Pair {
  int first;
  int second;
};
inline Pair pair;
typedef int Vec __attribute__((vector_size(16)));
inline Vec vec;

constexpr int* _Nonnull ToField(int) { return &pair.second; }
constexpr const int* _Nonnull ToLocal(int) {
  // CHECK:STDERR:        ╭─┤ pointers.carbon:[[@LINE+8]]:24
  // CHECK:STDERR: ->     │   static constexpr int local = 6;
  // CHECK:STDERR:        ·                        ┳
  // CHECK:STDERR:        ·                        ┗━━┫ warning: definition of a static variable in a
  // CHECK:STDERR:        ·                           ┃          constexpr function is a C++23 extension
  // CHECK:STDERR:        ·                           ┃          [CppInteropParseWarning]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  static constexpr int local = 6;
  return &local;
}
constexpr void* _Nonnull ToUnsupported(int) { return &vec; }
void Take(const void* _Nonnull);
''';

//@dump-sem-ir-begin
fn Constant() -> i32* { return Cpp.ToField(1); }
//@dump-sem-ir-end

// Carbon can't name what these point to, so there is no constant.
fn AtRunTime() {
  Cpp.Take(Cpp.ToLocal(1));
  Cpp.Take(Cpp.ToUnsupported(1));
}

// --- fail_todo_macros.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
void Function();
#define NOTHING ((int*)0)
#define FUNCTION (&Function)
''';

fn Use() {
  // CHECK:STDERR:        ╭─┤ fail_todo_macros.carbon:[[@LINE+15]]:3
  // CHECK:STDERR: ->     │   Cpp.NOTHING;
  // CHECK:STDERR:        ·   ━━┳━━━━━━━━
  // CHECK:STDERR:        ·     ┗━━┫ error: semantics TODO: `lvalue is not a variable outside of a function`
  // CHECK:STDERR:        ·     │  ┃        [SemanticsTodo]
  // CHECK:STDERR:        ·     ╰────┤ in `Cpp` name lookup for `NOTHING` [InCppNameLookup]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_todo_macros.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   Cpp.NOTHING;
  // CHECK:STDERR:        ·   ━━━━━┳━━━━━
  // CHECK:STDERR:        ·        ┗━━┫ error: member name `NOTHING` not found in `Cpp`
  // CHECK:STDERR:        ·           ┃        [MemberNameNotFoundInInstScope]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.NOTHING;
  // CHECK:STDERR:        ╭─┤ fail_todo_macros.carbon:[[@LINE+15]]:3
  // CHECK:STDERR: ->     │   Cpp.FUNCTION;
  // CHECK:STDERR:        ·   ━━┳━━━━━━━━━
  // CHECK:STDERR:        ·     ┗━━┫ error: semantics TODO: `lvalue is not a variable outside of a function`
  // CHECK:STDERR:        ·     │  ┃        [SemanticsTodo]
  // CHECK:STDERR:        ·     ╰────┤ in `Cpp` name lookup for `FUNCTION` [InCppNameLookup]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_todo_macros.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   Cpp.FUNCTION;
  // CHECK:STDERR:        ·   ━━━━━━┳━━━━━
  // CHECK:STDERR:        ·         ┗━━┫ error: member name `FUNCTION` not found in `Cpp`
  // CHECK:STDERR:        ·            ┃        [MemberNameNotFoundInInstScope]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.FUNCTION;
}

// CHECK:STDOUT: --- default_args.carbon = $default_args
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N.586: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Sum.cpp_overload_set.type: type = cpp_overload_set_type @Sum.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Sum.cpp_overload_set.value: %Sum.cpp_overload_set.type = cpp_overload_set_value @Sum.cpp_overload_set [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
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
// CHECK:STDOUT:   %Sum__carbon_thunk.type.743804.2: type = fn_type @Sum__carbon_thunk.2 [concrete]
// CHECK:STDOUT:   %Sum__carbon_thunk.6eafdf.2: %Sum__carbon_thunk.type.743804.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Next.cpp_overload_set.type: type = cpp_overload_set_type @Next.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Next.cpp_overload_set.value: %Next.cpp_overload_set.type = cpp_overload_set_value @Next.cpp_overload_set [concrete]
// CHECK:STDOUT:   %As.type.f78: type = facet_type <@As, @As(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.465: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.22c(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.34c: %Core.IntLiteral.as.As.impl.Convert.type.465 = struct_value () [symbolic]
// CHECK:STDOUT:   %As.impl_witness.80f: <witness> = impl_witness imports.%As.impl_witness_table.8db, @Core.IntLiteral.as.As.impl.22c(%int_32) [concrete]
// CHECK:STDOUT:   %As.facet: %As.type.f78 = facet_value Core.IntLiteral, (%As.impl_witness.80f) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.8a5: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%i32, %As.facet) [concrete]
// CHECK:STDOUT:   %.70d: type = fn_type_with_self_type %As.WithSelf.Convert.type.8a5, %As.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.feb: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.22c(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.4c9: %Core.IntLiteral.as.As.impl.Convert.type.feb = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.As.impl.Convert.4c9 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.As.impl.Convert.4c9, @Core.IntLiteral.as.As.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.306: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %Next__carbon_thunk.type: type = fn_type @Next__carbon_thunk [concrete]
// CHECK:STDOUT:   %Next__carbon_thunk: %Next__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %IsFive.cpp_overload_set.type: type = cpp_overload_set_type @IsFive.cpp_overload_set [concrete]
// CHECK:STDOUT:   %IsFive.cpp_overload_set.value: %IsFive.cpp_overload_set.type = cpp_overload_set_value @IsFive.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.bb2: type = ptr_type bool [concrete]
// CHECK:STDOUT:   %IsFive__carbon_thunk.type: type = fn_type @IsFive__carbon_thunk [concrete]
// CHECK:STDOUT:   %IsFive__carbon_thunk: %IsFive__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Sum = %Sum.cpp_overload_set.value
// CHECK:STDOUT:     .Scaled = %Scaled.cpp_overload_set.value
// CHECK:STDOUT:     .Next = %Next.cpp_overload_set.value
// CHECK:STDOUT:     .IsFive = %IsFive.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Sum.cpp_overload_set.value: %Sum.cpp_overload_set.type = cpp_overload_set_value @Sum.cpp_overload_set [concrete = constants.%Sum.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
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
// CHECK:STDOUT:   %Sum__carbon_thunk.decl.406373.2: %Sum__carbon_thunk.type.743804.2 = fn_decl @Sum__carbon_thunk.2 [concrete = constants.%Sum__carbon_thunk.6eafdf.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Next.cpp_overload_set.value: %Next.cpp_overload_set.type = cpp_overload_set_value @Next.cpp_overload_set [concrete = constants.%Next.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.import_ref.b99: @Core.IntLiteral.as.As.impl.22c.%Core.IntLiteral.as.As.impl.Convert.type (%Core.IntLiteral.as.As.impl.Convert.type.465) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.As.impl.22c.%Core.IntLiteral.as.As.impl.Convert (constants.%Core.IntLiteral.as.As.impl.Convert.34c)]
// CHECK:STDOUT:   %As.impl_witness_table.8db = impl_witness_table (%Core.import_ref.b99), @Core.IntLiteral.as.As.impl.22c [concrete]
// CHECK:STDOUT:   %Next__carbon_thunk.decl: %Next__carbon_thunk.type = fn_decl @Next__carbon_thunk [concrete = constants.%Next__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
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
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc15_14.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc15_14.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc15_14.2: Core.Form = init_form %.loc15_14.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param0
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call() -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref.loc16: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Scaled.ref: %Scaled.cpp_overload_set.type = name_ref Scaled, imports.%Scaled.cpp_overload_set.value [concrete = constants.%Scaled.cpp_overload_set.value]
// CHECK:STDOUT:   %float: Core.FloatLiteral = float_literal_value 40e-1 [concrete = constants.%float.a4e]
// CHECK:STDOUT:   %impl.elem0.loc16_39.1: %.97a = impl_witness_access constants.%ImplicitAs.impl_witness.782, element0 [concrete = constants.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.47d]
// CHECK:STDOUT:   %bound_method.loc16_39.1: <bound method> = bound_method %float, %impl.elem0.loc16_39.1 [concrete = constants.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc16_39.1: <specific function> = specific_function %impl.elem0.loc16_39.1, @Core.FloatLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc16_39.2: <bound method> = bound_method %float, %specific_fn.loc16_39.1 [concrete = constants.%bound_method.8b9]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.call: init %f64.761 = call %bound_method.loc16_39.2(%float) [concrete = constants.%float.78b]
// CHECK:STDOUT:   %.loc16_39.1: %f64.761 = value_of_initializer %Core.FloatLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%float.78b]
// CHECK:STDOUT:   %.loc16_39.2: %f64.761 = converted %float, %.loc16_39.1 [concrete = constants.%float.78b]
// CHECK:STDOUT:   %impl.elem0.loc16_39.2: %.42c = impl_witness_access constants.%Copy.impl_witness.d03, element0 [concrete = constants.%Float.as.Copy.impl.Op.547]
// CHECK:STDOUT:   %bound_method.loc16_39.3: <bound method> = bound_method %.loc16_39.2, %impl.elem0.loc16_39.2 [concrete = constants.%Float.as.Copy.impl.Op.bound]
// CHECK:STDOUT:   %specific_fn.loc16_39.2: <specific function> = specific_function %impl.elem0.loc16_39.2, @Float.as.Copy.impl.Op(constants.%int_64) [concrete = constants.%Float.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc16_39.4: <bound method> = bound_method %.loc16_39.2, %specific_fn.loc16_39.2 [concrete = constants.%bound_method.ed4]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.call: init %f64.761 = call %bound_method.loc16_39.4(%.loc16_39.2) [concrete = constants.%float.78b]
// CHECK:STDOUT:   %.loc16_39.3: ref %f64.761 = temporary_storage
// CHECK:STDOUT:   %.loc16_39.4: ref %f64.761 = temporary %.loc16_39.3, %Float.as.Copy.impl.Op.call [concrete = constants.%.664]
// CHECK:STDOUT:   %addr.loc16_42.1: %ptr.6fa = addr_of %.loc16_39.4 [concrete = constants.%addr]
// CHECK:STDOUT:   %.loc16_42.1: ref %f64.761 = temporary_storage
// CHECK:STDOUT:   %addr.loc16_42.2: %ptr.6fa = addr_of %.loc16_42.1
// CHECK:STDOUT:   %Scaled__carbon_thunk.call: init %empty_tuple.type = call imports.%Scaled__carbon_thunk.decl(%addr.loc16_42.1, %addr.loc16_42.2)
// CHECK:STDOUT:   %.loc16_42.2: init %f64.761 to %.loc16_42.1 = mark_in_place_init %Scaled__carbon_thunk.call
// CHECK:STDOUT:   %.loc16_42.3: ref %f64.761 = temporary %.loc16_42.1, %.loc16_42.2
// CHECK:STDOUT:   %.loc16_42.4: %f64.761 = acquire_value %.loc16_42.3
// CHECK:STDOUT:   %f64: type = type_literal constants.%f64.761 [concrete = constants.%f64.761]
// CHECK:STDOUT:   %scaled: %f64.761 = wrapper_binding scaled, %.loc16_42.4
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %scaled.patt: %pattern_type.667 = value_binding_pattern scaled [concrete = constants.%scaled.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref.loc17: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Sum.ref: %Sum.cpp_overload_set.type = name_ref Sum, imports.%Sum.cpp_overload_set.value [concrete = constants.%Sum.cpp_overload_set.value]
// CHECK:STDOUT:   %int_1.loc17: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc17: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc17_11.1: <bound method> = bound_method %int_1.loc17, %impl.elem0.loc17 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc17: <specific function> = specific_function %impl.elem0.loc17, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc17_11.2: <bound method> = bound_method %int_1.loc17, %specific_fn.loc17 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc17_11.2(%int_1.loc17) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc17_11.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc17_11.2: %i32 = converted %int_1.loc17, %.loc17_11.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Sum__carbon_thunk.call: init %i32 = call imports.%Sum__carbon_thunk.decl.406373.2(%.loc17_11.2)
// CHECK:STDOUT:   %Cpp.ref.loc18: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Next.ref: %Next.cpp_overload_set.type = name_ref Next, imports.%Next.cpp_overload_set.value [concrete = constants.%Next.cpp_overload_set.value]
// CHECK:STDOUT:   %int_1.loc18: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %impl.elem0.loc18: %.70d = impl_witness_access constants.%As.impl_witness.80f, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.4c9]
// CHECK:STDOUT:   %bound_method.loc18_14.1: <bound method> = bound_method %int_1.loc18, %impl.elem0.loc18 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc18: <specific function> = specific_function %impl.elem0.loc18, @Core.IntLiteral.as.As.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc18_14.2: <bound method> = bound_method %int_1.loc18, %specific_fn.loc18 [concrete = constants.%bound_method.306]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call: init %i32 = call %bound_method.loc18_14.2(%int_1.loc18) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc18_14.1: %i32 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc18_14.2: %i32 = converted %int_1.loc18, %.loc18_14.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Next__carbon_thunk.call: init %i32 = call imports.%Next__carbon_thunk.decl(%.loc18_14.2)
// CHECK:STDOUT:   %Cpp.ref.loc19: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %IsFive.ref: %IsFive.cpp_overload_set.type = name_ref IsFive, imports.%IsFive.cpp_overload_set.value [concrete = constants.%IsFive.cpp_overload_set.value]
// CHECK:STDOUT:   %.loc19_21.1: ref bool = temporary_storage
// CHECK:STDOUT:   %addr.loc19: %ptr.bb2 = addr_of %.loc19_21.1
// CHECK:STDOUT:   %IsFive__carbon_thunk.call: init %empty_tuple.type = call imports.%IsFive__carbon_thunk.decl(%addr.loc19)
// CHECK:STDOUT:   %.loc19_21.2: init bool to %.loc19_21.1 = mark_in_place_init %IsFive__carbon_thunk.call
// CHECK:STDOUT:   return %.loc19_21.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_42.1(%self.param: ref %f64.794) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc16_42.1(%self.param: ref %f64.794) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_42.2(%self.param: ref %f64.761) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc16_42.2(%self.param: ref %f64.761) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @__global_init() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- pointers.carbon = $pointers
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %.43c: Core.Form = init_form %ptr.a17 [concrete]
// CHECK:STDOUT:   %pattern_type.7dc: type = pattern_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %return.param_patt.6e5: %pattern_type.7dc = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.1b4: %pattern_type.7dc = return_slot_pattern %return.param_patt.6e5, %ptr.a17 [concrete]
// CHECK:STDOUT:   %Constant.type: type = fn_type @Constant [concrete]
// CHECK:STDOUT:   %Constant: %Constant.type = struct_value () [concrete]
// CHECK:STDOUT:   %ToField.cpp_overload_set.type: type = cpp_overload_set_type @ToField.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ToField.cpp_overload_set.value: %ToField.cpp_overload_set.type = cpp_overload_set_value @ToField.cpp_overload_set [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %ToField__carbon_thunk.type: type = fn_type @ToField__carbon_thunk [concrete]
// CHECK:STDOUT:   %ToField__carbon_thunk: %ToField__carbon_thunk.type = struct_value () [concrete]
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
// CHECK:STDOUT:   %Pair: type = class_type @Pair [concrete]
// CHECK:STDOUT:   %pattern_type.64c: type = pattern_type %Pair [concrete]
// CHECK:STDOUT:   %pair.patt: %pattern_type.64c = ref_binding_pattern pair [concrete]
// CHECK:STDOUT:   %pair.var_patt: %pattern_type.64c = var_pattern %pair.patt [concrete]
// CHECK:STDOUT:   %Pair.elem: type = unbound_element_type %Pair, %i32 [concrete]
// CHECK:STDOUT:   %.5df: ref %i32 = class_element_access imports.%pair.var, element1 [concrete]
// CHECK:STDOUT:   %addr: %ptr.a17 = addr_of %.5df [concrete]
// CHECK:STDOUT:   %Take.cpp_overload_set.type: type = cpp_overload_set_type @Take.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Take.cpp_overload_set.value: %Take.cpp_overload_set.type = cpp_overload_set_value @Take.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ToLocal.cpp_overload_set.type: type = cpp_overload_set_type @ToLocal.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ToLocal.cpp_overload_set.value: %ToLocal.cpp_overload_set.type = cpp_overload_set_value @ToLocal.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ToUnsupported.cpp_overload_set.type: type = cpp_overload_set_type @ToUnsupported.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ToUnsupported.cpp_overload_set.value: %ToUnsupported.cpp_overload_set.type = cpp_overload_set_value @ToUnsupported.cpp_overload_set [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .ToField = %ToField.cpp_overload_set.value
// CHECK:STDOUT:     .Take = %Take.cpp_overload_set.value
// CHECK:STDOUT:     .ToLocal = %ToLocal.cpp_overload_set.value
// CHECK:STDOUT:     .ToUnsupported = %ToUnsupported.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ToField.cpp_overload_set.value: %ToField.cpp_overload_set.type = cpp_overload_set_value @ToField.cpp_overload_set [concrete = constants.%ToField.cpp_overload_set.value]
// CHECK:STDOUT:   %ToField__carbon_thunk.decl: %ToField__carbon_thunk.type = fn_decl @ToField__carbon_thunk [concrete = constants.%ToField__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %pair.patt: %pattern_type.64c = ref_binding_pattern pair [concrete = constants.%pair.patt]
// CHECK:STDOUT:   %pair.var_patt: %pattern_type.64c = var_pattern %pair.patt [concrete = constants.%pair.var_patt]
// CHECK:STDOUT:   %pair.var: ref %Pair = var_storage %pair.var_patt [concrete]
// CHECK:STDOUT:   %Take.cpp_overload_set.value: %Take.cpp_overload_set.type = cpp_overload_set_value @Take.cpp_overload_set [concrete = constants.%Take.cpp_overload_set.value]
// CHECK:STDOUT:   %ToLocal.cpp_overload_set.value: %ToLocal.cpp_overload_set.type = cpp_overload_set_value @ToLocal.cpp_overload_set [concrete = constants.%ToLocal.cpp_overload_set.value]
// CHECK:STDOUT:   %ToUnsupported.cpp_overload_set.value: %ToUnsupported.cpp_overload_set.type = cpp_overload_set_value @ToUnsupported.cpp_overload_set [concrete = constants.%ToUnsupported.cpp_overload_set.value]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Constant.decl: %Constant.type = fn_decl @Constant [concrete = constants.%Constant] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.7dc = out_param_pattern [concrete = constants.%return.param_patt.6e5]
// CHECK:STDOUT:     %return.patt: %pattern_type.7dc = return_slot_pattern %return.param_patt, %ptr [concrete = constants.%return.patt.1b4]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc31: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %ptr: type = ptr_type %i32.loc31 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:     %.loc31_21: Core.Form = init_form %ptr [concrete = constants.%.43c]
// CHECK:STDOUT:     %return.param: ref %ptr.a17 = out_param call_param0
// CHECK:STDOUT:     %return: ref %ptr.a17 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Constant() -> out %return.param: %ptr.a17 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %ToField.ref: %ToField.cpp_overload_set.type = name_ref ToField, imports.%ToField.cpp_overload_set.value [concrete = constants.%ToField.cpp_overload_set.value]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc31_44.1: <bound method> = bound_method %int_1, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc31_44.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc31_44.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc31_44.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc31_44.2: %i32 = converted %int_1, %.loc31_44.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %second.ref: %Pair.elem = name_ref second, @Pair.%field_decl.2 [concrete = @Pair.%field_decl.2]
// CHECK:STDOUT:   %.loc31_45: ref %i32 = class_element_access imports.%pair.var, element1 [concrete = constants.%.5df]
// CHECK:STDOUT:   %addr: %ptr.a17 = addr_of constants.%.5df [concrete = constants.%addr]
// CHECK:STDOUT:   %ToField__carbon_thunk.call: init %ptr.a17 = call imports.%ToField__carbon_thunk.decl(%.loc31_44.2) [concrete = constants.%addr]
// CHECK:STDOUT:   return %ToField__carbon_thunk.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
