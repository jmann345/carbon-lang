// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/arithmetic_operators.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/arithmetic_operators.carbon

// TODO: test implicit conversions when supported

library "[[@TEST_NAME]]";
import Cpp inline '''c++
class Int16;
class Int32;
class Int64;

class Int16 {
public:
  // TODO: support non-const qualified operators
  auto operator+(Int32) const -> Int32;
  auto operator-(Int32) const -> Int32;
  auto operator*(Int32) const -> Int32;
  auto operator/(Int32) const -> Int32;
  auto operator%(Int32) const -> Int32;

  // Tests `class + builtin` works
  auto operator+(short) const -> Int16;
  auto operator-(short) const -> Int16;
  auto operator*(short) const -> Int16;
  auto operator/(short) const -> Int16;
  auto operator%(short) const -> Int16;

  auto operator+=(short) const -> Int16&;
  auto operator-=(short) const -> Int16&;
  auto operator*=(short) const -> Int16&;
  auto operator/=(short) const -> Int16&;
  auto operator%=(short) const -> Int16&;

  auto operator-() const -> Int64;
};

auto operator+(short, Int16) -> Int16;
auto operator-(short, Int16) -> Int16;
auto operator*(short, Int16) -> Int16;
auto operator/(short, Int16) -> Int16;
auto operator%(short, Int16) -> Int16;

class Int32 {
public:
  // Intentionally not const-qualified
  auto operator+(Int16) const -> Int32;
  auto operator-(Int16) const -> Int32;
  auto operator*(Int16) const -> Int32;
  auto operator/(Int16) const -> Int32;
  auto operator%(Int16) const -> Int32;

  auto operator+(Int32) const -> Int32;
  auto operator-(Int32) const -> Int32;
  auto operator*(Int32) const -> Int32;
  auto operator/(Int32) const -> Int32;
  auto operator%(Int32) const -> Int32;

  auto operator-() const -> Int32;

  auto operator++() -> void;
  auto operator--() -> void;

  auto operator+=(Int32) -> void;
  auto operator-=(Int32) -> void;
  auto operator*=(Int32) -> void;
  auto operator/=(Int32) -> void;
  auto operator%=(Int32) -> void;
};

class Int64;
auto operator+(Int64, Int32) -> Int64;
auto operator-(Int64, Int32) -> Int64;
auto operator*(Int64, Int32) -> Int64;
auto operator/(Int64, Int32) -> Int64;
auto operator%(Int64, Int32) -> Int64;

class Int64 {
public:
  auto operator+=(Int32) -> void;
  auto operator-=(Int32) -> void;
  auto operator*=(Int32) -> void;
  auto operator/=(Int32) -> void;
  auto operator%=(Int32) -> void;

  // Tests hidden friends work
  friend auto operator+(Int32 x, Int64 y) -> Int64 {
    return y + x;
  }
  friend auto operator-(Int32 x, Int64 y) -> Int64 {
    return y + x;
  }
  friend auto operator*(Int32 x, Int64 y) -> Int64 {
    return y + x;
  }
  friend auto operator/(Int32 x, Int64 y) -> Int64 {
    return y + x;
  }
  friend auto operator%(Int32 x, Int64 y) -> Int64 {
    return y + x;
  }
};
''';

// TODO: Refactor when `.Result impls Core.Destroy` is possible.
// `Result` is a workaround for `.Result impls Core.Destroy`. This funciton
// ought to be defined as
// ```
// AddWith[U: type, T: Core.AddWith(U) where .Result impls Core.Destroy](x: T, y: T)
// ```
fn AddWith[
  Result: Core.Destroy,
  U: Core.Destroy,
  T: Core.Destroy & Core.AddWith(U) where .Result = Result
](unused result: Result, x: T, y: U) {
  //@dump-sem-ir-begin
  x + y;
  //@dump-sem-ir-end
}

// TODO: Refactor when `.Result impls Core.Destroy` is possible.
fn SubWith[
  Result: Core.Destroy,
  U: Core.Destroy,
  T: Core.Destroy & Core.SubWith(U) where .Result = Result
](unused result: Result, x: T, y: U) {
  //@dump-sem-ir-begin
  x - y;
  //@dump-sem-ir-end
}

// TODO: Refactor when `.Result impls Core.Destroy` is possible.
fn MulWith[
  Result: Core.Destroy,
  U: Core.Destroy,
  T: Core.Destroy & Core.MulWith(U) where .Result = Result
](unused result: Result, x: T, y: U) {
  //@dump-sem-ir-begin
  x * y;
  //@dump-sem-ir-end
}

// TODO: Refactor when `.Result impls Core.Destroy` is possible.
fn DivWith[
  Result: Core.Destroy,
  U: Core.Destroy,
  T: Core.Destroy & Core.DivWith(U) where .Result = Result
](unused result: Result, x: T, y: U) {
  //@dump-sem-ir-begin
  x / y;
  //@dump-sem-ir-end
}

// TODO: Refactor when `.Result impls Core.Destroy` is possible.
fn ModWith[
  Result: Core.Destroy,
  U: Core.Destroy,
  T: Core.Destroy & Core.ModWith(U) where .Result = Result
](unused result: Result, x: T, y: U) {
  //@dump-sem-ir-begin
  x % y;
  //@dump-sem-ir-end
}

fn TestOpWith(a: Cpp.Int16, b: Cpp.Int32, c: Cpp.Int32, d: Cpp.Int64, x: i16) {
  // i16 `op` Int16
  AddWith(Cpp.Int16.Int16(), x, a);
  SubWith(Cpp.Int16.Int16(), x, a);
  MulWith(Cpp.Int16.Int16(), x, a);
  DivWith(Cpp.Int16.Int16(), x, a);
  ModWith(Cpp.Int16.Int16(), x, a);

  // Int16 `op` i16
  AddWith(Cpp.Int16.Int16(), a, x);
  SubWith(Cpp.Int16.Int16(), a, x);
  MulWith(Cpp.Int16.Int16(), a, x);
  DivWith(Cpp.Int16.Int16(), a, x);
  ModWith(Cpp.Int16.Int16(), a, x);

  // Int16 `op` Int32
  AddWith(Cpp.Int32.Int32(), a, b);
  SubWith(Cpp.Int32.Int32(), a, b);
  MulWith(Cpp.Int32.Int32(), a, b);
  DivWith(Cpp.Int32.Int32(), a, b);
  ModWith(Cpp.Int32.Int32(), a, b);

  // Int32 `op` Int16
  AddWith(Cpp.Int32.Int32(), b, a);
  SubWith(Cpp.Int32.Int32(), b, a);
  MulWith(Cpp.Int32.Int32(), b, a);
  DivWith(Cpp.Int32.Int32(), b, a);
  ModWith(Cpp.Int32.Int32(), b, a);

  // Int32 `op` Int32
  AddWith(Cpp.Int32.Int32(), b, c);
  SubWith(Cpp.Int32.Int32(), b, c);
  MulWith(Cpp.Int32.Int32(), b, c);
  DivWith(Cpp.Int32.Int32(), b, c);
  ModWith(Cpp.Int32.Int32(), b, c);

  // Int32 `op` Int64
  AddWith(Cpp.Int64.Int64(), c, d);
  SubWith(Cpp.Int64.Int64(), c, d);
  MulWith(Cpp.Int64.Int64(), c, d);
  DivWith(Cpp.Int64.Int64(), c, d);
  ModWith(Cpp.Int64.Int64(), c, d);

  // Int64 `op` Int32
  AddWith(Cpp.Int64.Int64(), d, c);
  SubWith(Cpp.Int64.Int64(), d, c);
  MulWith(Cpp.Int64.Int64(), d, c);
  DivWith(Cpp.Int64.Int64(), d, c);
  ModWith(Cpp.Int64.Int64(), d, c);
}

fn AddAssignWith[U: type, T: Core.AddAssignWith(U)](var x: T, y: U) {
  //@dump-sem-ir-begin
  x += y;
  //@dump-sem-ir-end
}

fn SubAssignWith[U: type, T: Core.SubAssignWith(U)](var x: T, y: U) {
  //@dump-sem-ir-begin
  x -= y;
  //@dump-sem-ir-end
}

fn MulAssignWith[U: type, T: Core.MulAssignWith(U)](var x: T, y: U) {
  //@dump-sem-ir-begin
  x *= y;
  //@dump-sem-ir-end
}

fn DivAssignWith[U: type, T: Core.DivAssignWith(U)](var x: T, y: U) {
  //@dump-sem-ir-begin
  x /= y;
  //@dump-sem-ir-end
}

fn ModAssignWith[U: type, T: Core.ModAssignWith(U)](var x: T, y: U) {
  //@dump-sem-ir-begin
  x %= y;
  //@dump-sem-ir-end
}

fn TestOpAssignWith(int16: Cpp.Int16, int32: Cpp.Int32, int64: Cpp.Int64, x: i16) {
  // Int16 `op` i16
  AddAssignWith(int16, x);
  SubAssignWith(int16, x);
  MulAssignWith(int16, x);
  DivAssignWith(int16, x);
  ModAssignWith(int16, x);

  // Int32 `op` Int32
  AddAssignWith(int32, int32);
  SubAssignWith(int32, int32);
  MulAssignWith(int32, int32);
  DivAssignWith(int32, int32);
  ModAssignWith(int32, int32);

  // Int64 `op` Int32
  AddAssignWith(int64, int32);
  SubAssignWith(int64, int32);
  MulAssignWith(int64, int32);
  DivAssignWith(int64, int32);
  ModAssignWith(int64, int32);
}

fn TestInc[T: Core.Inc](var x: T) {
  //@dump-sem-ir-begin
  ++x;
  //@dump-sem-ir-end
}

fn TestDec[T: Core.Dec](var x: T) {
  //@dump-sem-ir-begin
  --x;
  //@dump-sem-ir-end
}

// TODO: Refactor when `.Result impls Core.Destroy` is possible.
fn TestNegate[
  Result: Core.Destroy,
  T: Core.Destroy & Core.Negate where .Result = Result
](unused y: Result, x: T) {
  //@dump-sem-ir-begin
  -x;
  //@dump-sem-ir-end
}

fn TestUnaryOperators(a: Cpp.Int16, b: Cpp.Int32) {
  TestInc(b);
  TestDec(b);

  TestNegate(Cpp.Int64.Int64(), a);
  TestNegate(Cpp.Int32.Int32(), b);
}

fn TestNamedConstraints[
  T: Core.Destroy & Core.Add & Core.Sub & Core.Mul & Core.Div & Core.Mod &
     Core.AddAssign & Core.SubAssign & Core.MulAssign & Core.DivAssign &
     Core.ModAssign
](var x: T, y: T) {
  x + y;
  x - y;
  x * y;
  x / y;
  x % y;
  x += y;
  x -= y;
  x *= y;
  x /= y;
  x %= y;
}

fn CallNamedConstraints(a: Cpp.Int32, b: Cpp.Int32) {
  TestNamedConstraints(a, b);
}

// CHECK:STDOUT: --- arithmetic_operators.carbon = $arithmetic_operators
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %pattern_type.96a: type = pattern_type %Destroy.type [concrete]
// CHECK:STDOUT:   %Result.patt: %pattern_type.96a = symbolic_binding_pattern Result, 0 [symbolic]
// CHECK:STDOUT:   %Result: %Destroy.type = symbolic_binding Result, 0 [symbolic]
// CHECK:STDOUT:   %U.patt.316: %pattern_type.96a = symbolic_binding_pattern U, 1 [symbolic]
// CHECK:STDOUT:   %U.ab8: %Destroy.type = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %AddWith.type.2223cb.1: type = facet_type <@AddWith.1, @AddWith.1(%Other)> [symbolic]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %Self.fa2aec.1: %AddWith.type.2223cb.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %AddWith.assoc_type.ee893a.1: type = assoc_entity_type @AddWith.1, @AddWith.1(%Other) [symbolic]
// CHECK:STDOUT:   %assoc1.247cba.1: %AddWith.assoc_type.ee893a.1 = assoc_entity element1, imports.%Core.Op.e04 [symbolic]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.ce5: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%Other, %Self.fa2aec.1) [symbolic]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.675: %AddWith.WithSelf.Op.type.ce5 = struct_value () [symbolic]
// CHECK:STDOUT:   %U.as_type.6dc: type = facet_access_type %U.ab8 [symbolic]
// CHECK:STDOUT:   %AddWith.type.e05: type = facet_type <@AddWith.1, @AddWith.1(%U.as_type.6dc)> [symbolic]
// CHECK:STDOUT:   %facet_type.6a2: type = facet_type <@AddWith.1, @AddWith.1(%U.as_type.6dc) & @Destroy> [symbolic]
// CHECK:STDOUT:   %.Self.frozen.e70: %facet_type.6a2 = symbolic_binding .Self [symbolic]
// CHECK:STDOUT:   %AddWith.assoc_type.b8c: type = assoc_entity_type @AddWith.1, @AddWith.1(%U.as_type.6dc) [symbolic]
// CHECK:STDOUT:   %assoc0.6b2: %AddWith.assoc_type.b8c = assoc_entity element0, imports.%Core.Result.7c1 [symbolic]
// CHECK:STDOUT:   %assoc1.f96: %AddWith.assoc_type.b8c = assoc_entity element1, imports.%Core.Op.e04 [symbolic]
// CHECK:STDOUT:   %require_complete.e9d: <witness> = require_complete_type %facet_type.6a2 [symbolic]
// CHECK:STDOUT:   %.Self.frozen.as_type.d5b: type = facet_access_type %.Self.frozen.e70 [symbolic]
// CHECK:STDOUT:   %rewrite.elem0.9f2: type = rewrite_target %.Self.frozen.e70, @AddWith.1, @AddWith.1(%U.as_type.6dc), element0 [symbolic]
// CHECK:STDOUT:   %Result.as_type: type = facet_access_type %Result [symbolic]
// CHECK:STDOUT:   %.Self.58b: %facet_type.6a2 = symbolic_binding .Self [symbolic]
// CHECK:STDOUT:   %rewrite.elem0.571: type = rewrite_target %.Self.58b, @AddWith.1, @AddWith.1(%U.as_type.6dc), element0 [symbolic]
// CHECK:STDOUT:   %facet_type.e61: type = facet_type <@AddWith.1, @AddWith.1(%U.as_type.6dc) & @Destroy where %rewrite.elem0.571 = %Result.as_type> [symbolic]
// CHECK:STDOUT:   %pattern_type.f7b: type = pattern_type %facet_type.e61 [symbolic]
// CHECK:STDOUT:   %T.patt.7ac: %pattern_type.f7b = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %T.6eb: %facet_type.e61 = symbolic_binding T, 2 [symbolic]
// CHECK:STDOUT:   %pattern_type.c94db8.1: type = pattern_type %Result.as_type [symbolic]
// CHECK:STDOUT:   %result.param_patt.0f6: %pattern_type.c94db8.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %result.patt.19f1bd.1: %pattern_type.c94db8.1 = wrapper_binding_pattern result, %result.param_patt.0f6 [symbolic]
// CHECK:STDOUT:   %T.as_type.846: type = facet_access_type %T.6eb [symbolic]
// CHECK:STDOUT:   %pattern_type.6b7: type = pattern_type %T.as_type.846 [symbolic]
// CHECK:STDOUT:   %x.param_patt.15b: %pattern_type.6b7 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.a7e: %pattern_type.6b7 = wrapper_binding_pattern x, %x.param_patt.15b [symbolic]
// CHECK:STDOUT:   %pattern_type.87e: type = pattern_type %U.as_type.6dc [symbolic]
// CHECK:STDOUT:   %y.param_patt.add: %pattern_type.87e = value_param_pattern [symbolic]
// CHECK:STDOUT:   %y.patt.360: %pattern_type.87e = wrapper_binding_pattern y, %y.param_patt.add [symbolic]
// CHECK:STDOUT:   %require_complete.209: <witness> = require_complete_type %AddWith.type.e05 [symbolic]
// CHECK:STDOUT:   %AddWith.lookup_impl_witness.d92: <witness> = lookup_impl_witness %T.6eb, @AddWith.1, @AddWith.1(%U.as_type.6dc) [symbolic]
// CHECK:STDOUT:   %AddWith.facet.837: %AddWith.type.e05 = facet_value %T.as_type.846, (%AddWith.lookup_impl_witness.d92) [symbolic]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.2ac: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%U.as_type.6dc, %AddWith.facet.837) [symbolic]
// CHECK:STDOUT:   %.b38: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.2ac, %AddWith.facet.837 [symbolic]
// CHECK:STDOUT:   %impl.elem1.3aa: %.b38 = impl_witness_access %AddWith.lookup_impl_witness.d92, element1 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.69b: <specific function> = specific_impl_function %impl.elem1.3aa, @AddWith.WithSelf.Op(%U.as_type.6dc, %AddWith.facet.837) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubWith.type.da19d5.1: type = facet_type <@SubWith.1, @SubWith.1(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.de5b14.1: %SubWith.type.da19d5.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %SubWith.assoc_type.dcd231.1: type = assoc_entity_type @SubWith.1, @SubWith.1(%Other) [symbolic]
// CHECK:STDOUT:   %assoc1.d5c412.1: %SubWith.assoc_type.dcd231.1 = assoc_entity element1, imports.%Core.Op.3f2 [symbolic]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.556: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(%Other, %Self.de5b14.1) [symbolic]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.394: %SubWith.WithSelf.Op.type.556 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubWith.type.4d0: type = facet_type <@SubWith.1, @SubWith.1(%U.as_type.6dc)> [symbolic]
// CHECK:STDOUT:   %facet_type.a92: type = facet_type <@SubWith.1, @SubWith.1(%U.as_type.6dc) & @Destroy> [symbolic]
// CHECK:STDOUT:   %.Self.frozen.e79: %facet_type.a92 = symbolic_binding .Self [symbolic]
// CHECK:STDOUT:   %SubWith.assoc_type.6ee: type = assoc_entity_type @SubWith.1, @SubWith.1(%U.as_type.6dc) [symbolic]
// CHECK:STDOUT:   %assoc0.828: %SubWith.assoc_type.6ee = assoc_entity element0, imports.%Core.Result.a0a [symbolic]
// CHECK:STDOUT:   %assoc1.fc6: %SubWith.assoc_type.6ee = assoc_entity element1, imports.%Core.Op.3f2 [symbolic]
// CHECK:STDOUT:   %require_complete.542: <witness> = require_complete_type %facet_type.a92 [symbolic]
// CHECK:STDOUT:   %.Self.frozen.as_type.74f: type = facet_access_type %.Self.frozen.e79 [symbolic]
// CHECK:STDOUT:   %rewrite.elem0.8cf: type = rewrite_target %.Self.frozen.e79, @SubWith.1, @SubWith.1(%U.as_type.6dc), element0 [symbolic]
// CHECK:STDOUT:   %.Self.4d8: %facet_type.a92 = symbolic_binding .Self [symbolic]
// CHECK:STDOUT:   %rewrite.elem0.381: type = rewrite_target %.Self.4d8, @SubWith.1, @SubWith.1(%U.as_type.6dc), element0 [symbolic]
// CHECK:STDOUT:   %facet_type.d23: type = facet_type <@SubWith.1, @SubWith.1(%U.as_type.6dc) & @Destroy where %rewrite.elem0.381 = %Result.as_type> [symbolic]
// CHECK:STDOUT:   %pattern_type.ef0: type = pattern_type %facet_type.d23 [symbolic]
// CHECK:STDOUT:   %T.patt.afb: %pattern_type.ef0 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %T.8ab: %facet_type.d23 = symbolic_binding T, 2 [symbolic]
// CHECK:STDOUT:   %T.as_type.0665: type = facet_access_type %T.8ab [symbolic]
// CHECK:STDOUT:   %pattern_type.dd1: type = pattern_type %T.as_type.0665 [symbolic]
// CHECK:STDOUT:   %x.param_patt.29f: %pattern_type.dd1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.0df: %pattern_type.dd1 = wrapper_binding_pattern x, %x.param_patt.29f [symbolic]
// CHECK:STDOUT:   %require_complete.5a3: <witness> = require_complete_type %SubWith.type.4d0 [symbolic]
// CHECK:STDOUT:   %SubWith.lookup_impl_witness.7da: <witness> = lookup_impl_witness %T.8ab, @SubWith.1, @SubWith.1(%U.as_type.6dc) [symbolic]
// CHECK:STDOUT:   %SubWith.facet.b15: %SubWith.type.4d0 = facet_value %T.as_type.0665, (%SubWith.lookup_impl_witness.7da) [symbolic]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.452: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(%U.as_type.6dc, %SubWith.facet.b15) [symbolic]
// CHECK:STDOUT:   %.3c8: type = fn_type_with_self_type %SubWith.WithSelf.Op.type.452, %SubWith.facet.b15 [symbolic]
// CHECK:STDOUT:   %impl.elem1.28e: %.3c8 = impl_witness_access %SubWith.lookup_impl_witness.7da, element1 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.0fe: <specific function> = specific_impl_function %impl.elem1.28e, @SubWith.WithSelf.Op(%U.as_type.6dc, %SubWith.facet.b15) [symbolic]
// CHECK:STDOUT:   %MulWith.type.090ec3.1: type = facet_type <@MulWith.1, @MulWith.1(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.073ddf.1: %MulWith.type.090ec3.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %MulWith.assoc_type.45815a.1: type = assoc_entity_type @MulWith.1, @MulWith.1(%Other) [symbolic]
// CHECK:STDOUT:   %assoc1.968904.1: %MulWith.assoc_type.45815a.1 = assoc_entity element1, imports.%Core.Op.e6a [symbolic]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type.8b9: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(%Other, %Self.073ddf.1) [symbolic]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.55a: %MulWith.WithSelf.Op.type.8b9 = struct_value () [symbolic]
// CHECK:STDOUT:   %MulWith.type.11d: type = facet_type <@MulWith.1, @MulWith.1(%U.as_type.6dc)> [symbolic]
// CHECK:STDOUT:   %facet_type.759: type = facet_type <@MulWith.1, @MulWith.1(%U.as_type.6dc) & @Destroy> [symbolic]
// CHECK:STDOUT:   %.Self.frozen.c53: %facet_type.759 = symbolic_binding .Self [symbolic]
// CHECK:STDOUT:   %MulWith.assoc_type.87b: type = assoc_entity_type @MulWith.1, @MulWith.1(%U.as_type.6dc) [symbolic]
// CHECK:STDOUT:   %assoc0.528: %MulWith.assoc_type.87b = assoc_entity element0, imports.%Core.Result.d1c [symbolic]
// CHECK:STDOUT:   %assoc1.61c: %MulWith.assoc_type.87b = assoc_entity element1, imports.%Core.Op.e6a [symbolic]
// CHECK:STDOUT:   %require_complete.88a: <witness> = require_complete_type %facet_type.759 [symbolic]
// CHECK:STDOUT:   %.Self.frozen.as_type.a00: type = facet_access_type %.Self.frozen.c53 [symbolic]
// CHECK:STDOUT:   %rewrite.elem0.2bd: type = rewrite_target %.Self.frozen.c53, @MulWith.1, @MulWith.1(%U.as_type.6dc), element0 [symbolic]
// CHECK:STDOUT:   %.Self.8e9: %facet_type.759 = symbolic_binding .Self [symbolic]
// CHECK:STDOUT:   %rewrite.elem0.4de: type = rewrite_target %.Self.8e9, @MulWith.1, @MulWith.1(%U.as_type.6dc), element0 [symbolic]
// CHECK:STDOUT:   %facet_type.93a: type = facet_type <@MulWith.1, @MulWith.1(%U.as_type.6dc) & @Destroy where %rewrite.elem0.4de = %Result.as_type> [symbolic]
// CHECK:STDOUT:   %pattern_type.d9f: type = pattern_type %facet_type.93a [symbolic]
// CHECK:STDOUT:   %T.patt.348: %pattern_type.d9f = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %T.6e6: %facet_type.93a = symbolic_binding T, 2 [symbolic]
// CHECK:STDOUT:   %T.as_type.0d4: type = facet_access_type %T.6e6 [symbolic]
// CHECK:STDOUT:   %pattern_type.4ae: type = pattern_type %T.as_type.0d4 [symbolic]
// CHECK:STDOUT:   %x.param_patt.1c6: %pattern_type.4ae = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.15d: %pattern_type.4ae = wrapper_binding_pattern x, %x.param_patt.1c6 [symbolic]
// CHECK:STDOUT:   %require_complete.232: <witness> = require_complete_type %MulWith.type.11d [symbolic]
// CHECK:STDOUT:   %MulWith.lookup_impl_witness.bea: <witness> = lookup_impl_witness %T.6e6, @MulWith.1, @MulWith.1(%U.as_type.6dc) [symbolic]
// CHECK:STDOUT:   %MulWith.facet.adf: %MulWith.type.11d = facet_value %T.as_type.0d4, (%MulWith.lookup_impl_witness.bea) [symbolic]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type.331: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(%U.as_type.6dc, %MulWith.facet.adf) [symbolic]
// CHECK:STDOUT:   %.dd9: type = fn_type_with_self_type %MulWith.WithSelf.Op.type.331, %MulWith.facet.adf [symbolic]
// CHECK:STDOUT:   %impl.elem1.a35: %.dd9 = impl_witness_access %MulWith.lookup_impl_witness.bea, element1 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.7a5: <specific function> = specific_impl_function %impl.elem1.a35, @MulWith.WithSelf.Op(%U.as_type.6dc, %MulWith.facet.adf) [symbolic]
// CHECK:STDOUT:   %DivWith.type.f098c2.1: type = facet_type <@DivWith.1, @DivWith.1(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.1a2d8b.1: %DivWith.type.f098c2.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %DivWith.assoc_type.7caae7.1: type = assoc_entity_type @DivWith.1, @DivWith.1(%Other) [symbolic]
// CHECK:STDOUT:   %assoc1.6d81ac.1: %DivWith.assoc_type.7caae7.1 = assoc_entity element1, imports.%Core.Op.baf [symbolic]
// CHECK:STDOUT:   %DivWith.WithSelf.Op.type.224: type = fn_type @DivWith.WithSelf.Op, @DivWith.WithSelf(%Other, %Self.1a2d8b.1) [symbolic]
// CHECK:STDOUT:   %DivWith.WithSelf.Op.a80: %DivWith.WithSelf.Op.type.224 = struct_value () [symbolic]
// CHECK:STDOUT:   %DivWith.type.f5a: type = facet_type <@DivWith.1, @DivWith.1(%U.as_type.6dc)> [symbolic]
// CHECK:STDOUT:   %facet_type.4aa: type = facet_type <@DivWith.1, @DivWith.1(%U.as_type.6dc) & @Destroy> [symbolic]
// CHECK:STDOUT:   %.Self.frozen.cca: %facet_type.4aa = symbolic_binding .Self [symbolic]
// CHECK:STDOUT:   %DivWith.assoc_type.4df: type = assoc_entity_type @DivWith.1, @DivWith.1(%U.as_type.6dc) [symbolic]
// CHECK:STDOUT:   %assoc0.2b2: %DivWith.assoc_type.4df = assoc_entity element0, imports.%Core.Result.2d0 [symbolic]
// CHECK:STDOUT:   %assoc1.1e8: %DivWith.assoc_type.4df = assoc_entity element1, imports.%Core.Op.baf [symbolic]
// CHECK:STDOUT:   %require_complete.350: <witness> = require_complete_type %facet_type.4aa [symbolic]
// CHECK:STDOUT:   %.Self.frozen.as_type.569: type = facet_access_type %.Self.frozen.cca [symbolic]
// CHECK:STDOUT:   %rewrite.elem0.b59: type = rewrite_target %.Self.frozen.cca, @DivWith.1, @DivWith.1(%U.as_type.6dc), element0 [symbolic]
// CHECK:STDOUT:   %.Self.254: %facet_type.4aa = symbolic_binding .Self [symbolic]
// CHECK:STDOUT:   %rewrite.elem0.b3e: type = rewrite_target %.Self.254, @DivWith.1, @DivWith.1(%U.as_type.6dc), element0 [symbolic]
// CHECK:STDOUT:   %facet_type.541: type = facet_type <@DivWith.1, @DivWith.1(%U.as_type.6dc) & @Destroy where %rewrite.elem0.b3e = %Result.as_type> [symbolic]
// CHECK:STDOUT:   %pattern_type.97e: type = pattern_type %facet_type.541 [symbolic]
// CHECK:STDOUT:   %T.patt.645: %pattern_type.97e = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %T.6d8: %facet_type.541 = symbolic_binding T, 2 [symbolic]
// CHECK:STDOUT:   %T.as_type.78e: type = facet_access_type %T.6d8 [symbolic]
// CHECK:STDOUT:   %pattern_type.8b0: type = pattern_type %T.as_type.78e [symbolic]
// CHECK:STDOUT:   %x.param_patt.b68: %pattern_type.8b0 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.b78: %pattern_type.8b0 = wrapper_binding_pattern x, %x.param_patt.b68 [symbolic]
// CHECK:STDOUT:   %require_complete.f5f: <witness> = require_complete_type %DivWith.type.f5a [symbolic]
// CHECK:STDOUT:   %DivWith.lookup_impl_witness.e38: <witness> = lookup_impl_witness %T.6d8, @DivWith.1, @DivWith.1(%U.as_type.6dc) [symbolic]
// CHECK:STDOUT:   %DivWith.facet.71d: %DivWith.type.f5a = facet_value %T.as_type.78e, (%DivWith.lookup_impl_witness.e38) [symbolic]
// CHECK:STDOUT:   %DivWith.WithSelf.Op.type.a4a: type = fn_type @DivWith.WithSelf.Op, @DivWith.WithSelf(%U.as_type.6dc, %DivWith.facet.71d) [symbolic]
// CHECK:STDOUT:   %.1844: type = fn_type_with_self_type %DivWith.WithSelf.Op.type.a4a, %DivWith.facet.71d [symbolic]
// CHECK:STDOUT:   %impl.elem1.4dd: %.1844 = impl_witness_access %DivWith.lookup_impl_witness.e38, element1 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.995: <specific function> = specific_impl_function %impl.elem1.4dd, @DivWith.WithSelf.Op(%U.as_type.6dc, %DivWith.facet.71d) [symbolic]
// CHECK:STDOUT:   %ModWith.type.03a1dc.1: type = facet_type <@ModWith.1, @ModWith.1(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.bd5132.1: %ModWith.type.03a1dc.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %ModWith.assoc_type.144823.1: type = assoc_entity_type @ModWith.1, @ModWith.1(%Other) [symbolic]
// CHECK:STDOUT:   %assoc1.24c47c.1: %ModWith.assoc_type.144823.1 = assoc_entity element1, imports.%Core.Op.e92 [symbolic]
// CHECK:STDOUT:   %ModWith.WithSelf.Op.type.34a: type = fn_type @ModWith.WithSelf.Op, @ModWith.WithSelf(%Other, %Self.bd5132.1) [symbolic]
// CHECK:STDOUT:   %ModWith.WithSelf.Op.391: %ModWith.WithSelf.Op.type.34a = struct_value () [symbolic]
// CHECK:STDOUT:   %ModWith.type.22c: type = facet_type <@ModWith.1, @ModWith.1(%U.as_type.6dc)> [symbolic]
// CHECK:STDOUT:   %facet_type.3bc: type = facet_type <@ModWith.1, @ModWith.1(%U.as_type.6dc) & @Destroy> [symbolic]
// CHECK:STDOUT:   %.Self.frozen.dab: %facet_type.3bc = symbolic_binding .Self [symbolic]
// CHECK:STDOUT:   %ModWith.assoc_type.0d4: type = assoc_entity_type @ModWith.1, @ModWith.1(%U.as_type.6dc) [symbolic]
// CHECK:STDOUT:   %assoc0.9fd: %ModWith.assoc_type.0d4 = assoc_entity element0, imports.%Core.Result.65b [symbolic]
// CHECK:STDOUT:   %assoc1.a7a: %ModWith.assoc_type.0d4 = assoc_entity element1, imports.%Core.Op.e92 [symbolic]
// CHECK:STDOUT:   %require_complete.1f5: <witness> = require_complete_type %facet_type.3bc [symbolic]
// CHECK:STDOUT:   %.Self.frozen.as_type.70f: type = facet_access_type %.Self.frozen.dab [symbolic]
// CHECK:STDOUT:   %rewrite.elem0.5c3: type = rewrite_target %.Self.frozen.dab, @ModWith.1, @ModWith.1(%U.as_type.6dc), element0 [symbolic]
// CHECK:STDOUT:   %.Self.2e1: %facet_type.3bc = symbolic_binding .Self [symbolic]
// CHECK:STDOUT:   %rewrite.elem0.1ed: type = rewrite_target %.Self.2e1, @ModWith.1, @ModWith.1(%U.as_type.6dc), element0 [symbolic]
// CHECK:STDOUT:   %facet_type.af7: type = facet_type <@ModWith.1, @ModWith.1(%U.as_type.6dc) & @Destroy where %rewrite.elem0.1ed = %Result.as_type> [symbolic]
// CHECK:STDOUT:   %pattern_type.559: type = pattern_type %facet_type.af7 [symbolic]
// CHECK:STDOUT:   %T.patt.521: %pattern_type.559 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %T.259: %facet_type.af7 = symbolic_binding T, 2 [symbolic]
// CHECK:STDOUT:   %T.as_type.db3: type = facet_access_type %T.259 [symbolic]
// CHECK:STDOUT:   %pattern_type.918: type = pattern_type %T.as_type.db3 [symbolic]
// CHECK:STDOUT:   %x.param_patt.be1: %pattern_type.918 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.4ad: %pattern_type.918 = wrapper_binding_pattern x, %x.param_patt.be1 [symbolic]
// CHECK:STDOUT:   %require_complete.c59: <witness> = require_complete_type %ModWith.type.22c [symbolic]
// CHECK:STDOUT:   %ModWith.lookup_impl_witness.82a: <witness> = lookup_impl_witness %T.259, @ModWith.1, @ModWith.1(%U.as_type.6dc) [symbolic]
// CHECK:STDOUT:   %ModWith.facet.03d: %ModWith.type.22c = facet_value %T.as_type.db3, (%ModWith.lookup_impl_witness.82a) [symbolic]
// CHECK:STDOUT:   %ModWith.WithSelf.Op.type.d04: type = fn_type @ModWith.WithSelf.Op, @ModWith.WithSelf(%U.as_type.6dc, %ModWith.facet.03d) [symbolic]
// CHECK:STDOUT:   %.bf2: type = fn_type_with_self_type %ModWith.WithSelf.Op.type.d04, %ModWith.facet.03d [symbolic]
// CHECK:STDOUT:   %impl.elem1.977: %.bf2 = impl_witness_access %ModWith.lookup_impl_witness.82a, element1 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.248: <specific function> = specific_impl_function %impl.elem1.977, @ModWith.WithSelf.Op(%U.as_type.6dc, %ModWith.facet.03d) [symbolic]
// CHECK:STDOUT:   %Int16: type = class_type @Int16 [concrete]
// CHECK:STDOUT:   %pattern_type.785: type = pattern_type %Int16 [concrete]
// CHECK:STDOUT:   %Int32: type = class_type @Int32 [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Int32 [concrete]
// CHECK:STDOUT:   %Int64: type = class_type @Int64 [concrete]
// CHECK:STDOUT:   %pattern_type.4aa: type = pattern_type %Int64 [concrete]
// CHECK:STDOUT:   %int_16: Core.IntLiteral = int_value 16 [concrete]
// CHECK:STDOUT:   %i16: type = class_type @Int, @Int(%int_16) [concrete]
// CHECK:STDOUT:   %pattern_type.9bc: type = pattern_type %i16 [concrete]
// CHECK:STDOUT:   %x.param_patt.77a: %pattern_type.9bc = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.9b0: %pattern_type.9bc = wrapper_binding_pattern x, %x.param_patt.77a [concrete]
// CHECK:STDOUT:   %.26519c.1: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d4708f.1: <witness> = complete_type_witness %.26519c.1 [concrete]
// CHECK:STDOUT:   %.26519c.2: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d4708f.2: <witness> = complete_type_witness %.26519c.2 [concrete]
// CHECK:STDOUT:   %.26519c.3: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d4708f.3: <witness> = complete_type_witness %.26519c.3 [concrete]
// CHECK:STDOUT:   %i16.builtin: type = int_type signed, %int_16 [concrete]
// CHECK:STDOUT:   %complete_type.2da: <witness> = complete_type_witness %i16.builtin [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %Int16.cpp_destructor.type: type = fn_type @Int16.cpp_destructor [concrete]
// CHECK:STDOUT:   %Int16.cpp_destructor: %Int16.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.948: <witness> = custom_witness (%Int16.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f03: %SubobjectDestroy.type = facet_value %Int16, (%custom_witness.948) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.85d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f03) [concrete]
// CHECK:STDOUT:   %Destroy.facet.8bb: %Destroy.type = facet_value %Int16, (%DestroyImpl.impl_witness.85d, %custom_witness.948) [concrete]
// CHECK:STDOUT:   %facet_type.952: type = facet_type <@AddWith.1, @AddWith.1(%Int16) & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.702: %facet_type.952 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.5ee: type = rewrite_target %.Self.702, @AddWith.1, @AddWith.1(%Int16), element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.1c0: type = facet_type <@AddWith.1, @AddWith.1(%Int16) & @Destroy where %rewrite.elem0.5ee = %Int16> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc176_34.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6a7: %SubobjectDestroy.type = facet_value %i16, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.752: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6a7) [concrete]
// CHECK:STDOUT:   %AddWith.type.906: type = facet_type <@AddWith.1, @AddWith.1(%Int16)> [concrete]
// CHECK:STDOUT:   %AddWith.assoc_type.86e: type = assoc_entity_type @AddWith.1, @AddWith.1(%Int16) [concrete]
// CHECK:STDOUT:   %assoc0.5d0: %AddWith.assoc_type.86e = assoc_entity element0, imports.%Core.Result.7c1 [concrete]
// CHECK:STDOUT:   %assoc1.c92: %AddWith.assoc_type.86e = assoc_entity element1, imports.%Core.Op.e04 [concrete]
// CHECK:STDOUT:   %Op.type.442b68.1: type = fn_type @Op.1 [concrete]
// CHECK:STDOUT:   %Op.72717c.1: %Op.type.442b68.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.cba: <witness> = custom_witness (%Int16, %Op.72717c.1), @AddWith.1, @AddWith.1(%Int16) [concrete]
// CHECK:STDOUT:   %facet_value.bfc: %facet_type.1c0 = facet_value %i16, (%DestroyImpl.impl_witness.752, %custom_witness.d60edf.2, %custom_witness.cba) [concrete]
// CHECK:STDOUT:   %.Self.frozen.8f3: %facet_type.952 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %complete_type.b14: <witness> = complete_type_witness %facet_type.952 [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.3f0: type = facet_access_type %.Self.frozen.8f3 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.91a: type = rewrite_target %.Self.frozen.8f3, @AddWith.1, @AddWith.1(%Int16), element0 [symbolic_self]
// CHECK:STDOUT:   %pattern_type.d13: type = pattern_type %facet_type.1c0 [concrete]
// CHECK:STDOUT:   %T.patt.d02: %pattern_type.d13 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %result.param_patt.be6: %pattern_type.785 = value_param_pattern [concrete]
// CHECK:STDOUT:   %result.patt.a31: %pattern_type.785 = wrapper_binding_pattern result, %result.param_patt.be6 [concrete]
// CHECK:STDOUT:   %y.param_patt.418: %pattern_type.785 = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.890: %pattern_type.785 = wrapper_binding_pattern y, %y.param_patt.418 [concrete]
// CHECK:STDOUT:   %facet_type.f40: type = facet_type <@SubWith.1, @SubWith.1(%Int16) & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.2d7: %facet_type.f40 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.fd2: type = rewrite_target %.Self.2d7, @SubWith.1, @SubWith.1(%Int16), element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.2f9: type = facet_type <@SubWith.1, @SubWith.1(%Int16) & @Destroy where %rewrite.elem0.fd2 = %Int16> [concrete]
// CHECK:STDOUT:   %SubWith.type.c22: type = facet_type <@SubWith.1, @SubWith.1(%Int16)> [concrete]
// CHECK:STDOUT:   %SubWith.assoc_type.dd6: type = assoc_entity_type @SubWith.1, @SubWith.1(%Int16) [concrete]
// CHECK:STDOUT:   %assoc0.311: %SubWith.assoc_type.dd6 = assoc_entity element0, imports.%Core.Result.a0a [concrete]
// CHECK:STDOUT:   %assoc1.c67: %SubWith.assoc_type.dd6 = assoc_entity element1, imports.%Core.Op.3f2 [concrete]
// CHECK:STDOUT:   %Op.type.442b68.2: type = fn_type @Op.2 [concrete]
// CHECK:STDOUT:   %Op.72717c.2: %Op.type.442b68.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.354: <witness> = custom_witness (%Int16, %Op.72717c.2), @SubWith.1, @SubWith.1(%Int16) [concrete]
// CHECK:STDOUT:   %facet_value.ddc: %facet_type.2f9 = facet_value %i16, (%DestroyImpl.impl_witness.752, %custom_witness.d60edf.2, %custom_witness.354) [concrete]
// CHECK:STDOUT:   %.Self.frozen.34e: %facet_type.f40 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %complete_type.a9f: <witness> = complete_type_witness %facet_type.f40 [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.c84: type = facet_access_type %.Self.frozen.34e [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.47f: type = rewrite_target %.Self.frozen.34e, @SubWith.1, @SubWith.1(%Int16), element0 [symbolic_self]
// CHECK:STDOUT:   %pattern_type.c03: type = pattern_type %facet_type.2f9 [concrete]
// CHECK:STDOUT:   %T.patt.509: %pattern_type.c03 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %facet_type.10b: type = facet_type <@MulWith.1, @MulWith.1(%Int16) & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.619: %facet_type.10b = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.af0: type = rewrite_target %.Self.619, @MulWith.1, @MulWith.1(%Int16), element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.608: type = facet_type <@MulWith.1, @MulWith.1(%Int16) & @Destroy where %rewrite.elem0.af0 = %Int16> [concrete]
// CHECK:STDOUT:   %MulWith.type.eb4: type = facet_type <@MulWith.1, @MulWith.1(%Int16)> [concrete]
// CHECK:STDOUT:   %MulWith.assoc_type.4c3: type = assoc_entity_type @MulWith.1, @MulWith.1(%Int16) [concrete]
// CHECK:STDOUT:   %assoc0.185: %MulWith.assoc_type.4c3 = assoc_entity element0, imports.%Core.Result.d1c [concrete]
// CHECK:STDOUT:   %assoc1.717: %MulWith.assoc_type.4c3 = assoc_entity element1, imports.%Core.Op.e6a [concrete]
// CHECK:STDOUT:   %Op.type.442b68.3: type = fn_type @Op.3 [concrete]
// CHECK:STDOUT:   %Op.72717c.3: %Op.type.442b68.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.3c3: <witness> = custom_witness (%Int16, %Op.72717c.3), @MulWith.1, @MulWith.1(%Int16) [concrete]
// CHECK:STDOUT:   %facet_value.fb9: %facet_type.608 = facet_value %i16, (%DestroyImpl.impl_witness.752, %custom_witness.d60edf.2, %custom_witness.3c3) [concrete]
// CHECK:STDOUT:   %.Self.frozen.721: %facet_type.10b = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %complete_type.94a: <witness> = complete_type_witness %facet_type.10b [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.a46: type = facet_access_type %.Self.frozen.721 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.870: type = rewrite_target %.Self.frozen.721, @MulWith.1, @MulWith.1(%Int16), element0 [symbolic_self]
// CHECK:STDOUT:   %pattern_type.b78: type = pattern_type %facet_type.608 [concrete]
// CHECK:STDOUT:   %T.patt.0e8: %pattern_type.b78 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %facet_type.9fb: type = facet_type <@DivWith.1, @DivWith.1(%Int16) & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.ac8: %facet_type.9fb = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.68b: type = rewrite_target %.Self.ac8, @DivWith.1, @DivWith.1(%Int16), element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.1a7: type = facet_type <@DivWith.1, @DivWith.1(%Int16) & @Destroy where %rewrite.elem0.68b = %Int16> [concrete]
// CHECK:STDOUT:   %DivWith.type.074: type = facet_type <@DivWith.1, @DivWith.1(%Int16)> [concrete]
// CHECK:STDOUT:   %DivWith.assoc_type.712: type = assoc_entity_type @DivWith.1, @DivWith.1(%Int16) [concrete]
// CHECK:STDOUT:   %assoc0.f46: %DivWith.assoc_type.712 = assoc_entity element0, imports.%Core.Result.2d0 [concrete]
// CHECK:STDOUT:   %assoc1.ab0: %DivWith.assoc_type.712 = assoc_entity element1, imports.%Core.Op.baf [concrete]
// CHECK:STDOUT:   %Op.type.442b68.4: type = fn_type @Op.4 [concrete]
// CHECK:STDOUT:   %Op.72717c.4: %Op.type.442b68.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.8d0: <witness> = custom_witness (%Int16, %Op.72717c.4), @DivWith.1, @DivWith.1(%Int16) [concrete]
// CHECK:STDOUT:   %facet_value.fab: %facet_type.1a7 = facet_value %i16, (%DestroyImpl.impl_witness.752, %custom_witness.d60edf.2, %custom_witness.8d0) [concrete]
// CHECK:STDOUT:   %.Self.frozen.140: %facet_type.9fb = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %complete_type.7c9: <witness> = complete_type_witness %facet_type.9fb [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.7c6: type = facet_access_type %.Self.frozen.140 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.702: type = rewrite_target %.Self.frozen.140, @DivWith.1, @DivWith.1(%Int16), element0 [symbolic_self]
// CHECK:STDOUT:   %pattern_type.c11: type = pattern_type %facet_type.1a7 [concrete]
// CHECK:STDOUT:   %T.patt.022: %pattern_type.c11 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %facet_type.cca: type = facet_type <@ModWith.1, @ModWith.1(%Int16) & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.b07: %facet_type.cca = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c8f: type = rewrite_target %.Self.b07, @ModWith.1, @ModWith.1(%Int16), element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.4fc: type = facet_type <@ModWith.1, @ModWith.1(%Int16) & @Destroy where %rewrite.elem0.c8f = %Int16> [concrete]
// CHECK:STDOUT:   %ModWith.type.631: type = facet_type <@ModWith.1, @ModWith.1(%Int16)> [concrete]
// CHECK:STDOUT:   %ModWith.assoc_type.5f6: type = assoc_entity_type @ModWith.1, @ModWith.1(%Int16) [concrete]
// CHECK:STDOUT:   %assoc0.ccb: %ModWith.assoc_type.5f6 = assoc_entity element0, imports.%Core.Result.65b [concrete]
// CHECK:STDOUT:   %assoc1.cbd: %ModWith.assoc_type.5f6 = assoc_entity element1, imports.%Core.Op.e92 [concrete]
// CHECK:STDOUT:   %Op.type.442b68.5: type = fn_type @Op.5 [concrete]
// CHECK:STDOUT:   %Op.72717c.5: %Op.type.442b68.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.169: <witness> = custom_witness (%Int16, %Op.72717c.5), @ModWith.1, @ModWith.1(%Int16) [concrete]
// CHECK:STDOUT:   %facet_value.054: %facet_type.4fc = facet_value %i16, (%DestroyImpl.impl_witness.752, %custom_witness.d60edf.2, %custom_witness.169) [concrete]
// CHECK:STDOUT:   %.Self.frozen.3b2: %facet_type.cca = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %complete_type.90e: <witness> = complete_type_witness %facet_type.cca [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.95c: type = facet_access_type %.Self.frozen.3b2 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.ebe: type = rewrite_target %.Self.frozen.3b2, @ModWith.1, @ModWith.1(%Int16), element0 [symbolic_self]
// CHECK:STDOUT:   %pattern_type.34d: type = pattern_type %facet_type.4fc [concrete]
// CHECK:STDOUT:   %T.patt.807: %pattern_type.34d = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %Destroy.facet.7d5: %Destroy.type = facet_value %i16, (%DestroyImpl.impl_witness.752, %custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %facet_type.a95: type = facet_type <@AddWith.1, @AddWith.1(%i16) & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.5f4: %facet_type.a95 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.ddc: type = rewrite_target %.Self.5f4, @AddWith.1, @AddWith.1(%i16), element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.722: type = facet_type <@AddWith.1, @AddWith.1(%i16) & @Destroy where %rewrite.elem0.ddc = %Int16> [concrete]
// CHECK:STDOUT:   %AddWith.type.73c: type = facet_type <@AddWith.1, @AddWith.1(%i16)> [concrete]
// CHECK:STDOUT:   %AddWith.assoc_type.18f: type = assoc_entity_type @AddWith.1, @AddWith.1(%i16) [concrete]
// CHECK:STDOUT:   %assoc0.507: %AddWith.assoc_type.18f = assoc_entity element0, imports.%Core.Result.7c1 [concrete]
// CHECK:STDOUT:   %assoc1.220: %AddWith.assoc_type.18f = assoc_entity element1, imports.%Core.Op.e04 [concrete]
// CHECK:STDOUT:   %Int16.Op.type.61a6b2.1: type = fn_type @Int16.Op.1 [concrete]
// CHECK:STDOUT:   %Int16.Op.a4e48d.1: %Int16.Op.type.61a6b2.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.95f: <witness> = custom_witness (%Int16, %Int16.Op.a4e48d.1), @AddWith.1, @AddWith.1(%i16) [concrete]
// CHECK:STDOUT:   %facet_value.98d: %facet_type.722 = facet_value %Int16, (%DestroyImpl.impl_witness.85d, %custom_witness.948, %custom_witness.95f) [concrete]
// CHECK:STDOUT:   %.Self.frozen.df5: %facet_type.a95 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %complete_type.4d6: <witness> = complete_type_witness %facet_type.a95 [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.697: type = facet_access_type %.Self.frozen.df5 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.6b4: type = rewrite_target %.Self.frozen.df5, @AddWith.1, @AddWith.1(%i16), element0 [symbolic_self]
// CHECK:STDOUT:   %pattern_type.cac: type = pattern_type %facet_type.722 [concrete]
// CHECK:STDOUT:   %T.patt.fe9: %pattern_type.cac = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %x.param_patt.3b0: %pattern_type.785 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.869: %pattern_type.785 = wrapper_binding_pattern x, %x.param_patt.3b0 [concrete]
// CHECK:STDOUT:   %y.param_patt.322: %pattern_type.9bc = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.a3a: %pattern_type.9bc = wrapper_binding_pattern y, %y.param_patt.322 [concrete]
// CHECK:STDOUT:   %facet_type.19d: type = facet_type <@SubWith.1, @SubWith.1(%i16) & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.f2d: %facet_type.19d = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.e1e: type = rewrite_target %.Self.f2d, @SubWith.1, @SubWith.1(%i16), element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.d7b: type = facet_type <@SubWith.1, @SubWith.1(%i16) & @Destroy where %rewrite.elem0.e1e = %Int16> [concrete]
// CHECK:STDOUT:   %SubWith.type.6cb: type = facet_type <@SubWith.1, @SubWith.1(%i16)> [concrete]
// CHECK:STDOUT:   %SubWith.assoc_type.9c3: type = assoc_entity_type @SubWith.1, @SubWith.1(%i16) [concrete]
// CHECK:STDOUT:   %assoc0.d89: %SubWith.assoc_type.9c3 = assoc_entity element0, imports.%Core.Result.a0a [concrete]
// CHECK:STDOUT:   %assoc1.7ea: %SubWith.assoc_type.9c3 = assoc_entity element1, imports.%Core.Op.3f2 [concrete]
// CHECK:STDOUT:   %Int16.Op.type.61a6b2.2: type = fn_type @Int16.Op.2 [concrete]
// CHECK:STDOUT:   %Int16.Op.a4e48d.2: %Int16.Op.type.61a6b2.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.422: <witness> = custom_witness (%Int16, %Int16.Op.a4e48d.2), @SubWith.1, @SubWith.1(%i16) [concrete]
// CHECK:STDOUT:   %facet_value.e3e: %facet_type.d7b = facet_value %Int16, (%DestroyImpl.impl_witness.85d, %custom_witness.948, %custom_witness.422) [concrete]
// CHECK:STDOUT:   %.Self.frozen.214: %facet_type.19d = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %complete_type.28b: <witness> = complete_type_witness %facet_type.19d [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.4d2: type = facet_access_type %.Self.frozen.214 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.1b8: type = rewrite_target %.Self.frozen.214, @SubWith.1, @SubWith.1(%i16), element0 [symbolic_self]
// CHECK:STDOUT:   %pattern_type.80e: type = pattern_type %facet_type.d7b [concrete]
// CHECK:STDOUT:   %T.patt.7f8: %pattern_type.80e = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %facet_type.657: type = facet_type <@MulWith.1, @MulWith.1(%i16) & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.038: %facet_type.657 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.50e: type = rewrite_target %.Self.038, @MulWith.1, @MulWith.1(%i16), element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.1c8: type = facet_type <@MulWith.1, @MulWith.1(%i16) & @Destroy where %rewrite.elem0.50e = %Int16> [concrete]
// CHECK:STDOUT:   %MulWith.type.d26: type = facet_type <@MulWith.1, @MulWith.1(%i16)> [concrete]
// CHECK:STDOUT:   %MulWith.assoc_type.34c: type = assoc_entity_type @MulWith.1, @MulWith.1(%i16) [concrete]
// CHECK:STDOUT:   %assoc0.cf0: %MulWith.assoc_type.34c = assoc_entity element0, imports.%Core.Result.d1c [concrete]
// CHECK:STDOUT:   %assoc1.92d: %MulWith.assoc_type.34c = assoc_entity element1, imports.%Core.Op.e6a [concrete]
// CHECK:STDOUT:   %Int16.Op.type.61a6b2.3: type = fn_type @Int16.Op.3 [concrete]
// CHECK:STDOUT:   %Int16.Op.a4e48d.3: %Int16.Op.type.61a6b2.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5b0: <witness> = custom_witness (%Int16, %Int16.Op.a4e48d.3), @MulWith.1, @MulWith.1(%i16) [concrete]
// CHECK:STDOUT:   %facet_value.10e: %facet_type.1c8 = facet_value %Int16, (%DestroyImpl.impl_witness.85d, %custom_witness.948, %custom_witness.5b0) [concrete]
// CHECK:STDOUT:   %.Self.frozen.8ac: %facet_type.657 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %complete_type.680: <witness> = complete_type_witness %facet_type.657 [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.33c: type = facet_access_type %.Self.frozen.8ac [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.7dd: type = rewrite_target %.Self.frozen.8ac, @MulWith.1, @MulWith.1(%i16), element0 [symbolic_self]
// CHECK:STDOUT:   %pattern_type.407: type = pattern_type %facet_type.1c8 [concrete]
// CHECK:STDOUT:   %T.patt.014: %pattern_type.407 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %facet_type.567: type = facet_type <@DivWith.1, @DivWith.1(%i16) & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.249: %facet_type.567 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.82e: type = rewrite_target %.Self.249, @DivWith.1, @DivWith.1(%i16), element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.e69: type = facet_type <@DivWith.1, @DivWith.1(%i16) & @Destroy where %rewrite.elem0.82e = %Int16> [concrete]
// CHECK:STDOUT:   %DivWith.type.b4a: type = facet_type <@DivWith.1, @DivWith.1(%i16)> [concrete]
// CHECK:STDOUT:   %DivWith.assoc_type.5a4: type = assoc_entity_type @DivWith.1, @DivWith.1(%i16) [concrete]
// CHECK:STDOUT:   %assoc0.c0b: %DivWith.assoc_type.5a4 = assoc_entity element0, imports.%Core.Result.2d0 [concrete]
// CHECK:STDOUT:   %assoc1.f5b: %DivWith.assoc_type.5a4 = assoc_entity element1, imports.%Core.Op.baf [concrete]
// CHECK:STDOUT:   %Int16.Op.type.61a6b2.4: type = fn_type @Int16.Op.4 [concrete]
// CHECK:STDOUT:   %Int16.Op.a4e48d.4: %Int16.Op.type.61a6b2.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.c05: <witness> = custom_witness (%Int16, %Int16.Op.a4e48d.4), @DivWith.1, @DivWith.1(%i16) [concrete]
// CHECK:STDOUT:   %facet_value.c5a: %facet_type.e69 = facet_value %Int16, (%DestroyImpl.impl_witness.85d, %custom_witness.948, %custom_witness.c05) [concrete]
// CHECK:STDOUT:   %.Self.frozen.599: %facet_type.567 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %complete_type.e3a: <witness> = complete_type_witness %facet_type.567 [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.49b: type = facet_access_type %.Self.frozen.599 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.2df: type = rewrite_target %.Self.frozen.599, @DivWith.1, @DivWith.1(%i16), element0 [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e98: type = pattern_type %facet_type.e69 [concrete]
// CHECK:STDOUT:   %T.patt.6a3: %pattern_type.e98 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %facet_type.b9f: type = facet_type <@ModWith.1, @ModWith.1(%i16) & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.871: %facet_type.b9f = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.fa9d: type = rewrite_target %.Self.871, @ModWith.1, @ModWith.1(%i16), element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.4d5: type = facet_type <@ModWith.1, @ModWith.1(%i16) & @Destroy where %rewrite.elem0.fa9d = %Int16> [concrete]
// CHECK:STDOUT:   %ModWith.type.d61: type = facet_type <@ModWith.1, @ModWith.1(%i16)> [concrete]
// CHECK:STDOUT:   %ModWith.assoc_type.0e9: type = assoc_entity_type @ModWith.1, @ModWith.1(%i16) [concrete]
// CHECK:STDOUT:   %assoc0.32b: %ModWith.assoc_type.0e9 = assoc_entity element0, imports.%Core.Result.65b [concrete]
// CHECK:STDOUT:   %assoc1.9a6: %ModWith.assoc_type.0e9 = assoc_entity element1, imports.%Core.Op.e92 [concrete]
// CHECK:STDOUT:   %Int16.Op.type.61a6b2.5: type = fn_type @Int16.Op.5 [concrete]
// CHECK:STDOUT:   %Int16.Op.a4e48d.5: %Int16.Op.type.61a6b2.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.a41: <witness> = custom_witness (%Int16, %Int16.Op.a4e48d.5), @ModWith.1, @ModWith.1(%i16) [concrete]
// CHECK:STDOUT:   %facet_value.6e0: %facet_type.4d5 = facet_value %Int16, (%DestroyImpl.impl_witness.85d, %custom_witness.948, %custom_witness.a41) [concrete]
// CHECK:STDOUT:   %.Self.frozen.4ae: %facet_type.b9f = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %complete_type.3d3: <witness> = complete_type_witness %facet_type.b9f [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.ffb: type = facet_access_type %.Self.frozen.4ae [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.6c0: type = rewrite_target %.Self.frozen.4ae, @ModWith.1, @ModWith.1(%i16), element0 [symbolic_self]
// CHECK:STDOUT:   %pattern_type.4e2: type = pattern_type %facet_type.4d5 [concrete]
// CHECK:STDOUT:   %T.patt.143: %pattern_type.4e2 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %Int32.cpp_destructor.type: type = fn_type @Int32.cpp_destructor [concrete]
// CHECK:STDOUT:   %Int32.cpp_destructor: %Int32.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d1a: <witness> = custom_witness (%Int32.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.9c1: %SubobjectDestroy.type = facet_value %Int32, (%custom_witness.d1a) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.810: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.9c1) [concrete]
// CHECK:STDOUT:   %Destroy.facet.2c6: %Destroy.type = facet_value %Int32, (%DestroyImpl.impl_witness.810, %custom_witness.d1a) [concrete]
// CHECK:STDOUT:   %facet_type.20d: type = facet_type <@AddWith.1, @AddWith.1(%Int32) & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.e2a: %facet_type.20d = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.27b: type = rewrite_target %.Self.e2a, @AddWith.1, @AddWith.1(%Int32), element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.cdb: type = facet_type <@AddWith.1, @AddWith.1(%Int32) & @Destroy where %rewrite.elem0.27b = %Int32> [concrete]
// CHECK:STDOUT:   %AddWith.type.e0b: type = facet_type <@AddWith.1, @AddWith.1(%Int32)> [concrete]
// CHECK:STDOUT:   %AddWith.assoc_type.be8: type = assoc_entity_type @AddWith.1, @AddWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %assoc0.dbe: %AddWith.assoc_type.be8 = assoc_entity element0, imports.%Core.Result.7c1 [concrete]
// CHECK:STDOUT:   %assoc1.4c1: %AddWith.assoc_type.be8 = assoc_entity element1, imports.%Core.Op.e04 [concrete]
// CHECK:STDOUT:   %Int16.Op.type.61a6b2.6: type = fn_type @Int16.Op.6 [concrete]
// CHECK:STDOUT:   %Int16.Op.a4e48d.6: %Int16.Op.type.61a6b2.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b17: <witness> = custom_witness (%Int32, %Int16.Op.a4e48d.6), @AddWith.1, @AddWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %facet_value.ef8: %facet_type.cdb = facet_value %Int16, (%DestroyImpl.impl_witness.85d, %custom_witness.948, %custom_witness.b17) [concrete]
// CHECK:STDOUT:   %.Self.frozen.10b: %facet_type.20d = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %complete_type.030: <witness> = complete_type_witness %facet_type.20d [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.321: type = facet_access_type %.Self.frozen.10b [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.f56: type = rewrite_target %.Self.frozen.10b, @AddWith.1, @AddWith.1(%Int32), element0 [symbolic_self]
// CHECK:STDOUT:   %pattern_type.3d7: type = pattern_type %facet_type.cdb [concrete]
// CHECK:STDOUT:   %T.patt.55d: %pattern_type.3d7 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %result.param_patt.e81: %pattern_type.8b4 = value_param_pattern [concrete]
// CHECK:STDOUT:   %result.patt.47f: %pattern_type.8b4 = wrapper_binding_pattern result, %result.param_patt.e81 [concrete]
// CHECK:STDOUT:   %y.param_patt.e0c: %pattern_type.8b4 = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.9e1: %pattern_type.8b4 = wrapper_binding_pattern y, %y.param_patt.e0c [concrete]
// CHECK:STDOUT:   %facet_type.8ee: type = facet_type <@SubWith.1, @SubWith.1(%Int32) & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.9f1: %facet_type.8ee = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.19f: type = rewrite_target %.Self.9f1, @SubWith.1, @SubWith.1(%Int32), element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.f1b: type = facet_type <@SubWith.1, @SubWith.1(%Int32) & @Destroy where %rewrite.elem0.19f = %Int32> [concrete]
// CHECK:STDOUT:   %SubWith.type.090: type = facet_type <@SubWith.1, @SubWith.1(%Int32)> [concrete]
// CHECK:STDOUT:   %SubWith.assoc_type.dae: type = assoc_entity_type @SubWith.1, @SubWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %assoc0.978: %SubWith.assoc_type.dae = assoc_entity element0, imports.%Core.Result.a0a [concrete]
// CHECK:STDOUT:   %assoc1.3ad: %SubWith.assoc_type.dae = assoc_entity element1, imports.%Core.Op.3f2 [concrete]
// CHECK:STDOUT:   %Int16.Op.type.61a6b2.7: type = fn_type @Int16.Op.7 [concrete]
// CHECK:STDOUT:   %Int16.Op.a4e48d.7: %Int16.Op.type.61a6b2.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.3908: <witness> = custom_witness (%Int32, %Int16.Op.a4e48d.7), @SubWith.1, @SubWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %facet_value.4ba: %facet_type.f1b = facet_value %Int16, (%DestroyImpl.impl_witness.85d, %custom_witness.948, %custom_witness.3908) [concrete]
// CHECK:STDOUT:   %.Self.frozen.35f: %facet_type.8ee = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %complete_type.3cb: <witness> = complete_type_witness %facet_type.8ee [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.9b7: type = facet_access_type %.Self.frozen.35f [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.2d7: type = rewrite_target %.Self.frozen.35f, @SubWith.1, @SubWith.1(%Int32), element0 [symbolic_self]
// CHECK:STDOUT:   %pattern_type.701: type = pattern_type %facet_type.f1b [concrete]
// CHECK:STDOUT:   %T.patt.276: %pattern_type.701 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %facet_type.c55: type = facet_type <@MulWith.1, @MulWith.1(%Int32) & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.bdb: %facet_type.c55 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.ebd: type = rewrite_target %.Self.bdb, @MulWith.1, @MulWith.1(%Int32), element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.8f0: type = facet_type <@MulWith.1, @MulWith.1(%Int32) & @Destroy where %rewrite.elem0.ebd = %Int32> [concrete]
// CHECK:STDOUT:   %MulWith.type.930: type = facet_type <@MulWith.1, @MulWith.1(%Int32)> [concrete]
// CHECK:STDOUT:   %MulWith.assoc_type.ab1: type = assoc_entity_type @MulWith.1, @MulWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %assoc0.47f: %MulWith.assoc_type.ab1 = assoc_entity element0, imports.%Core.Result.d1c [concrete]
// CHECK:STDOUT:   %assoc1.4c9: %MulWith.assoc_type.ab1 = assoc_entity element1, imports.%Core.Op.e6a [concrete]
// CHECK:STDOUT:   %Int16.Op.type.61a6b2.8: type = fn_type @Int16.Op.8 [concrete]
// CHECK:STDOUT:   %Int16.Op.a4e48d.8: %Int16.Op.type.61a6b2.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.fa7: <witness> = custom_witness (%Int32, %Int16.Op.a4e48d.8), @MulWith.1, @MulWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %facet_value.29b: %facet_type.8f0 = facet_value %Int16, (%DestroyImpl.impl_witness.85d, %custom_witness.948, %custom_witness.fa7) [concrete]
// CHECK:STDOUT:   %.Self.frozen.1c5: %facet_type.c55 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %complete_type.31f: <witness> = complete_type_witness %facet_type.c55 [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.190: type = facet_access_type %.Self.frozen.1c5 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.0ea: type = rewrite_target %.Self.frozen.1c5, @MulWith.1, @MulWith.1(%Int32), element0 [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e2e: type = pattern_type %facet_type.8f0 [concrete]
// CHECK:STDOUT:   %T.patt.10a: %pattern_type.e2e = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %facet_type.6ed: type = facet_type <@DivWith.1, @DivWith.1(%Int32) & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.e69: %facet_type.6ed = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c95: type = rewrite_target %.Self.e69, @DivWith.1, @DivWith.1(%Int32), element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.741: type = facet_type <@DivWith.1, @DivWith.1(%Int32) & @Destroy where %rewrite.elem0.c95 = %Int32> [concrete]
// CHECK:STDOUT:   %DivWith.type.937: type = facet_type <@DivWith.1, @DivWith.1(%Int32)> [concrete]
// CHECK:STDOUT:   %DivWith.assoc_type.22f: type = assoc_entity_type @DivWith.1, @DivWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %assoc0.1f1: %DivWith.assoc_type.22f = assoc_entity element0, imports.%Core.Result.2d0 [concrete]
// CHECK:STDOUT:   %assoc1.402: %DivWith.assoc_type.22f = assoc_entity element1, imports.%Core.Op.baf [concrete]
// CHECK:STDOUT:   %Int16.Op.type.61a6b2.9: type = fn_type @Int16.Op.9 [concrete]
// CHECK:STDOUT:   %Int16.Op.a4e48d.9: %Int16.Op.type.61a6b2.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.579: <witness> = custom_witness (%Int32, %Int16.Op.a4e48d.9), @DivWith.1, @DivWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %facet_value.fe1: %facet_type.741 = facet_value %Int16, (%DestroyImpl.impl_witness.85d, %custom_witness.948, %custom_witness.579) [concrete]
// CHECK:STDOUT:   %.Self.frozen.958: %facet_type.6ed = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %complete_type.fdd: <witness> = complete_type_witness %facet_type.6ed [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.0f4: type = facet_access_type %.Self.frozen.958 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.6c5: type = rewrite_target %.Self.frozen.958, @DivWith.1, @DivWith.1(%Int32), element0 [symbolic_self]
// CHECK:STDOUT:   %pattern_type.3bc: type = pattern_type %facet_type.741 [concrete]
// CHECK:STDOUT:   %T.patt.893: %pattern_type.3bc = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %facet_type.6fe: type = facet_type <@ModWith.1, @ModWith.1(%Int32) & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.6e5: %facet_type.6fe = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.357b: type = rewrite_target %.Self.6e5, @ModWith.1, @ModWith.1(%Int32), element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.295: type = facet_type <@ModWith.1, @ModWith.1(%Int32) & @Destroy where %rewrite.elem0.357b = %Int32> [concrete]
// CHECK:STDOUT:   %ModWith.type.a4b: type = facet_type <@ModWith.1, @ModWith.1(%Int32)> [concrete]
// CHECK:STDOUT:   %ModWith.assoc_type.021: type = assoc_entity_type @ModWith.1, @ModWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %assoc0.3d8: %ModWith.assoc_type.021 = assoc_entity element0, imports.%Core.Result.65b [concrete]
// CHECK:STDOUT:   %assoc1.5f9: %ModWith.assoc_type.021 = assoc_entity element1, imports.%Core.Op.e92 [concrete]
// CHECK:STDOUT:   %Int16.Op.type.61a6b2.10: type = fn_type @Int16.Op.10 [concrete]
// CHECK:STDOUT:   %Int16.Op.a4e48d.10: %Int16.Op.type.61a6b2.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.503: <witness> = custom_witness (%Int32, %Int16.Op.a4e48d.10), @ModWith.1, @ModWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %facet_value.5ca: %facet_type.295 = facet_value %Int16, (%DestroyImpl.impl_witness.85d, %custom_witness.948, %custom_witness.503) [concrete]
// CHECK:STDOUT:   %.Self.frozen.a98: %facet_type.6fe = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %complete_type.8ab: <witness> = complete_type_witness %facet_type.6fe [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.920: type = facet_access_type %.Self.frozen.a98 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c57: type = rewrite_target %.Self.frozen.a98, @ModWith.1, @ModWith.1(%Int32), element0 [symbolic_self]
// CHECK:STDOUT:   %pattern_type.d34: type = pattern_type %facet_type.295 [concrete]
// CHECK:STDOUT:   %T.patt.ec8: %pattern_type.d34 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %facet_type.eda: type = facet_type <@AddWith.1, @AddWith.1(%Int16) & @Destroy where %rewrite.elem0.5ee = %Int32> [concrete]
// CHECK:STDOUT:   %Int32.Op.type.8e313d.1: type = fn_type @Int32.Op.1 [concrete]
// CHECK:STDOUT:   %Int32.Op.0edc53.1: %Int32.Op.type.8e313d.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.864: <witness> = custom_witness (%Int32, %Int32.Op.0edc53.1), @AddWith.1, @AddWith.1(%Int16) [concrete]
// CHECK:STDOUT:   %facet_value.f65: %facet_type.eda = facet_value %Int32, (%DestroyImpl.impl_witness.810, %custom_witness.d1a, %custom_witness.864) [concrete]
// CHECK:STDOUT:   %pattern_type.b9e: type = pattern_type %facet_type.eda [concrete]
// CHECK:STDOUT:   %T.patt.44f: %pattern_type.b9e = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %x.param_patt.27c: %pattern_type.8b4 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.740: %pattern_type.8b4 = wrapper_binding_pattern x, %x.param_patt.27c [concrete]
// CHECK:STDOUT:   %facet_type.ccb: type = facet_type <@SubWith.1, @SubWith.1(%Int16) & @Destroy where %rewrite.elem0.fd2 = %Int32> [concrete]
// CHECK:STDOUT:   %Int32.Op.type.8e313d.2: type = fn_type @Int32.Op.2 [concrete]
// CHECK:STDOUT:   %Int32.Op.0edc53.2: %Int32.Op.type.8e313d.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.f10: <witness> = custom_witness (%Int32, %Int32.Op.0edc53.2), @SubWith.1, @SubWith.1(%Int16) [concrete]
// CHECK:STDOUT:   %facet_value.f8b: %facet_type.ccb = facet_value %Int32, (%DestroyImpl.impl_witness.810, %custom_witness.d1a, %custom_witness.f10) [concrete]
// CHECK:STDOUT:   %pattern_type.843: type = pattern_type %facet_type.ccb [concrete]
// CHECK:STDOUT:   %T.patt.9b6: %pattern_type.843 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %facet_type.a7f: type = facet_type <@MulWith.1, @MulWith.1(%Int16) & @Destroy where %rewrite.elem0.af0 = %Int32> [concrete]
// CHECK:STDOUT:   %Int32.Op.type.8e313d.3: type = fn_type @Int32.Op.3 [concrete]
// CHECK:STDOUT:   %Int32.Op.0edc53.3: %Int32.Op.type.8e313d.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5f8: <witness> = custom_witness (%Int32, %Int32.Op.0edc53.3), @MulWith.1, @MulWith.1(%Int16) [concrete]
// CHECK:STDOUT:   %facet_value.18b: %facet_type.a7f = facet_value %Int32, (%DestroyImpl.impl_witness.810, %custom_witness.d1a, %custom_witness.5f8) [concrete]
// CHECK:STDOUT:   %pattern_type.5c1: type = pattern_type %facet_type.a7f [concrete]
// CHECK:STDOUT:   %T.patt.b73: %pattern_type.5c1 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %facet_type.a32: type = facet_type <@DivWith.1, @DivWith.1(%Int16) & @Destroy where %rewrite.elem0.68b = %Int32> [concrete]
// CHECK:STDOUT:   %Int32.Op.type.8e313d.4: type = fn_type @Int32.Op.4 [concrete]
// CHECK:STDOUT:   %Int32.Op.0edc53.4: %Int32.Op.type.8e313d.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.8a2: <witness> = custom_witness (%Int32, %Int32.Op.0edc53.4), @DivWith.1, @DivWith.1(%Int16) [concrete]
// CHECK:STDOUT:   %facet_value.0e7: %facet_type.a32 = facet_value %Int32, (%DestroyImpl.impl_witness.810, %custom_witness.d1a, %custom_witness.8a2) [concrete]
// CHECK:STDOUT:   %pattern_type.ab8: type = pattern_type %facet_type.a32 [concrete]
// CHECK:STDOUT:   %T.patt.00f: %pattern_type.ab8 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %facet_type.3c7: type = facet_type <@ModWith.1, @ModWith.1(%Int16) & @Destroy where %rewrite.elem0.c8f = %Int32> [concrete]
// CHECK:STDOUT:   %Int32.Op.type.8e313d.5: type = fn_type @Int32.Op.5 [concrete]
// CHECK:STDOUT:   %Int32.Op.0edc53.5: %Int32.Op.type.8e313d.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.841: <witness> = custom_witness (%Int32, %Int32.Op.0edc53.5), @ModWith.1, @ModWith.1(%Int16) [concrete]
// CHECK:STDOUT:   %facet_value.2ea: %facet_type.3c7 = facet_value %Int32, (%DestroyImpl.impl_witness.810, %custom_witness.d1a, %custom_witness.841) [concrete]
// CHECK:STDOUT:   %pattern_type.3d1: type = pattern_type %facet_type.3c7 [concrete]
// CHECK:STDOUT:   %T.patt.6c7: %pattern_type.3d1 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %Int32.Op.type.8e313d.6: type = fn_type @Int32.Op.6 [concrete]
// CHECK:STDOUT:   %Int32.Op.0edc53.6: %Int32.Op.type.8e313d.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d6b: <witness> = custom_witness (%Int32, %Int32.Op.0edc53.6), @AddWith.1, @AddWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %facet_value.6ec: %facet_type.cdb = facet_value %Int32, (%DestroyImpl.impl_witness.810, %custom_witness.d1a, %custom_witness.d6b) [concrete]
// CHECK:STDOUT:   %Int32.Op.type.8e313d.7: type = fn_type @Int32.Op.7 [concrete]
// CHECK:STDOUT:   %Int32.Op.0edc53.7: %Int32.Op.type.8e313d.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.fc10: <witness> = custom_witness (%Int32, %Int32.Op.0edc53.7), @SubWith.1, @SubWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %facet_value.768: %facet_type.f1b = facet_value %Int32, (%DestroyImpl.impl_witness.810, %custom_witness.d1a, %custom_witness.fc10) [concrete]
// CHECK:STDOUT:   %Int32.Op.type.8e313d.8: type = fn_type @Int32.Op.8 [concrete]
// CHECK:STDOUT:   %Int32.Op.0edc53.8: %Int32.Op.type.8e313d.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.f6e: <witness> = custom_witness (%Int32, %Int32.Op.0edc53.8), @MulWith.1, @MulWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %facet_value.801: %facet_type.8f0 = facet_value %Int32, (%DestroyImpl.impl_witness.810, %custom_witness.d1a, %custom_witness.f6e) [concrete]
// CHECK:STDOUT:   %Int32.Op.type.8e313d.9: type = fn_type @Int32.Op.9 [concrete]
// CHECK:STDOUT:   %Int32.Op.0edc53.9: %Int32.Op.type.8e313d.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.4db: <witness> = custom_witness (%Int32, %Int32.Op.0edc53.9), @DivWith.1, @DivWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %facet_value.3ec: %facet_type.741 = facet_value %Int32, (%DestroyImpl.impl_witness.810, %custom_witness.d1a, %custom_witness.4db) [concrete]
// CHECK:STDOUT:   %Int32.Op.type.8e313d.10: type = fn_type @Int32.Op.10 [concrete]
// CHECK:STDOUT:   %Int32.Op.0edc53.10: %Int32.Op.type.8e313d.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.6aa: <witness> = custom_witness (%Int32, %Int32.Op.0edc53.10), @ModWith.1, @ModWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %facet_value.e59: %facet_type.295 = facet_value %Int32, (%DestroyImpl.impl_witness.810, %custom_witness.d1a, %custom_witness.6aa) [concrete]
// CHECK:STDOUT:   %Int64.cpp_destructor.type: type = fn_type @Int64.cpp_destructor [concrete]
// CHECK:STDOUT:   %Int64.cpp_destructor: %Int64.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.419: <witness> = custom_witness (%Int64.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.602: %SubobjectDestroy.type = facet_value %Int64, (%custom_witness.419) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ef9: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.602) [concrete]
// CHECK:STDOUT:   %Destroy.facet.f79: %Destroy.type = facet_value %Int64, (%DestroyImpl.impl_witness.ef9, %custom_witness.419) [concrete]
// CHECK:STDOUT:   %facet_type.bf1: type = facet_type <@AddWith.1, @AddWith.1(%Int64) & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.0a1: %facet_type.bf1 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.0d6: type = rewrite_target %.Self.0a1, @AddWith.1, @AddWith.1(%Int64), element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.418: type = facet_type <@AddWith.1, @AddWith.1(%Int64) & @Destroy where %rewrite.elem0.0d6 = %Int64> [concrete]
// CHECK:STDOUT:   %y.param_patt.a08: %pattern_type.4aa = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.069: %pattern_type.4aa = wrapper_binding_pattern y, %y.param_patt.a08 [concrete]
// CHECK:STDOUT:   %AddWith.type.9fa: type = facet_type <@AddWith.1, @AddWith.1(%Int64)> [concrete]
// CHECK:STDOUT:   %AddWith.assoc_type.97f: type = assoc_entity_type @AddWith.1, @AddWith.1(%Int64) [concrete]
// CHECK:STDOUT:   %assoc0.750: %AddWith.assoc_type.97f = assoc_entity element0, imports.%Core.Result.7c1 [concrete]
// CHECK:STDOUT:   %assoc1.c3d: %AddWith.assoc_type.97f = assoc_entity element1, imports.%Core.Op.e04 [concrete]
// CHECK:STDOUT:   %Op.type.442b68.6: type = fn_type @Op.6 [concrete]
// CHECK:STDOUT:   %Op.72717c.6: %Op.type.442b68.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.f2f: <witness> = custom_witness (%Int64, %Op.72717c.6), @AddWith.1, @AddWith.1(%Int64) [concrete]
// CHECK:STDOUT:   %facet_value.b40: %facet_type.418 = facet_value %Int32, (%DestroyImpl.impl_witness.810, %custom_witness.d1a, %custom_witness.f2f) [concrete]
// CHECK:STDOUT:   %.Self.frozen.1b0: %facet_type.bf1 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %complete_type.ca9: <witness> = complete_type_witness %facet_type.bf1 [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.bcc: type = facet_access_type %.Self.frozen.1b0 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.3d4: type = rewrite_target %.Self.frozen.1b0, @AddWith.1, @AddWith.1(%Int64), element0 [symbolic_self]
// CHECK:STDOUT:   %pattern_type.8cb: type = pattern_type %facet_type.418 [concrete]
// CHECK:STDOUT:   %T.patt.b27: %pattern_type.8cb = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %result.param_patt.1e1: %pattern_type.4aa = value_param_pattern [concrete]
// CHECK:STDOUT:   %result.patt.93b: %pattern_type.4aa = wrapper_binding_pattern result, %result.param_patt.1e1 [concrete]
// CHECK:STDOUT:   %facet_type.f9a: type = facet_type <@SubWith.1, @SubWith.1(%Int64) & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.2bd: %facet_type.f9a = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.3f6: type = rewrite_target %.Self.2bd, @SubWith.1, @SubWith.1(%Int64), element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.02a: type = facet_type <@SubWith.1, @SubWith.1(%Int64) & @Destroy where %rewrite.elem0.3f6 = %Int64> [concrete]
// CHECK:STDOUT:   %SubWith.type.e30: type = facet_type <@SubWith.1, @SubWith.1(%Int64)> [concrete]
// CHECK:STDOUT:   %SubWith.assoc_type.4f8: type = assoc_entity_type @SubWith.1, @SubWith.1(%Int64) [concrete]
// CHECK:STDOUT:   %assoc0.b34: %SubWith.assoc_type.4f8 = assoc_entity element0, imports.%Core.Result.a0a [concrete]
// CHECK:STDOUT:   %assoc1.e23: %SubWith.assoc_type.4f8 = assoc_entity element1, imports.%Core.Op.3f2 [concrete]
// CHECK:STDOUT:   %Op.type.442b68.7: type = fn_type @Op.7 [concrete]
// CHECK:STDOUT:   %Op.72717c.7: %Op.type.442b68.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.276: <witness> = custom_witness (%Int64, %Op.72717c.7), @SubWith.1, @SubWith.1(%Int64) [concrete]
// CHECK:STDOUT:   %facet_value.2e4: %facet_type.02a = facet_value %Int32, (%DestroyImpl.impl_witness.810, %custom_witness.d1a, %custom_witness.276) [concrete]
// CHECK:STDOUT:   %.Self.frozen.d7d: %facet_type.f9a = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %complete_type.33a: <witness> = complete_type_witness %facet_type.f9a [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.7b4: type = facet_access_type %.Self.frozen.d7d [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.535: type = rewrite_target %.Self.frozen.d7d, @SubWith.1, @SubWith.1(%Int64), element0 [symbolic_self]
// CHECK:STDOUT:   %pattern_type.4b1: type = pattern_type %facet_type.02a [concrete]
// CHECK:STDOUT:   %T.patt.623: %pattern_type.4b1 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %facet_type.ce6: type = facet_type <@MulWith.1, @MulWith.1(%Int64) & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.878: %facet_type.ce6 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.ea7: type = rewrite_target %.Self.878, @MulWith.1, @MulWith.1(%Int64), element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.5b7: type = facet_type <@MulWith.1, @MulWith.1(%Int64) & @Destroy where %rewrite.elem0.ea7 = %Int64> [concrete]
// CHECK:STDOUT:   %MulWith.type.e82: type = facet_type <@MulWith.1, @MulWith.1(%Int64)> [concrete]
// CHECK:STDOUT:   %MulWith.assoc_type.940: type = assoc_entity_type @MulWith.1, @MulWith.1(%Int64) [concrete]
// CHECK:STDOUT:   %assoc0.a0e: %MulWith.assoc_type.940 = assoc_entity element0, imports.%Core.Result.d1c [concrete]
// CHECK:STDOUT:   %assoc1.cf2: %MulWith.assoc_type.940 = assoc_entity element1, imports.%Core.Op.e6a [concrete]
// CHECK:STDOUT:   %Op.type.442b68.8: type = fn_type @Op.8 [concrete]
// CHECK:STDOUT:   %Op.72717c.8: %Op.type.442b68.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.8e4: <witness> = custom_witness (%Int64, %Op.72717c.8), @MulWith.1, @MulWith.1(%Int64) [concrete]
// CHECK:STDOUT:   %facet_value.e63: %facet_type.5b7 = facet_value %Int32, (%DestroyImpl.impl_witness.810, %custom_witness.d1a, %custom_witness.8e4) [concrete]
// CHECK:STDOUT:   %.Self.frozen.6b9: %facet_type.ce6 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %complete_type.5c4: <witness> = complete_type_witness %facet_type.ce6 [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.551: type = facet_access_type %.Self.frozen.6b9 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.73f: type = rewrite_target %.Self.frozen.6b9, @MulWith.1, @MulWith.1(%Int64), element0 [symbolic_self]
// CHECK:STDOUT:   %pattern_type.38ba: type = pattern_type %facet_type.5b7 [concrete]
// CHECK:STDOUT:   %T.patt.2bd: %pattern_type.38ba = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %facet_type.5de: type = facet_type <@DivWith.1, @DivWith.1(%Int64) & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.634: %facet_type.5de = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.765: type = rewrite_target %.Self.634, @DivWith.1, @DivWith.1(%Int64), element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.c628: type = facet_type <@DivWith.1, @DivWith.1(%Int64) & @Destroy where %rewrite.elem0.765 = %Int64> [concrete]
// CHECK:STDOUT:   %DivWith.type.908: type = facet_type <@DivWith.1, @DivWith.1(%Int64)> [concrete]
// CHECK:STDOUT:   %DivWith.assoc_type.2dc: type = assoc_entity_type @DivWith.1, @DivWith.1(%Int64) [concrete]
// CHECK:STDOUT:   %assoc0.386: %DivWith.assoc_type.2dc = assoc_entity element0, imports.%Core.Result.2d0 [concrete]
// CHECK:STDOUT:   %assoc1.668: %DivWith.assoc_type.2dc = assoc_entity element1, imports.%Core.Op.baf [concrete]
// CHECK:STDOUT:   %Op.type.442b68.9: type = fn_type @Op.9 [concrete]
// CHECK:STDOUT:   %Op.72717c.9: %Op.type.442b68.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.099: <witness> = custom_witness (%Int64, %Op.72717c.9), @DivWith.1, @DivWith.1(%Int64) [concrete]
// CHECK:STDOUT:   %facet_value.a77: %facet_type.c628 = facet_value %Int32, (%DestroyImpl.impl_witness.810, %custom_witness.d1a, %custom_witness.099) [concrete]
// CHECK:STDOUT:   %.Self.frozen.af1: %facet_type.5de = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %complete_type.220: <witness> = complete_type_witness %facet_type.5de [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.a85: type = facet_access_type %.Self.frozen.af1 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.e45: type = rewrite_target %.Self.frozen.af1, @DivWith.1, @DivWith.1(%Int64), element0 [symbolic_self]
// CHECK:STDOUT:   %pattern_type.9fc: type = pattern_type %facet_type.c628 [concrete]
// CHECK:STDOUT:   %T.patt.51d: %pattern_type.9fc = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %facet_type.fd7: type = facet_type <@ModWith.1, @ModWith.1(%Int64) & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.013: %facet_type.fd7 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.98c: type = rewrite_target %.Self.013, @ModWith.1, @ModWith.1(%Int64), element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.199: type = facet_type <@ModWith.1, @ModWith.1(%Int64) & @Destroy where %rewrite.elem0.98c = %Int64> [concrete]
// CHECK:STDOUT:   %ModWith.type.86c: type = facet_type <@ModWith.1, @ModWith.1(%Int64)> [concrete]
// CHECK:STDOUT:   %ModWith.assoc_type.ad2: type = assoc_entity_type @ModWith.1, @ModWith.1(%Int64) [concrete]
// CHECK:STDOUT:   %assoc0.9d7: %ModWith.assoc_type.ad2 = assoc_entity element0, imports.%Core.Result.65b [concrete]
// CHECK:STDOUT:   %assoc1.73f: %ModWith.assoc_type.ad2 = assoc_entity element1, imports.%Core.Op.e92 [concrete]
// CHECK:STDOUT:   %Op.type.442b68.10: type = fn_type @Op.10 [concrete]
// CHECK:STDOUT:   %Op.72717c.10: %Op.type.442b68.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.129: <witness> = custom_witness (%Int64, %Op.72717c.10), @ModWith.1, @ModWith.1(%Int64) [concrete]
// CHECK:STDOUT:   %facet_value.afc: %facet_type.199 = facet_value %Int32, (%DestroyImpl.impl_witness.810, %custom_witness.d1a, %custom_witness.129) [concrete]
// CHECK:STDOUT:   %.Self.frozen.e55: %facet_type.fd7 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %complete_type.a6e: <witness> = complete_type_witness %facet_type.fd7 [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.27c: type = facet_access_type %.Self.frozen.e55 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.5c5: type = rewrite_target %.Self.frozen.e55, @ModWith.1, @ModWith.1(%Int64), element0 [symbolic_self]
// CHECK:STDOUT:   %pattern_type.029: type = pattern_type %facet_type.199 [concrete]
// CHECK:STDOUT:   %T.patt.77a: %pattern_type.029 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %facet_type.26f: type = facet_type <@AddWith.1, @AddWith.1(%Int32) & @Destroy where %rewrite.elem0.27b = %Int64> [concrete]
// CHECK:STDOUT:   %Op.type.442b68.11: type = fn_type @Op.11 [concrete]
// CHECK:STDOUT:   %Op.72717c.11: %Op.type.442b68.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.16b: <witness> = custom_witness (%Int64, %Op.72717c.11), @AddWith.1, @AddWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %facet_value.7d9: %facet_type.26f = facet_value %Int64, (%DestroyImpl.impl_witness.ef9, %custom_witness.419, %custom_witness.16b) [concrete]
// CHECK:STDOUT:   %pattern_type.964: type = pattern_type %facet_type.26f [concrete]
// CHECK:STDOUT:   %T.patt.5dd: %pattern_type.964 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %x.param_patt.e68: %pattern_type.4aa = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.7aa: %pattern_type.4aa = wrapper_binding_pattern x, %x.param_patt.e68 [concrete]
// CHECK:STDOUT:   %facet_type.392: type = facet_type <@SubWith.1, @SubWith.1(%Int32) & @Destroy where %rewrite.elem0.19f = %Int64> [concrete]
// CHECK:STDOUT:   %Op.type.442b68.12: type = fn_type @Op.12 [concrete]
// CHECK:STDOUT:   %Op.72717c.12: %Op.type.442b68.12 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.21a: <witness> = custom_witness (%Int64, %Op.72717c.12), @SubWith.1, @SubWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %facet_value.f67: %facet_type.392 = facet_value %Int64, (%DestroyImpl.impl_witness.ef9, %custom_witness.419, %custom_witness.21a) [concrete]
// CHECK:STDOUT:   %pattern_type.e32: type = pattern_type %facet_type.392 [concrete]
// CHECK:STDOUT:   %T.patt.7a7: %pattern_type.e32 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %facet_type.841: type = facet_type <@MulWith.1, @MulWith.1(%Int32) & @Destroy where %rewrite.elem0.ebd = %Int64> [concrete]
// CHECK:STDOUT:   %Op.type.442b68.13: type = fn_type @Op.13 [concrete]
// CHECK:STDOUT:   %Op.72717c.13: %Op.type.442b68.13 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.798: <witness> = custom_witness (%Int64, %Op.72717c.13), @MulWith.1, @MulWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %facet_value.ee0: %facet_type.841 = facet_value %Int64, (%DestroyImpl.impl_witness.ef9, %custom_witness.419, %custom_witness.798) [concrete]
// CHECK:STDOUT:   %pattern_type.59b: type = pattern_type %facet_type.841 [concrete]
// CHECK:STDOUT:   %T.patt.6cc: %pattern_type.59b = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %facet_type.bfa: type = facet_type <@DivWith.1, @DivWith.1(%Int32) & @Destroy where %rewrite.elem0.c95 = %Int64> [concrete]
// CHECK:STDOUT:   %Op.type.442b68.14: type = fn_type @Op.14 [concrete]
// CHECK:STDOUT:   %Op.72717c.14: %Op.type.442b68.14 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.37f: <witness> = custom_witness (%Int64, %Op.72717c.14), @DivWith.1, @DivWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %facet_value.7fe: %facet_type.bfa = facet_value %Int64, (%DestroyImpl.impl_witness.ef9, %custom_witness.419, %custom_witness.37f) [concrete]
// CHECK:STDOUT:   %pattern_type.0f9: type = pattern_type %facet_type.bfa [concrete]
// CHECK:STDOUT:   %T.patt.92a: %pattern_type.0f9 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %facet_type.cfc: type = facet_type <@ModWith.1, @ModWith.1(%Int32) & @Destroy where %rewrite.elem0.357b = %Int64> [concrete]
// CHECK:STDOUT:   %Op.type.442b68.15: type = fn_type @Op.15 [concrete]
// CHECK:STDOUT:   %Op.72717c.15: %Op.type.442b68.15 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.981: <witness> = custom_witness (%Int64, %Op.72717c.15), @ModWith.1, @ModWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %facet_value.792: %facet_type.cfc = facet_value %Int64, (%DestroyImpl.impl_witness.ef9, %custom_witness.419, %custom_witness.981) [concrete]
// CHECK:STDOUT:   %pattern_type.b53: type = pattern_type %facet_type.cfc [concrete]
// CHECK:STDOUT:   %T.patt.aec: %pattern_type.b53 = symbolic_binding_pattern T, 2 [symbolic]
// CHECK:STDOUT:   %U.patt.f66: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U.d9f: type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %AddAssignWith.type.fe89b4.1: type = facet_type <@AddAssignWith.1, @AddAssignWith.1(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.785b12.1: %AddAssignWith.type.fe89b4.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %AddAssignWith.assoc_type.69852a.1: type = assoc_entity_type @AddAssignWith.1, @AddAssignWith.1(%Other) [symbolic]
// CHECK:STDOUT:   %assoc0.530b8a.1: %AddAssignWith.assoc_type.69852a.1 = assoc_entity element0, imports.%Core.Op.061 [symbolic]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.48bd1d.1: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%Other, %Self.785b12.1) [symbolic]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.02cecb.1: %AddAssignWith.WithSelf.Op.type.48bd1d.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddAssignWith.type.fe89b4.2: type = facet_type <@AddAssignWith.1, @AddAssignWith.1(%U.d9f)> [symbolic]
// CHECK:STDOUT:   %pattern_type.9c7: type = pattern_type %AddAssignWith.type.fe89b4.2 [symbolic]
// CHECK:STDOUT:   %T.patt.f5c: %pattern_type.9c7 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.785: %AddAssignWith.type.fe89b4.2 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type.0b2: type = facet_access_type %T.785 [symbolic]
// CHECK:STDOUT:   %pattern_type.11e780.2: type = pattern_type %T.as_type.0b2 [symbolic]
// CHECK:STDOUT:   %x.patt.c41: %pattern_type.11e780.2 = ref_binding_pattern x [symbolic]
// CHECK:STDOUT:   %x.param_patt.e93: %pattern_type.11e780.2 = var_param_pattern %x.patt.c41 [symbolic]
// CHECK:STDOUT:   %pattern_type.e6836e.3: type = pattern_type %U.d9f [symbolic]
// CHECK:STDOUT:   %y.param_patt.dea: %pattern_type.e6836e.3 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %y.patt.86c: %pattern_type.e6836e.3 = wrapper_binding_pattern y, %y.param_patt.dea [symbolic]
// CHECK:STDOUT:   %AddAssignWith.assoc_type.69852a.2: type = assoc_entity_type @AddAssignWith.1, @AddAssignWith.1(%U.d9f) [symbolic]
// CHECK:STDOUT:   %assoc0.530b8a.2: %AddAssignWith.assoc_type.69852a.2 = assoc_entity element0, imports.%Core.Op.061 [symbolic]
// CHECK:STDOUT:   %require_complete.5ad: <witness> = require_complete_type %AddAssignWith.type.fe89b4.2 [symbolic]
// CHECK:STDOUT:   %AddAssignWith.lookup_impl_witness.575: <witness> = lookup_impl_witness %T.785, @AddAssignWith.1, @AddAssignWith.1(%U.d9f) [symbolic]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.48bd1d.3: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%U.d9f, %T.785) [symbolic]
// CHECK:STDOUT:   %.d1b: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.48bd1d.3, %T.785 [symbolic]
// CHECK:STDOUT:   %impl.elem0.1e9: %.d1b = impl_witness_access %AddAssignWith.lookup_impl_witness.575, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.285: <specific function> = specific_impl_function %impl.elem0.1e9, @AddAssignWith.WithSelf.Op(%U.d9f, %T.785) [symbolic]
// CHECK:STDOUT:   %SubAssignWith.type.2b63c1.1: type = facet_type <@SubAssignWith.1, @SubAssignWith.1(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.7a909a.1: %SubAssignWith.type.2b63c1.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %SubAssignWith.assoc_type.d9590c.1: type = assoc_entity_type @SubAssignWith.1, @SubAssignWith.1(%Other) [symbolic]
// CHECK:STDOUT:   %assoc0.edf2a0.1: %SubAssignWith.assoc_type.d9590c.1 = assoc_entity element0, imports.%Core.Op.0cb [symbolic]
// CHECK:STDOUT:   %SubAssignWith.WithSelf.Op.type.7185e5.1: type = fn_type @SubAssignWith.WithSelf.Op, @SubAssignWith.WithSelf(%Other, %Self.7a909a.1) [symbolic]
// CHECK:STDOUT:   %SubAssignWith.WithSelf.Op.47ebc6.1: %SubAssignWith.WithSelf.Op.type.7185e5.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubAssignWith.type.2b63c1.2: type = facet_type <@SubAssignWith.1, @SubAssignWith.1(%U.d9f)> [symbolic]
// CHECK:STDOUT:   %pattern_type.cb9: type = pattern_type %SubAssignWith.type.2b63c1.2 [symbolic]
// CHECK:STDOUT:   %T.patt.a4a: %pattern_type.cb9 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.7a9: %SubAssignWith.type.2b63c1.2 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type.7d6: type = facet_access_type %T.7a9 [symbolic]
// CHECK:STDOUT:   %pattern_type.7c6090.2: type = pattern_type %T.as_type.7d6 [symbolic]
// CHECK:STDOUT:   %x.patt.af4: %pattern_type.7c6090.2 = ref_binding_pattern x [symbolic]
// CHECK:STDOUT:   %x.param_patt.600: %pattern_type.7c6090.2 = var_param_pattern %x.patt.af4 [symbolic]
// CHECK:STDOUT:   %SubAssignWith.assoc_type.d9590c.2: type = assoc_entity_type @SubAssignWith.1, @SubAssignWith.1(%U.d9f) [symbolic]
// CHECK:STDOUT:   %assoc0.edf2a0.2: %SubAssignWith.assoc_type.d9590c.2 = assoc_entity element0, imports.%Core.Op.0cb [symbolic]
// CHECK:STDOUT:   %require_complete.713: <witness> = require_complete_type %SubAssignWith.type.2b63c1.2 [symbolic]
// CHECK:STDOUT:   %SubAssignWith.lookup_impl_witness.298: <witness> = lookup_impl_witness %T.7a9, @SubAssignWith.1, @SubAssignWith.1(%U.d9f) [symbolic]
// CHECK:STDOUT:   %SubAssignWith.WithSelf.Op.type.7185e5.3: type = fn_type @SubAssignWith.WithSelf.Op, @SubAssignWith.WithSelf(%U.d9f, %T.7a9) [symbolic]
// CHECK:STDOUT:   %.1ce: type = fn_type_with_self_type %SubAssignWith.WithSelf.Op.type.7185e5.3, %T.7a9 [symbolic]
// CHECK:STDOUT:   %impl.elem0.8e0: %.1ce = impl_witness_access %SubAssignWith.lookup_impl_witness.298, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.e51: <specific function> = specific_impl_function %impl.elem0.8e0, @SubAssignWith.WithSelf.Op(%U.d9f, %T.7a9) [symbolic]
// CHECK:STDOUT:   %MulAssignWith.type.9b4d77.1: type = facet_type <@MulAssignWith.1, @MulAssignWith.1(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.da84c1.1: %MulAssignWith.type.9b4d77.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %MulAssignWith.assoc_type.28baa9.1: type = assoc_entity_type @MulAssignWith.1, @MulAssignWith.1(%Other) [symbolic]
// CHECK:STDOUT:   %assoc0.59eb2d.1: %MulAssignWith.assoc_type.28baa9.1 = assoc_entity element0, imports.%Core.Op.566 [symbolic]
// CHECK:STDOUT:   %MulAssignWith.WithSelf.Op.type.11b7d8.1: type = fn_type @MulAssignWith.WithSelf.Op, @MulAssignWith.WithSelf(%Other, %Self.da84c1.1) [symbolic]
// CHECK:STDOUT:   %MulAssignWith.WithSelf.Op.aae891.1: %MulAssignWith.WithSelf.Op.type.11b7d8.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %MulAssignWith.type.9b4d77.2: type = facet_type <@MulAssignWith.1, @MulAssignWith.1(%U.d9f)> [symbolic]
// CHECK:STDOUT:   %pattern_type.878: type = pattern_type %MulAssignWith.type.9b4d77.2 [symbolic]
// CHECK:STDOUT:   %T.patt.26b: %pattern_type.878 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.da8: %MulAssignWith.type.9b4d77.2 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type.45d: type = facet_access_type %T.da8 [symbolic]
// CHECK:STDOUT:   %pattern_type.88bc1e.2: type = pattern_type %T.as_type.45d [symbolic]
// CHECK:STDOUT:   %x.patt.4f5: %pattern_type.88bc1e.2 = ref_binding_pattern x [symbolic]
// CHECK:STDOUT:   %x.param_patt.51a: %pattern_type.88bc1e.2 = var_param_pattern %x.patt.4f5 [symbolic]
// CHECK:STDOUT:   %MulAssignWith.assoc_type.28baa9.2: type = assoc_entity_type @MulAssignWith.1, @MulAssignWith.1(%U.d9f) [symbolic]
// CHECK:STDOUT:   %assoc0.59eb2d.2: %MulAssignWith.assoc_type.28baa9.2 = assoc_entity element0, imports.%Core.Op.566 [symbolic]
// CHECK:STDOUT:   %require_complete.00c: <witness> = require_complete_type %MulAssignWith.type.9b4d77.2 [symbolic]
// CHECK:STDOUT:   %MulAssignWith.lookup_impl_witness.0de: <witness> = lookup_impl_witness %T.da8, @MulAssignWith.1, @MulAssignWith.1(%U.d9f) [symbolic]
// CHECK:STDOUT:   %MulAssignWith.WithSelf.Op.type.11b7d8.3: type = fn_type @MulAssignWith.WithSelf.Op, @MulAssignWith.WithSelf(%U.d9f, %T.da8) [symbolic]
// CHECK:STDOUT:   %.4819: type = fn_type_with_self_type %MulAssignWith.WithSelf.Op.type.11b7d8.3, %T.da8 [symbolic]
// CHECK:STDOUT:   %impl.elem0.19b: %.4819 = impl_witness_access %MulAssignWith.lookup_impl_witness.0de, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.1dc: <specific function> = specific_impl_function %impl.elem0.19b, @MulAssignWith.WithSelf.Op(%U.d9f, %T.da8) [symbolic]
// CHECK:STDOUT:   %DivAssignWith.type.963536.1: type = facet_type <@DivAssignWith.1, @DivAssignWith.1(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.ac60c6.1: %DivAssignWith.type.963536.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %DivAssignWith.assoc_type.046848.1: type = assoc_entity_type @DivAssignWith.1, @DivAssignWith.1(%Other) [symbolic]
// CHECK:STDOUT:   %assoc0.f91ec2.1: %DivAssignWith.assoc_type.046848.1 = assoc_entity element0, imports.%Core.Op.a5c [symbolic]
// CHECK:STDOUT:   %DivAssignWith.WithSelf.Op.type.2ea875.1: type = fn_type @DivAssignWith.WithSelf.Op, @DivAssignWith.WithSelf(%Other, %Self.ac60c6.1) [symbolic]
// CHECK:STDOUT:   %DivAssignWith.WithSelf.Op.7ddcfe.1: %DivAssignWith.WithSelf.Op.type.2ea875.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %DivAssignWith.type.963536.2: type = facet_type <@DivAssignWith.1, @DivAssignWith.1(%U.d9f)> [symbolic]
// CHECK:STDOUT:   %pattern_type.812: type = pattern_type %DivAssignWith.type.963536.2 [symbolic]
// CHECK:STDOUT:   %T.patt.2e4: %pattern_type.812 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.ac6: %DivAssignWith.type.963536.2 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type.8ac: type = facet_access_type %T.ac6 [symbolic]
// CHECK:STDOUT:   %pattern_type.95a344.2: type = pattern_type %T.as_type.8ac [symbolic]
// CHECK:STDOUT:   %x.patt.ae0: %pattern_type.95a344.2 = ref_binding_pattern x [symbolic]
// CHECK:STDOUT:   %x.param_patt.ae4: %pattern_type.95a344.2 = var_param_pattern %x.patt.ae0 [symbolic]
// CHECK:STDOUT:   %DivAssignWith.assoc_type.046848.2: type = assoc_entity_type @DivAssignWith.1, @DivAssignWith.1(%U.d9f) [symbolic]
// CHECK:STDOUT:   %assoc0.f91ec2.2: %DivAssignWith.assoc_type.046848.2 = assoc_entity element0, imports.%Core.Op.a5c [symbolic]
// CHECK:STDOUT:   %require_complete.91a: <witness> = require_complete_type %DivAssignWith.type.963536.2 [symbolic]
// CHECK:STDOUT:   %DivAssignWith.lookup_impl_witness.83d: <witness> = lookup_impl_witness %T.ac6, @DivAssignWith.1, @DivAssignWith.1(%U.d9f) [symbolic]
// CHECK:STDOUT:   %DivAssignWith.WithSelf.Op.type.2ea875.3: type = fn_type @DivAssignWith.WithSelf.Op, @DivAssignWith.WithSelf(%U.d9f, %T.ac6) [symbolic]
// CHECK:STDOUT:   %.6f2: type = fn_type_with_self_type %DivAssignWith.WithSelf.Op.type.2ea875.3, %T.ac6 [symbolic]
// CHECK:STDOUT:   %impl.elem0.aa1: %.6f2 = impl_witness_access %DivAssignWith.lookup_impl_witness.83d, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.fa1: <specific function> = specific_impl_function %impl.elem0.aa1, @DivAssignWith.WithSelf.Op(%U.d9f, %T.ac6) [symbolic]
// CHECK:STDOUT:   %ModAssignWith.type.51c5b1.1: type = facet_type <@ModAssignWith.1, @ModAssignWith.1(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.47ea5b.1: %ModAssignWith.type.51c5b1.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %ModAssignWith.assoc_type.fb4270.1: type = assoc_entity_type @ModAssignWith.1, @ModAssignWith.1(%Other) [symbolic]
// CHECK:STDOUT:   %assoc0.8e7e77.1: %ModAssignWith.assoc_type.fb4270.1 = assoc_entity element0, imports.%Core.Op.2d9 [symbolic]
// CHECK:STDOUT:   %ModAssignWith.WithSelf.Op.type.95d8b1.1: type = fn_type @ModAssignWith.WithSelf.Op, @ModAssignWith.WithSelf(%Other, %Self.47ea5b.1) [symbolic]
// CHECK:STDOUT:   %ModAssignWith.WithSelf.Op.61cd21.1: %ModAssignWith.WithSelf.Op.type.95d8b1.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %ModAssignWith.type.51c5b1.2: type = facet_type <@ModAssignWith.1, @ModAssignWith.1(%U.d9f)> [symbolic]
// CHECK:STDOUT:   %pattern_type.66c: type = pattern_type %ModAssignWith.type.51c5b1.2 [symbolic]
// CHECK:STDOUT:   %T.patt.b12: %pattern_type.66c = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.47e: %ModAssignWith.type.51c5b1.2 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type.0661: type = facet_access_type %T.47e [symbolic]
// CHECK:STDOUT:   %pattern_type.348185.2: type = pattern_type %T.as_type.0661 [symbolic]
// CHECK:STDOUT:   %x.patt.923: %pattern_type.348185.2 = ref_binding_pattern x [symbolic]
// CHECK:STDOUT:   %x.param_patt.86c: %pattern_type.348185.2 = var_param_pattern %x.patt.923 [symbolic]
// CHECK:STDOUT:   %ModAssignWith.assoc_type.fb4270.2: type = assoc_entity_type @ModAssignWith.1, @ModAssignWith.1(%U.d9f) [symbolic]
// CHECK:STDOUT:   %assoc0.8e7e77.2: %ModAssignWith.assoc_type.fb4270.2 = assoc_entity element0, imports.%Core.Op.2d9 [symbolic]
// CHECK:STDOUT:   %require_complete.e93: <witness> = require_complete_type %ModAssignWith.type.51c5b1.2 [symbolic]
// CHECK:STDOUT:   %ModAssignWith.lookup_impl_witness.fa2: <witness> = lookup_impl_witness %T.47e, @ModAssignWith.1, @ModAssignWith.1(%U.d9f) [symbolic]
// CHECK:STDOUT:   %ModAssignWith.WithSelf.Op.type.95d8b1.3: type = fn_type @ModAssignWith.WithSelf.Op, @ModAssignWith.WithSelf(%U.d9f, %T.47e) [symbolic]
// CHECK:STDOUT:   %.8c7: type = fn_type_with_self_type %ModAssignWith.WithSelf.Op.type.95d8b1.3, %T.47e [symbolic]
// CHECK:STDOUT:   %impl.elem0.b5f: %.8c7 = impl_witness_access %ModAssignWith.lookup_impl_witness.fa2, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.7ac: <specific function> = specific_impl_function %impl.elem0.b5f, @ModAssignWith.WithSelf.Op(%U.d9f, %T.47e) [symbolic]
// CHECK:STDOUT:   %AddAssignWith.type.8d8: type = facet_type <@AddAssignWith.1, @AddAssignWith.1(%i16)> [concrete]
// CHECK:STDOUT:   %AddAssignWith.assoc_type.82a: type = assoc_entity_type @AddAssignWith.1, @AddAssignWith.1(%i16) [concrete]
// CHECK:STDOUT:   %assoc0.c2b: %AddAssignWith.assoc_type.82a = assoc_entity element0, imports.%Core.Op.061 [concrete]
// CHECK:STDOUT:   %Int16.Op.type.61a6b2.11: type = fn_type @Int16.Op.11 [concrete]
// CHECK:STDOUT:   %Int16.Op.a4e48d.11: %Int16.Op.type.61a6b2.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.376: <witness> = custom_witness (%Int16.Op.a4e48d.11), @AddAssignWith.1, @AddAssignWith.1(%i16) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.929: %AddAssignWith.type.8d8 = facet_value %Int16, (%custom_witness.376) [concrete]
// CHECK:STDOUT:   %pattern_type.068: type = pattern_type %AddAssignWith.type.8d8 [concrete]
// CHECK:STDOUT:   %T.patt.5c1: %pattern_type.068 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %x.patt.49e: %pattern_type.785 = ref_binding_pattern x [concrete]
// CHECK:STDOUT:   %x.param_patt.69a: %pattern_type.785 = var_param_pattern %x.patt.49e [concrete]
// CHECK:STDOUT:   %SubAssignWith.type.3b5: type = facet_type <@SubAssignWith.1, @SubAssignWith.1(%i16)> [concrete]
// CHECK:STDOUT:   %SubAssignWith.assoc_type.ecb: type = assoc_entity_type @SubAssignWith.1, @SubAssignWith.1(%i16) [concrete]
// CHECK:STDOUT:   %assoc0.7ed: %SubAssignWith.assoc_type.ecb = assoc_entity element0, imports.%Core.Op.0cb [concrete]
// CHECK:STDOUT:   %Int16.Op.type.61a6b2.13: type = fn_type @Int16.Op.13 [concrete]
// CHECK:STDOUT:   %Int16.Op.a4e48d.13: %Int16.Op.type.61a6b2.13 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.48a: <witness> = custom_witness (%Int16.Op.a4e48d.13), @SubAssignWith.1, @SubAssignWith.1(%i16) [concrete]
// CHECK:STDOUT:   %SubAssignWith.facet.5e8: %SubAssignWith.type.3b5 = facet_value %Int16, (%custom_witness.48a) [concrete]
// CHECK:STDOUT:   %pattern_type.6f86: type = pattern_type %SubAssignWith.type.3b5 [concrete]
// CHECK:STDOUT:   %T.patt.28f: %pattern_type.6f86 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %MulAssignWith.type.1b7: type = facet_type <@MulAssignWith.1, @MulAssignWith.1(%i16)> [concrete]
// CHECK:STDOUT:   %MulAssignWith.assoc_type.89a: type = assoc_entity_type @MulAssignWith.1, @MulAssignWith.1(%i16) [concrete]
// CHECK:STDOUT:   %assoc0.594: %MulAssignWith.assoc_type.89a = assoc_entity element0, imports.%Core.Op.566 [concrete]
// CHECK:STDOUT:   %Int16.Op.type.61a6b2.14: type = fn_type @Int16.Op.14 [concrete]
// CHECK:STDOUT:   %Int16.Op.a4e48d.14: %Int16.Op.type.61a6b2.14 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d33: <witness> = custom_witness (%Int16.Op.a4e48d.14), @MulAssignWith.1, @MulAssignWith.1(%i16) [concrete]
// CHECK:STDOUT:   %MulAssignWith.facet.4e0: %MulAssignWith.type.1b7 = facet_value %Int16, (%custom_witness.d33) [concrete]
// CHECK:STDOUT:   %pattern_type.edf: type = pattern_type %MulAssignWith.type.1b7 [concrete]
// CHECK:STDOUT:   %T.patt.0ca: %pattern_type.edf = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %DivAssignWith.type.a66: type = facet_type <@DivAssignWith.1, @DivAssignWith.1(%i16)> [concrete]
// CHECK:STDOUT:   %DivAssignWith.assoc_type.fae: type = assoc_entity_type @DivAssignWith.1, @DivAssignWith.1(%i16) [concrete]
// CHECK:STDOUT:   %assoc0.5eb: %DivAssignWith.assoc_type.fae = assoc_entity element0, imports.%Core.Op.a5c [concrete]
// CHECK:STDOUT:   %Int16.Op.type.61a6b2.15: type = fn_type @Int16.Op.15 [concrete]
// CHECK:STDOUT:   %Int16.Op.a4e48d.15: %Int16.Op.type.61a6b2.15 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.a6a: <witness> = custom_witness (%Int16.Op.a4e48d.15), @DivAssignWith.1, @DivAssignWith.1(%i16) [concrete]
// CHECK:STDOUT:   %DivAssignWith.facet.7a1: %DivAssignWith.type.a66 = facet_value %Int16, (%custom_witness.a6a) [concrete]
// CHECK:STDOUT:   %pattern_type.cc7: type = pattern_type %DivAssignWith.type.a66 [concrete]
// CHECK:STDOUT:   %T.patt.d23: %pattern_type.cc7 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %ModAssignWith.type.f16: type = facet_type <@ModAssignWith.1, @ModAssignWith.1(%i16)> [concrete]
// CHECK:STDOUT:   %ModAssignWith.assoc_type.725: type = assoc_entity_type @ModAssignWith.1, @ModAssignWith.1(%i16) [concrete]
// CHECK:STDOUT:   %assoc0.f16: %ModAssignWith.assoc_type.725 = assoc_entity element0, imports.%Core.Op.2d9 [concrete]
// CHECK:STDOUT:   %Int16.Op.type.61a6b2.16: type = fn_type @Int16.Op.16 [concrete]
// CHECK:STDOUT:   %Int16.Op.a4e48d.16: %Int16.Op.type.61a6b2.16 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.155: <witness> = custom_witness (%Int16.Op.a4e48d.16), @ModAssignWith.1, @ModAssignWith.1(%i16) [concrete]
// CHECK:STDOUT:   %ModAssignWith.facet.1ea: %ModAssignWith.type.f16 = facet_value %Int16, (%custom_witness.155) [concrete]
// CHECK:STDOUT:   %pattern_type.df5: type = pattern_type %ModAssignWith.type.f16 [concrete]
// CHECK:STDOUT:   %T.patt.e0b: %pattern_type.df5 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %AddAssignWith.type.1d0: type = facet_type <@AddAssignWith.1, @AddAssignWith.1(%Int32)> [concrete]
// CHECK:STDOUT:   %AddAssignWith.assoc_type.c4c: type = assoc_entity_type @AddAssignWith.1, @AddAssignWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %assoc0.b7e: %AddAssignWith.assoc_type.c4c = assoc_entity element0, imports.%Core.Op.061 [concrete]
// CHECK:STDOUT:   %Int32.Op.type.8e313d.11: type = fn_type @Int32.Op.11 [concrete]
// CHECK:STDOUT:   %Int32.Op.0edc53.11: %Int32.Op.type.8e313d.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.524: <witness> = custom_witness (%Int32.Op.0edc53.11), @AddAssignWith.1, @AddAssignWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.8c3: %AddAssignWith.type.1d0 = facet_value %Int32, (%custom_witness.524) [concrete]
// CHECK:STDOUT:   %pattern_type.634: type = pattern_type %AddAssignWith.type.1d0 [concrete]
// CHECK:STDOUT:   %T.patt.49d: %pattern_type.634 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %x.patt.d79: %pattern_type.8b4 = ref_binding_pattern x [concrete]
// CHECK:STDOUT:   %x.param_patt.0c7: %pattern_type.8b4 = var_param_pattern %x.patt.d79 [concrete]
// CHECK:STDOUT:   %SubAssignWith.type.0e5: type = facet_type <@SubAssignWith.1, @SubAssignWith.1(%Int32)> [concrete]
// CHECK:STDOUT:   %SubAssignWith.assoc_type.2e9: type = assoc_entity_type @SubAssignWith.1, @SubAssignWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %assoc0.576: %SubAssignWith.assoc_type.2e9 = assoc_entity element0, imports.%Core.Op.0cb [concrete]
// CHECK:STDOUT:   %Int32.Op.type.8e313d.13: type = fn_type @Int32.Op.13 [concrete]
// CHECK:STDOUT:   %Int32.Op.0edc53.13: %Int32.Op.type.8e313d.13 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.3903: <witness> = custom_witness (%Int32.Op.0edc53.13), @SubAssignWith.1, @SubAssignWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %SubAssignWith.facet.378: %SubAssignWith.type.0e5 = facet_value %Int32, (%custom_witness.3903) [concrete]
// CHECK:STDOUT:   %pattern_type.d0d: type = pattern_type %SubAssignWith.type.0e5 [concrete]
// CHECK:STDOUT:   %T.patt.29c: %pattern_type.d0d = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %MulAssignWith.type.7c1: type = facet_type <@MulAssignWith.1, @MulAssignWith.1(%Int32)> [concrete]
// CHECK:STDOUT:   %MulAssignWith.assoc_type.cbc: type = assoc_entity_type @MulAssignWith.1, @MulAssignWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %assoc0.9a2: %MulAssignWith.assoc_type.cbc = assoc_entity element0, imports.%Core.Op.566 [concrete]
// CHECK:STDOUT:   %Int32.Op.type.8e313d.14: type = fn_type @Int32.Op.14 [concrete]
// CHECK:STDOUT:   %Int32.Op.0edc53.14: %Int32.Op.type.8e313d.14 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.58e: <witness> = custom_witness (%Int32.Op.0edc53.14), @MulAssignWith.1, @MulAssignWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %MulAssignWith.facet.831: %MulAssignWith.type.7c1 = facet_value %Int32, (%custom_witness.58e) [concrete]
// CHECK:STDOUT:   %pattern_type.2f9: type = pattern_type %MulAssignWith.type.7c1 [concrete]
// CHECK:STDOUT:   %T.patt.369: %pattern_type.2f9 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %DivAssignWith.type.957: type = facet_type <@DivAssignWith.1, @DivAssignWith.1(%Int32)> [concrete]
// CHECK:STDOUT:   %DivAssignWith.assoc_type.776: type = assoc_entity_type @DivAssignWith.1, @DivAssignWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %assoc0.a841: %DivAssignWith.assoc_type.776 = assoc_entity element0, imports.%Core.Op.a5c [concrete]
// CHECK:STDOUT:   %Int32.Op.type.8e313d.15: type = fn_type @Int32.Op.15 [concrete]
// CHECK:STDOUT:   %Int32.Op.0edc53.15: %Int32.Op.type.8e313d.15 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.2b0: <witness> = custom_witness (%Int32.Op.0edc53.15), @DivAssignWith.1, @DivAssignWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %DivAssignWith.facet.b50: %DivAssignWith.type.957 = facet_value %Int32, (%custom_witness.2b0) [concrete]
// CHECK:STDOUT:   %pattern_type.379: type = pattern_type %DivAssignWith.type.957 [concrete]
// CHECK:STDOUT:   %T.patt.413: %pattern_type.379 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %ModAssignWith.type.438: type = facet_type <@ModAssignWith.1, @ModAssignWith.1(%Int32)> [concrete]
// CHECK:STDOUT:   %ModAssignWith.assoc_type.7d0: type = assoc_entity_type @ModAssignWith.1, @ModAssignWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %assoc0.85e: %ModAssignWith.assoc_type.7d0 = assoc_entity element0, imports.%Core.Op.2d9 [concrete]
// CHECK:STDOUT:   %Int32.Op.type.8e313d.16: type = fn_type @Int32.Op.16 [concrete]
// CHECK:STDOUT:   %Int32.Op.0edc53.16: %Int32.Op.type.8e313d.16 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.ee1: <witness> = custom_witness (%Int32.Op.0edc53.16), @ModAssignWith.1, @ModAssignWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %ModAssignWith.facet.100: %ModAssignWith.type.438 = facet_value %Int32, (%custom_witness.ee1) [concrete]
// CHECK:STDOUT:   %pattern_type.8dc: type = pattern_type %ModAssignWith.type.438 [concrete]
// CHECK:STDOUT:   %T.patt.095: %pattern_type.8dc = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %Int64.Op.type.f90fd6.1: type = fn_type @Int64.Op.1 [concrete]
// CHECK:STDOUT:   %Int64.Op.5bedb3.1: %Int64.Op.type.f90fd6.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.643: <witness> = custom_witness (%Int64.Op.5bedb3.1), @AddAssignWith.1, @AddAssignWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.263: %AddAssignWith.type.1d0 = facet_value %Int64, (%custom_witness.643) [concrete]
// CHECK:STDOUT:   %x.patt.ace: %pattern_type.4aa = ref_binding_pattern x [concrete]
// CHECK:STDOUT:   %x.param_patt.b33: %pattern_type.4aa = var_param_pattern %x.patt.ace [concrete]
// CHECK:STDOUT:   %Int64.Op.type.f90fd6.3: type = fn_type @Int64.Op.3 [concrete]
// CHECK:STDOUT:   %Int64.Op.5bedb3.3: %Int64.Op.type.f90fd6.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.46a: <witness> = custom_witness (%Int64.Op.5bedb3.3), @SubAssignWith.1, @SubAssignWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %SubAssignWith.facet.d85: %SubAssignWith.type.0e5 = facet_value %Int64, (%custom_witness.46a) [concrete]
// CHECK:STDOUT:   %Int64.Op.type.f90fd6.4: type = fn_type @Int64.Op.4 [concrete]
// CHECK:STDOUT:   %Int64.Op.5bedb3.4: %Int64.Op.type.f90fd6.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.c2c: <witness> = custom_witness (%Int64.Op.5bedb3.4), @MulAssignWith.1, @MulAssignWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %MulAssignWith.facet.7a8: %MulAssignWith.type.7c1 = facet_value %Int64, (%custom_witness.c2c) [concrete]
// CHECK:STDOUT:   %Int64.Op.type.f90fd6.5: type = fn_type @Int64.Op.5 [concrete]
// CHECK:STDOUT:   %Int64.Op.5bedb3.5: %Int64.Op.type.f90fd6.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bb9: <witness> = custom_witness (%Int64.Op.5bedb3.5), @DivAssignWith.1, @DivAssignWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %DivAssignWith.facet.94e: %DivAssignWith.type.957 = facet_value %Int64, (%custom_witness.bb9) [concrete]
// CHECK:STDOUT:   %Int64.Op.type.f90fd6.6: type = fn_type @Int64.Op.6 [concrete]
// CHECK:STDOUT:   %Int64.Op.5bedb3.6: %Int64.Op.type.f90fd6.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5bc: <witness> = custom_witness (%Int64.Op.5bedb3.6), @ModAssignWith.1, @ModAssignWith.1(%Int32) [concrete]
// CHECK:STDOUT:   %ModAssignWith.facet.8e8: %ModAssignWith.type.438 = facet_value %Int64, (%custom_witness.5bc) [concrete]
// CHECK:STDOUT:   %Inc.type: type = facet_type <@Inc> [concrete]
// CHECK:STDOUT:   %pattern_type.d5a: type = pattern_type %Inc.type [concrete]
// CHECK:STDOUT:   %T.patt.4f4: %pattern_type.d5a = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.898: %Inc.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.4dd: type = facet_access_type %T.898 [symbolic]
// CHECK:STDOUT:   %pattern_type.3e932f.2: type = pattern_type %T.as_type.4dd [symbolic]
// CHECK:STDOUT:   %x.patt.768: %pattern_type.3e932f.2 = ref_binding_pattern x [symbolic]
// CHECK:STDOUT:   %x.param_patt.f82: %pattern_type.3e932f.2 = var_param_pattern %x.patt.768 [symbolic]
// CHECK:STDOUT:   %Inc.lookup_impl_witness: <witness> = lookup_impl_witness %T.898, @Inc [symbolic]
// CHECK:STDOUT:   %Inc.WithSelf.Op.type.780103.2: type = fn_type @Inc.WithSelf.Op, @Inc.WithSelf(%T.898) [symbolic]
// CHECK:STDOUT:   %.8da: type = fn_type_with_self_type %Inc.WithSelf.Op.type.780103.2, %T.898 [symbolic]
// CHECK:STDOUT:   %impl.elem0.340: %.8da = impl_witness_access %Inc.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.e8a: <specific function> = specific_impl_function %impl.elem0.340, @Inc.WithSelf.Op(%T.898) [symbolic]
// CHECK:STDOUT:   %Dec.type: type = facet_type <@Dec> [concrete]
// CHECK:STDOUT:   %pattern_type.43f: type = pattern_type %Dec.type [concrete]
// CHECK:STDOUT:   %T.patt.22f: %pattern_type.43f = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.1e9: %Dec.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.976: type = facet_access_type %T.1e9 [symbolic]
// CHECK:STDOUT:   %pattern_type.ea8799.2: type = pattern_type %T.as_type.976 [symbolic]
// CHECK:STDOUT:   %x.patt.32c: %pattern_type.ea8799.2 = ref_binding_pattern x [symbolic]
// CHECK:STDOUT:   %x.param_patt.229: %pattern_type.ea8799.2 = var_param_pattern %x.patt.32c [symbolic]
// CHECK:STDOUT:   %Dec.lookup_impl_witness: <witness> = lookup_impl_witness %T.1e9, @Dec [symbolic]
// CHECK:STDOUT:   %Dec.WithSelf.Op.type.df2636.2: type = fn_type @Dec.WithSelf.Op, @Dec.WithSelf(%T.1e9) [symbolic]
// CHECK:STDOUT:   %.741: type = fn_type_with_self_type %Dec.WithSelf.Op.type.df2636.2, %T.1e9 [symbolic]
// CHECK:STDOUT:   %impl.elem0.7c2: %.741 = impl_witness_access %Dec.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.457: <specific function> = specific_impl_function %impl.elem0.7c2, @Dec.WithSelf.Op(%T.1e9) [symbolic]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %facet_type.51f: type = facet_type <@Negate & @Destroy> [concrete]
// CHECK:STDOUT:   %.Self.e83: %facet_type.51f = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.74f: type = rewrite_target %.Self.e83, @Negate, element0 [symbolic_self]
// CHECK:STDOUT:   %facet_type.547: type = facet_type <@Negate & @Destroy where %rewrite.elem0.74f = %Result.as_type> [symbolic]
// CHECK:STDOUT:   %pattern_type.023: type = pattern_type %facet_type.547 [symbolic]
// CHECK:STDOUT:   %T.patt.f47: %pattern_type.023 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.b50: %facet_type.547 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %y.param_patt.5a0: %pattern_type.c94db8.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %y.patt.47b: %pattern_type.c94db8.1 = wrapper_binding_pattern y, %y.param_patt.5a0 [symbolic]
// CHECK:STDOUT:   %T.as_type.a14: type = facet_access_type %T.b50 [symbolic]
// CHECK:STDOUT:   %pattern_type.ee8: type = pattern_type %T.as_type.a14 [symbolic]
// CHECK:STDOUT:   %x.param_patt.333: %pattern_type.ee8 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.e6f: %pattern_type.ee8 = wrapper_binding_pattern x, %x.param_patt.333 [symbolic]
// CHECK:STDOUT:   %Negate.lookup_impl_witness.802: <witness> = lookup_impl_witness %T.b50, @Negate [symbolic]
// CHECK:STDOUT:   %Negate.facet.fe1: %Negate.type = facet_value %T.as_type.a14, (%Negate.lookup_impl_witness.802) [symbolic]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.9b6: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet.fe1) [symbolic]
// CHECK:STDOUT:   %.7fb: type = fn_type_with_self_type %Negate.WithSelf.Op.type.9b6, %Negate.facet.fe1 [symbolic]
// CHECK:STDOUT:   %impl.elem1.1c8: %.7fb = impl_witness_access %Negate.lookup_impl_witness.802, element1 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.00e: <specific function> = specific_impl_function %impl.elem1.1c8, @Negate.WithSelf.Op(%Negate.facet.fe1) [symbolic]
// CHECK:STDOUT:   %Int32.Op.type.8e313d.17: type = fn_type @Int32.Op.17 [concrete]
// CHECK:STDOUT:   %Int32.Op.0edc53.17: %Int32.Op.type.8e313d.17 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.15f: <witness> = custom_witness (%Int32.Op.0edc53.17), @Inc [concrete]
// CHECK:STDOUT:   %Inc.facet.741: %Inc.type = facet_value %Int32, (%custom_witness.15f) [concrete]
// CHECK:STDOUT:   %Int32.Op.type.8e313d.18: type = fn_type @Int32.Op.18 [concrete]
// CHECK:STDOUT:   %Int32.Op.0edc53.18: %Int32.Op.type.8e313d.18 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.021: <witness> = custom_witness (%Int32.Op.0edc53.18), @Dec [concrete]
// CHECK:STDOUT:   %Dec.facet.7c9: %Dec.type = facet_value %Int32, (%custom_witness.021) [concrete]
// CHECK:STDOUT:   %facet_type.7ee: type = facet_type <@Negate & @Destroy where %rewrite.elem0.74f = %Int64> [concrete]
// CHECK:STDOUT:   %Int16.Op.type.61a6b2.17: type = fn_type @Int16.Op.17 [concrete]
// CHECK:STDOUT:   %Int16.Op.a4e48d.17: %Int16.Op.type.61a6b2.17 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.499: <witness> = custom_witness (%Int64, %Int16.Op.a4e48d.17), @Negate [concrete]
// CHECK:STDOUT:   %facet_value.f4d: %facet_type.7ee = facet_value %Int16, (%DestroyImpl.impl_witness.85d, %custom_witness.948, %custom_witness.499) [concrete]
// CHECK:STDOUT:   %pattern_type.110: type = pattern_type %facet_type.7ee [concrete]
// CHECK:STDOUT:   %T.patt.97f: %pattern_type.110 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %facet_type.7b6: type = facet_type <@Negate & @Destroy where %rewrite.elem0.74f = %Int32> [concrete]
// CHECK:STDOUT:   %Int32.Op.type.8e313d.19: type = fn_type @Int32.Op.19 [concrete]
// CHECK:STDOUT:   %Int32.Op.0edc53.19: %Int32.Op.type.8e313d.19 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.eaa: <witness> = custom_witness (%Int32, %Int32.Op.0edc53.19), @Negate [concrete]
// CHECK:STDOUT:   %facet_value.e84: %facet_type.7b6 = facet_value %Int32, (%DestroyImpl.impl_witness.810, %custom_witness.d1a, %custom_witness.eaa) [concrete]
// CHECK:STDOUT:   %pattern_type.5b9: type = pattern_type %facet_type.7b6 [concrete]
// CHECK:STDOUT:   %T.patt.064: %pattern_type.5b9 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %complete_type.aad: <witness> = complete_type_witness %AddWith.type.906 [concrete]
// CHECK:STDOUT:   %AddWith.facet.e58: %AddWith.type.906 = facet_value %i16, (%custom_witness.cba) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.d85: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%Int16, %AddWith.facet.e58) [concrete]
// CHECK:STDOUT:   %.ac3: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.d85, %AddWith.facet.e58 [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.6d6: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.8bb) [concrete]
// CHECK:STDOUT:   %complete_type.191: <witness> = complete_type_witness %SubWith.type.c22 [concrete]
// CHECK:STDOUT:   %SubWith.facet.39f: %SubWith.type.c22 = facet_value %i16, (%custom_witness.354) [concrete]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.5bb7: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(%Int16, %SubWith.facet.39f) [concrete]
// CHECK:STDOUT:   %.d55: type = fn_type_with_self_type %SubWith.WithSelf.Op.type.5bb7, %SubWith.facet.39f [concrete]
// CHECK:STDOUT:   %complete_type.13c: <witness> = complete_type_witness %MulWith.type.eb4 [concrete]
// CHECK:STDOUT:   %MulWith.facet.1af: %MulWith.type.eb4 = facet_value %i16, (%custom_witness.3c3) [concrete]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type.137: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(%Int16, %MulWith.facet.1af) [concrete]
// CHECK:STDOUT:   %.a81: type = fn_type_with_self_type %MulWith.WithSelf.Op.type.137, %MulWith.facet.1af [concrete]
// CHECK:STDOUT:   %complete_type.279: <witness> = complete_type_witness %DivWith.type.074 [concrete]
// CHECK:STDOUT:   %DivWith.facet.1f7: %DivWith.type.074 = facet_value %i16, (%custom_witness.8d0) [concrete]
// CHECK:STDOUT:   %DivWith.WithSelf.Op.type.9a8: type = fn_type @DivWith.WithSelf.Op, @DivWith.WithSelf(%Int16, %DivWith.facet.1f7) [concrete]
// CHECK:STDOUT:   %.ff9: type = fn_type_with_self_type %DivWith.WithSelf.Op.type.9a8, %DivWith.facet.1f7 [concrete]
// CHECK:STDOUT:   %complete_type.8ee: <witness> = complete_type_witness %ModWith.type.631 [concrete]
// CHECK:STDOUT:   %ModWith.facet.7f5: %ModWith.type.631 = facet_value %i16, (%custom_witness.169) [concrete]
// CHECK:STDOUT:   %ModWith.WithSelf.Op.type.495: type = fn_type @ModWith.WithSelf.Op, @ModWith.WithSelf(%Int16, %ModWith.facet.7f5) [concrete]
// CHECK:STDOUT:   %.220: type = fn_type_with_self_type %ModWith.WithSelf.Op.type.495, %ModWith.facet.7f5 [concrete]
// CHECK:STDOUT:   %complete_type.425: <witness> = complete_type_witness %AddWith.type.73c [concrete]
// CHECK:STDOUT:   %AddWith.facet.dd9: %AddWith.type.73c = facet_value %Int16, (%custom_witness.95f) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.eb6: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i16, %AddWith.facet.dd9) [concrete]
// CHECK:STDOUT:   %.11c: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.eb6, %AddWith.facet.dd9 [concrete]
// CHECK:STDOUT:   %complete_type.800: <witness> = complete_type_witness %SubWith.type.6cb [concrete]
// CHECK:STDOUT:   %SubWith.facet.40f: %SubWith.type.6cb = facet_value %Int16, (%custom_witness.422) [concrete]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.01c: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(%i16, %SubWith.facet.40f) [concrete]
// CHECK:STDOUT:   %.90e: type = fn_type_with_self_type %SubWith.WithSelf.Op.type.01c, %SubWith.facet.40f [concrete]
// CHECK:STDOUT:   %complete_type.422: <witness> = complete_type_witness %MulWith.type.d26 [concrete]
// CHECK:STDOUT:   %MulWith.facet.565: %MulWith.type.d26 = facet_value %Int16, (%custom_witness.5b0) [concrete]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type.3a5: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(%i16, %MulWith.facet.565) [concrete]
// CHECK:STDOUT:   %.36d: type = fn_type_with_self_type %MulWith.WithSelf.Op.type.3a5, %MulWith.facet.565 [concrete]
// CHECK:STDOUT:   %complete_type.5f6: <witness> = complete_type_witness %DivWith.type.b4a [concrete]
// CHECK:STDOUT:   %DivWith.facet.dd2: %DivWith.type.b4a = facet_value %Int16, (%custom_witness.c05) [concrete]
// CHECK:STDOUT:   %DivWith.WithSelf.Op.type.124: type = fn_type @DivWith.WithSelf.Op, @DivWith.WithSelf(%i16, %DivWith.facet.dd2) [concrete]
// CHECK:STDOUT:   %.72e: type = fn_type_with_self_type %DivWith.WithSelf.Op.type.124, %DivWith.facet.dd2 [concrete]
// CHECK:STDOUT:   %complete_type.b25: <witness> = complete_type_witness %ModWith.type.d61 [concrete]
// CHECK:STDOUT:   %ModWith.facet.a6a: %ModWith.type.d61 = facet_value %Int16, (%custom_witness.a41) [concrete]
// CHECK:STDOUT:   %ModWith.WithSelf.Op.type.c64: type = fn_type @ModWith.WithSelf.Op, @ModWith.WithSelf(%i16, %ModWith.facet.a6a) [concrete]
// CHECK:STDOUT:   %.e8c: type = fn_type_with_self_type %ModWith.WithSelf.Op.type.c64, %ModWith.facet.a6a [concrete]
// CHECK:STDOUT:   %complete_type.c70: <witness> = complete_type_witness %AddWith.type.e0b [concrete]
// CHECK:STDOUT:   %AddWith.facet.234: %AddWith.type.e0b = facet_value %Int16, (%custom_witness.b17) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.9d1: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%Int32, %AddWith.facet.234) [concrete]
// CHECK:STDOUT:   %.0e8: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.9d1, %AddWith.facet.234 [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.5df: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.2c6) [concrete]
// CHECK:STDOUT:   %complete_type.d79: <witness> = complete_type_witness %SubWith.type.090 [concrete]
// CHECK:STDOUT:   %SubWith.facet.8a5: %SubWith.type.090 = facet_value %Int16, (%custom_witness.3908) [concrete]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.fa6: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(%Int32, %SubWith.facet.8a5) [concrete]
// CHECK:STDOUT:   %.1e6: type = fn_type_with_self_type %SubWith.WithSelf.Op.type.fa6, %SubWith.facet.8a5 [concrete]
// CHECK:STDOUT:   %complete_type.7e8: <witness> = complete_type_witness %MulWith.type.930 [concrete]
// CHECK:STDOUT:   %MulWith.facet.9b2: %MulWith.type.930 = facet_value %Int16, (%custom_witness.fa7) [concrete]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type.cd7: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(%Int32, %MulWith.facet.9b2) [concrete]
// CHECK:STDOUT:   %.f4c: type = fn_type_with_self_type %MulWith.WithSelf.Op.type.cd7, %MulWith.facet.9b2 [concrete]
// CHECK:STDOUT:   %complete_type.3d5: <witness> = complete_type_witness %DivWith.type.937 [concrete]
// CHECK:STDOUT:   %DivWith.facet.b44: %DivWith.type.937 = facet_value %Int16, (%custom_witness.579) [concrete]
// CHECK:STDOUT:   %DivWith.WithSelf.Op.type.767: type = fn_type @DivWith.WithSelf.Op, @DivWith.WithSelf(%Int32, %DivWith.facet.b44) [concrete]
// CHECK:STDOUT:   %.42f: type = fn_type_with_self_type %DivWith.WithSelf.Op.type.767, %DivWith.facet.b44 [concrete]
// CHECK:STDOUT:   %complete_type.ab7: <witness> = complete_type_witness %ModWith.type.a4b [concrete]
// CHECK:STDOUT:   %ModWith.facet.3b3: %ModWith.type.a4b = facet_value %Int16, (%custom_witness.503) [concrete]
// CHECK:STDOUT:   %ModWith.WithSelf.Op.type.b97: type = fn_type @ModWith.WithSelf.Op, @ModWith.WithSelf(%Int32, %ModWith.facet.3b3) [concrete]
// CHECK:STDOUT:   %.e72: type = fn_type_with_self_type %ModWith.WithSelf.Op.type.b97, %ModWith.facet.3b3 [concrete]
// CHECK:STDOUT:   %AddWith.facet.218: %AddWith.type.906 = facet_value %Int32, (%custom_witness.864) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.120: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%Int16, %AddWith.facet.218) [concrete]
// CHECK:STDOUT:   %.c8e: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.120, %AddWith.facet.218 [concrete]
// CHECK:STDOUT:   %SubWith.facet.4be: %SubWith.type.c22 = facet_value %Int32, (%custom_witness.f10) [concrete]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.e2d: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(%Int16, %SubWith.facet.4be) [concrete]
// CHECK:STDOUT:   %.251: type = fn_type_with_self_type %SubWith.WithSelf.Op.type.e2d, %SubWith.facet.4be [concrete]
// CHECK:STDOUT:   %MulWith.facet.d1b: %MulWith.type.eb4 = facet_value %Int32, (%custom_witness.5f8) [concrete]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type.40c: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(%Int16, %MulWith.facet.d1b) [concrete]
// CHECK:STDOUT:   %.8ba: type = fn_type_with_self_type %MulWith.WithSelf.Op.type.40c, %MulWith.facet.d1b [concrete]
// CHECK:STDOUT:   %DivWith.facet.453: %DivWith.type.074 = facet_value %Int32, (%custom_witness.8a2) [concrete]
// CHECK:STDOUT:   %DivWith.WithSelf.Op.type.c9c: type = fn_type @DivWith.WithSelf.Op, @DivWith.WithSelf(%Int16, %DivWith.facet.453) [concrete]
// CHECK:STDOUT:   %.6b3: type = fn_type_with_self_type %DivWith.WithSelf.Op.type.c9c, %DivWith.facet.453 [concrete]
// CHECK:STDOUT:   %ModWith.facet.353: %ModWith.type.631 = facet_value %Int32, (%custom_witness.841) [concrete]
// CHECK:STDOUT:   %ModWith.WithSelf.Op.type.55c: type = fn_type @ModWith.WithSelf.Op, @ModWith.WithSelf(%Int16, %ModWith.facet.353) [concrete]
// CHECK:STDOUT:   %.e7e: type = fn_type_with_self_type %ModWith.WithSelf.Op.type.55c, %ModWith.facet.353 [concrete]
// CHECK:STDOUT:   %AddWith.facet.21a: %AddWith.type.e0b = facet_value %Int32, (%custom_witness.d6b) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.e87: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%Int32, %AddWith.facet.21a) [concrete]
// CHECK:STDOUT:   %.a49: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.e87, %AddWith.facet.21a [concrete]
// CHECK:STDOUT:   %SubWith.facet.436: %SubWith.type.090 = facet_value %Int32, (%custom_witness.fc10) [concrete]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.7d2: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(%Int32, %SubWith.facet.436) [concrete]
// CHECK:STDOUT:   %.a53: type = fn_type_with_self_type %SubWith.WithSelf.Op.type.7d2, %SubWith.facet.436 [concrete]
// CHECK:STDOUT:   %MulWith.facet.c4c: %MulWith.type.930 = facet_value %Int32, (%custom_witness.f6e) [concrete]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type.7b4: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(%Int32, %MulWith.facet.c4c) [concrete]
// CHECK:STDOUT:   %.f34: type = fn_type_with_self_type %MulWith.WithSelf.Op.type.7b4, %MulWith.facet.c4c [concrete]
// CHECK:STDOUT:   %DivWith.facet.3d8: %DivWith.type.937 = facet_value %Int32, (%custom_witness.4db) [concrete]
// CHECK:STDOUT:   %DivWith.WithSelf.Op.type.c47: type = fn_type @DivWith.WithSelf.Op, @DivWith.WithSelf(%Int32, %DivWith.facet.3d8) [concrete]
// CHECK:STDOUT:   %.117: type = fn_type_with_self_type %DivWith.WithSelf.Op.type.c47, %DivWith.facet.3d8 [concrete]
// CHECK:STDOUT:   %ModWith.facet.9bcd: %ModWith.type.a4b = facet_value %Int32, (%custom_witness.6aa) [concrete]
// CHECK:STDOUT:   %ModWith.WithSelf.Op.type.a63: type = fn_type @ModWith.WithSelf.Op, @ModWith.WithSelf(%Int32, %ModWith.facet.9bcd) [concrete]
// CHECK:STDOUT:   %.0b1: type = fn_type_with_self_type %ModWith.WithSelf.Op.type.a63, %ModWith.facet.9bcd [concrete]
// CHECK:STDOUT:   %complete_type.189: <witness> = complete_type_witness %AddWith.type.9fa [concrete]
// CHECK:STDOUT:   %AddWith.facet.602: %AddWith.type.9fa = facet_value %Int32, (%custom_witness.f2f) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.872: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%Int64, %AddWith.facet.602) [concrete]
// CHECK:STDOUT:   %.928: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.872, %AddWith.facet.602 [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.681: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.f79) [concrete]
// CHECK:STDOUT:   %complete_type.623: <witness> = complete_type_witness %SubWith.type.e30 [concrete]
// CHECK:STDOUT:   %SubWith.facet.e4c: %SubWith.type.e30 = facet_value %Int32, (%custom_witness.276) [concrete]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.f82: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(%Int64, %SubWith.facet.e4c) [concrete]
// CHECK:STDOUT:   %.c6e: type = fn_type_with_self_type %SubWith.WithSelf.Op.type.f82, %SubWith.facet.e4c [concrete]
// CHECK:STDOUT:   %complete_type.34f: <witness> = complete_type_witness %MulWith.type.e82 [concrete]
// CHECK:STDOUT:   %MulWith.facet.8c1: %MulWith.type.e82 = facet_value %Int32, (%custom_witness.8e4) [concrete]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type.ccf: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(%Int64, %MulWith.facet.8c1) [concrete]
// CHECK:STDOUT:   %.1f5: type = fn_type_with_self_type %MulWith.WithSelf.Op.type.ccf, %MulWith.facet.8c1 [concrete]
// CHECK:STDOUT:   %complete_type.ee8: <witness> = complete_type_witness %DivWith.type.908 [concrete]
// CHECK:STDOUT:   %DivWith.facet.99c: %DivWith.type.908 = facet_value %Int32, (%custom_witness.099) [concrete]
// CHECK:STDOUT:   %DivWith.WithSelf.Op.type.993: type = fn_type @DivWith.WithSelf.Op, @DivWith.WithSelf(%Int64, %DivWith.facet.99c) [concrete]
// CHECK:STDOUT:   %.9d6: type = fn_type_with_self_type %DivWith.WithSelf.Op.type.993, %DivWith.facet.99c [concrete]
// CHECK:STDOUT:   %complete_type.0a2: <witness> = complete_type_witness %ModWith.type.86c [concrete]
// CHECK:STDOUT:   %ModWith.facet.67e: %ModWith.type.86c = facet_value %Int32, (%custom_witness.129) [concrete]
// CHECK:STDOUT:   %ModWith.WithSelf.Op.type.052: type = fn_type @ModWith.WithSelf.Op, @ModWith.WithSelf(%Int64, %ModWith.facet.67e) [concrete]
// CHECK:STDOUT:   %.d75: type = fn_type_with_self_type %ModWith.WithSelf.Op.type.052, %ModWith.facet.67e [concrete]
// CHECK:STDOUT:   %AddWith.facet.955: %AddWith.type.e0b = facet_value %Int64, (%custom_witness.16b) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.0e1: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%Int32, %AddWith.facet.955) [concrete]
// CHECK:STDOUT:   %.8a5: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.0e1, %AddWith.facet.955 [concrete]
// CHECK:STDOUT:   %SubWith.facet.567: %SubWith.type.090 = facet_value %Int64, (%custom_witness.21a) [concrete]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.7fd: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(%Int32, %SubWith.facet.567) [concrete]
// CHECK:STDOUT:   %.7b6: type = fn_type_with_self_type %SubWith.WithSelf.Op.type.7fd, %SubWith.facet.567 [concrete]
// CHECK:STDOUT:   %MulWith.facet.c2a: %MulWith.type.930 = facet_value %Int64, (%custom_witness.798) [concrete]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type.c3e: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(%Int32, %MulWith.facet.c2a) [concrete]
// CHECK:STDOUT:   %.934: type = fn_type_with_self_type %MulWith.WithSelf.Op.type.c3e, %MulWith.facet.c2a [concrete]
// CHECK:STDOUT:   %DivWith.facet.197: %DivWith.type.937 = facet_value %Int64, (%custom_witness.37f) [concrete]
// CHECK:STDOUT:   %DivWith.WithSelf.Op.type.cf9: type = fn_type @DivWith.WithSelf.Op, @DivWith.WithSelf(%Int32, %DivWith.facet.197) [concrete]
// CHECK:STDOUT:   %.ada: type = fn_type_with_self_type %DivWith.WithSelf.Op.type.cf9, %DivWith.facet.197 [concrete]
// CHECK:STDOUT:   %ModWith.facet.69f: %ModWith.type.a4b = facet_value %Int64, (%custom_witness.981) [concrete]
// CHECK:STDOUT:   %ModWith.WithSelf.Op.type.2b8: type = fn_type @ModWith.WithSelf.Op, @ModWith.WithSelf(%Int32, %ModWith.facet.69f) [concrete]
// CHECK:STDOUT:   %.2ea: type = fn_type_with_self_type %ModWith.WithSelf.Op.type.2b8, %ModWith.facet.69f [concrete]
// CHECK:STDOUT:   %complete_type.76c: <witness> = complete_type_witness %AddAssignWith.type.8d8 [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.dcb: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%i16, %AddAssignWith.facet.929) [concrete]
// CHECK:STDOUT:   %.fe5: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.dcb, %AddAssignWith.facet.929 [concrete]
// CHECK:STDOUT:   %complete_type.7e2: <witness> = complete_type_witness %SubAssignWith.type.3b5 [concrete]
// CHECK:STDOUT:   %SubAssignWith.WithSelf.Op.type.7df: type = fn_type @SubAssignWith.WithSelf.Op, @SubAssignWith.WithSelf(%i16, %SubAssignWith.facet.5e8) [concrete]
// CHECK:STDOUT:   %.638: type = fn_type_with_self_type %SubAssignWith.WithSelf.Op.type.7df, %SubAssignWith.facet.5e8 [concrete]
// CHECK:STDOUT:   %complete_type.0a3: <witness> = complete_type_witness %MulAssignWith.type.1b7 [concrete]
// CHECK:STDOUT:   %MulAssignWith.WithSelf.Op.type.d67: type = fn_type @MulAssignWith.WithSelf.Op, @MulAssignWith.WithSelf(%i16, %MulAssignWith.facet.4e0) [concrete]
// CHECK:STDOUT:   %.302: type = fn_type_with_self_type %MulAssignWith.WithSelf.Op.type.d67, %MulAssignWith.facet.4e0 [concrete]
// CHECK:STDOUT:   %complete_type.5a4: <witness> = complete_type_witness %DivAssignWith.type.a66 [concrete]
// CHECK:STDOUT:   %DivAssignWith.WithSelf.Op.type.699: type = fn_type @DivAssignWith.WithSelf.Op, @DivAssignWith.WithSelf(%i16, %DivAssignWith.facet.7a1) [concrete]
// CHECK:STDOUT:   %.14a: type = fn_type_with_self_type %DivAssignWith.WithSelf.Op.type.699, %DivAssignWith.facet.7a1 [concrete]
// CHECK:STDOUT:   %complete_type.94e: <witness> = complete_type_witness %ModAssignWith.type.f16 [concrete]
// CHECK:STDOUT:   %ModAssignWith.WithSelf.Op.type.01a: type = fn_type @ModAssignWith.WithSelf.Op, @ModAssignWith.WithSelf(%i16, %ModAssignWith.facet.1ea) [concrete]
// CHECK:STDOUT:   %.6a1: type = fn_type_with_self_type %ModAssignWith.WithSelf.Op.type.01a, %ModAssignWith.facet.1ea [concrete]
// CHECK:STDOUT:   %complete_type.82f: <witness> = complete_type_witness %AddAssignWith.type.1d0 [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.b61: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%Int32, %AddAssignWith.facet.8c3) [concrete]
// CHECK:STDOUT:   %.9e0: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.b61, %AddAssignWith.facet.8c3 [concrete]
// CHECK:STDOUT:   %complete_type.15a: <witness> = complete_type_witness %SubAssignWith.type.0e5 [concrete]
// CHECK:STDOUT:   %SubAssignWith.WithSelf.Op.type.7d5: type = fn_type @SubAssignWith.WithSelf.Op, @SubAssignWith.WithSelf(%Int32, %SubAssignWith.facet.378) [concrete]
// CHECK:STDOUT:   %.4b3: type = fn_type_with_self_type %SubAssignWith.WithSelf.Op.type.7d5, %SubAssignWith.facet.378 [concrete]
// CHECK:STDOUT:   %complete_type.619: <witness> = complete_type_witness %MulAssignWith.type.7c1 [concrete]
// CHECK:STDOUT:   %MulAssignWith.WithSelf.Op.type.6c8: type = fn_type @MulAssignWith.WithSelf.Op, @MulAssignWith.WithSelf(%Int32, %MulAssignWith.facet.831) [concrete]
// CHECK:STDOUT:   %.481e: type = fn_type_with_self_type %MulAssignWith.WithSelf.Op.type.6c8, %MulAssignWith.facet.831 [concrete]
// CHECK:STDOUT:   %complete_type.595: <witness> = complete_type_witness %DivAssignWith.type.957 [concrete]
// CHECK:STDOUT:   %DivAssignWith.WithSelf.Op.type.2e9: type = fn_type @DivAssignWith.WithSelf.Op, @DivAssignWith.WithSelf(%Int32, %DivAssignWith.facet.b50) [concrete]
// CHECK:STDOUT:   %.902: type = fn_type_with_self_type %DivAssignWith.WithSelf.Op.type.2e9, %DivAssignWith.facet.b50 [concrete]
// CHECK:STDOUT:   %complete_type.c02: <witness> = complete_type_witness %ModAssignWith.type.438 [concrete]
// CHECK:STDOUT:   %ModAssignWith.WithSelf.Op.type.76e: type = fn_type @ModAssignWith.WithSelf.Op, @ModAssignWith.WithSelf(%Int32, %ModAssignWith.facet.100) [concrete]
// CHECK:STDOUT:   %.54d: type = fn_type_with_self_type %ModAssignWith.WithSelf.Op.type.76e, %ModAssignWith.facet.100 [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.585: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%Int32, %AddAssignWith.facet.263) [concrete]
// CHECK:STDOUT:   %.385: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.585, %AddAssignWith.facet.263 [concrete]
// CHECK:STDOUT:   %SubAssignWith.WithSelf.Op.type.70b: type = fn_type @SubAssignWith.WithSelf.Op, @SubAssignWith.WithSelf(%Int32, %SubAssignWith.facet.d85) [concrete]
// CHECK:STDOUT:   %.acb: type = fn_type_with_self_type %SubAssignWith.WithSelf.Op.type.70b, %SubAssignWith.facet.d85 [concrete]
// CHECK:STDOUT:   %MulAssignWith.WithSelf.Op.type.52b: type = fn_type @MulAssignWith.WithSelf.Op, @MulAssignWith.WithSelf(%Int32, %MulAssignWith.facet.7a8) [concrete]
// CHECK:STDOUT:   %.765: type = fn_type_with_self_type %MulAssignWith.WithSelf.Op.type.52b, %MulAssignWith.facet.7a8 [concrete]
// CHECK:STDOUT:   %DivAssignWith.WithSelf.Op.type.c21: type = fn_type @DivAssignWith.WithSelf.Op, @DivAssignWith.WithSelf(%Int32, %DivAssignWith.facet.94e) [concrete]
// CHECK:STDOUT:   %.4a8: type = fn_type_with_self_type %DivAssignWith.WithSelf.Op.type.c21, %DivAssignWith.facet.94e [concrete]
// CHECK:STDOUT:   %ModAssignWith.WithSelf.Op.type.702: type = fn_type @ModAssignWith.WithSelf.Op, @ModAssignWith.WithSelf(%Int32, %ModAssignWith.facet.8e8) [concrete]
// CHECK:STDOUT:   %.ff6: type = fn_type_with_self_type %ModAssignWith.WithSelf.Op.type.702, %ModAssignWith.facet.8e8 [concrete]
// CHECK:STDOUT:   %Inc.WithSelf.Op.type.b11: type = fn_type @Inc.WithSelf.Op, @Inc.WithSelf(%Inc.facet.741) [concrete]
// CHECK:STDOUT:   %.7d4: type = fn_type_with_self_type %Inc.WithSelf.Op.type.b11, %Inc.facet.741 [concrete]
// CHECK:STDOUT:   %Dec.WithSelf.Op.type.c96: type = fn_type @Dec.WithSelf.Op, @Dec.WithSelf(%Dec.facet.7c9) [concrete]
// CHECK:STDOUT:   %.ac7: type = fn_type_with_self_type %Dec.WithSelf.Op.type.c96, %Dec.facet.7c9 [concrete]
// CHECK:STDOUT:   %Negate.facet.208: %Negate.type = facet_value %Int16, (%custom_witness.499) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.3bc: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet.208) [concrete]
// CHECK:STDOUT:   %.ce9: type = fn_type_with_self_type %Negate.WithSelf.Op.type.3bc, %Negate.facet.208 [concrete]
// CHECK:STDOUT:   %Negate.facet.d74: %Negate.type = facet_value %Int32, (%custom_witness.eaa) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.916: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet.d74) [concrete]
// CHECK:STDOUT:   %.f75: type = fn_type_with_self_type %Negate.WithSelf.Op.type.916, %Negate.facet.d74 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.380: @AddWith.WithSelf.%AddWith.assoc_type (%AddWith.assoc_type.ee893a.1) = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [symbolic = @AddWith.WithSelf.%assoc1 (constants.%assoc1.247cba.1)]
// CHECK:STDOUT:   %Core.Result.7c1: type = import_ref Core//prelude/operators/arithmetic, Result, loaded [concrete = %Result.865]
// CHECK:STDOUT:   %Core.Op.e04: @AddWith.WithSelf.%AddWith.WithSelf.Op.type (%AddWith.WithSelf.Op.type.ce5) = import_ref Core//prelude/operators/arithmetic, Op, loaded [symbolic = @AddWith.WithSelf.%AddWith.WithSelf.Op (constants.%AddWith.WithSelf.Op.675)]
// CHECK:STDOUT:   %Result.865: type = assoc_const_decl @Result.1 [concrete] {}
// CHECK:STDOUT:   %Core.import_ref.163: @SubWith.WithSelf.%SubWith.assoc_type (%SubWith.assoc_type.dcd231.1) = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [symbolic = @SubWith.WithSelf.%assoc1 (constants.%assoc1.d5c412.1)]
// CHECK:STDOUT:   %Core.Result.a0a: type = import_ref Core//prelude/operators/arithmetic, Result, loaded [concrete = %Result.991]
// CHECK:STDOUT:   %Core.Op.3f2: @SubWith.WithSelf.%SubWith.WithSelf.Op.type (%SubWith.WithSelf.Op.type.556) = import_ref Core//prelude/operators/arithmetic, Op, loaded [symbolic = @SubWith.WithSelf.%SubWith.WithSelf.Op (constants.%SubWith.WithSelf.Op.394)]
// CHECK:STDOUT:   %Result.991: type = assoc_const_decl @Result.2 [concrete] {}
// CHECK:STDOUT:   %Core.import_ref.c60: @MulWith.WithSelf.%MulWith.assoc_type (%MulWith.assoc_type.45815a.1) = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [symbolic = @MulWith.WithSelf.%assoc1 (constants.%assoc1.968904.1)]
// CHECK:STDOUT:   %Core.Result.d1c: type = import_ref Core//prelude/operators/arithmetic, Result, loaded [concrete = %Result.c61]
// CHECK:STDOUT:   %Core.Op.e6a: @MulWith.WithSelf.%MulWith.WithSelf.Op.type (%MulWith.WithSelf.Op.type.8b9) = import_ref Core//prelude/operators/arithmetic, Op, loaded [symbolic = @MulWith.WithSelf.%MulWith.WithSelf.Op (constants.%MulWith.WithSelf.Op.55a)]
// CHECK:STDOUT:   %Result.c61: type = assoc_const_decl @Result.3 [concrete] {}
// CHECK:STDOUT:   %Core.import_ref.2d6: @DivWith.WithSelf.%DivWith.assoc_type (%DivWith.assoc_type.7caae7.1) = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [symbolic = @DivWith.WithSelf.%assoc1 (constants.%assoc1.6d81ac.1)]
// CHECK:STDOUT:   %Core.Result.2d0: type = import_ref Core//prelude/operators/arithmetic, Result, loaded [concrete = %Result.a57]
// CHECK:STDOUT:   %Core.Op.baf: @DivWith.WithSelf.%DivWith.WithSelf.Op.type (%DivWith.WithSelf.Op.type.224) = import_ref Core//prelude/operators/arithmetic, Op, loaded [symbolic = @DivWith.WithSelf.%DivWith.WithSelf.Op (constants.%DivWith.WithSelf.Op.a80)]
// CHECK:STDOUT:   %Result.a57: type = assoc_const_decl @Result.4 [concrete] {}
// CHECK:STDOUT:   %Core.import_ref.6c2: @ModWith.WithSelf.%ModWith.assoc_type (%ModWith.assoc_type.144823.1) = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [symbolic = @ModWith.WithSelf.%assoc1 (constants.%assoc1.24c47c.1)]
// CHECK:STDOUT:   %Core.Result.65b: type = import_ref Core//prelude/operators/arithmetic, Result, loaded [concrete = %Result.957]
// CHECK:STDOUT:   %Core.Op.e92: @ModWith.WithSelf.%ModWith.WithSelf.Op.type (%ModWith.WithSelf.Op.type.34a) = import_ref Core//prelude/operators/arithmetic, Op, loaded [symbolic = @ModWith.WithSelf.%ModWith.WithSelf.Op (constants.%ModWith.WithSelf.Op.391)]
// CHECK:STDOUT:   %Result.957: type = assoc_const_decl @Result.5 [concrete] {}
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.492: @AddAssignWith.WithSelf.%AddAssignWith.assoc_type (%AddAssignWith.assoc_type.69852a.1) = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [symbolic = @AddAssignWith.WithSelf.%assoc0 (constants.%assoc0.530b8a.1)]
// CHECK:STDOUT:   %Core.Op.061: @AddAssignWith.WithSelf.%AddAssignWith.WithSelf.Op.type (%AddAssignWith.WithSelf.Op.type.48bd1d.1) = import_ref Core//prelude/operators/arithmetic, Op, loaded [symbolic = @AddAssignWith.WithSelf.%AddAssignWith.WithSelf.Op (constants.%AddAssignWith.WithSelf.Op.02cecb.1)]
// CHECK:STDOUT:   %Core.import_ref.fd1: @SubAssignWith.WithSelf.%SubAssignWith.assoc_type (%SubAssignWith.assoc_type.d9590c.1) = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [symbolic = @SubAssignWith.WithSelf.%assoc0 (constants.%assoc0.edf2a0.1)]
// CHECK:STDOUT:   %Core.Op.0cb: @SubAssignWith.WithSelf.%SubAssignWith.WithSelf.Op.type (%SubAssignWith.WithSelf.Op.type.7185e5.1) = import_ref Core//prelude/operators/arithmetic, Op, loaded [symbolic = @SubAssignWith.WithSelf.%SubAssignWith.WithSelf.Op (constants.%SubAssignWith.WithSelf.Op.47ebc6.1)]
// CHECK:STDOUT:   %Core.import_ref.62d: @MulAssignWith.WithSelf.%MulAssignWith.assoc_type (%MulAssignWith.assoc_type.28baa9.1) = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [symbolic = @MulAssignWith.WithSelf.%assoc0 (constants.%assoc0.59eb2d.1)]
// CHECK:STDOUT:   %Core.Op.566: @MulAssignWith.WithSelf.%MulAssignWith.WithSelf.Op.type (%MulAssignWith.WithSelf.Op.type.11b7d8.1) = import_ref Core//prelude/operators/arithmetic, Op, loaded [symbolic = @MulAssignWith.WithSelf.%MulAssignWith.WithSelf.Op (constants.%MulAssignWith.WithSelf.Op.aae891.1)]
// CHECK:STDOUT:   %Core.import_ref.d6f: @DivAssignWith.WithSelf.%DivAssignWith.assoc_type (%DivAssignWith.assoc_type.046848.1) = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [symbolic = @DivAssignWith.WithSelf.%assoc0 (constants.%assoc0.f91ec2.1)]
// CHECK:STDOUT:   %Core.Op.a5c: @DivAssignWith.WithSelf.%DivAssignWith.WithSelf.Op.type (%DivAssignWith.WithSelf.Op.type.2ea875.1) = import_ref Core//prelude/operators/arithmetic, Op, loaded [symbolic = @DivAssignWith.WithSelf.%DivAssignWith.WithSelf.Op (constants.%DivAssignWith.WithSelf.Op.7ddcfe.1)]
// CHECK:STDOUT:   %Core.import_ref.b52: @ModAssignWith.WithSelf.%ModAssignWith.assoc_type (%ModAssignWith.assoc_type.fb4270.1) = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [symbolic = @ModAssignWith.WithSelf.%assoc0 (constants.%assoc0.8e7e77.1)]
// CHECK:STDOUT:   %Core.Op.2d9: @ModAssignWith.WithSelf.%ModAssignWith.WithSelf.Op.type (%ModAssignWith.WithSelf.Op.type.95d8b1.1) = import_ref Core//prelude/operators/arithmetic, Op, loaded [symbolic = @ModAssignWith.WithSelf.%ModAssignWith.WithSelf.Op (constants.%ModAssignWith.WithSelf.Op.61cd21.1)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AddWith.loc124(%Result.loc121_9.2: %Destroy.type, %U.loc122_4.2: %Destroy.type, %T.loc123_4.2: @AddWith.loc124.%facet_type.loc123_37 (%facet_type.e61)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc126: <witness> = require_complete_type %AddWith.type.loc123_35.1 [symbolic = %require_complete.loc126 (constants.%require_complete.209)]
// CHECK:STDOUT:   %assoc1: @AddWith.loc124.%AddWith.assoc_type (%AddWith.assoc_type.b8c) = assoc_entity element1, imports.%Core.Op.e04 [symbolic = %assoc1 (constants.%assoc1.f96)]
// CHECK:STDOUT:   %AddWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc123_4.1, @AddWith.1, @AddWith.1(%U.as_type.loc123_35.1) [symbolic = %AddWith.lookup_impl_witness (constants.%AddWith.lookup_impl_witness.d92)]
// CHECK:STDOUT:   %AddWith.facet: @AddWith.loc124.%AddWith.type.loc123_35.1 (%AddWith.type.e05) = facet_value %T.as_type.loc124_29.1, (%AddWith.lookup_impl_witness) [symbolic = %AddWith.facet (constants.%AddWith.facet.837)]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%U.as_type.loc123_35.1, %AddWith.facet) [symbolic = %AddWith.WithSelf.Op.type (constants.%AddWith.WithSelf.Op.type.2ac)]
// CHECK:STDOUT:   %.loc126_5.6: type = fn_type_with_self_type %AddWith.WithSelf.Op.type, %AddWith.facet [symbolic = %.loc126_5.6 (constants.%.b38)]
// CHECK:STDOUT:   %impl.elem1.loc126_5.2: @AddWith.loc124.%.loc126_5.6 (%.b38) = impl_witness_access %AddWith.lookup_impl_witness, element1 [symbolic = %impl.elem1.loc126_5.2 (constants.%impl.elem1.3aa)]
// CHECK:STDOUT:   %specific_impl_fn.loc126_5.2: <specific function> = specific_impl_function %impl.elem1.loc126_5.2, @AddWith.WithSelf.Op(%U.as_type.loc123_35.1, %AddWith.facet) [symbolic = %specific_impl_fn.loc126_5.2 (constants.%specific_impl_fn.69b)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%result.param: @AddWith.loc124.%Result.as_type.loc123_53.1 (%Result.as_type), %x.param: @AddWith.loc124.%T.as_type.loc124_29.1 (%T.as_type.846), %y.param: @AddWith.loc124.%U.as_type.loc123_35.1 (%U.as_type.6dc)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: @AddWith.loc124.%T.as_type.loc124_29.1 (%T.as_type.846) = name_ref x, %x
// CHECK:STDOUT:     %y.ref: @AddWith.loc124.%U.as_type.loc123_35.1 (%U.as_type.6dc) = name_ref y, %y
// CHECK:STDOUT:     %AddWith.type.loc126: type = facet_type <@AddWith.1, @AddWith.1(constants.%U.as_type.6dc)> [symbolic = %AddWith.type.loc123_35.1 (constants.%AddWith.type.e05)]
// CHECK:STDOUT:     %.loc126_5.1: @AddWith.loc124.%AddWith.assoc_type (%AddWith.assoc_type.b8c) = specific_constant imports.%Core.import_ref.380, @AddWith.WithSelf(constants.%U.as_type.6dc, constants.%Self.fa2aec.1) [symbolic = %assoc1 (constants.%assoc1.f96)]
// CHECK:STDOUT:     %Op.ref: @AddWith.loc124.%AddWith.assoc_type (%AddWith.assoc_type.b8c) = name_ref Op, %.loc126_5.1 [symbolic = %assoc1 (constants.%assoc1.f96)]
// CHECK:STDOUT:     %impl.elem1.loc126_5.1: @AddWith.loc124.%.loc126_5.6 (%.b38) = impl_witness_access constants.%AddWith.lookup_impl_witness.d92, element1 [symbolic = %impl.elem1.loc126_5.2 (constants.%impl.elem1.3aa)]
// CHECK:STDOUT:     %bound_method.loc126_5.1: <bound method> = bound_method %x.ref, %impl.elem1.loc126_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc126_5.1: <specific function> = specific_impl_function %impl.elem1.loc126_5.1, @AddWith.WithSelf.Op(constants.%U.as_type.6dc, constants.%AddWith.facet.837) [symbolic = %specific_impl_fn.loc126_5.2 (constants.%specific_impl_fn.69b)]
// CHECK:STDOUT:     %bound_method.loc126_5.2: <bound method> = bound_method %x.ref, %specific_impl_fn.loc126_5.1
// CHECK:STDOUT:     %.loc126_5.2: ref @AddWith.loc124.%Result.as_type.loc123_53.1 (%Result.as_type) = temporary_storage
// CHECK:STDOUT:     %AddWith.WithSelf.Op.call: init @AddWith.loc124.%Result.as_type.loc123_53.1 (%Result.as_type) to %.loc126_5.2 = call %bound_method.loc126_5.2(%x.ref, %y.ref)
// CHECK:STDOUT:     %.loc126_5.3: ref @AddWith.loc124.%Result.as_type.loc123_53.1 (%Result.as_type) = temporary %.loc126_5.2, %AddWith.WithSelf.Op.call
// CHECK:STDOUT:     %.loc126_5.4: %Destroy.type = converted constants.%Result.as_type, constants.%Result [symbolic = %Result.loc121_9.1 (constants.%Result)]
// CHECK:STDOUT:     %.loc126_5.5: %Destroy.type = converted constants.%Result.as_type, constants.%Result [symbolic = %Result.loc121_9.1 (constants.%Result)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc126_5.3)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @SubWith.loc135(%Result.loc132_9.2: %Destroy.type, %U.loc133_4.2: %Destroy.type, %T.loc134_4.2: @SubWith.loc135.%facet_type.loc134_37 (%facet_type.d23)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc137: <witness> = require_complete_type %SubWith.type.loc134_35.1 [symbolic = %require_complete.loc137 (constants.%require_complete.5a3)]
// CHECK:STDOUT:   %assoc1: @SubWith.loc135.%SubWith.assoc_type (%SubWith.assoc_type.6ee) = assoc_entity element1, imports.%Core.Op.3f2 [symbolic = %assoc1 (constants.%assoc1.fc6)]
// CHECK:STDOUT:   %SubWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc134_4.1, @SubWith.1, @SubWith.1(%U.as_type.loc134_35.1) [symbolic = %SubWith.lookup_impl_witness (constants.%SubWith.lookup_impl_witness.7da)]
// CHECK:STDOUT:   %SubWith.facet: @SubWith.loc135.%SubWith.type.loc134_35.1 (%SubWith.type.4d0) = facet_value %T.as_type.loc135_29.1, (%SubWith.lookup_impl_witness) [symbolic = %SubWith.facet (constants.%SubWith.facet.b15)]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(%U.as_type.loc134_35.1, %SubWith.facet) [symbolic = %SubWith.WithSelf.Op.type (constants.%SubWith.WithSelf.Op.type.452)]
// CHECK:STDOUT:   %.loc137_5.6: type = fn_type_with_self_type %SubWith.WithSelf.Op.type, %SubWith.facet [symbolic = %.loc137_5.6 (constants.%.3c8)]
// CHECK:STDOUT:   %impl.elem1.loc137_5.2: @SubWith.loc135.%.loc137_5.6 (%.3c8) = impl_witness_access %SubWith.lookup_impl_witness, element1 [symbolic = %impl.elem1.loc137_5.2 (constants.%impl.elem1.28e)]
// CHECK:STDOUT:   %specific_impl_fn.loc137_5.2: <specific function> = specific_impl_function %impl.elem1.loc137_5.2, @SubWith.WithSelf.Op(%U.as_type.loc134_35.1, %SubWith.facet) [symbolic = %specific_impl_fn.loc137_5.2 (constants.%specific_impl_fn.0fe)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%result.param: @SubWith.loc135.%Result.as_type.loc134_53.1 (%Result.as_type), %x.param: @SubWith.loc135.%T.as_type.loc135_29.1 (%T.as_type.0665), %y.param: @SubWith.loc135.%U.as_type.loc134_35.1 (%U.as_type.6dc)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: @SubWith.loc135.%T.as_type.loc135_29.1 (%T.as_type.0665) = name_ref x, %x
// CHECK:STDOUT:     %y.ref: @SubWith.loc135.%U.as_type.loc134_35.1 (%U.as_type.6dc) = name_ref y, %y
// CHECK:STDOUT:     %SubWith.type.loc137: type = facet_type <@SubWith.1, @SubWith.1(constants.%U.as_type.6dc)> [symbolic = %SubWith.type.loc134_35.1 (constants.%SubWith.type.4d0)]
// CHECK:STDOUT:     %.loc137_5.1: @SubWith.loc135.%SubWith.assoc_type (%SubWith.assoc_type.6ee) = specific_constant imports.%Core.import_ref.163, @SubWith.WithSelf(constants.%U.as_type.6dc, constants.%Self.de5b14.1) [symbolic = %assoc1 (constants.%assoc1.fc6)]
// CHECK:STDOUT:     %Op.ref: @SubWith.loc135.%SubWith.assoc_type (%SubWith.assoc_type.6ee) = name_ref Op, %.loc137_5.1 [symbolic = %assoc1 (constants.%assoc1.fc6)]
// CHECK:STDOUT:     %impl.elem1.loc137_5.1: @SubWith.loc135.%.loc137_5.6 (%.3c8) = impl_witness_access constants.%SubWith.lookup_impl_witness.7da, element1 [symbolic = %impl.elem1.loc137_5.2 (constants.%impl.elem1.28e)]
// CHECK:STDOUT:     %bound_method.loc137_5.1: <bound method> = bound_method %x.ref, %impl.elem1.loc137_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc137_5.1: <specific function> = specific_impl_function %impl.elem1.loc137_5.1, @SubWith.WithSelf.Op(constants.%U.as_type.6dc, constants.%SubWith.facet.b15) [symbolic = %specific_impl_fn.loc137_5.2 (constants.%specific_impl_fn.0fe)]
// CHECK:STDOUT:     %bound_method.loc137_5.2: <bound method> = bound_method %x.ref, %specific_impl_fn.loc137_5.1
// CHECK:STDOUT:     %.loc137_5.2: ref @SubWith.loc135.%Result.as_type.loc134_53.1 (%Result.as_type) = temporary_storage
// CHECK:STDOUT:     %SubWith.WithSelf.Op.call: init @SubWith.loc135.%Result.as_type.loc134_53.1 (%Result.as_type) to %.loc137_5.2 = call %bound_method.loc137_5.2(%x.ref, %y.ref)
// CHECK:STDOUT:     %.loc137_5.3: ref @SubWith.loc135.%Result.as_type.loc134_53.1 (%Result.as_type) = temporary %.loc137_5.2, %SubWith.WithSelf.Op.call
// CHECK:STDOUT:     %.loc137_5.4: %Destroy.type = converted constants.%Result.as_type, constants.%Result [symbolic = %Result.loc132_9.1 (constants.%Result)]
// CHECK:STDOUT:     %.loc137_5.5: %Destroy.type = converted constants.%Result.as_type, constants.%Result [symbolic = %Result.loc132_9.1 (constants.%Result)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc137_5.3)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @MulWith.loc146(%Result.loc143_9.2: %Destroy.type, %U.loc144_4.2: %Destroy.type, %T.loc145_4.2: @MulWith.loc146.%facet_type.loc145_37 (%facet_type.93a)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc148: <witness> = require_complete_type %MulWith.type.loc145_35.1 [symbolic = %require_complete.loc148 (constants.%require_complete.232)]
// CHECK:STDOUT:   %assoc1: @MulWith.loc146.%MulWith.assoc_type (%MulWith.assoc_type.87b) = assoc_entity element1, imports.%Core.Op.e6a [symbolic = %assoc1 (constants.%assoc1.61c)]
// CHECK:STDOUT:   %MulWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc145_4.1, @MulWith.1, @MulWith.1(%U.as_type.loc145_35.1) [symbolic = %MulWith.lookup_impl_witness (constants.%MulWith.lookup_impl_witness.bea)]
// CHECK:STDOUT:   %MulWith.facet: @MulWith.loc146.%MulWith.type.loc145_35.1 (%MulWith.type.11d) = facet_value %T.as_type.loc146_29.1, (%MulWith.lookup_impl_witness) [symbolic = %MulWith.facet (constants.%MulWith.facet.adf)]
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type: type = fn_type @MulWith.WithSelf.Op, @MulWith.WithSelf(%U.as_type.loc145_35.1, %MulWith.facet) [symbolic = %MulWith.WithSelf.Op.type (constants.%MulWith.WithSelf.Op.type.331)]
// CHECK:STDOUT:   %.loc148_5.6: type = fn_type_with_self_type %MulWith.WithSelf.Op.type, %MulWith.facet [symbolic = %.loc148_5.6 (constants.%.dd9)]
// CHECK:STDOUT:   %impl.elem1.loc148_5.2: @MulWith.loc146.%.loc148_5.6 (%.dd9) = impl_witness_access %MulWith.lookup_impl_witness, element1 [symbolic = %impl.elem1.loc148_5.2 (constants.%impl.elem1.a35)]
// CHECK:STDOUT:   %specific_impl_fn.loc148_5.2: <specific function> = specific_impl_function %impl.elem1.loc148_5.2, @MulWith.WithSelf.Op(%U.as_type.loc145_35.1, %MulWith.facet) [symbolic = %specific_impl_fn.loc148_5.2 (constants.%specific_impl_fn.7a5)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%result.param: @MulWith.loc146.%Result.as_type.loc145_53.1 (%Result.as_type), %x.param: @MulWith.loc146.%T.as_type.loc146_29.1 (%T.as_type.0d4), %y.param: @MulWith.loc146.%U.as_type.loc145_35.1 (%U.as_type.6dc)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: @MulWith.loc146.%T.as_type.loc146_29.1 (%T.as_type.0d4) = name_ref x, %x
// CHECK:STDOUT:     %y.ref: @MulWith.loc146.%U.as_type.loc145_35.1 (%U.as_type.6dc) = name_ref y, %y
// CHECK:STDOUT:     %MulWith.type.loc148: type = facet_type <@MulWith.1, @MulWith.1(constants.%U.as_type.6dc)> [symbolic = %MulWith.type.loc145_35.1 (constants.%MulWith.type.11d)]
// CHECK:STDOUT:     %.loc148_5.1: @MulWith.loc146.%MulWith.assoc_type (%MulWith.assoc_type.87b) = specific_constant imports.%Core.import_ref.c60, @MulWith.WithSelf(constants.%U.as_type.6dc, constants.%Self.073ddf.1) [symbolic = %assoc1 (constants.%assoc1.61c)]
// CHECK:STDOUT:     %Op.ref: @MulWith.loc146.%MulWith.assoc_type (%MulWith.assoc_type.87b) = name_ref Op, %.loc148_5.1 [symbolic = %assoc1 (constants.%assoc1.61c)]
// CHECK:STDOUT:     %impl.elem1.loc148_5.1: @MulWith.loc146.%.loc148_5.6 (%.dd9) = impl_witness_access constants.%MulWith.lookup_impl_witness.bea, element1 [symbolic = %impl.elem1.loc148_5.2 (constants.%impl.elem1.a35)]
// CHECK:STDOUT:     %bound_method.loc148_5.1: <bound method> = bound_method %x.ref, %impl.elem1.loc148_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc148_5.1: <specific function> = specific_impl_function %impl.elem1.loc148_5.1, @MulWith.WithSelf.Op(constants.%U.as_type.6dc, constants.%MulWith.facet.adf) [symbolic = %specific_impl_fn.loc148_5.2 (constants.%specific_impl_fn.7a5)]
// CHECK:STDOUT:     %bound_method.loc148_5.2: <bound method> = bound_method %x.ref, %specific_impl_fn.loc148_5.1
// CHECK:STDOUT:     %.loc148_5.2: ref @MulWith.loc146.%Result.as_type.loc145_53.1 (%Result.as_type) = temporary_storage
// CHECK:STDOUT:     %MulWith.WithSelf.Op.call: init @MulWith.loc146.%Result.as_type.loc145_53.1 (%Result.as_type) to %.loc148_5.2 = call %bound_method.loc148_5.2(%x.ref, %y.ref)
// CHECK:STDOUT:     %.loc148_5.3: ref @MulWith.loc146.%Result.as_type.loc145_53.1 (%Result.as_type) = temporary %.loc148_5.2, %MulWith.WithSelf.Op.call
// CHECK:STDOUT:     %.loc148_5.4: %Destroy.type = converted constants.%Result.as_type, constants.%Result [symbolic = %Result.loc143_9.1 (constants.%Result)]
// CHECK:STDOUT:     %.loc148_5.5: %Destroy.type = converted constants.%Result.as_type, constants.%Result [symbolic = %Result.loc143_9.1 (constants.%Result)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc148_5.3)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @DivWith.loc157(%Result.loc154_9.2: %Destroy.type, %U.loc155_4.2: %Destroy.type, %T.loc156_4.2: @DivWith.loc157.%facet_type.loc156_37 (%facet_type.541)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc159: <witness> = require_complete_type %DivWith.type.loc156_35.1 [symbolic = %require_complete.loc159 (constants.%require_complete.f5f)]
// CHECK:STDOUT:   %assoc1: @DivWith.loc157.%DivWith.assoc_type (%DivWith.assoc_type.4df) = assoc_entity element1, imports.%Core.Op.baf [symbolic = %assoc1 (constants.%assoc1.1e8)]
// CHECK:STDOUT:   %DivWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc156_4.1, @DivWith.1, @DivWith.1(%U.as_type.loc156_35.1) [symbolic = %DivWith.lookup_impl_witness (constants.%DivWith.lookup_impl_witness.e38)]
// CHECK:STDOUT:   %DivWith.facet: @DivWith.loc157.%DivWith.type.loc156_35.1 (%DivWith.type.f5a) = facet_value %T.as_type.loc157_29.1, (%DivWith.lookup_impl_witness) [symbolic = %DivWith.facet (constants.%DivWith.facet.71d)]
// CHECK:STDOUT:   %DivWith.WithSelf.Op.type: type = fn_type @DivWith.WithSelf.Op, @DivWith.WithSelf(%U.as_type.loc156_35.1, %DivWith.facet) [symbolic = %DivWith.WithSelf.Op.type (constants.%DivWith.WithSelf.Op.type.a4a)]
// CHECK:STDOUT:   %.loc159_5.6: type = fn_type_with_self_type %DivWith.WithSelf.Op.type, %DivWith.facet [symbolic = %.loc159_5.6 (constants.%.1844)]
// CHECK:STDOUT:   %impl.elem1.loc159_5.2: @DivWith.loc157.%.loc159_5.6 (%.1844) = impl_witness_access %DivWith.lookup_impl_witness, element1 [symbolic = %impl.elem1.loc159_5.2 (constants.%impl.elem1.4dd)]
// CHECK:STDOUT:   %specific_impl_fn.loc159_5.2: <specific function> = specific_impl_function %impl.elem1.loc159_5.2, @DivWith.WithSelf.Op(%U.as_type.loc156_35.1, %DivWith.facet) [symbolic = %specific_impl_fn.loc159_5.2 (constants.%specific_impl_fn.995)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%result.param: @DivWith.loc157.%Result.as_type.loc156_53.1 (%Result.as_type), %x.param: @DivWith.loc157.%T.as_type.loc157_29.1 (%T.as_type.78e), %y.param: @DivWith.loc157.%U.as_type.loc156_35.1 (%U.as_type.6dc)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: @DivWith.loc157.%T.as_type.loc157_29.1 (%T.as_type.78e) = name_ref x, %x
// CHECK:STDOUT:     %y.ref: @DivWith.loc157.%U.as_type.loc156_35.1 (%U.as_type.6dc) = name_ref y, %y
// CHECK:STDOUT:     %DivWith.type.loc159: type = facet_type <@DivWith.1, @DivWith.1(constants.%U.as_type.6dc)> [symbolic = %DivWith.type.loc156_35.1 (constants.%DivWith.type.f5a)]
// CHECK:STDOUT:     %.loc159_5.1: @DivWith.loc157.%DivWith.assoc_type (%DivWith.assoc_type.4df) = specific_constant imports.%Core.import_ref.2d6, @DivWith.WithSelf(constants.%U.as_type.6dc, constants.%Self.1a2d8b.1) [symbolic = %assoc1 (constants.%assoc1.1e8)]
// CHECK:STDOUT:     %Op.ref: @DivWith.loc157.%DivWith.assoc_type (%DivWith.assoc_type.4df) = name_ref Op, %.loc159_5.1 [symbolic = %assoc1 (constants.%assoc1.1e8)]
// CHECK:STDOUT:     %impl.elem1.loc159_5.1: @DivWith.loc157.%.loc159_5.6 (%.1844) = impl_witness_access constants.%DivWith.lookup_impl_witness.e38, element1 [symbolic = %impl.elem1.loc159_5.2 (constants.%impl.elem1.4dd)]
// CHECK:STDOUT:     %bound_method.loc159_5.1: <bound method> = bound_method %x.ref, %impl.elem1.loc159_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc159_5.1: <specific function> = specific_impl_function %impl.elem1.loc159_5.1, @DivWith.WithSelf.Op(constants.%U.as_type.6dc, constants.%DivWith.facet.71d) [symbolic = %specific_impl_fn.loc159_5.2 (constants.%specific_impl_fn.995)]
// CHECK:STDOUT:     %bound_method.loc159_5.2: <bound method> = bound_method %x.ref, %specific_impl_fn.loc159_5.1
// CHECK:STDOUT:     %.loc159_5.2: ref @DivWith.loc157.%Result.as_type.loc156_53.1 (%Result.as_type) = temporary_storage
// CHECK:STDOUT:     %DivWith.WithSelf.Op.call: init @DivWith.loc157.%Result.as_type.loc156_53.1 (%Result.as_type) to %.loc159_5.2 = call %bound_method.loc159_5.2(%x.ref, %y.ref)
// CHECK:STDOUT:     %.loc159_5.3: ref @DivWith.loc157.%Result.as_type.loc156_53.1 (%Result.as_type) = temporary %.loc159_5.2, %DivWith.WithSelf.Op.call
// CHECK:STDOUT:     %.loc159_5.4: %Destroy.type = converted constants.%Result.as_type, constants.%Result [symbolic = %Result.loc154_9.1 (constants.%Result)]
// CHECK:STDOUT:     %.loc159_5.5: %Destroy.type = converted constants.%Result.as_type, constants.%Result [symbolic = %Result.loc154_9.1 (constants.%Result)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc159_5.3)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @ModWith.loc168(%Result.loc165_9.2: %Destroy.type, %U.loc166_4.2: %Destroy.type, %T.loc167_4.2: @ModWith.loc168.%facet_type.loc167_37 (%facet_type.af7)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc170: <witness> = require_complete_type %ModWith.type.loc167_35.1 [symbolic = %require_complete.loc170 (constants.%require_complete.c59)]
// CHECK:STDOUT:   %assoc1: @ModWith.loc168.%ModWith.assoc_type (%ModWith.assoc_type.0d4) = assoc_entity element1, imports.%Core.Op.e92 [symbolic = %assoc1 (constants.%assoc1.a7a)]
// CHECK:STDOUT:   %ModWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc167_4.1, @ModWith.1, @ModWith.1(%U.as_type.loc167_35.1) [symbolic = %ModWith.lookup_impl_witness (constants.%ModWith.lookup_impl_witness.82a)]
// CHECK:STDOUT:   %ModWith.facet: @ModWith.loc168.%ModWith.type.loc167_35.1 (%ModWith.type.22c) = facet_value %T.as_type.loc168_29.1, (%ModWith.lookup_impl_witness) [symbolic = %ModWith.facet (constants.%ModWith.facet.03d)]
// CHECK:STDOUT:   %ModWith.WithSelf.Op.type: type = fn_type @ModWith.WithSelf.Op, @ModWith.WithSelf(%U.as_type.loc167_35.1, %ModWith.facet) [symbolic = %ModWith.WithSelf.Op.type (constants.%ModWith.WithSelf.Op.type.d04)]
// CHECK:STDOUT:   %.loc170_5.6: type = fn_type_with_self_type %ModWith.WithSelf.Op.type, %ModWith.facet [symbolic = %.loc170_5.6 (constants.%.bf2)]
// CHECK:STDOUT:   %impl.elem1.loc170_5.2: @ModWith.loc168.%.loc170_5.6 (%.bf2) = impl_witness_access %ModWith.lookup_impl_witness, element1 [symbolic = %impl.elem1.loc170_5.2 (constants.%impl.elem1.977)]
// CHECK:STDOUT:   %specific_impl_fn.loc170_5.2: <specific function> = specific_impl_function %impl.elem1.loc170_5.2, @ModWith.WithSelf.Op(%U.as_type.loc167_35.1, %ModWith.facet) [symbolic = %specific_impl_fn.loc170_5.2 (constants.%specific_impl_fn.248)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%result.param: @ModWith.loc168.%Result.as_type.loc167_53.1 (%Result.as_type), %x.param: @ModWith.loc168.%T.as_type.loc168_29.1 (%T.as_type.db3), %y.param: @ModWith.loc168.%U.as_type.loc167_35.1 (%U.as_type.6dc)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: @ModWith.loc168.%T.as_type.loc168_29.1 (%T.as_type.db3) = name_ref x, %x
// CHECK:STDOUT:     %y.ref: @ModWith.loc168.%U.as_type.loc167_35.1 (%U.as_type.6dc) = name_ref y, %y
// CHECK:STDOUT:     %ModWith.type.loc170: type = facet_type <@ModWith.1, @ModWith.1(constants.%U.as_type.6dc)> [symbolic = %ModWith.type.loc167_35.1 (constants.%ModWith.type.22c)]
// CHECK:STDOUT:     %.loc170_5.1: @ModWith.loc168.%ModWith.assoc_type (%ModWith.assoc_type.0d4) = specific_constant imports.%Core.import_ref.6c2, @ModWith.WithSelf(constants.%U.as_type.6dc, constants.%Self.bd5132.1) [symbolic = %assoc1 (constants.%assoc1.a7a)]
// CHECK:STDOUT:     %Op.ref: @ModWith.loc168.%ModWith.assoc_type (%ModWith.assoc_type.0d4) = name_ref Op, %.loc170_5.1 [symbolic = %assoc1 (constants.%assoc1.a7a)]
// CHECK:STDOUT:     %impl.elem1.loc170_5.1: @ModWith.loc168.%.loc170_5.6 (%.bf2) = impl_witness_access constants.%ModWith.lookup_impl_witness.82a, element1 [symbolic = %impl.elem1.loc170_5.2 (constants.%impl.elem1.977)]
// CHECK:STDOUT:     %bound_method.loc170_5.1: <bound method> = bound_method %x.ref, %impl.elem1.loc170_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc170_5.1: <specific function> = specific_impl_function %impl.elem1.loc170_5.1, @ModWith.WithSelf.Op(constants.%U.as_type.6dc, constants.%ModWith.facet.03d) [symbolic = %specific_impl_fn.loc170_5.2 (constants.%specific_impl_fn.248)]
// CHECK:STDOUT:     %bound_method.loc170_5.2: <bound method> = bound_method %x.ref, %specific_impl_fn.loc170_5.1
// CHECK:STDOUT:     %.loc170_5.2: ref @ModWith.loc168.%Result.as_type.loc167_53.1 (%Result.as_type) = temporary_storage
// CHECK:STDOUT:     %ModWith.WithSelf.Op.call: init @ModWith.loc168.%Result.as_type.loc167_53.1 (%Result.as_type) to %.loc170_5.2 = call %bound_method.loc170_5.2(%x.ref, %y.ref)
// CHECK:STDOUT:     %.loc170_5.3: ref @ModWith.loc168.%Result.as_type.loc167_53.1 (%Result.as_type) = temporary %.loc170_5.2, %ModWith.WithSelf.Op.call
// CHECK:STDOUT:     %.loc170_5.4: %Destroy.type = converted constants.%Result.as_type, constants.%Result [symbolic = %Result.loc165_9.1 (constants.%Result)]
// CHECK:STDOUT:     %.loc170_5.5: %Destroy.type = converted constants.%Result.as_type, constants.%Result [symbolic = %Result.loc165_9.1 (constants.%Result)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc170_5.3)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AddAssignWith.loc225(%U.loc225_19.2: type, %T.loc225_28.2: @AddAssignWith.loc225.%AddAssignWith.type.loc225_50.1 (%AddAssignWith.type.fe89b4.2)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc227: <witness> = require_complete_type %AddAssignWith.type.loc225_50.1 [symbolic = %require_complete.loc227 (constants.%require_complete.5ad)]
// CHECK:STDOUT:   %AddAssignWith.assoc_type: type = assoc_entity_type @AddAssignWith.1, @AddAssignWith.1(%U.loc225_19.1) [symbolic = %AddAssignWith.assoc_type (constants.%AddAssignWith.assoc_type.69852a.2)]
// CHECK:STDOUT:   %assoc0: @AddAssignWith.loc225.%AddAssignWith.assoc_type (%AddAssignWith.assoc_type.69852a.2) = assoc_entity element0, imports.%Core.Op.061 [symbolic = %assoc0 (constants.%assoc0.530b8a.2)]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%U.loc225_19.1, %T.loc225_28.1) [symbolic = %AddAssignWith.WithSelf.Op.type (constants.%AddAssignWith.WithSelf.Op.type.48bd1d.3)]
// CHECK:STDOUT:   %.loc227_5.2: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type, %T.loc225_28.1 [symbolic = %.loc227_5.2 (constants.%.d1b)]
// CHECK:STDOUT:   %AddAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc225_28.1, @AddAssignWith.1, @AddAssignWith.1(%U.loc225_19.1) [symbolic = %AddAssignWith.lookup_impl_witness (constants.%AddAssignWith.lookup_impl_witness.575)]
// CHECK:STDOUT:   %impl.elem0.loc227_5.2: @AddAssignWith.loc225.%.loc227_5.2 (%.d1b) = impl_witness_access %AddAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc227_5.2 (constants.%impl.elem0.1e9)]
// CHECK:STDOUT:   %specific_impl_fn.loc227_5.2: <specific function> = specific_impl_function %impl.elem0.loc227_5.2, @AddAssignWith.WithSelf.Op(%U.loc225_19.1, %T.loc225_28.1) [symbolic = %specific_impl_fn.loc227_5.2 (constants.%specific_impl_fn.285)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: ref @AddAssignWith.loc225.%T.as_type.loc225_60.1 (%T.as_type.0b2), %y.param: @AddAssignWith.loc225.%U.loc225_19.1 (%U.d9f)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: ref @AddAssignWith.loc225.%T.as_type.loc225_60.1 (%T.as_type.0b2) = name_ref x, %x
// CHECK:STDOUT:     %y.ref: @AddAssignWith.loc225.%U.loc225_19.1 (%U.d9f) = name_ref y, %y
// CHECK:STDOUT:     %AddAssignWith.type.loc227: type = facet_type <@AddAssignWith.1, @AddAssignWith.1(constants.%U.d9f)> [symbolic = %AddAssignWith.type.loc225_50.1 (constants.%AddAssignWith.type.fe89b4.2)]
// CHECK:STDOUT:     %.loc227_5.1: @AddAssignWith.loc225.%AddAssignWith.assoc_type (%AddAssignWith.assoc_type.69852a.2) = specific_constant imports.%Core.import_ref.492, @AddAssignWith.WithSelf(constants.%U.d9f, constants.%Self.785b12.1) [symbolic = %assoc0 (constants.%assoc0.530b8a.2)]
// CHECK:STDOUT:     %Op.ref: @AddAssignWith.loc225.%AddAssignWith.assoc_type (%AddAssignWith.assoc_type.69852a.2) = name_ref Op, %.loc227_5.1 [symbolic = %assoc0 (constants.%assoc0.530b8a.2)]
// CHECK:STDOUT:     %impl.elem0.loc227_5.1: @AddAssignWith.loc225.%.loc227_5.2 (%.d1b) = impl_witness_access constants.%AddAssignWith.lookup_impl_witness.575, element0 [symbolic = %impl.elem0.loc227_5.2 (constants.%impl.elem0.1e9)]
// CHECK:STDOUT:     %bound_method.loc227_5.1: <bound method> = bound_method %x.ref, %impl.elem0.loc227_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc227_5.1: <specific function> = specific_impl_function %impl.elem0.loc227_5.1, @AddAssignWith.WithSelf.Op(constants.%U.d9f, constants.%T.785) [symbolic = %specific_impl_fn.loc227_5.2 (constants.%specific_impl_fn.285)]
// CHECK:STDOUT:     %bound_method.loc227_5.2: <bound method> = bound_method %x.ref, %specific_impl_fn.loc227_5.1
// CHECK:STDOUT:     %AddAssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc227_5.2(%x.ref, %y.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @SubAssignWith.loc231(%U.loc231_19.2: type, %T.loc231_28.2: @SubAssignWith.loc231.%SubAssignWith.type.loc231_50.1 (%SubAssignWith.type.2b63c1.2)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc233: <witness> = require_complete_type %SubAssignWith.type.loc231_50.1 [symbolic = %require_complete.loc233 (constants.%require_complete.713)]
// CHECK:STDOUT:   %SubAssignWith.assoc_type: type = assoc_entity_type @SubAssignWith.1, @SubAssignWith.1(%U.loc231_19.1) [symbolic = %SubAssignWith.assoc_type (constants.%SubAssignWith.assoc_type.d9590c.2)]
// CHECK:STDOUT:   %assoc0: @SubAssignWith.loc231.%SubAssignWith.assoc_type (%SubAssignWith.assoc_type.d9590c.2) = assoc_entity element0, imports.%Core.Op.0cb [symbolic = %assoc0 (constants.%assoc0.edf2a0.2)]
// CHECK:STDOUT:   %SubAssignWith.WithSelf.Op.type: type = fn_type @SubAssignWith.WithSelf.Op, @SubAssignWith.WithSelf(%U.loc231_19.1, %T.loc231_28.1) [symbolic = %SubAssignWith.WithSelf.Op.type (constants.%SubAssignWith.WithSelf.Op.type.7185e5.3)]
// CHECK:STDOUT:   %.loc233_5.2: type = fn_type_with_self_type %SubAssignWith.WithSelf.Op.type, %T.loc231_28.1 [symbolic = %.loc233_5.2 (constants.%.1ce)]
// CHECK:STDOUT:   %SubAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc231_28.1, @SubAssignWith.1, @SubAssignWith.1(%U.loc231_19.1) [symbolic = %SubAssignWith.lookup_impl_witness (constants.%SubAssignWith.lookup_impl_witness.298)]
// CHECK:STDOUT:   %impl.elem0.loc233_5.2: @SubAssignWith.loc231.%.loc233_5.2 (%.1ce) = impl_witness_access %SubAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc233_5.2 (constants.%impl.elem0.8e0)]
// CHECK:STDOUT:   %specific_impl_fn.loc233_5.2: <specific function> = specific_impl_function %impl.elem0.loc233_5.2, @SubAssignWith.WithSelf.Op(%U.loc231_19.1, %T.loc231_28.1) [symbolic = %specific_impl_fn.loc233_5.2 (constants.%specific_impl_fn.e51)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: ref @SubAssignWith.loc231.%T.as_type.loc231_60.1 (%T.as_type.7d6), %y.param: @SubAssignWith.loc231.%U.loc231_19.1 (%U.d9f)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: ref @SubAssignWith.loc231.%T.as_type.loc231_60.1 (%T.as_type.7d6) = name_ref x, %x
// CHECK:STDOUT:     %y.ref: @SubAssignWith.loc231.%U.loc231_19.1 (%U.d9f) = name_ref y, %y
// CHECK:STDOUT:     %SubAssignWith.type.loc233: type = facet_type <@SubAssignWith.1, @SubAssignWith.1(constants.%U.d9f)> [symbolic = %SubAssignWith.type.loc231_50.1 (constants.%SubAssignWith.type.2b63c1.2)]
// CHECK:STDOUT:     %.loc233_5.1: @SubAssignWith.loc231.%SubAssignWith.assoc_type (%SubAssignWith.assoc_type.d9590c.2) = specific_constant imports.%Core.import_ref.fd1, @SubAssignWith.WithSelf(constants.%U.d9f, constants.%Self.7a909a.1) [symbolic = %assoc0 (constants.%assoc0.edf2a0.2)]
// CHECK:STDOUT:     %Op.ref: @SubAssignWith.loc231.%SubAssignWith.assoc_type (%SubAssignWith.assoc_type.d9590c.2) = name_ref Op, %.loc233_5.1 [symbolic = %assoc0 (constants.%assoc0.edf2a0.2)]
// CHECK:STDOUT:     %impl.elem0.loc233_5.1: @SubAssignWith.loc231.%.loc233_5.2 (%.1ce) = impl_witness_access constants.%SubAssignWith.lookup_impl_witness.298, element0 [symbolic = %impl.elem0.loc233_5.2 (constants.%impl.elem0.8e0)]
// CHECK:STDOUT:     %bound_method.loc233_5.1: <bound method> = bound_method %x.ref, %impl.elem0.loc233_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc233_5.1: <specific function> = specific_impl_function %impl.elem0.loc233_5.1, @SubAssignWith.WithSelf.Op(constants.%U.d9f, constants.%T.7a9) [symbolic = %specific_impl_fn.loc233_5.2 (constants.%specific_impl_fn.e51)]
// CHECK:STDOUT:     %bound_method.loc233_5.2: <bound method> = bound_method %x.ref, %specific_impl_fn.loc233_5.1
// CHECK:STDOUT:     %SubAssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc233_5.2(%x.ref, %y.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @MulAssignWith.loc237(%U.loc237_19.2: type, %T.loc237_28.2: @MulAssignWith.loc237.%MulAssignWith.type.loc237_50.1 (%MulAssignWith.type.9b4d77.2)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc239: <witness> = require_complete_type %MulAssignWith.type.loc237_50.1 [symbolic = %require_complete.loc239 (constants.%require_complete.00c)]
// CHECK:STDOUT:   %MulAssignWith.assoc_type: type = assoc_entity_type @MulAssignWith.1, @MulAssignWith.1(%U.loc237_19.1) [symbolic = %MulAssignWith.assoc_type (constants.%MulAssignWith.assoc_type.28baa9.2)]
// CHECK:STDOUT:   %assoc0: @MulAssignWith.loc237.%MulAssignWith.assoc_type (%MulAssignWith.assoc_type.28baa9.2) = assoc_entity element0, imports.%Core.Op.566 [symbolic = %assoc0 (constants.%assoc0.59eb2d.2)]
// CHECK:STDOUT:   %MulAssignWith.WithSelf.Op.type: type = fn_type @MulAssignWith.WithSelf.Op, @MulAssignWith.WithSelf(%U.loc237_19.1, %T.loc237_28.1) [symbolic = %MulAssignWith.WithSelf.Op.type (constants.%MulAssignWith.WithSelf.Op.type.11b7d8.3)]
// CHECK:STDOUT:   %.loc239_5.2: type = fn_type_with_self_type %MulAssignWith.WithSelf.Op.type, %T.loc237_28.1 [symbolic = %.loc239_5.2 (constants.%.4819)]
// CHECK:STDOUT:   %MulAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc237_28.1, @MulAssignWith.1, @MulAssignWith.1(%U.loc237_19.1) [symbolic = %MulAssignWith.lookup_impl_witness (constants.%MulAssignWith.lookup_impl_witness.0de)]
// CHECK:STDOUT:   %impl.elem0.loc239_5.2: @MulAssignWith.loc237.%.loc239_5.2 (%.4819) = impl_witness_access %MulAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc239_5.2 (constants.%impl.elem0.19b)]
// CHECK:STDOUT:   %specific_impl_fn.loc239_5.2: <specific function> = specific_impl_function %impl.elem0.loc239_5.2, @MulAssignWith.WithSelf.Op(%U.loc237_19.1, %T.loc237_28.1) [symbolic = %specific_impl_fn.loc239_5.2 (constants.%specific_impl_fn.1dc)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: ref @MulAssignWith.loc237.%T.as_type.loc237_60.1 (%T.as_type.45d), %y.param: @MulAssignWith.loc237.%U.loc237_19.1 (%U.d9f)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: ref @MulAssignWith.loc237.%T.as_type.loc237_60.1 (%T.as_type.45d) = name_ref x, %x
// CHECK:STDOUT:     %y.ref: @MulAssignWith.loc237.%U.loc237_19.1 (%U.d9f) = name_ref y, %y
// CHECK:STDOUT:     %MulAssignWith.type.loc239: type = facet_type <@MulAssignWith.1, @MulAssignWith.1(constants.%U.d9f)> [symbolic = %MulAssignWith.type.loc237_50.1 (constants.%MulAssignWith.type.9b4d77.2)]
// CHECK:STDOUT:     %.loc239_5.1: @MulAssignWith.loc237.%MulAssignWith.assoc_type (%MulAssignWith.assoc_type.28baa9.2) = specific_constant imports.%Core.import_ref.62d, @MulAssignWith.WithSelf(constants.%U.d9f, constants.%Self.da84c1.1) [symbolic = %assoc0 (constants.%assoc0.59eb2d.2)]
// CHECK:STDOUT:     %Op.ref: @MulAssignWith.loc237.%MulAssignWith.assoc_type (%MulAssignWith.assoc_type.28baa9.2) = name_ref Op, %.loc239_5.1 [symbolic = %assoc0 (constants.%assoc0.59eb2d.2)]
// CHECK:STDOUT:     %impl.elem0.loc239_5.1: @MulAssignWith.loc237.%.loc239_5.2 (%.4819) = impl_witness_access constants.%MulAssignWith.lookup_impl_witness.0de, element0 [symbolic = %impl.elem0.loc239_5.2 (constants.%impl.elem0.19b)]
// CHECK:STDOUT:     %bound_method.loc239_5.1: <bound method> = bound_method %x.ref, %impl.elem0.loc239_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc239_5.1: <specific function> = specific_impl_function %impl.elem0.loc239_5.1, @MulAssignWith.WithSelf.Op(constants.%U.d9f, constants.%T.da8) [symbolic = %specific_impl_fn.loc239_5.2 (constants.%specific_impl_fn.1dc)]
// CHECK:STDOUT:     %bound_method.loc239_5.2: <bound method> = bound_method %x.ref, %specific_impl_fn.loc239_5.1
// CHECK:STDOUT:     %MulAssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc239_5.2(%x.ref, %y.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @DivAssignWith.loc243(%U.loc243_19.2: type, %T.loc243_28.2: @DivAssignWith.loc243.%DivAssignWith.type.loc243_50.1 (%DivAssignWith.type.963536.2)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc245: <witness> = require_complete_type %DivAssignWith.type.loc243_50.1 [symbolic = %require_complete.loc245 (constants.%require_complete.91a)]
// CHECK:STDOUT:   %DivAssignWith.assoc_type: type = assoc_entity_type @DivAssignWith.1, @DivAssignWith.1(%U.loc243_19.1) [symbolic = %DivAssignWith.assoc_type (constants.%DivAssignWith.assoc_type.046848.2)]
// CHECK:STDOUT:   %assoc0: @DivAssignWith.loc243.%DivAssignWith.assoc_type (%DivAssignWith.assoc_type.046848.2) = assoc_entity element0, imports.%Core.Op.a5c [symbolic = %assoc0 (constants.%assoc0.f91ec2.2)]
// CHECK:STDOUT:   %DivAssignWith.WithSelf.Op.type: type = fn_type @DivAssignWith.WithSelf.Op, @DivAssignWith.WithSelf(%U.loc243_19.1, %T.loc243_28.1) [symbolic = %DivAssignWith.WithSelf.Op.type (constants.%DivAssignWith.WithSelf.Op.type.2ea875.3)]
// CHECK:STDOUT:   %.loc245_5.2: type = fn_type_with_self_type %DivAssignWith.WithSelf.Op.type, %T.loc243_28.1 [symbolic = %.loc245_5.2 (constants.%.6f2)]
// CHECK:STDOUT:   %DivAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc243_28.1, @DivAssignWith.1, @DivAssignWith.1(%U.loc243_19.1) [symbolic = %DivAssignWith.lookup_impl_witness (constants.%DivAssignWith.lookup_impl_witness.83d)]
// CHECK:STDOUT:   %impl.elem0.loc245_5.2: @DivAssignWith.loc243.%.loc245_5.2 (%.6f2) = impl_witness_access %DivAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc245_5.2 (constants.%impl.elem0.aa1)]
// CHECK:STDOUT:   %specific_impl_fn.loc245_5.2: <specific function> = specific_impl_function %impl.elem0.loc245_5.2, @DivAssignWith.WithSelf.Op(%U.loc243_19.1, %T.loc243_28.1) [symbolic = %specific_impl_fn.loc245_5.2 (constants.%specific_impl_fn.fa1)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: ref @DivAssignWith.loc243.%T.as_type.loc243_60.1 (%T.as_type.8ac), %y.param: @DivAssignWith.loc243.%U.loc243_19.1 (%U.d9f)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: ref @DivAssignWith.loc243.%T.as_type.loc243_60.1 (%T.as_type.8ac) = name_ref x, %x
// CHECK:STDOUT:     %y.ref: @DivAssignWith.loc243.%U.loc243_19.1 (%U.d9f) = name_ref y, %y
// CHECK:STDOUT:     %DivAssignWith.type.loc245: type = facet_type <@DivAssignWith.1, @DivAssignWith.1(constants.%U.d9f)> [symbolic = %DivAssignWith.type.loc243_50.1 (constants.%DivAssignWith.type.963536.2)]
// CHECK:STDOUT:     %.loc245_5.1: @DivAssignWith.loc243.%DivAssignWith.assoc_type (%DivAssignWith.assoc_type.046848.2) = specific_constant imports.%Core.import_ref.d6f, @DivAssignWith.WithSelf(constants.%U.d9f, constants.%Self.ac60c6.1) [symbolic = %assoc0 (constants.%assoc0.f91ec2.2)]
// CHECK:STDOUT:     %Op.ref: @DivAssignWith.loc243.%DivAssignWith.assoc_type (%DivAssignWith.assoc_type.046848.2) = name_ref Op, %.loc245_5.1 [symbolic = %assoc0 (constants.%assoc0.f91ec2.2)]
// CHECK:STDOUT:     %impl.elem0.loc245_5.1: @DivAssignWith.loc243.%.loc245_5.2 (%.6f2) = impl_witness_access constants.%DivAssignWith.lookup_impl_witness.83d, element0 [symbolic = %impl.elem0.loc245_5.2 (constants.%impl.elem0.aa1)]
// CHECK:STDOUT:     %bound_method.loc245_5.1: <bound method> = bound_method %x.ref, %impl.elem0.loc245_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc245_5.1: <specific function> = specific_impl_function %impl.elem0.loc245_5.1, @DivAssignWith.WithSelf.Op(constants.%U.d9f, constants.%T.ac6) [symbolic = %specific_impl_fn.loc245_5.2 (constants.%specific_impl_fn.fa1)]
// CHECK:STDOUT:     %bound_method.loc245_5.2: <bound method> = bound_method %x.ref, %specific_impl_fn.loc245_5.1
// CHECK:STDOUT:     %DivAssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc245_5.2(%x.ref, %y.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @ModAssignWith.loc249(%U.loc249_19.2: type, %T.loc249_28.2: @ModAssignWith.loc249.%ModAssignWith.type.loc249_50.1 (%ModAssignWith.type.51c5b1.2)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc251: <witness> = require_complete_type %ModAssignWith.type.loc249_50.1 [symbolic = %require_complete.loc251 (constants.%require_complete.e93)]
// CHECK:STDOUT:   %ModAssignWith.assoc_type: type = assoc_entity_type @ModAssignWith.1, @ModAssignWith.1(%U.loc249_19.1) [symbolic = %ModAssignWith.assoc_type (constants.%ModAssignWith.assoc_type.fb4270.2)]
// CHECK:STDOUT:   %assoc0: @ModAssignWith.loc249.%ModAssignWith.assoc_type (%ModAssignWith.assoc_type.fb4270.2) = assoc_entity element0, imports.%Core.Op.2d9 [symbolic = %assoc0 (constants.%assoc0.8e7e77.2)]
// CHECK:STDOUT:   %ModAssignWith.WithSelf.Op.type: type = fn_type @ModAssignWith.WithSelf.Op, @ModAssignWith.WithSelf(%U.loc249_19.1, %T.loc249_28.1) [symbolic = %ModAssignWith.WithSelf.Op.type (constants.%ModAssignWith.WithSelf.Op.type.95d8b1.3)]
// CHECK:STDOUT:   %.loc251_5.2: type = fn_type_with_self_type %ModAssignWith.WithSelf.Op.type, %T.loc249_28.1 [symbolic = %.loc251_5.2 (constants.%.8c7)]
// CHECK:STDOUT:   %ModAssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc249_28.1, @ModAssignWith.1, @ModAssignWith.1(%U.loc249_19.1) [symbolic = %ModAssignWith.lookup_impl_witness (constants.%ModAssignWith.lookup_impl_witness.fa2)]
// CHECK:STDOUT:   %impl.elem0.loc251_5.2: @ModAssignWith.loc249.%.loc251_5.2 (%.8c7) = impl_witness_access %ModAssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc251_5.2 (constants.%impl.elem0.b5f)]
// CHECK:STDOUT:   %specific_impl_fn.loc251_5.2: <specific function> = specific_impl_function %impl.elem0.loc251_5.2, @ModAssignWith.WithSelf.Op(%U.loc249_19.1, %T.loc249_28.1) [symbolic = %specific_impl_fn.loc251_5.2 (constants.%specific_impl_fn.7ac)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: ref @ModAssignWith.loc249.%T.as_type.loc249_60.1 (%T.as_type.0661), %y.param: @ModAssignWith.loc249.%U.loc249_19.1 (%U.d9f)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: ref @ModAssignWith.loc249.%T.as_type.loc249_60.1 (%T.as_type.0661) = name_ref x, %x
// CHECK:STDOUT:     %y.ref: @ModAssignWith.loc249.%U.loc249_19.1 (%U.d9f) = name_ref y, %y
// CHECK:STDOUT:     %ModAssignWith.type.loc251: type = facet_type <@ModAssignWith.1, @ModAssignWith.1(constants.%U.d9f)> [symbolic = %ModAssignWith.type.loc249_50.1 (constants.%ModAssignWith.type.51c5b1.2)]
// CHECK:STDOUT:     %.loc251_5.1: @ModAssignWith.loc249.%ModAssignWith.assoc_type (%ModAssignWith.assoc_type.fb4270.2) = specific_constant imports.%Core.import_ref.b52, @ModAssignWith.WithSelf(constants.%U.d9f, constants.%Self.47ea5b.1) [symbolic = %assoc0 (constants.%assoc0.8e7e77.2)]
// CHECK:STDOUT:     %Op.ref: @ModAssignWith.loc249.%ModAssignWith.assoc_type (%ModAssignWith.assoc_type.fb4270.2) = name_ref Op, %.loc251_5.1 [symbolic = %assoc0 (constants.%assoc0.8e7e77.2)]
// CHECK:STDOUT:     %impl.elem0.loc251_5.1: @ModAssignWith.loc249.%.loc251_5.2 (%.8c7) = impl_witness_access constants.%ModAssignWith.lookup_impl_witness.fa2, element0 [symbolic = %impl.elem0.loc251_5.2 (constants.%impl.elem0.b5f)]
// CHECK:STDOUT:     %bound_method.loc251_5.1: <bound method> = bound_method %x.ref, %impl.elem0.loc251_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc251_5.1: <specific function> = specific_impl_function %impl.elem0.loc251_5.1, @ModAssignWith.WithSelf.Op(constants.%U.d9f, constants.%T.47e) [symbolic = %specific_impl_fn.loc251_5.2 (constants.%specific_impl_fn.7ac)]
// CHECK:STDOUT:     %bound_method.loc251_5.2: <bound method> = bound_method %x.ref, %specific_impl_fn.loc251_5.1
// CHECK:STDOUT:     %ModAssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc251_5.2(%x.ref, %y.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestInc(%T.loc278_13.2: %Inc.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Inc.WithSelf.Op.type: type = fn_type @Inc.WithSelf.Op, @Inc.WithSelf(%T.loc278_13.1) [symbolic = %Inc.WithSelf.Op.type (constants.%Inc.WithSelf.Op.type.780103.2)]
// CHECK:STDOUT:   %.loc280: type = fn_type_with_self_type %Inc.WithSelf.Op.type, %T.loc278_13.1 [symbolic = %.loc280 (constants.%.8da)]
// CHECK:STDOUT:   %Inc.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc278_13.1, @Inc [symbolic = %Inc.lookup_impl_witness (constants.%Inc.lookup_impl_witness)]
// CHECK:STDOUT:   %impl.elem0.loc280_3.2: @TestInc.%.loc280 (%.8da) = impl_witness_access %Inc.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc280_3.2 (constants.%impl.elem0.340)]
// CHECK:STDOUT:   %specific_impl_fn.loc280_3.2: <specific function> = specific_impl_function %impl.elem0.loc280_3.2, @Inc.WithSelf.Op(%T.loc278_13.1) [symbolic = %specific_impl_fn.loc280_3.2 (constants.%specific_impl_fn.e8a)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: ref @TestInc.%T.as_type.loc278_32.1 (%T.as_type.4dd)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: ref @TestInc.%T.as_type.loc278_32.1 (%T.as_type.4dd) = name_ref x, %x
// CHECK:STDOUT:     %impl.elem0.loc280_3.1: @TestInc.%.loc280 (%.8da) = impl_witness_access constants.%Inc.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc280_3.2 (constants.%impl.elem0.340)]
// CHECK:STDOUT:     %bound_method.loc280_3.1: <bound method> = bound_method %x.ref, %impl.elem0.loc280_3.1
// CHECK:STDOUT:     %specific_impl_fn.loc280_3.1: <specific function> = specific_impl_function %impl.elem0.loc280_3.1, @Inc.WithSelf.Op(constants.%T.898) [symbolic = %specific_impl_fn.loc280_3.2 (constants.%specific_impl_fn.e8a)]
// CHECK:STDOUT:     %bound_method.loc280_3.2: <bound method> = bound_method %x.ref, %specific_impl_fn.loc280_3.1
// CHECK:STDOUT:     %Inc.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc280_3.2(%x.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestDec(%T.loc284_13.2: %Dec.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Dec.WithSelf.Op.type: type = fn_type @Dec.WithSelf.Op, @Dec.WithSelf(%T.loc284_13.1) [symbolic = %Dec.WithSelf.Op.type (constants.%Dec.WithSelf.Op.type.df2636.2)]
// CHECK:STDOUT:   %.loc286: type = fn_type_with_self_type %Dec.WithSelf.Op.type, %T.loc284_13.1 [symbolic = %.loc286 (constants.%.741)]
// CHECK:STDOUT:   %Dec.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc284_13.1, @Dec [symbolic = %Dec.lookup_impl_witness (constants.%Dec.lookup_impl_witness)]
// CHECK:STDOUT:   %impl.elem0.loc286_3.2: @TestDec.%.loc286 (%.741) = impl_witness_access %Dec.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc286_3.2 (constants.%impl.elem0.7c2)]
// CHECK:STDOUT:   %specific_impl_fn.loc286_3.2: <specific function> = specific_impl_function %impl.elem0.loc286_3.2, @Dec.WithSelf.Op(%T.loc284_13.1) [symbolic = %specific_impl_fn.loc286_3.2 (constants.%specific_impl_fn.457)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: ref @TestDec.%T.as_type.loc284_32.1 (%T.as_type.976)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: ref @TestDec.%T.as_type.loc284_32.1 (%T.as_type.976) = name_ref x, %x
// CHECK:STDOUT:     %impl.elem0.loc286_3.1: @TestDec.%.loc286 (%.741) = impl_witness_access constants.%Dec.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc286_3.2 (constants.%impl.elem0.7c2)]
// CHECK:STDOUT:     %bound_method.loc286_3.1: <bound method> = bound_method %x.ref, %impl.elem0.loc286_3.1
// CHECK:STDOUT:     %specific_impl_fn.loc286_3.1: <specific function> = specific_impl_function %impl.elem0.loc286_3.1, @Dec.WithSelf.Op(constants.%T.1e9) [symbolic = %specific_impl_fn.loc286_3.2 (constants.%specific_impl_fn.457)]
// CHECK:STDOUT:     %bound_method.loc286_3.2: <bound method> = bound_method %x.ref, %specific_impl_fn.loc286_3.1
// CHECK:STDOUT:     %Dec.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc286_3.2(%x.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestNegate(%Result.loc292_9.2: %Destroy.type, %T.loc293_4.2: @TestNegate.%facet_type (%facet_type.547)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Negate.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc293_4.1, @Negate [symbolic = %Negate.lookup_impl_witness (constants.%Negate.lookup_impl_witness.802)]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value %T.as_type.loc294_24.1, (%Negate.lookup_impl_witness) [symbolic = %Negate.facet (constants.%Negate.facet.fe1)]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [symbolic = %Negate.WithSelf.Op.type (constants.%Negate.WithSelf.Op.type.9b6)]
// CHECK:STDOUT:   %.loc296_3.5: type = fn_type_with_self_type %Negate.WithSelf.Op.type, %Negate.facet [symbolic = %.loc296_3.5 (constants.%.7fb)]
// CHECK:STDOUT:   %impl.elem1.loc296_3.2: @TestNegate.%.loc296_3.5 (%.7fb) = impl_witness_access %Negate.lookup_impl_witness, element1 [symbolic = %impl.elem1.loc296_3.2 (constants.%impl.elem1.1c8)]
// CHECK:STDOUT:   %specific_impl_fn.loc296_3.2: <specific function> = specific_impl_function %impl.elem1.loc296_3.2, @Negate.WithSelf.Op(%Negate.facet) [symbolic = %specific_impl_fn.loc296_3.2 (constants.%specific_impl_fn.00e)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%y.param: @TestNegate.%Result.as_type.loc293_49.1 (%Result.as_type), %x.param: @TestNegate.%T.as_type.loc294_24.1 (%T.as_type.a14)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: @TestNegate.%T.as_type.loc294_24.1 (%T.as_type.a14) = name_ref x, %x
// CHECK:STDOUT:     %impl.elem1.loc296_3.1: @TestNegate.%.loc296_3.5 (%.7fb) = impl_witness_access constants.%Negate.lookup_impl_witness.802, element1 [symbolic = %impl.elem1.loc296_3.2 (constants.%impl.elem1.1c8)]
// CHECK:STDOUT:     %bound_method.loc296_3.1: <bound method> = bound_method %x.ref, %impl.elem1.loc296_3.1
// CHECK:STDOUT:     %specific_impl_fn.loc296_3.1: <specific function> = specific_impl_function %impl.elem1.loc296_3.1, @Negate.WithSelf.Op(constants.%Negate.facet.fe1) [symbolic = %specific_impl_fn.loc296_3.2 (constants.%specific_impl_fn.00e)]
// CHECK:STDOUT:     %bound_method.loc296_3.2: <bound method> = bound_method %x.ref, %specific_impl_fn.loc296_3.1
// CHECK:STDOUT:     %.loc296_3.1: ref @TestNegate.%Result.as_type.loc293_49.1 (%Result.as_type) = temporary_storage
// CHECK:STDOUT:     %Negate.WithSelf.Op.call: init @TestNegate.%Result.as_type.loc293_49.1 (%Result.as_type) to %.loc296_3.1 = call %bound_method.loc296_3.2(%x.ref)
// CHECK:STDOUT:     %.loc296_3.2: ref @TestNegate.%Result.as_type.loc293_49.1 (%Result.as_type) = temporary %.loc296_3.1, %Negate.WithSelf.Op.call
// CHECK:STDOUT:     %.loc296_3.3: %Destroy.type = converted constants.%Result.as_type, constants.%Result [symbolic = %Result.loc292_9.1 (constants.%Result)]
// CHECK:STDOUT:     %.loc296_3.4: %Destroy.type = converted constants.%Result.as_type, constants.%Result [symbolic = %Result.loc292_9.1 (constants.%Result)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc296_3.2)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AddWith.loc124(constants.%Result, constants.%U.ab8, constants.%T.6eb) {
// CHECK:STDOUT:   %Result.patt.loc121_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc121_9.1 => constants.%Result
// CHECK:STDOUT:   %U.patt.loc122_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc122_4.1 => constants.%U.ab8
// CHECK:STDOUT:   %U.as_type.loc123_35.1 => constants.%U.as_type.6dc
// CHECK:STDOUT:   %AddWith.type.loc123_35.1 => constants.%AddWith.type.e05
// CHECK:STDOUT:   %facet_type.loc123_19 => constants.%facet_type.6a2
// CHECK:STDOUT:   %.Self.frozen.loc123_37.1 => constants.%.Self.frozen.e70
// CHECK:STDOUT:   %require_complete.loc123 => constants.%require_complete.e9d
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.d5b
// CHECK:STDOUT:   %AddWith.assoc_type => constants.%AddWith.assoc_type.b8c
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.6b2
// CHECK:STDOUT:   %rewrite.elem0.loc123_43.1 => constants.%rewrite.elem0.9f2
// CHECK:STDOUT:   %Result.as_type.loc123_53.1 => constants.%Result.as_type
// CHECK:STDOUT:   %.Self => constants.%.Self.58b
// CHECK:STDOUT:   %rewrite.elem0.loc123_43.2 => constants.%rewrite.elem0.571
// CHECK:STDOUT:   %facet_type.loc123_37 => constants.%facet_type.e61
// CHECK:STDOUT:   %pattern_type.loc123 => constants.%pattern_type.f7b
// CHECK:STDOUT:   %T.patt.loc123_4.2 => constants.%T.patt.7ac
// CHECK:STDOUT:   %T.loc123_4.1 => constants.%T.6eb
// CHECK:STDOUT:   %pattern_type.loc124_16 => constants.%pattern_type.c94db8.1
// CHECK:STDOUT:   %result.param_patt.loc124_16.2 => constants.%result.param_patt.0f6
// CHECK:STDOUT:   %result.patt.loc124_16.2 => constants.%result.patt.19f1bd.1
// CHECK:STDOUT:   %T.as_type.loc124_29.1 => constants.%T.as_type.846
// CHECK:STDOUT:   %pattern_type.loc124_27 => constants.%pattern_type.6b7
// CHECK:STDOUT:   %x.param_patt.loc124_27.2 => constants.%x.param_patt.15b
// CHECK:STDOUT:   %x.patt.loc124_27.2 => constants.%x.patt.a7e
// CHECK:STDOUT:   %pattern_type.loc124_33 => constants.%pattern_type.87e
// CHECK:STDOUT:   %y.param_patt.loc124_33.2 => constants.%y.param_patt.add
// CHECK:STDOUT:   %y.patt.loc124_33.2 => constants.%y.patt.360
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SubWith.loc135(constants.%Result, constants.%U.ab8, constants.%T.8ab) {
// CHECK:STDOUT:   %Result.patt.loc132_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc132_9.1 => constants.%Result
// CHECK:STDOUT:   %U.patt.loc133_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc133_4.1 => constants.%U.ab8
// CHECK:STDOUT:   %U.as_type.loc134_35.1 => constants.%U.as_type.6dc
// CHECK:STDOUT:   %SubWith.type.loc134_35.1 => constants.%SubWith.type.4d0
// CHECK:STDOUT:   %facet_type.loc134_19 => constants.%facet_type.a92
// CHECK:STDOUT:   %.Self.frozen.loc134_37.1 => constants.%.Self.frozen.e79
// CHECK:STDOUT:   %require_complete.loc134 => constants.%require_complete.542
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.74f
// CHECK:STDOUT:   %SubWith.assoc_type => constants.%SubWith.assoc_type.6ee
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.828
// CHECK:STDOUT:   %rewrite.elem0.loc134_43.1 => constants.%rewrite.elem0.8cf
// CHECK:STDOUT:   %Result.as_type.loc134_53.1 => constants.%Result.as_type
// CHECK:STDOUT:   %.Self => constants.%.Self.4d8
// CHECK:STDOUT:   %rewrite.elem0.loc134_43.2 => constants.%rewrite.elem0.381
// CHECK:STDOUT:   %facet_type.loc134_37 => constants.%facet_type.d23
// CHECK:STDOUT:   %pattern_type.loc134 => constants.%pattern_type.ef0
// CHECK:STDOUT:   %T.patt.loc134_4.2 => constants.%T.patt.afb
// CHECK:STDOUT:   %T.loc134_4.1 => constants.%T.8ab
// CHECK:STDOUT:   %pattern_type.loc135_16 => constants.%pattern_type.c94db8.1
// CHECK:STDOUT:   %result.param_patt.loc135_16.2 => constants.%result.param_patt.0f6
// CHECK:STDOUT:   %result.patt.loc135_16.2 => constants.%result.patt.19f1bd.1
// CHECK:STDOUT:   %T.as_type.loc135_29.1 => constants.%T.as_type.0665
// CHECK:STDOUT:   %pattern_type.loc135_27 => constants.%pattern_type.dd1
// CHECK:STDOUT:   %x.param_patt.loc135_27.2 => constants.%x.param_patt.29f
// CHECK:STDOUT:   %x.patt.loc135_27.2 => constants.%x.patt.0df
// CHECK:STDOUT:   %pattern_type.loc135_33 => constants.%pattern_type.87e
// CHECK:STDOUT:   %y.param_patt.loc135_33.2 => constants.%y.param_patt.add
// CHECK:STDOUT:   %y.patt.loc135_33.2 => constants.%y.patt.360
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @MulWith.loc146(constants.%Result, constants.%U.ab8, constants.%T.6e6) {
// CHECK:STDOUT:   %Result.patt.loc143_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc143_9.1 => constants.%Result
// CHECK:STDOUT:   %U.patt.loc144_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc144_4.1 => constants.%U.ab8
// CHECK:STDOUT:   %U.as_type.loc145_35.1 => constants.%U.as_type.6dc
// CHECK:STDOUT:   %MulWith.type.loc145_35.1 => constants.%MulWith.type.11d
// CHECK:STDOUT:   %facet_type.loc145_19 => constants.%facet_type.759
// CHECK:STDOUT:   %.Self.frozen.loc145_37.1 => constants.%.Self.frozen.c53
// CHECK:STDOUT:   %require_complete.loc145 => constants.%require_complete.88a
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.a00
// CHECK:STDOUT:   %MulWith.assoc_type => constants.%MulWith.assoc_type.87b
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.528
// CHECK:STDOUT:   %rewrite.elem0.loc145_43.1 => constants.%rewrite.elem0.2bd
// CHECK:STDOUT:   %Result.as_type.loc145_53.1 => constants.%Result.as_type
// CHECK:STDOUT:   %.Self => constants.%.Self.8e9
// CHECK:STDOUT:   %rewrite.elem0.loc145_43.2 => constants.%rewrite.elem0.4de
// CHECK:STDOUT:   %facet_type.loc145_37 => constants.%facet_type.93a
// CHECK:STDOUT:   %pattern_type.loc145 => constants.%pattern_type.d9f
// CHECK:STDOUT:   %T.patt.loc145_4.2 => constants.%T.patt.348
// CHECK:STDOUT:   %T.loc145_4.1 => constants.%T.6e6
// CHECK:STDOUT:   %pattern_type.loc146_16 => constants.%pattern_type.c94db8.1
// CHECK:STDOUT:   %result.param_patt.loc146_16.2 => constants.%result.param_patt.0f6
// CHECK:STDOUT:   %result.patt.loc146_16.2 => constants.%result.patt.19f1bd.1
// CHECK:STDOUT:   %T.as_type.loc146_29.1 => constants.%T.as_type.0d4
// CHECK:STDOUT:   %pattern_type.loc146_27 => constants.%pattern_type.4ae
// CHECK:STDOUT:   %x.param_patt.loc146_27.2 => constants.%x.param_patt.1c6
// CHECK:STDOUT:   %x.patt.loc146_27.2 => constants.%x.patt.15d
// CHECK:STDOUT:   %pattern_type.loc146_33 => constants.%pattern_type.87e
// CHECK:STDOUT:   %y.param_patt.loc146_33.2 => constants.%y.param_patt.add
// CHECK:STDOUT:   %y.patt.loc146_33.2 => constants.%y.patt.360
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @DivWith.loc157(constants.%Result, constants.%U.ab8, constants.%T.6d8) {
// CHECK:STDOUT:   %Result.patt.loc154_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc154_9.1 => constants.%Result
// CHECK:STDOUT:   %U.patt.loc155_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc155_4.1 => constants.%U.ab8
// CHECK:STDOUT:   %U.as_type.loc156_35.1 => constants.%U.as_type.6dc
// CHECK:STDOUT:   %DivWith.type.loc156_35.1 => constants.%DivWith.type.f5a
// CHECK:STDOUT:   %facet_type.loc156_19 => constants.%facet_type.4aa
// CHECK:STDOUT:   %.Self.frozen.loc156_37.1 => constants.%.Self.frozen.cca
// CHECK:STDOUT:   %require_complete.loc156 => constants.%require_complete.350
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.569
// CHECK:STDOUT:   %DivWith.assoc_type => constants.%DivWith.assoc_type.4df
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.2b2
// CHECK:STDOUT:   %rewrite.elem0.loc156_43.1 => constants.%rewrite.elem0.b59
// CHECK:STDOUT:   %Result.as_type.loc156_53.1 => constants.%Result.as_type
// CHECK:STDOUT:   %.Self => constants.%.Self.254
// CHECK:STDOUT:   %rewrite.elem0.loc156_43.2 => constants.%rewrite.elem0.b3e
// CHECK:STDOUT:   %facet_type.loc156_37 => constants.%facet_type.541
// CHECK:STDOUT:   %pattern_type.loc156 => constants.%pattern_type.97e
// CHECK:STDOUT:   %T.patt.loc156_4.2 => constants.%T.patt.645
// CHECK:STDOUT:   %T.loc156_4.1 => constants.%T.6d8
// CHECK:STDOUT:   %pattern_type.loc157_16 => constants.%pattern_type.c94db8.1
// CHECK:STDOUT:   %result.param_patt.loc157_16.2 => constants.%result.param_patt.0f6
// CHECK:STDOUT:   %result.patt.loc157_16.2 => constants.%result.patt.19f1bd.1
// CHECK:STDOUT:   %T.as_type.loc157_29.1 => constants.%T.as_type.78e
// CHECK:STDOUT:   %pattern_type.loc157_27 => constants.%pattern_type.8b0
// CHECK:STDOUT:   %x.param_patt.loc157_27.2 => constants.%x.param_patt.b68
// CHECK:STDOUT:   %x.patt.loc157_27.2 => constants.%x.patt.b78
// CHECK:STDOUT:   %pattern_type.loc157_33 => constants.%pattern_type.87e
// CHECK:STDOUT:   %y.param_patt.loc157_33.2 => constants.%y.param_patt.add
// CHECK:STDOUT:   %y.patt.loc157_33.2 => constants.%y.patt.360
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ModWith.loc168(constants.%Result, constants.%U.ab8, constants.%T.259) {
// CHECK:STDOUT:   %Result.patt.loc165_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc165_9.1 => constants.%Result
// CHECK:STDOUT:   %U.patt.loc166_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc166_4.1 => constants.%U.ab8
// CHECK:STDOUT:   %U.as_type.loc167_35.1 => constants.%U.as_type.6dc
// CHECK:STDOUT:   %ModWith.type.loc167_35.1 => constants.%ModWith.type.22c
// CHECK:STDOUT:   %facet_type.loc167_19 => constants.%facet_type.3bc
// CHECK:STDOUT:   %.Self.frozen.loc167_37.1 => constants.%.Self.frozen.dab
// CHECK:STDOUT:   %require_complete.loc167 => constants.%require_complete.1f5
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.70f
// CHECK:STDOUT:   %ModWith.assoc_type => constants.%ModWith.assoc_type.0d4
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.9fd
// CHECK:STDOUT:   %rewrite.elem0.loc167_43.1 => constants.%rewrite.elem0.5c3
// CHECK:STDOUT:   %Result.as_type.loc167_53.1 => constants.%Result.as_type
// CHECK:STDOUT:   %.Self => constants.%.Self.2e1
// CHECK:STDOUT:   %rewrite.elem0.loc167_43.2 => constants.%rewrite.elem0.1ed
// CHECK:STDOUT:   %facet_type.loc167_37 => constants.%facet_type.af7
// CHECK:STDOUT:   %pattern_type.loc167 => constants.%pattern_type.559
// CHECK:STDOUT:   %T.patt.loc167_4.2 => constants.%T.patt.521
// CHECK:STDOUT:   %T.loc167_4.1 => constants.%T.259
// CHECK:STDOUT:   %pattern_type.loc168_16 => constants.%pattern_type.c94db8.1
// CHECK:STDOUT:   %result.param_patt.loc168_16.2 => constants.%result.param_patt.0f6
// CHECK:STDOUT:   %result.patt.loc168_16.2 => constants.%result.patt.19f1bd.1
// CHECK:STDOUT:   %T.as_type.loc168_29.1 => constants.%T.as_type.db3
// CHECK:STDOUT:   %pattern_type.loc168_27 => constants.%pattern_type.918
// CHECK:STDOUT:   %x.param_patt.loc168_27.2 => constants.%x.param_patt.be1
// CHECK:STDOUT:   %x.patt.loc168_27.2 => constants.%x.patt.4ad
// CHECK:STDOUT:   %pattern_type.loc168_33 => constants.%pattern_type.87e
// CHECK:STDOUT:   %y.param_patt.loc168_33.2 => constants.%y.param_patt.add
// CHECK:STDOUT:   %y.patt.loc168_33.2 => constants.%y.patt.360
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AddWith.loc124(constants.%Destroy.facet.8bb, constants.%Destroy.facet.8bb, constants.%facet_value.bfc) {
// CHECK:STDOUT:   %Result.patt.loc121_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc121_9.1 => constants.%Destroy.facet.8bb
// CHECK:STDOUT:   %U.patt.loc122_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc122_4.1 => constants.%Destroy.facet.8bb
// CHECK:STDOUT:   %U.as_type.loc123_35.1 => constants.%Int16
// CHECK:STDOUT:   %AddWith.type.loc123_35.1 => constants.%AddWith.type.906
// CHECK:STDOUT:   %facet_type.loc123_19 => constants.%facet_type.952
// CHECK:STDOUT:   %.Self.frozen.loc123_37.1 => constants.%.Self.frozen.8f3
// CHECK:STDOUT:   %require_complete.loc123 => constants.%complete_type.b14
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.3f0
// CHECK:STDOUT:   %AddWith.assoc_type => constants.%AddWith.assoc_type.86e
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.5d0
// CHECK:STDOUT:   %rewrite.elem0.loc123_43.1 => constants.%rewrite.elem0.91a
// CHECK:STDOUT:   %Result.as_type.loc123_53.1 => constants.%Int16
// CHECK:STDOUT:   %.Self => constants.%.Self.702
// CHECK:STDOUT:   %rewrite.elem0.loc123_43.2 => constants.%rewrite.elem0.5ee
// CHECK:STDOUT:   %facet_type.loc123_37 => constants.%facet_type.1c0
// CHECK:STDOUT:   %pattern_type.loc123 => constants.%pattern_type.d13
// CHECK:STDOUT:   %T.patt.loc123_4.2 => constants.%T.patt.d02
// CHECK:STDOUT:   %T.loc123_4.1 => constants.%facet_value.bfc
// CHECK:STDOUT:   %pattern_type.loc124_16 => constants.%pattern_type.785
// CHECK:STDOUT:   %result.param_patt.loc124_16.2 => constants.%result.param_patt.be6
// CHECK:STDOUT:   %result.patt.loc124_16.2 => constants.%result.patt.a31
// CHECK:STDOUT:   %T.as_type.loc124_29.1 => constants.%i16
// CHECK:STDOUT:   %pattern_type.loc124_27 => constants.%pattern_type.9bc
// CHECK:STDOUT:   %x.param_patt.loc124_27.2 => constants.%x.param_patt.77a
// CHECK:STDOUT:   %x.patt.loc124_27.2 => constants.%x.patt.9b0
// CHECK:STDOUT:   %pattern_type.loc124_33 => constants.%pattern_type.785
// CHECK:STDOUT:   %y.param_patt.loc124_33.2 => constants.%y.param_patt.418
// CHECK:STDOUT:   %y.patt.loc124_33.2 => constants.%y.patt.890
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc124_16 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc124_27 => constants.%complete_type.2da
// CHECK:STDOUT:   %require_complete.loc124_33 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc126 => constants.%complete_type.aad
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.c92
// CHECK:STDOUT:   %AddWith.lookup_impl_witness => constants.%custom_witness.cba
// CHECK:STDOUT:   %AddWith.facet => constants.%AddWith.facet.e58
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type => constants.%AddWith.WithSelf.Op.type.d85
// CHECK:STDOUT:   %.loc126_5.6 => constants.%.ac3
// CHECK:STDOUT:   %impl.elem1.loc126_5.2 => constants.%Op.72717c.1
// CHECK:STDOUT:   %specific_impl_fn.loc126_5.2 => constants.%Op.72717c.1
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.6d6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SubWith.loc135(constants.%Destroy.facet.8bb, constants.%Destroy.facet.8bb, constants.%facet_value.ddc) {
// CHECK:STDOUT:   %Result.patt.loc132_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc132_9.1 => constants.%Destroy.facet.8bb
// CHECK:STDOUT:   %U.patt.loc133_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc133_4.1 => constants.%Destroy.facet.8bb
// CHECK:STDOUT:   %U.as_type.loc134_35.1 => constants.%Int16
// CHECK:STDOUT:   %SubWith.type.loc134_35.1 => constants.%SubWith.type.c22
// CHECK:STDOUT:   %facet_type.loc134_19 => constants.%facet_type.f40
// CHECK:STDOUT:   %.Self.frozen.loc134_37.1 => constants.%.Self.frozen.34e
// CHECK:STDOUT:   %require_complete.loc134 => constants.%complete_type.a9f
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.c84
// CHECK:STDOUT:   %SubWith.assoc_type => constants.%SubWith.assoc_type.dd6
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.311
// CHECK:STDOUT:   %rewrite.elem0.loc134_43.1 => constants.%rewrite.elem0.47f
// CHECK:STDOUT:   %Result.as_type.loc134_53.1 => constants.%Int16
// CHECK:STDOUT:   %.Self => constants.%.Self.2d7
// CHECK:STDOUT:   %rewrite.elem0.loc134_43.2 => constants.%rewrite.elem0.fd2
// CHECK:STDOUT:   %facet_type.loc134_37 => constants.%facet_type.2f9
// CHECK:STDOUT:   %pattern_type.loc134 => constants.%pattern_type.c03
// CHECK:STDOUT:   %T.patt.loc134_4.2 => constants.%T.patt.509
// CHECK:STDOUT:   %T.loc134_4.1 => constants.%facet_value.ddc
// CHECK:STDOUT:   %pattern_type.loc135_16 => constants.%pattern_type.785
// CHECK:STDOUT:   %result.param_patt.loc135_16.2 => constants.%result.param_patt.be6
// CHECK:STDOUT:   %result.patt.loc135_16.2 => constants.%result.patt.a31
// CHECK:STDOUT:   %T.as_type.loc135_29.1 => constants.%i16
// CHECK:STDOUT:   %pattern_type.loc135_27 => constants.%pattern_type.9bc
// CHECK:STDOUT:   %x.param_patt.loc135_27.2 => constants.%x.param_patt.77a
// CHECK:STDOUT:   %x.patt.loc135_27.2 => constants.%x.patt.9b0
// CHECK:STDOUT:   %pattern_type.loc135_33 => constants.%pattern_type.785
// CHECK:STDOUT:   %y.param_patt.loc135_33.2 => constants.%y.param_patt.418
// CHECK:STDOUT:   %y.patt.loc135_33.2 => constants.%y.patt.890
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc135_16 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc135_27 => constants.%complete_type.2da
// CHECK:STDOUT:   %require_complete.loc135_33 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc137 => constants.%complete_type.191
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.c67
// CHECK:STDOUT:   %SubWith.lookup_impl_witness => constants.%custom_witness.354
// CHECK:STDOUT:   %SubWith.facet => constants.%SubWith.facet.39f
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type => constants.%SubWith.WithSelf.Op.type.5bb7
// CHECK:STDOUT:   %.loc137_5.6 => constants.%.d55
// CHECK:STDOUT:   %impl.elem1.loc137_5.2 => constants.%Op.72717c.2
// CHECK:STDOUT:   %specific_impl_fn.loc137_5.2 => constants.%Op.72717c.2
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.6d6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @MulWith.loc146(constants.%Destroy.facet.8bb, constants.%Destroy.facet.8bb, constants.%facet_value.fb9) {
// CHECK:STDOUT:   %Result.patt.loc143_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc143_9.1 => constants.%Destroy.facet.8bb
// CHECK:STDOUT:   %U.patt.loc144_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc144_4.1 => constants.%Destroy.facet.8bb
// CHECK:STDOUT:   %U.as_type.loc145_35.1 => constants.%Int16
// CHECK:STDOUT:   %MulWith.type.loc145_35.1 => constants.%MulWith.type.eb4
// CHECK:STDOUT:   %facet_type.loc145_19 => constants.%facet_type.10b
// CHECK:STDOUT:   %.Self.frozen.loc145_37.1 => constants.%.Self.frozen.721
// CHECK:STDOUT:   %require_complete.loc145 => constants.%complete_type.94a
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.a46
// CHECK:STDOUT:   %MulWith.assoc_type => constants.%MulWith.assoc_type.4c3
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.185
// CHECK:STDOUT:   %rewrite.elem0.loc145_43.1 => constants.%rewrite.elem0.870
// CHECK:STDOUT:   %Result.as_type.loc145_53.1 => constants.%Int16
// CHECK:STDOUT:   %.Self => constants.%.Self.619
// CHECK:STDOUT:   %rewrite.elem0.loc145_43.2 => constants.%rewrite.elem0.af0
// CHECK:STDOUT:   %facet_type.loc145_37 => constants.%facet_type.608
// CHECK:STDOUT:   %pattern_type.loc145 => constants.%pattern_type.b78
// CHECK:STDOUT:   %T.patt.loc145_4.2 => constants.%T.patt.0e8
// CHECK:STDOUT:   %T.loc145_4.1 => constants.%facet_value.fb9
// CHECK:STDOUT:   %pattern_type.loc146_16 => constants.%pattern_type.785
// CHECK:STDOUT:   %result.param_patt.loc146_16.2 => constants.%result.param_patt.be6
// CHECK:STDOUT:   %result.patt.loc146_16.2 => constants.%result.patt.a31
// CHECK:STDOUT:   %T.as_type.loc146_29.1 => constants.%i16
// CHECK:STDOUT:   %pattern_type.loc146_27 => constants.%pattern_type.9bc
// CHECK:STDOUT:   %x.param_patt.loc146_27.2 => constants.%x.param_patt.77a
// CHECK:STDOUT:   %x.patt.loc146_27.2 => constants.%x.patt.9b0
// CHECK:STDOUT:   %pattern_type.loc146_33 => constants.%pattern_type.785
// CHECK:STDOUT:   %y.param_patt.loc146_33.2 => constants.%y.param_patt.418
// CHECK:STDOUT:   %y.patt.loc146_33.2 => constants.%y.patt.890
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc146_16 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc146_27 => constants.%complete_type.2da
// CHECK:STDOUT:   %require_complete.loc146_33 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc148 => constants.%complete_type.13c
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.717
// CHECK:STDOUT:   %MulWith.lookup_impl_witness => constants.%custom_witness.3c3
// CHECK:STDOUT:   %MulWith.facet => constants.%MulWith.facet.1af
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type => constants.%MulWith.WithSelf.Op.type.137
// CHECK:STDOUT:   %.loc148_5.6 => constants.%.a81
// CHECK:STDOUT:   %impl.elem1.loc148_5.2 => constants.%Op.72717c.3
// CHECK:STDOUT:   %specific_impl_fn.loc148_5.2 => constants.%Op.72717c.3
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.6d6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @DivWith.loc157(constants.%Destroy.facet.8bb, constants.%Destroy.facet.8bb, constants.%facet_value.fab) {
// CHECK:STDOUT:   %Result.patt.loc154_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc154_9.1 => constants.%Destroy.facet.8bb
// CHECK:STDOUT:   %U.patt.loc155_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc155_4.1 => constants.%Destroy.facet.8bb
// CHECK:STDOUT:   %U.as_type.loc156_35.1 => constants.%Int16
// CHECK:STDOUT:   %DivWith.type.loc156_35.1 => constants.%DivWith.type.074
// CHECK:STDOUT:   %facet_type.loc156_19 => constants.%facet_type.9fb
// CHECK:STDOUT:   %.Self.frozen.loc156_37.1 => constants.%.Self.frozen.140
// CHECK:STDOUT:   %require_complete.loc156 => constants.%complete_type.7c9
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.7c6
// CHECK:STDOUT:   %DivWith.assoc_type => constants.%DivWith.assoc_type.712
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.f46
// CHECK:STDOUT:   %rewrite.elem0.loc156_43.1 => constants.%rewrite.elem0.702
// CHECK:STDOUT:   %Result.as_type.loc156_53.1 => constants.%Int16
// CHECK:STDOUT:   %.Self => constants.%.Self.ac8
// CHECK:STDOUT:   %rewrite.elem0.loc156_43.2 => constants.%rewrite.elem0.68b
// CHECK:STDOUT:   %facet_type.loc156_37 => constants.%facet_type.1a7
// CHECK:STDOUT:   %pattern_type.loc156 => constants.%pattern_type.c11
// CHECK:STDOUT:   %T.patt.loc156_4.2 => constants.%T.patt.022
// CHECK:STDOUT:   %T.loc156_4.1 => constants.%facet_value.fab
// CHECK:STDOUT:   %pattern_type.loc157_16 => constants.%pattern_type.785
// CHECK:STDOUT:   %result.param_patt.loc157_16.2 => constants.%result.param_patt.be6
// CHECK:STDOUT:   %result.patt.loc157_16.2 => constants.%result.patt.a31
// CHECK:STDOUT:   %T.as_type.loc157_29.1 => constants.%i16
// CHECK:STDOUT:   %pattern_type.loc157_27 => constants.%pattern_type.9bc
// CHECK:STDOUT:   %x.param_patt.loc157_27.2 => constants.%x.param_patt.77a
// CHECK:STDOUT:   %x.patt.loc157_27.2 => constants.%x.patt.9b0
// CHECK:STDOUT:   %pattern_type.loc157_33 => constants.%pattern_type.785
// CHECK:STDOUT:   %y.param_patt.loc157_33.2 => constants.%y.param_patt.418
// CHECK:STDOUT:   %y.patt.loc157_33.2 => constants.%y.patt.890
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc157_16 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc157_27 => constants.%complete_type.2da
// CHECK:STDOUT:   %require_complete.loc157_33 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc159 => constants.%complete_type.279
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.ab0
// CHECK:STDOUT:   %DivWith.lookup_impl_witness => constants.%custom_witness.8d0
// CHECK:STDOUT:   %DivWith.facet => constants.%DivWith.facet.1f7
// CHECK:STDOUT:   %DivWith.WithSelf.Op.type => constants.%DivWith.WithSelf.Op.type.9a8
// CHECK:STDOUT:   %.loc159_5.6 => constants.%.ff9
// CHECK:STDOUT:   %impl.elem1.loc159_5.2 => constants.%Op.72717c.4
// CHECK:STDOUT:   %specific_impl_fn.loc159_5.2 => constants.%Op.72717c.4
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.6d6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ModWith.loc168(constants.%Destroy.facet.8bb, constants.%Destroy.facet.8bb, constants.%facet_value.054) {
// CHECK:STDOUT:   %Result.patt.loc165_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc165_9.1 => constants.%Destroy.facet.8bb
// CHECK:STDOUT:   %U.patt.loc166_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc166_4.1 => constants.%Destroy.facet.8bb
// CHECK:STDOUT:   %U.as_type.loc167_35.1 => constants.%Int16
// CHECK:STDOUT:   %ModWith.type.loc167_35.1 => constants.%ModWith.type.631
// CHECK:STDOUT:   %facet_type.loc167_19 => constants.%facet_type.cca
// CHECK:STDOUT:   %.Self.frozen.loc167_37.1 => constants.%.Self.frozen.3b2
// CHECK:STDOUT:   %require_complete.loc167 => constants.%complete_type.90e
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.95c
// CHECK:STDOUT:   %ModWith.assoc_type => constants.%ModWith.assoc_type.5f6
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.ccb
// CHECK:STDOUT:   %rewrite.elem0.loc167_43.1 => constants.%rewrite.elem0.ebe
// CHECK:STDOUT:   %Result.as_type.loc167_53.1 => constants.%Int16
// CHECK:STDOUT:   %.Self => constants.%.Self.b07
// CHECK:STDOUT:   %rewrite.elem0.loc167_43.2 => constants.%rewrite.elem0.c8f
// CHECK:STDOUT:   %facet_type.loc167_37 => constants.%facet_type.4fc
// CHECK:STDOUT:   %pattern_type.loc167 => constants.%pattern_type.34d
// CHECK:STDOUT:   %T.patt.loc167_4.2 => constants.%T.patt.807
// CHECK:STDOUT:   %T.loc167_4.1 => constants.%facet_value.054
// CHECK:STDOUT:   %pattern_type.loc168_16 => constants.%pattern_type.785
// CHECK:STDOUT:   %result.param_patt.loc168_16.2 => constants.%result.param_patt.be6
// CHECK:STDOUT:   %result.patt.loc168_16.2 => constants.%result.patt.a31
// CHECK:STDOUT:   %T.as_type.loc168_29.1 => constants.%i16
// CHECK:STDOUT:   %pattern_type.loc168_27 => constants.%pattern_type.9bc
// CHECK:STDOUT:   %x.param_patt.loc168_27.2 => constants.%x.param_patt.77a
// CHECK:STDOUT:   %x.patt.loc168_27.2 => constants.%x.patt.9b0
// CHECK:STDOUT:   %pattern_type.loc168_33 => constants.%pattern_type.785
// CHECK:STDOUT:   %y.param_patt.loc168_33.2 => constants.%y.param_patt.418
// CHECK:STDOUT:   %y.patt.loc168_33.2 => constants.%y.patt.890
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc168_16 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc168_27 => constants.%complete_type.2da
// CHECK:STDOUT:   %require_complete.loc168_33 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc170 => constants.%complete_type.8ee
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.cbd
// CHECK:STDOUT:   %ModWith.lookup_impl_witness => constants.%custom_witness.169
// CHECK:STDOUT:   %ModWith.facet => constants.%ModWith.facet.7f5
// CHECK:STDOUT:   %ModWith.WithSelf.Op.type => constants.%ModWith.WithSelf.Op.type.495
// CHECK:STDOUT:   %.loc170_5.6 => constants.%.220
// CHECK:STDOUT:   %impl.elem1.loc170_5.2 => constants.%Op.72717c.5
// CHECK:STDOUT:   %specific_impl_fn.loc170_5.2 => constants.%Op.72717c.5
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.6d6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AddWith.loc124(constants.%Destroy.facet.8bb, constants.%Destroy.facet.7d5, constants.%facet_value.98d) {
// CHECK:STDOUT:   %Result.patt.loc121_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc121_9.1 => constants.%Destroy.facet.8bb
// CHECK:STDOUT:   %U.patt.loc122_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc122_4.1 => constants.%Destroy.facet.7d5
// CHECK:STDOUT:   %U.as_type.loc123_35.1 => constants.%i16
// CHECK:STDOUT:   %AddWith.type.loc123_35.1 => constants.%AddWith.type.73c
// CHECK:STDOUT:   %facet_type.loc123_19 => constants.%facet_type.a95
// CHECK:STDOUT:   %.Self.frozen.loc123_37.1 => constants.%.Self.frozen.df5
// CHECK:STDOUT:   %require_complete.loc123 => constants.%complete_type.4d6
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.697
// CHECK:STDOUT:   %AddWith.assoc_type => constants.%AddWith.assoc_type.18f
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.507
// CHECK:STDOUT:   %rewrite.elem0.loc123_43.1 => constants.%rewrite.elem0.6b4
// CHECK:STDOUT:   %Result.as_type.loc123_53.1 => constants.%Int16
// CHECK:STDOUT:   %.Self => constants.%.Self.5f4
// CHECK:STDOUT:   %rewrite.elem0.loc123_43.2 => constants.%rewrite.elem0.ddc
// CHECK:STDOUT:   %facet_type.loc123_37 => constants.%facet_type.722
// CHECK:STDOUT:   %pattern_type.loc123 => constants.%pattern_type.cac
// CHECK:STDOUT:   %T.patt.loc123_4.2 => constants.%T.patt.fe9
// CHECK:STDOUT:   %T.loc123_4.1 => constants.%facet_value.98d
// CHECK:STDOUT:   %pattern_type.loc124_16 => constants.%pattern_type.785
// CHECK:STDOUT:   %result.param_patt.loc124_16.2 => constants.%result.param_patt.be6
// CHECK:STDOUT:   %result.patt.loc124_16.2 => constants.%result.patt.a31
// CHECK:STDOUT:   %T.as_type.loc124_29.1 => constants.%Int16
// CHECK:STDOUT:   %pattern_type.loc124_27 => constants.%pattern_type.785
// CHECK:STDOUT:   %x.param_patt.loc124_27.2 => constants.%x.param_patt.3b0
// CHECK:STDOUT:   %x.patt.loc124_27.2 => constants.%x.patt.869
// CHECK:STDOUT:   %pattern_type.loc124_33 => constants.%pattern_type.9bc
// CHECK:STDOUT:   %y.param_patt.loc124_33.2 => constants.%y.param_patt.322
// CHECK:STDOUT:   %y.patt.loc124_33.2 => constants.%y.patt.a3a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc124_16 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc124_27 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc124_33 => constants.%complete_type.2da
// CHECK:STDOUT:   %require_complete.loc126 => constants.%complete_type.425
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.220
// CHECK:STDOUT:   %AddWith.lookup_impl_witness => constants.%custom_witness.95f
// CHECK:STDOUT:   %AddWith.facet => constants.%AddWith.facet.dd9
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type => constants.%AddWith.WithSelf.Op.type.eb6
// CHECK:STDOUT:   %.loc126_5.6 => constants.%.11c
// CHECK:STDOUT:   %impl.elem1.loc126_5.2 => constants.%Int16.Op.a4e48d.1
// CHECK:STDOUT:   %specific_impl_fn.loc126_5.2 => constants.%Int16.Op.a4e48d.1
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.6d6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SubWith.loc135(constants.%Destroy.facet.8bb, constants.%Destroy.facet.7d5, constants.%facet_value.e3e) {
// CHECK:STDOUT:   %Result.patt.loc132_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc132_9.1 => constants.%Destroy.facet.8bb
// CHECK:STDOUT:   %U.patt.loc133_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc133_4.1 => constants.%Destroy.facet.7d5
// CHECK:STDOUT:   %U.as_type.loc134_35.1 => constants.%i16
// CHECK:STDOUT:   %SubWith.type.loc134_35.1 => constants.%SubWith.type.6cb
// CHECK:STDOUT:   %facet_type.loc134_19 => constants.%facet_type.19d
// CHECK:STDOUT:   %.Self.frozen.loc134_37.1 => constants.%.Self.frozen.214
// CHECK:STDOUT:   %require_complete.loc134 => constants.%complete_type.28b
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.4d2
// CHECK:STDOUT:   %SubWith.assoc_type => constants.%SubWith.assoc_type.9c3
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.d89
// CHECK:STDOUT:   %rewrite.elem0.loc134_43.1 => constants.%rewrite.elem0.1b8
// CHECK:STDOUT:   %Result.as_type.loc134_53.1 => constants.%Int16
// CHECK:STDOUT:   %.Self => constants.%.Self.f2d
// CHECK:STDOUT:   %rewrite.elem0.loc134_43.2 => constants.%rewrite.elem0.e1e
// CHECK:STDOUT:   %facet_type.loc134_37 => constants.%facet_type.d7b
// CHECK:STDOUT:   %pattern_type.loc134 => constants.%pattern_type.80e
// CHECK:STDOUT:   %T.patt.loc134_4.2 => constants.%T.patt.7f8
// CHECK:STDOUT:   %T.loc134_4.1 => constants.%facet_value.e3e
// CHECK:STDOUT:   %pattern_type.loc135_16 => constants.%pattern_type.785
// CHECK:STDOUT:   %result.param_patt.loc135_16.2 => constants.%result.param_patt.be6
// CHECK:STDOUT:   %result.patt.loc135_16.2 => constants.%result.patt.a31
// CHECK:STDOUT:   %T.as_type.loc135_29.1 => constants.%Int16
// CHECK:STDOUT:   %pattern_type.loc135_27 => constants.%pattern_type.785
// CHECK:STDOUT:   %x.param_patt.loc135_27.2 => constants.%x.param_patt.3b0
// CHECK:STDOUT:   %x.patt.loc135_27.2 => constants.%x.patt.869
// CHECK:STDOUT:   %pattern_type.loc135_33 => constants.%pattern_type.9bc
// CHECK:STDOUT:   %y.param_patt.loc135_33.2 => constants.%y.param_patt.322
// CHECK:STDOUT:   %y.patt.loc135_33.2 => constants.%y.patt.a3a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc135_16 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc135_27 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc135_33 => constants.%complete_type.2da
// CHECK:STDOUT:   %require_complete.loc137 => constants.%complete_type.800
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.7ea
// CHECK:STDOUT:   %SubWith.lookup_impl_witness => constants.%custom_witness.422
// CHECK:STDOUT:   %SubWith.facet => constants.%SubWith.facet.40f
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type => constants.%SubWith.WithSelf.Op.type.01c
// CHECK:STDOUT:   %.loc137_5.6 => constants.%.90e
// CHECK:STDOUT:   %impl.elem1.loc137_5.2 => constants.%Int16.Op.a4e48d.2
// CHECK:STDOUT:   %specific_impl_fn.loc137_5.2 => constants.%Int16.Op.a4e48d.2
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.6d6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @MulWith.loc146(constants.%Destroy.facet.8bb, constants.%Destroy.facet.7d5, constants.%facet_value.10e) {
// CHECK:STDOUT:   %Result.patt.loc143_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc143_9.1 => constants.%Destroy.facet.8bb
// CHECK:STDOUT:   %U.patt.loc144_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc144_4.1 => constants.%Destroy.facet.7d5
// CHECK:STDOUT:   %U.as_type.loc145_35.1 => constants.%i16
// CHECK:STDOUT:   %MulWith.type.loc145_35.1 => constants.%MulWith.type.d26
// CHECK:STDOUT:   %facet_type.loc145_19 => constants.%facet_type.657
// CHECK:STDOUT:   %.Self.frozen.loc145_37.1 => constants.%.Self.frozen.8ac
// CHECK:STDOUT:   %require_complete.loc145 => constants.%complete_type.680
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.33c
// CHECK:STDOUT:   %MulWith.assoc_type => constants.%MulWith.assoc_type.34c
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.cf0
// CHECK:STDOUT:   %rewrite.elem0.loc145_43.1 => constants.%rewrite.elem0.7dd
// CHECK:STDOUT:   %Result.as_type.loc145_53.1 => constants.%Int16
// CHECK:STDOUT:   %.Self => constants.%.Self.038
// CHECK:STDOUT:   %rewrite.elem0.loc145_43.2 => constants.%rewrite.elem0.50e
// CHECK:STDOUT:   %facet_type.loc145_37 => constants.%facet_type.1c8
// CHECK:STDOUT:   %pattern_type.loc145 => constants.%pattern_type.407
// CHECK:STDOUT:   %T.patt.loc145_4.2 => constants.%T.patt.014
// CHECK:STDOUT:   %T.loc145_4.1 => constants.%facet_value.10e
// CHECK:STDOUT:   %pattern_type.loc146_16 => constants.%pattern_type.785
// CHECK:STDOUT:   %result.param_patt.loc146_16.2 => constants.%result.param_patt.be6
// CHECK:STDOUT:   %result.patt.loc146_16.2 => constants.%result.patt.a31
// CHECK:STDOUT:   %T.as_type.loc146_29.1 => constants.%Int16
// CHECK:STDOUT:   %pattern_type.loc146_27 => constants.%pattern_type.785
// CHECK:STDOUT:   %x.param_patt.loc146_27.2 => constants.%x.param_patt.3b0
// CHECK:STDOUT:   %x.patt.loc146_27.2 => constants.%x.patt.869
// CHECK:STDOUT:   %pattern_type.loc146_33 => constants.%pattern_type.9bc
// CHECK:STDOUT:   %y.param_patt.loc146_33.2 => constants.%y.param_patt.322
// CHECK:STDOUT:   %y.patt.loc146_33.2 => constants.%y.patt.a3a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc146_16 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc146_27 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc146_33 => constants.%complete_type.2da
// CHECK:STDOUT:   %require_complete.loc148 => constants.%complete_type.422
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.92d
// CHECK:STDOUT:   %MulWith.lookup_impl_witness => constants.%custom_witness.5b0
// CHECK:STDOUT:   %MulWith.facet => constants.%MulWith.facet.565
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type => constants.%MulWith.WithSelf.Op.type.3a5
// CHECK:STDOUT:   %.loc148_5.6 => constants.%.36d
// CHECK:STDOUT:   %impl.elem1.loc148_5.2 => constants.%Int16.Op.a4e48d.3
// CHECK:STDOUT:   %specific_impl_fn.loc148_5.2 => constants.%Int16.Op.a4e48d.3
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.6d6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @DivWith.loc157(constants.%Destroy.facet.8bb, constants.%Destroy.facet.7d5, constants.%facet_value.c5a) {
// CHECK:STDOUT:   %Result.patt.loc154_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc154_9.1 => constants.%Destroy.facet.8bb
// CHECK:STDOUT:   %U.patt.loc155_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc155_4.1 => constants.%Destroy.facet.7d5
// CHECK:STDOUT:   %U.as_type.loc156_35.1 => constants.%i16
// CHECK:STDOUT:   %DivWith.type.loc156_35.1 => constants.%DivWith.type.b4a
// CHECK:STDOUT:   %facet_type.loc156_19 => constants.%facet_type.567
// CHECK:STDOUT:   %.Self.frozen.loc156_37.1 => constants.%.Self.frozen.599
// CHECK:STDOUT:   %require_complete.loc156 => constants.%complete_type.e3a
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.49b
// CHECK:STDOUT:   %DivWith.assoc_type => constants.%DivWith.assoc_type.5a4
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.c0b
// CHECK:STDOUT:   %rewrite.elem0.loc156_43.1 => constants.%rewrite.elem0.2df
// CHECK:STDOUT:   %Result.as_type.loc156_53.1 => constants.%Int16
// CHECK:STDOUT:   %.Self => constants.%.Self.249
// CHECK:STDOUT:   %rewrite.elem0.loc156_43.2 => constants.%rewrite.elem0.82e
// CHECK:STDOUT:   %facet_type.loc156_37 => constants.%facet_type.e69
// CHECK:STDOUT:   %pattern_type.loc156 => constants.%pattern_type.e98
// CHECK:STDOUT:   %T.patt.loc156_4.2 => constants.%T.patt.6a3
// CHECK:STDOUT:   %T.loc156_4.1 => constants.%facet_value.c5a
// CHECK:STDOUT:   %pattern_type.loc157_16 => constants.%pattern_type.785
// CHECK:STDOUT:   %result.param_patt.loc157_16.2 => constants.%result.param_patt.be6
// CHECK:STDOUT:   %result.patt.loc157_16.2 => constants.%result.patt.a31
// CHECK:STDOUT:   %T.as_type.loc157_29.1 => constants.%Int16
// CHECK:STDOUT:   %pattern_type.loc157_27 => constants.%pattern_type.785
// CHECK:STDOUT:   %x.param_patt.loc157_27.2 => constants.%x.param_patt.3b0
// CHECK:STDOUT:   %x.patt.loc157_27.2 => constants.%x.patt.869
// CHECK:STDOUT:   %pattern_type.loc157_33 => constants.%pattern_type.9bc
// CHECK:STDOUT:   %y.param_patt.loc157_33.2 => constants.%y.param_patt.322
// CHECK:STDOUT:   %y.patt.loc157_33.2 => constants.%y.patt.a3a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc157_16 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc157_27 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc157_33 => constants.%complete_type.2da
// CHECK:STDOUT:   %require_complete.loc159 => constants.%complete_type.5f6
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.f5b
// CHECK:STDOUT:   %DivWith.lookup_impl_witness => constants.%custom_witness.c05
// CHECK:STDOUT:   %DivWith.facet => constants.%DivWith.facet.dd2
// CHECK:STDOUT:   %DivWith.WithSelf.Op.type => constants.%DivWith.WithSelf.Op.type.124
// CHECK:STDOUT:   %.loc159_5.6 => constants.%.72e
// CHECK:STDOUT:   %impl.elem1.loc159_5.2 => constants.%Int16.Op.a4e48d.4
// CHECK:STDOUT:   %specific_impl_fn.loc159_5.2 => constants.%Int16.Op.a4e48d.4
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.6d6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ModWith.loc168(constants.%Destroy.facet.8bb, constants.%Destroy.facet.7d5, constants.%facet_value.6e0) {
// CHECK:STDOUT:   %Result.patt.loc165_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc165_9.1 => constants.%Destroy.facet.8bb
// CHECK:STDOUT:   %U.patt.loc166_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc166_4.1 => constants.%Destroy.facet.7d5
// CHECK:STDOUT:   %U.as_type.loc167_35.1 => constants.%i16
// CHECK:STDOUT:   %ModWith.type.loc167_35.1 => constants.%ModWith.type.d61
// CHECK:STDOUT:   %facet_type.loc167_19 => constants.%facet_type.b9f
// CHECK:STDOUT:   %.Self.frozen.loc167_37.1 => constants.%.Self.frozen.4ae
// CHECK:STDOUT:   %require_complete.loc167 => constants.%complete_type.3d3
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.ffb
// CHECK:STDOUT:   %ModWith.assoc_type => constants.%ModWith.assoc_type.0e9
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.32b
// CHECK:STDOUT:   %rewrite.elem0.loc167_43.1 => constants.%rewrite.elem0.6c0
// CHECK:STDOUT:   %Result.as_type.loc167_53.1 => constants.%Int16
// CHECK:STDOUT:   %.Self => constants.%.Self.871
// CHECK:STDOUT:   %rewrite.elem0.loc167_43.2 => constants.%rewrite.elem0.fa9d
// CHECK:STDOUT:   %facet_type.loc167_37 => constants.%facet_type.4d5
// CHECK:STDOUT:   %pattern_type.loc167 => constants.%pattern_type.4e2
// CHECK:STDOUT:   %T.patt.loc167_4.2 => constants.%T.patt.143
// CHECK:STDOUT:   %T.loc167_4.1 => constants.%facet_value.6e0
// CHECK:STDOUT:   %pattern_type.loc168_16 => constants.%pattern_type.785
// CHECK:STDOUT:   %result.param_patt.loc168_16.2 => constants.%result.param_patt.be6
// CHECK:STDOUT:   %result.patt.loc168_16.2 => constants.%result.patt.a31
// CHECK:STDOUT:   %T.as_type.loc168_29.1 => constants.%Int16
// CHECK:STDOUT:   %pattern_type.loc168_27 => constants.%pattern_type.785
// CHECK:STDOUT:   %x.param_patt.loc168_27.2 => constants.%x.param_patt.3b0
// CHECK:STDOUT:   %x.patt.loc168_27.2 => constants.%x.patt.869
// CHECK:STDOUT:   %pattern_type.loc168_33 => constants.%pattern_type.9bc
// CHECK:STDOUT:   %y.param_patt.loc168_33.2 => constants.%y.param_patt.322
// CHECK:STDOUT:   %y.patt.loc168_33.2 => constants.%y.patt.a3a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc168_16 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc168_27 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc168_33 => constants.%complete_type.2da
// CHECK:STDOUT:   %require_complete.loc170 => constants.%complete_type.b25
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.9a6
// CHECK:STDOUT:   %ModWith.lookup_impl_witness => constants.%custom_witness.a41
// CHECK:STDOUT:   %ModWith.facet => constants.%ModWith.facet.a6a
// CHECK:STDOUT:   %ModWith.WithSelf.Op.type => constants.%ModWith.WithSelf.Op.type.c64
// CHECK:STDOUT:   %.loc170_5.6 => constants.%.e8c
// CHECK:STDOUT:   %impl.elem1.loc170_5.2 => constants.%Int16.Op.a4e48d.5
// CHECK:STDOUT:   %specific_impl_fn.loc170_5.2 => constants.%Int16.Op.a4e48d.5
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.6d6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AddWith.loc124(constants.%Destroy.facet.2c6, constants.%Destroy.facet.2c6, constants.%facet_value.ef8) {
// CHECK:STDOUT:   %Result.patt.loc121_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc121_9.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.patt.loc122_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc122_4.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.as_type.loc123_35.1 => constants.%Int32
// CHECK:STDOUT:   %AddWith.type.loc123_35.1 => constants.%AddWith.type.e0b
// CHECK:STDOUT:   %facet_type.loc123_19 => constants.%facet_type.20d
// CHECK:STDOUT:   %.Self.frozen.loc123_37.1 => constants.%.Self.frozen.10b
// CHECK:STDOUT:   %require_complete.loc123 => constants.%complete_type.030
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.321
// CHECK:STDOUT:   %AddWith.assoc_type => constants.%AddWith.assoc_type.be8
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.dbe
// CHECK:STDOUT:   %rewrite.elem0.loc123_43.1 => constants.%rewrite.elem0.f56
// CHECK:STDOUT:   %Result.as_type.loc123_53.1 => constants.%Int32
// CHECK:STDOUT:   %.Self => constants.%.Self.e2a
// CHECK:STDOUT:   %rewrite.elem0.loc123_43.2 => constants.%rewrite.elem0.27b
// CHECK:STDOUT:   %facet_type.loc123_37 => constants.%facet_type.cdb
// CHECK:STDOUT:   %pattern_type.loc123 => constants.%pattern_type.3d7
// CHECK:STDOUT:   %T.patt.loc123_4.2 => constants.%T.patt.55d
// CHECK:STDOUT:   %T.loc123_4.1 => constants.%facet_value.ef8
// CHECK:STDOUT:   %pattern_type.loc124_16 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %result.param_patt.loc124_16.2 => constants.%result.param_patt.e81
// CHECK:STDOUT:   %result.patt.loc124_16.2 => constants.%result.patt.47f
// CHECK:STDOUT:   %T.as_type.loc124_29.1 => constants.%Int16
// CHECK:STDOUT:   %pattern_type.loc124_27 => constants.%pattern_type.785
// CHECK:STDOUT:   %x.param_patt.loc124_27.2 => constants.%x.param_patt.3b0
// CHECK:STDOUT:   %x.patt.loc124_27.2 => constants.%x.patt.869
// CHECK:STDOUT:   %pattern_type.loc124_33 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc124_33.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc124_33.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc124_16 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc124_27 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc124_33 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc126 => constants.%complete_type.c70
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.4c1
// CHECK:STDOUT:   %AddWith.lookup_impl_witness => constants.%custom_witness.b17
// CHECK:STDOUT:   %AddWith.facet => constants.%AddWith.facet.234
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type => constants.%AddWith.WithSelf.Op.type.9d1
// CHECK:STDOUT:   %.loc126_5.6 => constants.%.0e8
// CHECK:STDOUT:   %impl.elem1.loc126_5.2 => constants.%Int16.Op.a4e48d.6
// CHECK:STDOUT:   %specific_impl_fn.loc126_5.2 => constants.%Int16.Op.a4e48d.6
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.5df
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SubWith.loc135(constants.%Destroy.facet.2c6, constants.%Destroy.facet.2c6, constants.%facet_value.4ba) {
// CHECK:STDOUT:   %Result.patt.loc132_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc132_9.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.patt.loc133_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc133_4.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.as_type.loc134_35.1 => constants.%Int32
// CHECK:STDOUT:   %SubWith.type.loc134_35.1 => constants.%SubWith.type.090
// CHECK:STDOUT:   %facet_type.loc134_19 => constants.%facet_type.8ee
// CHECK:STDOUT:   %.Self.frozen.loc134_37.1 => constants.%.Self.frozen.35f
// CHECK:STDOUT:   %require_complete.loc134 => constants.%complete_type.3cb
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.9b7
// CHECK:STDOUT:   %SubWith.assoc_type => constants.%SubWith.assoc_type.dae
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.978
// CHECK:STDOUT:   %rewrite.elem0.loc134_43.1 => constants.%rewrite.elem0.2d7
// CHECK:STDOUT:   %Result.as_type.loc134_53.1 => constants.%Int32
// CHECK:STDOUT:   %.Self => constants.%.Self.9f1
// CHECK:STDOUT:   %rewrite.elem0.loc134_43.2 => constants.%rewrite.elem0.19f
// CHECK:STDOUT:   %facet_type.loc134_37 => constants.%facet_type.f1b
// CHECK:STDOUT:   %pattern_type.loc134 => constants.%pattern_type.701
// CHECK:STDOUT:   %T.patt.loc134_4.2 => constants.%T.patt.276
// CHECK:STDOUT:   %T.loc134_4.1 => constants.%facet_value.4ba
// CHECK:STDOUT:   %pattern_type.loc135_16 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %result.param_patt.loc135_16.2 => constants.%result.param_patt.e81
// CHECK:STDOUT:   %result.patt.loc135_16.2 => constants.%result.patt.47f
// CHECK:STDOUT:   %T.as_type.loc135_29.1 => constants.%Int16
// CHECK:STDOUT:   %pattern_type.loc135_27 => constants.%pattern_type.785
// CHECK:STDOUT:   %x.param_patt.loc135_27.2 => constants.%x.param_patt.3b0
// CHECK:STDOUT:   %x.patt.loc135_27.2 => constants.%x.patt.869
// CHECK:STDOUT:   %pattern_type.loc135_33 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc135_33.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc135_33.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc135_16 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc135_27 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc135_33 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc137 => constants.%complete_type.d79
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.3ad
// CHECK:STDOUT:   %SubWith.lookup_impl_witness => constants.%custom_witness.3908
// CHECK:STDOUT:   %SubWith.facet => constants.%SubWith.facet.8a5
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type => constants.%SubWith.WithSelf.Op.type.fa6
// CHECK:STDOUT:   %.loc137_5.6 => constants.%.1e6
// CHECK:STDOUT:   %impl.elem1.loc137_5.2 => constants.%Int16.Op.a4e48d.7
// CHECK:STDOUT:   %specific_impl_fn.loc137_5.2 => constants.%Int16.Op.a4e48d.7
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.5df
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @MulWith.loc146(constants.%Destroy.facet.2c6, constants.%Destroy.facet.2c6, constants.%facet_value.29b) {
// CHECK:STDOUT:   %Result.patt.loc143_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc143_9.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.patt.loc144_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc144_4.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.as_type.loc145_35.1 => constants.%Int32
// CHECK:STDOUT:   %MulWith.type.loc145_35.1 => constants.%MulWith.type.930
// CHECK:STDOUT:   %facet_type.loc145_19 => constants.%facet_type.c55
// CHECK:STDOUT:   %.Self.frozen.loc145_37.1 => constants.%.Self.frozen.1c5
// CHECK:STDOUT:   %require_complete.loc145 => constants.%complete_type.31f
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.190
// CHECK:STDOUT:   %MulWith.assoc_type => constants.%MulWith.assoc_type.ab1
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.47f
// CHECK:STDOUT:   %rewrite.elem0.loc145_43.1 => constants.%rewrite.elem0.0ea
// CHECK:STDOUT:   %Result.as_type.loc145_53.1 => constants.%Int32
// CHECK:STDOUT:   %.Self => constants.%.Self.bdb
// CHECK:STDOUT:   %rewrite.elem0.loc145_43.2 => constants.%rewrite.elem0.ebd
// CHECK:STDOUT:   %facet_type.loc145_37 => constants.%facet_type.8f0
// CHECK:STDOUT:   %pattern_type.loc145 => constants.%pattern_type.e2e
// CHECK:STDOUT:   %T.patt.loc145_4.2 => constants.%T.patt.10a
// CHECK:STDOUT:   %T.loc145_4.1 => constants.%facet_value.29b
// CHECK:STDOUT:   %pattern_type.loc146_16 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %result.param_patt.loc146_16.2 => constants.%result.param_patt.e81
// CHECK:STDOUT:   %result.patt.loc146_16.2 => constants.%result.patt.47f
// CHECK:STDOUT:   %T.as_type.loc146_29.1 => constants.%Int16
// CHECK:STDOUT:   %pattern_type.loc146_27 => constants.%pattern_type.785
// CHECK:STDOUT:   %x.param_patt.loc146_27.2 => constants.%x.param_patt.3b0
// CHECK:STDOUT:   %x.patt.loc146_27.2 => constants.%x.patt.869
// CHECK:STDOUT:   %pattern_type.loc146_33 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc146_33.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc146_33.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc146_16 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc146_27 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc146_33 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc148 => constants.%complete_type.7e8
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.4c9
// CHECK:STDOUT:   %MulWith.lookup_impl_witness => constants.%custom_witness.fa7
// CHECK:STDOUT:   %MulWith.facet => constants.%MulWith.facet.9b2
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type => constants.%MulWith.WithSelf.Op.type.cd7
// CHECK:STDOUT:   %.loc148_5.6 => constants.%.f4c
// CHECK:STDOUT:   %impl.elem1.loc148_5.2 => constants.%Int16.Op.a4e48d.8
// CHECK:STDOUT:   %specific_impl_fn.loc148_5.2 => constants.%Int16.Op.a4e48d.8
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.5df
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @DivWith.loc157(constants.%Destroy.facet.2c6, constants.%Destroy.facet.2c6, constants.%facet_value.fe1) {
// CHECK:STDOUT:   %Result.patt.loc154_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc154_9.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.patt.loc155_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc155_4.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.as_type.loc156_35.1 => constants.%Int32
// CHECK:STDOUT:   %DivWith.type.loc156_35.1 => constants.%DivWith.type.937
// CHECK:STDOUT:   %facet_type.loc156_19 => constants.%facet_type.6ed
// CHECK:STDOUT:   %.Self.frozen.loc156_37.1 => constants.%.Self.frozen.958
// CHECK:STDOUT:   %require_complete.loc156 => constants.%complete_type.fdd
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.0f4
// CHECK:STDOUT:   %DivWith.assoc_type => constants.%DivWith.assoc_type.22f
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.1f1
// CHECK:STDOUT:   %rewrite.elem0.loc156_43.1 => constants.%rewrite.elem0.6c5
// CHECK:STDOUT:   %Result.as_type.loc156_53.1 => constants.%Int32
// CHECK:STDOUT:   %.Self => constants.%.Self.e69
// CHECK:STDOUT:   %rewrite.elem0.loc156_43.2 => constants.%rewrite.elem0.c95
// CHECK:STDOUT:   %facet_type.loc156_37 => constants.%facet_type.741
// CHECK:STDOUT:   %pattern_type.loc156 => constants.%pattern_type.3bc
// CHECK:STDOUT:   %T.patt.loc156_4.2 => constants.%T.patt.893
// CHECK:STDOUT:   %T.loc156_4.1 => constants.%facet_value.fe1
// CHECK:STDOUT:   %pattern_type.loc157_16 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %result.param_patt.loc157_16.2 => constants.%result.param_patt.e81
// CHECK:STDOUT:   %result.patt.loc157_16.2 => constants.%result.patt.47f
// CHECK:STDOUT:   %T.as_type.loc157_29.1 => constants.%Int16
// CHECK:STDOUT:   %pattern_type.loc157_27 => constants.%pattern_type.785
// CHECK:STDOUT:   %x.param_patt.loc157_27.2 => constants.%x.param_patt.3b0
// CHECK:STDOUT:   %x.patt.loc157_27.2 => constants.%x.patt.869
// CHECK:STDOUT:   %pattern_type.loc157_33 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc157_33.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc157_33.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc157_16 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc157_27 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc157_33 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc159 => constants.%complete_type.3d5
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.402
// CHECK:STDOUT:   %DivWith.lookup_impl_witness => constants.%custom_witness.579
// CHECK:STDOUT:   %DivWith.facet => constants.%DivWith.facet.b44
// CHECK:STDOUT:   %DivWith.WithSelf.Op.type => constants.%DivWith.WithSelf.Op.type.767
// CHECK:STDOUT:   %.loc159_5.6 => constants.%.42f
// CHECK:STDOUT:   %impl.elem1.loc159_5.2 => constants.%Int16.Op.a4e48d.9
// CHECK:STDOUT:   %specific_impl_fn.loc159_5.2 => constants.%Int16.Op.a4e48d.9
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.5df
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ModWith.loc168(constants.%Destroy.facet.2c6, constants.%Destroy.facet.2c6, constants.%facet_value.5ca) {
// CHECK:STDOUT:   %Result.patt.loc165_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc165_9.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.patt.loc166_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc166_4.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.as_type.loc167_35.1 => constants.%Int32
// CHECK:STDOUT:   %ModWith.type.loc167_35.1 => constants.%ModWith.type.a4b
// CHECK:STDOUT:   %facet_type.loc167_19 => constants.%facet_type.6fe
// CHECK:STDOUT:   %.Self.frozen.loc167_37.1 => constants.%.Self.frozen.a98
// CHECK:STDOUT:   %require_complete.loc167 => constants.%complete_type.8ab
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.920
// CHECK:STDOUT:   %ModWith.assoc_type => constants.%ModWith.assoc_type.021
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.3d8
// CHECK:STDOUT:   %rewrite.elem0.loc167_43.1 => constants.%rewrite.elem0.c57
// CHECK:STDOUT:   %Result.as_type.loc167_53.1 => constants.%Int32
// CHECK:STDOUT:   %.Self => constants.%.Self.6e5
// CHECK:STDOUT:   %rewrite.elem0.loc167_43.2 => constants.%rewrite.elem0.357b
// CHECK:STDOUT:   %facet_type.loc167_37 => constants.%facet_type.295
// CHECK:STDOUT:   %pattern_type.loc167 => constants.%pattern_type.d34
// CHECK:STDOUT:   %T.patt.loc167_4.2 => constants.%T.patt.ec8
// CHECK:STDOUT:   %T.loc167_4.1 => constants.%facet_value.5ca
// CHECK:STDOUT:   %pattern_type.loc168_16 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %result.param_patt.loc168_16.2 => constants.%result.param_patt.e81
// CHECK:STDOUT:   %result.patt.loc168_16.2 => constants.%result.patt.47f
// CHECK:STDOUT:   %T.as_type.loc168_29.1 => constants.%Int16
// CHECK:STDOUT:   %pattern_type.loc168_27 => constants.%pattern_type.785
// CHECK:STDOUT:   %x.param_patt.loc168_27.2 => constants.%x.param_patt.3b0
// CHECK:STDOUT:   %x.patt.loc168_27.2 => constants.%x.patt.869
// CHECK:STDOUT:   %pattern_type.loc168_33 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc168_33.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc168_33.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc168_16 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc168_27 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc168_33 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc170 => constants.%complete_type.ab7
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.5f9
// CHECK:STDOUT:   %ModWith.lookup_impl_witness => constants.%custom_witness.503
// CHECK:STDOUT:   %ModWith.facet => constants.%ModWith.facet.3b3
// CHECK:STDOUT:   %ModWith.WithSelf.Op.type => constants.%ModWith.WithSelf.Op.type.b97
// CHECK:STDOUT:   %.loc170_5.6 => constants.%.e72
// CHECK:STDOUT:   %impl.elem1.loc170_5.2 => constants.%Int16.Op.a4e48d.10
// CHECK:STDOUT:   %specific_impl_fn.loc170_5.2 => constants.%Int16.Op.a4e48d.10
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.5df
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AddWith.loc124(constants.%Destroy.facet.2c6, constants.%Destroy.facet.8bb, constants.%facet_value.f65) {
// CHECK:STDOUT:   %Result.patt.loc121_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc121_9.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.patt.loc122_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc122_4.1 => constants.%Destroy.facet.8bb
// CHECK:STDOUT:   %U.as_type.loc123_35.1 => constants.%Int16
// CHECK:STDOUT:   %AddWith.type.loc123_35.1 => constants.%AddWith.type.906
// CHECK:STDOUT:   %facet_type.loc123_19 => constants.%facet_type.952
// CHECK:STDOUT:   %.Self.frozen.loc123_37.1 => constants.%.Self.frozen.8f3
// CHECK:STDOUT:   %require_complete.loc123 => constants.%complete_type.b14
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.3f0
// CHECK:STDOUT:   %AddWith.assoc_type => constants.%AddWith.assoc_type.86e
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.5d0
// CHECK:STDOUT:   %rewrite.elem0.loc123_43.1 => constants.%rewrite.elem0.91a
// CHECK:STDOUT:   %Result.as_type.loc123_53.1 => constants.%Int32
// CHECK:STDOUT:   %.Self => constants.%.Self.702
// CHECK:STDOUT:   %rewrite.elem0.loc123_43.2 => constants.%rewrite.elem0.5ee
// CHECK:STDOUT:   %facet_type.loc123_37 => constants.%facet_type.eda
// CHECK:STDOUT:   %pattern_type.loc123 => constants.%pattern_type.b9e
// CHECK:STDOUT:   %T.patt.loc123_4.2 => constants.%T.patt.44f
// CHECK:STDOUT:   %T.loc123_4.1 => constants.%facet_value.f65
// CHECK:STDOUT:   %pattern_type.loc124_16 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %result.param_patt.loc124_16.2 => constants.%result.param_patt.e81
// CHECK:STDOUT:   %result.patt.loc124_16.2 => constants.%result.patt.47f
// CHECK:STDOUT:   %T.as_type.loc124_29.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc124_27 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.param_patt.loc124_27.2 => constants.%x.param_patt.27c
// CHECK:STDOUT:   %x.patt.loc124_27.2 => constants.%x.patt.740
// CHECK:STDOUT:   %pattern_type.loc124_33 => constants.%pattern_type.785
// CHECK:STDOUT:   %y.param_patt.loc124_33.2 => constants.%y.param_patt.418
// CHECK:STDOUT:   %y.patt.loc124_33.2 => constants.%y.patt.890
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc124_16 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc124_27 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc124_33 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc126 => constants.%complete_type.aad
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.c92
// CHECK:STDOUT:   %AddWith.lookup_impl_witness => constants.%custom_witness.864
// CHECK:STDOUT:   %AddWith.facet => constants.%AddWith.facet.218
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type => constants.%AddWith.WithSelf.Op.type.120
// CHECK:STDOUT:   %.loc126_5.6 => constants.%.c8e
// CHECK:STDOUT:   %impl.elem1.loc126_5.2 => constants.%Int32.Op.0edc53.1
// CHECK:STDOUT:   %specific_impl_fn.loc126_5.2 => constants.%Int32.Op.0edc53.1
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.5df
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SubWith.loc135(constants.%Destroy.facet.2c6, constants.%Destroy.facet.8bb, constants.%facet_value.f8b) {
// CHECK:STDOUT:   %Result.patt.loc132_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc132_9.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.patt.loc133_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc133_4.1 => constants.%Destroy.facet.8bb
// CHECK:STDOUT:   %U.as_type.loc134_35.1 => constants.%Int16
// CHECK:STDOUT:   %SubWith.type.loc134_35.1 => constants.%SubWith.type.c22
// CHECK:STDOUT:   %facet_type.loc134_19 => constants.%facet_type.f40
// CHECK:STDOUT:   %.Self.frozen.loc134_37.1 => constants.%.Self.frozen.34e
// CHECK:STDOUT:   %require_complete.loc134 => constants.%complete_type.a9f
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.c84
// CHECK:STDOUT:   %SubWith.assoc_type => constants.%SubWith.assoc_type.dd6
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.311
// CHECK:STDOUT:   %rewrite.elem0.loc134_43.1 => constants.%rewrite.elem0.47f
// CHECK:STDOUT:   %Result.as_type.loc134_53.1 => constants.%Int32
// CHECK:STDOUT:   %.Self => constants.%.Self.2d7
// CHECK:STDOUT:   %rewrite.elem0.loc134_43.2 => constants.%rewrite.elem0.fd2
// CHECK:STDOUT:   %facet_type.loc134_37 => constants.%facet_type.ccb
// CHECK:STDOUT:   %pattern_type.loc134 => constants.%pattern_type.843
// CHECK:STDOUT:   %T.patt.loc134_4.2 => constants.%T.patt.9b6
// CHECK:STDOUT:   %T.loc134_4.1 => constants.%facet_value.f8b
// CHECK:STDOUT:   %pattern_type.loc135_16 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %result.param_patt.loc135_16.2 => constants.%result.param_patt.e81
// CHECK:STDOUT:   %result.patt.loc135_16.2 => constants.%result.patt.47f
// CHECK:STDOUT:   %T.as_type.loc135_29.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc135_27 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.param_patt.loc135_27.2 => constants.%x.param_patt.27c
// CHECK:STDOUT:   %x.patt.loc135_27.2 => constants.%x.patt.740
// CHECK:STDOUT:   %pattern_type.loc135_33 => constants.%pattern_type.785
// CHECK:STDOUT:   %y.param_patt.loc135_33.2 => constants.%y.param_patt.418
// CHECK:STDOUT:   %y.patt.loc135_33.2 => constants.%y.patt.890
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc135_16 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc135_27 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc135_33 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc137 => constants.%complete_type.191
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.c67
// CHECK:STDOUT:   %SubWith.lookup_impl_witness => constants.%custom_witness.f10
// CHECK:STDOUT:   %SubWith.facet => constants.%SubWith.facet.4be
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type => constants.%SubWith.WithSelf.Op.type.e2d
// CHECK:STDOUT:   %.loc137_5.6 => constants.%.251
// CHECK:STDOUT:   %impl.elem1.loc137_5.2 => constants.%Int32.Op.0edc53.2
// CHECK:STDOUT:   %specific_impl_fn.loc137_5.2 => constants.%Int32.Op.0edc53.2
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.5df
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @MulWith.loc146(constants.%Destroy.facet.2c6, constants.%Destroy.facet.8bb, constants.%facet_value.18b) {
// CHECK:STDOUT:   %Result.patt.loc143_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc143_9.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.patt.loc144_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc144_4.1 => constants.%Destroy.facet.8bb
// CHECK:STDOUT:   %U.as_type.loc145_35.1 => constants.%Int16
// CHECK:STDOUT:   %MulWith.type.loc145_35.1 => constants.%MulWith.type.eb4
// CHECK:STDOUT:   %facet_type.loc145_19 => constants.%facet_type.10b
// CHECK:STDOUT:   %.Self.frozen.loc145_37.1 => constants.%.Self.frozen.721
// CHECK:STDOUT:   %require_complete.loc145 => constants.%complete_type.94a
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.a46
// CHECK:STDOUT:   %MulWith.assoc_type => constants.%MulWith.assoc_type.4c3
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.185
// CHECK:STDOUT:   %rewrite.elem0.loc145_43.1 => constants.%rewrite.elem0.870
// CHECK:STDOUT:   %Result.as_type.loc145_53.1 => constants.%Int32
// CHECK:STDOUT:   %.Self => constants.%.Self.619
// CHECK:STDOUT:   %rewrite.elem0.loc145_43.2 => constants.%rewrite.elem0.af0
// CHECK:STDOUT:   %facet_type.loc145_37 => constants.%facet_type.a7f
// CHECK:STDOUT:   %pattern_type.loc145 => constants.%pattern_type.5c1
// CHECK:STDOUT:   %T.patt.loc145_4.2 => constants.%T.patt.b73
// CHECK:STDOUT:   %T.loc145_4.1 => constants.%facet_value.18b
// CHECK:STDOUT:   %pattern_type.loc146_16 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %result.param_patt.loc146_16.2 => constants.%result.param_patt.e81
// CHECK:STDOUT:   %result.patt.loc146_16.2 => constants.%result.patt.47f
// CHECK:STDOUT:   %T.as_type.loc146_29.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc146_27 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.param_patt.loc146_27.2 => constants.%x.param_patt.27c
// CHECK:STDOUT:   %x.patt.loc146_27.2 => constants.%x.patt.740
// CHECK:STDOUT:   %pattern_type.loc146_33 => constants.%pattern_type.785
// CHECK:STDOUT:   %y.param_patt.loc146_33.2 => constants.%y.param_patt.418
// CHECK:STDOUT:   %y.patt.loc146_33.2 => constants.%y.patt.890
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc146_16 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc146_27 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc146_33 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc148 => constants.%complete_type.13c
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.717
// CHECK:STDOUT:   %MulWith.lookup_impl_witness => constants.%custom_witness.5f8
// CHECK:STDOUT:   %MulWith.facet => constants.%MulWith.facet.d1b
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type => constants.%MulWith.WithSelf.Op.type.40c
// CHECK:STDOUT:   %.loc148_5.6 => constants.%.8ba
// CHECK:STDOUT:   %impl.elem1.loc148_5.2 => constants.%Int32.Op.0edc53.3
// CHECK:STDOUT:   %specific_impl_fn.loc148_5.2 => constants.%Int32.Op.0edc53.3
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.5df
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @DivWith.loc157(constants.%Destroy.facet.2c6, constants.%Destroy.facet.8bb, constants.%facet_value.0e7) {
// CHECK:STDOUT:   %Result.patt.loc154_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc154_9.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.patt.loc155_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc155_4.1 => constants.%Destroy.facet.8bb
// CHECK:STDOUT:   %U.as_type.loc156_35.1 => constants.%Int16
// CHECK:STDOUT:   %DivWith.type.loc156_35.1 => constants.%DivWith.type.074
// CHECK:STDOUT:   %facet_type.loc156_19 => constants.%facet_type.9fb
// CHECK:STDOUT:   %.Self.frozen.loc156_37.1 => constants.%.Self.frozen.140
// CHECK:STDOUT:   %require_complete.loc156 => constants.%complete_type.7c9
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.7c6
// CHECK:STDOUT:   %DivWith.assoc_type => constants.%DivWith.assoc_type.712
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.f46
// CHECK:STDOUT:   %rewrite.elem0.loc156_43.1 => constants.%rewrite.elem0.702
// CHECK:STDOUT:   %Result.as_type.loc156_53.1 => constants.%Int32
// CHECK:STDOUT:   %.Self => constants.%.Self.ac8
// CHECK:STDOUT:   %rewrite.elem0.loc156_43.2 => constants.%rewrite.elem0.68b
// CHECK:STDOUT:   %facet_type.loc156_37 => constants.%facet_type.a32
// CHECK:STDOUT:   %pattern_type.loc156 => constants.%pattern_type.ab8
// CHECK:STDOUT:   %T.patt.loc156_4.2 => constants.%T.patt.00f
// CHECK:STDOUT:   %T.loc156_4.1 => constants.%facet_value.0e7
// CHECK:STDOUT:   %pattern_type.loc157_16 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %result.param_patt.loc157_16.2 => constants.%result.param_patt.e81
// CHECK:STDOUT:   %result.patt.loc157_16.2 => constants.%result.patt.47f
// CHECK:STDOUT:   %T.as_type.loc157_29.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc157_27 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.param_patt.loc157_27.2 => constants.%x.param_patt.27c
// CHECK:STDOUT:   %x.patt.loc157_27.2 => constants.%x.patt.740
// CHECK:STDOUT:   %pattern_type.loc157_33 => constants.%pattern_type.785
// CHECK:STDOUT:   %y.param_patt.loc157_33.2 => constants.%y.param_patt.418
// CHECK:STDOUT:   %y.patt.loc157_33.2 => constants.%y.patt.890
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc157_16 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc157_27 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc157_33 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc159 => constants.%complete_type.279
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.ab0
// CHECK:STDOUT:   %DivWith.lookup_impl_witness => constants.%custom_witness.8a2
// CHECK:STDOUT:   %DivWith.facet => constants.%DivWith.facet.453
// CHECK:STDOUT:   %DivWith.WithSelf.Op.type => constants.%DivWith.WithSelf.Op.type.c9c
// CHECK:STDOUT:   %.loc159_5.6 => constants.%.6b3
// CHECK:STDOUT:   %impl.elem1.loc159_5.2 => constants.%Int32.Op.0edc53.4
// CHECK:STDOUT:   %specific_impl_fn.loc159_5.2 => constants.%Int32.Op.0edc53.4
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.5df
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ModWith.loc168(constants.%Destroy.facet.2c6, constants.%Destroy.facet.8bb, constants.%facet_value.2ea) {
// CHECK:STDOUT:   %Result.patt.loc165_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc165_9.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.patt.loc166_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc166_4.1 => constants.%Destroy.facet.8bb
// CHECK:STDOUT:   %U.as_type.loc167_35.1 => constants.%Int16
// CHECK:STDOUT:   %ModWith.type.loc167_35.1 => constants.%ModWith.type.631
// CHECK:STDOUT:   %facet_type.loc167_19 => constants.%facet_type.cca
// CHECK:STDOUT:   %.Self.frozen.loc167_37.1 => constants.%.Self.frozen.3b2
// CHECK:STDOUT:   %require_complete.loc167 => constants.%complete_type.90e
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.95c
// CHECK:STDOUT:   %ModWith.assoc_type => constants.%ModWith.assoc_type.5f6
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.ccb
// CHECK:STDOUT:   %rewrite.elem0.loc167_43.1 => constants.%rewrite.elem0.ebe
// CHECK:STDOUT:   %Result.as_type.loc167_53.1 => constants.%Int32
// CHECK:STDOUT:   %.Self => constants.%.Self.b07
// CHECK:STDOUT:   %rewrite.elem0.loc167_43.2 => constants.%rewrite.elem0.c8f
// CHECK:STDOUT:   %facet_type.loc167_37 => constants.%facet_type.3c7
// CHECK:STDOUT:   %pattern_type.loc167 => constants.%pattern_type.3d1
// CHECK:STDOUT:   %T.patt.loc167_4.2 => constants.%T.patt.6c7
// CHECK:STDOUT:   %T.loc167_4.1 => constants.%facet_value.2ea
// CHECK:STDOUT:   %pattern_type.loc168_16 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %result.param_patt.loc168_16.2 => constants.%result.param_patt.e81
// CHECK:STDOUT:   %result.patt.loc168_16.2 => constants.%result.patt.47f
// CHECK:STDOUT:   %T.as_type.loc168_29.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc168_27 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.param_patt.loc168_27.2 => constants.%x.param_patt.27c
// CHECK:STDOUT:   %x.patt.loc168_27.2 => constants.%x.patt.740
// CHECK:STDOUT:   %pattern_type.loc168_33 => constants.%pattern_type.785
// CHECK:STDOUT:   %y.param_patt.loc168_33.2 => constants.%y.param_patt.418
// CHECK:STDOUT:   %y.patt.loc168_33.2 => constants.%y.patt.890
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc168_16 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc168_27 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc168_33 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc170 => constants.%complete_type.8ee
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.cbd
// CHECK:STDOUT:   %ModWith.lookup_impl_witness => constants.%custom_witness.841
// CHECK:STDOUT:   %ModWith.facet => constants.%ModWith.facet.353
// CHECK:STDOUT:   %ModWith.WithSelf.Op.type => constants.%ModWith.WithSelf.Op.type.55c
// CHECK:STDOUT:   %.loc170_5.6 => constants.%.e7e
// CHECK:STDOUT:   %impl.elem1.loc170_5.2 => constants.%Int32.Op.0edc53.5
// CHECK:STDOUT:   %specific_impl_fn.loc170_5.2 => constants.%Int32.Op.0edc53.5
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.5df
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AddWith.loc124(constants.%Destroy.facet.2c6, constants.%Destroy.facet.2c6, constants.%facet_value.6ec) {
// CHECK:STDOUT:   %Result.patt.loc121_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc121_9.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.patt.loc122_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc122_4.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.as_type.loc123_35.1 => constants.%Int32
// CHECK:STDOUT:   %AddWith.type.loc123_35.1 => constants.%AddWith.type.e0b
// CHECK:STDOUT:   %facet_type.loc123_19 => constants.%facet_type.20d
// CHECK:STDOUT:   %.Self.frozen.loc123_37.1 => constants.%.Self.frozen.10b
// CHECK:STDOUT:   %require_complete.loc123 => constants.%complete_type.030
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.321
// CHECK:STDOUT:   %AddWith.assoc_type => constants.%AddWith.assoc_type.be8
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.dbe
// CHECK:STDOUT:   %rewrite.elem0.loc123_43.1 => constants.%rewrite.elem0.f56
// CHECK:STDOUT:   %Result.as_type.loc123_53.1 => constants.%Int32
// CHECK:STDOUT:   %.Self => constants.%.Self.e2a
// CHECK:STDOUT:   %rewrite.elem0.loc123_43.2 => constants.%rewrite.elem0.27b
// CHECK:STDOUT:   %facet_type.loc123_37 => constants.%facet_type.cdb
// CHECK:STDOUT:   %pattern_type.loc123 => constants.%pattern_type.3d7
// CHECK:STDOUT:   %T.patt.loc123_4.2 => constants.%T.patt.55d
// CHECK:STDOUT:   %T.loc123_4.1 => constants.%facet_value.6ec
// CHECK:STDOUT:   %pattern_type.loc124_16 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %result.param_patt.loc124_16.2 => constants.%result.param_patt.e81
// CHECK:STDOUT:   %result.patt.loc124_16.2 => constants.%result.patt.47f
// CHECK:STDOUT:   %T.as_type.loc124_29.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc124_27 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.param_patt.loc124_27.2 => constants.%x.param_patt.27c
// CHECK:STDOUT:   %x.patt.loc124_27.2 => constants.%x.patt.740
// CHECK:STDOUT:   %pattern_type.loc124_33 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc124_33.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc124_33.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc124_16 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc124_27 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc124_33 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc126 => constants.%complete_type.c70
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.4c1
// CHECK:STDOUT:   %AddWith.lookup_impl_witness => constants.%custom_witness.d6b
// CHECK:STDOUT:   %AddWith.facet => constants.%AddWith.facet.21a
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type => constants.%AddWith.WithSelf.Op.type.e87
// CHECK:STDOUT:   %.loc126_5.6 => constants.%.a49
// CHECK:STDOUT:   %impl.elem1.loc126_5.2 => constants.%Int32.Op.0edc53.6
// CHECK:STDOUT:   %specific_impl_fn.loc126_5.2 => constants.%Int32.Op.0edc53.6
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.5df
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SubWith.loc135(constants.%Destroy.facet.2c6, constants.%Destroy.facet.2c6, constants.%facet_value.768) {
// CHECK:STDOUT:   %Result.patt.loc132_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc132_9.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.patt.loc133_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc133_4.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.as_type.loc134_35.1 => constants.%Int32
// CHECK:STDOUT:   %SubWith.type.loc134_35.1 => constants.%SubWith.type.090
// CHECK:STDOUT:   %facet_type.loc134_19 => constants.%facet_type.8ee
// CHECK:STDOUT:   %.Self.frozen.loc134_37.1 => constants.%.Self.frozen.35f
// CHECK:STDOUT:   %require_complete.loc134 => constants.%complete_type.3cb
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.9b7
// CHECK:STDOUT:   %SubWith.assoc_type => constants.%SubWith.assoc_type.dae
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.978
// CHECK:STDOUT:   %rewrite.elem0.loc134_43.1 => constants.%rewrite.elem0.2d7
// CHECK:STDOUT:   %Result.as_type.loc134_53.1 => constants.%Int32
// CHECK:STDOUT:   %.Self => constants.%.Self.9f1
// CHECK:STDOUT:   %rewrite.elem0.loc134_43.2 => constants.%rewrite.elem0.19f
// CHECK:STDOUT:   %facet_type.loc134_37 => constants.%facet_type.f1b
// CHECK:STDOUT:   %pattern_type.loc134 => constants.%pattern_type.701
// CHECK:STDOUT:   %T.patt.loc134_4.2 => constants.%T.patt.276
// CHECK:STDOUT:   %T.loc134_4.1 => constants.%facet_value.768
// CHECK:STDOUT:   %pattern_type.loc135_16 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %result.param_patt.loc135_16.2 => constants.%result.param_patt.e81
// CHECK:STDOUT:   %result.patt.loc135_16.2 => constants.%result.patt.47f
// CHECK:STDOUT:   %T.as_type.loc135_29.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc135_27 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.param_patt.loc135_27.2 => constants.%x.param_patt.27c
// CHECK:STDOUT:   %x.patt.loc135_27.2 => constants.%x.patt.740
// CHECK:STDOUT:   %pattern_type.loc135_33 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc135_33.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc135_33.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc135_16 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc135_27 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc135_33 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc137 => constants.%complete_type.d79
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.3ad
// CHECK:STDOUT:   %SubWith.lookup_impl_witness => constants.%custom_witness.fc10
// CHECK:STDOUT:   %SubWith.facet => constants.%SubWith.facet.436
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type => constants.%SubWith.WithSelf.Op.type.7d2
// CHECK:STDOUT:   %.loc137_5.6 => constants.%.a53
// CHECK:STDOUT:   %impl.elem1.loc137_5.2 => constants.%Int32.Op.0edc53.7
// CHECK:STDOUT:   %specific_impl_fn.loc137_5.2 => constants.%Int32.Op.0edc53.7
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.5df
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @MulWith.loc146(constants.%Destroy.facet.2c6, constants.%Destroy.facet.2c6, constants.%facet_value.801) {
// CHECK:STDOUT:   %Result.patt.loc143_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc143_9.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.patt.loc144_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc144_4.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.as_type.loc145_35.1 => constants.%Int32
// CHECK:STDOUT:   %MulWith.type.loc145_35.1 => constants.%MulWith.type.930
// CHECK:STDOUT:   %facet_type.loc145_19 => constants.%facet_type.c55
// CHECK:STDOUT:   %.Self.frozen.loc145_37.1 => constants.%.Self.frozen.1c5
// CHECK:STDOUT:   %require_complete.loc145 => constants.%complete_type.31f
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.190
// CHECK:STDOUT:   %MulWith.assoc_type => constants.%MulWith.assoc_type.ab1
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.47f
// CHECK:STDOUT:   %rewrite.elem0.loc145_43.1 => constants.%rewrite.elem0.0ea
// CHECK:STDOUT:   %Result.as_type.loc145_53.1 => constants.%Int32
// CHECK:STDOUT:   %.Self => constants.%.Self.bdb
// CHECK:STDOUT:   %rewrite.elem0.loc145_43.2 => constants.%rewrite.elem0.ebd
// CHECK:STDOUT:   %facet_type.loc145_37 => constants.%facet_type.8f0
// CHECK:STDOUT:   %pattern_type.loc145 => constants.%pattern_type.e2e
// CHECK:STDOUT:   %T.patt.loc145_4.2 => constants.%T.patt.10a
// CHECK:STDOUT:   %T.loc145_4.1 => constants.%facet_value.801
// CHECK:STDOUT:   %pattern_type.loc146_16 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %result.param_patt.loc146_16.2 => constants.%result.param_patt.e81
// CHECK:STDOUT:   %result.patt.loc146_16.2 => constants.%result.patt.47f
// CHECK:STDOUT:   %T.as_type.loc146_29.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc146_27 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.param_patt.loc146_27.2 => constants.%x.param_patt.27c
// CHECK:STDOUT:   %x.patt.loc146_27.2 => constants.%x.patt.740
// CHECK:STDOUT:   %pattern_type.loc146_33 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc146_33.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc146_33.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc146_16 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc146_27 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc146_33 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc148 => constants.%complete_type.7e8
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.4c9
// CHECK:STDOUT:   %MulWith.lookup_impl_witness => constants.%custom_witness.f6e
// CHECK:STDOUT:   %MulWith.facet => constants.%MulWith.facet.c4c
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type => constants.%MulWith.WithSelf.Op.type.7b4
// CHECK:STDOUT:   %.loc148_5.6 => constants.%.f34
// CHECK:STDOUT:   %impl.elem1.loc148_5.2 => constants.%Int32.Op.0edc53.8
// CHECK:STDOUT:   %specific_impl_fn.loc148_5.2 => constants.%Int32.Op.0edc53.8
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.5df
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @DivWith.loc157(constants.%Destroy.facet.2c6, constants.%Destroy.facet.2c6, constants.%facet_value.3ec) {
// CHECK:STDOUT:   %Result.patt.loc154_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc154_9.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.patt.loc155_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc155_4.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.as_type.loc156_35.1 => constants.%Int32
// CHECK:STDOUT:   %DivWith.type.loc156_35.1 => constants.%DivWith.type.937
// CHECK:STDOUT:   %facet_type.loc156_19 => constants.%facet_type.6ed
// CHECK:STDOUT:   %.Self.frozen.loc156_37.1 => constants.%.Self.frozen.958
// CHECK:STDOUT:   %require_complete.loc156 => constants.%complete_type.fdd
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.0f4
// CHECK:STDOUT:   %DivWith.assoc_type => constants.%DivWith.assoc_type.22f
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.1f1
// CHECK:STDOUT:   %rewrite.elem0.loc156_43.1 => constants.%rewrite.elem0.6c5
// CHECK:STDOUT:   %Result.as_type.loc156_53.1 => constants.%Int32
// CHECK:STDOUT:   %.Self => constants.%.Self.e69
// CHECK:STDOUT:   %rewrite.elem0.loc156_43.2 => constants.%rewrite.elem0.c95
// CHECK:STDOUT:   %facet_type.loc156_37 => constants.%facet_type.741
// CHECK:STDOUT:   %pattern_type.loc156 => constants.%pattern_type.3bc
// CHECK:STDOUT:   %T.patt.loc156_4.2 => constants.%T.patt.893
// CHECK:STDOUT:   %T.loc156_4.1 => constants.%facet_value.3ec
// CHECK:STDOUT:   %pattern_type.loc157_16 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %result.param_patt.loc157_16.2 => constants.%result.param_patt.e81
// CHECK:STDOUT:   %result.patt.loc157_16.2 => constants.%result.patt.47f
// CHECK:STDOUT:   %T.as_type.loc157_29.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc157_27 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.param_patt.loc157_27.2 => constants.%x.param_patt.27c
// CHECK:STDOUT:   %x.patt.loc157_27.2 => constants.%x.patt.740
// CHECK:STDOUT:   %pattern_type.loc157_33 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc157_33.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc157_33.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc157_16 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc157_27 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc157_33 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc159 => constants.%complete_type.3d5
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.402
// CHECK:STDOUT:   %DivWith.lookup_impl_witness => constants.%custom_witness.4db
// CHECK:STDOUT:   %DivWith.facet => constants.%DivWith.facet.3d8
// CHECK:STDOUT:   %DivWith.WithSelf.Op.type => constants.%DivWith.WithSelf.Op.type.c47
// CHECK:STDOUT:   %.loc159_5.6 => constants.%.117
// CHECK:STDOUT:   %impl.elem1.loc159_5.2 => constants.%Int32.Op.0edc53.9
// CHECK:STDOUT:   %specific_impl_fn.loc159_5.2 => constants.%Int32.Op.0edc53.9
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.5df
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ModWith.loc168(constants.%Destroy.facet.2c6, constants.%Destroy.facet.2c6, constants.%facet_value.e59) {
// CHECK:STDOUT:   %Result.patt.loc165_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc165_9.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.patt.loc166_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc166_4.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.as_type.loc167_35.1 => constants.%Int32
// CHECK:STDOUT:   %ModWith.type.loc167_35.1 => constants.%ModWith.type.a4b
// CHECK:STDOUT:   %facet_type.loc167_19 => constants.%facet_type.6fe
// CHECK:STDOUT:   %.Self.frozen.loc167_37.1 => constants.%.Self.frozen.a98
// CHECK:STDOUT:   %require_complete.loc167 => constants.%complete_type.8ab
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.920
// CHECK:STDOUT:   %ModWith.assoc_type => constants.%ModWith.assoc_type.021
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.3d8
// CHECK:STDOUT:   %rewrite.elem0.loc167_43.1 => constants.%rewrite.elem0.c57
// CHECK:STDOUT:   %Result.as_type.loc167_53.1 => constants.%Int32
// CHECK:STDOUT:   %.Self => constants.%.Self.6e5
// CHECK:STDOUT:   %rewrite.elem0.loc167_43.2 => constants.%rewrite.elem0.357b
// CHECK:STDOUT:   %facet_type.loc167_37 => constants.%facet_type.295
// CHECK:STDOUT:   %pattern_type.loc167 => constants.%pattern_type.d34
// CHECK:STDOUT:   %T.patt.loc167_4.2 => constants.%T.patt.ec8
// CHECK:STDOUT:   %T.loc167_4.1 => constants.%facet_value.e59
// CHECK:STDOUT:   %pattern_type.loc168_16 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %result.param_patt.loc168_16.2 => constants.%result.param_patt.e81
// CHECK:STDOUT:   %result.patt.loc168_16.2 => constants.%result.patt.47f
// CHECK:STDOUT:   %T.as_type.loc168_29.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc168_27 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.param_patt.loc168_27.2 => constants.%x.param_patt.27c
// CHECK:STDOUT:   %x.patt.loc168_27.2 => constants.%x.patt.740
// CHECK:STDOUT:   %pattern_type.loc168_33 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc168_33.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc168_33.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc168_16 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc168_27 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc168_33 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc170 => constants.%complete_type.ab7
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.5f9
// CHECK:STDOUT:   %ModWith.lookup_impl_witness => constants.%custom_witness.6aa
// CHECK:STDOUT:   %ModWith.facet => constants.%ModWith.facet.9bcd
// CHECK:STDOUT:   %ModWith.WithSelf.Op.type => constants.%ModWith.WithSelf.Op.type.a63
// CHECK:STDOUT:   %.loc170_5.6 => constants.%.0b1
// CHECK:STDOUT:   %impl.elem1.loc170_5.2 => constants.%Int32.Op.0edc53.10
// CHECK:STDOUT:   %specific_impl_fn.loc170_5.2 => constants.%Int32.Op.0edc53.10
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.5df
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AddWith.loc124(constants.%Destroy.facet.f79, constants.%Destroy.facet.f79, constants.%facet_value.b40) {
// CHECK:STDOUT:   %Result.patt.loc121_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc121_9.1 => constants.%Destroy.facet.f79
// CHECK:STDOUT:   %U.patt.loc122_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc122_4.1 => constants.%Destroy.facet.f79
// CHECK:STDOUT:   %U.as_type.loc123_35.1 => constants.%Int64
// CHECK:STDOUT:   %AddWith.type.loc123_35.1 => constants.%AddWith.type.9fa
// CHECK:STDOUT:   %facet_type.loc123_19 => constants.%facet_type.bf1
// CHECK:STDOUT:   %.Self.frozen.loc123_37.1 => constants.%.Self.frozen.1b0
// CHECK:STDOUT:   %require_complete.loc123 => constants.%complete_type.ca9
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.bcc
// CHECK:STDOUT:   %AddWith.assoc_type => constants.%AddWith.assoc_type.97f
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.750
// CHECK:STDOUT:   %rewrite.elem0.loc123_43.1 => constants.%rewrite.elem0.3d4
// CHECK:STDOUT:   %Result.as_type.loc123_53.1 => constants.%Int64
// CHECK:STDOUT:   %.Self => constants.%.Self.0a1
// CHECK:STDOUT:   %rewrite.elem0.loc123_43.2 => constants.%rewrite.elem0.0d6
// CHECK:STDOUT:   %facet_type.loc123_37 => constants.%facet_type.418
// CHECK:STDOUT:   %pattern_type.loc123 => constants.%pattern_type.8cb
// CHECK:STDOUT:   %T.patt.loc123_4.2 => constants.%T.patt.b27
// CHECK:STDOUT:   %T.loc123_4.1 => constants.%facet_value.b40
// CHECK:STDOUT:   %pattern_type.loc124_16 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %result.param_patt.loc124_16.2 => constants.%result.param_patt.1e1
// CHECK:STDOUT:   %result.patt.loc124_16.2 => constants.%result.patt.93b
// CHECK:STDOUT:   %T.as_type.loc124_29.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc124_27 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.param_patt.loc124_27.2 => constants.%x.param_patt.27c
// CHECK:STDOUT:   %x.patt.loc124_27.2 => constants.%x.patt.740
// CHECK:STDOUT:   %pattern_type.loc124_33 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %y.param_patt.loc124_33.2 => constants.%y.param_patt.a08
// CHECK:STDOUT:   %y.patt.loc124_33.2 => constants.%y.patt.069
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc124_16 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc124_27 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc124_33 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc126 => constants.%complete_type.189
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.c3d
// CHECK:STDOUT:   %AddWith.lookup_impl_witness => constants.%custom_witness.f2f
// CHECK:STDOUT:   %AddWith.facet => constants.%AddWith.facet.602
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type => constants.%AddWith.WithSelf.Op.type.872
// CHECK:STDOUT:   %.loc126_5.6 => constants.%.928
// CHECK:STDOUT:   %impl.elem1.loc126_5.2 => constants.%Op.72717c.6
// CHECK:STDOUT:   %specific_impl_fn.loc126_5.2 => constants.%Op.72717c.6
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.681
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SubWith.loc135(constants.%Destroy.facet.f79, constants.%Destroy.facet.f79, constants.%facet_value.2e4) {
// CHECK:STDOUT:   %Result.patt.loc132_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc132_9.1 => constants.%Destroy.facet.f79
// CHECK:STDOUT:   %U.patt.loc133_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc133_4.1 => constants.%Destroy.facet.f79
// CHECK:STDOUT:   %U.as_type.loc134_35.1 => constants.%Int64
// CHECK:STDOUT:   %SubWith.type.loc134_35.1 => constants.%SubWith.type.e30
// CHECK:STDOUT:   %facet_type.loc134_19 => constants.%facet_type.f9a
// CHECK:STDOUT:   %.Self.frozen.loc134_37.1 => constants.%.Self.frozen.d7d
// CHECK:STDOUT:   %require_complete.loc134 => constants.%complete_type.33a
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.7b4
// CHECK:STDOUT:   %SubWith.assoc_type => constants.%SubWith.assoc_type.4f8
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.b34
// CHECK:STDOUT:   %rewrite.elem0.loc134_43.1 => constants.%rewrite.elem0.535
// CHECK:STDOUT:   %Result.as_type.loc134_53.1 => constants.%Int64
// CHECK:STDOUT:   %.Self => constants.%.Self.2bd
// CHECK:STDOUT:   %rewrite.elem0.loc134_43.2 => constants.%rewrite.elem0.3f6
// CHECK:STDOUT:   %facet_type.loc134_37 => constants.%facet_type.02a
// CHECK:STDOUT:   %pattern_type.loc134 => constants.%pattern_type.4b1
// CHECK:STDOUT:   %T.patt.loc134_4.2 => constants.%T.patt.623
// CHECK:STDOUT:   %T.loc134_4.1 => constants.%facet_value.2e4
// CHECK:STDOUT:   %pattern_type.loc135_16 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %result.param_patt.loc135_16.2 => constants.%result.param_patt.1e1
// CHECK:STDOUT:   %result.patt.loc135_16.2 => constants.%result.patt.93b
// CHECK:STDOUT:   %T.as_type.loc135_29.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc135_27 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.param_patt.loc135_27.2 => constants.%x.param_patt.27c
// CHECK:STDOUT:   %x.patt.loc135_27.2 => constants.%x.patt.740
// CHECK:STDOUT:   %pattern_type.loc135_33 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %y.param_patt.loc135_33.2 => constants.%y.param_patt.a08
// CHECK:STDOUT:   %y.patt.loc135_33.2 => constants.%y.patt.069
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc135_16 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc135_27 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc135_33 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc137 => constants.%complete_type.623
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.e23
// CHECK:STDOUT:   %SubWith.lookup_impl_witness => constants.%custom_witness.276
// CHECK:STDOUT:   %SubWith.facet => constants.%SubWith.facet.e4c
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type => constants.%SubWith.WithSelf.Op.type.f82
// CHECK:STDOUT:   %.loc137_5.6 => constants.%.c6e
// CHECK:STDOUT:   %impl.elem1.loc137_5.2 => constants.%Op.72717c.7
// CHECK:STDOUT:   %specific_impl_fn.loc137_5.2 => constants.%Op.72717c.7
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.681
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @MulWith.loc146(constants.%Destroy.facet.f79, constants.%Destroy.facet.f79, constants.%facet_value.e63) {
// CHECK:STDOUT:   %Result.patt.loc143_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc143_9.1 => constants.%Destroy.facet.f79
// CHECK:STDOUT:   %U.patt.loc144_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc144_4.1 => constants.%Destroy.facet.f79
// CHECK:STDOUT:   %U.as_type.loc145_35.1 => constants.%Int64
// CHECK:STDOUT:   %MulWith.type.loc145_35.1 => constants.%MulWith.type.e82
// CHECK:STDOUT:   %facet_type.loc145_19 => constants.%facet_type.ce6
// CHECK:STDOUT:   %.Self.frozen.loc145_37.1 => constants.%.Self.frozen.6b9
// CHECK:STDOUT:   %require_complete.loc145 => constants.%complete_type.5c4
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.551
// CHECK:STDOUT:   %MulWith.assoc_type => constants.%MulWith.assoc_type.940
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.a0e
// CHECK:STDOUT:   %rewrite.elem0.loc145_43.1 => constants.%rewrite.elem0.73f
// CHECK:STDOUT:   %Result.as_type.loc145_53.1 => constants.%Int64
// CHECK:STDOUT:   %.Self => constants.%.Self.878
// CHECK:STDOUT:   %rewrite.elem0.loc145_43.2 => constants.%rewrite.elem0.ea7
// CHECK:STDOUT:   %facet_type.loc145_37 => constants.%facet_type.5b7
// CHECK:STDOUT:   %pattern_type.loc145 => constants.%pattern_type.38ba
// CHECK:STDOUT:   %T.patt.loc145_4.2 => constants.%T.patt.2bd
// CHECK:STDOUT:   %T.loc145_4.1 => constants.%facet_value.e63
// CHECK:STDOUT:   %pattern_type.loc146_16 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %result.param_patt.loc146_16.2 => constants.%result.param_patt.1e1
// CHECK:STDOUT:   %result.patt.loc146_16.2 => constants.%result.patt.93b
// CHECK:STDOUT:   %T.as_type.loc146_29.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc146_27 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.param_patt.loc146_27.2 => constants.%x.param_patt.27c
// CHECK:STDOUT:   %x.patt.loc146_27.2 => constants.%x.patt.740
// CHECK:STDOUT:   %pattern_type.loc146_33 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %y.param_patt.loc146_33.2 => constants.%y.param_patt.a08
// CHECK:STDOUT:   %y.patt.loc146_33.2 => constants.%y.patt.069
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc146_16 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc146_27 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc146_33 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc148 => constants.%complete_type.34f
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.cf2
// CHECK:STDOUT:   %MulWith.lookup_impl_witness => constants.%custom_witness.8e4
// CHECK:STDOUT:   %MulWith.facet => constants.%MulWith.facet.8c1
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type => constants.%MulWith.WithSelf.Op.type.ccf
// CHECK:STDOUT:   %.loc148_5.6 => constants.%.1f5
// CHECK:STDOUT:   %impl.elem1.loc148_5.2 => constants.%Op.72717c.8
// CHECK:STDOUT:   %specific_impl_fn.loc148_5.2 => constants.%Op.72717c.8
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.681
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @DivWith.loc157(constants.%Destroy.facet.f79, constants.%Destroy.facet.f79, constants.%facet_value.a77) {
// CHECK:STDOUT:   %Result.patt.loc154_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc154_9.1 => constants.%Destroy.facet.f79
// CHECK:STDOUT:   %U.patt.loc155_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc155_4.1 => constants.%Destroy.facet.f79
// CHECK:STDOUT:   %U.as_type.loc156_35.1 => constants.%Int64
// CHECK:STDOUT:   %DivWith.type.loc156_35.1 => constants.%DivWith.type.908
// CHECK:STDOUT:   %facet_type.loc156_19 => constants.%facet_type.5de
// CHECK:STDOUT:   %.Self.frozen.loc156_37.1 => constants.%.Self.frozen.af1
// CHECK:STDOUT:   %require_complete.loc156 => constants.%complete_type.220
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.a85
// CHECK:STDOUT:   %DivWith.assoc_type => constants.%DivWith.assoc_type.2dc
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.386
// CHECK:STDOUT:   %rewrite.elem0.loc156_43.1 => constants.%rewrite.elem0.e45
// CHECK:STDOUT:   %Result.as_type.loc156_53.1 => constants.%Int64
// CHECK:STDOUT:   %.Self => constants.%.Self.634
// CHECK:STDOUT:   %rewrite.elem0.loc156_43.2 => constants.%rewrite.elem0.765
// CHECK:STDOUT:   %facet_type.loc156_37 => constants.%facet_type.c628
// CHECK:STDOUT:   %pattern_type.loc156 => constants.%pattern_type.9fc
// CHECK:STDOUT:   %T.patt.loc156_4.2 => constants.%T.patt.51d
// CHECK:STDOUT:   %T.loc156_4.1 => constants.%facet_value.a77
// CHECK:STDOUT:   %pattern_type.loc157_16 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %result.param_patt.loc157_16.2 => constants.%result.param_patt.1e1
// CHECK:STDOUT:   %result.patt.loc157_16.2 => constants.%result.patt.93b
// CHECK:STDOUT:   %T.as_type.loc157_29.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc157_27 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.param_patt.loc157_27.2 => constants.%x.param_patt.27c
// CHECK:STDOUT:   %x.patt.loc157_27.2 => constants.%x.patt.740
// CHECK:STDOUT:   %pattern_type.loc157_33 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %y.param_patt.loc157_33.2 => constants.%y.param_patt.a08
// CHECK:STDOUT:   %y.patt.loc157_33.2 => constants.%y.patt.069
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc157_16 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc157_27 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc157_33 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc159 => constants.%complete_type.ee8
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.668
// CHECK:STDOUT:   %DivWith.lookup_impl_witness => constants.%custom_witness.099
// CHECK:STDOUT:   %DivWith.facet => constants.%DivWith.facet.99c
// CHECK:STDOUT:   %DivWith.WithSelf.Op.type => constants.%DivWith.WithSelf.Op.type.993
// CHECK:STDOUT:   %.loc159_5.6 => constants.%.9d6
// CHECK:STDOUT:   %impl.elem1.loc159_5.2 => constants.%Op.72717c.9
// CHECK:STDOUT:   %specific_impl_fn.loc159_5.2 => constants.%Op.72717c.9
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.681
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ModWith.loc168(constants.%Destroy.facet.f79, constants.%Destroy.facet.f79, constants.%facet_value.afc) {
// CHECK:STDOUT:   %Result.patt.loc165_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc165_9.1 => constants.%Destroy.facet.f79
// CHECK:STDOUT:   %U.patt.loc166_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc166_4.1 => constants.%Destroy.facet.f79
// CHECK:STDOUT:   %U.as_type.loc167_35.1 => constants.%Int64
// CHECK:STDOUT:   %ModWith.type.loc167_35.1 => constants.%ModWith.type.86c
// CHECK:STDOUT:   %facet_type.loc167_19 => constants.%facet_type.fd7
// CHECK:STDOUT:   %.Self.frozen.loc167_37.1 => constants.%.Self.frozen.e55
// CHECK:STDOUT:   %require_complete.loc167 => constants.%complete_type.a6e
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.27c
// CHECK:STDOUT:   %ModWith.assoc_type => constants.%ModWith.assoc_type.ad2
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.9d7
// CHECK:STDOUT:   %rewrite.elem0.loc167_43.1 => constants.%rewrite.elem0.5c5
// CHECK:STDOUT:   %Result.as_type.loc167_53.1 => constants.%Int64
// CHECK:STDOUT:   %.Self => constants.%.Self.013
// CHECK:STDOUT:   %rewrite.elem0.loc167_43.2 => constants.%rewrite.elem0.98c
// CHECK:STDOUT:   %facet_type.loc167_37 => constants.%facet_type.199
// CHECK:STDOUT:   %pattern_type.loc167 => constants.%pattern_type.029
// CHECK:STDOUT:   %T.patt.loc167_4.2 => constants.%T.patt.77a
// CHECK:STDOUT:   %T.loc167_4.1 => constants.%facet_value.afc
// CHECK:STDOUT:   %pattern_type.loc168_16 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %result.param_patt.loc168_16.2 => constants.%result.param_patt.1e1
// CHECK:STDOUT:   %result.patt.loc168_16.2 => constants.%result.patt.93b
// CHECK:STDOUT:   %T.as_type.loc168_29.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc168_27 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.param_patt.loc168_27.2 => constants.%x.param_patt.27c
// CHECK:STDOUT:   %x.patt.loc168_27.2 => constants.%x.patt.740
// CHECK:STDOUT:   %pattern_type.loc168_33 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %y.param_patt.loc168_33.2 => constants.%y.param_patt.a08
// CHECK:STDOUT:   %y.patt.loc168_33.2 => constants.%y.patt.069
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc168_16 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc168_27 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc168_33 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc170 => constants.%complete_type.0a2
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.73f
// CHECK:STDOUT:   %ModWith.lookup_impl_witness => constants.%custom_witness.129
// CHECK:STDOUT:   %ModWith.facet => constants.%ModWith.facet.67e
// CHECK:STDOUT:   %ModWith.WithSelf.Op.type => constants.%ModWith.WithSelf.Op.type.052
// CHECK:STDOUT:   %.loc170_5.6 => constants.%.d75
// CHECK:STDOUT:   %impl.elem1.loc170_5.2 => constants.%Op.72717c.10
// CHECK:STDOUT:   %specific_impl_fn.loc170_5.2 => constants.%Op.72717c.10
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.681
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AddWith.loc124(constants.%Destroy.facet.f79, constants.%Destroy.facet.2c6, constants.%facet_value.7d9) {
// CHECK:STDOUT:   %Result.patt.loc121_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc121_9.1 => constants.%Destroy.facet.f79
// CHECK:STDOUT:   %U.patt.loc122_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc122_4.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.as_type.loc123_35.1 => constants.%Int32
// CHECK:STDOUT:   %AddWith.type.loc123_35.1 => constants.%AddWith.type.e0b
// CHECK:STDOUT:   %facet_type.loc123_19 => constants.%facet_type.20d
// CHECK:STDOUT:   %.Self.frozen.loc123_37.1 => constants.%.Self.frozen.10b
// CHECK:STDOUT:   %require_complete.loc123 => constants.%complete_type.030
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.321
// CHECK:STDOUT:   %AddWith.assoc_type => constants.%AddWith.assoc_type.be8
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.dbe
// CHECK:STDOUT:   %rewrite.elem0.loc123_43.1 => constants.%rewrite.elem0.f56
// CHECK:STDOUT:   %Result.as_type.loc123_53.1 => constants.%Int64
// CHECK:STDOUT:   %.Self => constants.%.Self.e2a
// CHECK:STDOUT:   %rewrite.elem0.loc123_43.2 => constants.%rewrite.elem0.27b
// CHECK:STDOUT:   %facet_type.loc123_37 => constants.%facet_type.26f
// CHECK:STDOUT:   %pattern_type.loc123 => constants.%pattern_type.964
// CHECK:STDOUT:   %T.patt.loc123_4.2 => constants.%T.patt.5dd
// CHECK:STDOUT:   %T.loc123_4.1 => constants.%facet_value.7d9
// CHECK:STDOUT:   %pattern_type.loc124_16 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %result.param_patt.loc124_16.2 => constants.%result.param_patt.1e1
// CHECK:STDOUT:   %result.patt.loc124_16.2 => constants.%result.patt.93b
// CHECK:STDOUT:   %T.as_type.loc124_29.1 => constants.%Int64
// CHECK:STDOUT:   %pattern_type.loc124_27 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %x.param_patt.loc124_27.2 => constants.%x.param_patt.e68
// CHECK:STDOUT:   %x.patt.loc124_27.2 => constants.%x.patt.7aa
// CHECK:STDOUT:   %pattern_type.loc124_33 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc124_33.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc124_33.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc124_16 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc124_27 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc124_33 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc126 => constants.%complete_type.c70
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.4c1
// CHECK:STDOUT:   %AddWith.lookup_impl_witness => constants.%custom_witness.16b
// CHECK:STDOUT:   %AddWith.facet => constants.%AddWith.facet.955
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type => constants.%AddWith.WithSelf.Op.type.0e1
// CHECK:STDOUT:   %.loc126_5.6 => constants.%.8a5
// CHECK:STDOUT:   %impl.elem1.loc126_5.2 => constants.%Op.72717c.11
// CHECK:STDOUT:   %specific_impl_fn.loc126_5.2 => constants.%Op.72717c.11
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.681
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SubWith.loc135(constants.%Destroy.facet.f79, constants.%Destroy.facet.2c6, constants.%facet_value.f67) {
// CHECK:STDOUT:   %Result.patt.loc132_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc132_9.1 => constants.%Destroy.facet.f79
// CHECK:STDOUT:   %U.patt.loc133_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc133_4.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.as_type.loc134_35.1 => constants.%Int32
// CHECK:STDOUT:   %SubWith.type.loc134_35.1 => constants.%SubWith.type.090
// CHECK:STDOUT:   %facet_type.loc134_19 => constants.%facet_type.8ee
// CHECK:STDOUT:   %.Self.frozen.loc134_37.1 => constants.%.Self.frozen.35f
// CHECK:STDOUT:   %require_complete.loc134 => constants.%complete_type.3cb
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.9b7
// CHECK:STDOUT:   %SubWith.assoc_type => constants.%SubWith.assoc_type.dae
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.978
// CHECK:STDOUT:   %rewrite.elem0.loc134_43.1 => constants.%rewrite.elem0.2d7
// CHECK:STDOUT:   %Result.as_type.loc134_53.1 => constants.%Int64
// CHECK:STDOUT:   %.Self => constants.%.Self.9f1
// CHECK:STDOUT:   %rewrite.elem0.loc134_43.2 => constants.%rewrite.elem0.19f
// CHECK:STDOUT:   %facet_type.loc134_37 => constants.%facet_type.392
// CHECK:STDOUT:   %pattern_type.loc134 => constants.%pattern_type.e32
// CHECK:STDOUT:   %T.patt.loc134_4.2 => constants.%T.patt.7a7
// CHECK:STDOUT:   %T.loc134_4.1 => constants.%facet_value.f67
// CHECK:STDOUT:   %pattern_type.loc135_16 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %result.param_patt.loc135_16.2 => constants.%result.param_patt.1e1
// CHECK:STDOUT:   %result.patt.loc135_16.2 => constants.%result.patt.93b
// CHECK:STDOUT:   %T.as_type.loc135_29.1 => constants.%Int64
// CHECK:STDOUT:   %pattern_type.loc135_27 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %x.param_patt.loc135_27.2 => constants.%x.param_patt.e68
// CHECK:STDOUT:   %x.patt.loc135_27.2 => constants.%x.patt.7aa
// CHECK:STDOUT:   %pattern_type.loc135_33 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc135_33.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc135_33.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc135_16 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc135_27 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc135_33 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc137 => constants.%complete_type.d79
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.3ad
// CHECK:STDOUT:   %SubWith.lookup_impl_witness => constants.%custom_witness.21a
// CHECK:STDOUT:   %SubWith.facet => constants.%SubWith.facet.567
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type => constants.%SubWith.WithSelf.Op.type.7fd
// CHECK:STDOUT:   %.loc137_5.6 => constants.%.7b6
// CHECK:STDOUT:   %impl.elem1.loc137_5.2 => constants.%Op.72717c.12
// CHECK:STDOUT:   %specific_impl_fn.loc137_5.2 => constants.%Op.72717c.12
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.681
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @MulWith.loc146(constants.%Destroy.facet.f79, constants.%Destroy.facet.2c6, constants.%facet_value.ee0) {
// CHECK:STDOUT:   %Result.patt.loc143_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc143_9.1 => constants.%Destroy.facet.f79
// CHECK:STDOUT:   %U.patt.loc144_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc144_4.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.as_type.loc145_35.1 => constants.%Int32
// CHECK:STDOUT:   %MulWith.type.loc145_35.1 => constants.%MulWith.type.930
// CHECK:STDOUT:   %facet_type.loc145_19 => constants.%facet_type.c55
// CHECK:STDOUT:   %.Self.frozen.loc145_37.1 => constants.%.Self.frozen.1c5
// CHECK:STDOUT:   %require_complete.loc145 => constants.%complete_type.31f
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.190
// CHECK:STDOUT:   %MulWith.assoc_type => constants.%MulWith.assoc_type.ab1
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.47f
// CHECK:STDOUT:   %rewrite.elem0.loc145_43.1 => constants.%rewrite.elem0.0ea
// CHECK:STDOUT:   %Result.as_type.loc145_53.1 => constants.%Int64
// CHECK:STDOUT:   %.Self => constants.%.Self.bdb
// CHECK:STDOUT:   %rewrite.elem0.loc145_43.2 => constants.%rewrite.elem0.ebd
// CHECK:STDOUT:   %facet_type.loc145_37 => constants.%facet_type.841
// CHECK:STDOUT:   %pattern_type.loc145 => constants.%pattern_type.59b
// CHECK:STDOUT:   %T.patt.loc145_4.2 => constants.%T.patt.6cc
// CHECK:STDOUT:   %T.loc145_4.1 => constants.%facet_value.ee0
// CHECK:STDOUT:   %pattern_type.loc146_16 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %result.param_patt.loc146_16.2 => constants.%result.param_patt.1e1
// CHECK:STDOUT:   %result.patt.loc146_16.2 => constants.%result.patt.93b
// CHECK:STDOUT:   %T.as_type.loc146_29.1 => constants.%Int64
// CHECK:STDOUT:   %pattern_type.loc146_27 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %x.param_patt.loc146_27.2 => constants.%x.param_patt.e68
// CHECK:STDOUT:   %x.patt.loc146_27.2 => constants.%x.patt.7aa
// CHECK:STDOUT:   %pattern_type.loc146_33 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc146_33.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc146_33.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc146_16 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc146_27 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc146_33 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc148 => constants.%complete_type.7e8
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.4c9
// CHECK:STDOUT:   %MulWith.lookup_impl_witness => constants.%custom_witness.798
// CHECK:STDOUT:   %MulWith.facet => constants.%MulWith.facet.c2a
// CHECK:STDOUT:   %MulWith.WithSelf.Op.type => constants.%MulWith.WithSelf.Op.type.c3e
// CHECK:STDOUT:   %.loc148_5.6 => constants.%.934
// CHECK:STDOUT:   %impl.elem1.loc148_5.2 => constants.%Op.72717c.13
// CHECK:STDOUT:   %specific_impl_fn.loc148_5.2 => constants.%Op.72717c.13
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.681
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @DivWith.loc157(constants.%Destroy.facet.f79, constants.%Destroy.facet.2c6, constants.%facet_value.7fe) {
// CHECK:STDOUT:   %Result.patt.loc154_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc154_9.1 => constants.%Destroy.facet.f79
// CHECK:STDOUT:   %U.patt.loc155_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc155_4.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.as_type.loc156_35.1 => constants.%Int32
// CHECK:STDOUT:   %DivWith.type.loc156_35.1 => constants.%DivWith.type.937
// CHECK:STDOUT:   %facet_type.loc156_19 => constants.%facet_type.6ed
// CHECK:STDOUT:   %.Self.frozen.loc156_37.1 => constants.%.Self.frozen.958
// CHECK:STDOUT:   %require_complete.loc156 => constants.%complete_type.fdd
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.0f4
// CHECK:STDOUT:   %DivWith.assoc_type => constants.%DivWith.assoc_type.22f
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.1f1
// CHECK:STDOUT:   %rewrite.elem0.loc156_43.1 => constants.%rewrite.elem0.6c5
// CHECK:STDOUT:   %Result.as_type.loc156_53.1 => constants.%Int64
// CHECK:STDOUT:   %.Self => constants.%.Self.e69
// CHECK:STDOUT:   %rewrite.elem0.loc156_43.2 => constants.%rewrite.elem0.c95
// CHECK:STDOUT:   %facet_type.loc156_37 => constants.%facet_type.bfa
// CHECK:STDOUT:   %pattern_type.loc156 => constants.%pattern_type.0f9
// CHECK:STDOUT:   %T.patt.loc156_4.2 => constants.%T.patt.92a
// CHECK:STDOUT:   %T.loc156_4.1 => constants.%facet_value.7fe
// CHECK:STDOUT:   %pattern_type.loc157_16 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %result.param_patt.loc157_16.2 => constants.%result.param_patt.1e1
// CHECK:STDOUT:   %result.patt.loc157_16.2 => constants.%result.patt.93b
// CHECK:STDOUT:   %T.as_type.loc157_29.1 => constants.%Int64
// CHECK:STDOUT:   %pattern_type.loc157_27 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %x.param_patt.loc157_27.2 => constants.%x.param_patt.e68
// CHECK:STDOUT:   %x.patt.loc157_27.2 => constants.%x.patt.7aa
// CHECK:STDOUT:   %pattern_type.loc157_33 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc157_33.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc157_33.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc157_16 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc157_27 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc157_33 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc159 => constants.%complete_type.3d5
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.402
// CHECK:STDOUT:   %DivWith.lookup_impl_witness => constants.%custom_witness.37f
// CHECK:STDOUT:   %DivWith.facet => constants.%DivWith.facet.197
// CHECK:STDOUT:   %DivWith.WithSelf.Op.type => constants.%DivWith.WithSelf.Op.type.cf9
// CHECK:STDOUT:   %.loc159_5.6 => constants.%.ada
// CHECK:STDOUT:   %impl.elem1.loc159_5.2 => constants.%Op.72717c.14
// CHECK:STDOUT:   %specific_impl_fn.loc159_5.2 => constants.%Op.72717c.14
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.681
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ModWith.loc168(constants.%Destroy.facet.f79, constants.%Destroy.facet.2c6, constants.%facet_value.792) {
// CHECK:STDOUT:   %Result.patt.loc165_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc165_9.1 => constants.%Destroy.facet.f79
// CHECK:STDOUT:   %U.patt.loc166_4.2 => constants.%U.patt.316
// CHECK:STDOUT:   %U.loc166_4.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %U.as_type.loc167_35.1 => constants.%Int32
// CHECK:STDOUT:   %ModWith.type.loc167_35.1 => constants.%ModWith.type.a4b
// CHECK:STDOUT:   %facet_type.loc167_19 => constants.%facet_type.6fe
// CHECK:STDOUT:   %.Self.frozen.loc167_37.1 => constants.%.Self.frozen.a98
// CHECK:STDOUT:   %require_complete.loc167 => constants.%complete_type.8ab
// CHECK:STDOUT:   %.Self.frozen.as_type => constants.%.Self.frozen.as_type.920
// CHECK:STDOUT:   %ModWith.assoc_type => constants.%ModWith.assoc_type.021
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.3d8
// CHECK:STDOUT:   %rewrite.elem0.loc167_43.1 => constants.%rewrite.elem0.c57
// CHECK:STDOUT:   %Result.as_type.loc167_53.1 => constants.%Int64
// CHECK:STDOUT:   %.Self => constants.%.Self.6e5
// CHECK:STDOUT:   %rewrite.elem0.loc167_43.2 => constants.%rewrite.elem0.357b
// CHECK:STDOUT:   %facet_type.loc167_37 => constants.%facet_type.cfc
// CHECK:STDOUT:   %pattern_type.loc167 => constants.%pattern_type.b53
// CHECK:STDOUT:   %T.patt.loc167_4.2 => constants.%T.patt.aec
// CHECK:STDOUT:   %T.loc167_4.1 => constants.%facet_value.792
// CHECK:STDOUT:   %pattern_type.loc168_16 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %result.param_patt.loc168_16.2 => constants.%result.param_patt.1e1
// CHECK:STDOUT:   %result.patt.loc168_16.2 => constants.%result.patt.93b
// CHECK:STDOUT:   %T.as_type.loc168_29.1 => constants.%Int64
// CHECK:STDOUT:   %pattern_type.loc168_27 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %x.param_patt.loc168_27.2 => constants.%x.param_patt.e68
// CHECK:STDOUT:   %x.patt.loc168_27.2 => constants.%x.patt.7aa
// CHECK:STDOUT:   %pattern_type.loc168_33 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc168_33.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc168_33.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc168_16 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc168_27 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc168_33 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc170 => constants.%complete_type.ab7
// CHECK:STDOUT:   %assoc1 => constants.%assoc1.5f9
// CHECK:STDOUT:   %ModWith.lookup_impl_witness => constants.%custom_witness.981
// CHECK:STDOUT:   %ModWith.facet => constants.%ModWith.facet.69f
// CHECK:STDOUT:   %ModWith.WithSelf.Op.type => constants.%ModWith.WithSelf.Op.type.2b8
// CHECK:STDOUT:   %.loc170_5.6 => constants.%.2ea
// CHECK:STDOUT:   %impl.elem1.loc170_5.2 => constants.%Op.72717c.15
// CHECK:STDOUT:   %specific_impl_fn.loc170_5.2 => constants.%Op.72717c.15
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.681
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AddAssignWith.loc225(constants.%U.d9f, constants.%T.785) {
// CHECK:STDOUT:   %U.patt.loc225_19.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc225_19.1 => constants.%U.d9f
// CHECK:STDOUT:   %AddAssignWith.type.loc225_50.1 => constants.%AddAssignWith.type.fe89b4.2
// CHECK:STDOUT:   %pattern_type.loc225_28 => constants.%pattern_type.9c7
// CHECK:STDOUT:   %T.patt.loc225_28.2 => constants.%T.patt.f5c
// CHECK:STDOUT:   %T.loc225_28.1 => constants.%T.785
// CHECK:STDOUT:   %T.as_type.loc225_60.1 => constants.%T.as_type.0b2
// CHECK:STDOUT:   %pattern_type.loc225_58 => constants.%pattern_type.11e780.2
// CHECK:STDOUT:   %x.patt.loc225_58.2 => constants.%x.patt.c41
// CHECK:STDOUT:   %x.param_patt.loc225_53.2 => constants.%x.param_patt.e93
// CHECK:STDOUT:   %pattern_type.loc225_64 => constants.%pattern_type.e6836e.3
// CHECK:STDOUT:   %y.param_patt.loc225_64.2 => constants.%y.param_patt.dea
// CHECK:STDOUT:   %y.patt.loc225_64.2 => constants.%y.patt.86c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SubAssignWith.loc231(constants.%U.d9f, constants.%T.7a9) {
// CHECK:STDOUT:   %U.patt.loc231_19.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc231_19.1 => constants.%U.d9f
// CHECK:STDOUT:   %SubAssignWith.type.loc231_50.1 => constants.%SubAssignWith.type.2b63c1.2
// CHECK:STDOUT:   %pattern_type.loc231_28 => constants.%pattern_type.cb9
// CHECK:STDOUT:   %T.patt.loc231_28.2 => constants.%T.patt.a4a
// CHECK:STDOUT:   %T.loc231_28.1 => constants.%T.7a9
// CHECK:STDOUT:   %T.as_type.loc231_60.1 => constants.%T.as_type.7d6
// CHECK:STDOUT:   %pattern_type.loc231_58 => constants.%pattern_type.7c6090.2
// CHECK:STDOUT:   %x.patt.loc231_58.2 => constants.%x.patt.af4
// CHECK:STDOUT:   %x.param_patt.loc231_53.2 => constants.%x.param_patt.600
// CHECK:STDOUT:   %pattern_type.loc231_64 => constants.%pattern_type.e6836e.3
// CHECK:STDOUT:   %y.param_patt.loc231_64.2 => constants.%y.param_patt.dea
// CHECK:STDOUT:   %y.patt.loc231_64.2 => constants.%y.patt.86c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @MulAssignWith.loc237(constants.%U.d9f, constants.%T.da8) {
// CHECK:STDOUT:   %U.patt.loc237_19.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc237_19.1 => constants.%U.d9f
// CHECK:STDOUT:   %MulAssignWith.type.loc237_50.1 => constants.%MulAssignWith.type.9b4d77.2
// CHECK:STDOUT:   %pattern_type.loc237_28 => constants.%pattern_type.878
// CHECK:STDOUT:   %T.patt.loc237_28.2 => constants.%T.patt.26b
// CHECK:STDOUT:   %T.loc237_28.1 => constants.%T.da8
// CHECK:STDOUT:   %T.as_type.loc237_60.1 => constants.%T.as_type.45d
// CHECK:STDOUT:   %pattern_type.loc237_58 => constants.%pattern_type.88bc1e.2
// CHECK:STDOUT:   %x.patt.loc237_58.2 => constants.%x.patt.4f5
// CHECK:STDOUT:   %x.param_patt.loc237_53.2 => constants.%x.param_patt.51a
// CHECK:STDOUT:   %pattern_type.loc237_64 => constants.%pattern_type.e6836e.3
// CHECK:STDOUT:   %y.param_patt.loc237_64.2 => constants.%y.param_patt.dea
// CHECK:STDOUT:   %y.patt.loc237_64.2 => constants.%y.patt.86c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @DivAssignWith.loc243(constants.%U.d9f, constants.%T.ac6) {
// CHECK:STDOUT:   %U.patt.loc243_19.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc243_19.1 => constants.%U.d9f
// CHECK:STDOUT:   %DivAssignWith.type.loc243_50.1 => constants.%DivAssignWith.type.963536.2
// CHECK:STDOUT:   %pattern_type.loc243_28 => constants.%pattern_type.812
// CHECK:STDOUT:   %T.patt.loc243_28.2 => constants.%T.patt.2e4
// CHECK:STDOUT:   %T.loc243_28.1 => constants.%T.ac6
// CHECK:STDOUT:   %T.as_type.loc243_60.1 => constants.%T.as_type.8ac
// CHECK:STDOUT:   %pattern_type.loc243_58 => constants.%pattern_type.95a344.2
// CHECK:STDOUT:   %x.patt.loc243_58.2 => constants.%x.patt.ae0
// CHECK:STDOUT:   %x.param_patt.loc243_53.2 => constants.%x.param_patt.ae4
// CHECK:STDOUT:   %pattern_type.loc243_64 => constants.%pattern_type.e6836e.3
// CHECK:STDOUT:   %y.param_patt.loc243_64.2 => constants.%y.param_patt.dea
// CHECK:STDOUT:   %y.patt.loc243_64.2 => constants.%y.patt.86c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ModAssignWith.loc249(constants.%U.d9f, constants.%T.47e) {
// CHECK:STDOUT:   %U.patt.loc249_19.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc249_19.1 => constants.%U.d9f
// CHECK:STDOUT:   %ModAssignWith.type.loc249_50.1 => constants.%ModAssignWith.type.51c5b1.2
// CHECK:STDOUT:   %pattern_type.loc249_28 => constants.%pattern_type.66c
// CHECK:STDOUT:   %T.patt.loc249_28.2 => constants.%T.patt.b12
// CHECK:STDOUT:   %T.loc249_28.1 => constants.%T.47e
// CHECK:STDOUT:   %T.as_type.loc249_60.1 => constants.%T.as_type.0661
// CHECK:STDOUT:   %pattern_type.loc249_58 => constants.%pattern_type.348185.2
// CHECK:STDOUT:   %x.patt.loc249_58.2 => constants.%x.patt.923
// CHECK:STDOUT:   %x.param_patt.loc249_53.2 => constants.%x.param_patt.86c
// CHECK:STDOUT:   %pattern_type.loc249_64 => constants.%pattern_type.e6836e.3
// CHECK:STDOUT:   %y.param_patt.loc249_64.2 => constants.%y.param_patt.dea
// CHECK:STDOUT:   %y.patt.loc249_64.2 => constants.%y.patt.86c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AddAssignWith.loc225(constants.%i16, constants.%AddAssignWith.facet.929) {
// CHECK:STDOUT:   %U.patt.loc225_19.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc225_19.1 => constants.%i16
// CHECK:STDOUT:   %AddAssignWith.type.loc225_50.1 => constants.%AddAssignWith.type.8d8
// CHECK:STDOUT:   %pattern_type.loc225_28 => constants.%pattern_type.068
// CHECK:STDOUT:   %T.patt.loc225_28.2 => constants.%T.patt.5c1
// CHECK:STDOUT:   %T.loc225_28.1 => constants.%AddAssignWith.facet.929
// CHECK:STDOUT:   %T.as_type.loc225_60.1 => constants.%Int16
// CHECK:STDOUT:   %pattern_type.loc225_58 => constants.%pattern_type.785
// CHECK:STDOUT:   %x.patt.loc225_58.2 => constants.%x.patt.49e
// CHECK:STDOUT:   %x.param_patt.loc225_53.2 => constants.%x.param_patt.69a
// CHECK:STDOUT:   %pattern_type.loc225_64 => constants.%pattern_type.9bc
// CHECK:STDOUT:   %y.param_patt.loc225_64.2 => constants.%y.param_patt.322
// CHECK:STDOUT:   %y.patt.loc225_64.2 => constants.%y.patt.a3a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc225_53 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc225_64 => constants.%complete_type.2da
// CHECK:STDOUT:   %require_complete.loc227 => constants.%complete_type.76c
// CHECK:STDOUT:   %AddAssignWith.assoc_type => constants.%AddAssignWith.assoc_type.82a
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.c2b
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type => constants.%AddAssignWith.WithSelf.Op.type.dcb
// CHECK:STDOUT:   %.loc227_5.2 => constants.%.fe5
// CHECK:STDOUT:   %AddAssignWith.lookup_impl_witness => constants.%custom_witness.376
// CHECK:STDOUT:   %impl.elem0.loc227_5.2 => constants.%Int16.Op.a4e48d.11
// CHECK:STDOUT:   %specific_impl_fn.loc227_5.2 => constants.%Int16.Op.a4e48d.11
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SubAssignWith.loc231(constants.%i16, constants.%SubAssignWith.facet.5e8) {
// CHECK:STDOUT:   %U.patt.loc231_19.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc231_19.1 => constants.%i16
// CHECK:STDOUT:   %SubAssignWith.type.loc231_50.1 => constants.%SubAssignWith.type.3b5
// CHECK:STDOUT:   %pattern_type.loc231_28 => constants.%pattern_type.6f86
// CHECK:STDOUT:   %T.patt.loc231_28.2 => constants.%T.patt.28f
// CHECK:STDOUT:   %T.loc231_28.1 => constants.%SubAssignWith.facet.5e8
// CHECK:STDOUT:   %T.as_type.loc231_60.1 => constants.%Int16
// CHECK:STDOUT:   %pattern_type.loc231_58 => constants.%pattern_type.785
// CHECK:STDOUT:   %x.patt.loc231_58.2 => constants.%x.patt.49e
// CHECK:STDOUT:   %x.param_patt.loc231_53.2 => constants.%x.param_patt.69a
// CHECK:STDOUT:   %pattern_type.loc231_64 => constants.%pattern_type.9bc
// CHECK:STDOUT:   %y.param_patt.loc231_64.2 => constants.%y.param_patt.322
// CHECK:STDOUT:   %y.patt.loc231_64.2 => constants.%y.patt.a3a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc231_53 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc231_64 => constants.%complete_type.2da
// CHECK:STDOUT:   %require_complete.loc233 => constants.%complete_type.7e2
// CHECK:STDOUT:   %SubAssignWith.assoc_type => constants.%SubAssignWith.assoc_type.ecb
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.7ed
// CHECK:STDOUT:   %SubAssignWith.WithSelf.Op.type => constants.%SubAssignWith.WithSelf.Op.type.7df
// CHECK:STDOUT:   %.loc233_5.2 => constants.%.638
// CHECK:STDOUT:   %SubAssignWith.lookup_impl_witness => constants.%custom_witness.48a
// CHECK:STDOUT:   %impl.elem0.loc233_5.2 => constants.%Int16.Op.a4e48d.13
// CHECK:STDOUT:   %specific_impl_fn.loc233_5.2 => constants.%Int16.Op.a4e48d.13
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @MulAssignWith.loc237(constants.%i16, constants.%MulAssignWith.facet.4e0) {
// CHECK:STDOUT:   %U.patt.loc237_19.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc237_19.1 => constants.%i16
// CHECK:STDOUT:   %MulAssignWith.type.loc237_50.1 => constants.%MulAssignWith.type.1b7
// CHECK:STDOUT:   %pattern_type.loc237_28 => constants.%pattern_type.edf
// CHECK:STDOUT:   %T.patt.loc237_28.2 => constants.%T.patt.0ca
// CHECK:STDOUT:   %T.loc237_28.1 => constants.%MulAssignWith.facet.4e0
// CHECK:STDOUT:   %T.as_type.loc237_60.1 => constants.%Int16
// CHECK:STDOUT:   %pattern_type.loc237_58 => constants.%pattern_type.785
// CHECK:STDOUT:   %x.patt.loc237_58.2 => constants.%x.patt.49e
// CHECK:STDOUT:   %x.param_patt.loc237_53.2 => constants.%x.param_patt.69a
// CHECK:STDOUT:   %pattern_type.loc237_64 => constants.%pattern_type.9bc
// CHECK:STDOUT:   %y.param_patt.loc237_64.2 => constants.%y.param_patt.322
// CHECK:STDOUT:   %y.patt.loc237_64.2 => constants.%y.patt.a3a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc237_53 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc237_64 => constants.%complete_type.2da
// CHECK:STDOUT:   %require_complete.loc239 => constants.%complete_type.0a3
// CHECK:STDOUT:   %MulAssignWith.assoc_type => constants.%MulAssignWith.assoc_type.89a
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.594
// CHECK:STDOUT:   %MulAssignWith.WithSelf.Op.type => constants.%MulAssignWith.WithSelf.Op.type.d67
// CHECK:STDOUT:   %.loc239_5.2 => constants.%.302
// CHECK:STDOUT:   %MulAssignWith.lookup_impl_witness => constants.%custom_witness.d33
// CHECK:STDOUT:   %impl.elem0.loc239_5.2 => constants.%Int16.Op.a4e48d.14
// CHECK:STDOUT:   %specific_impl_fn.loc239_5.2 => constants.%Int16.Op.a4e48d.14
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @DivAssignWith.loc243(constants.%i16, constants.%DivAssignWith.facet.7a1) {
// CHECK:STDOUT:   %U.patt.loc243_19.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc243_19.1 => constants.%i16
// CHECK:STDOUT:   %DivAssignWith.type.loc243_50.1 => constants.%DivAssignWith.type.a66
// CHECK:STDOUT:   %pattern_type.loc243_28 => constants.%pattern_type.cc7
// CHECK:STDOUT:   %T.patt.loc243_28.2 => constants.%T.patt.d23
// CHECK:STDOUT:   %T.loc243_28.1 => constants.%DivAssignWith.facet.7a1
// CHECK:STDOUT:   %T.as_type.loc243_60.1 => constants.%Int16
// CHECK:STDOUT:   %pattern_type.loc243_58 => constants.%pattern_type.785
// CHECK:STDOUT:   %x.patt.loc243_58.2 => constants.%x.patt.49e
// CHECK:STDOUT:   %x.param_patt.loc243_53.2 => constants.%x.param_patt.69a
// CHECK:STDOUT:   %pattern_type.loc243_64 => constants.%pattern_type.9bc
// CHECK:STDOUT:   %y.param_patt.loc243_64.2 => constants.%y.param_patt.322
// CHECK:STDOUT:   %y.patt.loc243_64.2 => constants.%y.patt.a3a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc243_53 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc243_64 => constants.%complete_type.2da
// CHECK:STDOUT:   %require_complete.loc245 => constants.%complete_type.5a4
// CHECK:STDOUT:   %DivAssignWith.assoc_type => constants.%DivAssignWith.assoc_type.fae
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.5eb
// CHECK:STDOUT:   %DivAssignWith.WithSelf.Op.type => constants.%DivAssignWith.WithSelf.Op.type.699
// CHECK:STDOUT:   %.loc245_5.2 => constants.%.14a
// CHECK:STDOUT:   %DivAssignWith.lookup_impl_witness => constants.%custom_witness.a6a
// CHECK:STDOUT:   %impl.elem0.loc245_5.2 => constants.%Int16.Op.a4e48d.15
// CHECK:STDOUT:   %specific_impl_fn.loc245_5.2 => constants.%Int16.Op.a4e48d.15
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ModAssignWith.loc249(constants.%i16, constants.%ModAssignWith.facet.1ea) {
// CHECK:STDOUT:   %U.patt.loc249_19.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc249_19.1 => constants.%i16
// CHECK:STDOUT:   %ModAssignWith.type.loc249_50.1 => constants.%ModAssignWith.type.f16
// CHECK:STDOUT:   %pattern_type.loc249_28 => constants.%pattern_type.df5
// CHECK:STDOUT:   %T.patt.loc249_28.2 => constants.%T.patt.e0b
// CHECK:STDOUT:   %T.loc249_28.1 => constants.%ModAssignWith.facet.1ea
// CHECK:STDOUT:   %T.as_type.loc249_60.1 => constants.%Int16
// CHECK:STDOUT:   %pattern_type.loc249_58 => constants.%pattern_type.785
// CHECK:STDOUT:   %x.patt.loc249_58.2 => constants.%x.patt.49e
// CHECK:STDOUT:   %x.param_patt.loc249_53.2 => constants.%x.param_patt.69a
// CHECK:STDOUT:   %pattern_type.loc249_64 => constants.%pattern_type.9bc
// CHECK:STDOUT:   %y.param_patt.loc249_64.2 => constants.%y.param_patt.322
// CHECK:STDOUT:   %y.patt.loc249_64.2 => constants.%y.patt.a3a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc249_53 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %require_complete.loc249_64 => constants.%complete_type.2da
// CHECK:STDOUT:   %require_complete.loc251 => constants.%complete_type.94e
// CHECK:STDOUT:   %ModAssignWith.assoc_type => constants.%ModAssignWith.assoc_type.725
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.f16
// CHECK:STDOUT:   %ModAssignWith.WithSelf.Op.type => constants.%ModAssignWith.WithSelf.Op.type.01a
// CHECK:STDOUT:   %.loc251_5.2 => constants.%.6a1
// CHECK:STDOUT:   %ModAssignWith.lookup_impl_witness => constants.%custom_witness.155
// CHECK:STDOUT:   %impl.elem0.loc251_5.2 => constants.%Int16.Op.a4e48d.16
// CHECK:STDOUT:   %specific_impl_fn.loc251_5.2 => constants.%Int16.Op.a4e48d.16
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AddAssignWith.loc225(constants.%Int32, constants.%AddAssignWith.facet.8c3) {
// CHECK:STDOUT:   %U.patt.loc225_19.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc225_19.1 => constants.%Int32
// CHECK:STDOUT:   %AddAssignWith.type.loc225_50.1 => constants.%AddAssignWith.type.1d0
// CHECK:STDOUT:   %pattern_type.loc225_28 => constants.%pattern_type.634
// CHECK:STDOUT:   %T.patt.loc225_28.2 => constants.%T.patt.49d
// CHECK:STDOUT:   %T.loc225_28.1 => constants.%AddAssignWith.facet.8c3
// CHECK:STDOUT:   %T.as_type.loc225_60.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc225_58 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.patt.loc225_58.2 => constants.%x.patt.d79
// CHECK:STDOUT:   %x.param_patt.loc225_53.2 => constants.%x.param_patt.0c7
// CHECK:STDOUT:   %pattern_type.loc225_64 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc225_64.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc225_64.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc225_53 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc225_64 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc227 => constants.%complete_type.82f
// CHECK:STDOUT:   %AddAssignWith.assoc_type => constants.%AddAssignWith.assoc_type.c4c
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.b7e
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type => constants.%AddAssignWith.WithSelf.Op.type.b61
// CHECK:STDOUT:   %.loc227_5.2 => constants.%.9e0
// CHECK:STDOUT:   %AddAssignWith.lookup_impl_witness => constants.%custom_witness.524
// CHECK:STDOUT:   %impl.elem0.loc227_5.2 => constants.%Int32.Op.0edc53.11
// CHECK:STDOUT:   %specific_impl_fn.loc227_5.2 => constants.%Int32.Op.0edc53.11
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SubAssignWith.loc231(constants.%Int32, constants.%SubAssignWith.facet.378) {
// CHECK:STDOUT:   %U.patt.loc231_19.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc231_19.1 => constants.%Int32
// CHECK:STDOUT:   %SubAssignWith.type.loc231_50.1 => constants.%SubAssignWith.type.0e5
// CHECK:STDOUT:   %pattern_type.loc231_28 => constants.%pattern_type.d0d
// CHECK:STDOUT:   %T.patt.loc231_28.2 => constants.%T.patt.29c
// CHECK:STDOUT:   %T.loc231_28.1 => constants.%SubAssignWith.facet.378
// CHECK:STDOUT:   %T.as_type.loc231_60.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc231_58 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.patt.loc231_58.2 => constants.%x.patt.d79
// CHECK:STDOUT:   %x.param_patt.loc231_53.2 => constants.%x.param_patt.0c7
// CHECK:STDOUT:   %pattern_type.loc231_64 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc231_64.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc231_64.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc231_53 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc231_64 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc233 => constants.%complete_type.15a
// CHECK:STDOUT:   %SubAssignWith.assoc_type => constants.%SubAssignWith.assoc_type.2e9
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.576
// CHECK:STDOUT:   %SubAssignWith.WithSelf.Op.type => constants.%SubAssignWith.WithSelf.Op.type.7d5
// CHECK:STDOUT:   %.loc233_5.2 => constants.%.4b3
// CHECK:STDOUT:   %SubAssignWith.lookup_impl_witness => constants.%custom_witness.3903
// CHECK:STDOUT:   %impl.elem0.loc233_5.2 => constants.%Int32.Op.0edc53.13
// CHECK:STDOUT:   %specific_impl_fn.loc233_5.2 => constants.%Int32.Op.0edc53.13
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @MulAssignWith.loc237(constants.%Int32, constants.%MulAssignWith.facet.831) {
// CHECK:STDOUT:   %U.patt.loc237_19.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc237_19.1 => constants.%Int32
// CHECK:STDOUT:   %MulAssignWith.type.loc237_50.1 => constants.%MulAssignWith.type.7c1
// CHECK:STDOUT:   %pattern_type.loc237_28 => constants.%pattern_type.2f9
// CHECK:STDOUT:   %T.patt.loc237_28.2 => constants.%T.patt.369
// CHECK:STDOUT:   %T.loc237_28.1 => constants.%MulAssignWith.facet.831
// CHECK:STDOUT:   %T.as_type.loc237_60.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc237_58 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.patt.loc237_58.2 => constants.%x.patt.d79
// CHECK:STDOUT:   %x.param_patt.loc237_53.2 => constants.%x.param_patt.0c7
// CHECK:STDOUT:   %pattern_type.loc237_64 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc237_64.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc237_64.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc237_53 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc237_64 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc239 => constants.%complete_type.619
// CHECK:STDOUT:   %MulAssignWith.assoc_type => constants.%MulAssignWith.assoc_type.cbc
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.9a2
// CHECK:STDOUT:   %MulAssignWith.WithSelf.Op.type => constants.%MulAssignWith.WithSelf.Op.type.6c8
// CHECK:STDOUT:   %.loc239_5.2 => constants.%.481e
// CHECK:STDOUT:   %MulAssignWith.lookup_impl_witness => constants.%custom_witness.58e
// CHECK:STDOUT:   %impl.elem0.loc239_5.2 => constants.%Int32.Op.0edc53.14
// CHECK:STDOUT:   %specific_impl_fn.loc239_5.2 => constants.%Int32.Op.0edc53.14
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @DivAssignWith.loc243(constants.%Int32, constants.%DivAssignWith.facet.b50) {
// CHECK:STDOUT:   %U.patt.loc243_19.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc243_19.1 => constants.%Int32
// CHECK:STDOUT:   %DivAssignWith.type.loc243_50.1 => constants.%DivAssignWith.type.957
// CHECK:STDOUT:   %pattern_type.loc243_28 => constants.%pattern_type.379
// CHECK:STDOUT:   %T.patt.loc243_28.2 => constants.%T.patt.413
// CHECK:STDOUT:   %T.loc243_28.1 => constants.%DivAssignWith.facet.b50
// CHECK:STDOUT:   %T.as_type.loc243_60.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc243_58 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.patt.loc243_58.2 => constants.%x.patt.d79
// CHECK:STDOUT:   %x.param_patt.loc243_53.2 => constants.%x.param_patt.0c7
// CHECK:STDOUT:   %pattern_type.loc243_64 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc243_64.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc243_64.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc243_53 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc243_64 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc245 => constants.%complete_type.595
// CHECK:STDOUT:   %DivAssignWith.assoc_type => constants.%DivAssignWith.assoc_type.776
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.a841
// CHECK:STDOUT:   %DivAssignWith.WithSelf.Op.type => constants.%DivAssignWith.WithSelf.Op.type.2e9
// CHECK:STDOUT:   %.loc245_5.2 => constants.%.902
// CHECK:STDOUT:   %DivAssignWith.lookup_impl_witness => constants.%custom_witness.2b0
// CHECK:STDOUT:   %impl.elem0.loc245_5.2 => constants.%Int32.Op.0edc53.15
// CHECK:STDOUT:   %specific_impl_fn.loc245_5.2 => constants.%Int32.Op.0edc53.15
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ModAssignWith.loc249(constants.%Int32, constants.%ModAssignWith.facet.100) {
// CHECK:STDOUT:   %U.patt.loc249_19.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc249_19.1 => constants.%Int32
// CHECK:STDOUT:   %ModAssignWith.type.loc249_50.1 => constants.%ModAssignWith.type.438
// CHECK:STDOUT:   %pattern_type.loc249_28 => constants.%pattern_type.8dc
// CHECK:STDOUT:   %T.patt.loc249_28.2 => constants.%T.patt.095
// CHECK:STDOUT:   %T.loc249_28.1 => constants.%ModAssignWith.facet.100
// CHECK:STDOUT:   %T.as_type.loc249_60.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc249_58 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.patt.loc249_58.2 => constants.%x.patt.d79
// CHECK:STDOUT:   %x.param_patt.loc249_53.2 => constants.%x.param_patt.0c7
// CHECK:STDOUT:   %pattern_type.loc249_64 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc249_64.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc249_64.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc249_53 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc249_64 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc251 => constants.%complete_type.c02
// CHECK:STDOUT:   %ModAssignWith.assoc_type => constants.%ModAssignWith.assoc_type.7d0
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.85e
// CHECK:STDOUT:   %ModAssignWith.WithSelf.Op.type => constants.%ModAssignWith.WithSelf.Op.type.76e
// CHECK:STDOUT:   %.loc251_5.2 => constants.%.54d
// CHECK:STDOUT:   %ModAssignWith.lookup_impl_witness => constants.%custom_witness.ee1
// CHECK:STDOUT:   %impl.elem0.loc251_5.2 => constants.%Int32.Op.0edc53.16
// CHECK:STDOUT:   %specific_impl_fn.loc251_5.2 => constants.%Int32.Op.0edc53.16
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AddAssignWith.loc225(constants.%Int32, constants.%AddAssignWith.facet.263) {
// CHECK:STDOUT:   %U.patt.loc225_19.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc225_19.1 => constants.%Int32
// CHECK:STDOUT:   %AddAssignWith.type.loc225_50.1 => constants.%AddAssignWith.type.1d0
// CHECK:STDOUT:   %pattern_type.loc225_28 => constants.%pattern_type.634
// CHECK:STDOUT:   %T.patt.loc225_28.2 => constants.%T.patt.49d
// CHECK:STDOUT:   %T.loc225_28.1 => constants.%AddAssignWith.facet.263
// CHECK:STDOUT:   %T.as_type.loc225_60.1 => constants.%Int64
// CHECK:STDOUT:   %pattern_type.loc225_58 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %x.patt.loc225_58.2 => constants.%x.patt.ace
// CHECK:STDOUT:   %x.param_patt.loc225_53.2 => constants.%x.param_patt.b33
// CHECK:STDOUT:   %pattern_type.loc225_64 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc225_64.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc225_64.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc225_53 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc225_64 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc227 => constants.%complete_type.82f
// CHECK:STDOUT:   %AddAssignWith.assoc_type => constants.%AddAssignWith.assoc_type.c4c
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.b7e
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type => constants.%AddAssignWith.WithSelf.Op.type.585
// CHECK:STDOUT:   %.loc227_5.2 => constants.%.385
// CHECK:STDOUT:   %AddAssignWith.lookup_impl_witness => constants.%custom_witness.643
// CHECK:STDOUT:   %impl.elem0.loc227_5.2 => constants.%Int64.Op.5bedb3.1
// CHECK:STDOUT:   %specific_impl_fn.loc227_5.2 => constants.%Int64.Op.5bedb3.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SubAssignWith.loc231(constants.%Int32, constants.%SubAssignWith.facet.d85) {
// CHECK:STDOUT:   %U.patt.loc231_19.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc231_19.1 => constants.%Int32
// CHECK:STDOUT:   %SubAssignWith.type.loc231_50.1 => constants.%SubAssignWith.type.0e5
// CHECK:STDOUT:   %pattern_type.loc231_28 => constants.%pattern_type.d0d
// CHECK:STDOUT:   %T.patt.loc231_28.2 => constants.%T.patt.29c
// CHECK:STDOUT:   %T.loc231_28.1 => constants.%SubAssignWith.facet.d85
// CHECK:STDOUT:   %T.as_type.loc231_60.1 => constants.%Int64
// CHECK:STDOUT:   %pattern_type.loc231_58 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %x.patt.loc231_58.2 => constants.%x.patt.ace
// CHECK:STDOUT:   %x.param_patt.loc231_53.2 => constants.%x.param_patt.b33
// CHECK:STDOUT:   %pattern_type.loc231_64 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc231_64.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc231_64.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc231_53 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc231_64 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc233 => constants.%complete_type.15a
// CHECK:STDOUT:   %SubAssignWith.assoc_type => constants.%SubAssignWith.assoc_type.2e9
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.576
// CHECK:STDOUT:   %SubAssignWith.WithSelf.Op.type => constants.%SubAssignWith.WithSelf.Op.type.70b
// CHECK:STDOUT:   %.loc233_5.2 => constants.%.acb
// CHECK:STDOUT:   %SubAssignWith.lookup_impl_witness => constants.%custom_witness.46a
// CHECK:STDOUT:   %impl.elem0.loc233_5.2 => constants.%Int64.Op.5bedb3.3
// CHECK:STDOUT:   %specific_impl_fn.loc233_5.2 => constants.%Int64.Op.5bedb3.3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @MulAssignWith.loc237(constants.%Int32, constants.%MulAssignWith.facet.7a8) {
// CHECK:STDOUT:   %U.patt.loc237_19.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc237_19.1 => constants.%Int32
// CHECK:STDOUT:   %MulAssignWith.type.loc237_50.1 => constants.%MulAssignWith.type.7c1
// CHECK:STDOUT:   %pattern_type.loc237_28 => constants.%pattern_type.2f9
// CHECK:STDOUT:   %T.patt.loc237_28.2 => constants.%T.patt.369
// CHECK:STDOUT:   %T.loc237_28.1 => constants.%MulAssignWith.facet.7a8
// CHECK:STDOUT:   %T.as_type.loc237_60.1 => constants.%Int64
// CHECK:STDOUT:   %pattern_type.loc237_58 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %x.patt.loc237_58.2 => constants.%x.patt.ace
// CHECK:STDOUT:   %x.param_patt.loc237_53.2 => constants.%x.param_patt.b33
// CHECK:STDOUT:   %pattern_type.loc237_64 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc237_64.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc237_64.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc237_53 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc237_64 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc239 => constants.%complete_type.619
// CHECK:STDOUT:   %MulAssignWith.assoc_type => constants.%MulAssignWith.assoc_type.cbc
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.9a2
// CHECK:STDOUT:   %MulAssignWith.WithSelf.Op.type => constants.%MulAssignWith.WithSelf.Op.type.52b
// CHECK:STDOUT:   %.loc239_5.2 => constants.%.765
// CHECK:STDOUT:   %MulAssignWith.lookup_impl_witness => constants.%custom_witness.c2c
// CHECK:STDOUT:   %impl.elem0.loc239_5.2 => constants.%Int64.Op.5bedb3.4
// CHECK:STDOUT:   %specific_impl_fn.loc239_5.2 => constants.%Int64.Op.5bedb3.4
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @DivAssignWith.loc243(constants.%Int32, constants.%DivAssignWith.facet.94e) {
// CHECK:STDOUT:   %U.patt.loc243_19.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc243_19.1 => constants.%Int32
// CHECK:STDOUT:   %DivAssignWith.type.loc243_50.1 => constants.%DivAssignWith.type.957
// CHECK:STDOUT:   %pattern_type.loc243_28 => constants.%pattern_type.379
// CHECK:STDOUT:   %T.patt.loc243_28.2 => constants.%T.patt.413
// CHECK:STDOUT:   %T.loc243_28.1 => constants.%DivAssignWith.facet.94e
// CHECK:STDOUT:   %T.as_type.loc243_60.1 => constants.%Int64
// CHECK:STDOUT:   %pattern_type.loc243_58 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %x.patt.loc243_58.2 => constants.%x.patt.ace
// CHECK:STDOUT:   %x.param_patt.loc243_53.2 => constants.%x.param_patt.b33
// CHECK:STDOUT:   %pattern_type.loc243_64 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc243_64.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc243_64.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc243_53 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc243_64 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc245 => constants.%complete_type.595
// CHECK:STDOUT:   %DivAssignWith.assoc_type => constants.%DivAssignWith.assoc_type.776
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.a841
// CHECK:STDOUT:   %DivAssignWith.WithSelf.Op.type => constants.%DivAssignWith.WithSelf.Op.type.c21
// CHECK:STDOUT:   %.loc245_5.2 => constants.%.4a8
// CHECK:STDOUT:   %DivAssignWith.lookup_impl_witness => constants.%custom_witness.bb9
// CHECK:STDOUT:   %impl.elem0.loc245_5.2 => constants.%Int64.Op.5bedb3.5
// CHECK:STDOUT:   %specific_impl_fn.loc245_5.2 => constants.%Int64.Op.5bedb3.5
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ModAssignWith.loc249(constants.%Int32, constants.%ModAssignWith.facet.8e8) {
// CHECK:STDOUT:   %U.patt.loc249_19.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc249_19.1 => constants.%Int32
// CHECK:STDOUT:   %ModAssignWith.type.loc249_50.1 => constants.%ModAssignWith.type.438
// CHECK:STDOUT:   %pattern_type.loc249_28 => constants.%pattern_type.8dc
// CHECK:STDOUT:   %T.patt.loc249_28.2 => constants.%T.patt.095
// CHECK:STDOUT:   %T.loc249_28.1 => constants.%ModAssignWith.facet.8e8
// CHECK:STDOUT:   %T.as_type.loc249_60.1 => constants.%Int64
// CHECK:STDOUT:   %pattern_type.loc249_58 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %x.patt.loc249_58.2 => constants.%x.patt.ace
// CHECK:STDOUT:   %x.param_patt.loc249_53.2 => constants.%x.param_patt.b33
// CHECK:STDOUT:   %pattern_type.loc249_64 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc249_64.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc249_64.2 => constants.%y.patt.9e1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc249_53 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc249_64 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc251 => constants.%complete_type.c02
// CHECK:STDOUT:   %ModAssignWith.assoc_type => constants.%ModAssignWith.assoc_type.7d0
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.85e
// CHECK:STDOUT:   %ModAssignWith.WithSelf.Op.type => constants.%ModAssignWith.WithSelf.Op.type.702
// CHECK:STDOUT:   %.loc251_5.2 => constants.%.ff6
// CHECK:STDOUT:   %ModAssignWith.lookup_impl_witness => constants.%custom_witness.5bc
// CHECK:STDOUT:   %impl.elem0.loc251_5.2 => constants.%Int64.Op.5bedb3.6
// CHECK:STDOUT:   %specific_impl_fn.loc251_5.2 => constants.%Int64.Op.5bedb3.6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestInc(constants.%T.898) {
// CHECK:STDOUT:   %T.patt.loc278_13.2 => constants.%T.patt.4f4
// CHECK:STDOUT:   %T.loc278_13.1 => constants.%T.898
// CHECK:STDOUT:   %T.as_type.loc278_32.1 => constants.%T.as_type.4dd
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.3e932f.2
// CHECK:STDOUT:   %x.patt.loc278_30.2 => constants.%x.patt.768
// CHECK:STDOUT:   %x.param_patt.loc278_25.2 => constants.%x.param_patt.f82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestDec(constants.%T.1e9) {
// CHECK:STDOUT:   %T.patt.loc284_13.2 => constants.%T.patt.22f
// CHECK:STDOUT:   %T.loc284_13.1 => constants.%T.1e9
// CHECK:STDOUT:   %T.as_type.loc284_32.1 => constants.%T.as_type.976
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.ea8799.2
// CHECK:STDOUT:   %x.patt.loc284_30.2 => constants.%x.patt.32c
// CHECK:STDOUT:   %x.param_patt.loc284_25.2 => constants.%x.param_patt.229
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestNegate(constants.%Result, constants.%T.b50) {
// CHECK:STDOUT:   %Result.patt.loc292_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc292_9.1 => constants.%Result
// CHECK:STDOUT:   %Result.as_type.loc293_49.1 => constants.%Result.as_type
// CHECK:STDOUT:   %facet_type => constants.%facet_type.547
// CHECK:STDOUT:   %pattern_type.loc293 => constants.%pattern_type.023
// CHECK:STDOUT:   %T.patt.loc293_4.2 => constants.%T.patt.f47
// CHECK:STDOUT:   %T.loc293_4.1 => constants.%T.b50
// CHECK:STDOUT:   %pattern_type.loc294_11 => constants.%pattern_type.c94db8.1
// CHECK:STDOUT:   %y.param_patt.loc294_11.2 => constants.%y.param_patt.5a0
// CHECK:STDOUT:   %y.patt.loc294_11.2 => constants.%y.patt.47b
// CHECK:STDOUT:   %T.as_type.loc294_24.1 => constants.%T.as_type.a14
// CHECK:STDOUT:   %pattern_type.loc294_22 => constants.%pattern_type.ee8
// CHECK:STDOUT:   %x.param_patt.loc294_22.2 => constants.%x.param_patt.333
// CHECK:STDOUT:   %x.patt.loc294_22.2 => constants.%x.patt.e6f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestInc(constants.%Inc.facet.741) {
// CHECK:STDOUT:   %T.patt.loc278_13.2 => constants.%T.patt.4f4
// CHECK:STDOUT:   %T.loc278_13.1 => constants.%Inc.facet.741
// CHECK:STDOUT:   %T.as_type.loc278_32.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.patt.loc278_30.2 => constants.%x.patt.d79
// CHECK:STDOUT:   %x.param_patt.loc278_25.2 => constants.%x.param_patt.0c7
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %Inc.WithSelf.Op.type => constants.%Inc.WithSelf.Op.type.b11
// CHECK:STDOUT:   %.loc280 => constants.%.7d4
// CHECK:STDOUT:   %Inc.lookup_impl_witness => constants.%custom_witness.15f
// CHECK:STDOUT:   %impl.elem0.loc280_3.2 => constants.%Int32.Op.0edc53.17
// CHECK:STDOUT:   %specific_impl_fn.loc280_3.2 => constants.%Int32.Op.0edc53.17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestDec(constants.%Dec.facet.7c9) {
// CHECK:STDOUT:   %T.patt.loc284_13.2 => constants.%T.patt.22f
// CHECK:STDOUT:   %T.loc284_13.1 => constants.%Dec.facet.7c9
// CHECK:STDOUT:   %T.as_type.loc284_32.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.patt.loc284_30.2 => constants.%x.patt.d79
// CHECK:STDOUT:   %x.param_patt.loc284_25.2 => constants.%x.param_patt.0c7
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %Dec.WithSelf.Op.type => constants.%Dec.WithSelf.Op.type.c96
// CHECK:STDOUT:   %.loc286 => constants.%.ac7
// CHECK:STDOUT:   %Dec.lookup_impl_witness => constants.%custom_witness.021
// CHECK:STDOUT:   %impl.elem0.loc286_3.2 => constants.%Int32.Op.0edc53.18
// CHECK:STDOUT:   %specific_impl_fn.loc286_3.2 => constants.%Int32.Op.0edc53.18
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestNegate(constants.%Destroy.facet.f79, constants.%facet_value.f4d) {
// CHECK:STDOUT:   %Result.patt.loc292_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc292_9.1 => constants.%Destroy.facet.f79
// CHECK:STDOUT:   %Result.as_type.loc293_49.1 => constants.%Int64
// CHECK:STDOUT:   %facet_type => constants.%facet_type.7ee
// CHECK:STDOUT:   %pattern_type.loc293 => constants.%pattern_type.110
// CHECK:STDOUT:   %T.patt.loc293_4.2 => constants.%T.patt.97f
// CHECK:STDOUT:   %T.loc293_4.1 => constants.%facet_value.f4d
// CHECK:STDOUT:   %pattern_type.loc294_11 => constants.%pattern_type.4aa
// CHECK:STDOUT:   %y.param_patt.loc294_11.2 => constants.%y.param_patt.a08
// CHECK:STDOUT:   %y.patt.loc294_11.2 => constants.%y.patt.069
// CHECK:STDOUT:   %T.as_type.loc294_24.1 => constants.%Int16
// CHECK:STDOUT:   %pattern_type.loc294_22 => constants.%pattern_type.785
// CHECK:STDOUT:   %x.param_patt.loc294_22.2 => constants.%x.param_patt.3b0
// CHECK:STDOUT:   %x.patt.loc294_22.2 => constants.%x.patt.869
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc294_11 => constants.%complete_type.d4708f.3
// CHECK:STDOUT:   %require_complete.loc294_22 => constants.%complete_type.d4708f.1
// CHECK:STDOUT:   %Negate.lookup_impl_witness => constants.%custom_witness.499
// CHECK:STDOUT:   %Negate.facet => constants.%Negate.facet.208
// CHECK:STDOUT:   %Negate.WithSelf.Op.type => constants.%Negate.WithSelf.Op.type.3bc
// CHECK:STDOUT:   %.loc296_3.5 => constants.%.ce9
// CHECK:STDOUT:   %impl.elem1.loc296_3.2 => constants.%Int16.Op.a4e48d.17
// CHECK:STDOUT:   %specific_impl_fn.loc296_3.2 => constants.%Int16.Op.a4e48d.17
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.681
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestNegate(constants.%Destroy.facet.2c6, constants.%facet_value.e84) {
// CHECK:STDOUT:   %Result.patt.loc292_9.2 => constants.%Result.patt
// CHECK:STDOUT:   %Result.loc292_9.1 => constants.%Destroy.facet.2c6
// CHECK:STDOUT:   %Result.as_type.loc293_49.1 => constants.%Int32
// CHECK:STDOUT:   %facet_type => constants.%facet_type.7b6
// CHECK:STDOUT:   %pattern_type.loc293 => constants.%pattern_type.5b9
// CHECK:STDOUT:   %T.patt.loc293_4.2 => constants.%T.patt.064
// CHECK:STDOUT:   %T.loc293_4.1 => constants.%facet_value.e84
// CHECK:STDOUT:   %pattern_type.loc294_11 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %y.param_patt.loc294_11.2 => constants.%y.param_patt.e0c
// CHECK:STDOUT:   %y.patt.loc294_11.2 => constants.%y.patt.9e1
// CHECK:STDOUT:   %T.as_type.loc294_24.1 => constants.%Int32
// CHECK:STDOUT:   %pattern_type.loc294_22 => constants.%pattern_type.8b4
// CHECK:STDOUT:   %x.param_patt.loc294_22.2 => constants.%x.param_patt.27c
// CHECK:STDOUT:   %x.patt.loc294_22.2 => constants.%x.patt.740
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc294_11 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %require_complete.loc294_22 => constants.%complete_type.d4708f.2
// CHECK:STDOUT:   %Negate.lookup_impl_witness => constants.%custom_witness.eaa
// CHECK:STDOUT:   %Negate.facet => constants.%Negate.facet.d74
// CHECK:STDOUT:   %Negate.WithSelf.Op.type => constants.%Negate.WithSelf.Op.type.916
// CHECK:STDOUT:   %.loc296_3.5 => constants.%.f75
// CHECK:STDOUT:   %impl.elem1.loc296_3.2 => constants.%Int32.Op.0edc53.19
// CHECK:STDOUT:   %specific_impl_fn.loc296_3.2 => constants.%Int32.Op.0edc53.19
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.5df
// CHECK:STDOUT: }
// CHECK:STDOUT:
