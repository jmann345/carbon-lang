// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/builtin/float_mixed.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/builtin/float_mixed.carbon

// When one operand of an operator has a floating-point type and the other one
// converts implicitly to it, it is converted
// (docs/design/expressions/arithmetic.md, "Built-in types").

// --- arithmetic.carbon

library "[[@TEST_NAME]]";

fn F(x: f64, single: f32, n: i32, small: u16, c: const f64) {
  //@dump-sem-ir-begin
  let unused literal_right: f64 = x * 2.0;
  let unused literal_left: f64 = 2.0 * x;
  //@dump-sem-ir-end
  let unused int_literal: f64 = x + 1;
  let unused narrower_right: f64 = x - single;
  let unused narrower_left: f64 = single / x;
  let unused integer_right: f64 = x * n;
  let unused integer_left: f64 = n * x;
  let unused smaller_integer: f32 = single * small;
  let unused const_right: f64 = x + c;
  let unused const_left: f64 = c + x;
}

// --- comparison.carbon

library "[[@TEST_NAME]]";

fn F(x: f64, single: f32, n: i32) -> bool {
  //@dump-sem-ir-begin
  if (x > 1.0) { return true; }
  //@dump-sem-ir-end
  if (1.0 <= x) { return true; }
  if (x == 0) { return true; }
  if (0 != x) { return true; }
  if (x < single) { return true; }
  if (single >= x) { return true; }
  return x == n or n < x;
}

// --- compound_assignment.carbon

library "[[@TEST_NAME]]";

fn F(ref x: f64, single: f32, n: i32) {
  x += 1.5;
  x -= 1;
  x *= single;
  x /= n;
}

// --- generic.carbon

library "[[@TEST_NAME]]";

// The impls for two operands of one type are `final`, so they are selected
// when the generic is checked, for every `N`.
fn Twice[N: Core.IntLiteral](x: Core.Float(N)) -> Core.Float(N) {
  return x + x;
}

fn F(x: f64) -> f64 {
  return Twice(x) * 2;
}

// --- fail_todo_generic_result.carbon

library "[[@TEST_NAME]]";

// TODO: The result has type `Core.Float(N)` for every `N`, but the impl that is
// selected here is not `final`, so the generic does not see its `Result`. The
// integer types have the same limit.
fn Twice[N: Core.IntLiteral](x: Core.Float(N)) -> Core.Float(N) {
  // CHECK:STDERR:        ╭─┤ fail_todo_generic_result.carbon:[[@LINE+9]]:3
  // CHECK:STDERR: ->     │   return x * 2.0;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·      ┃        `Core.Float(N).(Core.MulWith(Core.FloatLiteral).Result)` to
  // CHECK:STDERR:        ·      ┃        `Core.Float(N)`
  // CHECK:STDERR:        ·      ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return x * 2.0;
}

// --- library_impl_is_selected.carbon

library "[[@TEST_NAME]]";

// A type that converts to `f64` can still have its own operators.
class Meters {
  var value: f64;
}

impl Meters as Core.ImplicitAs(f64) {
  fn Convert(self) -> f64 { return self.value; }
}

impl f64 as Core.MulWith(Meters) where .Result = bool {
  fn Op(unused self, unused other: Meters) -> bool { return true; }
}

impl Meters as Core.MulWith(f64) where .Result = bool {
  fn Op(unused self, unused other: f64) -> bool { return true; }
}

fn F(x: f64, m: Meters) {
  let unused right: bool = x * m;
  let unused left: bool = m * x;
  // Without an impl of its own, the operand converts.
  let unused converted: f64 = x + m;
}

// --- fail_const_left.carbon

library "[[@TEST_NAME]]";

// `const f64` converts to `f64` as an operand of an `f64`, but is no
// floating-point type itself. The integer types behave the same way.
fn F(c: const f64) {
  // CHECK:STDERR:        ╭─┤ fail_const_left.carbon:[[@LINE+9]]:3
  // CHECK:STDERR: ->     │   c * 2.0;
  // CHECK:STDERR:        ·   ┳━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot access member of interface
  // CHECK:STDERR:        ·      ┃        `Core.MulWith(Core.FloatLiteral)` in type `const f64` that does
  // CHECK:STDERR:        ·      ┃        not implement that interface
  // CHECK:STDERR:        ·      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  c * 2.0;

  // CHECK:STDERR:        ╭─┤ fail_const_left.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   c * c;
  // CHECK:STDERR:        ·   ┳━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot access member of interface `Core.MulWith(const f64)` in
  // CHECK:STDERR:        ·      ┃        type `const f64` that does not implement that interface
  // CHECK:STDERR:        ·      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  c * c;
}

// --- fail_lossy.carbon

library "[[@TEST_NAME]]";

fn F(single: f32, n: i32, wide: i64, x: f64) {
  // Not every `i32` has an `f32` value.
  // CHECK:STDERR:        ╭─┤ fail_lossy.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   single * n;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot access member of interface `Core.MulWith(i32)` in type
  // CHECK:STDERR:        ·      ┃        `f32` that does not implement that interface
  // CHECK:STDERR:        ·      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  single * n;
  // Not every `i64` has an `f64` value.
  // CHECK:STDERR:        ╭─┤ fail_lossy.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   x == wide;
  // CHECK:STDERR:        ·   ┳━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot access member of interface `Core.EqWith(i64)` in type `f64`
  // CHECK:STDERR:        ·      ┃        that does not implement that interface
  // CHECK:STDERR:        ·      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  x == wide;
}

// --- fail_narrowing_assignment.carbon

library "[[@TEST_NAME]]";

fn F(ref single: f32, x: f64) {
  // CHECK:STDERR:        ╭─┤ fail_narrowing_assignment.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   single += x;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot access member of interface `Core.AddAssignWith(f64)` in
  // CHECK:STDERR:        ·      ┃        type `f32` that does not implement that interface
  // CHECK:STDERR:        ·      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  single += x;
}

// --- fail_literal_not_exact.carbon

library "[[@TEST_NAME]]";

fn F(single: f32) -> bool {
  // 2^24 + 1 has no `f32` value.
  // CHECK:STDERR:        ╭─┤ fail_literal_not_exact.carbon:[[@LINE+14]]:19
  // CHECK:STDERR: ->     │   return single < 16777217;
  // CHECK:STDERR:        ·                   ┳━━━━━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: integer value 16777217 cannot be represented
  // CHECK:STDERR:        ·                      ┃        exactly in floating-point type `f32`
  // CHECK:STDERR:        ·                      ┃        [IntLossyConversionToFloat]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/float.carbon
  // CHECK:STDERR:        │   fn Less(self, other: Self) -> bool = "float.less";
  // CHECK:STDERR:        ·                 ─────┬─────
  // CHECK:STDERR:        ·                      ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                         │ [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return single < 16777217;
}

// CHECK:STDOUT: --- arithmetic.carbon = $arithmetic.2
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Float.b0ed4c.1: type = class_type @Float, @Float(%N) [symbolic]
// CHECK:STDOUT:   %f64.761: type = class_type @Float, @Float(%int_64) [concrete]
// CHECK:STDOUT:   %pattern_type.667: type = pattern_type %f64.761 [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %f32.3bc: type = class_type @Float, @Float(%int_32) [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %int_16: Core.IntLiteral = int_value 16 [concrete]
// CHECK:STDOUT:   %u16: type = class_type @UInt, @UInt(%int_16) [concrete]
// CHECK:STDOUT:   %const.953: type = const_type %f64.761 [concrete]
// CHECK:STDOUT:   %literal_right.patt: %pattern_type.667 = value_binding_pattern literal_right [concrete]
// CHECK:STDOUT:   %float.cce: Core.FloatLiteral = float_literal_value 20e-1 [concrete]
// CHECK:STDOUT:   %MulWith.type.b3f: type = facet_type <@MulWith, @MulWith(Core.FloatLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.9b1c9f.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Float.b0ed4c.1)> [symbolic]
// CHECK:STDOUT:   %U.ee5: %ImplicitAs.type.9b1c9f.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Float.as.MulWith.impl.Op.type.ceb87c.1: type = fn_type @Float.as.MulWith.impl.Op.2, @Float.as.MulWith.impl.9d2(%N, %U.ee5) [symbolic]
// CHECK:STDOUT:   %Float.as.MulWith.impl.Op.a8ba40.1: %Float.as.MulWith.impl.Op.type.ceb87c.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Float.as.MulWith.impl.Op.type.ceb87c.2: type = fn_type @Float.as.MulWith.impl.Op.3, @Float.as.MulWith.impl.9d2(%N, %U.ee5) [symbolic]
// CHECK:STDOUT:   %Float.as.MulWith.impl.Op.a8ba40.2: %Float.as.MulWith.impl.Op.type.ceb87c.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.ee5: %ImplicitAs.type.9b1c9f.1 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.MulWith.impl.Op.type.bbc03e.1: type = fn_type @T.as_type.as.MulWith.impl.Op.1, @T.as_type.as.MulWith.impl.829(%N, %T.ee5) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.MulWith.impl.Op.cd8ad2.1: %T.as_type.as.MulWith.impl.Op.type.bbc03e.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.MulWith.impl.Op.type.bbc03e.2: type = fn_type @T.as_type.as.MulWith.impl.Op.2, @T.as_type.as.MulWith.impl.829(%N, %T.ee5) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.MulWith.impl.Op.cd8ad2.2: %T.as_type.as.MulWith.impl.Op.type.bbc03e.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.04b: type = facet_type <@ImplicitAs, @ImplicitAs(%f64.761)> [concrete]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.type.72b: type = fn_type @Core.FloatLiteral.as.ImplicitAs.impl.Convert, @Core.FloatLiteral.as.ImplicitAs.impl(%N) [symbolic]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.be9: %Core.FloatLiteral.as.ImplicitAs.impl.Convert.type.72b = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.f5d: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.93c, @Core.FloatLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.784: %ImplicitAs.type.04b = facet_value Core.FloatLiteral, (%ImplicitAs.impl_witness.f5d) [concrete]
// CHECK:STDOUT:   %MulWith.impl_witness.1de: <witness> = impl_witness imports.%MulWith.impl_witness_table.962, @Float.as.MulWith.impl.9d2(%int_64, %ImplicitAs.facet.784) [concrete]
// CHECK:STDOUT:   %MulWith.facet.1bf: %MulWith.type.b3f = facet_value %f64.761, (%MulWith.impl_witness.1de) [concrete]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type.094: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(Core.FloatLiteral, %MulWith.facet.1bf) [concrete]
// CHECK:STDOUT:   %.27c: type = fn_type_with_self_type %MulWith.WithSelf.Op.type.094, %MulWith.facet.1bf [concrete]
// CHECK:STDOUT:   %Float.as.MulWith.impl.Op.type.b2f49a.1: type = fn_type @Float.as.MulWith.impl.Op.3, @Float.as.MulWith.impl.9d2(%int_64, %ImplicitAs.facet.784) [concrete]
// CHECK:STDOUT:   %Float.as.MulWith.impl.Op.2b4760.1: %Float.as.MulWith.impl.Op.type.b2f49a.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Float.as.MulWith.impl.Op.type.b2f49a.2: type = fn_type @Float.as.MulWith.impl.Op.2, @Float.as.MulWith.impl.9d2(%int_64, %ImplicitAs.facet.784) [concrete]
// CHECK:STDOUT:   %Float.as.MulWith.impl.Op.2b4760.2: %Float.as.MulWith.impl.Op.type.b2f49a.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Float.as.MulWith.impl.Op.specific_fn.1b52a3.1: <specific function> = specific_function %Float.as.MulWith.impl.Op.2b4760.2, @Float.as.MulWith.impl.Op.2(%int_64, %ImplicitAs.facet.784) [concrete]
// CHECK:STDOUT:   %Float.as.MulWith.impl.Op.specific_fn.1b52a3.2: <specific function> = specific_function %Float.as.MulWith.impl.Op.2b4760.1, @Float.as.MulWith.impl.Op.3(%int_64, %ImplicitAs.facet.784) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.5fb: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%f64.761, %ImplicitAs.facet.784) [concrete]
// CHECK:STDOUT:   %.8ea: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.5fb, %ImplicitAs.facet.784 [concrete]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.type.adf: type = fn_type @Core.FloatLiteral.as.ImplicitAs.impl.Convert, @Core.FloatLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.a16: %Core.FloatLiteral.as.ImplicitAs.impl.Convert.type.adf = struct_value () [concrete]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %float.cce, %Core.FloatLiteral.as.ImplicitAs.impl.Convert.a16 [concrete]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.FloatLiteral.as.ImplicitAs.impl.Convert.a16, @Core.FloatLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method.3fd: <bound method> = bound_method %float.cce, %Core.FloatLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %float.d3d: %f64.761 = float_value 2 [concrete]
// CHECK:STDOUT:   %literal_left.patt: %pattern_type.667 = value_binding_pattern literal_left [concrete]
// CHECK:STDOUT:   %MulWith.type.897: type = facet_type <@MulWith, @MulWith(%f64.761)> [concrete]
// CHECK:STDOUT:   %MulWith.impl_witness.731: <witness> = impl_witness imports.%MulWith.impl_witness_table.434, @T.as_type.as.MulWith.impl.829(%int_64, %ImplicitAs.facet.784) [concrete]
// CHECK:STDOUT:   %MulWith.facet.f58: %MulWith.type.897 = facet_value Core.FloatLiteral, (%MulWith.impl_witness.731) [concrete]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type.14a: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(%f64.761, %MulWith.facet.f58) [concrete]
// CHECK:STDOUT:   %.a1f: type = fn_type_with_self_type %MulWith.WithSelf.Op.type.14a, %MulWith.facet.f58 [concrete]
// CHECK:STDOUT:   %T.as_type.as.MulWith.impl.Op.type.bb7420.1: type = fn_type @T.as_type.as.MulWith.impl.Op.2, @T.as_type.as.MulWith.impl.829(%int_64, %ImplicitAs.facet.784) [concrete]
// CHECK:STDOUT:   %T.as_type.as.MulWith.impl.Op.a24755.1: %T.as_type.as.MulWith.impl.Op.type.bb7420.1 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.MulWith.impl.Op.type.bb7420.2: type = fn_type @T.as_type.as.MulWith.impl.Op.1, @T.as_type.as.MulWith.impl.829(%int_64, %ImplicitAs.facet.784) [concrete]
// CHECK:STDOUT:   %T.as_type.as.MulWith.impl.Op.a24755.2: %T.as_type.as.MulWith.impl.Op.type.bb7420.2 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.MulWith.impl.Op.bound.ee5872.1: <bound method> = bound_method %float.cce, %T.as_type.as.MulWith.impl.Op.a24755.2 [concrete]
// CHECK:STDOUT:   %T.as_type.as.MulWith.impl.Op.specific_fn.f7c0e0.1: <specific function> = specific_function %T.as_type.as.MulWith.impl.Op.a24755.2, @T.as_type.as.MulWith.impl.Op.1(%int_64, %ImplicitAs.facet.784) [concrete]
// CHECK:STDOUT:   %bound_method.87d7b1.1: <bound method> = bound_method %float.cce, %T.as_type.as.MulWith.impl.Op.specific_fn.f7c0e0.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.MulWith.impl.Op.bound.ee5872.2: <bound method> = bound_method %float.cce, %T.as_type.as.MulWith.impl.Op.a24755.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.MulWith.impl.Op.specific_fn.f7c0e0.2: <specific function> = specific_function %T.as_type.as.MulWith.impl.Op.a24755.1, @T.as_type.as.MulWith.impl.Op.2(%int_64, %ImplicitAs.facet.784) [concrete]
// CHECK:STDOUT:   %bound_method.87d7b1.2: <bound method> = bound_method %float.cce, %T.as_type.as.MulWith.impl.Op.specific_fn.f7c0e0.2 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.466cb5.2 = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.b5a1: @Float.as.MulWith.impl.9d2.%Float.as.MulWith.impl.Op.type.2 (%Float.as.MulWith.impl.Op.type.ceb87c.1) = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, loaded [symbolic = @Float.as.MulWith.impl.9d2.%Float.as.MulWith.impl.Op.2 (constants.%Float.as.MulWith.impl.Op.a8ba40.1)]
// CHECK:STDOUT:   %MulWith.impl_witness_table.962 = impl_witness_table (%Core.import_ref.466cb5.2, %Core.import_ref.b5a1), @Float.as.MulWith.impl.9d2 [concrete]
// CHECK:STDOUT:   %Core.Op.01e: @Float.as.MulWith.impl.9d2.%Float.as.MulWith.impl.Op.type.1 (%Float.as.MulWith.impl.Op.type.ceb87c.2) = import_ref Core//prelude/types/float, Op, loaded [symbolic = @Float.as.MulWith.impl.9d2.%Float.as.MulWith.impl.Op.1 (constants.%Float.as.MulWith.impl.Op.a8ba40.2)]
// CHECK:STDOUT:   %Core.import_ref.466cb5.3 = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.2e1: @T.as_type.as.MulWith.impl.829.%T.as_type.as.MulWith.impl.Op.type.2 (%T.as_type.as.MulWith.impl.Op.type.bbc03e.1) = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.MulWith.impl.829.%T.as_type.as.MulWith.impl.Op.2 (constants.%T.as_type.as.MulWith.impl.Op.cd8ad2.1)]
// CHECK:STDOUT:   %MulWith.impl_witness_table.434 = impl_witness_table (%Core.import_ref.466cb5.3, %Core.import_ref.2e1), @T.as_type.as.MulWith.impl.829 [concrete]
// CHECK:STDOUT:   %Core.Op.4f0: @T.as_type.as.MulWith.impl.829.%T.as_type.as.MulWith.impl.Op.type.1 (%T.as_type.as.MulWith.impl.Op.type.bbc03e.2) = import_ref Core//prelude/types/float, Op, loaded [symbolic = @T.as_type.as.MulWith.impl.829.%T.as_type.as.MulWith.impl.Op.1 (constants.%T.as_type.as.MulWith.impl.Op.cd8ad2.2)]
// CHECK:STDOUT:   %Core.import_ref.c42: @Core.FloatLiteral.as.ImplicitAs.impl.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.type (%Core.FloatLiteral.as.ImplicitAs.impl.Convert.type.72b) = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, loaded [symbolic = @Core.FloatLiteral.as.ImplicitAs.impl.%Core.FloatLiteral.as.ImplicitAs.impl.Convert (constants.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.be9)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.93c = impl_witness_table (%Core.import_ref.c42), @Core.FloatLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%x.param: %f64.761, %single.param: %f32.3bc, %n.param: %i32, %small.param: %u16, %c.param: %const.953) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref.loc6: %f64.761 = name_ref x, %x
// CHECK:STDOUT:   %float.loc6: Core.FloatLiteral = float_literal_value 20e-1 [concrete = constants.%float.cce]
// CHECK:STDOUT:   %impl.elem1.loc6: %.27c = impl_witness_access constants.%MulWith.impl_witness.1de, element1 [concrete = constants.%Float.as.MulWith.impl.Op.2b4760.2]
// CHECK:STDOUT:   %bound_method.loc6_37.1: <bound method> = bound_method %x.ref.loc6, %impl.elem1.loc6
// CHECK:STDOUT:   %specific_fn.loc6_37: <specific function> = specific_function %impl.elem1.loc6, @Float.as.MulWith.impl.Op.2(constants.%int_64, constants.%ImplicitAs.facet.784) [concrete = constants.%Float.as.MulWith.impl.Op.specific_fn.1b52a3.1]
// CHECK:STDOUT:   %bound_method.loc6_37.2: <bound method> = bound_method %x.ref.loc6, %specific_fn.loc6_37
// CHECK:STDOUT:   %.loc6_37.1: %Float.as.MulWith.impl.Op.type.b2f49a.1 = specific_constant imports.%Core.Op.01e, @Float.as.MulWith.impl.9d2(constants.%int_64, constants.%ImplicitAs.facet.784) [concrete = constants.%Float.as.MulWith.impl.Op.2b4760.1]
// CHECK:STDOUT:   %Op.ref.loc6: %Float.as.MulWith.impl.Op.type.b2f49a.1 = name_ref Op, %.loc6_37.1 [concrete = constants.%Float.as.MulWith.impl.Op.2b4760.1]
// CHECK:STDOUT:   %Float.as.MulWith.impl.Op.bound.loc6: <bound method> = bound_method %x.ref.loc6, %Op.ref.loc6
// CHECK:STDOUT:   %Float.as.MulWith.impl.Op.specific_fn.loc6: <specific function> = specific_function %Op.ref.loc6, @Float.as.MulWith.impl.Op.3(constants.%int_64, constants.%ImplicitAs.facet.784) [concrete = constants.%Float.as.MulWith.impl.Op.specific_fn.1b52a3.2]
// CHECK:STDOUT:   %bound_method.loc6_37.3: <bound method> = bound_method %x.ref.loc6, %Float.as.MulWith.impl.Op.specific_fn.loc6
// CHECK:STDOUT:   %impl.elem0.loc6: %.8ea = impl_witness_access constants.%ImplicitAs.impl_witness.f5d, element0 [concrete = constants.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.a16]
// CHECK:STDOUT:   %bound_method.loc6_39.1: <bound method> = bound_method %float.loc6, %impl.elem0.loc6 [concrete = constants.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc6_39: <specific function> = specific_function %impl.elem0.loc6, @Core.FloatLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_39.2: <bound method> = bound_method %float.loc6, %specific_fn.loc6_39 [concrete = constants.%bound_method.3fd]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.call.loc6: init %f64.761 = call %bound_method.loc6_39.2(%float.loc6) [concrete = constants.%float.d3d]
// CHECK:STDOUT:   %.loc6_39.1: %f64.761 = value_of_initializer %Core.FloatLiteral.as.ImplicitAs.impl.Convert.call.loc6 [concrete = constants.%float.d3d]
// CHECK:STDOUT:   %.loc6_39.2: %f64.761 = converted %float.loc6, %.loc6_39.1 [concrete = constants.%float.d3d]
// CHECK:STDOUT:   %Float.as.MulWith.impl.Op.call.loc6: init %f64.761 = call %bound_method.loc6_37.3(%x.ref.loc6, %.loc6_39.2)
// CHECK:STDOUT:   %.loc6_37.2: %f64.761 = value_of_initializer %Float.as.MulWith.impl.Op.call.loc6
// CHECK:STDOUT:   %.loc6_37.3: %f64.761 = converted %Float.as.MulWith.impl.Op.call.loc6, %.loc6_37.2
// CHECK:STDOUT:   %f64.loc6: type = type_literal constants.%f64.761 [concrete = constants.%f64.761]
// CHECK:STDOUT:   %literal_right: %f64.761 = wrapper_binding literal_right, %.loc6_37.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %literal_right.patt: %pattern_type.667 = value_binding_pattern literal_right [concrete = constants.%literal_right.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %float.loc7: Core.FloatLiteral = float_literal_value 20e-1 [concrete = constants.%float.cce]
// CHECK:STDOUT:   %x.ref.loc7: %f64.761 = name_ref x, %x
// CHECK:STDOUT:   %impl.elem1.loc7: %.a1f = impl_witness_access constants.%MulWith.impl_witness.731, element1 [concrete = constants.%T.as_type.as.MulWith.impl.Op.a24755.2]
// CHECK:STDOUT:   %bound_method.loc7_38.1: <bound method> = bound_method %float.loc7, %impl.elem1.loc7 [concrete = constants.%T.as_type.as.MulWith.impl.Op.bound.ee5872.1]
// CHECK:STDOUT:   %specific_fn.loc7_38: <specific function> = specific_function %impl.elem1.loc7, @T.as_type.as.MulWith.impl.Op.1(constants.%int_64, constants.%ImplicitAs.facet.784) [concrete = constants.%T.as_type.as.MulWith.impl.Op.specific_fn.f7c0e0.1]
// CHECK:STDOUT:   %bound_method.loc7_38.2: <bound method> = bound_method %float.loc7, %specific_fn.loc7_38 [concrete = constants.%bound_method.87d7b1.1]
// CHECK:STDOUT:   %.loc7_38.1: %T.as_type.as.MulWith.impl.Op.type.bb7420.1 = specific_constant imports.%Core.Op.4f0, @T.as_type.as.MulWith.impl.829(constants.%int_64, constants.%ImplicitAs.facet.784) [concrete = constants.%T.as_type.as.MulWith.impl.Op.a24755.1]
// CHECK:STDOUT:   %Op.ref.loc7: %T.as_type.as.MulWith.impl.Op.type.bb7420.1 = name_ref Op, %.loc7_38.1 [concrete = constants.%T.as_type.as.MulWith.impl.Op.a24755.1]
// CHECK:STDOUT:   %T.as_type.as.MulWith.impl.Op.bound.loc7: <bound method> = bound_method %float.loc7, %Op.ref.loc7 [concrete = constants.%T.as_type.as.MulWith.impl.Op.bound.ee5872.2]
// CHECK:STDOUT:   %T.as_type.as.MulWith.impl.Op.specific_fn.loc7: <specific function> = specific_function %Op.ref.loc7, @T.as_type.as.MulWith.impl.Op.2(constants.%int_64, constants.%ImplicitAs.facet.784) [concrete = constants.%T.as_type.as.MulWith.impl.Op.specific_fn.f7c0e0.2]
// CHECK:STDOUT:   %bound_method.loc7_38.3: <bound method> = bound_method %float.loc7, %T.as_type.as.MulWith.impl.Op.specific_fn.loc7 [concrete = constants.%bound_method.87d7b1.2]
// CHECK:STDOUT:   %impl.elem0.loc7: %.8ea = impl_witness_access constants.%ImplicitAs.impl_witness.f5d, element0 [concrete = constants.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.a16]
// CHECK:STDOUT:   %bound_method.loc7_34.1: <bound method> = bound_method %float.loc7, %impl.elem0.loc7 [concrete = constants.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc7_34: <specific function> = specific_function %impl.elem0.loc7, @Core.FloatLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_34.2: <bound method> = bound_method %float.loc7, %specific_fn.loc7_34 [concrete = constants.%bound_method.3fd]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.call.loc7: init %f64.761 = call %bound_method.loc7_34.2(%float.loc7) [concrete = constants.%float.d3d]
// CHECK:STDOUT:   %.loc7_34.1: %f64.761 = value_of_initializer %Core.FloatLiteral.as.ImplicitAs.impl.Convert.call.loc7 [concrete = constants.%float.d3d]
// CHECK:STDOUT:   %.loc7_34.2: %f64.761 = converted %float.loc7, %.loc7_34.1 [concrete = constants.%float.d3d]
// CHECK:STDOUT:   %T.as_type.as.MulWith.impl.Op.call.loc7: init %f64.761 = call %bound_method.loc7_38.3(%.loc7_34.2, %x.ref.loc7)
// CHECK:STDOUT:   %.loc7_38.2: %f64.761 = value_of_initializer %T.as_type.as.MulWith.impl.Op.call.loc7
// CHECK:STDOUT:   %.loc7_38.3: %f64.761 = converted %T.as_type.as.MulWith.impl.Op.call.loc7, %.loc7_38.2
// CHECK:STDOUT:   %f64.loc7: type = type_literal constants.%f64.761 [concrete = constants.%f64.761]
// CHECK:STDOUT:   %literal_left: %f64.761 = wrapper_binding literal_left, %.loc7_38.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %literal_left.patt: %pattern_type.667 = value_binding_pattern literal_left [concrete = constants.%literal_left.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- comparison.carbon = $comparison.2
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Float.b0ed4c.1: type = class_type @Float, @Float(%N) [symbolic]
// CHECK:STDOUT:   %f64.761: type = class_type @Float, @Float(%int_64) [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %f32.3bc: type = class_type @Float, @Float(%int_32) [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %float.6da: Core.FloatLiteral = float_literal_value 10e-1 [concrete]
// CHECK:STDOUT:   %OrderedWith.type.ae4: type = facet_type <@OrderedWith, @OrderedWith(Core.FloatLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.9b1c9f.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Float.b0ed4c.1)> [symbolic]
// CHECK:STDOUT:   %U.ee5: %ImplicitAs.type.9b1c9f.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Float.as.OrderedWith.impl.Greater.type.c2fa0a.1: type = fn_type @Float.as.OrderedWith.impl.Greater.2, @Float.as.OrderedWith.impl.546(%N, %U.ee5) [symbolic]
// CHECK:STDOUT:   %Float.as.OrderedWith.impl.Greater.8fd23f.1: %Float.as.OrderedWith.impl.Greater.type.c2fa0a.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Float.as.OrderedWith.impl.Less.type.332690.1: type = fn_type @Float.as.OrderedWith.impl.Less.2, @Float.as.OrderedWith.impl.546(%N, %U.ee5) [symbolic]
// CHECK:STDOUT:   %Float.as.OrderedWith.impl.Less.601426.1: %Float.as.OrderedWith.impl.Less.type.332690.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Float.as.OrderedWith.impl.Greater.type.c2fa0a.2: type = fn_type @Float.as.OrderedWith.impl.Greater.3, @Float.as.OrderedWith.impl.546(%N, %U.ee5) [symbolic]
// CHECK:STDOUT:   %Float.as.OrderedWith.impl.Greater.8fd23f.2: %Float.as.OrderedWith.impl.Greater.type.c2fa0a.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.04b: type = facet_type <@ImplicitAs, @ImplicitAs(%f64.761)> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.type.72b: type = fn_type @Core.FloatLiteral.as.ImplicitAs.impl.Convert, @Core.FloatLiteral.as.ImplicitAs.impl(%N) [symbolic]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.be9: %Core.FloatLiteral.as.ImplicitAs.impl.Convert.type.72b = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.f5d: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.93c, @Core.FloatLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.784: %ImplicitAs.type.04b = facet_value Core.FloatLiteral, (%ImplicitAs.impl_witness.f5d) [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.be7: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.d68, @Float.as.OrderedWith.impl.546(%int_64, %ImplicitAs.facet.784) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.f9d: %OrderedWith.type.ae4 = facet_value %f64.761, (%OrderedWith.impl_witness.be7) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.6f7: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(Core.FloatLiteral, %OrderedWith.facet.f9d) [concrete]
// CHECK:STDOUT:   %.672: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.6f7, %OrderedWith.facet.f9d [concrete]
// CHECK:STDOUT:   %Float.as.OrderedWith.impl.Greater.type.090bfa.1: type = fn_type @Float.as.OrderedWith.impl.Greater.3, @Float.as.OrderedWith.impl.546(%int_64, %ImplicitAs.facet.784) [concrete]
// CHECK:STDOUT:   %Float.as.OrderedWith.impl.Greater.8cd766.1: %Float.as.OrderedWith.impl.Greater.type.090bfa.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Float.as.OrderedWith.impl.Greater.type.090bfa.2: type = fn_type @Float.as.OrderedWith.impl.Greater.2, @Float.as.OrderedWith.impl.546(%int_64, %ImplicitAs.facet.784) [concrete]
// CHECK:STDOUT:   %Float.as.OrderedWith.impl.Greater.8cd766.2: %Float.as.OrderedWith.impl.Greater.type.090bfa.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Float.as.OrderedWith.impl.Greater.specific_fn.b70acc.1: <specific function> = specific_function %Float.as.OrderedWith.impl.Greater.8cd766.2, @Float.as.OrderedWith.impl.Greater.2(%int_64, %ImplicitAs.facet.784) [concrete]
// CHECK:STDOUT:   %Float.as.OrderedWith.impl.Greater.specific_fn.b70acc.2: <specific function> = specific_function %Float.as.OrderedWith.impl.Greater.8cd766.1, @Float.as.OrderedWith.impl.Greater.3(%int_64, %ImplicitAs.facet.784) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.5fb: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%f64.761, %ImplicitAs.facet.784) [concrete]
// CHECK:STDOUT:   %.8ea: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.5fb, %ImplicitAs.facet.784 [concrete]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.type.adf: type = fn_type @Core.FloatLiteral.as.ImplicitAs.impl.Convert, @Core.FloatLiteral.as.ImplicitAs.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.a16: %Core.FloatLiteral.as.ImplicitAs.impl.Convert.type.adf = struct_value () [concrete]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %float.6da, %Core.FloatLiteral.as.ImplicitAs.impl.Convert.a16 [concrete]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.FloatLiteral.as.ImplicitAs.impl.Convert.a16, @Core.FloatLiteral.as.ImplicitAs.impl.Convert(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method.b2b: <bound method> = bound_method %float.6da, %Core.FloatLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %float.a71: %f64.761 = float_value 1 [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.d17: <witness> = impl_witness imports.%Copy.impl_witness_table.99c [concrete]
// CHECK:STDOUT:   %Copy.facet.ed3: %Copy.type = facet_value bool, (%Copy.impl_witness.d17) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.8ad: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.ed3) [concrete]
// CHECK:STDOUT:   %.690: type = fn_type_with_self_type %Copy.WithSelf.Op.type.8ad, %Copy.facet.ed3 [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.bound: <bound method> = bound_method %true, %bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e0be: @Float.as.OrderedWith.impl.546.%Float.as.OrderedWith.impl.Less.type.2 (%Float.as.OrderedWith.impl.Less.type.332690.1) = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, loaded [symbolic = @Float.as.OrderedWith.impl.546.%Float.as.OrderedWith.impl.Less.2 (constants.%Float.as.OrderedWith.impl.Less.601426.1)]
// CHECK:STDOUT:   %Core.import_ref.bcd = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.adf: @Float.as.OrderedWith.impl.546.%Float.as.OrderedWith.impl.Greater.type.2 (%Float.as.OrderedWith.impl.Greater.type.c2fa0a.1) = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, loaded [symbolic = @Float.as.OrderedWith.impl.546.%Float.as.OrderedWith.impl.Greater.2 (constants.%Float.as.OrderedWith.impl.Greater.8fd23f.1)]
// CHECK:STDOUT:   %Core.import_ref.8b84 = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.d68 = impl_witness_table (%Core.import_ref.e0be, %Core.import_ref.bcd, %Core.import_ref.adf, %Core.import_ref.8b84), @Float.as.OrderedWith.impl.546 [concrete]
// CHECK:STDOUT:   %Core.Greater.d52: @Float.as.OrderedWith.impl.546.%Float.as.OrderedWith.impl.Greater.type.1 (%Float.as.OrderedWith.impl.Greater.type.c2fa0a.2) = import_ref Core//prelude/types/float, Greater, loaded [symbolic = @Float.as.OrderedWith.impl.546.%Float.as.OrderedWith.impl.Greater.1 (constants.%Float.as.OrderedWith.impl.Greater.8fd23f.2)]
// CHECK:STDOUT:   %Core.import_ref.c42: @Core.FloatLiteral.as.ImplicitAs.impl.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.type (%Core.FloatLiteral.as.ImplicitAs.impl.Convert.type.72b) = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, loaded [symbolic = @Core.FloatLiteral.as.ImplicitAs.impl.%Core.FloatLiteral.as.ImplicitAs.impl.Convert (constants.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.be9)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.93c = impl_witness_table (%Core.import_ref.c42), @Core.FloatLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.6133: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.99c = impl_witness_table (%Core.import_ref.6133), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%x.param: %f64.761, %single.param: %f32.3bc, %n.param: %i32) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref.loc6: %f64.761 = name_ref x, %x
// CHECK:STDOUT:   %float.loc6: Core.FloatLiteral = float_literal_value 10e-1 [concrete = constants.%float.6da]
// CHECK:STDOUT:   %impl.elem2: %.672 = impl_witness_access constants.%OrderedWith.impl_witness.be7, element2 [concrete = constants.%Float.as.OrderedWith.impl.Greater.8cd766.2]
// CHECK:STDOUT:   %bound_method.loc6_9.1: <bound method> = bound_method %x.ref.loc6, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc6_9: <specific function> = specific_function %impl.elem2, @Float.as.OrderedWith.impl.Greater.2(constants.%int_64, constants.%ImplicitAs.facet.784) [concrete = constants.%Float.as.OrderedWith.impl.Greater.specific_fn.b70acc.1]
// CHECK:STDOUT:   %bound_method.loc6_9.2: <bound method> = bound_method %x.ref.loc6, %specific_fn.loc6_9
// CHECK:STDOUT:   %.loc6_9: %Float.as.OrderedWith.impl.Greater.type.090bfa.1 = specific_constant imports.%Core.Greater.d52, @Float.as.OrderedWith.impl.546(constants.%int_64, constants.%ImplicitAs.facet.784) [concrete = constants.%Float.as.OrderedWith.impl.Greater.8cd766.1]
// CHECK:STDOUT:   %Greater.ref: %Float.as.OrderedWith.impl.Greater.type.090bfa.1 = name_ref Greater, %.loc6_9 [concrete = constants.%Float.as.OrderedWith.impl.Greater.8cd766.1]
// CHECK:STDOUT:   %Float.as.OrderedWith.impl.Greater.bound: <bound method> = bound_method %x.ref.loc6, %Greater.ref
// CHECK:STDOUT:   %Float.as.OrderedWith.impl.Greater.specific_fn: <specific function> = specific_function %Greater.ref, @Float.as.OrderedWith.impl.Greater.3(constants.%int_64, constants.%ImplicitAs.facet.784) [concrete = constants.%Float.as.OrderedWith.impl.Greater.specific_fn.b70acc.2]
// CHECK:STDOUT:   %bound_method.loc6_9.3: <bound method> = bound_method %x.ref.loc6, %Float.as.OrderedWith.impl.Greater.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc6_11: %.8ea = impl_witness_access constants.%ImplicitAs.impl_witness.f5d, element0 [concrete = constants.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.a16]
// CHECK:STDOUT:   %bound_method.loc6_11.1: <bound method> = bound_method %float.loc6, %impl.elem0.loc6_11 [concrete = constants.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc6_11: <specific function> = specific_function %impl.elem0.loc6_11, @Core.FloatLiteral.as.ImplicitAs.impl.Convert(constants.%int_64) [concrete = constants.%Core.FloatLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_11.2: <bound method> = bound_method %float.loc6, %specific_fn.loc6_11 [concrete = constants.%bound_method.b2b]
// CHECK:STDOUT:   %Core.FloatLiteral.as.ImplicitAs.impl.Convert.call.loc6: init %f64.761 = call %bound_method.loc6_11.2(%float.loc6) [concrete = constants.%float.a71]
// CHECK:STDOUT:   %.loc6_11.1: %f64.761 = value_of_initializer %Core.FloatLiteral.as.ImplicitAs.impl.Convert.call.loc6 [concrete = constants.%float.a71]
// CHECK:STDOUT:   %.loc6_11.2: %f64.761 = converted %float.loc6, %.loc6_11.1 [concrete = constants.%float.a71]
// CHECK:STDOUT:   %Float.as.OrderedWith.impl.Greater.call: init bool = call %bound_method.loc6_9.3(%x.ref.loc6, %.loc6_11.2)
// CHECK:STDOUT:   %.loc6_14.1: bool = value_of_initializer %Float.as.OrderedWith.impl.Greater.call
// CHECK:STDOUT:   %.loc6_14.2: bool = converted %Float.as.OrderedWith.impl.Greater.call, %.loc6_14.1
// CHECK:STDOUT:   if %.loc6_14.2 br !if.then.loc6 else br !if.else.loc6
// CHECK:STDOUT:
// CHECK:STDOUT: !if.then.loc6:
// CHECK:STDOUT:   %true.loc6: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %impl.elem0.loc6_25: %.690 = impl_witness_access constants.%Copy.impl_witness.d17, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc6_25: <bound method> = bound_method %true.loc6, %impl.elem0.loc6_25 [concrete = constants.%bool.as.Copy.impl.Op.bound]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call.loc6: init bool = call %bound_method.loc6_25(%true.loc6) [concrete = constants.%true]
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call.loc6
// CHECK:STDOUT:
// CHECK:STDOUT: !if.else.loc6:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !if.then.loc8:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !if.else.loc8:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !if.then.loc9:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !if.else.loc9:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !if.then.loc10:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !if.else.loc10:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !if.then.loc11:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !if.else.loc11:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !if.then.loc12:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !if.else.loc12:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !or.rhs:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !or.result:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
