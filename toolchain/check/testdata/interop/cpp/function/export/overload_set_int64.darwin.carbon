// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=arm64-apple-darwin
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/export/overload_set_int64.darwin.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/export/overload_set_int64.darwin.carbon

// 64-bit Darwin is LP64, but its `int64_t` is `long long`: an exported `i64`
// parameter is a C++ `long long` there, and `long` is a different type. The
// sibling `overload_set.carbon` runs on the host target; this file pins the
// Darwin mapping so that every host checks it.

// --- int64_is_long_long.carbon

library "[[@TEST_NAME]]";

import Cpp;

overload fn F(unused x: i64) -> i32 { return 1; }
overload fn F(unused b: bool) -> i32 { return 2; }

// Both arguments have type `long long`, an exact match for the `i64` member.
// Were that member exported as `F(long)`, each call would be ambiguous with
// `F(bool)`.
inline Cpp '''
inline int CallWithInt64() {
  return Carbon::F(static_cast<__INT64_TYPE__>(7));
}
inline int CallWithLongLong() { return Carbon::F(7LL); }
''';

//@dump-sem-ir-begin
fn Use() -> i32 { return Cpp.CallWithInt64() + Cpp.CallWithLongLong(); }
//@dump-sem-ir-end

// --- fail_long_is_not_int64.carbon

library "[[@TEST_NAME]]";

import Cpp;

overload fn F(unused x: i64) -> i32 { return 1; }
overload fn F(unused b: bool) -> i32 { return 2; }

// `long -> long long` and `long -> bool` are both Conversion rank, so a `long`
// argument selects neither member.
inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_long_is_not_int64.carbon:[[@LINE+16]]:36
// CHECK:STDERR:        │ overload fn F(unused x: i64) -> i32 { return 1; }
// CHECK:STDERR:        ·                                     ┬
// CHECK:STDERR:        ·                                     ╰──┤ candidate function
// CHECK:STDERR:        ·                                        │ [CppInteropParseNote]
// CHECK:STDERR:        │ overload fn F(unused b: bool) -> i32 { return 2; }
// CHECK:STDERR:        ·                                      ┬
// CHECK:STDERR:        ·                                      ╰──┤ candidate function
// CHECK:STDERR:        ·                                         │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ inline int CallWithLong() { return Carbon::F(7L); }
// CHECK:STDERR:        ·                                    ━━━━┳━━━━
// CHECK:STDERR:        ·                                        ┗━━┫ error: call to 'F' is ambiguous
// CHECK:STDERR:        ·                                           ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline int CallWithLong() { return Carbon::F(7L); }
''';

// CHECK:STDOUT: --- int64_is_long_long.carbon = $int64_is_long_long
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %CallWithInt64.cpp_overload_set.type: type = cpp_overload_set_type @CallWithInt64.cpp_overload_set [concrete]
// CHECK:STDOUT:   %CallWithInt64.cpp_overload_set.value: %CallWithInt64.cpp_overload_set.type = cpp_overload_set_value @CallWithInt64.cpp_overload_set [concrete]
// CHECK:STDOUT:   %CallWithInt64__carbon_thunk.type: type = fn_type @CallWithInt64__carbon_thunk [concrete]
// CHECK:STDOUT:   %CallWithInt64__carbon_thunk: %CallWithInt64__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %CallWithLongLong.cpp_overload_set.type: type = cpp_overload_set_type @CallWithLongLong.cpp_overload_set [concrete]
// CHECK:STDOUT:   %CallWithLongLong.cpp_overload_set.value: %CallWithLongLong.cpp_overload_set.type = cpp_overload_set_value @CallWithLongLong.cpp_overload_set [concrete]
// CHECK:STDOUT:   %CallWithLongLong__carbon_thunk.type: type = fn_type @CallWithLongLong__carbon_thunk [concrete]
// CHECK:STDOUT:   %CallWithLongLong__carbon_thunk: %CallWithLongLong__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.5d6: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.bd5: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.339: %Int.as.AddWith.impl.Op.type.bd5 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.abf: <witness> = impl_witness imports.%AddWith.impl_witness_table.f9e, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.c42: %AddWith.type.5d6 = facet_value %i32, (%AddWith.impl_witness.abf) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.471: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.c42) [concrete]
// CHECK:STDOUT:   %.1f1: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.471, %AddWith.facet.c42 [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.85f: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.e4c: %Int.as.AddWith.impl.Op.type.85f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.453: <specific function> = specific_function %Int.as.AddWith.impl.Op.e4c, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .CallWithInt64 = %CallWithInt64.cpp_overload_set.value
// CHECK:STDOUT:     .CallWithLongLong = %CallWithLongLong.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %CallWithInt64.cpp_overload_set.value: %CallWithInt64.cpp_overload_set.type = cpp_overload_set_value @CallWithInt64.cpp_overload_set [concrete = constants.%CallWithInt64.cpp_overload_set.value]
// CHECK:STDOUT:   %CallWithInt64__carbon_thunk.decl: %CallWithInt64__carbon_thunk.type = fn_decl @CallWithInt64__carbon_thunk [concrete = constants.%CallWithInt64__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %CallWithLongLong.cpp_overload_set.value: %CallWithLongLong.cpp_overload_set.type = cpp_overload_set_value @CallWithLongLong.cpp_overload_set [concrete = constants.%CallWithLongLong.cpp_overload_set.value]
// CHECK:STDOUT:   %CallWithLongLong__carbon_thunk.decl: %CallWithLongLong__carbon_thunk.type = fn_decl @CallWithLongLong__carbon_thunk [concrete = constants.%CallWithLongLong__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.770450.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.622: @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.bd5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.339)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.f9e = impl_witness_table (%Core.import_ref.770450.1, %Core.import_ref.622), @Int.as.AddWith.impl.05a [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Use.decl: %Use.type = fn_decl @Use [concrete = constants.%Use] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc20_13: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref.loc20_26: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %CallWithInt64.ref: %CallWithInt64.cpp_overload_set.type = name_ref CallWithInt64, imports.%CallWithInt64.cpp_overload_set.value [concrete = constants.%CallWithInt64.cpp_overload_set.value]
// CHECK:STDOUT:   %CallWithInt64__carbon_thunk.call: init %i32 = call imports.%CallWithInt64__carbon_thunk.decl()
// CHECK:STDOUT:   %Cpp.ref.loc20_48: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %CallWithLongLong.ref: %CallWithLongLong.cpp_overload_set.type = name_ref CallWithLongLong, imports.%CallWithLongLong.cpp_overload_set.value [concrete = constants.%CallWithLongLong.cpp_overload_set.value]
// CHECK:STDOUT:   %CallWithLongLong__carbon_thunk.call: init %i32 = call imports.%CallWithLongLong__carbon_thunk.decl()
// CHECK:STDOUT:   %impl.elem1: %.1f1 = impl_witness_access constants.%AddWith.impl_witness.abf, element1 [concrete = constants.%Int.as.AddWith.impl.Op.e4c]
// CHECK:STDOUT:   %bound_method.loc20_46.1: <bound method> = bound_method %CallWithInt64__carbon_thunk.call, %impl.elem1
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.453]
// CHECK:STDOUT:   %bound_method.loc20_46.2: <bound method> = bound_method %CallWithInt64__carbon_thunk.call, %specific_fn
// CHECK:STDOUT:   %.loc20_44.1: %i32 = value_of_initializer %CallWithInt64__carbon_thunk.call
// CHECK:STDOUT:   %.loc20_44.2: %i32 = converted %CallWithInt64__carbon_thunk.call, %.loc20_44.1
// CHECK:STDOUT:   %.loc20_69.1: %i32 = value_of_initializer %CallWithLongLong__carbon_thunk.call
// CHECK:STDOUT:   %.loc20_69.2: %i32 = converted %CallWithLongLong__carbon_thunk.call, %.loc20_69.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc20_46.2(%.loc20_44.2, %.loc20_69.2)
// CHECK:STDOUT:   return %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_44.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_44.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
