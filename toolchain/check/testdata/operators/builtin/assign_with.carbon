// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/builtin/assign_with.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/builtin/assign_with.carbon

// The built-in integer and floating-point types, `bool` and pointer types
// implement `Core.AssignWith(U)` for themselves and for each `U` that
// implements `Core.ImplicitAs` to them (docs/design/assignment.md, "Built-in
// types"). An assignment to one of them is a call of `Op`.

// --- int.carbon

library "[[@TEST_NAME]]";

// The same type selects the `final` impl. A literal, a narrower type and a
// `const` right operand select the impl for a `U` that converts implicitly.
fn F(ref n: i32, m: i32, small: i16, c: const i32) {
  //@dump-sem-ir-begin
  n = m;
  n = 1;
  //@dump-sem-ir-end
  n = small;
  n = c;
}

// --- uint.carbon

library "[[@TEST_NAME]]";

fn F(ref u: u8, v: u8, ref wide: u32, c: const u8) {
  u = v;
  u = 1;
  wide = v;
  u = c;
}

// --- float.carbon

library "[[@TEST_NAME]]";

fn F(ref x: f64, y: f64, single: f32, c: const f64) {
  x = y;
  x = 1.5;
  x = single;
  x = c;
}

// --- bool.carbon

library "[[@TEST_NAME]]";

class Flag {
  var value: bool;
}

impl Flag as Core.ImplicitAs(bool) {
  fn Convert(self) -> bool { return self.value; }
}

// No built-in type converts implicitly to `bool`, so a class with a conversion
// stands in for the narrower type.
fn F(ref b: bool, c: bool, flag: Flag, k: const bool) {
  b = c;
  b = true;
  b = flag;
  b = k;
}

// --- pointer.carbon

library "[[@TEST_NAME]]";

// A pointer type has no literal. `i32*` converts implicitly to `const i32*`.
fn F(ref p: i32*, q: i32*, ref pc: const i32*, k: const (i32*)) {
  p = q;
  pc = q;
  p = k;
}

// --- generic_assign_constraint.carbon

library "[[@TEST_NAME]]";

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  dst = src;
}

// Each of these types implements `Core.AssignWith(Self)`, so it satisfies
// `Core.Assign`.
fn F(ref n: i32, ref u: u8, ref x: f64, ref b: bool, ref p: i32*,
     m: i32, v: u8, y: f64, c: bool, q: i32*) {
  AssignSame(ref n, m);
  AssignSame(ref u, v);
  AssignSame(ref x, y);
  AssignSame(ref b, c);
  AssignSame(ref p, q);
}

// --- generic_over_builtin_type.carbon

library "[[@TEST_NAME]]";

// The impl for the same type is `final`, so it is selected when the generic is
// checked, for every `N` and `T`.
fn AssignInt[N: Core.IntLiteral](ref a: Core.Int(N), b: Core.Int(N)) {
  //@dump-sem-ir-begin
  a = b;
  //@dump-sem-ir-end
}

fn AssignUInt[N: Core.IntLiteral](ref a: Core.UInt(N), b: Core.UInt(N)) {
  a = b;
}

fn AssignFloat[N: Core.IntLiteral](ref a: Core.Float(N), b: Core.Float(N)) {
  a = b;
}

fn AssignPointer[T: type](ref a: T*, b: T*) {
  a = b;
}

fn F(ref n: i32, ref u: u8, ref x: f64, ref p: i32*,
     m: i32, v: u8, y: f64, q: i32*) {
  AssignInt(ref n, m);
  AssignUInt(ref u, v);
  AssignFloat(ref x, y);
  AssignPointer(ref p, q);
}

// --- int_literal_constraint.carbon

library "[[@TEST_NAME]]";

fn SetToOne[T: Core.AssignWith(Core.IntLiteral)](ref dst: T) {
  dst = 1;
}

// An integer literal converts implicitly to `i32`, so `i32` implements
// `Core.AssignWith(Core.IntLiteral)`.
fn F(ref n: i32) {
  SetToOne(ref n);
}

// --- generic_implicit_as_operand.carbon

library "[[@TEST_NAME]]";

// The impl for a right operand that converts implicitly, reached from a
// checked generic.
fn AssignFrom[U: Core.ImplicitAs(i32)](ref n: i32, u: U) {
  n = u;
}

fn F(ref n: i32, small: i16) {
  AssignFrom(ref n, small);
}

// --- user_impl_for_other_type.carbon

library "[[@TEST_NAME]]";

class Celsius {
  var degrees: i32;
}

// Only the impl for `i32` itself is `final`: `i32` can be made assignable from
// a type that does not convert to it.
impl i32 as Core.AssignWith(Celsius) {
  fn Op(ref self, other: Celsius) { self = other.degrees; }
}

fn F(ref n: i32, c: Celsius) {
  //@dump-sem-ir-begin
  n = c;
  //@dump-sem-ir-end
}

// --- fail_user_impl_for_pointer.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
}

// The impl of same-type assignment for pointer types is `final`, so it cannot
// be replaced for a pointer to a class of the user.
// CHECK:STDERR:        ╭─┤ fail_user_impl_for_pointer.carbon:[[@LINE+13]]:1
// CHECK:STDERR: ->     │ impl C* as Core.AssignWith(C*) {
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                 ┗━━┫ error: `impl` will never be used
// CHECK:STDERR:        ·                    ┃        [ImplFinalOverlapsNonFinal]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/assign.carbon
// CHECK:STDERR:        │ final impl forall [T: type] T* as AssignWith(Self) {
// CHECK:STDERR:        · ────────────────────┬───────────────────────────────
// CHECK:STDERR:        ·                     ╰──┤ `final impl` declared here would always be used instead
// CHECK:STDERR:        ·                        │ [ImplFinalOverlapsNonFinalNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl C* as Core.AssignWith(C*) {
  fn Op(ref self, other: C*) { self->n = other->n; }
}

// --- fail_no_implicit_conversion.carbon

library "[[@TEST_NAME]]";

// `i64` does not convert implicitly to `i32`, so `i32` has no impl for it.
fn Narrowing(ref n: i32, wide: i64) {
  // CHECK:STDERR:        ╭─┤ fail_no_implicit_conversion.carbon:[[@LINE+9]]:3
  // CHECK:STDERR: ->     │   n = wide;
  // CHECK:STDERR:        ·   ━━━━┳━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: cannot implicitly convert expression of type `i64` to `i32`
  // CHECK:STDERR:        ·       │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·       ╰────┤ type `i64` does not implement interface `Core.ImplicitAs(i32)`
  // CHECK:STDERR:        ·            │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  n = wide;
}

// The impl is selected by the type of the literal. Its value does not fit.
fn LiteralTooLarge(ref n: i8) {
  // CHECK:STDERR:        ╭─┤ fail_no_implicit_conversion.carbon:[[@LINE+13]]:7
  // CHECK:STDERR: ->     │   n = 1000;
  // CHECK:STDERR:        ·       ━━┳━
  // CHECK:STDERR:        ·         ┗━━┫ error: integer value 1000 too large for type `i8`
  // CHECK:STDERR:        ·            ┃        [IntTooLargeForType]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/int.carbon
  // CHECK:STDERR:        │   fn Op(ref self, other: Self) = "primitive_assign";
  // CHECK:STDERR:        ·                   ─────┬─────
  // CHECK:STDERR:        ·                        ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                           │ [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  n = 1000;
}

fn IntToBool(ref b: bool) {
  // CHECK:STDERR:        ╭─┤ fail_no_implicit_conversion.carbon:[[@LINE+11]]:3
  // CHECK:STDERR: ->     │   b = 1;
  // CHECK:STDERR:        ·   ┳━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type `Core.IntLiteral` to
  // CHECK:STDERR:        ·   │  ┃        `bool`
  // CHECK:STDERR:        ·   │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·   ╰────┤ type `Core.IntLiteral` does not implement interface
  // CHECK:STDERR:        ·        │ `Core.ImplicitAs(bool)`
  // CHECK:STDERR:        ·        │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  b = 1;
}

// --- fail_compile_time_function.carbon

library "[[@TEST_NAME]]";

// A call to an `eval fn` that declares a `var` is not a constant.
eval fn F(a: i32) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_compile_time_function.carbon:[[@LINE+11]]:3
  // CHECK:STDERR: ->     │   var b: i32 = 0;
  // CHECK:STDERR:        ·   ━━━━━┳━━━━
  // CHECK:STDERR:        ·        ┗━━┫ error: expression is runtime; expected constant
  // CHECK:STDERR:        ·           ┃        [EvalRequiresConstantValue]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ let n: array(i32, F(3)) = (1, 2, 3);
  // CHECK:STDERR:        ·                   ──┬─
  // CHECK:STDERR:        ·                     ╰──┤ in call to F here [InCallToEvalFn]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var b: i32 = 0;
  b = a;
  return b;
}

let n: array(i32, F(3)) = (1, 2, 3);

// --- pointer_to_base_stays_direct.carbon

library "[[@TEST_NAME]]";

base class Base {}

class Derived {
  extend base: Base;
}

// `Derived*` converts to `Base*` through a conversion that is built into the
// compiler and is not a `Core.ImplicitAs` impl, so `Base*` has no impl for it
// and the assignment is performed directly.
fn F(ref p: Base*, q: Derived*) {
  //@dump-sem-ir-begin
  p = q;
  //@dump-sem-ir-end
}

// --- char_stays_direct.carbon

library "[[@TEST_NAME]]";

// `Core.Char` has no `Core.AssignWith` impl.
fn F(ref c: char, d: char) {
  //@dump-sem-ir-begin
  c = d;
  //@dump-sem-ir-end
  c = 'x';
}

// CHECK:STDOUT: --- int.carbon = $int.3
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %int_16: Core.IntLiteral = int_value 16 [concrete]
// CHECK:STDOUT:   %i16: type = class_type @Int, @Int(%int_16) [concrete]
// CHECK:STDOUT:   %const.003: type = const_type %i32 [concrete]
// CHECK:STDOUT:   %AssignWith.type.3ba: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.ff6: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.2d9(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.4b3: %Int.as.AssignWith.impl.Op.type.ff6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.81c7d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %U.f16: %ImplicitAs.type.81c7d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.fc5cf0.1: type = fn_type @Int.as.AssignWith.impl.Op.2, @Int.as.AssignWith.impl.43c(%N, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.00da66.1: %Int.as.AssignWith.impl.Op.type.fc5cf0.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.fc5cf0.2: type = fn_type @Int.as.AssignWith.impl.Op.3, @Int.as.AssignWith.impl.43c(%N, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.00da66.2: %Int.as.AssignWith.impl.Op.type.fc5cf0.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.422: <witness> = impl_witness imports.%AssignWith.impl_witness_table.802, @Int.as.AssignWith.impl.2d9(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.17c: %AssignWith.type.3ba = facet_value %i32, (%AssignWith.impl_witness.422) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.d8c: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.17c) [concrete]
// CHECK:STDOUT:   %.529: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.d8c, %AssignWith.facet.17c [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.bc6: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.2d9(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.573: %Int.as.AssignWith.impl.Op.type.bc6 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.c40: <specific function> = specific_function %Int.as.AssignWith.impl.Op.573, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %AssignWith.type.93f: type = facet_type <@AssignWith, @AssignWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.33a: <witness> = impl_witness imports.%AssignWith.impl_witness_table.f64, @Int.as.AssignWith.impl.43c(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.142: %AssignWith.type.93f = facet_value %i32, (%AssignWith.impl_witness.33a) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.392: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(Core.IntLiteral, %AssignWith.facet.142) [concrete]
// CHECK:STDOUT:   %.31f: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.392, %AssignWith.facet.142 [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.ad718b.1: type = fn_type @Int.as.AssignWith.impl.Op.3, @Int.as.AssignWith.impl.43c(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.c18a2a.1: %Int.as.AssignWith.impl.Op.type.ad718b.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.ad718b.2: type = fn_type @Int.as.AssignWith.impl.Op.2, @Int.as.AssignWith.impl.43c(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.c18a2a.2: %Int.as.AssignWith.impl.Op.type.ad718b.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.c0dc1a.1: <specific function> = specific_function %Int.as.AssignWith.impl.Op.c18a2a.2, @Int.as.AssignWith.impl.Op.2(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.c0dc1a.2: <specific function> = specific_function %Int.as.AssignWith.impl.Op.c18a2a.1, @Int.as.AssignWith.impl.Op.3(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.3b9: @Int.as.AssignWith.impl.2d9.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.ff6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.2d9.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.4b3)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.802 = impl_witness_table (%Core.import_ref.3b9), @Int.as.AssignWith.impl.2d9 [concrete]
// CHECK:STDOUT:   %Core.import_ref.b28: @Int.as.AssignWith.impl.43c.%Int.as.AssignWith.impl.Op.type.2 (%Int.as.AssignWith.impl.Op.type.fc5cf0.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.43c.%Int.as.AssignWith.impl.Op.2 (constants.%Int.as.AssignWith.impl.Op.00da66.1)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.f64 = impl_witness_table (%Core.import_ref.b28), @Int.as.AssignWith.impl.43c [concrete]
// CHECK:STDOUT:   %Core.Op.e1d: @Int.as.AssignWith.impl.43c.%Int.as.AssignWith.impl.Op.type.1 (%Int.as.AssignWith.impl.Op.type.fc5cf0.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AssignWith.impl.43c.%Int.as.AssignWith.impl.Op.1 (constants.%Int.as.AssignWith.impl.Op.00da66.2)]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%n.param: ref %i32, %m.param: %i32, %small.param: %i16, %c.param: %const.003) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %n.ref.loc8: ref %i32 = name_ref n, %n
// CHECK:STDOUT:   %m.ref: %i32 = name_ref m, %m
// CHECK:STDOUT:   %impl.elem0.loc8: %.529 = impl_witness_access constants.%AssignWith.impl_witness.422, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.573]
// CHECK:STDOUT:   %bound_method.loc8_5.1: <bound method> = bound_method %n.ref.loc8, %impl.elem0.loc8
// CHECK:STDOUT:   %specific_fn.loc8: <specific function> = specific_function %impl.elem0.loc8, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.c40]
// CHECK:STDOUT:   %bound_method.loc8_5.2: <bound method> = bound_method %n.ref.loc8, %specific_fn.loc8
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call.loc8: init %empty_tuple.type = call %bound_method.loc8_5.2(%n.ref.loc8, %m.ref)
// CHECK:STDOUT:   %n.ref.loc9: ref %i32 = name_ref n, %n
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc9_5: %.31f = impl_witness_access constants.%AssignWith.impl_witness.33a, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.c18a2a.2]
// CHECK:STDOUT:   %bound_method.loc9_5.1: <bound method> = bound_method %n.ref.loc9, %impl.elem0.loc9_5
// CHECK:STDOUT:   %specific_fn.loc9_5: <specific function> = specific_function %impl.elem0.loc9_5, @Int.as.AssignWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.c0dc1a.1]
// CHECK:STDOUT:   %bound_method.loc9_5.2: <bound method> = bound_method %n.ref.loc9, %specific_fn.loc9_5
// CHECK:STDOUT:   %.loc9_5: %Int.as.AssignWith.impl.Op.type.ad718b.1 = specific_constant imports.%Core.Op.e1d, @Int.as.AssignWith.impl.43c(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.AssignWith.impl.Op.c18a2a.1]
// CHECK:STDOUT:   %Op.ref.loc9: %Int.as.AssignWith.impl.Op.type.ad718b.1 = name_ref Op, %.loc9_5 [concrete = constants.%Int.as.AssignWith.impl.Op.c18a2a.1]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.bound.loc9: <bound method> = bound_method %n.ref.loc9, %Op.ref.loc9
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.loc9: <specific function> = specific_function %Op.ref.loc9, @Int.as.AssignWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.c0dc1a.2]
// CHECK:STDOUT:   %bound_method.loc9_5.3: <bound method> = bound_method %n.ref.loc9, %Int.as.AssignWith.impl.Op.specific_fn.loc9
// CHECK:STDOUT:   %impl.elem0.loc9_7: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc9_7.1: <bound method> = bound_method %int_1, %impl.elem0.loc9_7 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc9_7: <specific function> = specific_function %impl.elem0.loc9_7, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_7.2: <bound method> = bound_method %int_1, %specific_fn.loc9_7 [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc9_7.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc9_7.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc9_7.2: %i32 = converted %int_1, %.loc9_7.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call.loc9: init %empty_tuple.type = call %bound_method.loc9_5.3(%n.ref.loc9, %.loc9_7.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_over_builtin_type.carbon = $generic_over_builtin_type
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %N.patt: %pattern_type.dc0 = symbolic_binding_pattern N, 0 [symbolic]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Int: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %pattern_type.551: type = pattern_type %Int [symbolic]
// CHECK:STDOUT:   %a.param_patt.d8f: %pattern_type.551 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.c8c: %pattern_type.551 = wrapper_binding_pattern a, %a.param_patt.d8f [symbolic]
// CHECK:STDOUT:   %b.param_patt.62a: %pattern_type.551 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.f5c: %pattern_type.551 = wrapper_binding_pattern b, %b.param_patt.62a [symbolic]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %AssignWith.type.293: type = facet_type <@AssignWith, @AssignWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.ea1: %AssignWith.type.293 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %AssignWith.assoc_type.e61: type = assoc_entity_type @AssignWith, @AssignWith(%Other) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.e84: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Other, %Self.ea1) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.018: %AssignWith.WithSelf.Op.type.e84 = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.type.8aa: type = facet_type <@AssignWith, @AssignWith(%Int)> [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.268: <witness> = impl_witness imports.%AssignWith.impl_witness_table.802, @Int.as.AssignWith.impl.2d9(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.ff6: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.2d9(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.4b3: %Int.as.AssignWith.impl.Op.type.ff6 = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.2ab: <witness> = require_complete_type %AssignWith.type.8aa [symbolic]
// CHECK:STDOUT:   %AssignWith.assoc_type.44c: type = assoc_entity_type @AssignWith, @AssignWith(%Int) [symbolic]
// CHECK:STDOUT:   %assoc0.8ac: %AssignWith.assoc_type.44c = assoc_entity element0, imports.%Core.import_ref.d62 [symbolic]
// CHECK:STDOUT:   %assoc0.45b: %AssignWith.assoc_type.e61 = assoc_entity element0, imports.%Core.import_ref.5cb [symbolic]
// CHECK:STDOUT:   %AssignWith.facet.83b: %AssignWith.type.8aa = facet_value %Int, (%AssignWith.impl_witness.268) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.be9: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Int, %AssignWith.facet.83b) [symbolic]
// CHECK:STDOUT:   %.537: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.be9, %AssignWith.facet.83b [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.434: <specific function> = specific_function %Int.as.AssignWith.impl.Op.4b3, @Int.as.AssignWith.impl.Op.1(%N) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %a.param_patt.e21: %pattern_type.d94 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.cca: %pattern_type.d94 = wrapper_binding_pattern a, %a.param_patt.e21 [concrete]
// CHECK:STDOUT:   %b.param_patt.1a2: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.3ca: %pattern_type.d94 = wrapper_binding_pattern b, %b.param_patt.1a2 [concrete]
// CHECK:STDOUT:   %AssignWith.type.3ba: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %AssignWith.assoc_type.090: type = assoc_entity_type @AssignWith, @AssignWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc0.058: %AssignWith.assoc_type.090 = assoc_entity element0, imports.%Core.import_ref.d62 [concrete]
// CHECK:STDOUT:   %complete_type.1b5: <witness> = complete_type_witness %AssignWith.type.3ba [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.422: <witness> = impl_witness imports.%AssignWith.impl_witness_table.802, @Int.as.AssignWith.impl.2d9(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.17c: %AssignWith.type.3ba = facet_value %i32, (%AssignWith.impl_witness.422) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.d8c: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.17c) [concrete]
// CHECK:STDOUT:   %.529: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.d8c, %AssignWith.facet.17c [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.bc6: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.2d9(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.573: %Int.as.AssignWith.impl.Op.type.bc6 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.c40: <specific function> = specific_function %Int.as.AssignWith.impl.Op.573, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.792: @AssignWith.WithSelf.%AssignWith.assoc_type (%AssignWith.assoc_type.e61) = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, loaded [symbolic = @AssignWith.WithSelf.%assoc0 (constants.%assoc0.45b)]
// CHECK:STDOUT:   %Core.import_ref.d62: @AssignWith.WithSelf.%AssignWith.WithSelf.Op.type (%AssignWith.WithSelf.Op.type.e84) = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, loaded [symbolic = @AssignWith.WithSelf.%AssignWith.WithSelf.Op (constants.%AssignWith.WithSelf.Op.018)]
// CHECK:STDOUT:   %Core.import_ref.3b9: @Int.as.AssignWith.impl.2d9.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.ff6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.2d9.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.4b3)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.802 = impl_witness_table (%Core.import_ref.3b9), @Int.as.AssignWith.impl.2d9 [concrete]
// CHECK:STDOUT:   %Core.import_ref.5cb = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignInt(%N.loc6_15.2: Core.IntLiteral) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AssignWith.type.loc8_5.2: type = facet_type <@AssignWith, @AssignWith(%Int.loc6_51.1)> [symbolic = %AssignWith.type.loc8_5.2 (constants.%AssignWith.type.8aa)]
// CHECK:STDOUT:   %require_complete.loc8: <witness> = require_complete_type %AssignWith.type.loc8_5.2 [symbolic = %require_complete.loc8 (constants.%require_complete.2ab)]
// CHECK:STDOUT:   %AssignWith.assoc_type: type = assoc_entity_type @AssignWith, @AssignWith(%Int.loc6_51.1) [symbolic = %AssignWith.assoc_type (constants.%AssignWith.assoc_type.44c)]
// CHECK:STDOUT:   %assoc0: @AssignInt.%AssignWith.assoc_type (%AssignWith.assoc_type.44c) = assoc_entity element0, imports.%Core.import_ref.d62 [symbolic = %assoc0 (constants.%assoc0.8ac)]
// CHECK:STDOUT:   %AssignWith.impl_witness: <witness> = impl_witness imports.%AssignWith.impl_witness_table.802, @Int.as.AssignWith.impl.2d9(%N.loc6_15.1) [symbolic = %AssignWith.impl_witness (constants.%AssignWith.impl_witness.268)]
// CHECK:STDOUT:   %AssignWith.facet: @AssignInt.%AssignWith.type.loc8_5.2 (%AssignWith.type.8aa) = facet_value %Int.loc6_51.1, (%AssignWith.impl_witness) [symbolic = %AssignWith.facet (constants.%AssignWith.facet.83b)]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Int.loc6_51.1, %AssignWith.facet) [symbolic = %AssignWith.WithSelf.Op.type (constants.%AssignWith.WithSelf.Op.type.be9)]
// CHECK:STDOUT:   %.loc8_5.2: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type, %AssignWith.facet [symbolic = %.loc8_5.2 (constants.%.537)]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.2d9(%N.loc6_15.1) [symbolic = %Int.as.AssignWith.impl.Op.type (constants.%Int.as.AssignWith.impl.Op.type.ff6)]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op: @AssignInt.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.ff6) = struct_value () [symbolic = %Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.4b3)]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn: <specific function> = specific_function %Int.as.AssignWith.impl.Op, @Int.as.AssignWith.impl.Op.1(%N.loc6_15.1) [symbolic = %Int.as.AssignWith.impl.Op.specific_fn (constants.%Int.as.AssignWith.impl.Op.specific_fn.434)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @AssignInt.%Int.loc6_51.1 (%Int), %b.param: @AssignInt.%Int.loc6_51.1 (%Int)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: ref @AssignInt.%Int.loc6_51.1 (%Int) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @AssignInt.%Int.loc6_51.1 (%Int) = name_ref b, %b
// CHECK:STDOUT:     %AssignWith.type.loc8_5.1: type = facet_type <@AssignWith, @AssignWith(constants.%Int)> [symbolic = %AssignWith.type.loc8_5.2 (constants.%AssignWith.type.8aa)]
// CHECK:STDOUT:     %.loc8_5.1: @AssignInt.%AssignWith.assoc_type (%AssignWith.assoc_type.44c) = specific_constant imports.%Core.import_ref.792, @AssignWith.WithSelf(constants.%Int, constants.%Self.ea1) [symbolic = %assoc0 (constants.%assoc0.8ac)]
// CHECK:STDOUT:     %Op.ref: @AssignInt.%AssignWith.assoc_type (%AssignWith.assoc_type.44c) = name_ref Op, %.loc8_5.1 [symbolic = %assoc0 (constants.%assoc0.8ac)]
// CHECK:STDOUT:     %impl.elem0: @AssignInt.%.loc8_5.2 (%.537) = impl_witness_access constants.%AssignWith.impl_witness.268, element0 [symbolic = %Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.4b3)]
// CHECK:STDOUT:     %bound_method.loc8_5.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.AssignWith.impl.Op.1(constants.%N) [symbolic = %Int.as.AssignWith.impl.Op.specific_fn (constants.%Int.as.AssignWith.impl.Op.specific_fn.434)]
// CHECK:STDOUT:     %bound_method.loc8_5.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:     %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc8_5.2(%a.ref, %b.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignInt(constants.%N) {
// CHECK:STDOUT:   %N.patt.loc6_15.2 => constants.%N.patt
// CHECK:STDOUT:   %N.loc6_15.1 => constants.%N
// CHECK:STDOUT:   %Int.loc6_51.1 => constants.%Int
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.551
// CHECK:STDOUT:   %a.param_patt.loc6_39.2 => constants.%a.param_patt.d8f
// CHECK:STDOUT:   %a.patt.loc6_39.2 => constants.%a.patt.c8c
// CHECK:STDOUT:   %b.param_patt.loc6_55.2 => constants.%b.param_patt.62a
// CHECK:STDOUT:   %b.patt.loc6_55.2 => constants.%b.patt.f5c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignInt(constants.%int_32) {
// CHECK:STDOUT:   %N.patt.loc6_15.2 => constants.%N.patt
// CHECK:STDOUT:   %N.loc6_15.1 => constants.%int_32
// CHECK:STDOUT:   %Int.loc6_51.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %a.param_patt.loc6_39.2 => constants.%a.param_patt.e21
// CHECK:STDOUT:   %a.patt.loc6_39.2 => constants.%a.patt.cca
// CHECK:STDOUT:   %b.param_patt.loc6_55.2 => constants.%b.param_patt.1a2
// CHECK:STDOUT:   %b.patt.loc6_55.2 => constants.%b.patt.3ca
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc6 => constants.%complete_type.f8a
// CHECK:STDOUT:   %AssignWith.type.loc8_5.2 => constants.%AssignWith.type.3ba
// CHECK:STDOUT:   %require_complete.loc8 => constants.%complete_type.1b5
// CHECK:STDOUT:   %AssignWith.assoc_type => constants.%AssignWith.assoc_type.090
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.058
// CHECK:STDOUT:   %AssignWith.impl_witness => constants.%AssignWith.impl_witness.422
// CHECK:STDOUT:   %AssignWith.facet => constants.%AssignWith.facet.17c
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type => constants.%AssignWith.WithSelf.Op.type.d8c
// CHECK:STDOUT:   %.loc8_5.2 => constants.%.529
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type => constants.%Int.as.AssignWith.impl.Op.type.bc6
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op => constants.%Int.as.AssignWith.impl.Op.573
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn => constants.%Int.as.AssignWith.impl.Op.specific_fn.c40
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- user_impl_for_other_type.carbon = $user_impl_for_other_type
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Celsius: type = class_type @Celsius [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.type.bd7: type = facet_type <@AssignWith, @AssignWith(%Celsius)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.bb6: <witness> = impl_witness @i32.as.AssignWith.impl.%AssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %i32.as.AssignWith.impl.Op.type: type = fn_type @i32.as.AssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %i32.as.AssignWith.impl.Op: %i32.as.AssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.facet.049: %AssignWith.type.bd7 = facet_value %i32, (%AssignWith.impl_witness.bb6) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.31e: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Celsius, %AssignWith.facet.049) [concrete]
// CHECK:STDOUT:   %.fe0: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.31e, %AssignWith.facet.049 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%n.param: ref %i32, %c.param: %Celsius) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %n.ref: ref %i32 = name_ref n, %n
// CHECK:STDOUT:   %c.ref: %Celsius = name_ref c, %c
// CHECK:STDOUT:   %impl.elem0: %.fe0 = impl_witness_access constants.%AssignWith.impl_witness.bb6, element0 [concrete = constants.%i32.as.AssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %n.ref, %impl.elem0
// CHECK:STDOUT:   %i32.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%n.ref, %c.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- pointer_to_base_stays_direct.carbon = $pointer_to_base_stays_direct
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %ptr.cd2: type = ptr_type %Base [concrete]
// CHECK:STDOUT:   %ptr.64c: type = ptr_type %Derived [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.20f: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.f12: %ptr.as.Copy.impl.Op.type.20f = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.ef1: <witness> = impl_witness imports.%Copy.impl_witness_table.fb0, @ptr.as.Copy.impl(%Base) [concrete]
// CHECK:STDOUT:   %Copy.facet.8d3: %Copy.type = facet_value %ptr.cd2, (%Copy.impl_witness.ef1) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.423: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.8d3) [concrete]
// CHECK:STDOUT:   %.2c4: type = fn_type_with_self_type %Copy.WithSelf.Op.type.423, %Copy.facet.8d3 [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.c01: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%Base) [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.2f3: %ptr.as.Copy.impl.Op.type.c01 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %ptr.as.Copy.impl.Op.2f3, @ptr.as.Copy.impl.Op(%Base) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.06a: @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op.type (%ptr.as.Copy.impl.Op.type.20f) = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op (constants.%ptr.as.Copy.impl.Op.f12)]
// CHECK:STDOUT:   %Copy.impl_witness_table.fb0 = impl_witness_table (%Core.import_ref.06a), @ptr.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%p.param: ref %ptr.cd2, %q.param: %ptr.64c) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: ref %ptr.cd2 = name_ref p, %p
// CHECK:STDOUT:   %q.ref: %ptr.64c = name_ref q, %q
// CHECK:STDOUT:   %.loc15_5.1: ref %Derived = deref %q.ref
// CHECK:STDOUT:   %.loc15_5.2: ref %Base = class_element_access %.loc15_5.1, element0
// CHECK:STDOUT:   %addr: %ptr.cd2 = addr_of %.loc15_5.2
// CHECK:STDOUT:   %.loc15_5.3: %ptr.cd2 = converted %q.ref, %addr
// CHECK:STDOUT:   %impl.elem0: %.2c4 = impl_witness_access constants.%Copy.impl_witness.ef1, element0 [concrete = constants.%ptr.as.Copy.impl.Op.2f3]
// CHECK:STDOUT:   %bound_method.loc15_5.1: <bound method> = bound_method %.loc15_5.3, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.Copy.impl.Op(constants.%Base) [concrete = constants.%ptr.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_5.2: <bound method> = bound_method %.loc15_5.3, %specific_fn
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.call: init %ptr.cd2 = call %bound_method.loc15_5.2(%.loc15_5.3)
// CHECK:STDOUT:   assign %p.ref, %ptr.as.Copy.impl.Op.call
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- char_stays_direct.carbon = $char_stays_direct
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %char: type = class_type @Char [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.58a: <witness> = impl_witness imports.%Copy.impl_witness_table.893 [concrete]
// CHECK:STDOUT:   %Copy.facet.569: %Copy.type = facet_value %char, (%Copy.impl_witness.58a) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.da7: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.569) [concrete]
// CHECK:STDOUT:   %.453: type = fn_type_with_self_type %Copy.WithSelf.Op.type.da7, %Copy.facet.569 [concrete]
// CHECK:STDOUT:   %char.as.Copy.impl.Op.type: type = fn_type @char.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %char.as.Copy.impl.Op: %char.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.9c3: %char.as.Copy.impl.Op.type = import_ref Core//prelude/types/char, loc{{\d+_\d+}}, loaded [concrete = constants.%char.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.893 = impl_witness_table (%Core.import_ref.9c3), @char.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%c.param: ref %char, %d.param: %char) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref.loc7: ref %char = name_ref c, %c
// CHECK:STDOUT:   %d.ref: %char = name_ref d, %d
// CHECK:STDOUT:   %impl.elem0.loc7: %.453 = impl_witness_access constants.%Copy.impl_witness.58a, element0 [concrete = constants.%char.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc7: <bound method> = bound_method %d.ref, %impl.elem0.loc7
// CHECK:STDOUT:   %char.as.Copy.impl.Op.call: init %char = call %bound_method.loc7(%d.ref)
// CHECK:STDOUT:   assign %c.ref.loc7, %char.as.Copy.impl.Op.call
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
