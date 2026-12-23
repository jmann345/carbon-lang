// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/export/overload_set.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/export/overload_set.carbon

// Exporting a Carbon `overload fn` set to C++. C++ name lookup of the set's
// name receives every exportable member as its own declaration, so C++ sees an
// ordinary C++ overload set and resolves calls to it under C++'s rules —
// best viable match — while Carbon call sites resolve the same set by
// declaration-order first-match. The divergence is documented, not prevented
// (docs/design/functions_overloading.md, "Documented divergence"): C++ may
// select a different member than Carbon would, or reject as ambiguous a call
// Carbon accepts; it can never call a member with the wrong ABI, because each
// member is its own C++ declaration with its own symbol. The dumped ranges
// pin the Carbon side's selections; the lower twin pins the C++ side's.

// --- overload_set.carbon

library "[[@TEST_NAME]]";

import Cpp;

overload fn F(unused x: i64) -> i32 { return 1; }
overload fn F(unused b: bool) -> i32 { return 2; }

// `true` is an exact match for `F(bool)`, and `static_cast<__INT64_TYPE__>(7)`
// for `F(int64_t)` — `i64` maps to the target's `int64_t` (`long` on Linux
// LP64, `long long` on Darwin LP64). A plain `7` is NOT passed here: under C++
// rules `int -> int64_t` and `int -> bool` are both Conversion rank, so
// `Carbon::F(7)` is ambiguous (`fail_cpp_ambiguous` below), where Carbon's
// first-match selects `F(i64)`.
inline Cpp '''
inline int CallBool() { return Carbon::F(true); }
inline int CallWithInt64() {
  return Carbon::F(static_cast<__INT64_TYPE__>(7));
}
''';

//@dump-sem-ir-begin
fn Use() -> i32 { return F(7) + F(true) + Cpp.CallBool() + Cpp.CallWithInt64(); }
//@dump-sem-ir-end

// --- divergence.carbon

library "[[@TEST_NAME]]";

import Cpp;

// The two sides select DIFFERENT members for the same argument type: Carbon
// takes the first member (`i32` widens to `i64`, an implicit conversion), C++
// takes `Pick(int)` (an exact match outranks the `int -> int64_t` conversion).
overload fn Pick(unused x: i64) -> i32 { return 1; }
overload fn Pick(unused x: i32) -> i32 { return 2; }

inline Cpp '''
inline int FromCpp(int v) { return Carbon::Pick(v); }
''';

//@dump-sem-ir-begin
fn Use(n: i32) -> i32 { return Pick(n) + Cpp.FromCpp(n); }
//@dump-sem-ir-end

// --- method_set.carbon

library "[[@TEST_NAME]]";

import Cpp;

// Members in class scope export as C++ member-function overloads of the
// exported class; `ref self` members are lvalue-ref-qualified.
class Acc {
  var total: i32;
  fn Make() -> Acc { return {.total = 0}; }
  overload fn Add(ref self, x: i32) { self.total = self.total + x; }
  overload fn Add(ref self, flag: bool) {
    if (flag) { self.total = self.total + 100; }
  }
  fn Get(self) -> i32 { return self.total; }
}

inline Cpp '''
inline int Drive() {
  auto a = Carbon::Acc::Make();
  a.Add(1);
  a.Add(true);
  return a.Get();
}
''';

//@dump-sem-ir-begin
fn Use() -> i32 { return Cpp.Drive(); }
//@dump-sem-ir-end

// --- fail_cpp_ambiguous.carbon

library "[[@TEST_NAME]]";

import Cpp;

// The "whether" half of the divergence: Carbon's first-match accepts `F(7)`
// (the literal converts to `i64`), while under C++ rules `int -> int64_t` and
// `int -> bool` are both Conversion rank ([over.ics.rank]/4.1 demotes only
// pointer and member-pointer conversions to `bool`), so Clang rejects
// `Carbon::F(7)` as ambiguous.
overload fn F(unused x: i64) -> i32 { return 1; }
overload fn F(unused b: bool) -> i32 { return 2; }

fn Use() -> i32 { return F(7); }

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_cpp_ambiguous.carbon:[[@LINE+16]]:40
// CHECK:STDERR:        │ overload fn F(unused x: i64) -> i32 { return 1; }
// CHECK:STDERR:        ·                                     ┬
// CHECK:STDERR:        ·                                     ╰──┤ candidate function
// CHECK:STDERR:        ·                                        │ [CppInteropParseNote]
// CHECK:STDERR:        │ overload fn F(unused b: bool) -> i32 { return 2; }
// CHECK:STDERR:        ·                                      ┬
// CHECK:STDERR:        ·                                      ╰──┤ candidate function
// CHECK:STDERR:        ·                                         │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ inline int CallWithPlainInt() { return Carbon::F(7); }
// CHECK:STDERR:        ·                                        ━━━━┳━━━━
// CHECK:STDERR:        ·                                            ┗━━┫ error: call to 'F' is ambiguous
// CHECK:STDERR:        ·                                               ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline int CallWithPlainInt() { return Carbon::F(7); }
''';

// --- fail_todo_partial_export.carbon

library "[[@TEST_NAME]]";

import Cpp;

// A member whose signature has no C++ mapping (a tuple-typed parameter) is
// omitted from the exported set after the per-function export path emits its
// semantics TODO, which is an error: the unit is rejected until the member
// maps. The mappable member is still delivered to Clang, so the TODO is the
// only diagnostic — `Carbon::F(7)` resolves and no "no member named 'F'"
// cascade follows.
overload fn F(unused x: i32) -> i32 { return 1; }
// CHECK:STDERR:        ╭─┤ fail_todo_partial_export.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ overload fn F(unused p: (i32, i32)) -> i32 { return 2; }
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                   ┗━━┫ error: semantics TODO: `failed to map C++ type to Carbon`
// CHECK:STDERR:        ·                      ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
overload fn F(unused p: (i32, i32)) -> i32 { return 2; }

inline Cpp '''
inline int CallInt() { return Carbon::F(7); }
''';

fn Use() -> i32 { return Cpp.CallInt(); }


// --- generic_class_set.carbon

library "[[@TEST_NAME]]";

import Cpp;

// A set in a generic class reached from C++ through a specialization of the
// exported class template: every member is exported as a method of the
// specialization, as a single method of a generic class is.
class Box(T: type) {
  var total: i32;
  overload fn Add(ref self, n: i32) { self.total = self.total + n; }
  overload fn Add(ref self, b: bool) { if (b) { self.total = self.total + 100; } }
}

inline Cpp '''
inline void Drive(Carbon::Box<int>& b) {
  b.Add(1);
  b.Add(true);
}
''';

// --- alias_same_class_set.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Box(T: type) {
  overload fn Make(unused n: i32) {}
  overload fn Make(unused b: bool) {}
  alias Alias = Make;
}

inline Cpp '''
inline void Drive() {
  Carbon::Box<int>::Alias(1);
  Carbon::Box<int>::Alias(true);
}
''';

// --- fail_todo_alias_set_of_another_class.carbon

library "[[@TEST_NAME]]";

import Cpp;

// The set's members belong to `Box(bool)`, not to the class that C++ looks in.
class Box(T: type) {
  overload fn Make(unused n: i32) {}
  overload fn Make(unused b: bool) {}
}

class Holder(T: type) {
  alias Alias = Box(bool).Make;
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_alias_set_of_another_class.carbon:[[@LINE+25]]:44
// CHECK:STDERR: ->     │ inline void Drive() { Carbon::Holder<int>::Alias(1); }
// CHECK:STDERR:        ·                                            ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `interop with class member alias to entity from another scope`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_alias_set_of_another_class.carbon:[[@LINE+16]]:44
// CHECK:STDERR:        │ class Holder(T: type) {
// CHECK:STDERR:        ·                       ┬
// CHECK:STDERR:        ·                       ╰──┤ 'Alias' has been explicitly marked deleted here
// CHECK:STDERR:        ·                          │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ inline void Drive() { Carbon::Holder<int>::Alias(1); }
// CHECK:STDERR:        ·                                            ┳
// CHECK:STDERR:        ·                                            ┗━━┫ error: attempt to use a deleted
// CHECK:STDERR:        ·                                               ┃        function: the Carbon
// CHECK:STDERR:        ·                                               ┃        class declares this name
// CHECK:STDERR:        ·                                               ┃        for something that is not
// CHECK:STDERR:        ·                                               ┃        supported in C++
// CHECK:STDERR:        ·                                               ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline void Drive() { Carbon::Holder<int>::Alias(1); }
''';

// CHECK:STDOUT: --- overload_set.carbon = $overload_set
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type.eb3ec9.1: type = fn_type @F.loc6 [concrete]
// CHECK:STDOUT:   %F.7088cc.1: %F.type.eb3ec9.1 = struct_value () [concrete]
// CHECK:STDOUT:   %F.overload_set.type: type = overload_set_type @F.overload_set [concrete]
// CHECK:STDOUT:   %F.overload_set.value: %F.overload_set.type = overload_set_value @F.overload_set [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %F.type.eb3ec9.2: type = fn_type @F.loc7 [concrete]
// CHECK:STDOUT:   %F.7088cc.2: %F.type.eb3ec9.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.402: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.a29: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.402) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.203: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.a29) [concrete]
// CHECK:STDOUT:   %.ba3: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.203, %ImplicitAs.facet.a29 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.605: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f65 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.e5a: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.605 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.a9e: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.605, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method.628: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.a9e [concrete]
// CHECK:STDOUT:   %int_7.240: %i64 = int_value 7 [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %AddWith.type.5d6: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.7bd: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.3ed(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.651: %Int.as.AddWith.impl.Op.type.7bd = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.3ca: <witness> = impl_witness imports.%AddWith.impl_witness_table.6b9, @Int.as.AddWith.impl.3ed(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.c3c: %AddWith.type.5d6 = facet_value %i32, (%AddWith.impl_witness.3ca) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.80c: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.c3c) [concrete]
// CHECK:STDOUT:   %.f5a: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.80c, %AddWith.facet.c3c [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.73f: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.3ed(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.2f9: %Int.as.AddWith.impl.Op.type.73f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.1d6: <specific function> = specific_function %Int.as.AddWith.impl.Op.2f9, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %CallBool.cpp_overload_set.type: type = cpp_overload_set_type @CallBool.cpp_overload_set [concrete]
// CHECK:STDOUT:   %CallBool.cpp_overload_set.value: %CallBool.cpp_overload_set.type = cpp_overload_set_value @CallBool.cpp_overload_set [concrete]
// CHECK:STDOUT:   %CallBool__carbon_thunk.type: type = fn_type @CallBool__carbon_thunk [concrete]
// CHECK:STDOUT:   %CallBool__carbon_thunk: %CallBool__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %CallWithInt64.cpp_overload_set.type: type = cpp_overload_set_type @CallWithInt64.cpp_overload_set [concrete]
// CHECK:STDOUT:   %CallWithInt64.cpp_overload_set.value: %CallWithInt64.cpp_overload_set.type = cpp_overload_set_value @CallWithInt64.cpp_overload_set [concrete]
// CHECK:STDOUT:   %CallWithInt64__carbon_thunk.type: type = fn_type @CallWithInt64__carbon_thunk [concrete]
// CHECK:STDOUT:   %CallWithInt64__carbon_thunk: %CallWithInt64__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .CallBool = %CallBool.cpp_overload_set.value
// CHECK:STDOUT:     .CallWithInt64 = %CallWithInt64.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.efa: @Int.as.AddWith.impl.3ed.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.7bd) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.3ed.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.651)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.6b9 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.efa), @Int.as.AddWith.impl.3ed [concrete]
// CHECK:STDOUT:   %CallBool.cpp_overload_set.value: %CallBool.cpp_overload_set.type = cpp_overload_set_value @CallBool.cpp_overload_set [concrete = constants.%CallBool.cpp_overload_set.value]
// CHECK:STDOUT:   %CallBool__carbon_thunk.decl: %CallBool__carbon_thunk.type = fn_decl @CallBool__carbon_thunk [concrete = constants.%CallBool__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %CallWithInt64.cpp_overload_set.value: %CallWithInt64.cpp_overload_set.type = cpp_overload_set_value @CallWithInt64.cpp_overload_set [concrete = constants.%CallWithInt64.cpp_overload_set.value]
// CHECK:STDOUT:   %CallWithInt64__carbon_thunk.decl: %CallWithInt64__carbon_thunk.type = fn_decl @CallWithInt64__carbon_thunk [concrete = constants.%CallWithInt64__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Use.decl: %Use.type = fn_decl @Use [concrete = constants.%Use] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc23_13: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref.loc23_26: %F.overload_set.type = name_ref F, file.%F.overload_set.value [concrete = constants.%F.overload_set.value]
// CHECK:STDOUT:   %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:   %F.ref.loc23_29: %F.type.eb3ec9.1 = name_ref F, file.%F.decl.loc6 [concrete = constants.%F.7088cc.1]
// CHECK:STDOUT:   %impl.elem0: %.ba3 = impl_witness_access constants.%ImplicitAs.impl_witness.402, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.605]
// CHECK:STDOUT:   %bound_method.loc23_28.1: <bound method> = bound_method %int_7, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.e5a]
// CHECK:STDOUT:   %specific_fn.loc23_28: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.a9e]
// CHECK:STDOUT:   %bound_method.loc23_28.2: <bound method> = bound_method %int_7, %specific_fn.loc23_28 [concrete = constants.%bound_method.628]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i64 = call %bound_method.loc23_28.2(%int_7) [concrete = constants.%int_7.240]
// CHECK:STDOUT:   %.loc23_28.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_7.240]
// CHECK:STDOUT:   %.loc23_28.2: %i64 = converted %int_7, %.loc23_28.1 [concrete = constants.%int_7.240]
// CHECK:STDOUT:   %F.call.loc23_29: init %i32 = call %F.ref.loc23_29(%.loc23_28.2)
// CHECK:STDOUT:   %F.ref.loc23_33: %F.overload_set.type = name_ref F, file.%F.overload_set.value [concrete = constants.%F.overload_set.value]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %F.ref.loc23_39: %F.type.eb3ec9.2 = name_ref F, file.%F.decl.loc7 [concrete = constants.%F.7088cc.2]
// CHECK:STDOUT:   %F.call.loc23_39: init %i32 = call %F.ref.loc23_39(%true)
// CHECK:STDOUT:   %impl.elem1.loc23_31: %.f5a = impl_witness_access constants.%AddWith.impl_witness.3ca, element1 [concrete = constants.%Int.as.AddWith.impl.Op.2f9]
// CHECK:STDOUT:   %bound_method.loc23_31.1: <bound method> = bound_method %F.call.loc23_29, %impl.elem1.loc23_31
// CHECK:STDOUT:   %specific_fn.loc23_31: <specific function> = specific_function %impl.elem1.loc23_31, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc23_31.2: <bound method> = bound_method %F.call.loc23_29, %specific_fn.loc23_31
// CHECK:STDOUT:   %.loc23_29.1: %i32 = value_of_initializer %F.call.loc23_29
// CHECK:STDOUT:   %.loc23_29.2: %i32 = converted %F.call.loc23_29, %.loc23_29.1
// CHECK:STDOUT:   %.loc23_39.1: %i32 = value_of_initializer %F.call.loc23_39
// CHECK:STDOUT:   %.loc23_39.2: %i32 = converted %F.call.loc23_39, %.loc23_39.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc23_31: init %i32 = call %bound_method.loc23_31.2(%.loc23_29.2, %.loc23_39.2)
// CHECK:STDOUT:   %Cpp.ref.loc23_43: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %CallBool.ref: %CallBool.cpp_overload_set.type = name_ref CallBool, imports.%CallBool.cpp_overload_set.value [concrete = constants.%CallBool.cpp_overload_set.value]
// CHECK:STDOUT:   %CallBool__carbon_thunk.call: init %i32 = call imports.%CallBool__carbon_thunk.decl()
// CHECK:STDOUT:   %impl.elem1.loc23_41: %.f5a = impl_witness_access constants.%AddWith.impl_witness.3ca, element1 [concrete = constants.%Int.as.AddWith.impl.Op.2f9]
// CHECK:STDOUT:   %bound_method.loc23_41.1: <bound method> = bound_method %Int.as.AddWith.impl.Op.call.loc23_31, %impl.elem1.loc23_41
// CHECK:STDOUT:   %specific_fn.loc23_41: <specific function> = specific_function %impl.elem1.loc23_41, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc23_41.2: <bound method> = bound_method %Int.as.AddWith.impl.Op.call.loc23_31, %specific_fn.loc23_41
// CHECK:STDOUT:   %.loc23_31.1: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call.loc23_31
// CHECK:STDOUT:   %.loc23_31.2: %i32 = converted %Int.as.AddWith.impl.Op.call.loc23_31, %.loc23_31.1
// CHECK:STDOUT:   %.loc23_56.1: %i32 = value_of_initializer %CallBool__carbon_thunk.call
// CHECK:STDOUT:   %.loc23_56.2: %i32 = converted %CallBool__carbon_thunk.call, %.loc23_56.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc23_41: init %i32 = call %bound_method.loc23_41.2(%.loc23_31.2, %.loc23_56.2)
// CHECK:STDOUT:   %Cpp.ref.loc23_60: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %CallWithInt64.ref: %CallWithInt64.cpp_overload_set.type = name_ref CallWithInt64, imports.%CallWithInt64.cpp_overload_set.value [concrete = constants.%CallWithInt64.cpp_overload_set.value]
// CHECK:STDOUT:   %CallWithInt64__carbon_thunk.call: init %i32 = call imports.%CallWithInt64__carbon_thunk.decl()
// CHECK:STDOUT:   %impl.elem1.loc23_58: %.f5a = impl_witness_access constants.%AddWith.impl_witness.3ca, element1 [concrete = constants.%Int.as.AddWith.impl.Op.2f9]
// CHECK:STDOUT:   %bound_method.loc23_58.1: <bound method> = bound_method %Int.as.AddWith.impl.Op.call.loc23_41, %impl.elem1.loc23_58
// CHECK:STDOUT:   %specific_fn.loc23_58: <specific function> = specific_function %impl.elem1.loc23_58, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc23_58.2: <bound method> = bound_method %Int.as.AddWith.impl.Op.call.loc23_41, %specific_fn.loc23_58
// CHECK:STDOUT:   %.loc23_41.1: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call.loc23_41
// CHECK:STDOUT:   %.loc23_41.2: %i32 = converted %Int.as.AddWith.impl.Op.call.loc23_41, %.loc23_41.1
// CHECK:STDOUT:   %.loc23_78.1: %i32 = value_of_initializer %CallWithInt64__carbon_thunk.call
// CHECK:STDOUT:   %.loc23_78.2: %i32 = converted %CallWithInt64__carbon_thunk.call, %.loc23_78.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc23_58: init %i32 = call %bound_method.loc23_58.2(%.loc23_41.2, %.loc23_78.2)
// CHECK:STDOUT:   return %Int.as.AddWith.impl.Op.call.loc23_58
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- divergence.carbon = $divergence
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Pick.type.113fcf.1: type = fn_type @Pick.loc9 [concrete]
// CHECK:STDOUT:   %Pick.bd7a10.1: %Pick.type.113fcf.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Pick.overload_set.type: type = overload_set_type @Pick.overload_set [concrete]
// CHECK:STDOUT:   %Pick.overload_set.value: %Pick.overload_set.type = overload_set_value @Pick.overload_set [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.2: type = class_type @Int, @Int(%To) [symbolic]
// CHECK:STDOUT:   %facet_type.82c: type = facet_type <@IntFitsIn, @IntFitsIn(%Int.d4bbe0.2) & @AnyInt> [symbolic]
// CHECK:STDOUT:   %From.c99: %facet_type.82c = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.8cd: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%To, %From.c99) [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.cd7: %From.as_type.as.ImplicitAs.impl.Convert.type.8cd = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.type.a87: type = fn_type @Int.as.AnyInt.impl.AsInt, @Int.as.AnyInt.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.d70: %Int.as.AnyInt.impl.AsInt.type.a87 = struct_value () [symbolic]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %facet_type.f5c: type = facet_type <@IntFitsIn, @IntFitsIn(%i64) & @AnyInt> [concrete]
// CHECK:STDOUT:   %custom_witness: <witness> = custom_witness (), @IntFitsIn, @IntFitsIn(%i64) [concrete]
// CHECK:STDOUT:   %AnyInt.impl_witness.fe8: <witness> = impl_witness imports.%AnyInt.impl_witness_table, @Int.as.AnyInt.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.f5c = facet_value %i32, (%custom_witness, %AnyInt.impl_witness.fe8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.811: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.21c, @From.as_type.as.ImplicitAs.impl(%int_64, %facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.0c5: %ImplicitAs.type.5a6 = facet_value %i32, (%ImplicitAs.impl_witness.811) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.fc5: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.0c5) [concrete]
// CHECK:STDOUT:   %.d44: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.fc5, %ImplicitAs.facet.0c5 [concrete]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.f44: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%int_64, %facet_value) [concrete]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.43a: %From.as_type.as.ImplicitAs.impl.Convert.type.f44 = struct_value () [concrete]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %From.as_type.as.ImplicitAs.impl.Convert.43a, @From.as_type.as.ImplicitAs.impl.Convert(%int_64, %facet_value) [concrete]
// CHECK:STDOUT:   %FromCpp.cpp_overload_set.type: type = cpp_overload_set_type @FromCpp.cpp_overload_set [concrete]
// CHECK:STDOUT:   %FromCpp.cpp_overload_set.value: %FromCpp.cpp_overload_set.type = cpp_overload_set_value @FromCpp.cpp_overload_set [concrete]
// CHECK:STDOUT:   %FromCpp__carbon_thunk.type: type = fn_type @FromCpp__carbon_thunk [concrete]
// CHECK:STDOUT:   %FromCpp__carbon_thunk: %FromCpp__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.5d6: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.7bd: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.3ed(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.651: %Int.as.AddWith.impl.Op.type.7bd = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.3ca: <witness> = impl_witness imports.%AddWith.impl_witness_table.6b9, @Int.as.AddWith.impl.3ed(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.c3c: %AddWith.type.5d6 = facet_value %i32, (%AddWith.impl_witness.3ca) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.80c: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.c3c) [concrete]
// CHECK:STDOUT:   %.f5a: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.80c, %AddWith.facet.c3c [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.73f: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.3ed(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.2f9: %Int.as.AddWith.impl.Op.type.73f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.1d6: <specific function> = specific_function %Int.as.AddWith.impl.Op.2f9, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .FromCpp = %FromCpp.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.6bf: @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert.type (%From.as_type.as.ImplicitAs.impl.Convert.type.8cd) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert (constants.%From.as_type.as.ImplicitAs.impl.Convert.cd7)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.21c = impl_witness_table (%Core.import_ref.6bf), @From.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.47b: Core.IntLiteral = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%N (constants.%N)]
// CHECK:STDOUT:   %Core.import_ref.115: @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt.type (%Int.as.AnyInt.impl.AsInt.type.a87) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt (constants.%Int.as.AnyInt.impl.AsInt.d70)]
// CHECK:STDOUT:   %AnyInt.impl_witness_table = impl_witness_table (%Core.import_ref.47b, %Core.import_ref.115), @Int.as.AnyInt.impl [concrete]
// CHECK:STDOUT:   %FromCpp.cpp_overload_set.value: %FromCpp.cpp_overload_set.type = cpp_overload_set_value @FromCpp.cpp_overload_set [concrete = constants.%FromCpp.cpp_overload_set.value]
// CHECK:STDOUT:   %FromCpp__carbon_thunk.decl: %FromCpp__carbon_thunk.type = fn_decl @FromCpp__carbon_thunk [concrete = constants.%FromCpp__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.efa: @Int.as.AddWith.impl.3ed.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.7bd) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.3ed.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.651)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.6b9 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.efa), @Int.as.AddWith.impl.3ed [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Use.decl: %Use.type = fn_decl @Use [concrete = constants.%Use] {
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc17_19 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc17_19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc17_19: Core.Form = init_form %i32.loc17_19 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32.loc17_11: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use(%n.param: %i32) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Pick.ref.loc17_32: %Pick.overload_set.type = name_ref Pick, file.%Pick.overload_set.value [concrete = constants.%Pick.overload_set.value]
// CHECK:STDOUT:   %n.ref.loc17_37: %i32 = name_ref n, %n
// CHECK:STDOUT:   %Pick.ref.loc17_38: %Pick.type.113fcf.1 = name_ref Pick, file.%Pick.decl.loc9 [concrete = constants.%Pick.bd7a10.1]
// CHECK:STDOUT:   %impl.elem0: %.d44 = impl_witness_access constants.%ImplicitAs.impl_witness.811, element0 [concrete = constants.%From.as_type.as.ImplicitAs.impl.Convert.43a]
// CHECK:STDOUT:   %bound_method.loc17_37.1: <bound method> = bound_method %n.ref.loc17_37, %impl.elem0
// CHECK:STDOUT:   %specific_fn.loc17_37: <specific function> = specific_function %impl.elem0, @From.as_type.as.ImplicitAs.impl.Convert(constants.%int_64, constants.%facet_value) [concrete = constants.%From.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc17_37.2: <bound method> = bound_method %n.ref.loc17_37, %specific_fn.loc17_37
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.call: init %i64 = call %bound_method.loc17_37.2(%n.ref.loc17_37)
// CHECK:STDOUT:   %.loc17_37.1: %i64 = value_of_initializer %From.as_type.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc17_37.2: %i64 = converted %n.ref.loc17_37, %.loc17_37.1
// CHECK:STDOUT:   %Pick.call: init %i32 = call %Pick.ref.loc17_38(%.loc17_37.2)
// CHECK:STDOUT:   %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %FromCpp.ref: %FromCpp.cpp_overload_set.type = name_ref FromCpp, imports.%FromCpp.cpp_overload_set.value [concrete = constants.%FromCpp.cpp_overload_set.value]
// CHECK:STDOUT:   %n.ref.loc17_54: %i32 = name_ref n, %n
// CHECK:STDOUT:   %FromCpp__carbon_thunk.call: init %i32 = call imports.%FromCpp__carbon_thunk.decl(%n.ref.loc17_54)
// CHECK:STDOUT:   %impl.elem1: %.f5a = impl_witness_access constants.%AddWith.impl_witness.3ca, element1 [concrete = constants.%Int.as.AddWith.impl.Op.2f9]
// CHECK:STDOUT:   %bound_method.loc17_40.1: <bound method> = bound_method %Pick.call, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc17_40: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc17_40.2: <bound method> = bound_method %Pick.call, %specific_fn.loc17_40
// CHECK:STDOUT:   %.loc17_38.1: %i32 = value_of_initializer %Pick.call
// CHECK:STDOUT:   %.loc17_38.2: %i32 = converted %Pick.call, %.loc17_38.1
// CHECK:STDOUT:   %.loc17_55.1: %i32 = value_of_initializer %FromCpp__carbon_thunk.call
// CHECK:STDOUT:   %.loc17_55.2: %i32 = converted %FromCpp__carbon_thunk.call, %.loc17_55.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc17_40.2(%.loc17_38.2, %.loc17_55.2)
// CHECK:STDOUT:   return %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- method_set.carbon = $method_set
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %Drive.cpp_overload_set.type: type = cpp_overload_set_type @Drive.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Drive.cpp_overload_set.value: %Drive.cpp_overload_set.type = cpp_overload_set_value @Drive.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Drive__carbon_thunk.type: type = fn_type @Drive__carbon_thunk [concrete]
// CHECK:STDOUT:   %Drive__carbon_thunk: %Drive__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Drive = %Drive.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Drive.cpp_overload_set.value: %Drive.cpp_overload_set.type = cpp_overload_set_value @Drive.cpp_overload_set [concrete = constants.%Drive.cpp_overload_set.value]
// CHECK:STDOUT:   %Drive__carbon_thunk.decl: %Drive__carbon_thunk.type = fn_decl @Drive__carbon_thunk [concrete = constants.%Drive__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Use.decl: %Use.type = fn_decl @Use [concrete = constants.%Use] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc28: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Drive.ref: %Drive.cpp_overload_set.type = name_ref Drive, imports.%Drive.cpp_overload_set.value [concrete = constants.%Drive.cpp_overload_set.value]
// CHECK:STDOUT:   %Drive__carbon_thunk.call: init %i32 = call imports.%Drive__carbon_thunk.decl()
// CHECK:STDOUT:   return %Drive__carbon_thunk.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
