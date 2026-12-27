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

// The built-in integer and floating-point types, `Core.Char`, `bool` and
// pointer types implement `Core.AssignWith(U)` for themselves and for each `U`
// that implements `Core.ImplicitAs` to them (docs/design/assignment.md,
// "Built-in types"). An assignment to one of them is a call of `Op`.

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
  // CHECK:STDERR:        ╭─┤ fail_no_implicit_conversion.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   n = wide;
  // CHECK:STDERR:        ·   ━━━━┳━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: cannot implicitly convert expression of type `i64` to `i32`
  // CHECK:STDERR:        ·          ┃        [ConversionFailure]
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
  // CHECK:STDERR:        ╭─┤ fail_no_implicit_conversion.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   b = 1;
  // CHECK:STDERR:        ·   ┳━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type `Core.IntLiteral` to
  // CHECK:STDERR:        ·      ┃        `bool`
  // CHECK:STDERR:        ·      ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  b = 1;
}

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

// --- char.carbon

library "[[@TEST_NAME]]";

// `Core.Char` selects the `final` impl for itself, and the impl for a `U` that
// converts implicitly for a character literal.
fn F(ref c: char, d: char) {
  //@dump-sem-ir-begin
  c = d;
  c = 'x';
  //@dump-sem-ir-end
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
// CHECK:STDOUT:   %AssignWith.type.496: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.a8b: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.7b7(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.4bb: %Int.as.AssignWith.impl.Op.type.a8b = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.2af437.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %U.4e4: %ImplicitAs.type.2af437.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.a4efda.1: type = fn_type @Int.as.AssignWith.impl.Op.2, @Int.as.AssignWith.impl.3a8(%N, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.925b72.1: %Int.as.AssignWith.impl.Op.type.a4efda.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.a4efda.2: type = fn_type @Int.as.AssignWith.impl.Op.3, @Int.as.AssignWith.impl.3a8(%N, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.925b72.2: %Int.as.AssignWith.impl.Op.type.a4efda.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.fae: <witness> = impl_witness imports.%AssignWith.impl_witness_table.db3, @Int.as.AssignWith.impl.7b7(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.cea: %AssignWith.type.496 = facet_value %i32, (%AssignWith.impl_witness.fae) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.837: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.cea) [concrete]
// CHECK:STDOUT:   %.f13: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.837, %AssignWith.facet.cea [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.5d8: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.7b7(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.fa5: %Int.as.AssignWith.impl.Op.type.5d8 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.443: <specific function> = specific_function %Int.as.AssignWith.impl.Op.fa5, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %AssignWith.type.98c: type = facet_type <@AssignWith, @AssignWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.972: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.7f9: <witness> = impl_witness imports.%AssignWith.impl_witness_table.728, @Int.as.AssignWith.impl.3a8(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.4b9: %AssignWith.type.98c = facet_value %i32, (%AssignWith.impl_witness.7f9) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.259: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(Core.IntLiteral, %AssignWith.facet.4b9) [concrete]
// CHECK:STDOUT:   %.b6d: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.259, %AssignWith.facet.4b9 [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.0811cf.1: type = fn_type @Int.as.AssignWith.impl.Op.3, @Int.as.AssignWith.impl.3a8(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.1bc1de.1: %Int.as.AssignWith.impl.Op.type.0811cf.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.0811cf.2: type = fn_type @Int.as.AssignWith.impl.Op.2, @Int.as.AssignWith.impl.3a8(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.1bc1de.2: %Int.as.AssignWith.impl.Op.type.0811cf.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.143c06.1: <specific function> = specific_function %Int.as.AssignWith.impl.Op.1bc1de.2, @Int.as.AssignWith.impl.Op.2(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.143c06.2: <specific function> = specific_function %Int.as.AssignWith.impl.Op.1bc1de.1, @Int.as.AssignWith.impl.Op.3(%int_32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet.972 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.a175: @Int.as.AssignWith.impl.7b7.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.a8b) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.7b7.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.4bb)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.db3 = impl_witness_table (%Core.import_ref.a175), @Int.as.AssignWith.impl.7b7 [concrete]
// CHECK:STDOUT:   %Core.import_ref.361: @Int.as.AssignWith.impl.3a8.%Int.as.AssignWith.impl.Op.type.2 (%Int.as.AssignWith.impl.Op.type.a4efda.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.3a8.%Int.as.AssignWith.impl.Op.2 (constants.%Int.as.AssignWith.impl.Op.925b72.1)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.728 = impl_witness_table (%Core.import_ref.361), @Int.as.AssignWith.impl.3a8 [concrete]
// CHECK:STDOUT:   %Core.Op.691: @Int.as.AssignWith.impl.3a8.%Int.as.AssignWith.impl.Op.type.1 (%Int.as.AssignWith.impl.Op.type.a4efda.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AssignWith.impl.3a8.%Int.as.AssignWith.impl.Op.1 (constants.%Int.as.AssignWith.impl.Op.925b72.2)]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%n.param: ref %i32, %m.param: %i32, %small.param: %i16, %c.param: %const.003) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %n.ref.loc8: ref %i32 = name_ref n, %n
// CHECK:STDOUT:   %m.ref: %i32 = name_ref m, %m
// CHECK:STDOUT:   %impl.elem0.loc8: %.f13 = impl_witness_access constants.%AssignWith.impl_witness.fae, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.fa5]
// CHECK:STDOUT:   %bound_method.loc8_5.1: <bound method> = bound_method %n.ref.loc8, %impl.elem0.loc8
// CHECK:STDOUT:   %specific_fn.loc8: <specific function> = specific_function %impl.elem0.loc8, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.443]
// CHECK:STDOUT:   %bound_method.loc8_5.2: <bound method> = bound_method %n.ref.loc8, %specific_fn.loc8
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call.loc8: init %empty_tuple.type = call %bound_method.loc8_5.2(%n.ref.loc8, %m.ref)
// CHECK:STDOUT:   %n.ref.loc9: ref %i32 = name_ref n, %n
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc9_5: %.b6d = impl_witness_access constants.%AssignWith.impl_witness.7f9, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.1bc1de.2]
// CHECK:STDOUT:   %bound_method.loc9_5.1: <bound method> = bound_method %n.ref.loc9, %impl.elem0.loc9_5
// CHECK:STDOUT:   %specific_fn.loc9_5: <specific function> = specific_function %impl.elem0.loc9_5, @Int.as.AssignWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.972) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.143c06.1]
// CHECK:STDOUT:   %bound_method.loc9_5.2: <bound method> = bound_method %n.ref.loc9, %specific_fn.loc9_5
// CHECK:STDOUT:   %.loc9_5: %Int.as.AssignWith.impl.Op.type.0811cf.1 = specific_constant imports.%Core.Op.691, @Int.as.AssignWith.impl.3a8(constants.%int_32, constants.%ImplicitAs.facet.972) [concrete = constants.%Int.as.AssignWith.impl.Op.1bc1de.1]
// CHECK:STDOUT:   %Op.ref.loc9: %Int.as.AssignWith.impl.Op.type.0811cf.1 = name_ref Op, %.loc9_5 [concrete = constants.%Int.as.AssignWith.impl.Op.1bc1de.1]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.bound.loc9: <bound method> = bound_method %n.ref.loc9, %Op.ref.loc9
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.loc9: <specific function> = specific_function %Op.ref.loc9, @Int.as.AssignWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.972) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.143c06.2]
// CHECK:STDOUT:   %bound_method.loc9_5.3: <bound method> = bound_method %n.ref.loc9, %Int.as.AssignWith.impl.Op.specific_fn.loc9
// CHECK:STDOUT:   %impl.elem0.loc9_7: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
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
// CHECK:STDOUT:   %AssignWith.type.034: type = facet_type <@AssignWith, @AssignWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.f1e: %AssignWith.type.034 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %AssignWith.assoc_type.e61: type = assoc_entity_type @AssignWith, @AssignWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc0.387: %AssignWith.assoc_type.e61 = assoc_entity element0, imports.%Core.Op.c3a [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.a83: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Other, %Self.f1e) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.743: %AssignWith.WithSelf.Op.type.a83 = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.type.6f3: type = facet_type <@AssignWith, @AssignWith(%Int)> [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.f45: <witness> = impl_witness imports.%AssignWith.impl_witness_table.db3, @Int.as.AssignWith.impl.7b7(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.a8b: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.7b7(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.4bb: %Int.as.AssignWith.impl.Op.type.a8b = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.989: <witness> = require_complete_type %AssignWith.type.6f3 [symbolic]
// CHECK:STDOUT:   %AssignWith.assoc_type.44c: type = assoc_entity_type @AssignWith, @AssignWith(%Int) [symbolic]
// CHECK:STDOUT:   %assoc0.c38: %AssignWith.assoc_type.44c = assoc_entity element0, imports.%Core.Op.c3a [symbolic]
// CHECK:STDOUT:   %AssignWith.facet.ba1: %AssignWith.type.6f3 = facet_value %Int, (%AssignWith.impl_witness.f45) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.f1e: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Int, %AssignWith.facet.ba1) [symbolic]
// CHECK:STDOUT:   %.6b3: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.f1e, %AssignWith.facet.ba1 [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.334: <specific function> = specific_function %Int.as.AssignWith.impl.Op.4bb, @Int.as.AssignWith.impl.Op.1(%N) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %a.param_patt.e21: %pattern_type.d94 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.cca: %pattern_type.d94 = wrapper_binding_pattern a, %a.param_patt.e21 [concrete]
// CHECK:STDOUT:   %b.param_patt.1a2: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.3ca: %pattern_type.d94 = wrapper_binding_pattern b, %b.param_patt.1a2 [concrete]
// CHECK:STDOUT:   %AssignWith.type.496: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %AssignWith.assoc_type.090: type = assoc_entity_type @AssignWith, @AssignWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc0.085: %AssignWith.assoc_type.090 = assoc_entity element0, imports.%Core.Op.c3a [concrete]
// CHECK:STDOUT:   %complete_type.362: <witness> = complete_type_witness %AssignWith.type.496 [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.fae: <witness> = impl_witness imports.%AssignWith.impl_witness_table.db3, @Int.as.AssignWith.impl.7b7(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.cea: %AssignWith.type.496 = facet_value %i32, (%AssignWith.impl_witness.fae) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.837: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.cea) [concrete]
// CHECK:STDOUT:   %.f13: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.837, %AssignWith.facet.cea [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.5d8: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.7b7(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.fa5: %Int.as.AssignWith.impl.Op.type.5d8 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.443: <specific function> = specific_function %Int.as.AssignWith.impl.Op.fa5, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.7c8: @AssignWith.WithSelf.%AssignWith.assoc_type (%AssignWith.assoc_type.e61) = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, loaded [symbolic = @AssignWith.WithSelf.%assoc0 (constants.%assoc0.387)]
// CHECK:STDOUT:   %Core.Op.c3a: @AssignWith.WithSelf.%AssignWith.WithSelf.Op.type (%AssignWith.WithSelf.Op.type.a83) = import_ref Core//prelude/operators/assign, Op, loaded [symbolic = @AssignWith.WithSelf.%AssignWith.WithSelf.Op (constants.%AssignWith.WithSelf.Op.743)]
// CHECK:STDOUT:   %Core.import_ref.a17: @Int.as.AssignWith.impl.7b7.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.a8b) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.7b7.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.4bb)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.db3 = impl_witness_table (%Core.import_ref.a17), @Int.as.AssignWith.impl.7b7 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignInt(%N.loc6_15.2: Core.IntLiteral) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AssignWith.type.loc8_5.2: type = facet_type <@AssignWith, @AssignWith(%Int.loc6_51.1)> [symbolic = %AssignWith.type.loc8_5.2 (constants.%AssignWith.type.6f3)]
// CHECK:STDOUT:   %require_complete.loc8: <witness> = require_complete_type %AssignWith.type.loc8_5.2 [symbolic = %require_complete.loc8 (constants.%require_complete.989)]
// CHECK:STDOUT:   %AssignWith.assoc_type: type = assoc_entity_type @AssignWith, @AssignWith(%Int.loc6_51.1) [symbolic = %AssignWith.assoc_type (constants.%AssignWith.assoc_type.44c)]
// CHECK:STDOUT:   %assoc0: @AssignInt.%AssignWith.assoc_type (%AssignWith.assoc_type.44c) = assoc_entity element0, imports.%Core.Op.c3a [symbolic = %assoc0 (constants.%assoc0.c38)]
// CHECK:STDOUT:   %AssignWith.impl_witness: <witness> = impl_witness imports.%AssignWith.impl_witness_table.db3, @Int.as.AssignWith.impl.7b7(%N.loc6_15.1) [symbolic = %AssignWith.impl_witness (constants.%AssignWith.impl_witness.f45)]
// CHECK:STDOUT:   %AssignWith.facet: @AssignInt.%AssignWith.type.loc8_5.2 (%AssignWith.type.6f3) = facet_value %Int.loc6_51.1, (%AssignWith.impl_witness) [symbolic = %AssignWith.facet (constants.%AssignWith.facet.ba1)]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Int.loc6_51.1, %AssignWith.facet) [symbolic = %AssignWith.WithSelf.Op.type (constants.%AssignWith.WithSelf.Op.type.f1e)]
// CHECK:STDOUT:   %.loc8_5.2: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type, %AssignWith.facet [symbolic = %.loc8_5.2 (constants.%.6b3)]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.7b7(%N.loc6_15.1) [symbolic = %Int.as.AssignWith.impl.Op.type (constants.%Int.as.AssignWith.impl.Op.type.a8b)]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op: @AssignInt.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.a8b) = struct_value () [symbolic = %Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.4bb)]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn: <specific function> = specific_function %Int.as.AssignWith.impl.Op, @Int.as.AssignWith.impl.Op.1(%N.loc6_15.1) [symbolic = %Int.as.AssignWith.impl.Op.specific_fn (constants.%Int.as.AssignWith.impl.Op.specific_fn.334)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @AssignInt.%Int.loc6_51.1 (%Int), %b.param: @AssignInt.%Int.loc6_51.1 (%Int)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: ref @AssignInt.%Int.loc6_51.1 (%Int) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @AssignInt.%Int.loc6_51.1 (%Int) = name_ref b, %b
// CHECK:STDOUT:     %AssignWith.type.loc8_5.1: type = facet_type <@AssignWith, @AssignWith(constants.%Int)> [symbolic = %AssignWith.type.loc8_5.2 (constants.%AssignWith.type.6f3)]
// CHECK:STDOUT:     %.loc8_5.1: @AssignInt.%AssignWith.assoc_type (%AssignWith.assoc_type.44c) = specific_constant imports.%Core.import_ref.7c8, @AssignWith.WithSelf(constants.%Int, constants.%Self.f1e) [symbolic = %assoc0 (constants.%assoc0.c38)]
// CHECK:STDOUT:     %Op.ref: @AssignInt.%AssignWith.assoc_type (%AssignWith.assoc_type.44c) = name_ref Op, %.loc8_5.1 [symbolic = %assoc0 (constants.%assoc0.c38)]
// CHECK:STDOUT:     %impl.elem0: @AssignInt.%.loc8_5.2 (%.6b3) = impl_witness_access constants.%AssignWith.impl_witness.f45, element0 [symbolic = %Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.4bb)]
// CHECK:STDOUT:     %bound_method.loc8_5.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.AssignWith.impl.Op.1(constants.%N) [symbolic = %Int.as.AssignWith.impl.Op.specific_fn (constants.%Int.as.AssignWith.impl.Op.specific_fn.334)]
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
// CHECK:STDOUT:   %AssignWith.type.loc8_5.2 => constants.%AssignWith.type.496
// CHECK:STDOUT:   %require_complete.loc8 => constants.%complete_type.362
// CHECK:STDOUT:   %AssignWith.assoc_type => constants.%AssignWith.assoc_type.090
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.085
// CHECK:STDOUT:   %AssignWith.impl_witness => constants.%AssignWith.impl_witness.fae
// CHECK:STDOUT:   %AssignWith.facet => constants.%AssignWith.facet.cea
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type => constants.%AssignWith.WithSelf.Op.type.837
// CHECK:STDOUT:   %.loc8_5.2 => constants.%.f13
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type => constants.%Int.as.AssignWith.impl.Op.type.5d8
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op => constants.%Int.as.AssignWith.impl.Op.fa5
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn => constants.%Int.as.AssignWith.impl.Op.specific_fn.443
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
// CHECK:STDOUT:   %AssignWith.type.61f: type = facet_type <@AssignWith, @AssignWith(%Celsius)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.b87: <witness> = impl_witness @i32.as.AssignWith.impl.%AssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %i32.as.AssignWith.impl.Op.type: type = fn_type @i32.as.AssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %i32.as.AssignWith.impl.Op: %i32.as.AssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.facet.169: %AssignWith.type.61f = facet_value %i32, (%AssignWith.impl_witness.b87) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.a96: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Celsius, %AssignWith.facet.169) [concrete]
// CHECK:STDOUT:   %.a1e: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.a96, %AssignWith.facet.169 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%n.param: ref %i32, %c.param: %Celsius) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %n.ref: ref %i32 = name_ref n, %n
// CHECK:STDOUT:   %c.ref: %Celsius = name_ref c, %c
// CHECK:STDOUT:   %impl.elem0: %.a1e = impl_witness_access constants.%AssignWith.impl_witness.b87, element0 [concrete = constants.%i32.as.AssignWith.impl.Op]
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
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.00a: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.229: %ptr.as.Copy.impl.Op.type.00a = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.732: <witness> = impl_witness imports.%Copy.impl_witness_table.39f, @ptr.as.Copy.impl(%Base) [concrete]
// CHECK:STDOUT:   %Copy.facet.115: %Copy.type = facet_value %ptr.cd2, (%Copy.impl_witness.732) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.2e2: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.115) [concrete]
// CHECK:STDOUT:   %.33c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.2e2, %Copy.facet.115 [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.f28: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%Base) [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.e5f: %ptr.as.Copy.impl.Op.type.f28 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %ptr.as.Copy.impl.Op.e5f, @ptr.as.Copy.impl.Op(%Base) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.3180: @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op.type (%ptr.as.Copy.impl.Op.type.00a) = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op (constants.%ptr.as.Copy.impl.Op.229)]
// CHECK:STDOUT:   %Copy.impl_witness_table.39f = impl_witness_table (%Core.import_ref.3180), @ptr.as.Copy.impl [concrete]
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
// CHECK:STDOUT:   %impl.elem0: %.33c = impl_witness_access constants.%Copy.impl_witness.732, element0 [concrete = constants.%ptr.as.Copy.impl.Op.e5f]
// CHECK:STDOUT:   %bound_method.loc15_5.1: <bound method> = bound_method %.loc15_5.3, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.Copy.impl.Op(constants.%Base) [concrete = constants.%ptr.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_5.2: <bound method> = bound_method %.loc15_5.3, %specific_fn
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.call: init %ptr.cd2 = call %bound_method.loc15_5.2(%.loc15_5.3)
// CHECK:STDOUT:   assign %p.ref, %ptr.as.Copy.impl.Op.call
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15(%self.param: ref %ptr.cd2) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- char.carbon = $char.2
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %char: type = class_type @Char [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %AssignWith.type.fa5: type = facet_type <@AssignWith, @AssignWith(%char)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6f8: type = facet_type <@ImplicitAs, @ImplicitAs(%char)> [concrete]
// CHECK:STDOUT:   %U.ae3: %ImplicitAs.type.6f8 = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %char.as.AssignWith.impl.Op.type.7c7df6.1: type = fn_type @char.as.AssignWith.impl.Op.1, @char.as.AssignWith.impl.d8b(%U.ae3) [symbolic]
// CHECK:STDOUT:   %char.as.AssignWith.impl.Op.5a7bd6.1: %char.as.AssignWith.impl.Op.type.7c7df6.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %char.as.AssignWith.impl.Op.type.7c7df6.2: type = fn_type @char.as.AssignWith.impl.Op.2, @char.as.AssignWith.impl.d8b(%U.ae3) [symbolic]
// CHECK:STDOUT:   %char.as.AssignWith.impl.Op.5a7bd6.2: %char.as.AssignWith.impl.Op.type.7c7df6.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.55c: <witness> = impl_witness imports.%AssignWith.impl_witness_table.2e8 [concrete]
// CHECK:STDOUT:   %AssignWith.facet.62d: %AssignWith.type.fa5 = facet_value %char, (%AssignWith.impl_witness.55c) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.242: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%char, %AssignWith.facet.62d) [concrete]
// CHECK:STDOUT:   %.c79: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.242, %AssignWith.facet.62d [concrete]
// CHECK:STDOUT:   %char.as.AssignWith.impl.Op.type.43d: type = fn_type @char.as.AssignWith.impl.Op.3 [concrete]
// CHECK:STDOUT:   %char.as.AssignWith.impl.Op.cc7: %char.as.AssignWith.impl.Op.type.43d = struct_value () [concrete]
// CHECK:STDOUT:   %.4ac: Core.CharLiteral = char_value U+0078 [concrete]
// CHECK:STDOUT:   %AssignWith.type.831: type = facet_type <@AssignWith, @AssignWith(Core.CharLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.39e: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.828 [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.6f8 = facet_value Core.CharLiteral, (%ImplicitAs.impl_witness.39e) [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.5f6: <witness> = impl_witness imports.%AssignWith.impl_witness_table.411, @char.as.AssignWith.impl.d8b(%ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.db0: %AssignWith.type.831 = facet_value %char, (%AssignWith.impl_witness.5f6) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.d60: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(Core.CharLiteral, %AssignWith.facet.db0) [concrete]
// CHECK:STDOUT:   %.610: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.d60, %AssignWith.facet.db0 [concrete]
// CHECK:STDOUT:   %char.as.AssignWith.impl.Op.type.747543.1: type = fn_type @char.as.AssignWith.impl.Op.2, @char.as.AssignWith.impl.d8b(%ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %char.as.AssignWith.impl.Op.6d7019.1: %char.as.AssignWith.impl.Op.type.747543.1 = struct_value () [concrete]
// CHECK:STDOUT:   %char.as.AssignWith.impl.Op.type.747543.2: type = fn_type @char.as.AssignWith.impl.Op.1, @char.as.AssignWith.impl.d8b(%ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %char.as.AssignWith.impl.Op.6d7019.2: %char.as.AssignWith.impl.Op.type.747543.2 = struct_value () [concrete]
// CHECK:STDOUT:   %char.as.AssignWith.impl.Op.specific_fn.345151.1: <specific function> = specific_function %char.as.AssignWith.impl.Op.6d7019.2, @char.as.AssignWith.impl.Op.1(%ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %char.as.AssignWith.impl.Op.specific_fn.345151.2: <specific function> = specific_function %char.as.AssignWith.impl.Op.6d7019.1, @char.as.AssignWith.impl.Op.2(%ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.af4: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%char, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.ac9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.af4, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.CharLiteral.as.ImplicitAs.impl.Convert.type: type = fn_type @Core.CharLiteral.as.ImplicitAs.impl.Convert [concrete]
// CHECK:STDOUT:   %Core.CharLiteral.as.ImplicitAs.impl.Convert: %Core.CharLiteral.as.ImplicitAs.impl.Convert.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.CharLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %.4ac, %Core.CharLiteral.as.ImplicitAs.impl.Convert [concrete]
// CHECK:STDOUT:   %int_120: %char = int_value 120 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.98d: @char.as.AssignWith.impl.d8b.%char.as.AssignWith.impl.Op.type.2 (%char.as.AssignWith.impl.Op.type.7c7df6.1) = import_ref Core//prelude/types/char, loc{{\d+_\d+}}, loaded [symbolic = @char.as.AssignWith.impl.d8b.%char.as.AssignWith.impl.Op.2 (constants.%char.as.AssignWith.impl.Op.5a7bd6.1)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.411 = impl_witness_table (%Core.import_ref.98d), @char.as.AssignWith.impl.d8b [concrete]
// CHECK:STDOUT:   %Core.Op.e7a: @char.as.AssignWith.impl.d8b.%char.as.AssignWith.impl.Op.type.1 (%char.as.AssignWith.impl.Op.type.7c7df6.2) = import_ref Core//prelude/types/char, Op, loaded [symbolic = @char.as.AssignWith.impl.d8b.%char.as.AssignWith.impl.Op.1 (constants.%char.as.AssignWith.impl.Op.5a7bd6.2)]
// CHECK:STDOUT:   %Core.import_ref.9c3: %char.as.AssignWith.impl.Op.type.43d = import_ref Core//prelude/types/char, loc{{\d+_\d+}}, loaded [concrete = constants.%char.as.AssignWith.impl.Op.cc7]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.2e8 = impl_witness_table (%Core.import_ref.9c3), @char.as.AssignWith.impl.c88 [concrete]
// CHECK:STDOUT:   %Core.import_ref.06c: %Core.CharLiteral.as.ImplicitAs.impl.Convert.type = import_ref Core//prelude/types/char, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.CharLiteral.as.ImplicitAs.impl.Convert]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.828 = impl_witness_table (%Core.import_ref.06c), @Core.CharLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%c.param: ref %char, %d.param: %char) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref.loc8: ref %char = name_ref c, %c
// CHECK:STDOUT:   %d.ref: %char = name_ref d, %d
// CHECK:STDOUT:   %impl.elem0.loc8: %.c79 = impl_witness_access constants.%AssignWith.impl_witness.55c, element0 [concrete = constants.%char.as.AssignWith.impl.Op.cc7]
// CHECK:STDOUT:   %bound_method.loc8: <bound method> = bound_method %c.ref.loc8, %impl.elem0.loc8
// CHECK:STDOUT:   %char.as.AssignWith.impl.Op.call.loc8: init %empty_tuple.type = call %bound_method.loc8(%c.ref.loc8, %d.ref)
// CHECK:STDOUT:   %c.ref.loc9: ref %char = name_ref c, %c
// CHECK:STDOUT:   %.loc9_7.1: Core.CharLiteral = char_value U+0078 [concrete = constants.%.4ac]
// CHECK:STDOUT:   %impl.elem0.loc9_5: %.610 = impl_witness_access constants.%AssignWith.impl_witness.5f6, element0 [concrete = constants.%char.as.AssignWith.impl.Op.6d7019.2]
// CHECK:STDOUT:   %bound_method.loc9_5.1: <bound method> = bound_method %c.ref.loc9, %impl.elem0.loc9_5
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0.loc9_5, @char.as.AssignWith.impl.Op.1(constants.%ImplicitAs.facet) [concrete = constants.%char.as.AssignWith.impl.Op.specific_fn.345151.1]
// CHECK:STDOUT:   %bound_method.loc9_5.2: <bound method> = bound_method %c.ref.loc9, %specific_fn
// CHECK:STDOUT:   %.loc9_5: %char.as.AssignWith.impl.Op.type.747543.1 = specific_constant imports.%Core.Op.e7a, @char.as.AssignWith.impl.d8b(constants.%ImplicitAs.facet) [concrete = constants.%char.as.AssignWith.impl.Op.6d7019.1]
// CHECK:STDOUT:   %Op.ref: %char.as.AssignWith.impl.Op.type.747543.1 = name_ref Op, %.loc9_5 [concrete = constants.%char.as.AssignWith.impl.Op.6d7019.1]
// CHECK:STDOUT:   %char.as.AssignWith.impl.Op.bound: <bound method> = bound_method %c.ref.loc9, %Op.ref
// CHECK:STDOUT:   %char.as.AssignWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @char.as.AssignWith.impl.Op.2(constants.%ImplicitAs.facet) [concrete = constants.%char.as.AssignWith.impl.Op.specific_fn.345151.2]
// CHECK:STDOUT:   %bound_method.loc9_5.3: <bound method> = bound_method %c.ref.loc9, %char.as.AssignWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc9_7: %.ac9 = impl_witness_access constants.%ImplicitAs.impl_witness.39e, element0 [concrete = constants.%Core.CharLiteral.as.ImplicitAs.impl.Convert]
// CHECK:STDOUT:   %bound_method.loc9_7: <bound method> = bound_method %.loc9_7.1, %impl.elem0.loc9_7 [concrete = constants.%Core.CharLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %Core.CharLiteral.as.ImplicitAs.impl.Convert.call: init %char = call %bound_method.loc9_7(%.loc9_7.1) [concrete = constants.%int_120]
// CHECK:STDOUT:   %.loc9_7.2: %char = value_of_initializer %Core.CharLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_120]
// CHECK:STDOUT:   %.loc9_7.3: %char = converted %.loc9_7.1, %.loc9_7.2 [concrete = constants.%int_120]
// CHECK:STDOUT:   %char.as.AssignWith.impl.Op.call.loc9: init %empty_tuple.type = call %bound_method.loc9_5.3(%c.ref.loc9, %.loc9_7.3)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
