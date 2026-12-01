// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/exceptions/catching_thunk.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/exceptions/catching_thunk.carbon

// Catching imports (docs/design/error_handling.md, "Catching imports:
// `Result(T, Cpp.Exception)`"; fork/eh/plan.md §1.B.1-1.B.3, §4.B): under the
// default `--cpp-exceptions=auto` (resolving to `catch` here), applying `?`
// DIRECTLY to a call of a potentially-throwing C++ function selects the
// CATCHING thunk — a second, distinctly named thunk (`__carbon_catching_thunk`,
// asm label `.carbon_thunk_catch`) built lazily at the first such call — and
// the call has type `Core.Result(S, Cpp.Exception)`. The SemIR shows the
// return-slot and error temporaries, ONE `temporary_storage` of the `Result`
// type minted before the branch, the `i32` discriminant call, the `EqWith`
// test against 0, each block's alternative-constructor `call` initializing
// that storage in place (`assign`), the convergence, and the value read from
// the storage after it.
// The FENCED thunk is built eagerly at import, so a callee used both ways has
// BOTH thunk declarations in `imports`. The full prelude is needed for
// `Core.Result`.

// --- question_select.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
int may_throw_int();
''';

//@dump-sem-ir-begin
fn F() -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.may_throw_int()?);
}
//@dump-sem-ir-end

// --- void_callee.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
void may_throw();
''';

// A `void` callee: `S` is `()`, so the catching thunk has no return
// out-parameter and no return-slot temporary is minted.
//@dump-sem-ir-begin
fn G() -> Core.Result((), Cpp.Exception) {
  Cpp.may_throw()?;
  return Core.Result((), Cpp.Exception).Success(());
}
//@dump-sem-ir-end

// --- nested_argument.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
int f(int n);
int g();
''';

// Only the call `?` is applied to is catching: the argument call `Cpp.g()` is
// followed by `f`'s `CallExpr` node in postorder, never directly by `?`, so it
// stays fenced.
//@dump-sem-ir-begin
fn H() -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.f(Cpp.g())?);
}
//@dump-sem-ir-end

// --- same_callee_both_ways.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
int may_throw_int();
''';

// Selection is per call site: the same callee is called fenced once and
// catching once, and `imports` carries both thunk declarations with distinct
// identifiers.
//@dump-sem-ir-begin
fn Both() -> Core.Result(i32, Cpp.Exception) {
  var plain: i32 = Cpp.may_throw_int();
  var caught: i32 = Cpp.may_throw_int()?;
  return Core.Result(i32, Cpp.Exception).Success(plain + caught);
}
//@dump-sem-ir-end

// --- paren_operand.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
int may_throw_int();
''';

// The adjacency test walks up through `ParenExpr` nodes: `?` binds to the
// value, not the spelling.
//@dump-sem-ir-begin
fn P() -> Core.Result(i32, Cpp.Exception) {
  var one: i32 = (Cpp.may_throw_int())?;
  var two: i32 = ((Cpp.may_throw_int()))?;
  return Core.Result(i32, Cpp.Exception).Success(one + two);
}
//@dump-sem-ir-end

// --- member.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct C {
  int get() const;
  int mutate();
};
''';

// Member callees: the catching thunk's first parameter is the implicit object
// parameter (`const C&` for `get`, `C&` for `mutate`), followed by the return
// out-pointer and the error out-pointer. The thunk is imported by the bare
// function import (`ImportCppThunkFunctionDecl`), so the non-simple-ABI
// `const C&` parameter does not make it a thunk-requiring callee itself:
// `imports` shows each method's fenced thunk and its catching thunk, and both
// calls are `Call`s to the catching thunk followed by the `Result`
// construction.
//@dump-sem-ir-begin
fn M(c: Cpp.C, p: Cpp.C*) -> Core.Result(i32, Cpp.Exception) {
  var a: i32 = c.get()?;
  var b: i32 = p->mutate()?;
  return Core.Result(i32, Cpp.Exception).Success(a + b);
}
//@dump-sem-ir-end

// --- reserved_name.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Exception {};
int may_throw_int();
''';

// `Exception` is reserved at the top of the `Cpp` package: `Cpp.Exception`
// still names the Carbon built-in type (the `Result` specific below is the
// same `Core.Result(i32, Cpp.Exception)` as in `question_select`), and the
// header's global `struct Exception` is reported unreachable under that
// name.
//@dump-sem-ir-begin
// CHECK:STDERR:        ╭─┤ reserved_name.carbon:[[@LINE+13]]:28
// CHECK:STDERR: ->     │ fn R() -> Core.Result(i32, Cpp.Exception) {
// CHECK:STDERR:        ·                            ┳━━━━━━━━━━━━
// CHECK:STDERR:        ·                            ┗━━┫ warning: C++ entity `Exception` declared at
// CHECK:STDERR:        ·                            │  ┃          global scope is not reachable as
// CHECK:STDERR:        ·                            │  ┃          `Cpp.Exception`, which names the Carbon
// CHECK:STDERR:        ·                            │  ┃          built-in type; name it through a
// CHECK:STDERR:        ·                            │  ┃          C++-side alias in bridge code
// CHECK:STDERR:        ·                            │  ┃          [CppReservedNameShadowed]
// CHECK:STDERR:        ·                            ╰────┤ in `Cpp` name lookup for `Exception`
// CHECK:STDERR:        ·                                 │ [InCppNameLookup]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn R() -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.may_throw_int()?);
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- question_select.carbon = $question_select
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Result.type: type = parameterized_class_name_type @Result [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Result.generic: %Result.type = struct_value () [concrete]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Result.Failure.type.5a0: type = fn_type @Result.Failure, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Failure.0ba: %Result.Failure.type.5a0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.Success.type.1d4: type = fn_type @Result.Success, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Success.4c8: %Result.Success.type.1d4 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Cpp.Exception: type = class_type @Exception [concrete]
// CHECK:STDOUT:   %Cpp.void: type = class_type @VoidBase [concrete]
// CHECK:STDOUT:   %ptr.00a: type = ptr_type %Cpp.void [concrete]
// CHECK:STDOUT:   %Result.a3c: type = class_type @Result, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %.aa62: Core.Form = init_form %Result.a3c [concrete]
// CHECK:STDOUT:   %pattern_type.941: type = pattern_type %Result.a3c [concrete]
// CHECK:STDOUT:   %return.param_patt.ec5: %pattern_type.941 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.303: %pattern_type.941 = return_slot_pattern %return.param_patt.ec5, %Result.a3c [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %tuple.type.b42: type = tuple_type (%Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Success.type.7f0: type = fn_type @Result.Success, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Success.876: %Result.Success.type.7f0 = struct_value () [concrete]
// CHECK:STDOUT:   %Result.Failure.type.db9: type = fn_type @Result.Failure, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Failure.e9d: %Result.Failure.type.db9 = struct_value () [concrete]
// CHECK:STDOUT:   %may_throw_int.cpp_overload_set.type: type = cpp_overload_set_type @may_throw_int.cpp_overload_set [concrete]
// CHECK:STDOUT:   %may_throw_int.cpp_overload_set.value: %may_throw_int.cpp_overload_set.type = cpp_overload_set_value @may_throw_int.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %ptr.6f9: type = ptr_type %ptr.00a [concrete]
// CHECK:STDOUT:   %may_throw_int__carbon_catching_thunk.type: type = fn_type @may_throw_int__carbon_catching_thunk [concrete]
// CHECK:STDOUT:   %may_throw_int__carbon_catching_thunk: %may_throw_int__carbon_catching_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.036: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.2bc: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.802: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.c0a: %Int.as.EqWith.impl.Equal.type.802 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.9a0: <witness> = impl_witness imports.%EqWith.impl_witness_table.b09, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %EqWith.facet.552: %EqWith.type.2bc = facet_value %i32, (%EqWith.impl_witness.9a0) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ebc: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.552) [concrete]
// CHECK:STDOUT:   %.d01: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ebc, %EqWith.facet.552 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.973: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.42c: %Int.as.EqWith.impl.Equal.type.973 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.eb0: <specific function> = specific_function %Int.as.EqWith.impl.Equal.42c, @Int.as.EqWith.impl.Equal.1(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Result.Success.876, @Result.Success(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Failure.specific_fn.956: <specific function> = specific_function %Result.Failure.e9d, @Result.Failure(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.a33: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.ec5: %Result.as.Try.impl.FromBreak.type.a33 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.0b5: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.a20: %Result.as.Try.impl.Branch.type.0b5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Try.impl_witness.120: <witness> = impl_witness imports.%Try.impl_witness_table, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Try.facet.569: %Try.type = facet_value %Result.a3c, (%Try.impl_witness.120) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.10c: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.569) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.1d2: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.569) [concrete]
// CHECK:STDOUT:   %.0b9: type = fn_type_with_self_type %Try.WithSelf.Branch.type.10c, %Try.facet.569 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.783: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.ac7: %Result.as.Try.impl.Branch.type.783 = struct_value () [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.6e9: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.763: %Result.as.Try.impl.FromBreak.type.6e9 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.9be: type = class_type @ControlFlow, @ControlFlow(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.specific_fn.398: <specific function> = specific_function %Result.as.Try.impl.Branch.ac7, @Result.as.Try.impl.Branch(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %.3dd: type = custom_layout_type {size=8, align=8, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.b42} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.f0d: type = struct_type {.discriminant: %u1, .payload: %.3dd} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.87c: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %.2e1: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.1d2, %Try.facet.569 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Result.as.Try.impl.FromBreak.763, @Result.as.Try.impl.FromBreak(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_69.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_69.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_69.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4aa: %SubobjectDestroy.type = facet_value %Cpp.Exception, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.c9e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.4aa) [concrete]
// CHECK:STDOUT:   %Destroy.facet.f90: %Destroy.type = facet_value %Cpp.Exception, (%DestroyImpl.impl_witness.c9e, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_69.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.dfd: %SubobjectDestroy.type = facet_value %.3dd, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.56d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.dfd) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7fd: %Destroy.type = facet_value %.3dd, (%DestroyImpl.impl_witness.56d, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_69.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.dc6: %SubobjectDestroy.type = facet_value %ControlFlow.9be, (%custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.3b5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.dc6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.4d2: %Destroy.type = facet_value %ControlFlow.9be, (%DestroyImpl.impl_witness.3b5, %custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Result = %Core.Result
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .CppCompat = %CppCompat.f0dbf9.1
// CHECK:STDOUT:     .Try = %Core.Try
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Exception = constants.%Cpp.Exception
// CHECK:STDOUT:     .may_throw_int = %may_throw_int.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Result: %Result.type = import_ref Core//prelude/types/result, Result, loaded [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %Core.import_ref.5a4: @Result.%Result.Success.type (%Result.Success.type.1d4) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Success (constants.%Result.Success.4c8)]
// CHECK:STDOUT:   %Core.import_ref.c7f: @Result.%Result.Failure.type (%Result.Failure.type.5a0) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Failure (constants.%Result.Failure.0ba)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.CppCompat: <namespace> = import_ref Core//prelude, CppCompat, loaded
// CHECK:STDOUT:   %CppCompat.f0dbf9.1: <namespace> = namespace %Core.CppCompat, [concrete] {
// CHECK:STDOUT:     .Exception = %Core.Exception
// CHECK:STDOUT:     .VoidBase = %Core.VoidBase
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Exception: type = import_ref Core//prelude/types/cpp/exception, Exception, loaded [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:   %may_throw_int.cpp_overload_set.value: %may_throw_int.cpp_overload_set.type = cpp_overload_set_value @may_throw_int.cpp_overload_set [concrete = constants.%may_throw_int.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.Try: type = import_ref Core//prelude/try, Try, loaded [concrete = constants.%Try.type]
// CHECK:STDOUT:   %Core.VoidBase: type = import_ref Core//prelude/types/cpp/void, VoidBase, loaded [concrete = constants.%Cpp.void]
// CHECK:STDOUT:   %may_throw_int__carbon_catching_thunk.decl: %may_throw_int__carbon_catching_thunk.type = fn_decl @may_throw_int__carbon_catching_thunk [concrete = constants.%may_throw_int__carbon_catching_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.35a: @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.802) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.c0a)]
// CHECK:STDOUT:   %Core.import_ref.6f7 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.b09 = impl_witness_table (%Core.import_ref.35a, %Core.import_ref.6f7), @Int.as.EqWith.impl.add [concrete]
// CHECK:STDOUT:   %Core.import_ref.0b3 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.6e9 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f1b: @Result.as.Try.impl.%Result.as.Try.impl.Branch.type (%Result.as.Try.impl.Branch.type.0b5) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.Branch (constants.%Result.as.Try.impl.Branch.a20)]
// CHECK:STDOUT:   %Core.import_ref.98d: @Result.as.Try.impl.%Result.as.Try.impl.FromBreak.type (%Result.as.Try.impl.FromBreak.type.a33) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.FromBreak (constants.%Result.as.Try.impl.FromBreak.ec5)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.0b3, %Core.import_ref.6e9, %Core.import_ref.f1b, %Core.import_ref.98d), @Result.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.941 = out_param_pattern [concrete = constants.%return.param_patt.ec5]
// CHECK:STDOUT:     %return.patt: %pattern_type.941 = return_slot_pattern %return.param_patt, %Result.loc11 [concrete = constants.%return.patt.303]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc11: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Result.ref.loc11: %Result.type = name_ref Result, imports.%Core.Result [concrete = constants.%Result.generic]
// CHECK:STDOUT:     %i32.loc11: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Cpp.ref.loc11: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Exception.ref.loc11: type = name_ref Exception, constants.%Cpp.Exception [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:     %Result.loc11: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:     %.loc11_41.3: Core.Form = init_form %Result.loc11 [concrete = constants.%.aa62]
// CHECK:STDOUT:     %return.param: ref %Result.a3c = out_param call_param0
// CHECK:STDOUT:     %return: ref %Result.a3c = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() -> out %return.param: %Result.a3c {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Core.ref.loc12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Result.ref.loc12: %Result.type = name_ref Result, imports.%Core.Result [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %i32.loc12: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Cpp.ref.loc12_27: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Exception.ref.loc12: type = name_ref Exception, constants.%Cpp.Exception [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:   %Result.loc12_40: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:   %.loc12_41: %Result.Success.type.7f0 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Success.ref.loc12_41: %Result.Success.type.7f0 = name_ref Success, %.loc12_41 [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Cpp.ref.loc12_50: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %may_throw_int.ref: %may_throw_int.cpp_overload_set.type = name_ref may_throw_int, imports.%may_throw_int.cpp_overload_set.value [concrete = constants.%may_throw_int.cpp_overload_set.value]
// CHECK:STDOUT:   %Result.loc12_68: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:   %.loc12_68.1: ref %i32 = temporary_storage
// CHECK:STDOUT:   %addr.loc12_68.1: %ptr.a17 = addr_of %.loc12_68.1
// CHECK:STDOUT:   %.loc12_68.2: ref %ptr.00a = temporary_storage
// CHECK:STDOUT:   %addr.loc12_68.2: %ptr.6f9 = addr_of %.loc12_68.2
// CHECK:STDOUT:   %may_throw_int__carbon_catching_thunk.call: init %i32 = call imports.%may_throw_int__carbon_catching_thunk.decl(%addr.loc12_68.1, %addr.loc12_68.2)
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc12_68.1: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc12_68.1: <bound method> = bound_method %int_0, %impl.elem0.loc12_68.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc12_68.1: <specific function> = specific_function %impl.elem0.loc12_68.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc12_68.2: <bound method> = bound_method %int_0, %specific_fn.loc12_68.1 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12_68: init %i32 = call %bound_method.loc12_68.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc12_68.3: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12_68 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc12_68.4: %i32 = converted %int_0, %.loc12_68.3 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %impl.elem0.loc12_68.2: %.d01 = impl_witness_access constants.%EqWith.impl_witness.9a0, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.42c]
// CHECK:STDOUT:   %bound_method.loc12_68.3: <bound method> = bound_method %may_throw_int__carbon_catching_thunk.call, %impl.elem0.loc12_68.2
// CHECK:STDOUT:   %specific_fn.loc12_68.2: <specific function> = specific_function %impl.elem0.loc12_68.2, @Int.as.EqWith.impl.Equal.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.eb0]
// CHECK:STDOUT:   %bound_method.loc12_68.4: <bound method> = bound_method %may_throw_int__carbon_catching_thunk.call, %specific_fn.loc12_68.2
// CHECK:STDOUT:   %.loc12_68.5: %i32 = value_of_initializer %may_throw_int__carbon_catching_thunk.call
// CHECK:STDOUT:   %.loc12_68.6: %i32 = converted %may_throw_int__carbon_catching_thunk.call, %.loc12_68.5
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc12_68.4(%.loc12_68.6, %.loc12_68.4)
// CHECK:STDOUT:   %.loc12_68.7: bool = value_of_initializer %Int.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc12_68.8: bool = converted %Int.as.EqWith.impl.Equal.call, %.loc12_68.7
// CHECK:STDOUT:   %.loc12_68.9: ref %Result.a3c = temporary_storage
// CHECK:STDOUT:   if %.loc12_68.8 br !.loc12_68.1 else br !.loc12_68.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc12_68.1:
// CHECK:STDOUT:   %.loc12_68.10: %i32 = acquire_value %.loc12_68.1
// CHECK:STDOUT:   %.loc12_68.11: %Result.Success.type.7f0 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Success.ref.loc12_68: %Result.Success.type.7f0 = name_ref Success, %.loc12_68.11 [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Result.Success.specific_fn.loc12_68: <specific function> = specific_function %Success.ref.loc12_68, @Result.Success(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc12_68.12: ref %Result.a3c = splice_block %.loc12_68.9 {}
// CHECK:STDOUT:   %Result.Success.call.loc12_68: init %Result.a3c to %.loc12_68.12 = call %Result.Success.specific_fn.loc12_68(%.loc12_68.10)
// CHECK:STDOUT:   assign %.loc12_68.9, %Result.Success.call.loc12_68
// CHECK:STDOUT:   br !.loc12_68.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc12_68.2:
// CHECK:STDOUT:   %.loc12_68.13: %ptr.00a = acquire_value %.loc12_68.2
// CHECK:STDOUT:   %.loc12_68.14: %Cpp.Exception = as_compatible %.loc12_68.13
// CHECK:STDOUT:   %.loc12_68.15: %Cpp.Exception = converted %.loc12_68.13, %.loc12_68.14
// CHECK:STDOUT:   %.loc12_68.16: %Result.Failure.type.db9 = specific_constant imports.%Core.import_ref.c7f, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.e9d]
// CHECK:STDOUT:   %Failure.ref: %Result.Failure.type.db9 = name_ref Failure, %.loc12_68.16 [concrete = constants.%Result.Failure.e9d]
// CHECK:STDOUT:   %Result.Failure.specific_fn: <specific function> = specific_function %Failure.ref, @Result.Failure(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.specific_fn.956]
// CHECK:STDOUT:   %.loc12_68.17: ref %Result.a3c = splice_block %.loc12_68.9 {}
// CHECK:STDOUT:   %Result.Failure.call: init %Result.a3c to %.loc12_68.17 = call %Result.Failure.specific_fn(%.loc12_68.15)
// CHECK:STDOUT:   assign %.loc12_68.9, %Result.Failure.call
// CHECK:STDOUT:   br !.loc12_68.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc12_68.3:
// CHECK:STDOUT:   %.loc12_68.18: %Result.a3c = acquire_value %.loc12_68.9
// CHECK:STDOUT:   %impl.elem2: %.0b9 = impl_witness_access constants.%Try.impl_witness.120, element2 [concrete = constants.%Result.as.Try.impl.Branch.ac7]
// CHECK:STDOUT:   %bound_method.loc12_69.1: <bound method> = bound_method %.loc12_68.18, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc12_69.1: <specific function> = specific_function %impl.elem2, @Result.as.Try.impl.Branch(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.398]
// CHECK:STDOUT:   %bound_method.loc12_69.2: <bound method> = bound_method %.loc12_68.18, %specific_fn.loc12_69.1
// CHECK:STDOUT:   %.loc12_69.1: ref %ControlFlow.9be = temporary_storage
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.call: init %ControlFlow.9be to %.loc12_69.1 = call %bound_method.loc12_69.2(%.loc12_68.18)
// CHECK:STDOUT:   %.loc12_69.2: ref %ControlFlow.9be = temporary %.loc12_69.1, %Result.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc12_69.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc12_69.3: <bound method> = bound_method %int_1, %impl.elem0.loc12_69.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc12_69.2: <specific function> = specific_function %impl.elem0.loc12_69.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc12_69.4: <bound method> = bound_method %int_1, %specific_fn.loc12_69.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12_69: init %u1 = call %bound_method.loc12_69.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc12_69.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12_69 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc12_69.4: %u1 = converted %int_1, %.loc12_69.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc12_69.5: ref %u1 = class_element_access %.loc12_69.2, element0
// CHECK:STDOUT:   %impl.elem0.loc12_69.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc12_69.5: <bound method> = bound_method %.loc12_69.4, %impl.elem0.loc12_69.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc12_69.3: <specific function> = specific_function %impl.elem0.loc12_69.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc12_69.6: <bound method> = bound_method %.loc12_69.4, %specific_fn.loc12_69.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc12_69.6: %u1 = acquire_value %.loc12_69.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc12_69.6(%.loc12_69.4, %.loc12_69.6)
// CHECK:STDOUT:   %.loc12_69.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc12_69.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc12_69.7
// CHECK:STDOUT:   if %.loc12_69.8 br !.loc12_69.1 else br !.loc12_69.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc12_69.1:
// CHECK:STDOUT:   %.loc12_69.9: ref %.3dd = class_element_access %.loc12_69.2, element1
// CHECK:STDOUT:   %.loc12_69.10: ref %tuple.type.b42 = class_element_access %.loc12_69.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc12_69.1: ref %Cpp.Exception = tuple_access %.loc12_69.10, element0
// CHECK:STDOUT:   %.loc12_69.11: %Cpp.Exception = acquire_value %tuple.elem0.loc12_69.1
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Result.a3c, (constants.%Try.impl_witness.120) [concrete = constants.%Try.facet.569]
// CHECK:STDOUT:   %.loc12_69.12: %Try.type = converted constants.%Result.a3c, %Try.facet [concrete = constants.%Try.facet.569]
// CHECK:STDOUT:   %impl.elem3: %.2e1 = impl_witness_access constants.%Try.impl_witness.120, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.763]
// CHECK:STDOUT:   %specific_fn.loc12_69.4: <specific function> = specific_function %impl.elem3, @Result.as.Try.impl.FromBreak(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc11_41.1: ref %Result.a3c = splice_block %return.param {}
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.call: init %Result.a3c to %.loc11_41.1 = call %specific_fn.loc12_69.4(%.loc12_69.11)
// CHECK:STDOUT:   %Destroy.facet.loc12_69.1: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc12_69.13: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc12_69.1 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %Destroy.facet.loc12_69.2: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc12_69.14: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc12_69.2 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc12_69.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc12_69.2)
// CHECK:STDOUT:   return %Result.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc12_69.2:
// CHECK:STDOUT:   %.loc12_69.15: ref %.3dd = class_element_access %.loc12_69.2, element1
// CHECK:STDOUT:   %.loc12_69.16: ref %tuple.type.294 = class_element_access %.loc12_69.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc12_69.2: ref %i32 = tuple_access %.loc12_69.16, element0
// CHECK:STDOUT:   %.loc12_69.17: %i32 = acquire_value %tuple.elem0.loc12_69.2
// CHECK:STDOUT:   %Result.Success.specific_fn.loc12_41: <specific function> = specific_function %Success.ref.loc12_41, @Result.Success(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc11_41.2: ref %Result.a3c = splice_block %return.param {}
// CHECK:STDOUT:   %Result.Success.call.loc12_70: init %Result.a3c to %.loc11_41.2 = call %Result.Success.specific_fn.loc12_41(%.loc12_69.17)
// CHECK:STDOUT:   %Destroy.facet.loc12_69.3: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc12_69.18: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc12_69.3 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %Destroy.facet.loc12_69.4: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc12_69.19: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc12_69.4 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc12_69.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc12_69.2)
// CHECK:STDOUT:   return %Result.Success.call.loc12_70 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_69.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_69.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_69.3(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc12_69.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc12_69.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc12_69.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc12_69.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc12_69.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc12_69.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_69.4(%self.param: ref %Cpp.Exception) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_69.5(%self.param: ref %tuple.type.b42) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %Cpp.Exception = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc12_69.1: %Destroy.type = facet_value constants.%Cpp.Exception, (constants.%DestroyImpl.impl_witness.c9e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %.loc12_69.1: %Destroy.type = converted constants.%Cpp.Exception, %Destroy.facet.loc12_69.1 [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %Destroy.facet.loc12_69.2: %Destroy.type = facet_value constants.%Cpp.Exception, (constants.%DestroyImpl.impl_witness.c9e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %.loc12_69.2: %Destroy.type = converted constants.%Cpp.Exception, %Destroy.facet.loc12_69.2 [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_69.6(%self.param: ref %.3dd) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_69.7(%self.param: ref %struct_type.discriminant.payload.f0d) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc12_69.1: ref %.3dd = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc12_69.1: %Destroy.type = facet_value constants.%.3dd, (constants.%DestroyImpl.impl_witness.56d, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   %.loc12_69.2: %Destroy.type = converted constants.%.3dd, %Destroy.facet.loc12_69.1 [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   %Destroy.facet.loc12_69.2: %Destroy.type = facet_value constants.%.3dd, (constants.%DestroyImpl.impl_witness.56d, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   %.loc12_69.3: %Destroy.type = converted constants.%.3dd, %Destroy.facet.loc12_69.2 [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc12_69.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc12_69.1)
// CHECK:STDOUT:   %.loc12_69.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc12_69.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc12_69.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc12_69.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc12_69.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc12_69.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc12_69.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc12_69.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc12_69.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_69.8(%self.param: ref %ControlFlow.9be) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- void_callee.carbon = $void_callee
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Result.type: type = parameterized_class_name_type @Result [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Result.generic: %Result.type = struct_value () [concrete]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Result.Failure.type.5a0: type = fn_type @Result.Failure, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Failure.0ba: %Result.Failure.type.5a0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.Success.type.1d4: type = fn_type @Result.Success, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Success.4c8: %Result.Success.type.1d4 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %Cpp.Exception: type = class_type @Exception [concrete]
// CHECK:STDOUT:   %Cpp.void: type = class_type @VoidBase [concrete]
// CHECK:STDOUT:   %ptr.00a: type = ptr_type %Cpp.void [concrete]
// CHECK:STDOUT:   %Result.dcb: type = class_type @Result, @Result(%empty_tuple.type, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %.d55: Core.Form = init_form %Result.dcb [concrete]
// CHECK:STDOUT:   %pattern_type.0bc: type = pattern_type %Result.dcb [concrete]
// CHECK:STDOUT:   %return.param_patt.5a3: %pattern_type.0bc = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.ca0: %pattern_type.0bc = return_slot_pattern %return.param_patt.5a3, %Result.dcb [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.9fb: type = tuple_type (%empty_tuple.type) [concrete]
// CHECK:STDOUT:   %tuple.type.b42: type = tuple_type (%Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Success.type.40d: type = fn_type @Result.Success, @Result(%empty_tuple.type, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Success.926: %Result.Success.type.40d = struct_value () [concrete]
// CHECK:STDOUT:   %Result.Failure.type.034: type = fn_type @Result.Failure, @Result(%empty_tuple.type, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Failure.30d: %Result.Failure.type.034 = struct_value () [concrete]
// CHECK:STDOUT:   %may_throw.cpp_overload_set.type: type = cpp_overload_set_type @may_throw.cpp_overload_set [concrete]
// CHECK:STDOUT:   %may_throw.cpp_overload_set.value: %may_throw.cpp_overload_set.type = cpp_overload_set_value @may_throw.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %ptr.6f9: type = ptr_type %ptr.00a [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %may_throw__carbon_catching_thunk.type: type = fn_type @may_throw__carbon_catching_thunk [concrete]
// CHECK:STDOUT:   %may_throw__carbon_catching_thunk: %may_throw__carbon_catching_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.036: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.2bc: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.802: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.c0a: %Int.as.EqWith.impl.Equal.type.802 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.9a0: <witness> = impl_witness imports.%EqWith.impl_witness_table.b09, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %EqWith.facet.552: %EqWith.type.2bc = facet_value %i32, (%EqWith.impl_witness.9a0) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ebc: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.552) [concrete]
// CHECK:STDOUT:   %.d01: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ebc, %EqWith.facet.552 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.973: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.42c: %Int.as.EqWith.impl.Equal.type.973 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.eb0: <specific function> = specific_function %Int.as.EqWith.impl.Equal.42c, @Int.as.EqWith.impl.Equal.1(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Result.Success.926, @Result.Success(%empty_tuple.type, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Failure.specific_fn.b17: <specific function> = specific_function %Result.Failure.30d, @Result.Failure(%empty_tuple.type, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.a33: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.ec5: %Result.as.Try.impl.FromBreak.type.a33 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.0b5: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.a20: %Result.as.Try.impl.Branch.type.0b5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Try.impl_witness.f3f: <witness> = impl_witness imports.%Try.impl_witness_table, @Result.as.Try.impl(%empty_tuple.type, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Try.facet.6e3: %Try.type = facet_value %Result.dcb, (%Try.impl_witness.f3f) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.77e: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.6e3) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.dd2: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.6e3) [concrete]
// CHECK:STDOUT:   %.22d: type = fn_type_with_self_type %Try.WithSelf.Branch.type.77e, %Try.facet.6e3 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.4bc: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%empty_tuple.type, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.ee1: %Result.as.Try.impl.Branch.type.4bc = struct_value () [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.954: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%empty_tuple.type, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.6ba: %Result.as.Try.impl.FromBreak.type.954 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.8d5: type = class_type @ControlFlow, @ControlFlow(%empty_tuple.type, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.specific_fn.646: <specific function> = specific_function %Result.as.Try.impl.Branch.ee1, @Result.as.Try.impl.Branch(%empty_tuple.type, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %.53b: type = custom_layout_type {size=8, align=8, .Continue@0: %tuple.type.9fb, .Break@0: %tuple.type.b42} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.1fe: type = struct_type {.discriminant: %u1, .payload: %.53b} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.87c: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %.90f: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.dd2, %Try.facet.6e3 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Result.as.Try.impl.FromBreak.6ba, @Result.as.Try.impl.FromBreak(%empty_tuple.type, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_18.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_18.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f89: %SubobjectDestroy.type = facet_value %empty_tuple.type, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.674: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.939: %Destroy.type = facet_value %empty_tuple.type, (%DestroyImpl.impl_witness.674, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_18.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4aa: %SubobjectDestroy.type = facet_value %Cpp.Exception, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.c9e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.4aa) [concrete]
// CHECK:STDOUT:   %Destroy.facet.f90: %Destroy.type = facet_value %Cpp.Exception, (%DestroyImpl.impl_witness.c9e, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_18.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.654: %SubobjectDestroy.type = facet_value %.53b, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.3f2: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.654) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c41: %Destroy.type = facet_value %.53b, (%DestroyImpl.impl_witness.3f2, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_18.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f9f: %SubobjectDestroy.type = facet_value %ControlFlow.8d5, (%custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.963: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f9f) [concrete]
// CHECK:STDOUT:   %Destroy.facet.b8d: %Destroy.type = facet_value %ControlFlow.8d5, (%DestroyImpl.impl_witness.963, %custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Result = %Core.Result
// CHECK:STDOUT:     .CppCompat = %CppCompat.f0dbf9.1
// CHECK:STDOUT:     .Try = %Core.Try
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Exception = constants.%Cpp.Exception
// CHECK:STDOUT:     .may_throw = %may_throw.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Result: %Result.type = import_ref Core//prelude/types/result, Result, loaded [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %Core.import_ref.5a4: @Result.%Result.Success.type (%Result.Success.type.1d4) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Success (constants.%Result.Success.4c8)]
// CHECK:STDOUT:   %Core.import_ref.c7f: @Result.%Result.Failure.type (%Result.Failure.type.5a0) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Failure (constants.%Result.Failure.0ba)]
// CHECK:STDOUT:   %Core.CppCompat: <namespace> = import_ref Core//prelude, CppCompat, loaded
// CHECK:STDOUT:   %CppCompat.f0dbf9.1: <namespace> = namespace %Core.CppCompat, [concrete] {
// CHECK:STDOUT:     .Exception = %Core.Exception
// CHECK:STDOUT:     .VoidBase = %Core.VoidBase
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Exception: type = import_ref Core//prelude/types/cpp/exception, Exception, loaded [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:   %may_throw.cpp_overload_set.value: %may_throw.cpp_overload_set.type = cpp_overload_set_value @may_throw.cpp_overload_set [concrete = constants.%may_throw.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.Try: type = import_ref Core//prelude/try, Try, loaded [concrete = constants.%Try.type]
// CHECK:STDOUT:   %Core.VoidBase: type = import_ref Core//prelude/types/cpp/void, VoidBase, loaded [concrete = constants.%Cpp.void]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %may_throw__carbon_catching_thunk.decl: %may_throw__carbon_catching_thunk.type = fn_decl @may_throw__carbon_catching_thunk [concrete = constants.%may_throw__carbon_catching_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.35a: @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.802) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.c0a)]
// CHECK:STDOUT:   %Core.import_ref.6f7 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.b09 = impl_witness_table (%Core.import_ref.35a, %Core.import_ref.6f7), @Int.as.EqWith.impl.add [concrete]
// CHECK:STDOUT:   %Core.import_ref.0b3 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.6e9 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f1b: @Result.as.Try.impl.%Result.as.Try.impl.Branch.type (%Result.as.Try.impl.Branch.type.0b5) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.Branch (constants.%Result.as.Try.impl.Branch.a20)]
// CHECK:STDOUT:   %Core.import_ref.98d: @Result.as.Try.impl.%Result.as.Try.impl.FromBreak.type (%Result.as.Try.impl.FromBreak.type.a33) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.FromBreak (constants.%Result.as.Try.impl.FromBreak.ec5)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.0b3, %Core.import_ref.6e9, %Core.import_ref.f1b, %Core.import_ref.98d), @Result.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.0bc = out_param_pattern [concrete = constants.%return.param_patt.5a3]
// CHECK:STDOUT:     %return.patt: %pattern_type.0bc = return_slot_pattern %return.param_patt, %Result.loc13 [concrete = constants.%return.patt.ca0]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc13: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Result.ref.loc13: %Result.type = name_ref Result, imports.%Core.Result [concrete = constants.%Result.generic]
// CHECK:STDOUT:     %.loc13_24: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:     %Cpp.ref.loc13: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Exception.ref.loc13: type = name_ref Exception, constants.%Cpp.Exception [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:     %.loc13_40.3: type = converted %.loc13_24, constants.%empty_tuple.type [concrete = constants.%empty_tuple.type]
// CHECK:STDOUT:     %Result.loc13: type = class_type @Result, @Result(constants.%empty_tuple.type, constants.%Cpp.Exception) [concrete = constants.%Result.dcb]
// CHECK:STDOUT:     %.loc13_40.4: Core.Form = init_form %Result.loc13 [concrete = constants.%.d55]
// CHECK:STDOUT:     %return.param: ref %Result.dcb = out_param call_param0
// CHECK:STDOUT:     %return: ref %Result.dcb = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G() -> out %return.param: %Result.dcb {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref.loc14: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %may_throw.ref: %may_throw.cpp_overload_set.type = name_ref may_throw, imports.%may_throw.cpp_overload_set.value [concrete = constants.%may_throw.cpp_overload_set.value]
// CHECK:STDOUT:   %Result.loc14: type = class_type @Result, @Result(constants.%empty_tuple.type, constants.%Cpp.Exception) [concrete = constants.%Result.dcb]
// CHECK:STDOUT:   %.loc14_17.1: ref %ptr.00a = temporary_storage
// CHECK:STDOUT:   %addr: %ptr.6f9 = addr_of %.loc14_17.1
// CHECK:STDOUT:   %may_throw__carbon_catching_thunk.call: init %i32 = call imports.%may_throw__carbon_catching_thunk.decl(%addr)
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc14_17.1: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc14_17.1: <bound method> = bound_method %int_0, %impl.elem0.loc14_17.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc14_17.1: <specific function> = specific_function %impl.elem0.loc14_17.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc14_17.2: <bound method> = bound_method %int_0, %specific_fn.loc14_17.1 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14_17: init %i32 = call %bound_method.loc14_17.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc14_17.2: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14_17 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc14_17.3: %i32 = converted %int_0, %.loc14_17.2 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %impl.elem0.loc14_17.2: %.d01 = impl_witness_access constants.%EqWith.impl_witness.9a0, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.42c]
// CHECK:STDOUT:   %bound_method.loc14_17.3: <bound method> = bound_method %may_throw__carbon_catching_thunk.call, %impl.elem0.loc14_17.2
// CHECK:STDOUT:   %specific_fn.loc14_17.2: <specific function> = specific_function %impl.elem0.loc14_17.2, @Int.as.EqWith.impl.Equal.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.eb0]
// CHECK:STDOUT:   %bound_method.loc14_17.4: <bound method> = bound_method %may_throw__carbon_catching_thunk.call, %specific_fn.loc14_17.2
// CHECK:STDOUT:   %.loc14_17.4: %i32 = value_of_initializer %may_throw__carbon_catching_thunk.call
// CHECK:STDOUT:   %.loc14_17.5: %i32 = converted %may_throw__carbon_catching_thunk.call, %.loc14_17.4
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc14_17.4(%.loc14_17.5, %.loc14_17.3)
// CHECK:STDOUT:   %.loc14_17.6: bool = value_of_initializer %Int.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc14_17.7: bool = converted %Int.as.EqWith.impl.Equal.call, %.loc14_17.6
// CHECK:STDOUT:   %.loc14_17.8: ref %Result.dcb = temporary_storage
// CHECK:STDOUT:   if %.loc14_17.7 br !.loc14_17.1 else br !.loc14_17.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_17.1:
// CHECK:STDOUT:   %empty_tuple.loc14_17: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc14_17.9: %Result.Success.type.40d = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%empty_tuple.type, constants.%Cpp.Exception) [concrete = constants.%Result.Success.926]
// CHECK:STDOUT:   %Success.ref.loc14: %Result.Success.type.40d = name_ref Success, %.loc14_17.9 [concrete = constants.%Result.Success.926]
// CHECK:STDOUT:   %Result.Success.specific_fn.loc14: <specific function> = specific_function %Success.ref.loc14, @Result.Success(constants.%empty_tuple.type, constants.%Cpp.Exception) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc14_17.10: ref %Result.dcb = splice_block %.loc14_17.8 {}
// CHECK:STDOUT:   %Result.Success.call.loc14: init %Result.dcb to %.loc14_17.10 = call %Result.Success.specific_fn.loc14(%empty_tuple.loc14_17)
// CHECK:STDOUT:   assign %.loc14_17.8, %Result.Success.call.loc14
// CHECK:STDOUT:   br !.loc14_17.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_17.2:
// CHECK:STDOUT:   %.loc14_17.11: %ptr.00a = acquire_value %.loc14_17.1
// CHECK:STDOUT:   %.loc14_17.12: %Cpp.Exception = as_compatible %.loc14_17.11
// CHECK:STDOUT:   %.loc14_17.13: %Cpp.Exception = converted %.loc14_17.11, %.loc14_17.12
// CHECK:STDOUT:   %.loc14_17.14: %Result.Failure.type.034 = specific_constant imports.%Core.import_ref.c7f, @Result(constants.%empty_tuple.type, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.30d]
// CHECK:STDOUT:   %Failure.ref: %Result.Failure.type.034 = name_ref Failure, %.loc14_17.14 [concrete = constants.%Result.Failure.30d]
// CHECK:STDOUT:   %Result.Failure.specific_fn: <specific function> = specific_function %Failure.ref, @Result.Failure(constants.%empty_tuple.type, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.specific_fn.b17]
// CHECK:STDOUT:   %.loc14_17.15: ref %Result.dcb = splice_block %.loc14_17.8 {}
// CHECK:STDOUT:   %Result.Failure.call: init %Result.dcb to %.loc14_17.15 = call %Result.Failure.specific_fn(%.loc14_17.13)
// CHECK:STDOUT:   assign %.loc14_17.8, %Result.Failure.call
// CHECK:STDOUT:   br !.loc14_17.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_17.3:
// CHECK:STDOUT:   %.loc14_17.16: %Result.dcb = acquire_value %.loc14_17.8
// CHECK:STDOUT:   %impl.elem2: %.22d = impl_witness_access constants.%Try.impl_witness.f3f, element2 [concrete = constants.%Result.as.Try.impl.Branch.ee1]
// CHECK:STDOUT:   %bound_method.loc14_18.1: <bound method> = bound_method %.loc14_17.16, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc14_18.1: <specific function> = specific_function %impl.elem2, @Result.as.Try.impl.Branch(constants.%empty_tuple.type, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.646]
// CHECK:STDOUT:   %bound_method.loc14_18.2: <bound method> = bound_method %.loc14_17.16, %specific_fn.loc14_18.1
// CHECK:STDOUT:   %.loc14_18.1: ref %ControlFlow.8d5 = temporary_storage
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.call: init %ControlFlow.8d5 to %.loc14_18.1 = call %bound_method.loc14_18.2(%.loc14_17.16)
// CHECK:STDOUT:   %.loc14_18.2: ref %ControlFlow.8d5 = temporary %.loc14_18.1, %Result.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc14_18.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc14_18.3: <bound method> = bound_method %int_1, %impl.elem0.loc14_18.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc14_18.2: <specific function> = specific_function %impl.elem0.loc14_18.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc14_18.4: <bound method> = bound_method %int_1, %specific_fn.loc14_18.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14_18: init %u1 = call %bound_method.loc14_18.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc14_18.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14_18 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc14_18.4: %u1 = converted %int_1, %.loc14_18.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc14_18.5: ref %u1 = class_element_access %.loc14_18.2, element0
// CHECK:STDOUT:   %impl.elem0.loc14_18.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc14_18.5: <bound method> = bound_method %.loc14_18.4, %impl.elem0.loc14_18.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc14_18.3: <specific function> = specific_function %impl.elem0.loc14_18.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc14_18.6: <bound method> = bound_method %.loc14_18.4, %specific_fn.loc14_18.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc14_18.6: %u1 = acquire_value %.loc14_18.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc14_18.6(%.loc14_18.4, %.loc14_18.6)
// CHECK:STDOUT:   %.loc14_18.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc14_18.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc14_18.7
// CHECK:STDOUT:   if %.loc14_18.8 br !.loc14_18.1 else br !.loc14_18.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_18.1:
// CHECK:STDOUT:   %.loc14_18.9: ref %.53b = class_element_access %.loc14_18.2, element1
// CHECK:STDOUT:   %.loc14_18.10: ref %tuple.type.b42 = class_element_access %.loc14_18.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc14_18.1: ref %Cpp.Exception = tuple_access %.loc14_18.10, element0
// CHECK:STDOUT:   %.loc14_18.11: %Cpp.Exception = acquire_value %tuple.elem0.loc14_18.1
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Result.dcb, (constants.%Try.impl_witness.f3f) [concrete = constants.%Try.facet.6e3]
// CHECK:STDOUT:   %.loc14_18.12: %Try.type = converted constants.%Result.dcb, %Try.facet [concrete = constants.%Try.facet.6e3]
// CHECK:STDOUT:   %impl.elem3: %.90f = impl_witness_access constants.%Try.impl_witness.f3f, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.6ba]
// CHECK:STDOUT:   %specific_fn.loc14_18.4: <specific function> = specific_function %impl.elem3, @Result.as.Try.impl.FromBreak(constants.%empty_tuple.type, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc13_40.1: ref %Result.dcb = splice_block %return.param {}
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.call: init %Result.dcb to %.loc13_40.1 = call %specific_fn.loc14_18.4(%.loc14_18.11)
// CHECK:STDOUT:   %Destroy.facet.loc14_18.1: %Destroy.type = facet_value constants.%ControlFlow.8d5, (constants.%DestroyImpl.impl_witness.963, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.b8d]
// CHECK:STDOUT:   %.loc14_18.13: %Destroy.type = converted constants.%ControlFlow.8d5, %Destroy.facet.loc14_18.1 [concrete = constants.%Destroy.facet.b8d]
// CHECK:STDOUT:   %Destroy.facet.loc14_18.2: %Destroy.type = facet_value constants.%ControlFlow.8d5, (constants.%DestroyImpl.impl_witness.963, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.b8d]
// CHECK:STDOUT:   %.loc14_18.14: %Destroy.type = converted constants.%ControlFlow.8d5, %Destroy.facet.loc14_18.2 [concrete = constants.%Destroy.facet.b8d]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_18.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc14_18.2)
// CHECK:STDOUT:   return %Result.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_18.2:
// CHECK:STDOUT:   %.loc14_18.15: ref %.53b = class_element_access %.loc14_18.2, element1
// CHECK:STDOUT:   %.loc14_18.16: ref %tuple.type.9fb = class_element_access %.loc14_18.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc14_18.2: ref %empty_tuple.type = tuple_access %.loc14_18.16, element0
// CHECK:STDOUT:   %empty_tuple.loc14_18: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc14_18.17: %empty_tuple.type = converted %tuple.elem0.loc14_18.2, %empty_tuple.loc14_18 [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Destroy.facet.loc14_18.3: %Destroy.type = facet_value constants.%ControlFlow.8d5, (constants.%DestroyImpl.impl_witness.963, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.b8d]
// CHECK:STDOUT:   %.loc14_18.18: %Destroy.type = converted constants.%ControlFlow.8d5, %Destroy.facet.loc14_18.3 [concrete = constants.%Destroy.facet.b8d]
// CHECK:STDOUT:   %Destroy.facet.loc14_18.4: %Destroy.type = facet_value constants.%ControlFlow.8d5, (constants.%DestroyImpl.impl_witness.963, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.b8d]
// CHECK:STDOUT:   %.loc14_18.19: %Destroy.type = converted constants.%ControlFlow.8d5, %Destroy.facet.loc14_18.4 [concrete = constants.%Destroy.facet.b8d]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_18.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc14_18.2)
// CHECK:STDOUT:   %Core.ref.loc15: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Result.ref.loc15: %Result.type = name_ref Result, imports.%Core.Result [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %.loc15_23: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Cpp.ref.loc15: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Exception.ref.loc15: type = name_ref Exception, constants.%Cpp.Exception [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:   %.loc15_39: type = converted %.loc15_23, constants.%empty_tuple.type [concrete = constants.%empty_tuple.type]
// CHECK:STDOUT:   %Result.loc15: type = class_type @Result, @Result(constants.%empty_tuple.type, constants.%Cpp.Exception) [concrete = constants.%Result.dcb]
// CHECK:STDOUT:   %.loc15_40: %Result.Success.type.40d = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%empty_tuple.type, constants.%Cpp.Exception) [concrete = constants.%Result.Success.926]
// CHECK:STDOUT:   %Success.ref.loc15: %Result.Success.type.40d = name_ref Success, %.loc15_40 [concrete = constants.%Result.Success.926]
// CHECK:STDOUT:   %.loc15_50.1: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Result.Success.specific_fn.loc15: <specific function> = specific_function %Success.ref.loc15, @Result.Success(constants.%empty_tuple.type, constants.%Cpp.Exception) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc13_40.2: ref %Result.dcb = splice_block %return.param {}
// CHECK:STDOUT:   %empty_tuple.loc15: %empty_tuple.type = tuple_value () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc15_50.2: %empty_tuple.type = converted %.loc15_50.1, %empty_tuple.loc15 [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %Result.Success.call.loc15: init %Result.dcb to %.loc13_40.2 = call %Result.Success.specific_fn.loc15(%.loc15_50.2)
// CHECK:STDOUT:   return %Result.Success.call.loc15 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_18.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_18.2(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_18.3(%self.param: ref %tuple.type.9fb) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %empty_tuple.type = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc14_18.1: %Destroy.type = facet_value constants.%empty_tuple.type, (constants.%DestroyImpl.impl_witness.674, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.939]
// CHECK:STDOUT:   %.loc14_18.1: %Destroy.type = converted constants.%empty_tuple.type, %Destroy.facet.loc14_18.1 [concrete = constants.%Destroy.facet.939]
// CHECK:STDOUT:   %Destroy.facet.loc14_18.2: %Destroy.type = facet_value constants.%empty_tuple.type, (constants.%DestroyImpl.impl_witness.674, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.939]
// CHECK:STDOUT:   %.loc14_18.2: %Destroy.type = converted constants.%empty_tuple.type, %Destroy.facet.loc14_18.2 [concrete = constants.%Destroy.facet.939]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_18.4(%self.param: ref %Cpp.Exception) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_18.5(%self.param: ref %tuple.type.b42) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %Cpp.Exception = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc14_18.1: %Destroy.type = facet_value constants.%Cpp.Exception, (constants.%DestroyImpl.impl_witness.c9e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %.loc14_18.1: %Destroy.type = converted constants.%Cpp.Exception, %Destroy.facet.loc14_18.1 [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %Destroy.facet.loc14_18.2: %Destroy.type = facet_value constants.%Cpp.Exception, (constants.%DestroyImpl.impl_witness.c9e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %.loc14_18.2: %Destroy.type = converted constants.%Cpp.Exception, %Destroy.facet.loc14_18.2 [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_18.6(%self.param: ref %.53b) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_18.7(%self.param: ref %struct_type.discriminant.payload.1fe) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc14_18.1: ref %.53b = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc14_18.1: %Destroy.type = facet_value constants.%.53b, (constants.%DestroyImpl.impl_witness.3f2, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.c41]
// CHECK:STDOUT:   %.loc14_18.2: %Destroy.type = converted constants.%.53b, %Destroy.facet.loc14_18.1 [concrete = constants.%Destroy.facet.c41]
// CHECK:STDOUT:   %Destroy.facet.loc14_18.2: %Destroy.type = facet_value constants.%.53b, (constants.%DestroyImpl.impl_witness.3f2, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.c41]
// CHECK:STDOUT:   %.loc14_18.3: %Destroy.type = converted constants.%.53b, %Destroy.facet.loc14_18.2 [concrete = constants.%Destroy.facet.c41]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_18.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc14_18.1)
// CHECK:STDOUT:   %.loc14_18.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc14_18.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc14_18.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc14_18.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc14_18.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc14_18.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc14_18.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_18.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc14_18.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_18.8(%self.param: ref %ControlFlow.8d5) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nested_argument.carbon = $nested_argument
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Result.type: type = parameterized_class_name_type @Result [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Result.generic: %Result.type = struct_value () [concrete]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Result.Failure.type.5a0: type = fn_type @Result.Failure, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Failure.0ba: %Result.Failure.type.5a0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.Success.type.1d4: type = fn_type @Result.Success, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Success.4c8: %Result.Success.type.1d4 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Cpp.Exception: type = class_type @Exception [concrete]
// CHECK:STDOUT:   %Cpp.void: type = class_type @VoidBase [concrete]
// CHECK:STDOUT:   %ptr.00a: type = ptr_type %Cpp.void [concrete]
// CHECK:STDOUT:   %Result.a3c: type = class_type @Result, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %.aa62: Core.Form = init_form %Result.a3c [concrete]
// CHECK:STDOUT:   %pattern_type.941: type = pattern_type %Result.a3c [concrete]
// CHECK:STDOUT:   %return.param_patt.ec5: %pattern_type.941 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.303: %pattern_type.941 = return_slot_pattern %return.param_patt.ec5, %Result.a3c [concrete]
// CHECK:STDOUT:   %H.type: type = fn_type @H [concrete]
// CHECK:STDOUT:   %H: %H.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %tuple.type.b42: type = tuple_type (%Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Success.type.7f0: type = fn_type @Result.Success, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Success.876: %Result.Success.type.7f0 = struct_value () [concrete]
// CHECK:STDOUT:   %Result.Failure.type.db9: type = fn_type @Result.Failure, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Failure.e9d: %Result.Failure.type.db9 = struct_value () [concrete]
// CHECK:STDOUT:   %f.cpp_overload_set.type: type = cpp_overload_set_type @f.cpp_overload_set [concrete]
// CHECK:STDOUT:   %f.cpp_overload_set.value: %f.cpp_overload_set.type = cpp_overload_set_value @f.cpp_overload_set [concrete]
// CHECK:STDOUT:   %g.cpp_overload_set.type: type = cpp_overload_set_type @g.cpp_overload_set [concrete]
// CHECK:STDOUT:   %g.cpp_overload_set.value: %g.cpp_overload_set.type = cpp_overload_set_value @g.cpp_overload_set [concrete]
// CHECK:STDOUT:   %g__carbon_thunk.type: type = fn_type @g__carbon_thunk [concrete]
// CHECK:STDOUT:   %g__carbon_thunk: %g__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %ptr.6f9: type = ptr_type %ptr.00a [concrete]
// CHECK:STDOUT:   %f__carbon_catching_thunk.type: type = fn_type @f__carbon_catching_thunk [concrete]
// CHECK:STDOUT:   %f__carbon_catching_thunk: %f__carbon_catching_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.036: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.2bc: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.802: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.c0a: %Int.as.EqWith.impl.Equal.type.802 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.9a0: <witness> = impl_witness imports.%EqWith.impl_witness_table.b09, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %EqWith.facet.552: %EqWith.type.2bc = facet_value %i32, (%EqWith.impl_witness.9a0) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ebc: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.552) [concrete]
// CHECK:STDOUT:   %.d01: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ebc, %EqWith.facet.552 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.973: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.42c: %Int.as.EqWith.impl.Equal.type.973 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.eb0: <specific function> = specific_function %Int.as.EqWith.impl.Equal.42c, @Int.as.EqWith.impl.Equal.1(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Result.Success.876, @Result.Success(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Failure.specific_fn.956: <specific function> = specific_function %Result.Failure.e9d, @Result.Failure(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.a33: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.ec5: %Result.as.Try.impl.FromBreak.type.a33 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.0b5: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.a20: %Result.as.Try.impl.Branch.type.0b5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Try.impl_witness.120: <witness> = impl_witness imports.%Try.impl_witness_table, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Try.facet.569: %Try.type = facet_value %Result.a3c, (%Try.impl_witness.120) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.10c: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.569) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.1d2: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.569) [concrete]
// CHECK:STDOUT:   %.0b9: type = fn_type_with_self_type %Try.WithSelf.Branch.type.10c, %Try.facet.569 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.783: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.ac7: %Result.as.Try.impl.Branch.type.783 = struct_value () [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.6e9: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.763: %Result.as.Try.impl.FromBreak.type.6e9 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.9be: type = class_type @ControlFlow, @ControlFlow(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.specific_fn.398: <specific function> = specific_function %Result.as.Try.impl.Branch.ac7, @Result.as.Try.impl.Branch(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %.3dd: type = custom_layout_type {size=8, align=8, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.b42} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.f0d: type = struct_type {.discriminant: %u1, .payload: %.3dd} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.87c: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %.2e1: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.1d2, %Try.facet.569 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Result.as.Try.impl.FromBreak.763, @Result.as.Try.impl.FromBreak(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_64.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_64.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_64.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4aa: %SubobjectDestroy.type = facet_value %Cpp.Exception, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.c9e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.4aa) [concrete]
// CHECK:STDOUT:   %Destroy.facet.f90: %Destroy.type = facet_value %Cpp.Exception, (%DestroyImpl.impl_witness.c9e, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_64.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.dfd: %SubobjectDestroy.type = facet_value %.3dd, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.56d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.dfd) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7fd: %Destroy.type = facet_value %.3dd, (%DestroyImpl.impl_witness.56d, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_64.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.dc6: %SubobjectDestroy.type = facet_value %ControlFlow.9be, (%custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.3b5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.dc6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.4d2: %Destroy.type = facet_value %ControlFlow.9be, (%DestroyImpl.impl_witness.3b5, %custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Result = %Core.Result
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .CppCompat = %CppCompat.f0dbf9.1
// CHECK:STDOUT:     .Try = %Core.Try
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Exception = constants.%Cpp.Exception
// CHECK:STDOUT:     .f = %f.cpp_overload_set.value
// CHECK:STDOUT:     .g = %g.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Result: %Result.type = import_ref Core//prelude/types/result, Result, loaded [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %Core.import_ref.5a4: @Result.%Result.Success.type (%Result.Success.type.1d4) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Success (constants.%Result.Success.4c8)]
// CHECK:STDOUT:   %Core.import_ref.c7f: @Result.%Result.Failure.type (%Result.Failure.type.5a0) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Failure (constants.%Result.Failure.0ba)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.CppCompat: <namespace> = import_ref Core//prelude, CppCompat, loaded
// CHECK:STDOUT:   %CppCompat.f0dbf9.1: <namespace> = namespace %Core.CppCompat, [concrete] {
// CHECK:STDOUT:     .Exception = %Core.Exception
// CHECK:STDOUT:     .VoidBase = %Core.VoidBase
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Exception: type = import_ref Core//prelude/types/cpp/exception, Exception, loaded [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:   %f.cpp_overload_set.value: %f.cpp_overload_set.type = cpp_overload_set_value @f.cpp_overload_set [concrete = constants.%f.cpp_overload_set.value]
// CHECK:STDOUT:   %g.cpp_overload_set.value: %g.cpp_overload_set.type = cpp_overload_set_value @g.cpp_overload_set [concrete = constants.%g.cpp_overload_set.value]
// CHECK:STDOUT:   %g__carbon_thunk.decl: %g__carbon_thunk.type = fn_decl @g__carbon_thunk [concrete = constants.%g__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Try: type = import_ref Core//prelude/try, Try, loaded [concrete = constants.%Try.type]
// CHECK:STDOUT:   %Core.VoidBase: type = import_ref Core//prelude/types/cpp/void, VoidBase, loaded [concrete = constants.%Cpp.void]
// CHECK:STDOUT:   %f__carbon_catching_thunk.decl: %f__carbon_catching_thunk.type = fn_decl @f__carbon_catching_thunk [concrete = constants.%f__carbon_catching_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.35a: @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.802) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.c0a)]
// CHECK:STDOUT:   %Core.import_ref.6f7 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.b09 = impl_witness_table (%Core.import_ref.35a, %Core.import_ref.6f7), @Int.as.EqWith.impl.add [concrete]
// CHECK:STDOUT:   %Core.import_ref.0b3 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.6e9 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f1b: @Result.as.Try.impl.%Result.as.Try.impl.Branch.type (%Result.as.Try.impl.Branch.type.0b5) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.Branch (constants.%Result.as.Try.impl.Branch.a20)]
// CHECK:STDOUT:   %Core.import_ref.98d: @Result.as.Try.impl.%Result.as.Try.impl.FromBreak.type (%Result.as.Try.impl.FromBreak.type.a33) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.FromBreak (constants.%Result.as.Try.impl.FromBreak.ec5)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.0b3, %Core.import_ref.6e9, %Core.import_ref.f1b, %Core.import_ref.98d), @Result.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %H.decl: %H.type = fn_decl @H [concrete = constants.%H] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.941 = out_param_pattern [concrete = constants.%return.param_patt.ec5]
// CHECK:STDOUT:     %return.patt: %pattern_type.941 = return_slot_pattern %return.param_patt, %Result.loc15 [concrete = constants.%return.patt.303]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc15: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Result.ref.loc15: %Result.type = name_ref Result, imports.%Core.Result [concrete = constants.%Result.generic]
// CHECK:STDOUT:     %i32.loc15: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Cpp.ref.loc15: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Exception.ref.loc15: type = name_ref Exception, constants.%Cpp.Exception [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:     %Result.loc15: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:     %.loc15_41.3: Core.Form = init_form %Result.loc15 [concrete = constants.%.aa62]
// CHECK:STDOUT:     %return.param: ref %Result.a3c = out_param call_param0
// CHECK:STDOUT:     %return: ref %Result.a3c = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @H() -> out %return.param: %Result.a3c {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Core.ref.loc16: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Result.ref.loc16: %Result.type = name_ref Result, imports.%Core.Result [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %i32.loc16: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Cpp.ref.loc16_27: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Exception.ref.loc16: type = name_ref Exception, constants.%Cpp.Exception [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:   %Result.loc16_40: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:   %.loc16_41: %Result.Success.type.7f0 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Success.ref.loc16_41: %Result.Success.type.7f0 = name_ref Success, %.loc16_41 [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Cpp.ref.loc16_50: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %f.ref: %f.cpp_overload_set.type = name_ref f, imports.%f.cpp_overload_set.value [concrete = constants.%f.cpp_overload_set.value]
// CHECK:STDOUT:   %Cpp.ref.loc16_56: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %g.ref: %g.cpp_overload_set.type = name_ref g, imports.%g.cpp_overload_set.value [concrete = constants.%g.cpp_overload_set.value]
// CHECK:STDOUT:   %g__carbon_thunk.call: init %i32 = call imports.%g__carbon_thunk.decl()
// CHECK:STDOUT:   %.loc16_62.1: %i32 = value_of_initializer %g__carbon_thunk.call
// CHECK:STDOUT:   %.loc16_62.2: %i32 = converted %g__carbon_thunk.call, %.loc16_62.1
// CHECK:STDOUT:   %Result.loc16_63: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:   %.loc16_63.1: ref %i32 = temporary_storage
// CHECK:STDOUT:   %addr.loc16_63.1: %ptr.a17 = addr_of %.loc16_63.1
// CHECK:STDOUT:   %.loc16_63.2: ref %ptr.00a = temporary_storage
// CHECK:STDOUT:   %addr.loc16_63.2: %ptr.6f9 = addr_of %.loc16_63.2
// CHECK:STDOUT:   %f__carbon_catching_thunk.call: init %i32 = call imports.%f__carbon_catching_thunk.decl(%.loc16_62.2, %addr.loc16_63.1, %addr.loc16_63.2)
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc16_63.1: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc16_63.1: <bound method> = bound_method %int_0, %impl.elem0.loc16_63.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc16_63.1: <specific function> = specific_function %impl.elem0.loc16_63.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc16_63.2: <bound method> = bound_method %int_0, %specific_fn.loc16_63.1 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_63: init %i32 = call %bound_method.loc16_63.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc16_63.3: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_63 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc16_63.4: %i32 = converted %int_0, %.loc16_63.3 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %impl.elem0.loc16_63.2: %.d01 = impl_witness_access constants.%EqWith.impl_witness.9a0, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.42c]
// CHECK:STDOUT:   %bound_method.loc16_63.3: <bound method> = bound_method %f__carbon_catching_thunk.call, %impl.elem0.loc16_63.2
// CHECK:STDOUT:   %specific_fn.loc16_63.2: <specific function> = specific_function %impl.elem0.loc16_63.2, @Int.as.EqWith.impl.Equal.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.eb0]
// CHECK:STDOUT:   %bound_method.loc16_63.4: <bound method> = bound_method %f__carbon_catching_thunk.call, %specific_fn.loc16_63.2
// CHECK:STDOUT:   %.loc16_63.5: %i32 = value_of_initializer %f__carbon_catching_thunk.call
// CHECK:STDOUT:   %.loc16_63.6: %i32 = converted %f__carbon_catching_thunk.call, %.loc16_63.5
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc16_63.4(%.loc16_63.6, %.loc16_63.4)
// CHECK:STDOUT:   %.loc16_63.7: bool = value_of_initializer %Int.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc16_63.8: bool = converted %Int.as.EqWith.impl.Equal.call, %.loc16_63.7
// CHECK:STDOUT:   %.loc16_63.9: ref %Result.a3c = temporary_storage
// CHECK:STDOUT:   if %.loc16_63.8 br !.loc16_63.1 else br !.loc16_63.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc16_63.1:
// CHECK:STDOUT:   %.loc16_63.10: %i32 = acquire_value %.loc16_63.1
// CHECK:STDOUT:   %.loc16_63.11: %Result.Success.type.7f0 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Success.ref.loc16_63: %Result.Success.type.7f0 = name_ref Success, %.loc16_63.11 [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Result.Success.specific_fn.loc16_63: <specific function> = specific_function %Success.ref.loc16_63, @Result.Success(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc16_63.12: ref %Result.a3c = splice_block %.loc16_63.9 {}
// CHECK:STDOUT:   %Result.Success.call.loc16_63: init %Result.a3c to %.loc16_63.12 = call %Result.Success.specific_fn.loc16_63(%.loc16_63.10)
// CHECK:STDOUT:   assign %.loc16_63.9, %Result.Success.call.loc16_63
// CHECK:STDOUT:   br !.loc16_63.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc16_63.2:
// CHECK:STDOUT:   %.loc16_63.13: %ptr.00a = acquire_value %.loc16_63.2
// CHECK:STDOUT:   %.loc16_63.14: %Cpp.Exception = as_compatible %.loc16_63.13
// CHECK:STDOUT:   %.loc16_63.15: %Cpp.Exception = converted %.loc16_63.13, %.loc16_63.14
// CHECK:STDOUT:   %.loc16_63.16: %Result.Failure.type.db9 = specific_constant imports.%Core.import_ref.c7f, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.e9d]
// CHECK:STDOUT:   %Failure.ref: %Result.Failure.type.db9 = name_ref Failure, %.loc16_63.16 [concrete = constants.%Result.Failure.e9d]
// CHECK:STDOUT:   %Result.Failure.specific_fn: <specific function> = specific_function %Failure.ref, @Result.Failure(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.specific_fn.956]
// CHECK:STDOUT:   %.loc16_63.17: ref %Result.a3c = splice_block %.loc16_63.9 {}
// CHECK:STDOUT:   %Result.Failure.call: init %Result.a3c to %.loc16_63.17 = call %Result.Failure.specific_fn(%.loc16_63.15)
// CHECK:STDOUT:   assign %.loc16_63.9, %Result.Failure.call
// CHECK:STDOUT:   br !.loc16_63.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc16_63.3:
// CHECK:STDOUT:   %.loc16_63.18: %Result.a3c = acquire_value %.loc16_63.9
// CHECK:STDOUT:   %impl.elem2: %.0b9 = impl_witness_access constants.%Try.impl_witness.120, element2 [concrete = constants.%Result.as.Try.impl.Branch.ac7]
// CHECK:STDOUT:   %bound_method.loc16_64.1: <bound method> = bound_method %.loc16_63.18, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc16_64.1: <specific function> = specific_function %impl.elem2, @Result.as.Try.impl.Branch(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.398]
// CHECK:STDOUT:   %bound_method.loc16_64.2: <bound method> = bound_method %.loc16_63.18, %specific_fn.loc16_64.1
// CHECK:STDOUT:   %.loc16_64.1: ref %ControlFlow.9be = temporary_storage
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.call: init %ControlFlow.9be to %.loc16_64.1 = call %bound_method.loc16_64.2(%.loc16_63.18)
// CHECK:STDOUT:   %.loc16_64.2: ref %ControlFlow.9be = temporary %.loc16_64.1, %Result.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc16_64.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc16_64.3: <bound method> = bound_method %int_1, %impl.elem0.loc16_64.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc16_64.2: <specific function> = specific_function %impl.elem0.loc16_64.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc16_64.4: <bound method> = bound_method %int_1, %specific_fn.loc16_64.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_64: init %u1 = call %bound_method.loc16_64.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_64.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_64 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_64.4: %u1 = converted %int_1, %.loc16_64.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_64.5: ref %u1 = class_element_access %.loc16_64.2, element0
// CHECK:STDOUT:   %impl.elem0.loc16_64.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc16_64.5: <bound method> = bound_method %.loc16_64.4, %impl.elem0.loc16_64.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc16_64.3: <specific function> = specific_function %impl.elem0.loc16_64.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc16_64.6: <bound method> = bound_method %.loc16_64.4, %specific_fn.loc16_64.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc16_64.6: %u1 = acquire_value %.loc16_64.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc16_64.6(%.loc16_64.4, %.loc16_64.6)
// CHECK:STDOUT:   %.loc16_64.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc16_64.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc16_64.7
// CHECK:STDOUT:   if %.loc16_64.8 br !.loc16_64.1 else br !.loc16_64.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc16_64.1:
// CHECK:STDOUT:   %.loc16_64.9: ref %.3dd = class_element_access %.loc16_64.2, element1
// CHECK:STDOUT:   %.loc16_64.10: ref %tuple.type.b42 = class_element_access %.loc16_64.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc16_64.1: ref %Cpp.Exception = tuple_access %.loc16_64.10, element0
// CHECK:STDOUT:   %.loc16_64.11: %Cpp.Exception = acquire_value %tuple.elem0.loc16_64.1
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Result.a3c, (constants.%Try.impl_witness.120) [concrete = constants.%Try.facet.569]
// CHECK:STDOUT:   %.loc16_64.12: %Try.type = converted constants.%Result.a3c, %Try.facet [concrete = constants.%Try.facet.569]
// CHECK:STDOUT:   %impl.elem3: %.2e1 = impl_witness_access constants.%Try.impl_witness.120, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.763]
// CHECK:STDOUT:   %specific_fn.loc16_64.4: <specific function> = specific_function %impl.elem3, @Result.as.Try.impl.FromBreak(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc15_41.1: ref %Result.a3c = splice_block %return.param {}
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.call: init %Result.a3c to %.loc15_41.1 = call %specific_fn.loc16_64.4(%.loc16_64.11)
// CHECK:STDOUT:   %Destroy.facet.loc16_64.1: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc16_64.13: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc16_64.1 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %Destroy.facet.loc16_64.2: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc16_64.14: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc16_64.2 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_64.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc16_64.2)
// CHECK:STDOUT:   return %Result.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc16_64.2:
// CHECK:STDOUT:   %.loc16_64.15: ref %.3dd = class_element_access %.loc16_64.2, element1
// CHECK:STDOUT:   %.loc16_64.16: ref %tuple.type.294 = class_element_access %.loc16_64.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc16_64.2: ref %i32 = tuple_access %.loc16_64.16, element0
// CHECK:STDOUT:   %.loc16_64.17: %i32 = acquire_value %tuple.elem0.loc16_64.2
// CHECK:STDOUT:   %Result.Success.specific_fn.loc16_41: <specific function> = specific_function %Success.ref.loc16_41, @Result.Success(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc15_41.2: ref %Result.a3c = splice_block %return.param {}
// CHECK:STDOUT:   %Result.Success.call.loc16_65: init %Result.a3c to %.loc15_41.2 = call %Result.Success.specific_fn.loc16_41(%.loc16_64.17)
// CHECK:STDOUT:   %Destroy.facet.loc16_64.3: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc16_64.18: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc16_64.3 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %Destroy.facet.loc16_64.4: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc16_64.19: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc16_64.4 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_64.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc16_64.2)
// CHECK:STDOUT:   return %Result.Success.call.loc16_65 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_64.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_64.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_64.3(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc16_64.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc16_64.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc16_64.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc16_64.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc16_64.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc16_64.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_64.4(%self.param: ref %Cpp.Exception) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_64.5(%self.param: ref %tuple.type.b42) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %Cpp.Exception = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc16_64.1: %Destroy.type = facet_value constants.%Cpp.Exception, (constants.%DestroyImpl.impl_witness.c9e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %.loc16_64.1: %Destroy.type = converted constants.%Cpp.Exception, %Destroy.facet.loc16_64.1 [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %Destroy.facet.loc16_64.2: %Destroy.type = facet_value constants.%Cpp.Exception, (constants.%DestroyImpl.impl_witness.c9e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %.loc16_64.2: %Destroy.type = converted constants.%Cpp.Exception, %Destroy.facet.loc16_64.2 [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_64.6(%self.param: ref %.3dd) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_64.7(%self.param: ref %struct_type.discriminant.payload.f0d) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc16_64.1: ref %.3dd = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc16_64.1: %Destroy.type = facet_value constants.%.3dd, (constants.%DestroyImpl.impl_witness.56d, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   %.loc16_64.2: %Destroy.type = converted constants.%.3dd, %Destroy.facet.loc16_64.1 [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   %Destroy.facet.loc16_64.2: %Destroy.type = facet_value constants.%.3dd, (constants.%DestroyImpl.impl_witness.56d, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   %.loc16_64.3: %Destroy.type = converted constants.%.3dd, %Destroy.facet.loc16_64.2 [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_64.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc16_64.1)
// CHECK:STDOUT:   %.loc16_64.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc16_64.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc16_64.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc16_64.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc16_64.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc16_64.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc16_64.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_64.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc16_64.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_64.8(%self.param: ref %ControlFlow.9be) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- same_callee_both_ways.carbon = $same_callee_both_ways
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Result.type: type = parameterized_class_name_type @Result [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Result.generic: %Result.type = struct_value () [concrete]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Result.Failure.type.5a0: type = fn_type @Result.Failure, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Failure.0ba: %Result.Failure.type.5a0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.Success.type.1d4: type = fn_type @Result.Success, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Success.4c8: %Result.Success.type.1d4 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Cpp.Exception: type = class_type @Exception [concrete]
// CHECK:STDOUT:   %Cpp.void: type = class_type @VoidBase [concrete]
// CHECK:STDOUT:   %ptr.00a: type = ptr_type %Cpp.void [concrete]
// CHECK:STDOUT:   %Result.a3c: type = class_type @Result, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %.aa62: Core.Form = init_form %Result.a3c [concrete]
// CHECK:STDOUT:   %pattern_type.941: type = pattern_type %Result.a3c [concrete]
// CHECK:STDOUT:   %return.param_patt.ec5: %pattern_type.941 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.303: %pattern_type.941 = return_slot_pattern %return.param_patt.ec5, %Result.a3c [concrete]
// CHECK:STDOUT:   %Both.type: type = fn_type @Both [concrete]
// CHECK:STDOUT:   %Both: %Both.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %tuple.type.b42: type = tuple_type (%Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Success.type.7f0: type = fn_type @Result.Success, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Success.876: %Result.Success.type.7f0 = struct_value () [concrete]
// CHECK:STDOUT:   %Result.Failure.type.db9: type = fn_type @Result.Failure, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Failure.e9d: %Result.Failure.type.db9 = struct_value () [concrete]
// CHECK:STDOUT:   %plain.patt: %pattern_type.d94 = ref_binding_pattern plain [concrete]
// CHECK:STDOUT:   %plain.var_patt: %pattern_type.d94 = var_pattern %plain.patt [concrete]
// CHECK:STDOUT:   %may_throw_int.cpp_overload_set.type: type = cpp_overload_set_type @may_throw_int.cpp_overload_set [concrete]
// CHECK:STDOUT:   %may_throw_int.cpp_overload_set.value: %may_throw_int.cpp_overload_set.type = cpp_overload_set_value @may_throw_int.cpp_overload_set [concrete]
// CHECK:STDOUT:   %may_throw_int__carbon_thunk.type: type = fn_type @may_throw_int__carbon_thunk [concrete]
// CHECK:STDOUT:   %may_throw_int__carbon_thunk: %may_throw_int__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %caught.patt: %pattern_type.d94 = ref_binding_pattern caught [concrete]
// CHECK:STDOUT:   %caught.var_patt: %pattern_type.d94 = var_pattern %caught.patt [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %ptr.6f9: type = ptr_type %ptr.00a [concrete]
// CHECK:STDOUT:   %may_throw_int__carbon_catching_thunk.type: type = fn_type @may_throw_int__carbon_catching_thunk [concrete]
// CHECK:STDOUT:   %may_throw_int__carbon_catching_thunk: %may_throw_int__carbon_catching_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.036: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.2bc: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.802: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.c0a: %Int.as.EqWith.impl.Equal.type.802 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.9a0: <witness> = impl_witness imports.%EqWith.impl_witness_table.b09, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %EqWith.facet.552: %EqWith.type.2bc = facet_value %i32, (%EqWith.impl_witness.9a0) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ebc: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.552) [concrete]
// CHECK:STDOUT:   %.d01: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ebc, %EqWith.facet.552 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.973: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.42c: %Int.as.EqWith.impl.Equal.type.973 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.eb0: <specific function> = specific_function %Int.as.EqWith.impl.Equal.42c, @Int.as.EqWith.impl.Equal.1(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Result.Success.876, @Result.Success(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Failure.specific_fn.956: <specific function> = specific_function %Result.Failure.e9d, @Result.Failure(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.a33: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.ec5: %Result.as.Try.impl.FromBreak.type.a33 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.0b5: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.a20: %Result.as.Try.impl.Branch.type.0b5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Try.impl_witness.120: <witness> = impl_witness imports.%Try.impl_witness_table, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Try.facet.569: %Try.type = facet_value %Result.a3c, (%Try.impl_witness.120) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.10c: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.569) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.1d2: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.569) [concrete]
// CHECK:STDOUT:   %.0b9: type = fn_type_with_self_type %Try.WithSelf.Branch.type.10c, %Try.facet.569 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.783: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.ac7: %Result.as.Try.impl.Branch.type.783 = struct_value () [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.6e9: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.763: %Result.as.Try.impl.FromBreak.type.6e9 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.9be: type = class_type @ControlFlow, @ControlFlow(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.specific_fn.398: <specific function> = specific_function %Result.as.Try.impl.Branch.ac7, @Result.as.Try.impl.Branch(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %.3dd: type = custom_layout_type {size=8, align=8, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.b42} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.f0d: type = struct_type {.discriminant: %u1, .payload: %.3dd} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.87c: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %.2e1: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.1d2, %Try.facet.569 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Result.as.Try.impl.FromBreak.763, @Result.as.Try.impl.FromBreak(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_40.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_40.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_40.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4aa: %SubobjectDestroy.type = facet_value %Cpp.Exception, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.c9e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.4aa) [concrete]
// CHECK:STDOUT:   %Destroy.facet.f90: %Destroy.type = facet_value %Cpp.Exception, (%DestroyImpl.impl_witness.c9e, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_40.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.dfd: %SubobjectDestroy.type = facet_value %.3dd, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.56d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.dfd) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7fd: %Destroy.type = facet_value %.3dd, (%DestroyImpl.impl_witness.56d, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_40.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.dc6: %SubobjectDestroy.type = facet_value %ControlFlow.9be, (%custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.3b5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.dc6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.4d2: %Destroy.type = facet_value %ControlFlow.9be, (%DestroyImpl.impl_witness.3b5, %custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.type.2ef: type = generic_interface_type @AddWith [concrete]
// CHECK:STDOUT:   %AddWith.generic: %AddWith.type.2ef = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.ff2: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.543: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.9b8: %Int.as.AddWith.impl.Op.type.543 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.d3a: <witness> = impl_witness imports.%AddWith.impl_witness_table.174, @Int.as.AddWith.impl.d0c(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.06d: %AddWith.type.ff2 = facet_value %i32, (%AddWith.impl_witness.d3a) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.590: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.06d) [concrete]
// CHECK:STDOUT:   %.abe: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.590, %AddWith.facet.06d [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.e40: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.f9e: %Int.as.AddWith.impl.Op.type.e40 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.3df: <specific function> = specific_function %Int.as.AddWith.impl.Op.f9e, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Result = %Core.Result.6a4
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .CppCompat = %CppCompat.f0dbf9.1
// CHECK:STDOUT:     .Try = %Core.Try
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .AddWith = %Core.AddWith
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Exception = constants.%Cpp.Exception
// CHECK:STDOUT:     .may_throw_int = %may_throw_int.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Result.6a4: %Result.type = import_ref Core//prelude/types/result, Result, loaded [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %Core.import_ref.5a4: @Result.%Result.Success.type (%Result.Success.type.1d4) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Success (constants.%Result.Success.4c8)]
// CHECK:STDOUT:   %Core.import_ref.c7f: @Result.%Result.Failure.type (%Result.Failure.type.5a0) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Failure (constants.%Result.Failure.0ba)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.CppCompat: <namespace> = import_ref Core//prelude, CppCompat, loaded
// CHECK:STDOUT:   %CppCompat.f0dbf9.1: <namespace> = namespace %Core.CppCompat, [concrete] {
// CHECK:STDOUT:     .Exception = %Core.Exception
// CHECK:STDOUT:     .VoidBase = %Core.VoidBase
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Exception: type = import_ref Core//prelude/types/cpp/exception, Exception, loaded [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:   %may_throw_int.cpp_overload_set.value: %may_throw_int.cpp_overload_set.type = cpp_overload_set_value @may_throw_int.cpp_overload_set [concrete = constants.%may_throw_int.cpp_overload_set.value]
// CHECK:STDOUT:   %may_throw_int__carbon_thunk.decl: %may_throw_int__carbon_thunk.type = fn_decl @may_throw_int__carbon_thunk [concrete = constants.%may_throw_int__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Try: type = import_ref Core//prelude/try, Try, loaded [concrete = constants.%Try.type]
// CHECK:STDOUT:   %Core.VoidBase: type = import_ref Core//prelude/types/cpp/void, VoidBase, loaded [concrete = constants.%Cpp.void]
// CHECK:STDOUT:   %may_throw_int__carbon_catching_thunk.decl: %may_throw_int__carbon_catching_thunk.type = fn_decl @may_throw_int__carbon_catching_thunk [concrete = constants.%may_throw_int__carbon_catching_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.35a: @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.802) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.c0a)]
// CHECK:STDOUT:   %Core.import_ref.6f7 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.b09 = impl_witness_table (%Core.import_ref.35a, %Core.import_ref.6f7), @Int.as.EqWith.impl.add [concrete]
// CHECK:STDOUT:   %Core.import_ref.0b3 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.6e9 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f1b: @Result.as.Try.impl.%Result.as.Try.impl.Branch.type (%Result.as.Try.impl.Branch.type.0b5) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.Branch (constants.%Result.as.Try.impl.Branch.a20)]
// CHECK:STDOUT:   %Core.import_ref.98d: @Result.as.Try.impl.%Result.as.Try.impl.FromBreak.type (%Result.as.Try.impl.FromBreak.type.a33) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.FromBreak (constants.%Result.as.Try.impl.FromBreak.ec5)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.0b3, %Core.import_ref.6e9, %Core.import_ref.f1b, %Core.import_ref.98d), @Result.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.AddWith: %AddWith.type.2ef = import_ref Core//prelude/operators/arithmetic, AddWith, loaded [concrete = constants.%AddWith.generic]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.7d7: @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.543) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.9b8)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.174 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.7d7), @Int.as.AddWith.impl.d0c [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Both.decl: %Both.type = fn_decl @Both [concrete = constants.%Both] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.941 = out_param_pattern [concrete = constants.%return.param_patt.ec5]
// CHECK:STDOUT:     %return.patt: %pattern_type.941 = return_slot_pattern %return.param_patt, %Result.loc14 [concrete = constants.%return.patt.303]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc14: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Result.ref.loc14: %Result.type = name_ref Result, imports.%Core.Result.6a4 [concrete = constants.%Result.generic]
// CHECK:STDOUT:     %i32.loc14: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Cpp.ref.loc14: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Exception.ref.loc14: type = name_ref Exception, constants.%Cpp.Exception [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:     %Result.loc14: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:     %.loc14_44.3: Core.Form = init_form %Result.loc14 [concrete = constants.%.aa62]
// CHECK:STDOUT:     %return.param: ref %Result.a3c = out_param call_param0
// CHECK:STDOUT:     %return: ref %Result.a3c = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Both() -> out %return.param: %Result.a3c {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %plain.var: ref %i32 = var_storage %plain.var_patt
// CHECK:STDOUT:   %Cpp.ref.loc15: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %may_throw_int.ref.loc15: %may_throw_int.cpp_overload_set.type = name_ref may_throw_int, imports.%may_throw_int.cpp_overload_set.value [concrete = constants.%may_throw_int.cpp_overload_set.value]
// CHECK:STDOUT:   %may_throw_int__carbon_thunk.call: init %i32 = call imports.%may_throw_int__carbon_thunk.decl()
// CHECK:STDOUT:   assign %plain.var, %may_throw_int__carbon_thunk.call
// CHECK:STDOUT:   %i32.loc15: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %plain: ref %i32 = wrapper_binding plain, %plain.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %plain.patt: %pattern_type.d94 = ref_binding_pattern plain [concrete = constants.%plain.patt]
// CHECK:STDOUT:     %plain.var_patt: %pattern_type.d94 = var_pattern %plain.patt [concrete = constants.%plain.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %caught.var: ref %i32 = var_storage %caught.var_patt
// CHECK:STDOUT:   %Cpp.ref.loc16: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %may_throw_int.ref.loc16: %may_throw_int.cpp_overload_set.type = name_ref may_throw_int, imports.%may_throw_int.cpp_overload_set.value [concrete = constants.%may_throw_int.cpp_overload_set.value]
// CHECK:STDOUT:   %Result.loc16: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:   %.loc16_39.1: ref %i32 = temporary_storage
// CHECK:STDOUT:   %addr.loc16_39.1: %ptr.a17 = addr_of %.loc16_39.1
// CHECK:STDOUT:   %.loc16_39.2: ref %ptr.00a = temporary_storage
// CHECK:STDOUT:   %addr.loc16_39.2: %ptr.6f9 = addr_of %.loc16_39.2
// CHECK:STDOUT:   %may_throw_int__carbon_catching_thunk.call: init %i32 = call imports.%may_throw_int__carbon_catching_thunk.decl(%addr.loc16_39.1, %addr.loc16_39.2)
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc16_39.1: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc16_39.1: <bound method> = bound_method %int_0, %impl.elem0.loc16_39.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc16_39.1: <specific function> = specific_function %impl.elem0.loc16_39.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc16_39.2: <bound method> = bound_method %int_0, %specific_fn.loc16_39.1 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_39: init %i32 = call %bound_method.loc16_39.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc16_39.3: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_39 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc16_39.4: %i32 = converted %int_0, %.loc16_39.3 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %impl.elem0.loc16_39.2: %.d01 = impl_witness_access constants.%EqWith.impl_witness.9a0, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.42c]
// CHECK:STDOUT:   %bound_method.loc16_39.3: <bound method> = bound_method %may_throw_int__carbon_catching_thunk.call, %impl.elem0.loc16_39.2
// CHECK:STDOUT:   %specific_fn.loc16_39.2: <specific function> = specific_function %impl.elem0.loc16_39.2, @Int.as.EqWith.impl.Equal.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.eb0]
// CHECK:STDOUT:   %bound_method.loc16_39.4: <bound method> = bound_method %may_throw_int__carbon_catching_thunk.call, %specific_fn.loc16_39.2
// CHECK:STDOUT:   %.loc16_39.5: %i32 = value_of_initializer %may_throw_int__carbon_catching_thunk.call
// CHECK:STDOUT:   %.loc16_39.6: %i32 = converted %may_throw_int__carbon_catching_thunk.call, %.loc16_39.5
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc16_39.4(%.loc16_39.6, %.loc16_39.4)
// CHECK:STDOUT:   %.loc16_39.7: bool = value_of_initializer %Int.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc16_39.8: bool = converted %Int.as.EqWith.impl.Equal.call, %.loc16_39.7
// CHECK:STDOUT:   %.loc16_39.9: ref %Result.a3c = temporary_storage
// CHECK:STDOUT:   if %.loc16_39.8 br !.loc16_39.1 else br !.loc16_39.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc16_39.1:
// CHECK:STDOUT:   %.loc16_39.10: %i32 = acquire_value %.loc16_39.1
// CHECK:STDOUT:   %.loc16_39.11: %Result.Success.type.7f0 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Success.ref.loc16: %Result.Success.type.7f0 = name_ref Success, %.loc16_39.11 [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Result.Success.specific_fn.loc16: <specific function> = specific_function %Success.ref.loc16, @Result.Success(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc16_39.12: ref %Result.a3c = splice_block %.loc16_39.9 {}
// CHECK:STDOUT:   %Result.Success.call.loc16: init %Result.a3c to %.loc16_39.12 = call %Result.Success.specific_fn.loc16(%.loc16_39.10)
// CHECK:STDOUT:   assign %.loc16_39.9, %Result.Success.call.loc16
// CHECK:STDOUT:   br !.loc16_39.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc16_39.2:
// CHECK:STDOUT:   %.loc16_39.13: %ptr.00a = acquire_value %.loc16_39.2
// CHECK:STDOUT:   %.loc16_39.14: %Cpp.Exception = as_compatible %.loc16_39.13
// CHECK:STDOUT:   %.loc16_39.15: %Cpp.Exception = converted %.loc16_39.13, %.loc16_39.14
// CHECK:STDOUT:   %.loc16_39.16: %Result.Failure.type.db9 = specific_constant imports.%Core.import_ref.c7f, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.e9d]
// CHECK:STDOUT:   %Failure.ref: %Result.Failure.type.db9 = name_ref Failure, %.loc16_39.16 [concrete = constants.%Result.Failure.e9d]
// CHECK:STDOUT:   %Result.Failure.specific_fn: <specific function> = specific_function %Failure.ref, @Result.Failure(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.specific_fn.956]
// CHECK:STDOUT:   %.loc16_39.17: ref %Result.a3c = splice_block %.loc16_39.9 {}
// CHECK:STDOUT:   %Result.Failure.call: init %Result.a3c to %.loc16_39.17 = call %Result.Failure.specific_fn(%.loc16_39.15)
// CHECK:STDOUT:   assign %.loc16_39.9, %Result.Failure.call
// CHECK:STDOUT:   br !.loc16_39.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc16_39.3:
// CHECK:STDOUT:   %.loc16_39.18: %Result.a3c = acquire_value %.loc16_39.9
// CHECK:STDOUT:   %impl.elem2: %.0b9 = impl_witness_access constants.%Try.impl_witness.120, element2 [concrete = constants.%Result.as.Try.impl.Branch.ac7]
// CHECK:STDOUT:   %bound_method.loc16_40.1: <bound method> = bound_method %.loc16_39.18, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc16_40.1: <specific function> = specific_function %impl.elem2, @Result.as.Try.impl.Branch(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.398]
// CHECK:STDOUT:   %bound_method.loc16_40.2: <bound method> = bound_method %.loc16_39.18, %specific_fn.loc16_40.1
// CHECK:STDOUT:   %.loc16_40.1: ref %ControlFlow.9be = temporary_storage
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.call: init %ControlFlow.9be to %.loc16_40.1 = call %bound_method.loc16_40.2(%.loc16_39.18)
// CHECK:STDOUT:   %.loc16_40.2: ref %ControlFlow.9be = temporary %.loc16_40.1, %Result.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc16_40.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc16_40.3: <bound method> = bound_method %int_1, %impl.elem0.loc16_40.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc16_40.2: <specific function> = specific_function %impl.elem0.loc16_40.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc16_40.4: <bound method> = bound_method %int_1, %specific_fn.loc16_40.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_40: init %u1 = call %bound_method.loc16_40.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_40.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_40 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_40.4: %u1 = converted %int_1, %.loc16_40.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_40.5: ref %u1 = class_element_access %.loc16_40.2, element0
// CHECK:STDOUT:   %impl.elem0.loc16_40.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc16_40.5: <bound method> = bound_method %.loc16_40.4, %impl.elem0.loc16_40.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc16_40.3: <specific function> = specific_function %impl.elem0.loc16_40.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc16_40.6: <bound method> = bound_method %.loc16_40.4, %specific_fn.loc16_40.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc16_40.6: %u1 = acquire_value %.loc16_40.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc16_40.6(%.loc16_40.4, %.loc16_40.6)
// CHECK:STDOUT:   %.loc16_40.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc16_40.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc16_40.7
// CHECK:STDOUT:   if %.loc16_40.8 br !.loc16_40.1 else br !.loc16_40.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc16_40.1:
// CHECK:STDOUT:   %.loc16_40.9: ref %.3dd = class_element_access %.loc16_40.2, element1
// CHECK:STDOUT:   %.loc16_40.10: ref %tuple.type.b42 = class_element_access %.loc16_40.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc16_40.1: ref %Cpp.Exception = tuple_access %.loc16_40.10, element0
// CHECK:STDOUT:   %.loc16_40.11: %Cpp.Exception = acquire_value %tuple.elem0.loc16_40.1
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Result.a3c, (constants.%Try.impl_witness.120) [concrete = constants.%Try.facet.569]
// CHECK:STDOUT:   %.loc16_40.12: %Try.type = converted constants.%Result.a3c, %Try.facet [concrete = constants.%Try.facet.569]
// CHECK:STDOUT:   %impl.elem3: %.2e1 = impl_witness_access constants.%Try.impl_witness.120, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.763]
// CHECK:STDOUT:   %specific_fn.loc16_40.4: <specific function> = specific_function %impl.elem3, @Result.as.Try.impl.FromBreak(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc14_44.1: ref %Result.a3c = splice_block %return.param {}
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.call: init %Result.a3c to %.loc14_44.1 = call %specific_fn.loc16_40.4(%.loc16_40.11)
// CHECK:STDOUT:   %Destroy.facet.loc16_40.1: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc16_40.13: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc16_40.1 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %Destroy.facet.loc16_40.2: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc16_40.14: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc16_40.2 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_40.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc16_40.2)
// CHECK:STDOUT:   %Destroy.facet.loc16_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc16_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc16_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc16_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc16_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc16_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%caught.var)
// CHECK:STDOUT:   %Destroy.facet.loc15_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc15_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc15_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc15_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc15_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc15_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc15_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%plain.var)
// CHECK:STDOUT:   return %Result.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc16_40.2:
// CHECK:STDOUT:   %.loc16_40.15: ref %.3dd = class_element_access %.loc16_40.2, element1
// CHECK:STDOUT:   %.loc16_40.16: ref %tuple.type.294 = class_element_access %.loc16_40.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc16_40.2: ref %i32 = tuple_access %.loc16_40.16, element0
// CHECK:STDOUT:   %.loc16_40.17: %i32 = acquire_value %tuple.elem0.loc16_40.2
// CHECK:STDOUT:   %impl.elem0.loc16_40.3: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc16_40.7: <bound method> = bound_method %.loc16_40.17, %impl.elem0.loc16_40.3
// CHECK:STDOUT:   %specific_fn.loc16_40.5: <specific function> = specific_function %impl.elem0.loc16_40.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc16_40.8: <bound method> = bound_method %.loc16_40.17, %specific_fn.loc16_40.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc16_40.8(%.loc16_40.17)
// CHECK:STDOUT:   assign %caught.var, %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %i32.loc16: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %caught: ref %i32 = wrapper_binding caught, %caught.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %caught.patt: %pattern_type.d94 = ref_binding_pattern caught [concrete = constants.%caught.patt]
// CHECK:STDOUT:     %caught.var_patt: %pattern_type.d94 = var_pattern %caught.patt [concrete = constants.%caught.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ref.loc17: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Result.ref.loc17: %Result.type = name_ref Result, imports.%Core.Result.6a4 [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %i32.loc17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Cpp.ref.loc17: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Exception.ref.loc17: type = name_ref Exception, constants.%Cpp.Exception [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:   %Result.loc17: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:   %.loc17_41: %Result.Success.type.7f0 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Success.ref.loc17: %Result.Success.type.7f0 = name_ref Success, %.loc17_41 [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %plain.ref: ref %i32 = name_ref plain, %plain
// CHECK:STDOUT:   %caught.ref: ref %i32 = name_ref caught, %caught
// CHECK:STDOUT:   %impl.elem1: %.abe = impl_witness_access constants.%AddWith.impl_witness.d3a, element1 [concrete = constants.%Int.as.AddWith.impl.Op.f9e]
// CHECK:STDOUT:   %bound_method.loc17_56.1: <bound method> = bound_method %plain.ref, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc17: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.3df]
// CHECK:STDOUT:   %bound_method.loc17_56.2: <bound method> = bound_method %plain.ref, %specific_fn.loc17
// CHECK:STDOUT:   %.loc17_50: %i32 = acquire_value %plain.ref
// CHECK:STDOUT:   %.loc17_58: %i32 = acquire_value %caught.ref
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc17_56.2(%.loc17_50, %.loc17_58)
// CHECK:STDOUT:   %Result.Success.specific_fn.loc17: <specific function> = specific_function %Success.ref.loc17, @Result.Success(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc14_44.2: ref %Result.a3c = splice_block %return.param {}
// CHECK:STDOUT:   %.loc17_56.1: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc17_56.2: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc17_56.1
// CHECK:STDOUT:   %Result.Success.call.loc17: init %Result.a3c to %.loc14_44.2 = call %Result.Success.specific_fn.loc17(%.loc17_56.2)
// CHECK:STDOUT:   %Destroy.facet.loc16_40.3: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc16_40.18: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc16_40.3 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %Destroy.facet.loc16_40.4: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc16_40.19: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc16_40.4 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_40.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc16_40.2)
// CHECK:STDOUT:   %Destroy.facet.loc16_3.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc16_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc16_3.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc16_3.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc16_3.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc16_3.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%caught.var)
// CHECK:STDOUT:   %Destroy.facet.loc15_3.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc15_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc15_3.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc15_3.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc15_3.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc15_3.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc15_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%plain.var)
// CHECK:STDOUT:   return %Result.Success.call.loc17 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_40.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_40.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_40.3(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc16_40.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc16_40.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc16_40.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc16_40.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc16_40.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc16_40.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_40.4(%self.param: ref %Cpp.Exception) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_40.5(%self.param: ref %tuple.type.b42) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %Cpp.Exception = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc16_40.1: %Destroy.type = facet_value constants.%Cpp.Exception, (constants.%DestroyImpl.impl_witness.c9e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %.loc16_40.1: %Destroy.type = converted constants.%Cpp.Exception, %Destroy.facet.loc16_40.1 [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %Destroy.facet.loc16_40.2: %Destroy.type = facet_value constants.%Cpp.Exception, (constants.%DestroyImpl.impl_witness.c9e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %.loc16_40.2: %Destroy.type = converted constants.%Cpp.Exception, %Destroy.facet.loc16_40.2 [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_40.6(%self.param: ref %.3dd) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_40.7(%self.param: ref %struct_type.discriminant.payload.f0d) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc16_40.1: ref %.3dd = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc16_40.1: %Destroy.type = facet_value constants.%.3dd, (constants.%DestroyImpl.impl_witness.56d, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   %.loc16_40.2: %Destroy.type = converted constants.%.3dd, %Destroy.facet.loc16_40.1 [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   %Destroy.facet.loc16_40.2: %Destroy.type = facet_value constants.%.3dd, (constants.%DestroyImpl.impl_witness.56d, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   %.loc16_40.3: %Destroy.type = converted constants.%.3dd, %Destroy.facet.loc16_40.2 [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_40.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc16_40.1)
// CHECK:STDOUT:   %.loc16_40.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc16_40.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc16_40.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc16_40.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc16_40.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc16_40.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc16_40.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_40.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc16_40.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_40.8(%self.param: ref %ControlFlow.9be) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- paren_operand.carbon = $paren_operand
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Result.type: type = parameterized_class_name_type @Result [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Result.generic: %Result.type = struct_value () [concrete]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Result.Failure.type.5a0: type = fn_type @Result.Failure, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Failure.0ba: %Result.Failure.type.5a0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.Success.type.1d4: type = fn_type @Result.Success, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Success.4c8: %Result.Success.type.1d4 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Cpp.Exception: type = class_type @Exception [concrete]
// CHECK:STDOUT:   %Cpp.void: type = class_type @VoidBase [concrete]
// CHECK:STDOUT:   %ptr.00a: type = ptr_type %Cpp.void [concrete]
// CHECK:STDOUT:   %Result.a3c: type = class_type @Result, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %.aa62: Core.Form = init_form %Result.a3c [concrete]
// CHECK:STDOUT:   %pattern_type.941: type = pattern_type %Result.a3c [concrete]
// CHECK:STDOUT:   %return.param_patt.ec5: %pattern_type.941 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.303: %pattern_type.941 = return_slot_pattern %return.param_patt.ec5, %Result.a3c [concrete]
// CHECK:STDOUT:   %P.type: type = fn_type @P [concrete]
// CHECK:STDOUT:   %P: %P.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %tuple.type.b42: type = tuple_type (%Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Success.type.7f0: type = fn_type @Result.Success, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Success.876: %Result.Success.type.7f0 = struct_value () [concrete]
// CHECK:STDOUT:   %Result.Failure.type.db9: type = fn_type @Result.Failure, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Failure.e9d: %Result.Failure.type.db9 = struct_value () [concrete]
// CHECK:STDOUT:   %one.patt: %pattern_type.d94 = ref_binding_pattern one [concrete]
// CHECK:STDOUT:   %one.var_patt: %pattern_type.d94 = var_pattern %one.patt [concrete]
// CHECK:STDOUT:   %may_throw_int.cpp_overload_set.type: type = cpp_overload_set_type @may_throw_int.cpp_overload_set [concrete]
// CHECK:STDOUT:   %may_throw_int.cpp_overload_set.value: %may_throw_int.cpp_overload_set.type = cpp_overload_set_value @may_throw_int.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %ptr.6f9: type = ptr_type %ptr.00a [concrete]
// CHECK:STDOUT:   %may_throw_int__carbon_catching_thunk.type: type = fn_type @may_throw_int__carbon_catching_thunk [concrete]
// CHECK:STDOUT:   %may_throw_int__carbon_catching_thunk: %may_throw_int__carbon_catching_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.036: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.2bc: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.802: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.c0a: %Int.as.EqWith.impl.Equal.type.802 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.9a0: <witness> = impl_witness imports.%EqWith.impl_witness_table.b09, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %EqWith.facet.552: %EqWith.type.2bc = facet_value %i32, (%EqWith.impl_witness.9a0) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ebc: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.552) [concrete]
// CHECK:STDOUT:   %.d01: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ebc, %EqWith.facet.552 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.973: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.42c: %Int.as.EqWith.impl.Equal.type.973 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.eb0: <specific function> = specific_function %Int.as.EqWith.impl.Equal.42c, @Int.as.EqWith.impl.Equal.1(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Result.Success.876, @Result.Success(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Failure.specific_fn.956: <specific function> = specific_function %Result.Failure.e9d, @Result.Failure(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.a33: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.ec5: %Result.as.Try.impl.FromBreak.type.a33 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.0b5: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.a20: %Result.as.Try.impl.Branch.type.0b5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Try.impl_witness.120: <witness> = impl_witness imports.%Try.impl_witness_table, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Try.facet.569: %Try.type = facet_value %Result.a3c, (%Try.impl_witness.120) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.10c: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.569) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.1d2: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.569) [concrete]
// CHECK:STDOUT:   %.0b9: type = fn_type_with_self_type %Try.WithSelf.Branch.type.10c, %Try.facet.569 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.783: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.ac7: %Result.as.Try.impl.Branch.type.783 = struct_value () [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.6e9: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.763: %Result.as.Try.impl.FromBreak.type.6e9 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.9be: type = class_type @ControlFlow, @ControlFlow(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.specific_fn.398: <specific function> = specific_function %Result.as.Try.impl.Branch.ac7, @Result.as.Try.impl.Branch(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %.3dd: type = custom_layout_type {size=8, align=8, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.b42} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.f0d: type = struct_type {.discriminant: %u1, .payload: %.3dd} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.87c: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %.2e1: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.1d2, %Try.facet.569 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Result.as.Try.impl.FromBreak.763, @Result.as.Try.impl.FromBreak(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_39.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_39.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_39.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4aa: %SubobjectDestroy.type = facet_value %Cpp.Exception, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.c9e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.4aa) [concrete]
// CHECK:STDOUT:   %Destroy.facet.f90: %Destroy.type = facet_value %Cpp.Exception, (%DestroyImpl.impl_witness.c9e, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_39.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.dfd: %SubobjectDestroy.type = facet_value %.3dd, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.56d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.dfd) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7fd: %Destroy.type = facet_value %.3dd, (%DestroyImpl.impl_witness.56d, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_39.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.dc6: %SubobjectDestroy.type = facet_value %ControlFlow.9be, (%custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.3b5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.dc6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.4d2: %Destroy.type = facet_value %ControlFlow.9be, (%DestroyImpl.impl_witness.3b5, %custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %two.patt: %pattern_type.d94 = ref_binding_pattern two [concrete]
// CHECK:STDOUT:   %two.var_patt: %pattern_type.d94 = var_pattern %two.patt [concrete]
// CHECK:STDOUT:   %AddWith.type.2ef: type = generic_interface_type @AddWith [concrete]
// CHECK:STDOUT:   %AddWith.generic: %AddWith.type.2ef = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.ff2: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.543: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.9b8: %Int.as.AddWith.impl.Op.type.543 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.d3a: <witness> = impl_witness imports.%AddWith.impl_witness_table.174, @Int.as.AddWith.impl.d0c(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.06d: %AddWith.type.ff2 = facet_value %i32, (%AddWith.impl_witness.d3a) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.590: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.06d) [concrete]
// CHECK:STDOUT:   %.abe: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.590, %AddWith.facet.06d [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.e40: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.f9e: %Int.as.AddWith.impl.Op.type.e40 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.3df: <specific function> = specific_function %Int.as.AddWith.impl.Op.f9e, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Result = %Core.Result.6a4
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .CppCompat = %CppCompat.f0dbf9.1
// CHECK:STDOUT:     .Try = %Core.Try
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .AddWith = %Core.AddWith
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Exception = constants.%Cpp.Exception
// CHECK:STDOUT:     .may_throw_int = %may_throw_int.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Result.6a4: %Result.type = import_ref Core//prelude/types/result, Result, loaded [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %Core.import_ref.5a4: @Result.%Result.Success.type (%Result.Success.type.1d4) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Success (constants.%Result.Success.4c8)]
// CHECK:STDOUT:   %Core.import_ref.c7f: @Result.%Result.Failure.type (%Result.Failure.type.5a0) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Failure (constants.%Result.Failure.0ba)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.CppCompat: <namespace> = import_ref Core//prelude, CppCompat, loaded
// CHECK:STDOUT:   %CppCompat.f0dbf9.1: <namespace> = namespace %Core.CppCompat, [concrete] {
// CHECK:STDOUT:     .Exception = %Core.Exception
// CHECK:STDOUT:     .VoidBase = %Core.VoidBase
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Exception: type = import_ref Core//prelude/types/cpp/exception, Exception, loaded [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:   %may_throw_int.cpp_overload_set.value: %may_throw_int.cpp_overload_set.type = cpp_overload_set_value @may_throw_int.cpp_overload_set [concrete = constants.%may_throw_int.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.Try: type = import_ref Core//prelude/try, Try, loaded [concrete = constants.%Try.type]
// CHECK:STDOUT:   %Core.VoidBase: type = import_ref Core//prelude/types/cpp/void, VoidBase, loaded [concrete = constants.%Cpp.void]
// CHECK:STDOUT:   %may_throw_int__carbon_catching_thunk.decl: %may_throw_int__carbon_catching_thunk.type = fn_decl @may_throw_int__carbon_catching_thunk [concrete = constants.%may_throw_int__carbon_catching_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.35a: @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.802) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.c0a)]
// CHECK:STDOUT:   %Core.import_ref.6f7 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.b09 = impl_witness_table (%Core.import_ref.35a, %Core.import_ref.6f7), @Int.as.EqWith.impl.add [concrete]
// CHECK:STDOUT:   %Core.import_ref.0b3 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.6e9 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f1b: @Result.as.Try.impl.%Result.as.Try.impl.Branch.type (%Result.as.Try.impl.Branch.type.0b5) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.Branch (constants.%Result.as.Try.impl.Branch.a20)]
// CHECK:STDOUT:   %Core.import_ref.98d: @Result.as.Try.impl.%Result.as.Try.impl.FromBreak.type (%Result.as.Try.impl.FromBreak.type.a33) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.FromBreak (constants.%Result.as.Try.impl.FromBreak.ec5)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.0b3, %Core.import_ref.6e9, %Core.import_ref.f1b, %Core.import_ref.98d), @Result.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.AddWith: %AddWith.type.2ef = import_ref Core//prelude/operators/arithmetic, AddWith, loaded [concrete = constants.%AddWith.generic]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.7d7: @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.543) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.9b8)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.174 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.7d7), @Int.as.AddWith.impl.d0c [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %P.decl: %P.type = fn_decl @P [concrete = constants.%P] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.941 = out_param_pattern [concrete = constants.%return.param_patt.ec5]
// CHECK:STDOUT:     %return.patt: %pattern_type.941 = return_slot_pattern %return.param_patt, %Result.loc13 [concrete = constants.%return.patt.303]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc13: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Result.ref.loc13: %Result.type = name_ref Result, imports.%Core.Result.6a4 [concrete = constants.%Result.generic]
// CHECK:STDOUT:     %i32.loc13: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Cpp.ref.loc13: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Exception.ref.loc13: type = name_ref Exception, constants.%Cpp.Exception [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:     %Result.loc13: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:     %.loc13_41.4: Core.Form = init_form %Result.loc13 [concrete = constants.%.aa62]
// CHECK:STDOUT:     %return.param: ref %Result.a3c = out_param call_param0
// CHECK:STDOUT:     %return: ref %Result.a3c = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @P() -> out %return.param: %Result.a3c {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %one.var: ref %i32 = var_storage %one.var_patt
// CHECK:STDOUT:   %Cpp.ref.loc14: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %may_throw_int.ref.loc14: %may_throw_int.cpp_overload_set.type = name_ref may_throw_int, imports.%may_throw_int.cpp_overload_set.value [concrete = constants.%may_throw_int.cpp_overload_set.value]
// CHECK:STDOUT:   %Result.loc14: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:   %.loc14_37.1: ref %i32 = temporary_storage
// CHECK:STDOUT:   %addr.loc14_37.1: %ptr.a17 = addr_of %.loc14_37.1
// CHECK:STDOUT:   %.loc14_37.2: ref %ptr.00a = temporary_storage
// CHECK:STDOUT:   %addr.loc14_37.2: %ptr.6f9 = addr_of %.loc14_37.2
// CHECK:STDOUT:   %may_throw_int__carbon_catching_thunk.call.loc14: init %i32 = call imports.%may_throw_int__carbon_catching_thunk.decl(%addr.loc14_37.1, %addr.loc14_37.2)
// CHECK:STDOUT:   %int_0.loc14: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc14_37.1: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc14_37.1: <bound method> = bound_method %int_0.loc14, %impl.elem0.loc14_37.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc14_37.1: <specific function> = specific_function %impl.elem0.loc14_37.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc14_37.2: <bound method> = bound_method %int_0.loc14, %specific_fn.loc14_37.1 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14_37: init %i32 = call %bound_method.loc14_37.2(%int_0.loc14) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc14_37.3: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14_37 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc14_37.4: %i32 = converted %int_0.loc14, %.loc14_37.3 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %impl.elem0.loc14_37.2: %.d01 = impl_witness_access constants.%EqWith.impl_witness.9a0, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.42c]
// CHECK:STDOUT:   %bound_method.loc14_37.3: <bound method> = bound_method %may_throw_int__carbon_catching_thunk.call.loc14, %impl.elem0.loc14_37.2
// CHECK:STDOUT:   %specific_fn.loc14_37.2: <specific function> = specific_function %impl.elem0.loc14_37.2, @Int.as.EqWith.impl.Equal.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.eb0]
// CHECK:STDOUT:   %bound_method.loc14_37.4: <bound method> = bound_method %may_throw_int__carbon_catching_thunk.call.loc14, %specific_fn.loc14_37.2
// CHECK:STDOUT:   %.loc14_37.5: %i32 = value_of_initializer %may_throw_int__carbon_catching_thunk.call.loc14
// CHECK:STDOUT:   %.loc14_37.6: %i32 = converted %may_throw_int__carbon_catching_thunk.call.loc14, %.loc14_37.5
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call.loc14: init bool = call %bound_method.loc14_37.4(%.loc14_37.6, %.loc14_37.4)
// CHECK:STDOUT:   %.loc14_37.7: bool = value_of_initializer %Int.as.EqWith.impl.Equal.call.loc14
// CHECK:STDOUT:   %.loc14_37.8: bool = converted %Int.as.EqWith.impl.Equal.call.loc14, %.loc14_37.7
// CHECK:STDOUT:   %.loc14_37.9: ref %Result.a3c = temporary_storage
// CHECK:STDOUT:   if %.loc14_37.8 br !.loc14_37.1 else br !.loc14_37.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_37.1:
// CHECK:STDOUT:   %.loc14_37.10: %i32 = acquire_value %.loc14_37.1
// CHECK:STDOUT:   %.loc14_37.11: %Result.Success.type.7f0 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Success.ref.loc14: %Result.Success.type.7f0 = name_ref Success, %.loc14_37.11 [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Result.Success.specific_fn.loc14: <specific function> = specific_function %Success.ref.loc14, @Result.Success(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc14_37.12: ref %Result.a3c = splice_block %.loc14_37.9 {}
// CHECK:STDOUT:   %Result.Success.call.loc14: init %Result.a3c to %.loc14_37.12 = call %Result.Success.specific_fn.loc14(%.loc14_37.10)
// CHECK:STDOUT:   assign %.loc14_37.9, %Result.Success.call.loc14
// CHECK:STDOUT:   br !.loc14_37.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_37.2:
// CHECK:STDOUT:   %.loc14_37.13: %ptr.00a = acquire_value %.loc14_37.2
// CHECK:STDOUT:   %.loc14_37.14: %Cpp.Exception = as_compatible %.loc14_37.13
// CHECK:STDOUT:   %.loc14_37.15: %Cpp.Exception = converted %.loc14_37.13, %.loc14_37.14
// CHECK:STDOUT:   %.loc14_37.16: %Result.Failure.type.db9 = specific_constant imports.%Core.import_ref.c7f, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.e9d]
// CHECK:STDOUT:   %Failure.ref.loc14: %Result.Failure.type.db9 = name_ref Failure, %.loc14_37.16 [concrete = constants.%Result.Failure.e9d]
// CHECK:STDOUT:   %Result.Failure.specific_fn.loc14: <specific function> = specific_function %Failure.ref.loc14, @Result.Failure(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.specific_fn.956]
// CHECK:STDOUT:   %.loc14_37.17: ref %Result.a3c = splice_block %.loc14_37.9 {}
// CHECK:STDOUT:   %Result.Failure.call.loc14: init %Result.a3c to %.loc14_37.17 = call %Result.Failure.specific_fn.loc14(%.loc14_37.15)
// CHECK:STDOUT:   assign %.loc14_37.9, %Result.Failure.call.loc14
// CHECK:STDOUT:   br !.loc14_37.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_37.3:
// CHECK:STDOUT:   %.loc14_37.18: %Result.a3c = acquire_value %.loc14_37.9
// CHECK:STDOUT:   %impl.elem2.loc14: %.0b9 = impl_witness_access constants.%Try.impl_witness.120, element2 [concrete = constants.%Result.as.Try.impl.Branch.ac7]
// CHECK:STDOUT:   %bound_method.loc14_39.1: <bound method> = bound_method %.loc14_37.18, %impl.elem2.loc14
// CHECK:STDOUT:   %specific_fn.loc14_39.1: <specific function> = specific_function %impl.elem2.loc14, @Result.as.Try.impl.Branch(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.398]
// CHECK:STDOUT:   %bound_method.loc14_39.2: <bound method> = bound_method %.loc14_37.18, %specific_fn.loc14_39.1
// CHECK:STDOUT:   %.loc14_39.1: ref %ControlFlow.9be = temporary_storage
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.call.loc14: init %ControlFlow.9be to %.loc14_39.1 = call %bound_method.loc14_39.2(%.loc14_37.18)
// CHECK:STDOUT:   %.loc14_39.2: ref %ControlFlow.9be = temporary %.loc14_39.1, %Result.as.Try.impl.Branch.call.loc14
// CHECK:STDOUT:   %int_1.loc14: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc14_39.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc14_39.3: <bound method> = bound_method %int_1.loc14, %impl.elem0.loc14_39.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc14_39.2: <specific function> = specific_function %impl.elem0.loc14_39.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc14_39.4: <bound method> = bound_method %int_1.loc14, %specific_fn.loc14_39.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14_39: init %u1 = call %bound_method.loc14_39.4(%int_1.loc14) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc14_39.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14_39 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc14_39.4: %u1 = converted %int_1.loc14, %.loc14_39.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc14_39.5: ref %u1 = class_element_access %.loc14_39.2, element0
// CHECK:STDOUT:   %impl.elem0.loc14_39.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc14_39.5: <bound method> = bound_method %.loc14_39.4, %impl.elem0.loc14_39.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc14_39.3: <specific function> = specific_function %impl.elem0.loc14_39.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc14_39.6: <bound method> = bound_method %.loc14_39.4, %specific_fn.loc14_39.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc14_39.6: %u1 = acquire_value %.loc14_39.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc14: init bool = call %bound_method.loc14_39.6(%.loc14_39.4, %.loc14_39.6)
// CHECK:STDOUT:   %.loc14_39.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc14
// CHECK:STDOUT:   %.loc14_39.8: bool = converted %UInt.as.EqWith.impl.Equal.call.loc14, %.loc14_39.7
// CHECK:STDOUT:   if %.loc14_39.8 br !.loc14_39.1 else br !.loc14_39.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_39.1:
// CHECK:STDOUT:   %.loc14_39.9: ref %.3dd = class_element_access %.loc14_39.2, element1
// CHECK:STDOUT:   %.loc14_39.10: ref %tuple.type.b42 = class_element_access %.loc14_39.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc14_39.1: ref %Cpp.Exception = tuple_access %.loc14_39.10, element0
// CHECK:STDOUT:   %.loc14_39.11: %Cpp.Exception = acquire_value %tuple.elem0.loc14_39.1
// CHECK:STDOUT:   %Try.facet.loc14: %Try.type = facet_value constants.%Result.a3c, (constants.%Try.impl_witness.120) [concrete = constants.%Try.facet.569]
// CHECK:STDOUT:   %.loc14_39.12: %Try.type = converted constants.%Result.a3c, %Try.facet.loc14 [concrete = constants.%Try.facet.569]
// CHECK:STDOUT:   %impl.elem3.loc14: %.2e1 = impl_witness_access constants.%Try.impl_witness.120, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.763]
// CHECK:STDOUT:   %specific_fn.loc14_39.4: <specific function> = specific_function %impl.elem3.loc14, @Result.as.Try.impl.FromBreak(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc13_41.1: ref %Result.a3c = splice_block %return.param {}
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.call.loc14: init %Result.a3c to %.loc13_41.1 = call %specific_fn.loc14_39.4(%.loc14_39.11)
// CHECK:STDOUT:   %Destroy.facet.loc14_39.1: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc14_39.13: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc14_39.1 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %Destroy.facet.loc14_39.2: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc14_39.14: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc14_39.2 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_39.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc14_39.2)
// CHECK:STDOUT:   %Destroy.facet.loc14_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc14_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc14_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc14_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc14_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc14_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%one.var)
// CHECK:STDOUT:   return %Result.as.Try.impl.FromBreak.call.loc14 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc14_39.2:
// CHECK:STDOUT:   %.loc14_39.15: ref %.3dd = class_element_access %.loc14_39.2, element1
// CHECK:STDOUT:   %.loc14_39.16: ref %tuple.type.294 = class_element_access %.loc14_39.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc14_39.2: ref %i32 = tuple_access %.loc14_39.16, element0
// CHECK:STDOUT:   %.loc14_39.17: %i32 = acquire_value %tuple.elem0.loc14_39.2
// CHECK:STDOUT:   %impl.elem0.loc14_39.3: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc14_39.7: <bound method> = bound_method %.loc14_39.17, %impl.elem0.loc14_39.3
// CHECK:STDOUT:   %specific_fn.loc14_39.5: <specific function> = specific_function %impl.elem0.loc14_39.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc14_39.8: <bound method> = bound_method %.loc14_39.17, %specific_fn.loc14_39.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc14: init %i32 = call %bound_method.loc14_39.8(%.loc14_39.17)
// CHECK:STDOUT:   assign %one.var, %Int.as.Copy.impl.Op.call.loc14
// CHECK:STDOUT:   %i32.loc14: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %one: ref %i32 = wrapper_binding one, %one.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %one.patt: %pattern_type.d94 = ref_binding_pattern one [concrete = constants.%one.patt]
// CHECK:STDOUT:     %one.var_patt: %pattern_type.d94 = var_pattern %one.patt [concrete = constants.%one.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %two.var: ref %i32 = var_storage %two.var_patt
// CHECK:STDOUT:   %Cpp.ref.loc15: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %may_throw_int.ref.loc15: %may_throw_int.cpp_overload_set.type = name_ref may_throw_int, imports.%may_throw_int.cpp_overload_set.value [concrete = constants.%may_throw_int.cpp_overload_set.value]
// CHECK:STDOUT:   %Result.loc15: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:   %.loc15_38.1: ref %i32 = temporary_storage
// CHECK:STDOUT:   %addr.loc15_38.1: %ptr.a17 = addr_of %.loc15_38.1
// CHECK:STDOUT:   %.loc15_38.2: ref %ptr.00a = temporary_storage
// CHECK:STDOUT:   %addr.loc15_38.2: %ptr.6f9 = addr_of %.loc15_38.2
// CHECK:STDOUT:   %may_throw_int__carbon_catching_thunk.call.loc15: init %i32 = call imports.%may_throw_int__carbon_catching_thunk.decl(%addr.loc15_38.1, %addr.loc15_38.2)
// CHECK:STDOUT:   %int_0.loc15: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc15_38.1: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc15_38.1: <bound method> = bound_method %int_0.loc15, %impl.elem0.loc15_38.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc15_38.1: <specific function> = specific_function %impl.elem0.loc15_38.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc15_38.2: <bound method> = bound_method %int_0.loc15, %specific_fn.loc15_38.1 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_38: init %i32 = call %bound_method.loc15_38.2(%int_0.loc15) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc15_38.3: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_38 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc15_38.4: %i32 = converted %int_0.loc15, %.loc15_38.3 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %impl.elem0.loc15_38.2: %.d01 = impl_witness_access constants.%EqWith.impl_witness.9a0, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.42c]
// CHECK:STDOUT:   %bound_method.loc15_38.3: <bound method> = bound_method %may_throw_int__carbon_catching_thunk.call.loc15, %impl.elem0.loc15_38.2
// CHECK:STDOUT:   %specific_fn.loc15_38.2: <specific function> = specific_function %impl.elem0.loc15_38.2, @Int.as.EqWith.impl.Equal.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.eb0]
// CHECK:STDOUT:   %bound_method.loc15_38.4: <bound method> = bound_method %may_throw_int__carbon_catching_thunk.call.loc15, %specific_fn.loc15_38.2
// CHECK:STDOUT:   %.loc15_38.5: %i32 = value_of_initializer %may_throw_int__carbon_catching_thunk.call.loc15
// CHECK:STDOUT:   %.loc15_38.6: %i32 = converted %may_throw_int__carbon_catching_thunk.call.loc15, %.loc15_38.5
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call.loc15: init bool = call %bound_method.loc15_38.4(%.loc15_38.6, %.loc15_38.4)
// CHECK:STDOUT:   %.loc15_38.7: bool = value_of_initializer %Int.as.EqWith.impl.Equal.call.loc15
// CHECK:STDOUT:   %.loc15_38.8: bool = converted %Int.as.EqWith.impl.Equal.call.loc15, %.loc15_38.7
// CHECK:STDOUT:   %.loc15_38.9: ref %Result.a3c = temporary_storage
// CHECK:STDOUT:   if %.loc15_38.8 br !.loc15_38.1 else br !.loc15_38.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc15_38.1:
// CHECK:STDOUT:   %.loc15_38.10: %i32 = acquire_value %.loc15_38.1
// CHECK:STDOUT:   %.loc15_38.11: %Result.Success.type.7f0 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Success.ref.loc15: %Result.Success.type.7f0 = name_ref Success, %.loc15_38.11 [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Result.Success.specific_fn.loc15: <specific function> = specific_function %Success.ref.loc15, @Result.Success(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc15_38.12: ref %Result.a3c = splice_block %.loc15_38.9 {}
// CHECK:STDOUT:   %Result.Success.call.loc15: init %Result.a3c to %.loc15_38.12 = call %Result.Success.specific_fn.loc15(%.loc15_38.10)
// CHECK:STDOUT:   assign %.loc15_38.9, %Result.Success.call.loc15
// CHECK:STDOUT:   br !.loc15_38.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc15_38.2:
// CHECK:STDOUT:   %.loc15_38.13: %ptr.00a = acquire_value %.loc15_38.2
// CHECK:STDOUT:   %.loc15_38.14: %Cpp.Exception = as_compatible %.loc15_38.13
// CHECK:STDOUT:   %.loc15_38.15: %Cpp.Exception = converted %.loc15_38.13, %.loc15_38.14
// CHECK:STDOUT:   %.loc15_38.16: %Result.Failure.type.db9 = specific_constant imports.%Core.import_ref.c7f, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.e9d]
// CHECK:STDOUT:   %Failure.ref.loc15: %Result.Failure.type.db9 = name_ref Failure, %.loc15_38.16 [concrete = constants.%Result.Failure.e9d]
// CHECK:STDOUT:   %Result.Failure.specific_fn.loc15: <specific function> = specific_function %Failure.ref.loc15, @Result.Failure(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.specific_fn.956]
// CHECK:STDOUT:   %.loc15_38.17: ref %Result.a3c = splice_block %.loc15_38.9 {}
// CHECK:STDOUT:   %Result.Failure.call.loc15: init %Result.a3c to %.loc15_38.17 = call %Result.Failure.specific_fn.loc15(%.loc15_38.15)
// CHECK:STDOUT:   assign %.loc15_38.9, %Result.Failure.call.loc15
// CHECK:STDOUT:   br !.loc15_38.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc15_38.3:
// CHECK:STDOUT:   %.loc15_38.18: %Result.a3c = acquire_value %.loc15_38.9
// CHECK:STDOUT:   %impl.elem2.loc15: %.0b9 = impl_witness_access constants.%Try.impl_witness.120, element2 [concrete = constants.%Result.as.Try.impl.Branch.ac7]
// CHECK:STDOUT:   %bound_method.loc15_41.1: <bound method> = bound_method %.loc15_38.18, %impl.elem2.loc15
// CHECK:STDOUT:   %specific_fn.loc15_41.1: <specific function> = specific_function %impl.elem2.loc15, @Result.as.Try.impl.Branch(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.398]
// CHECK:STDOUT:   %bound_method.loc15_41.2: <bound method> = bound_method %.loc15_38.18, %specific_fn.loc15_41.1
// CHECK:STDOUT:   %.loc15_41.1: ref %ControlFlow.9be = temporary_storage
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.call.loc15: init %ControlFlow.9be to %.loc15_41.1 = call %bound_method.loc15_41.2(%.loc15_38.18)
// CHECK:STDOUT:   %.loc15_41.2: ref %ControlFlow.9be = temporary %.loc15_41.1, %Result.as.Try.impl.Branch.call.loc15
// CHECK:STDOUT:   %int_1.loc15: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc15_41.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc15_41.3: <bound method> = bound_method %int_1.loc15, %impl.elem0.loc15_41.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc15_41.2: <specific function> = specific_function %impl.elem0.loc15_41.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc15_41.4: <bound method> = bound_method %int_1.loc15, %specific_fn.loc15_41.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_41: init %u1 = call %bound_method.loc15_41.4(%int_1.loc15) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc15_41.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_41 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc15_41.4: %u1 = converted %int_1.loc15, %.loc15_41.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc15_41.5: ref %u1 = class_element_access %.loc15_41.2, element0
// CHECK:STDOUT:   %impl.elem0.loc15_41.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc15_41.5: <bound method> = bound_method %.loc15_41.4, %impl.elem0.loc15_41.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc15_41.3: <specific function> = specific_function %impl.elem0.loc15_41.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc15_41.6: <bound method> = bound_method %.loc15_41.4, %specific_fn.loc15_41.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc15_41.6: %u1 = acquire_value %.loc15_41.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc15: init bool = call %bound_method.loc15_41.6(%.loc15_41.4, %.loc15_41.6)
// CHECK:STDOUT:   %.loc15_41.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc15
// CHECK:STDOUT:   %.loc15_41.8: bool = converted %UInt.as.EqWith.impl.Equal.call.loc15, %.loc15_41.7
// CHECK:STDOUT:   if %.loc15_41.8 br !.loc15_41.1 else br !.loc15_41.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc15_41.1:
// CHECK:STDOUT:   %.loc15_41.9: ref %.3dd = class_element_access %.loc15_41.2, element1
// CHECK:STDOUT:   %.loc15_41.10: ref %tuple.type.b42 = class_element_access %.loc15_41.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc15_41.1: ref %Cpp.Exception = tuple_access %.loc15_41.10, element0
// CHECK:STDOUT:   %.loc15_41.11: %Cpp.Exception = acquire_value %tuple.elem0.loc15_41.1
// CHECK:STDOUT:   %Try.facet.loc15: %Try.type = facet_value constants.%Result.a3c, (constants.%Try.impl_witness.120) [concrete = constants.%Try.facet.569]
// CHECK:STDOUT:   %.loc15_41.12: %Try.type = converted constants.%Result.a3c, %Try.facet.loc15 [concrete = constants.%Try.facet.569]
// CHECK:STDOUT:   %impl.elem3.loc15: %.2e1 = impl_witness_access constants.%Try.impl_witness.120, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.763]
// CHECK:STDOUT:   %specific_fn.loc15_41.4: <specific function> = specific_function %impl.elem3.loc15, @Result.as.Try.impl.FromBreak(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc13_41.2: ref %Result.a3c = splice_block %return.param {}
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.call.loc15: init %Result.a3c to %.loc13_41.2 = call %specific_fn.loc15_41.4(%.loc15_41.11)
// CHECK:STDOUT:   %Destroy.facet.loc15_41.1: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc15_41.13: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc15_41.1 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %Destroy.facet.loc15_41.2: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc15_41.14: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc15_41.2 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc15_41.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc15_41.2)
// CHECK:STDOUT:   %Destroy.facet.loc15_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc15_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc15_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc15_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc15_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc15_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc15_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%two.var)
// CHECK:STDOUT:   %Destroy.facet.loc14_39.3: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc14_39.18: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc14_39.3 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %Destroy.facet.loc14_39.4: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc14_39.19: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc14_39.4 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_39.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc14_39.2)
// CHECK:STDOUT:   %Destroy.facet.loc14_3.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc14_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc14_3.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc14_3.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc14_3.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc14_3.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%one.var)
// CHECK:STDOUT:   return %Result.as.Try.impl.FromBreak.call.loc15 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc15_41.2:
// CHECK:STDOUT:   %.loc15_41.15: ref %.3dd = class_element_access %.loc15_41.2, element1
// CHECK:STDOUT:   %.loc15_41.16: ref %tuple.type.294 = class_element_access %.loc15_41.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc15_41.2: ref %i32 = tuple_access %.loc15_41.16, element0
// CHECK:STDOUT:   %.loc15_41.17: %i32 = acquire_value %tuple.elem0.loc15_41.2
// CHECK:STDOUT:   %impl.elem0.loc15_41.3: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc15_41.7: <bound method> = bound_method %.loc15_41.17, %impl.elem0.loc15_41.3
// CHECK:STDOUT:   %specific_fn.loc15_41.5: <specific function> = specific_function %impl.elem0.loc15_41.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_41.8: <bound method> = bound_method %.loc15_41.17, %specific_fn.loc15_41.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc15: init %i32 = call %bound_method.loc15_41.8(%.loc15_41.17)
// CHECK:STDOUT:   assign %two.var, %Int.as.Copy.impl.Op.call.loc15
// CHECK:STDOUT:   %i32.loc15: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %two: ref %i32 = wrapper_binding two, %two.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %two.patt: %pattern_type.d94 = ref_binding_pattern two [concrete = constants.%two.patt]
// CHECK:STDOUT:     %two.var_patt: %pattern_type.d94 = var_pattern %two.patt [concrete = constants.%two.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ref.loc16: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Result.ref.loc16: %Result.type = name_ref Result, imports.%Core.Result.6a4 [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %i32.loc16: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Cpp.ref.loc16: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Exception.ref.loc16: type = name_ref Exception, constants.%Cpp.Exception [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:   %Result.loc16: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:   %.loc16_41: %Result.Success.type.7f0 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Success.ref.loc16: %Result.Success.type.7f0 = name_ref Success, %.loc16_41 [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %one.ref: ref %i32 = name_ref one, %one
// CHECK:STDOUT:   %two.ref: ref %i32 = name_ref two, %two
// CHECK:STDOUT:   %impl.elem1: %.abe = impl_witness_access constants.%AddWith.impl_witness.d3a, element1 [concrete = constants.%Int.as.AddWith.impl.Op.f9e]
// CHECK:STDOUT:   %bound_method.loc16_54.1: <bound method> = bound_method %one.ref, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc16: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.3df]
// CHECK:STDOUT:   %bound_method.loc16_54.2: <bound method> = bound_method %one.ref, %specific_fn.loc16
// CHECK:STDOUT:   %.loc16_50: %i32 = acquire_value %one.ref
// CHECK:STDOUT:   %.loc16_56: %i32 = acquire_value %two.ref
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc16_54.2(%.loc16_50, %.loc16_56)
// CHECK:STDOUT:   %Result.Success.specific_fn.loc16: <specific function> = specific_function %Success.ref.loc16, @Result.Success(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc13_41.3: ref %Result.a3c = splice_block %return.param {}
// CHECK:STDOUT:   %.loc16_54.1: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc16_54.2: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc16_54.1
// CHECK:STDOUT:   %Result.Success.call.loc16: init %Result.a3c to %.loc13_41.3 = call %Result.Success.specific_fn.loc16(%.loc16_54.2)
// CHECK:STDOUT:   %Destroy.facet.loc15_41.3: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc15_41.18: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc15_41.3 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %Destroy.facet.loc15_41.4: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc15_41.19: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc15_41.4 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc15_41.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.7(%.loc15_41.2)
// CHECK:STDOUT:   %Destroy.facet.loc15_3.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc15_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc15_3.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc15_3.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc15_3.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc15_3.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc15_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.8(%two.var)
// CHECK:STDOUT:   %Destroy.facet.loc14_39.5: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc14_39.20: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc14_39.5 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %Destroy.facet.loc14_39.6: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc14_39.21: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc14_39.6 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_39.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.9(%.loc14_39.2)
// CHECK:STDOUT:   %Destroy.facet.loc14_3.5: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc14_3.5: %Destroy.type = converted constants.%i32, %Destroy.facet.loc14_3.5 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc14_3.6: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc14_3.6: %Destroy.type = converted constants.%i32, %Destroy.facet.loc14_3.6 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_3.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.10(%one.var)
// CHECK:STDOUT:   return %Result.Success.call.loc16 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_39.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_39.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_39.3(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc14_39.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc14_39.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc14_39.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc14_39.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc14_39.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc14_39.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_39.4(%self.param: ref %Cpp.Exception) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_39.5(%self.param: ref %tuple.type.b42) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %Cpp.Exception = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc14_39.1: %Destroy.type = facet_value constants.%Cpp.Exception, (constants.%DestroyImpl.impl_witness.c9e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %.loc14_39.1: %Destroy.type = converted constants.%Cpp.Exception, %Destroy.facet.loc14_39.1 [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %Destroy.facet.loc14_39.2: %Destroy.type = facet_value constants.%Cpp.Exception, (constants.%DestroyImpl.impl_witness.c9e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %.loc14_39.2: %Destroy.type = converted constants.%Cpp.Exception, %Destroy.facet.loc14_39.2 [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_39.6(%self.param: ref %.3dd) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_39.7(%self.param: ref %struct_type.discriminant.payload.f0d) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc14_39.1: ref %.3dd = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc14_39.1: %Destroy.type = facet_value constants.%.3dd, (constants.%DestroyImpl.impl_witness.56d, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   %.loc14_39.2: %Destroy.type = converted constants.%.3dd, %Destroy.facet.loc14_39.1 [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   %Destroy.facet.loc14_39.2: %Destroy.type = facet_value constants.%.3dd, (constants.%DestroyImpl.impl_witness.56d, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   %.loc14_39.3: %Destroy.type = converted constants.%.3dd, %Destroy.facet.loc14_39.2 [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_39.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc14_39.1)
// CHECK:STDOUT:   %.loc14_39.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc14_39.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc14_39.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc14_39.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc14_39.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc14_39.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc14_39.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_39.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc14_39.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_39.8(%self.param: ref %ControlFlow.9be) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- member.carbon = $member
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C.417: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C.417 [concrete]
// CHECK:STDOUT:   %c.param_patt: %pattern_type.bbc = value_param_pattern [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.bbc = wrapper_binding_pattern c, %c.param_patt [concrete]
// CHECK:STDOUT:   %ptr.0a2: type = ptr_type %C.417 [concrete]
// CHECK:STDOUT:   %pattern_type.8fa: type = pattern_type %ptr.0a2 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.8fa = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.8fa = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %Result.type: type = parameterized_class_name_type @Result [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Result.generic: %Result.type = struct_value () [concrete]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Result.Failure.type.5a0: type = fn_type @Result.Failure, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Failure.0ba: %Result.Failure.type.5a0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.Success.type.1d4: type = fn_type @Result.Success, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Success.4c8: %Result.Success.type.1d4 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Cpp.Exception: type = class_type @Exception [concrete]
// CHECK:STDOUT:   %Cpp.void: type = class_type @VoidBase [concrete]
// CHECK:STDOUT:   %ptr.00a: type = ptr_type %Cpp.void [concrete]
// CHECK:STDOUT:   %Result.a3c: type = class_type @Result, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %.aa62: Core.Form = init_form %Result.a3c [concrete]
// CHECK:STDOUT:   %pattern_type.941: type = pattern_type %Result.a3c [concrete]
// CHECK:STDOUT:   %return.param_patt.ec5: %pattern_type.941 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.303: %pattern_type.941 = return_slot_pattern %return.param_patt.ec5, %Result.a3c [concrete]
// CHECK:STDOUT:   %M.type: type = fn_type @M [concrete]
// CHECK:STDOUT:   %M.e50: %M.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %tuple.type.b42: type = tuple_type (%Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Success.type.7f0: type = fn_type @Result.Success, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Success.876: %Result.Success.type.7f0 = struct_value () [concrete]
// CHECK:STDOUT:   %Result.Failure.type.db9: type = fn_type @Result.Failure, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Failure.e9d: %Result.Failure.type.db9 = struct_value () [concrete]
// CHECK:STDOUT:   %a.patt.1dd: %pattern_type.d94 = ref_binding_pattern a [concrete]
// CHECK:STDOUT:   %a.var_patt: %pattern_type.d94 = var_pattern %a.patt.1dd [concrete]
// CHECK:STDOUT:   %C.get.cpp_overload_set.type: type = cpp_overload_set_type @C.get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.get.cpp_overload_set.value: %C.get.cpp_overload_set.type = cpp_overload_set_value @C.get.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %ptr.6f9: type = ptr_type %ptr.00a [concrete]
// CHECK:STDOUT:   %get__carbon_catching_thunk.type: type = fn_type @get__carbon_catching_thunk [concrete]
// CHECK:STDOUT:   %get__carbon_catching_thunk: %get__carbon_catching_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.036: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.2bc: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %M.d23: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.802: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%N, %M.d23) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.c0a: %Int.as.EqWith.impl.Equal.type.802 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.9a0: <witness> = impl_witness imports.%EqWith.impl_witness_table.b09, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %EqWith.facet.552: %EqWith.type.2bc = facet_value %i32, (%EqWith.impl_witness.9a0) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ebc: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.552) [concrete]
// CHECK:STDOUT:   %.d01: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ebc, %EqWith.facet.552 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.973: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.42c: %Int.as.EqWith.impl.Equal.type.973 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.eb0: <specific function> = specific_function %Int.as.EqWith.impl.Equal.42c, @Int.as.EqWith.impl.Equal.1(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Result.Success.876, @Result.Success(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Failure.specific_fn.956: <specific function> = specific_function %Result.Failure.e9d, @Result.Failure(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.a33: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.ec5: %Result.as.Try.impl.FromBreak.type.a33 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.0b5: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.a20: %Result.as.Try.impl.Branch.type.0b5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Try.impl_witness.120: <witness> = impl_witness imports.%Try.impl_witness_table, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Try.facet.569: %Try.type = facet_value %Result.a3c, (%Try.impl_witness.120) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.10c: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.569) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.1d2: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.569) [concrete]
// CHECK:STDOUT:   %.0b9: type = fn_type_with_self_type %Try.WithSelf.Branch.type.10c, %Try.facet.569 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.783: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.ac7: %Result.as.Try.impl.Branch.type.783 = struct_value () [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.6e9: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.763: %Result.as.Try.impl.FromBreak.type.6e9 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.9be: type = class_type @ControlFlow, @ControlFlow(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.specific_fn.398: <specific function> = specific_function %Result.as.Try.impl.Branch.ac7, @Result.as.Try.impl.Branch(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %.3dd: type = custom_layout_type {size=8, align=8, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.b42} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.f0d: type = struct_type {.discriminant: %u1, .payload: %.3dd} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M.d23) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.87c: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %.2e1: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.1d2, %Try.facet.569 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Result.as.Try.impl.FromBreak.763, @Result.as.Try.impl.FromBreak(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc23_23.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc23_23.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc23_23.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4aa: %SubobjectDestroy.type = facet_value %Cpp.Exception, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.c9e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.4aa) [concrete]
// CHECK:STDOUT:   %Destroy.facet.f90: %Destroy.type = facet_value %Cpp.Exception, (%DestroyImpl.impl_witness.c9e, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc23_23.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.dfd: %SubobjectDestroy.type = facet_value %.3dd, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.56d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.dfd) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7fd: %Destroy.type = facet_value %.3dd, (%DestroyImpl.impl_witness.56d, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc23_23.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.dc6: %SubobjectDestroy.type = facet_value %ControlFlow.9be, (%custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.3b5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.dc6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.4d2: %Destroy.type = facet_value %ControlFlow.9be, (%DestroyImpl.impl_witness.3b5, %custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %b.patt.f5e: %pattern_type.d94 = ref_binding_pattern b [concrete]
// CHECK:STDOUT:   %b.var_patt: %pattern_type.d94 = var_pattern %b.patt.f5e [concrete]
// CHECK:STDOUT:   %C.mutate.cpp_overload_set.type: type = cpp_overload_set_type @C.mutate.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.mutate.cpp_overload_set.value: %C.mutate.cpp_overload_set.type = cpp_overload_set_value @C.mutate.cpp_overload_set [concrete]
// CHECK:STDOUT:   %mutate__carbon_catching_thunk.type: type = fn_type @mutate__carbon_catching_thunk [concrete]
// CHECK:STDOUT:   %mutate__carbon_catching_thunk: %mutate__carbon_catching_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.2ef: type = generic_interface_type @AddWith [concrete]
// CHECK:STDOUT:   %AddWith.generic: %AddWith.type.2ef = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.ff2: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.543: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.9b8: %Int.as.AddWith.impl.Op.type.543 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.d3a: <witness> = impl_witness imports.%AddWith.impl_witness_table.174, @Int.as.AddWith.impl.d0c(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.06d: %AddWith.type.ff2 = facet_value %i32, (%AddWith.impl_witness.d3a) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.590: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.06d) [concrete]
// CHECK:STDOUT:   %.abe: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.590, %AddWith.facet.06d [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.e40: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.f9e: %Int.as.AddWith.impl.Op.type.e40 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.3df: <specific function> = specific_function %Int.as.AddWith.impl.Op.f9e, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Result = %Core.Result.6a4
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .CppCompat = %CppCompat.f0dbf9.1
// CHECK:STDOUT:     .Try = %Core.Try
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .AddWith = %Core.AddWith
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .C = %C.decl
// CHECK:STDOUT:     .Exception = constants.%Cpp.Exception
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.decl: type = class_decl @C [concrete = constants.%C.417] {} {}
// CHECK:STDOUT:   %Core.Result.6a4: %Result.type = import_ref Core//prelude/types/result, Result, loaded [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %Core.import_ref.5a4: @Result.%Result.Success.type (%Result.Success.type.1d4) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Success (constants.%Result.Success.4c8)]
// CHECK:STDOUT:   %Core.import_ref.c7f: @Result.%Result.Failure.type (%Result.Failure.type.5a0) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Failure (constants.%Result.Failure.0ba)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.CppCompat: <namespace> = import_ref Core//prelude, CppCompat, loaded
// CHECK:STDOUT:   %CppCompat.f0dbf9.1: <namespace> = namespace %Core.CppCompat, [concrete] {
// CHECK:STDOUT:     .Exception = %Core.Exception
// CHECK:STDOUT:     .VoidBase = %Core.VoidBase
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Exception: type = import_ref Core//prelude/types/cpp/exception, Exception, loaded [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:   %C.get.cpp_overload_set.value: %C.get.cpp_overload_set.type = cpp_overload_set_value @C.get.cpp_overload_set [concrete = constants.%C.get.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.Try: type = import_ref Core//prelude/try, Try, loaded [concrete = constants.%Try.type]
// CHECK:STDOUT:   %Core.VoidBase: type = import_ref Core//prelude/types/cpp/void, VoidBase, loaded [concrete = constants.%Cpp.void]
// CHECK:STDOUT:   %get__carbon_catching_thunk.decl: %get__carbon_catching_thunk.type = fn_decl @get__carbon_catching_thunk [concrete = constants.%get__carbon_catching_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.35a: @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.802) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.c0a)]
// CHECK:STDOUT:   %Core.import_ref.6f7 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.b09 = impl_witness_table (%Core.import_ref.35a, %Core.import_ref.6f7), @Int.as.EqWith.impl.add [concrete]
// CHECK:STDOUT:   %Core.import_ref.0b3 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.6e9 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f1b: @Result.as.Try.impl.%Result.as.Try.impl.Branch.type (%Result.as.Try.impl.Branch.type.0b5) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.Branch (constants.%Result.as.Try.impl.Branch.a20)]
// CHECK:STDOUT:   %Core.import_ref.98d: @Result.as.Try.impl.%Result.as.Try.impl.FromBreak.type (%Result.as.Try.impl.FromBreak.type.a33) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.FromBreak (constants.%Result.as.Try.impl.FromBreak.ec5)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.0b3, %Core.import_ref.6e9, %Core.import_ref.f1b, %Core.import_ref.98d), @Result.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %C.mutate.cpp_overload_set.value: %C.mutate.cpp_overload_set.type = cpp_overload_set_value @C.mutate.cpp_overload_set [concrete = constants.%C.mutate.cpp_overload_set.value]
// CHECK:STDOUT:   %mutate__carbon_catching_thunk.decl: %mutate__carbon_catching_thunk.type = fn_decl @mutate__carbon_catching_thunk [concrete = constants.%mutate__carbon_catching_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.AddWith: %AddWith.type.2ef = import_ref Core//prelude/operators/arithmetic, AddWith, loaded [concrete = constants.%AddWith.generic]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.7d7: @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.543) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.9b8)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.174 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.7d7), @Int.as.AddWith.impl.d0c [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %M.decl: %M.type = fn_decl @M [concrete = constants.%M.e50] {
// CHECK:STDOUT:     %c.param_patt: %pattern_type.bbc = value_param_pattern [concrete = constants.%c.param_patt]
// CHECK:STDOUT:     %c.patt: %pattern_type.bbc = wrapper_binding_pattern c, %c.param_patt [concrete = constants.%c.patt]
// CHECK:STDOUT:     %p.param_patt: %pattern_type.8fa = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.8fa = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.941 = out_param_pattern [concrete = constants.%return.param_patt.ec5]
// CHECK:STDOUT:     %return.patt: %pattern_type.941 = return_slot_pattern %return.param_patt, %Result.loc22 [concrete = constants.%return.patt.303]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc22: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Result.ref.loc22: %Result.type = name_ref Result, imports.%Core.Result.6a4 [concrete = constants.%Result.generic]
// CHECK:STDOUT:     %i32.loc22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Cpp.ref.loc22_47: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Exception.ref.loc22: type = name_ref Exception, constants.%Cpp.Exception [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:     %Result.loc22: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:     %.loc22_60.4: Core.Form = init_form %Result.loc22 [concrete = constants.%.aa62]
// CHECK:STDOUT:     %c.param: %C.417 = value_param call_param0
// CHECK:STDOUT:     %.loc22_12: type = splice_block %C.ref.loc22_12 [concrete = constants.%C.417] {
// CHECK:STDOUT:       %Cpp.ref.loc22_9: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %C.ref.loc22_12: type = name_ref C, imports.%C.decl [concrete = constants.%C.417]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %c: %C.417 = wrapper_binding c, %c.param
// CHECK:STDOUT:     %p.param: %ptr.0a2 = value_param call_param1
// CHECK:STDOUT:     %.loc22_24: type = splice_block %ptr [concrete = constants.%ptr.0a2] {
// CHECK:STDOUT:       %Cpp.ref.loc22_19: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %C.ref.loc22_22: type = name_ref C, imports.%C.decl [concrete = constants.%C.417]
// CHECK:STDOUT:       %ptr: type = ptr_type %C.ref.loc22_22 [concrete = constants.%ptr.0a2]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.0a2 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref %Result.a3c = out_param call_param2
// CHECK:STDOUT:     %return: ref %Result.a3c = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @M(%c.param: %C.417, %p.param: %ptr.0a2) -> out %return.param: %Result.a3c {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.var: ref %i32 = var_storage %a.var_patt
// CHECK:STDOUT:   %c.ref: %C.417 = name_ref c, %c
// CHECK:STDOUT:   %get.ref: %C.get.cpp_overload_set.type = name_ref get, imports.%C.get.cpp_overload_set.value [concrete = constants.%C.get.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc23_17: <bound method> = bound_method %c.ref, %get.ref
// CHECK:STDOUT:   %Result.loc23: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:   %.loc23_22.1: ref %i32 = temporary_storage
// CHECK:STDOUT:   %addr.loc23_22.1: %ptr.a17 = addr_of %.loc23_22.1
// CHECK:STDOUT:   %.loc23_22.2: ref %ptr.00a = temporary_storage
// CHECK:STDOUT:   %addr.loc23_22.2: %ptr.6f9 = addr_of %.loc23_22.2
// CHECK:STDOUT:   %get__carbon_catching_thunk.call: init %i32 = call imports.%get__carbon_catching_thunk.decl(%c.ref, %addr.loc23_22.1, %addr.loc23_22.2)
// CHECK:STDOUT:   %int_0.loc23: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc23_22.1: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc23_22.1: <bound method> = bound_method %int_0.loc23, %impl.elem0.loc23_22.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc23_22.1: <specific function> = specific_function %impl.elem0.loc23_22.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc23_22.2: <bound method> = bound_method %int_0.loc23, %specific_fn.loc23_22.1 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_22: init %i32 = call %bound_method.loc23_22.2(%int_0.loc23) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc23_22.3: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_22 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc23_22.4: %i32 = converted %int_0.loc23, %.loc23_22.3 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %impl.elem0.loc23_22.2: %.d01 = impl_witness_access constants.%EqWith.impl_witness.9a0, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.42c]
// CHECK:STDOUT:   %bound_method.loc23_22.3: <bound method> = bound_method %get__carbon_catching_thunk.call, %impl.elem0.loc23_22.2
// CHECK:STDOUT:   %specific_fn.loc23_22.2: <specific function> = specific_function %impl.elem0.loc23_22.2, @Int.as.EqWith.impl.Equal.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.eb0]
// CHECK:STDOUT:   %bound_method.loc23_22.4: <bound method> = bound_method %get__carbon_catching_thunk.call, %specific_fn.loc23_22.2
// CHECK:STDOUT:   %.loc23_22.5: %i32 = value_of_initializer %get__carbon_catching_thunk.call
// CHECK:STDOUT:   %.loc23_22.6: %i32 = converted %get__carbon_catching_thunk.call, %.loc23_22.5
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call.loc23: init bool = call %bound_method.loc23_22.4(%.loc23_22.6, %.loc23_22.4)
// CHECK:STDOUT:   %.loc23_22.7: bool = value_of_initializer %Int.as.EqWith.impl.Equal.call.loc23
// CHECK:STDOUT:   %.loc23_22.8: bool = converted %Int.as.EqWith.impl.Equal.call.loc23, %.loc23_22.7
// CHECK:STDOUT:   %.loc23_22.9: ref %Result.a3c = temporary_storage
// CHECK:STDOUT:   if %.loc23_22.8 br !.loc23_22.1 else br !.loc23_22.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc23_22.1:
// CHECK:STDOUT:   %.loc23_22.10: %i32 = acquire_value %.loc23_22.1
// CHECK:STDOUT:   %.loc23_22.11: %Result.Success.type.7f0 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Success.ref.loc23: %Result.Success.type.7f0 = name_ref Success, %.loc23_22.11 [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Result.Success.specific_fn.loc23: <specific function> = specific_function %Success.ref.loc23, @Result.Success(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc23_22.12: ref %Result.a3c = splice_block %.loc23_22.9 {}
// CHECK:STDOUT:   %Result.Success.call.loc23: init %Result.a3c to %.loc23_22.12 = call %Result.Success.specific_fn.loc23(%.loc23_22.10)
// CHECK:STDOUT:   assign %.loc23_22.9, %Result.Success.call.loc23
// CHECK:STDOUT:   br !.loc23_22.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc23_22.2:
// CHECK:STDOUT:   %.loc23_22.13: %ptr.00a = acquire_value %.loc23_22.2
// CHECK:STDOUT:   %.loc23_22.14: %Cpp.Exception = as_compatible %.loc23_22.13
// CHECK:STDOUT:   %.loc23_22.15: %Cpp.Exception = converted %.loc23_22.13, %.loc23_22.14
// CHECK:STDOUT:   %.loc23_22.16: %Result.Failure.type.db9 = specific_constant imports.%Core.import_ref.c7f, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.e9d]
// CHECK:STDOUT:   %Failure.ref.loc23: %Result.Failure.type.db9 = name_ref Failure, %.loc23_22.16 [concrete = constants.%Result.Failure.e9d]
// CHECK:STDOUT:   %Result.Failure.specific_fn.loc23: <specific function> = specific_function %Failure.ref.loc23, @Result.Failure(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.specific_fn.956]
// CHECK:STDOUT:   %.loc23_22.17: ref %Result.a3c = splice_block %.loc23_22.9 {}
// CHECK:STDOUT:   %Result.Failure.call.loc23: init %Result.a3c to %.loc23_22.17 = call %Result.Failure.specific_fn.loc23(%.loc23_22.15)
// CHECK:STDOUT:   assign %.loc23_22.9, %Result.Failure.call.loc23
// CHECK:STDOUT:   br !.loc23_22.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc23_22.3:
// CHECK:STDOUT:   %.loc23_22.18: %Result.a3c = acquire_value %.loc23_22.9
// CHECK:STDOUT:   %impl.elem2.loc23: %.0b9 = impl_witness_access constants.%Try.impl_witness.120, element2 [concrete = constants.%Result.as.Try.impl.Branch.ac7]
// CHECK:STDOUT:   %bound_method.loc23_23.1: <bound method> = bound_method %.loc23_22.18, %impl.elem2.loc23
// CHECK:STDOUT:   %specific_fn.loc23_23.1: <specific function> = specific_function %impl.elem2.loc23, @Result.as.Try.impl.Branch(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.398]
// CHECK:STDOUT:   %bound_method.loc23_23.2: <bound method> = bound_method %.loc23_22.18, %specific_fn.loc23_23.1
// CHECK:STDOUT:   %.loc23_23.1: ref %ControlFlow.9be = temporary_storage
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.call.loc23: init %ControlFlow.9be to %.loc23_23.1 = call %bound_method.loc23_23.2(%.loc23_22.18)
// CHECK:STDOUT:   %.loc23_23.2: ref %ControlFlow.9be = temporary %.loc23_23.1, %Result.as.Try.impl.Branch.call.loc23
// CHECK:STDOUT:   %int_1.loc23: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc23_23.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc23_23.3: <bound method> = bound_method %int_1.loc23, %impl.elem0.loc23_23.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc23_23.2: <specific function> = specific_function %impl.elem0.loc23_23.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc23_23.4: <bound method> = bound_method %int_1.loc23, %specific_fn.loc23_23.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_23: init %u1 = call %bound_method.loc23_23.4(%int_1.loc23) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc23_23.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_23 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc23_23.4: %u1 = converted %int_1.loc23, %.loc23_23.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc23_23.5: ref %u1 = class_element_access %.loc23_23.2, element0
// CHECK:STDOUT:   %impl.elem0.loc23_23.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc23_23.5: <bound method> = bound_method %.loc23_23.4, %impl.elem0.loc23_23.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc23_23.3: <specific function> = specific_function %impl.elem0.loc23_23.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc23_23.6: <bound method> = bound_method %.loc23_23.4, %specific_fn.loc23_23.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc23_23.6: %u1 = acquire_value %.loc23_23.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc23: init bool = call %bound_method.loc23_23.6(%.loc23_23.4, %.loc23_23.6)
// CHECK:STDOUT:   %.loc23_23.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc23
// CHECK:STDOUT:   %.loc23_23.8: bool = converted %UInt.as.EqWith.impl.Equal.call.loc23, %.loc23_23.7
// CHECK:STDOUT:   if %.loc23_23.8 br !.loc23_23.1 else br !.loc23_23.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc23_23.1:
// CHECK:STDOUT:   %.loc23_23.9: ref %.3dd = class_element_access %.loc23_23.2, element1
// CHECK:STDOUT:   %.loc23_23.10: ref %tuple.type.b42 = class_element_access %.loc23_23.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc23_23.1: ref %Cpp.Exception = tuple_access %.loc23_23.10, element0
// CHECK:STDOUT:   %.loc23_23.11: %Cpp.Exception = acquire_value %tuple.elem0.loc23_23.1
// CHECK:STDOUT:   %Try.facet.loc23: %Try.type = facet_value constants.%Result.a3c, (constants.%Try.impl_witness.120) [concrete = constants.%Try.facet.569]
// CHECK:STDOUT:   %.loc23_23.12: %Try.type = converted constants.%Result.a3c, %Try.facet.loc23 [concrete = constants.%Try.facet.569]
// CHECK:STDOUT:   %impl.elem3.loc23: %.2e1 = impl_witness_access constants.%Try.impl_witness.120, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.763]
// CHECK:STDOUT:   %specific_fn.loc23_23.4: <specific function> = specific_function %impl.elem3.loc23, @Result.as.Try.impl.FromBreak(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc22_60.1: ref %Result.a3c = splice_block %return.param {}
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.call.loc23: init %Result.a3c to %.loc22_60.1 = call %specific_fn.loc23_23.4(%.loc23_23.11)
// CHECK:STDOUT:   %Destroy.facet.loc23_23.1: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc23_23.13: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc23_23.1 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %Destroy.facet.loc23_23.2: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc23_23.14: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc23_23.2 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc23_23.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc23_23.2)
// CHECK:STDOUT:   %Destroy.facet.loc23_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc23_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc23_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc23_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc23_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc23_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc23_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%a.var)
// CHECK:STDOUT:   return %Result.as.Try.impl.FromBreak.call.loc23 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc23_23.2:
// CHECK:STDOUT:   %.loc23_23.15: ref %.3dd = class_element_access %.loc23_23.2, element1
// CHECK:STDOUT:   %.loc23_23.16: ref %tuple.type.294 = class_element_access %.loc23_23.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc23_23.2: ref %i32 = tuple_access %.loc23_23.16, element0
// CHECK:STDOUT:   %.loc23_23.17: %i32 = acquire_value %tuple.elem0.loc23_23.2
// CHECK:STDOUT:   %impl.elem0.loc23_23.3: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc23_23.7: <bound method> = bound_method %.loc23_23.17, %impl.elem0.loc23_23.3
// CHECK:STDOUT:   %specific_fn.loc23_23.5: <specific function> = specific_function %impl.elem0.loc23_23.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc23_23.8: <bound method> = bound_method %.loc23_23.17, %specific_fn.loc23_23.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc23: init %i32 = call %bound_method.loc23_23.8(%.loc23_23.17)
// CHECK:STDOUT:   assign %a.var, %Int.as.Copy.impl.Op.call.loc23
// CHECK:STDOUT:   %i32.loc23: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %a: ref %i32 = wrapper_binding a, %a.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.d94 = ref_binding_pattern a [concrete = constants.%a.patt.1dd]
// CHECK:STDOUT:     %a.var_patt: %pattern_type.d94 = var_pattern %a.patt [concrete = constants.%a.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b.var: ref %i32 = var_storage %b.var_patt
// CHECK:STDOUT:   %p.ref: %ptr.0a2 = name_ref p, %p
// CHECK:STDOUT:   %.loc24_17: ref %C.417 = deref %p.ref
// CHECK:STDOUT:   %mutate.ref: %C.mutate.cpp_overload_set.type = name_ref mutate, imports.%C.mutate.cpp_overload_set.value [concrete = constants.%C.mutate.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc24_17: <bound method> = bound_method %.loc24_17, %mutate.ref
// CHECK:STDOUT:   %Result.loc24: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:   %.loc24_26.1: ref %i32 = temporary_storage
// CHECK:STDOUT:   %addr.loc24_26.1: %ptr.a17 = addr_of %.loc24_26.1
// CHECK:STDOUT:   %.loc24_26.2: ref %ptr.00a = temporary_storage
// CHECK:STDOUT:   %addr.loc24_26.2: %ptr.6f9 = addr_of %.loc24_26.2
// CHECK:STDOUT:   %mutate__carbon_catching_thunk.call: init %i32 = call imports.%mutate__carbon_catching_thunk.decl(%.loc24_17, %addr.loc24_26.1, %addr.loc24_26.2)
// CHECK:STDOUT:   %int_0.loc24: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc24_26.1: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc24_26.1: <bound method> = bound_method %int_0.loc24, %impl.elem0.loc24_26.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc24_26.1: <specific function> = specific_function %impl.elem0.loc24_26.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc24_26.2: <bound method> = bound_method %int_0.loc24, %specific_fn.loc24_26.1 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24_26: init %i32 = call %bound_method.loc24_26.2(%int_0.loc24) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc24_26.3: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24_26 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc24_26.4: %i32 = converted %int_0.loc24, %.loc24_26.3 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %impl.elem0.loc24_26.2: %.d01 = impl_witness_access constants.%EqWith.impl_witness.9a0, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.42c]
// CHECK:STDOUT:   %bound_method.loc24_26.3: <bound method> = bound_method %mutate__carbon_catching_thunk.call, %impl.elem0.loc24_26.2
// CHECK:STDOUT:   %specific_fn.loc24_26.2: <specific function> = specific_function %impl.elem0.loc24_26.2, @Int.as.EqWith.impl.Equal.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.eb0]
// CHECK:STDOUT:   %bound_method.loc24_26.4: <bound method> = bound_method %mutate__carbon_catching_thunk.call, %specific_fn.loc24_26.2
// CHECK:STDOUT:   %.loc24_26.5: %i32 = value_of_initializer %mutate__carbon_catching_thunk.call
// CHECK:STDOUT:   %.loc24_26.6: %i32 = converted %mutate__carbon_catching_thunk.call, %.loc24_26.5
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call.loc24: init bool = call %bound_method.loc24_26.4(%.loc24_26.6, %.loc24_26.4)
// CHECK:STDOUT:   %.loc24_26.7: bool = value_of_initializer %Int.as.EqWith.impl.Equal.call.loc24
// CHECK:STDOUT:   %.loc24_26.8: bool = converted %Int.as.EqWith.impl.Equal.call.loc24, %.loc24_26.7
// CHECK:STDOUT:   %.loc24_26.9: ref %Result.a3c = temporary_storage
// CHECK:STDOUT:   if %.loc24_26.8 br !.loc24_26.1 else br !.loc24_26.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc24_26.1:
// CHECK:STDOUT:   %.loc24_26.10: %i32 = acquire_value %.loc24_26.1
// CHECK:STDOUT:   %.loc24_26.11: %Result.Success.type.7f0 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Success.ref.loc24: %Result.Success.type.7f0 = name_ref Success, %.loc24_26.11 [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Result.Success.specific_fn.loc24: <specific function> = specific_function %Success.ref.loc24, @Result.Success(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc24_26.12: ref %Result.a3c = splice_block %.loc24_26.9 {}
// CHECK:STDOUT:   %Result.Success.call.loc24: init %Result.a3c to %.loc24_26.12 = call %Result.Success.specific_fn.loc24(%.loc24_26.10)
// CHECK:STDOUT:   assign %.loc24_26.9, %Result.Success.call.loc24
// CHECK:STDOUT:   br !.loc24_26.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc24_26.2:
// CHECK:STDOUT:   %.loc24_26.13: %ptr.00a = acquire_value %.loc24_26.2
// CHECK:STDOUT:   %.loc24_26.14: %Cpp.Exception = as_compatible %.loc24_26.13
// CHECK:STDOUT:   %.loc24_26.15: %Cpp.Exception = converted %.loc24_26.13, %.loc24_26.14
// CHECK:STDOUT:   %.loc24_26.16: %Result.Failure.type.db9 = specific_constant imports.%Core.import_ref.c7f, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.e9d]
// CHECK:STDOUT:   %Failure.ref.loc24: %Result.Failure.type.db9 = name_ref Failure, %.loc24_26.16 [concrete = constants.%Result.Failure.e9d]
// CHECK:STDOUT:   %Result.Failure.specific_fn.loc24: <specific function> = specific_function %Failure.ref.loc24, @Result.Failure(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.specific_fn.956]
// CHECK:STDOUT:   %.loc24_26.17: ref %Result.a3c = splice_block %.loc24_26.9 {}
// CHECK:STDOUT:   %Result.Failure.call.loc24: init %Result.a3c to %.loc24_26.17 = call %Result.Failure.specific_fn.loc24(%.loc24_26.15)
// CHECK:STDOUT:   assign %.loc24_26.9, %Result.Failure.call.loc24
// CHECK:STDOUT:   br !.loc24_26.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc24_26.3:
// CHECK:STDOUT:   %.loc24_26.18: %Result.a3c = acquire_value %.loc24_26.9
// CHECK:STDOUT:   %impl.elem2.loc24: %.0b9 = impl_witness_access constants.%Try.impl_witness.120, element2 [concrete = constants.%Result.as.Try.impl.Branch.ac7]
// CHECK:STDOUT:   %bound_method.loc24_27.1: <bound method> = bound_method %.loc24_26.18, %impl.elem2.loc24
// CHECK:STDOUT:   %specific_fn.loc24_27.1: <specific function> = specific_function %impl.elem2.loc24, @Result.as.Try.impl.Branch(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.398]
// CHECK:STDOUT:   %bound_method.loc24_27.2: <bound method> = bound_method %.loc24_26.18, %specific_fn.loc24_27.1
// CHECK:STDOUT:   %.loc24_27.1: ref %ControlFlow.9be = temporary_storage
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.call.loc24: init %ControlFlow.9be to %.loc24_27.1 = call %bound_method.loc24_27.2(%.loc24_26.18)
// CHECK:STDOUT:   %.loc24_27.2: ref %ControlFlow.9be = temporary %.loc24_27.1, %Result.as.Try.impl.Branch.call.loc24
// CHECK:STDOUT:   %int_1.loc24: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc24_27.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc24_27.3: <bound method> = bound_method %int_1.loc24, %impl.elem0.loc24_27.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc24_27.2: <specific function> = specific_function %impl.elem0.loc24_27.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc24_27.4: <bound method> = bound_method %int_1.loc24, %specific_fn.loc24_27.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24_27: init %u1 = call %bound_method.loc24_27.4(%int_1.loc24) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc24_27.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24_27 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc24_27.4: %u1 = converted %int_1.loc24, %.loc24_27.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc24_27.5: ref %u1 = class_element_access %.loc24_27.2, element0
// CHECK:STDOUT:   %impl.elem0.loc24_27.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc24_27.5: <bound method> = bound_method %.loc24_27.4, %impl.elem0.loc24_27.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc24_27.3: <specific function> = specific_function %impl.elem0.loc24_27.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc24_27.6: <bound method> = bound_method %.loc24_27.4, %specific_fn.loc24_27.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc24_27.6: %u1 = acquire_value %.loc24_27.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc24: init bool = call %bound_method.loc24_27.6(%.loc24_27.4, %.loc24_27.6)
// CHECK:STDOUT:   %.loc24_27.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc24
// CHECK:STDOUT:   %.loc24_27.8: bool = converted %UInt.as.EqWith.impl.Equal.call.loc24, %.loc24_27.7
// CHECK:STDOUT:   if %.loc24_27.8 br !.loc24_27.1 else br !.loc24_27.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc24_27.1:
// CHECK:STDOUT:   %.loc24_27.9: ref %.3dd = class_element_access %.loc24_27.2, element1
// CHECK:STDOUT:   %.loc24_27.10: ref %tuple.type.b42 = class_element_access %.loc24_27.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc24_27.1: ref %Cpp.Exception = tuple_access %.loc24_27.10, element0
// CHECK:STDOUT:   %.loc24_27.11: %Cpp.Exception = acquire_value %tuple.elem0.loc24_27.1
// CHECK:STDOUT:   %Try.facet.loc24: %Try.type = facet_value constants.%Result.a3c, (constants.%Try.impl_witness.120) [concrete = constants.%Try.facet.569]
// CHECK:STDOUT:   %.loc24_27.12: %Try.type = converted constants.%Result.a3c, %Try.facet.loc24 [concrete = constants.%Try.facet.569]
// CHECK:STDOUT:   %impl.elem3.loc24: %.2e1 = impl_witness_access constants.%Try.impl_witness.120, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.763]
// CHECK:STDOUT:   %specific_fn.loc24_27.4: <specific function> = specific_function %impl.elem3.loc24, @Result.as.Try.impl.FromBreak(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc22_60.2: ref %Result.a3c = splice_block %return.param {}
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.call.loc24: init %Result.a3c to %.loc22_60.2 = call %specific_fn.loc24_27.4(%.loc24_27.11)
// CHECK:STDOUT:   %Destroy.facet.loc24_27.1: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc24_27.13: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc24_27.1 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %Destroy.facet.loc24_27.2: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc24_27.14: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc24_27.2 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc24_27.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc24_27.2)
// CHECK:STDOUT:   %Destroy.facet.loc24_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc24_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc24_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc24_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc24_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc24_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc24_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%b.var)
// CHECK:STDOUT:   %Destroy.facet.loc23_23.3: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc23_23.18: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc23_23.3 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %Destroy.facet.loc23_23.4: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc23_23.19: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc23_23.4 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc23_23.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc23_23.2)
// CHECK:STDOUT:   %Destroy.facet.loc23_3.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc23_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc23_3.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc23_3.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc23_3.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc23_3.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc23_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%a.var)
// CHECK:STDOUT:   return %Result.as.Try.impl.FromBreak.call.loc24 to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc24_27.2:
// CHECK:STDOUT:   %.loc24_27.15: ref %.3dd = class_element_access %.loc24_27.2, element1
// CHECK:STDOUT:   %.loc24_27.16: ref %tuple.type.294 = class_element_access %.loc24_27.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc24_27.2: ref %i32 = tuple_access %.loc24_27.16, element0
// CHECK:STDOUT:   %.loc24_27.17: %i32 = acquire_value %tuple.elem0.loc24_27.2
// CHECK:STDOUT:   %impl.elem0.loc24_27.3: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc24_27.7: <bound method> = bound_method %.loc24_27.17, %impl.elem0.loc24_27.3
// CHECK:STDOUT:   %specific_fn.loc24_27.5: <specific function> = specific_function %impl.elem0.loc24_27.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc24_27.8: <bound method> = bound_method %.loc24_27.17, %specific_fn.loc24_27.5
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc24: init %i32 = call %bound_method.loc24_27.8(%.loc24_27.17)
// CHECK:STDOUT:   assign %b.var, %Int.as.Copy.impl.Op.call.loc24
// CHECK:STDOUT:   %i32.loc24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %b: ref %i32 = wrapper_binding b, %b.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.d94 = ref_binding_pattern b [concrete = constants.%b.patt.f5e]
// CHECK:STDOUT:     %b.var_patt: %pattern_type.d94 = var_pattern %b.patt [concrete = constants.%b.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ref.loc25: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Result.ref.loc25: %Result.type = name_ref Result, imports.%Core.Result.6a4 [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %i32.loc25: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Cpp.ref.loc25: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Exception.ref.loc25: type = name_ref Exception, constants.%Cpp.Exception [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:   %Result.loc25: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:   %.loc25_41: %Result.Success.type.7f0 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Success.ref.loc25: %Result.Success.type.7f0 = name_ref Success, %.loc25_41 [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %a.ref: ref %i32 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: ref %i32 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1: %.abe = impl_witness_access constants.%AddWith.impl_witness.d3a, element1 [concrete = constants.%Int.as.AddWith.impl.Op.f9e]
// CHECK:STDOUT:   %bound_method.loc25_52.1: <bound method> = bound_method %a.ref, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc25: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.3df]
// CHECK:STDOUT:   %bound_method.loc25_52.2: <bound method> = bound_method %a.ref, %specific_fn.loc25
// CHECK:STDOUT:   %.loc25_50: %i32 = acquire_value %a.ref
// CHECK:STDOUT:   %.loc25_54: %i32 = acquire_value %b.ref
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc25_52.2(%.loc25_50, %.loc25_54)
// CHECK:STDOUT:   %Result.Success.specific_fn.loc25: <specific function> = specific_function %Success.ref.loc25, @Result.Success(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc22_60.3: ref %Result.a3c = splice_block %return.param {}
// CHECK:STDOUT:   %.loc25_52.1: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc25_52.2: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc25_52.1
// CHECK:STDOUT:   %Result.Success.call.loc25: init %Result.a3c to %.loc22_60.3 = call %Result.Success.specific_fn.loc25(%.loc25_52.2)
// CHECK:STDOUT:   %Destroy.facet.loc24_27.3: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc24_27.18: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc24_27.3 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %Destroy.facet.loc24_27.4: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc24_27.19: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc24_27.4 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc24_27.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.7(%.loc24_27.2)
// CHECK:STDOUT:   %Destroy.facet.loc24_3.3: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc24_3.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc24_3.3 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc24_3.4: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc24_3.4: %Destroy.type = converted constants.%i32, %Destroy.facet.loc24_3.4 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc24_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.8(%b.var)
// CHECK:STDOUT:   %Destroy.facet.loc23_23.5: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc23_23.20: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc23_23.5 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %Destroy.facet.loc23_23.6: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc23_23.21: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc23_23.6 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc23_23.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.9(%.loc23_23.2)
// CHECK:STDOUT:   %Destroy.facet.loc23_3.5: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc23_3.5: %Destroy.type = converted constants.%i32, %Destroy.facet.loc23_3.5 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc23_3.6: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc23_3.6: %Destroy.type = converted constants.%i32, %Destroy.facet.loc23_3.6 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc23_3.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.10(%a.var)
// CHECK:STDOUT:   return %Result.Success.call.loc25 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_23.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_23.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_23.3(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc23_23.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc23_23.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc23_23.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc23_23.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc23_23.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc23_23.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_23.4(%self.param: ref %Cpp.Exception) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_23.5(%self.param: ref %tuple.type.b42) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %Cpp.Exception = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc23_23.1: %Destroy.type = facet_value constants.%Cpp.Exception, (constants.%DestroyImpl.impl_witness.c9e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %.loc23_23.1: %Destroy.type = converted constants.%Cpp.Exception, %Destroy.facet.loc23_23.1 [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %Destroy.facet.loc23_23.2: %Destroy.type = facet_value constants.%Cpp.Exception, (constants.%DestroyImpl.impl_witness.c9e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %.loc23_23.2: %Destroy.type = converted constants.%Cpp.Exception, %Destroy.facet.loc23_23.2 [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_23.6(%self.param: ref %.3dd) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_23.7(%self.param: ref %struct_type.discriminant.payload.f0d) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc23_23.1: ref %.3dd = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc23_23.1: %Destroy.type = facet_value constants.%.3dd, (constants.%DestroyImpl.impl_witness.56d, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   %.loc23_23.2: %Destroy.type = converted constants.%.3dd, %Destroy.facet.loc23_23.1 [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   %Destroy.facet.loc23_23.2: %Destroy.type = facet_value constants.%.3dd, (constants.%DestroyImpl.impl_witness.56d, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   %.loc23_23.3: %Destroy.type = converted constants.%.3dd, %Destroy.facet.loc23_23.2 [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc23_23.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc23_23.1)
// CHECK:STDOUT:   %.loc23_23.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc23_23.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc23_23.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc23_23.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc23_23.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc23_23.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc23_23.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc23_23.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc23_23.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_23.8(%self.param: ref %ControlFlow.9be) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- reserved_name.carbon = $reserved_name
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Result.type: type = parameterized_class_name_type @Result [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Result.generic: %Result.type = struct_value () [concrete]
// CHECK:STDOUT:   %E: type = symbolic_binding E, 1 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Result.Failure.type.5a0: type = fn_type @Result.Failure, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Failure.0ba: %Result.Failure.type.5a0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.Success.type.1d4: type = fn_type @Result.Success, @Result(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.Success.4c8: %Result.Success.type.1d4 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Cpp.Exception: type = class_type @Exception [concrete]
// CHECK:STDOUT:   %Cpp.void: type = class_type @VoidBase [concrete]
// CHECK:STDOUT:   %ptr.00a: type = ptr_type %Cpp.void [concrete]
// CHECK:STDOUT:   %Result.a3c: type = class_type @Result, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %.aa62: Core.Form = init_form %Result.a3c [concrete]
// CHECK:STDOUT:   %pattern_type.941: type = pattern_type %Result.a3c [concrete]
// CHECK:STDOUT:   %return.param_patt.ec5: %pattern_type.941 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.303: %pattern_type.941 = return_slot_pattern %return.param_patt.ec5, %Result.a3c [concrete]
// CHECK:STDOUT:   %R.type: type = fn_type @R [concrete]
// CHECK:STDOUT:   %R: %R.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %tuple.type.b42: type = tuple_type (%Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Success.type.7f0: type = fn_type @Result.Success, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Success.876: %Result.Success.type.7f0 = struct_value () [concrete]
// CHECK:STDOUT:   %Result.Failure.type.db9: type = fn_type @Result.Failure, @Result(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Failure.e9d: %Result.Failure.type.db9 = struct_value () [concrete]
// CHECK:STDOUT:   %may_throw_int.cpp_overload_set.type: type = cpp_overload_set_type @may_throw_int.cpp_overload_set [concrete]
// CHECK:STDOUT:   %may_throw_int.cpp_overload_set.value: %may_throw_int.cpp_overload_set.type = cpp_overload_set_value @may_throw_int.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Try.type: type = facet_type <@Try> [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %ptr.6f9: type = ptr_type %ptr.00a [concrete]
// CHECK:STDOUT:   %may_throw_int__carbon_catching_thunk.type: type = fn_type @may_throw_int__carbon_catching_thunk [concrete]
// CHECK:STDOUT:   %may_throw_int__carbon_catching_thunk: %may_throw_int__carbon_catching_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.036: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.2bc: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.802: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%N, %M) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.c0a: %Int.as.EqWith.impl.Equal.type.802 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.9a0: <witness> = impl_witness imports.%EqWith.impl_witness_table.b09, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %EqWith.facet.552: %EqWith.type.2bc = facet_value %i32, (%EqWith.impl_witness.9a0) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ebc: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.552) [concrete]
// CHECK:STDOUT:   %.d01: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ebc, %EqWith.facet.552 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.type.973: type = fn_type @Int.as.EqWith.impl.Equal.1, @Int.as.EqWith.impl.add(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.42c: %Int.as.EqWith.impl.Equal.type.973 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.specific_fn.eb0: <specific function> = specific_function %Int.as.EqWith.impl.Equal.42c, @Int.as.EqWith.impl.Equal.1(%int_32, %int_32) [concrete]
// CHECK:STDOUT:   %Result.Success.specific_fn: <specific function> = specific_function %Result.Success.876, @Result.Success(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.Failure.specific_fn.956: <specific function> = specific_function %Result.Failure.e9d, @Result.Failure(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.a33: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.ec5: %Result.as.Try.impl.FromBreak.type.a33 = struct_value () [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.0b5: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%T.67d, %E) [symbolic]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.a20: %Result.as.Try.impl.Branch.type.0b5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Try.impl_witness.120: <witness> = impl_witness imports.%Try.impl_witness_table, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Try.facet.569: %Try.type = facet_value %Result.a3c, (%Try.impl_witness.120) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.Branch.type.10c: type = fn_type @Try.WithSelf.Branch, @Try.WithSelf(%Try.facet.569) [concrete]
// CHECK:STDOUT:   %Try.WithSelf.FromBreak.type.1d2: type = fn_type @Try.WithSelf.FromBreak, @Try.WithSelf(%Try.facet.569) [concrete]
// CHECK:STDOUT:   %.0b9: type = fn_type_with_self_type %Try.WithSelf.Branch.type.10c, %Try.facet.569 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.type.783: type = fn_type @Result.as.Try.impl.Branch, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.ac7: %Result.as.Try.impl.Branch.type.783 = struct_value () [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.type.6e9: type = fn_type @Result.as.Try.impl.FromBreak, @Result.as.Try.impl(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.763: %Result.as.Try.impl.FromBreak.type.6e9 = struct_value () [concrete]
// CHECK:STDOUT:   %ControlFlow.9be: type = class_type @ControlFlow, @ControlFlow(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.specific_fn.398: <specific function> = specific_function %Result.as.Try.impl.Branch.ac7, @Result.as.Try.impl.Branch(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %.3dd: type = custom_layout_type {size=8, align=8, .Continue@0: %tuple.type.294, .Break@0: %tuple.type.b42} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.f0d: type = struct_type {.discriminant: %u1, .payload: %.3dd} [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.87c: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %.2e1: type = fn_type_with_self_type %Try.WithSelf.FromBreak.type.1d2, %Try.facet.569 [concrete]
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.specific_fn: <specific function> = specific_function %Result.as.Try.impl.FromBreak.763, @Result.as.Try.impl.FromBreak(%i32, %Cpp.Exception) [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc31_69.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc31_69.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc31_69.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4aa: %SubobjectDestroy.type = facet_value %Cpp.Exception, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.c9e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.4aa) [concrete]
// CHECK:STDOUT:   %Destroy.facet.f90: %Destroy.type = facet_value %Cpp.Exception, (%DestroyImpl.impl_witness.c9e, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc31_69.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.dfd: %SubobjectDestroy.type = facet_value %.3dd, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.56d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.dfd) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7fd: %Destroy.type = facet_value %.3dd, (%DestroyImpl.impl_witness.56d, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc31_69.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.dc6: %SubobjectDestroy.type = facet_value %ControlFlow.9be, (%custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.3b5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.dc6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.4d2: %Destroy.type = facet_value %ControlFlow.9be, (%DestroyImpl.impl_witness.3b5, %custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Result = %Core.Result
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .CppCompat = %CppCompat.f0dbf9.1
// CHECK:STDOUT:     .Try = %Core.Try
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Exception = constants.%Cpp.Exception
// CHECK:STDOUT:     .may_throw_int = %may_throw_int.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Result: %Result.type = import_ref Core//prelude/types/result, Result, loaded [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %Core.import_ref.5a4: @Result.%Result.Success.type (%Result.Success.type.1d4) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Success (constants.%Result.Success.4c8)]
// CHECK:STDOUT:   %Core.import_ref.c7f: @Result.%Result.Failure.type (%Result.Failure.type.5a0) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.%Result.Failure (constants.%Result.Failure.0ba)]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.CppCompat: <namespace> = import_ref Core//prelude, CppCompat, loaded
// CHECK:STDOUT:   %CppCompat.f0dbf9.1: <namespace> = namespace %Core.CppCompat, [concrete] {
// CHECK:STDOUT:     .Exception = %Core.Exception
// CHECK:STDOUT:     .VoidBase = %Core.VoidBase
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Exception: type = import_ref Core//prelude/types/cpp/exception, Exception, loaded [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:   %may_throw_int.cpp_overload_set.value: %may_throw_int.cpp_overload_set.type = cpp_overload_set_value @may_throw_int.cpp_overload_set [concrete = constants.%may_throw_int.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.Try: type = import_ref Core//prelude/try, Try, loaded [concrete = constants.%Try.type]
// CHECK:STDOUT:   %Core.VoidBase: type = import_ref Core//prelude/types/cpp/void, VoidBase, loaded [concrete = constants.%Cpp.void]
// CHECK:STDOUT:   %may_throw_int__carbon_catching_thunk.decl: %may_throw_int__carbon_catching_thunk.type = fn_decl @may_throw_int__carbon_catching_thunk [concrete = constants.%may_throw_int__carbon_catching_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Core.import_ref.35a: @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal.type (%Int.as.EqWith.impl.Equal.type.802) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.add.%Int.as.EqWith.impl.Equal (constants.%Int.as.EqWith.impl.Equal.c0a)]
// CHECK:STDOUT:   %Core.import_ref.6f7 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.b09 = impl_witness_table (%Core.import_ref.35a, %Core.import_ref.6f7), @Int.as.EqWith.impl.add [concrete]
// CHECK:STDOUT:   %Core.import_ref.0b3 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.6e9 = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f1b: @Result.as.Try.impl.%Result.as.Try.impl.Branch.type (%Result.as.Try.impl.Branch.type.0b5) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.Branch (constants.%Result.as.Try.impl.Branch.a20)]
// CHECK:STDOUT:   %Core.import_ref.98d: @Result.as.Try.impl.%Result.as.Try.impl.FromBreak.type (%Result.as.Try.impl.FromBreak.type.a33) = import_ref Core//prelude/types/result, loc{{\d+_\d+}}, loaded [symbolic = @Result.as.Try.impl.%Result.as.Try.impl.FromBreak (constants.%Result.as.Try.impl.FromBreak.ec5)]
// CHECK:STDOUT:   %Try.impl_witness_table = impl_witness_table (%Core.import_ref.0b3, %Core.import_ref.6e9, %Core.import_ref.f1b, %Core.import_ref.98d), @Result.as.Try.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %R.decl: %R.type = fn_decl @R [concrete = constants.%R] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.941 = out_param_pattern [concrete = constants.%return.param_patt.ec5]
// CHECK:STDOUT:     %return.patt: %pattern_type.941 = return_slot_pattern %return.param_patt, %Result.loc30 [concrete = constants.%return.patt.303]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Core.ref.loc30: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Result.ref.loc30: %Result.type = name_ref Result, imports.%Core.Result [concrete = constants.%Result.generic]
// CHECK:STDOUT:     %i32.loc30: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Cpp.ref.loc30: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Exception.ref.loc30: type = name_ref Exception, constants.%Cpp.Exception [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:     %Result.loc30: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:     %.loc30_41.3: Core.Form = init_form %Result.loc30 [concrete = constants.%.aa62]
// CHECK:STDOUT:     %return.param: ref %Result.a3c = out_param call_param0
// CHECK:STDOUT:     %return: ref %Result.a3c = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @R() -> out %return.param: %Result.a3c {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Core.ref.loc31: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Result.ref.loc31: %Result.type = name_ref Result, imports.%Core.Result [concrete = constants.%Result.generic]
// CHECK:STDOUT:   %i32.loc31: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Cpp.ref.loc31_27: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Exception.ref.loc31: type = name_ref Exception, constants.%Cpp.Exception [concrete = constants.%Cpp.Exception]
// CHECK:STDOUT:   %Result.loc31_40: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:   %.loc31_41: %Result.Success.type.7f0 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Success.ref.loc31_41: %Result.Success.type.7f0 = name_ref Success, %.loc31_41 [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Cpp.ref.loc31_50: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %may_throw_int.ref: %may_throw_int.cpp_overload_set.type = name_ref may_throw_int, imports.%may_throw_int.cpp_overload_set.value [concrete = constants.%may_throw_int.cpp_overload_set.value]
// CHECK:STDOUT:   %Result.loc31_68: type = class_type @Result, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.a3c]
// CHECK:STDOUT:   %.loc31_68.1: ref %i32 = temporary_storage
// CHECK:STDOUT:   %addr.loc31_68.1: %ptr.a17 = addr_of %.loc31_68.1
// CHECK:STDOUT:   %.loc31_68.2: ref %ptr.00a = temporary_storage
// CHECK:STDOUT:   %addr.loc31_68.2: %ptr.6f9 = addr_of %.loc31_68.2
// CHECK:STDOUT:   %may_throw_int__carbon_catching_thunk.call: init %i32 = call imports.%may_throw_int__carbon_catching_thunk.decl(%addr.loc31_68.1, %addr.loc31_68.2)
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc31_68.1: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc31_68.1: <bound method> = bound_method %int_0, %impl.elem0.loc31_68.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc31_68.1: <specific function> = specific_function %impl.elem0.loc31_68.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc31_68.2: <bound method> = bound_method %int_0, %specific_fn.loc31_68.1 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc31_68: init %i32 = call %bound_method.loc31_68.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc31_68.3: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc31_68 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc31_68.4: %i32 = converted %int_0, %.loc31_68.3 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %impl.elem0.loc31_68.2: %.d01 = impl_witness_access constants.%EqWith.impl_witness.9a0, element0 [concrete = constants.%Int.as.EqWith.impl.Equal.42c]
// CHECK:STDOUT:   %bound_method.loc31_68.3: <bound method> = bound_method %may_throw_int__carbon_catching_thunk.call, %impl.elem0.loc31_68.2
// CHECK:STDOUT:   %specific_fn.loc31_68.2: <specific function> = specific_function %impl.elem0.loc31_68.2, @Int.as.EqWith.impl.Equal.1(constants.%int_32, constants.%int_32) [concrete = constants.%Int.as.EqWith.impl.Equal.specific_fn.eb0]
// CHECK:STDOUT:   %bound_method.loc31_68.4: <bound method> = bound_method %may_throw_int__carbon_catching_thunk.call, %specific_fn.loc31_68.2
// CHECK:STDOUT:   %.loc31_68.5: %i32 = value_of_initializer %may_throw_int__carbon_catching_thunk.call
// CHECK:STDOUT:   %.loc31_68.6: %i32 = converted %may_throw_int__carbon_catching_thunk.call, %.loc31_68.5
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc31_68.4(%.loc31_68.6, %.loc31_68.4)
// CHECK:STDOUT:   %.loc31_68.7: bool = value_of_initializer %Int.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc31_68.8: bool = converted %Int.as.EqWith.impl.Equal.call, %.loc31_68.7
// CHECK:STDOUT:   %.loc31_68.9: ref %Result.a3c = temporary_storage
// CHECK:STDOUT:   if %.loc31_68.8 br !.loc31_68.1 else br !.loc31_68.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc31_68.1:
// CHECK:STDOUT:   %.loc31_68.10: %i32 = acquire_value %.loc31_68.1
// CHECK:STDOUT:   %.loc31_68.11: %Result.Success.type.7f0 = specific_constant imports.%Core.import_ref.5a4, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Success.ref.loc31_68: %Result.Success.type.7f0 = name_ref Success, %.loc31_68.11 [concrete = constants.%Result.Success.876]
// CHECK:STDOUT:   %Result.Success.specific_fn.loc31_68: <specific function> = specific_function %Success.ref.loc31_68, @Result.Success(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc31_68.12: ref %Result.a3c = splice_block %.loc31_68.9 {}
// CHECK:STDOUT:   %Result.Success.call.loc31_68: init %Result.a3c to %.loc31_68.12 = call %Result.Success.specific_fn.loc31_68(%.loc31_68.10)
// CHECK:STDOUT:   assign %.loc31_68.9, %Result.Success.call.loc31_68
// CHECK:STDOUT:   br !.loc31_68.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc31_68.2:
// CHECK:STDOUT:   %.loc31_68.13: %ptr.00a = acquire_value %.loc31_68.2
// CHECK:STDOUT:   %.loc31_68.14: %Cpp.Exception = as_compatible %.loc31_68.13
// CHECK:STDOUT:   %.loc31_68.15: %Cpp.Exception = converted %.loc31_68.13, %.loc31_68.14
// CHECK:STDOUT:   %.loc31_68.16: %Result.Failure.type.db9 = specific_constant imports.%Core.import_ref.c7f, @Result(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.e9d]
// CHECK:STDOUT:   %Failure.ref: %Result.Failure.type.db9 = name_ref Failure, %.loc31_68.16 [concrete = constants.%Result.Failure.e9d]
// CHECK:STDOUT:   %Result.Failure.specific_fn: <specific function> = specific_function %Failure.ref, @Result.Failure(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Failure.specific_fn.956]
// CHECK:STDOUT:   %.loc31_68.17: ref %Result.a3c = splice_block %.loc31_68.9 {}
// CHECK:STDOUT:   %Result.Failure.call: init %Result.a3c to %.loc31_68.17 = call %Result.Failure.specific_fn(%.loc31_68.15)
// CHECK:STDOUT:   assign %.loc31_68.9, %Result.Failure.call
// CHECK:STDOUT:   br !.loc31_68.3
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc31_68.3:
// CHECK:STDOUT:   %.loc31_68.18: %Result.a3c = acquire_value %.loc31_68.9
// CHECK:STDOUT:   %impl.elem2: %.0b9 = impl_witness_access constants.%Try.impl_witness.120, element2 [concrete = constants.%Result.as.Try.impl.Branch.ac7]
// CHECK:STDOUT:   %bound_method.loc31_69.1: <bound method> = bound_method %.loc31_68.18, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc31_69.1: <specific function> = specific_function %impl.elem2, @Result.as.Try.impl.Branch(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.Branch.specific_fn.398]
// CHECK:STDOUT:   %bound_method.loc31_69.2: <bound method> = bound_method %.loc31_68.18, %specific_fn.loc31_69.1
// CHECK:STDOUT:   %.loc31_69.1: ref %ControlFlow.9be = temporary_storage
// CHECK:STDOUT:   %Result.as.Try.impl.Branch.call: init %ControlFlow.9be to %.loc31_69.1 = call %bound_method.loc31_69.2(%.loc31_68.18)
// CHECK:STDOUT:   %.loc31_69.2: ref %ControlFlow.9be = temporary %.loc31_69.1, %Result.as.Try.impl.Branch.call
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc31_69.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc31_69.3: <bound method> = bound_method %int_1, %impl.elem0.loc31_69.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc31_69.2: <specific function> = specific_function %impl.elem0.loc31_69.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc31_69.4: <bound method> = bound_method %int_1, %specific_fn.loc31_69.2 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc31_69: init %u1 = call %bound_method.loc31_69.4(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc31_69.3: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc31_69 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc31_69.4: %u1 = converted %int_1, %.loc31_69.3 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc31_69.5: ref %u1 = class_element_access %.loc31_69.2, element0
// CHECK:STDOUT:   %impl.elem0.loc31_69.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc31_69.5: <bound method> = bound_method %.loc31_69.4, %impl.elem0.loc31_69.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc31_69.3: <specific function> = specific_function %impl.elem0.loc31_69.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc31_69.6: <bound method> = bound_method %.loc31_69.4, %specific_fn.loc31_69.3 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc31_69.6: %u1 = acquire_value %.loc31_69.5
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc31_69.6(%.loc31_69.4, %.loc31_69.6)
// CHECK:STDOUT:   %.loc31_69.7: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc31_69.8: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc31_69.7
// CHECK:STDOUT:   if %.loc31_69.8 br !.loc31_69.1 else br !.loc31_69.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc31_69.1:
// CHECK:STDOUT:   %.loc31_69.9: ref %.3dd = class_element_access %.loc31_69.2, element1
// CHECK:STDOUT:   %.loc31_69.10: ref %tuple.type.b42 = class_element_access %.loc31_69.9, element1
// CHECK:STDOUT:   %tuple.elem0.loc31_69.1: ref %Cpp.Exception = tuple_access %.loc31_69.10, element0
// CHECK:STDOUT:   %.loc31_69.11: %Cpp.Exception = acquire_value %tuple.elem0.loc31_69.1
// CHECK:STDOUT:   %Try.facet: %Try.type = facet_value constants.%Result.a3c, (constants.%Try.impl_witness.120) [concrete = constants.%Try.facet.569]
// CHECK:STDOUT:   %.loc31_69.12: %Try.type = converted constants.%Result.a3c, %Try.facet [concrete = constants.%Try.facet.569]
// CHECK:STDOUT:   %impl.elem3: %.2e1 = impl_witness_access constants.%Try.impl_witness.120, element3 [concrete = constants.%Result.as.Try.impl.FromBreak.763]
// CHECK:STDOUT:   %specific_fn.loc31_69.4: <specific function> = specific_function %impl.elem3, @Result.as.Try.impl.FromBreak(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.as.Try.impl.FromBreak.specific_fn]
// CHECK:STDOUT:   %.loc30_41.1: ref %Result.a3c = splice_block %return.param {}
// CHECK:STDOUT:   %Result.as.Try.impl.FromBreak.call: init %Result.a3c to %.loc30_41.1 = call %specific_fn.loc31_69.4(%.loc31_69.11)
// CHECK:STDOUT:   %Destroy.facet.loc31_69.1: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc31_69.13: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc31_69.1 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %Destroy.facet.loc31_69.2: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc31_69.14: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc31_69.2 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc31_69.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc31_69.2)
// CHECK:STDOUT:   return %Result.as.Try.impl.FromBreak.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc31_69.2:
// CHECK:STDOUT:   %.loc31_69.15: ref %.3dd = class_element_access %.loc31_69.2, element1
// CHECK:STDOUT:   %.loc31_69.16: ref %tuple.type.294 = class_element_access %.loc31_69.15, element0
// CHECK:STDOUT:   %tuple.elem0.loc31_69.2: ref %i32 = tuple_access %.loc31_69.16, element0
// CHECK:STDOUT:   %.loc31_69.17: %i32 = acquire_value %tuple.elem0.loc31_69.2
// CHECK:STDOUT:   %Result.Success.specific_fn.loc31_41: <specific function> = specific_function %Success.ref.loc31_41, @Result.Success(constants.%i32, constants.%Cpp.Exception) [concrete = constants.%Result.Success.specific_fn]
// CHECK:STDOUT:   %.loc30_41.2: ref %Result.a3c = splice_block %return.param {}
// CHECK:STDOUT:   %Result.Success.call.loc31_70: init %Result.a3c to %.loc30_41.2 = call %Result.Success.specific_fn.loc31_41(%.loc31_69.17)
// CHECK:STDOUT:   %Destroy.facet.loc31_69.3: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc31_69.18: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc31_69.3 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %Destroy.facet.loc31_69.4: %Destroy.type = facet_value constants.%ControlFlow.9be, (constants.%DestroyImpl.impl_witness.3b5, constants.%custom_witness.b80ef6.8) [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   %.loc31_69.19: %Destroy.type = converted constants.%ControlFlow.9be, %Destroy.facet.loc31_69.4 [concrete = constants.%Destroy.facet.4d2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc31_69.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc31_69.2)
// CHECK:STDOUT:   return %Result.Success.call.loc31_70 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_69.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_69.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_69.3(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc31_69.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc31_69.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc31_69.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc31_69.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc31_69.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc31_69.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_69.4(%self.param: ref %Cpp.Exception) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_69.5(%self.param: ref %tuple.type.b42) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %Cpp.Exception = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc31_69.1: %Destroy.type = facet_value constants.%Cpp.Exception, (constants.%DestroyImpl.impl_witness.c9e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %.loc31_69.1: %Destroy.type = converted constants.%Cpp.Exception, %Destroy.facet.loc31_69.1 [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %Destroy.facet.loc31_69.2: %Destroy.type = facet_value constants.%Cpp.Exception, (constants.%DestroyImpl.impl_witness.c9e, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   %.loc31_69.2: %Destroy.type = converted constants.%Cpp.Exception, %Destroy.facet.loc31_69.2 [concrete = constants.%Destroy.facet.f90]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_69.6(%self.param: ref %.3dd) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_69.7(%self.param: ref %struct_type.discriminant.payload.f0d) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc31_69.1: ref %.3dd = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc31_69.1: %Destroy.type = facet_value constants.%.3dd, (constants.%DestroyImpl.impl_witness.56d, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   %.loc31_69.2: %Destroy.type = converted constants.%.3dd, %Destroy.facet.loc31_69.1 [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   %Destroy.facet.loc31_69.2: %Destroy.type = facet_value constants.%.3dd, (constants.%DestroyImpl.impl_witness.56d, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   %.loc31_69.3: %Destroy.type = converted constants.%.3dd, %Destroy.facet.loc31_69.2 [concrete = constants.%Destroy.facet.7fd]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc31_69.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc31_69.1)
// CHECK:STDOUT:   %.loc31_69.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc31_69.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc31_69.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc31_69.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc31_69.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc31_69.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc31_69.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc31_69.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc31_69.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_69.8(%self.param: ref %ControlFlow.9be) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
