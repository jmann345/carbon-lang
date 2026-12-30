// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_compound_assign.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_compound_assign.carbon

// --- add_assign.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

//@dump-sem-ir-begin
impl Meters as Core.AddAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value += n; }
}
//@dump-sem-ir-end

inline Cpp '''
inline int AddInCpp(int a, int b) {
  Carbon::Meters m = Carbon::Meters::Make(a);
  m += b;
  return m.value;
}
''';

fn Run() -> i32 {
  return Cpp.AddInCpp(30, 12);
}

// --- all_ten.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Bits {
  var value: i32;
  fn Make(n: i32) -> Bits { return {.value = n}; }
}

impl Bits as Core.AddAssignWith(i32) { fn Op(ref self, n: i32) { self.value += n; } }
impl Bits as Core.SubAssignWith(i32) { fn Op(ref self, n: i32) { self.value -= n; } }
impl Bits as Core.MulAssignWith(i32) { fn Op(ref self, n: i32) { self.value *= n; } }
impl Bits as Core.DivAssignWith(i32) { fn Op(ref self, n: i32) { self.value /= n; } }
impl Bits as Core.ModAssignWith(i32) { fn Op(ref self, n: i32) { self.value %= n; } }
impl Bits as Core.BitAndAssignWith(i32) { fn Op(ref self, n: i32) { self.value &= n; } }
impl Bits as Core.BitOrAssignWith(i32) { fn Op(ref self, n: i32) { self.value |= n; } }
impl Bits as Core.BitXorAssignWith(i32) { fn Op(ref self, n: i32) { self.value ^= n; } }
impl Bits as Core.LeftShiftAssignWith(i32) { fn Op(ref self, n: i32) { self.value <<= n; } }
impl Bits as Core.RightShiftAssignWith(i32) { fn Op(ref self, n: i32) { self.value >>= n; } }

inline Cpp '''
inline int AllInCpp() {
  Carbon::Bits b = Carbon::Bits::Make(6);
  b += 2; b -= 1; b *= 3; b /= 2; b %= 7;
  b &= 7; b |= 8; b ^= 1; b <<= 2; b >>= 1;
  return b.value;
}
''';

fn Run() -> i32 {
  return Cpp.AllInCpp();
}

// --- carbon_after_cpp_use.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value += n; }
}

inline Cpp '''
inline int AddInCpp(int a, int b) {
  Carbon::Meters m = Carbon::Meters::Make(a);
  m += b;
  return m.value;
}
''';

fn Run() -> i32 {
  var m: Meters = Meters.Make(1);
  let n: i32 = 2;
  //@dump-sem-ir-begin
  m += n;
  //@dump-sem-ir-end
  return m.value + Cpp.AddInCpp(30, 12);
}

// --- fail_const_object.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value += n; }
}

inline Cpp '''
inline void AddToConst() {
  const Carbon::Meters m = Carbon::Meters::Make(1);
  // CHECK:STDERR:        ╭─┤ fail_const_object.carbon:[[@LINE+15]]:5
  // CHECK:STDERR:        │ impl Meters as Core.AddAssignWith(i32) {
  // CHECK:STDERR:        ·                                        ┬
  // CHECK:STDERR:        ·                                        ╰──┤ candidate function not viable:
  // CHECK:STDERR:        ·                                           │ 'this' argument has type 'const
  // CHECK:STDERR:        ·                                           │ Carbon::Meters' (aka 'const
  // CHECK:STDERR:        ·                                           │ Carbon::Main::Meters'), but method
  // CHECK:STDERR:        ·                                           │ is not marked const
  // CHECK:STDERR:        ·                                           │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   m += 2;
  // CHECK:STDERR:        ·   ━ ┳  ━
  // CHECK:STDERR:        ·     ┗━━┫ error: no viable overloaded '+=' [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  m += 2;
}
''';

// --- fail_no_impl.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

inline Cpp '''
inline void AddWithoutImpl() {
  Carbon::Meters m = Carbon::Meters::Make(1);
  // CHECK:STDERR:        ╭─┤ fail_no_impl.carbon:[[@LINE+6]]:5
  // CHECK:STDERR: ->     │   m += 2;
  // CHECK:STDERR:        ·   ━ ┳  ━
  // CHECK:STDERR:        ·     ┗━━┫ error: no viable overloaded '+=' [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  m += 2;
}
''';


// --- fail_prvalue_object.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value += n; }
}

inline Cpp '''
inline void AddToTemporary() {
  // CHECK:STDERR:        ╭─┤ fail_prvalue_object.carbon:[[@LINE+14]]:27
  // CHECK:STDERR:        │ impl Meters as Core.AddAssignWith(i32) {
  // CHECK:STDERR:        ·                                        ┬
  // CHECK:STDERR:        ·                                        ╰──┤ candidate function not viable:
  // CHECK:STDERR:        ·                                           │ expects an lvalue for object
  // CHECK:STDERR:        ·                                           │ argument
  // CHECK:STDERR:        ·                                           │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Carbon::Meters::Make(1) += 2;
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━━━━━━━━━ ┳  ━
  // CHECK:STDERR:        ·                           ┗━━┫ error: no viable overloaded '+='
  // CHECK:STDERR:        ·                              ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Carbon::Meters::Make(1) += 2;
}
''';

// --- fail_chained.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value += n; }
}

inline Cpp '''
inline void AddTwice() {
  Carbon::Meters m = Carbon::Meters::Make(1);
  // CHECK:STDERR:        ╭─┤ fail_chained.carbon:[[@LINE+7]]:12
  // CHECK:STDERR: ->     │   (m += 1) += 2;
  // CHECK:STDERR:        ·   ━━━━━━━━ ┳  ━
  // CHECK:STDERR:        ·            ┗━━┫ error: invalid operands to binary expression ('void' and 'int')
  // CHECK:STDERR:        ·               ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  (m += 1) += 2;
}
''';

// --- fail_use_result.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value += n; }
}

inline Cpp '''
inline int UseResult() {
  Carbon::Meters m = Carbon::Meters::Make(1);
  // CHECK:STDERR:        ╭─┤ fail_use_result.carbon:[[@LINE+8]]:7
  // CHECK:STDERR: ->     │   int r = (m += 2);
  // CHECK:STDERR:        ·       ┳   ━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: cannot initialize a variable of type 'int' with an rvalue of
  // CHECK:STDERR:        ·          ┃        type 'void'
  // CHECK:STDERR:        ·          ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  int r = (m += 2);
  return r;
}
''';

// --- cpp_operand_carbon_after_cpp_use.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct X { int v; };
inline X MakeX(int v) { return {v}; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddAssignWith(Cpp.X) {
  fn Op(ref self, x: Cpp.X) { self.value += x.v; }
}

inline Cpp '''
inline int AddInCpp(int a, int b) {
  Carbon::Meters m = Carbon::Meters::Make(a);
  m += MakeX(b);
  return m.value;
}
''';

// C++ used `m += x` above. Carbon's lookup models its `Meters` object as a
// value, which the `&`-qualified export does not accept, so Carbon calls its
// impl directly.
fn Run() -> i32 {
  var m: Meters = Meters.Make(1);
  let x: Cpp.X = Cpp.MakeX(2);
  //@dump-sem-ir-begin
  m += x;
  //@dump-sem-ir-end
  return m.value + Cpp.AddInCpp(30, 12);
}

// --- derived_cpp_class.carbon
library "[[@TEST_NAME]]";

import Cpp;

base class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value += n; }
}

inline Cpp '''
struct D : Carbon::Meters {};
inline D MakeD(int v) { return {Carbon::Meters::Make(v)}; }
inline int AddToDerivedInCpp(int a, int b) {
  D d = MakeD(a);
  d += b;
  return d.value;
}
''';

// A C++ class derived from `Meters` reaches the export through its base, so
// Carbon's `d += n` calls the export.
fn Run() -> i32 {
  var d: Cpp.D = Cpp.MakeD(1);
  let n: i32 = 2;
  //@dump-sem-ir-begin
  d += n;
  //@dump-sem-ir-end
  return d.value + Cpp.AddToDerivedInCpp(30, 12);
}

// CHECK:STDOUT: --- add_assign.carbon = $add_assign
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %Meters.elem: type = unbound_element_type %Meters, %i32 [concrete]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.2fb: type = generic_interface_type @AddAssignWith [concrete]
// CHECK:STDOUT:   %AddAssignWith.generic: %AddAssignWith.type.2fb = struct_value () [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.243: type = facet_type <@AddAssignWith, @AddAssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %.9b1: <witness> = impl_self_witness %Meters, @AddAssignWith, @AddAssignWith(%i32) [symbolic_self]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.022: <witness> = impl_witness @Meters.as.AddAssignWith.impl.%AddAssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %self.param_patt.6e2: %pattern_type.8b4 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.09d: %pattern_type.8b4 = wrapper_binding_pattern self, %self.param_patt.6e2 [concrete]
// CHECK:STDOUT:   %Meters.as.AddAssignWith.impl.Op.type: type = fn_type @Meters.as.AddAssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %Meters.as.AddAssignWith.impl.Op: %Meters.as.AddAssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.4b4882.1: type = fn_type @Int.as.AddAssignWith.impl.Op.1, @Int.as.AddAssignWith.impl(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.b7ae8f.1: %Int.as.AddAssignWith.impl.Op.type.4b4882.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.4b4882.2: type = fn_type @Int.as.AddAssignWith.impl.Op.2, @Int.as.AddAssignWith.impl(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.b7ae8f.2: %Int.as.AddAssignWith.impl.Op.type.4b4882.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.2: type = class_type @Int, @Int(%To) [symbolic]
// CHECK:STDOUT:   %facet_type.e61: type = facet_type <@IntFitsIn, @IntFitsIn(%Int.f670f2.2) & @AnyInt> [symbolic]
// CHECK:STDOUT:   %From.776: %facet_type.e61 = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.021: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%To, %From.776) [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.c43: %From.as_type.as.ImplicitAs.impl.Convert.type.021 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.type.9fe: type = fn_type @Int.as.AnyInt.impl.AsInt, @Int.as.AnyInt.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.c51: %Int.as.AnyInt.impl.AsInt.type.9fe = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.53e: type = facet_type <@IntFitsIn, @IntFitsIn(%i32) & @AnyInt> [concrete]
// CHECK:STDOUT:   %custom_witness.633: <witness> = custom_witness (), @IntFitsIn, @IntFitsIn(%i32) [concrete]
// CHECK:STDOUT:   %AnyInt.impl_witness.5e0: <witness> = impl_witness imports.%AnyInt.impl_witness_table, @Int.as.AnyInt.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.53e = facet_value %i32, (%custom_witness.633, %AnyInt.impl_witness.5e0) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.54a: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.883, @From.as_type.as.ImplicitAs.impl(%int_32, %facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.a05: %ImplicitAs.type.c90 = facet_value %i32, (%ImplicitAs.impl_witness.54a) [concrete]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.1e3: <witness> = impl_witness imports.%AddAssignWith.impl_witness_table.158, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.a05) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.7c0: %AddAssignWith.type.243 = facet_value %i32, (%AddAssignWith.impl_witness.1e3) [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.e7d: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%i32, %AddAssignWith.facet.7c0) [concrete]
// CHECK:STDOUT:   %.41d: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.e7d, %AddAssignWith.facet.7c0 [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.758273.1: type = fn_type @Int.as.AddAssignWith.impl.Op.2, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.a05) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.549aa9.1: %Int.as.AddAssignWith.impl.Op.type.758273.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.758273.2: type = fn_type @Int.as.AddAssignWith.impl.Op.1, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.a05) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.549aa9.2: %Int.as.AddAssignWith.impl.Op.type.758273.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.2aca84.1: <specific function> = specific_function %Int.as.AddAssignWith.impl.Op.549aa9.2, @Int.as.AddAssignWith.impl.Op.1(%int_32, %ImplicitAs.facet.a05) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.2aca84.2: <specific function> = specific_function %Int.as.AddAssignWith.impl.Op.549aa9.1, @Int.as.AddAssignWith.impl.Op.2(%int_32, %ImplicitAs.facet.a05) [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .AddAssignWith = %Core.AddAssignWith
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.AddAssignWith: %AddAssignWith.type.2fb = import_ref Core//prelude/operators/arithmetic, AddAssignWith, loaded [concrete = constants.%AddAssignWith.generic]
// CHECK:STDOUT:   %Core.import_ref.97d: @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.type.2 (%Int.as.AddAssignWith.impl.Op.type.4b4882.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.2 (constants.%Int.as.AddAssignWith.impl.Op.b7ae8f.1)]
// CHECK:STDOUT:   %AddAssignWith.impl_witness_table.158 = impl_witness_table (%Core.import_ref.97d), @Int.as.AddAssignWith.impl [concrete]
// CHECK:STDOUT:   %Core.Op.9ba: @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.type.1 (%Int.as.AddAssignWith.impl.Op.type.4b4882.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.1 (constants.%Int.as.AddAssignWith.impl.Op.b7ae8f.2)]
// CHECK:STDOUT:   %Core.import_ref.043a: @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert.type (%From.as_type.as.ImplicitAs.impl.Convert.type.021) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert (constants.%From.as_type.as.ImplicitAs.impl.Convert.c43)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.883 = impl_witness_table (%Core.import_ref.043a), @From.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.f5f: Core.IntLiteral = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%N (constants.%N)]
// CHECK:STDOUT:   %Core.import_ref.e37: @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt.type (%Int.as.AnyInt.impl.AsInt.type.9fe) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt (constants.%Int.as.AnyInt.impl.AsInt.c51)]
// CHECK:STDOUT:   %AnyInt.impl_witness_table = impl_witness_table (%Core.import_ref.f5f, %Core.import_ref.e37), @Int.as.AnyInt.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @Meters.as.AddAssignWith.impl [concrete] {} {
// CHECK:STDOUT:     %Meters.ref: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %AddAssignWith.ref: %AddAssignWith.type.2fb = name_ref AddAssignWith, imports.%Core.AddAssignWith [concrete = constants.%AddAssignWith.generic]
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %AddAssignWith.type: type = facet_type <@AddAssignWith, @AddAssignWith(constants.%i32)> [concrete = constants.%AddAssignWith.type.243]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc11: <witness> = impl_self_witness @Meters.as.AddAssignWith.impl.%Meters.ref, @AddAssignWith, @AddAssignWith(constants.%i32) [symbolic_self = constants.%.9b1]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @Meters.as.AddAssignWith.impl: %Meters.ref as %AddAssignWith.type {
// CHECK:STDOUT:   %Meters.as.AddAssignWith.impl.Op.decl: %Meters.as.AddAssignWith.impl.Op.type = fn_decl @Meters.as.AddAssignWith.impl.Op [concrete = constants.%Meters.as.AddAssignWith.impl.Op] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.8b4 = ref_param_pattern [concrete = constants.%self.param_patt.6e2]
// CHECK:STDOUT:     %self.patt: %pattern_type.8b4 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.09d]
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %Meters = ref_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, @Meters.as.AddAssignWith.impl.%Meters.ref [concrete = constants.%Meters]
// CHECK:STDOUT:     %self: ref %Meters = wrapper_binding self, %self.param
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param1
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %AddAssignWith.impl_witness_table = impl_witness_table (%Meters.as.AddAssignWith.impl.Op.decl), @Meters.as.AddAssignWith.impl [concrete]
// CHECK:STDOUT:   %AddAssignWith.impl_witness: <witness> = impl_witness %AddAssignWith.impl_witness_table [concrete = constants.%AddAssignWith.impl_witness.022]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Op = %Meters.as.AddAssignWith.impl.Op.decl
// CHECK:STDOUT:   extend %AddAssignWith.type
// CHECK:STDOUT:   witness = %AddAssignWith.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Meters.as.AddAssignWith.impl.Op(%self.param: ref %Meters, %n.param: %i32) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %self.ref: ref %Meters = name_ref self, %self
// CHECK:STDOUT:   %value.ref: %Meters.elem = name_ref value, @Meters.%field_decl [concrete = @Meters.%field_decl]
// CHECK:STDOUT:   %.loc12_33: ref %i32 = class_element_access %self.ref, element0
// CHECK:STDOUT:   %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:   %impl.elem0: %.41d = impl_witness_access constants.%AddAssignWith.impl_witness.1e3, element0 [concrete = constants.%Int.as.AddAssignWith.impl.Op.549aa9.2]
// CHECK:STDOUT:   %bound_method.loc12_40.1: <bound method> = bound_method %.loc12_33, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.AddAssignWith.impl.Op.1(constants.%int_32, constants.%ImplicitAs.facet.a05) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.2aca84.1]
// CHECK:STDOUT:   %bound_method.loc12_40.2: <bound method> = bound_method %.loc12_33, %specific_fn
// CHECK:STDOUT:   %.loc12_40: %Int.as.AddAssignWith.impl.Op.type.758273.1 = specific_constant imports.%Core.Op.9ba, @Int.as.AddAssignWith.impl(constants.%int_32, constants.%ImplicitAs.facet.a05) [concrete = constants.%Int.as.AddAssignWith.impl.Op.549aa9.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.AddAssignWith.impl.Op.type.758273.1 = name_ref Op, %.loc12_40 [concrete = constants.%Int.as.AddAssignWith.impl.Op.549aa9.1]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.bound: <bound method> = bound_method %.loc12_33, %Op.ref
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddAssignWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.a05) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.2aca84.2]
// CHECK:STDOUT:   %bound_method.loc12_40.3: <bound method> = bound_method %.loc12_33, %Int.as.AddAssignWith.impl.Op.specific_fn
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc12_40.3(%.loc12_33, %n.ref)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Meters.as.AddAssignWith.impl.Op.cpp_thunk(%self.param: ref %Meters, %_.param: %i32) [cpp_thunk @Meters.as.AddAssignWith.impl.%Meters.as.AddAssignWith.impl.Op.decl] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Op.ref: %Meters.as.AddAssignWith.impl.Op.type = name_ref Op, @Meters.as.AddAssignWith.impl.%Meters.as.AddAssignWith.impl.Op.decl [concrete = constants.%Meters.as.AddAssignWith.impl.Op]
// CHECK:STDOUT:   %Meters.as.AddAssignWith.impl.Op.bound: <bound method> = bound_method %self.param, %Op.ref
// CHECK:STDOUT:   %Meters.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %Meters.as.AddAssignWith.impl.Op.bound(%self.param, %_.param)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- carbon_after_cpp_use.carbon = $carbon_after_cpp_use
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.243: type = facet_type <@AddAssignWith, @AddAssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.022: <witness> = impl_witness @Meters.as.AddAssignWith.impl.%AddAssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %Meters.as.AddAssignWith.impl.Op.type: type = fn_type @Meters.as.AddAssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %Meters.as.AddAssignWith.impl.Op: %Meters.as.AddAssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.6e2: %AddAssignWith.type.243 = facet_value %Meters, (%AddAssignWith.impl_witness.022) [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.38e: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%i32, %AddAssignWith.facet.6e2) [concrete]
// CHECK:STDOUT:   %.cbf: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.38e, %AddAssignWith.facet.6e2 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %m.ref.loc26: ref %Meters = name_ref m, %m
// CHECK:STDOUT:   %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:   %impl.elem0.loc26: %.cbf = impl_witness_access constants.%AddAssignWith.impl_witness.022, element0 [concrete = constants.%Meters.as.AddAssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method.loc26: <bound method> = bound_method %m.ref.loc26, %impl.elem0.loc26
// CHECK:STDOUT:   %Meters.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc26(%m.ref.loc26, %n.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- cpp_operand_carbon_after_cpp_use.carbon = $cpp_operand_carbon_after_cpp_use
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.8e0: type = facet_type <@AddAssignWith, @AddAssignWith(%X)> [concrete]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.d01: <witness> = impl_witness @Meters.as.AddAssignWith.impl.%AddAssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %Meters.as.AddAssignWith.impl.Op.type: type = fn_type @Meters.as.AddAssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %Meters.as.AddAssignWith.impl.Op: %Meters.as.AddAssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.80d: %AddAssignWith.type.8e0 = facet_value %Meters, (%AddAssignWith.impl_witness.d01) [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.a79: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%X, %AddAssignWith.facet.80d) [concrete]
// CHECK:STDOUT:   %.f3ce: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.a79, %AddAssignWith.facet.80d [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %m.ref.loc34: ref %Meters = name_ref m, %m
// CHECK:STDOUT:   %x.ref: %X = name_ref x, %x
// CHECK:STDOUT:   %impl.elem0.loc34: %.f3ce = impl_witness_access constants.%AddAssignWith.impl_witness.d01, element0 [concrete = constants.%Meters.as.AddAssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method.loc34: <bound method> = bound_method %m.ref.loc34, %impl.elem0.loc34
// CHECK:STDOUT:   %Meters.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc34(%m.ref.loc34, %x.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- derived_cpp_class.carbon = $derived_cpp_class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.type: type = fn_type @operator_PlusEqual__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk: %operator_PlusEqual__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.decl: %operator_PlusEqual__carbon_thunk.type = fn_decl @operator_PlusEqual__carbon_thunk [concrete = constants.%operator_PlusEqual__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %d.ref.loc30: ref %D = name_ref d, %d
// CHECK:STDOUT:   %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc30_3.1: ref %Meters = class_element_access %d.ref.loc30, element0
// CHECK:STDOUT:   %.loc30_3.2: ref %Meters = converted %d.ref.loc30, %.loc30_3.1
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.call: init %empty_tuple.type = call imports.%operator_PlusEqual__carbon_thunk.decl(%.loc30_3.2, %n.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
