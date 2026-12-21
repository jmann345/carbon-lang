// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_unary.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_unary.carbon

// --- negate.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

//@dump-sem-ir-begin
impl Meters as Core.Negate where .Result = Meters {
  fn Op(self) -> Meters { return {.value = -self.value}; }
}
//@dump-sem-ir-end

inline Cpp '''
inline int NegateInCpp(int a) {
  Carbon::Meters m = Carbon::Meters::Make(a);
  return (-m).value;
}
''';

fn Run() -> i32 {
  return Cpp.NegateInCpp(-42);
}

// --- all_four.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Bits {
  var value: i32;
  fn Make(n: i32) -> Bits { return {.value = n}; }
}

impl Bits as Core.Negate where .Result = Bits {
  fn Op(self) -> Bits { return {.value = -self.value}; }
}
impl Bits as Core.BitComplement where .Result = i32 {
  fn Op(self) -> i32 { return ^self.value; }
}
impl Bits as Core.Inc { fn Op(ref self) { ++self.value; } }
impl Bits as Core.Dec { fn Op(ref self) { --self.value; } }

inline Cpp '''
inline int AllInCpp() {
  Carbon::Bits b = Carbon::Bits::Make(5);
  ++b; ++b; --b;
  Carbon::Bits n = -b;
  return ~n;
}
''';

fn Run() -> i32 {
  return Cpp.AllInCpp();
}

// --- unary_and_binary_minus.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.Negate where .Result = Meters {
  fn Op(self) -> Meters { return {.value = -self.value}; }
}
impl Meters as Core.SubWith(i32) where .Result = Meters {
  fn Op(self, n: i32) -> Meters { return {.value = self.value - n}; }
}

inline Cpp '''
inline int BothInCpp(int a, int b) {
  Carbon::Meters m = Carbon::Meters::Make(a);
  return (-(m - b)).value;
}
''';

fn Run() -> i32 {
  return Cpp.BothInCpp(2, 44);
}

// --- carbon_after_cpp_use.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.Negate where .Result = Meters {
  fn Op(self) -> Meters { return {.value = -self.value}; }
}
impl Meters as Core.Inc { fn Op(ref self) { ++self.value; } }

inline Cpp '''
inline int UseInCpp(int a) {
  Carbon::Meters m = Carbon::Meters::Make(a);
  ++m;
  return (-m).value;
}
''';

fn Run() -> i32 {
  var m: Meters = Meters.Make(1);
  //@dump-sem-ir-begin
  ++m;
  let n: Meters = -m;
  //@dump-sem-ir-end
  return n.value + Cpp.UseInCpp(-43);
}

// --- derived_cpp_class.carbon
library "[[@TEST_NAME]]";

import Cpp;

base class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.Negate where .Result = Meters {
  fn Op(self) -> Meters { return {.value = -self.value}; }
}
impl Meters as Core.BitComplement where .Result = i32 {
  fn Op(self) -> i32 { return ^self.value; }
}
impl Meters as Core.Inc { fn Op(ref self) { ++self.value; } }

inline Cpp '''
struct D : Carbon::Meters {};
inline D MakeD(int v) { return {Carbon::Meters::Make(v)}; }
inline int UseDerivedInCpp(int a) {
  D d = MakeD(a);
  ++d;
  return (-d).value + ~d;
}
''';

// A C++ class derived from `Meters` reaches the exports through its base, so
// Carbon's `++d`, `-d` and `^d` call the exports.
fn Run() -> i32 {
  var d: Cpp.D = Cpp.MakeD(1);
  //@dump-sem-ir-begin
  ++d;
  let n: Meters = -d;
  let c: i32 = ^d;
  //@dump-sem-ir-end
  return n.value + c + Cpp.UseDerivedInCpp(30);
}

// --- generic_derived_cpp_class.carbon
library "[[@TEST_NAME]]";

import Cpp;

base class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.Negate where .Result = Meters {
  fn Op(self) -> Meters { return {.value = -self.value}; }
}
impl Meters as Core.Inc { fn Op(ref self) { ++self.value; } }

inline Cpp '''
struct D : Carbon::Meters {};
inline D MakeD(int v) { return {Carbon::Meters::Make(v)}; }
''';

fn Bump[T: Core.Inc](ref t: T) { ++t; }
fn Neg[T: Core.Negate where .Result = Meters](t: T) -> Meters { return -t; }

// No Carbon impl has `Self` `Cpp.D`, so the witnesses come from C++, which
// reaches the base's exports.
fn Run() -> i32 {
  var d: Cpp.D = Cpp.MakeD(1);
  //@dump-sem-ir-begin
  Bump(ref d);
  let n: Meters = Neg(d);
  //@dump-sem-ir-end
  return n.value;
}

// --- fail_generic_bit_complement_derived_cpp_class.carbon
library "[[@TEST_NAME]]";

import Cpp;

base class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.BitComplement where .Result = i32 {
  fn Op(self) -> i32 { return ^self.value; }
}

inline Cpp '''
struct D : Carbon::Meters {};
inline D MakeD(int v) { return {Carbon::Meters::Make(v)}; }
''';

fn Complement[T: Core.BitComplement where .Result = i32](t: T) -> i32 {
  return ^t;
}

// Impl lookup builds no C++ witness for `Core.BitComplement`, so a generic
// constraint finds no impl for `Cpp.D`, though `^d` works in concrete code.
fn Run() -> i32 {
  let d: Cpp.D = Cpp.MakeD(1);
  // CHECK:STDERR:        ╭─┤ fail_generic_bit_complement_derived_cpp_class.carbon:[[@LINE+14]]:10
  // CHECK:STDERR:        │ fn Complement[T: Core.BitComplement where .Result = i32](t: T) -> i32 {
  // CHECK:STDERR:        · ─────────────────────────┬─────────────────────────────────────────────
  // CHECK:STDERR:        ·                          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                             │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Complement(d);
  // CHECK:STDERR:        ·          ━━━━━━┳━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: cannot convert type `Cpp.D` into type implementing
  // CHECK:STDERR:        · ┃        `Core.BitComplement where .(Core.BitComplement.Result) = i32`
  // CHECK:STDERR:        · ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Complement(d);
}

// --- fail_negate_after_minus_export.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.SubWith(i32) where .Result = Meters {
  fn Op(self, n: i32) -> Meters { return {.value = self.value - n}; }
}

inline Cpp '''
inline int SubInCpp() {
  Carbon::Meters m = Carbon::Meters::Make(30);
  return (m - 2).value;
}
''';

// `operator-` was exported above with only the `SubWith` impl, so a `Negate`
// impl declared after that is not exported.
impl Meters as Core.Negate where .Result = Meters {
  fn Op(self) -> Meters { return {.value = -self.value}; }
}

inline Cpp '''
inline int NegateInCpp() {
  Carbon::Meters m = Carbon::Meters::Make(30);
  // CHECK:STDERR:        ╭─┤ fail_negate_after_minus_export.carbon:[[@LINE+8]]:11
  // CHECK:STDERR: ->     │   return (-m).value;
  // CHECK:STDERR:        ·           ╻╶
  // CHECK:STDERR:        ·           ┗━━┫ error: invalid argument type 'Carbon::Meters' (aka
  // CHECK:STDERR:        ·              ┃        'Carbon::Main::Meters') to unary expression
  // CHECK:STDERR:        ·              ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return (-m).value;
}
''';

fn Run() -> i32 {
  return Cpp.SubInCpp() + Cpp.NegateInCpp();
}

// --- fail_minus_after_negate_export.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.Negate where .Result = Meters {
  fn Op(self) -> Meters { return {.value = -self.value}; }
}

inline Cpp '''
inline int NegateInCpp() {
  Carbon::Meters m = Carbon::Meters::Make(30);
  return (-m).value;
}
''';

// `operator-` was exported above with only the `Negate` impl, so a `SubWith`
// impl declared after that is not exported.
impl Meters as Core.SubWith(i32) where .Result = Meters {
  fn Op(self, n: i32) -> Meters { return {.value = self.value - n}; }
}

inline Cpp '''
inline int SubInCpp() {
  Carbon::Meters m = Carbon::Meters::Make(30);
  // CHECK:STDERR:        ╭─┤ fail_minus_after_negate_export.carbon:[[@LINE+16]]:13
  // CHECK:STDERR:        │ impl Meters as Core.Negate where .Result = Meters {
  // CHECK:STDERR:        ·                                                   ┬
  // CHECK:STDERR:        ·                                                   ╰──┤ candidate function not
  // CHECK:STDERR:        ·                                                      │ viable: requires 0
  // CHECK:STDERR:        ·                                                      │ arguments, but 2 were
  // CHECK:STDERR:        ·                                                      │ provided
  // CHECK:STDERR:        ·                                                      │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return (m - 2).value;
  // CHECK:STDERR:        ·           ─ ┳ ─
  // CHECK:STDERR:        ·             ┗━━┫ error: invalid operands to binary expression ('Carbon::Meters'
  // CHECK:STDERR:        ·                ┃        (aka 'Carbon::Main::Meters') and 'int')
  // CHECK:STDERR:        ·                ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return (m - 2).value;
}
''';

fn Run() -> i32 {
  return Cpp.NegateInCpp() + Cpp.SubInCpp();
}

// --- fail_postfix.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.Inc { fn Op(ref self) { ++self.value; } }

inline Cpp '''
inline void PostfixInCpp() {
  Carbon::Meters m = Carbon::Meters::Make(1);
  // CHECK:STDERR:        ╭─┤ fail_postfix.carbon:[[@LINE+8]]:4
  // CHECK:STDERR: ->     │   m++;
  // CHECK:STDERR:        ·   ╴╻
  // CHECK:STDERR:        ·    ┗━━┫ error: cannot increment value of type 'Carbon::Meters' (aka
  // CHECK:STDERR:        ·       ┃        'Carbon::Main::Meters')
  // CHECK:STDERR:        ·       ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  m++;
}
''';

// --- fail_const_object.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.Inc { fn Op(ref self) { ++self.value; } }

inline Cpp '''
inline void IncConst() {
  const Carbon::Meters m = Carbon::Meters::Make(1);
  // CHECK:STDERR:        ╭─┤ fail_const_object.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   ++m;
  // CHECK:STDERR:        ·   ┳ ─
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot increment value of type 'const Carbon::Meters' (aka 'const
  // CHECK:STDERR:        ·      ┃        Carbon::Main::Meters')
  // CHECK:STDERR:        ·      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ++m;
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
inline void UnaryWithoutImpl() {
  Carbon::Meters m = Carbon::Meters::Make(1);
  // CHECK:STDERR:        ╭─┤ fail_no_impl.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   -m;
  // CHECK:STDERR:        ·   ╻╶
  // CHECK:STDERR:        ·   ┗━━┫ error: invalid argument type 'Carbon::Meters' (aka
  // CHECK:STDERR:        ·      ┃        'Carbon::Main::Meters') to unary expression
  // CHECK:STDERR:        ·      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  -m;
  // CHECK:STDERR:        ╭─┤ fail_no_impl.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   ~m;
  // CHECK:STDERR:        ·   ╻╶
  // CHECK:STDERR:        ·   ┗━━┫ error: invalid argument type 'Carbon::Meters' (aka
  // CHECK:STDERR:        ·      ┃        'Carbon::Main::Meters') to unary expression
  // CHECK:STDERR:        ·      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ~m;
  // CHECK:STDERR:        ╭─┤ fail_no_impl.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   ++m;
  // CHECK:STDERR:        ·   ┳ ─
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot increment value of type 'Carbon::Meters' (aka
  // CHECK:STDERR:        ·      ┃        'Carbon::Main::Meters')
  // CHECK:STDERR:        ·      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ++m;
  // CHECK:STDERR:        ╭─┤ fail_no_impl.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   --m;
  // CHECK:STDERR:        ·   ┳ ─
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot decrement value of type 'Carbon::Meters' (aka
  // CHECK:STDERR:        ·      ┃        'Carbon::Main::Meters')
  // CHECK:STDERR:        ·      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  --m;
}
''';

// CHECK:STDOUT: --- negate.carbon = $negate
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Meters.elem: type = unbound_element_type %Meters, %i32 [concrete]
// CHECK:STDOUT:   %.186: Core.Form = init_form %Meters [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %return.param_patt.47b: %pattern_type.8b4 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.b31: %pattern_type.8b4 = return_slot_pattern %return.param_patt.47b, %Meters [concrete]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %.Self.frozen: %Negate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %.Self.frozen.as_type: type = facet_access_type %.Self.frozen [symbolic_self]
// CHECK:STDOUT:   %Negate.assoc_type: type = assoc_entity_type @Negate [concrete]
// CHECK:STDOUT:   %assoc0.ef4: %Negate.assoc_type = assoc_entity element0, imports.%Core.import_ref.42e [concrete]
// CHECK:STDOUT:   %.a94: <witness> = impl_self_witness %.Self.frozen, @Negate [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.cda: type = impl_witness_access %.a94, element0 [symbolic_self]
// CHECK:STDOUT:   %.Self.c98: %Negate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %.95c: <witness> = impl_self_witness %.Self.c98, @Negate [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.ac8: type = impl_witness_access %.95c, element0 [symbolic_self]
// CHECK:STDOUT:   %Negate_where.type.b3c: type = facet_type <@Negate where %impl.elem0.ac8 = %Meters> [concrete]
// CHECK:STDOUT:   %.257: <witness> = impl_self_witness %Meters, @Negate [concrete]
// CHECK:STDOUT:   %Negate.impl_witness.63d: <witness> = impl_witness @Meters.as.Negate.impl.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %self.param_patt.637: %pattern_type.8b4 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.840: %pattern_type.8b4 = wrapper_binding_pattern self, %self.param_patt.637 [concrete]
// CHECK:STDOUT:   %Meters.as.Negate.impl.Op.type: type = fn_type @Meters.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Meters.as.Negate.impl.Op: %Meters.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Negate.impl.Op.type.629: type = fn_type @Int.as.Negate.impl.Op, @Int.as.Negate.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Negate.impl.Op.415: %Int.as.Negate.impl.Op.type.629 = struct_value () [symbolic]
// CHECK:STDOUT:   %Negate.impl_witness.c97: <witness> = impl_witness imports.%Negate.impl_witness_table.864, @Int.as.Negate.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Negate.facet.bb9: %Negate.type = facet_value %i32, (%Negate.impl_witness.c97) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.c48: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet.bb9) [concrete]
// CHECK:STDOUT:   %.200: type = fn_type_with_self_type %Negate.WithSelf.Op.type.c48, %Negate.facet.bb9 [concrete]
// CHECK:STDOUT:   %Int.as.Negate.impl.Op.type.b54: type = fn_type @Int.as.Negate.impl.Op, @Int.as.Negate.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Negate.impl.Op.c54: %Int.as.Negate.impl.Op.type.b54 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Negate.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Negate.impl.Op.c54, @Int.as.Negate.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .Negate = %Core.Negate
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.Negate: type = import_ref Core//prelude/operators/arithmetic, Negate, loaded [concrete = constants.%Negate.type]
// CHECK:STDOUT:   %Core.import_ref.d72: %Negate.assoc_type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc0.ef4]
// CHECK:STDOUT:   %Core.import_ref.42e: type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = %Result]
// CHECK:STDOUT:   %Result: type = assoc_const_decl @Result [concrete] {}
// CHECK:STDOUT:   %Core.import_ref.dcf = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.34c: @Int.as.Negate.impl.%Int.as.Negate.impl.Op.type (%Int.as.Negate.impl.Op.type.629) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Negate.impl.%Int.as.Negate.impl.Op (constants.%Int.as.Negate.impl.Op.415)]
// CHECK:STDOUT:   %Negate.impl_witness_table.864 = impl_witness_table (%Core.import_ref.dcf, %Core.import_ref.34c), @Int.as.Negate.impl [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @Meters.as.Negate.impl [concrete] {} {
// CHECK:STDOUT:     %Meters.ref.loc11_6: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Negate.ref: type = name_ref Negate, imports.%Core.Negate [concrete = constants.%Negate.type]
// CHECK:STDOUT:     %.Self.frozen: %Negate.type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:     %base_facet_type = requirement_base_facet_type %Negate.ref [concrete]
// CHECK:STDOUT:     %.Self.ref: %Negate.type = name_ref .Self, %.Self.frozen [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:     %.Self.as_type: type = facet_access_type %.Self.ref [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:     %.loc11_34: type = converted %.Self.ref, %.Self.as_type [symbolic_self = constants.%.Self.frozen.as_type]
// CHECK:STDOUT:     %Result.ref: %Negate.assoc_type = name_ref Result, imports.%Core.import_ref.d72 [concrete = constants.%assoc0.ef4]
// CHECK:STDOUT:     %impl.elem0.loc11_34.1: type = impl_witness_access constants.%.a94, element0 [symbolic_self = constants.%impl.elem0.cda]
// CHECK:STDOUT:     %Meters.ref.loc11_44: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:     %rewrite.loc11_42.1 = requirement_rewrite %impl.elem0.loc11_34.1, %Meters.ref.loc11_44 [concrete]
// CHECK:STDOUT:     %impl.elem0.loc11_34.2: type = impl_witness_access constants.%.95c, element0 [symbolic_self = constants.%impl.elem0.ac8]
// CHECK:STDOUT:     %rewrite.loc11_42.2 = requirement_rewrite %impl.elem0.loc11_34.2, %Meters.ref.loc11_44 [concrete]
// CHECK:STDOUT:     %.loc11_28: type = where_expr [concrete = constants.%Negate_where.type.b3c] {
// CHECK:STDOUT:       %base_facet_type = requirement_base_facet_type %Negate.ref [concrete]
// CHECK:STDOUT:       %rewrite.loc11_42.2 = requirement_rewrite %impl.elem0.loc11_34.2, %Meters.ref.loc11_44 [concrete]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc11: <witness> = impl_self_witness @Meters.as.Negate.impl.%Meters.ref.loc11_6, @Negate [concrete = constants.%.257]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @Meters.as.Negate.impl: %Meters.ref.loc11_6 as %Negate.ref {
// CHECK:STDOUT:   %Meters.as.Negate.impl.Op.decl: %Meters.as.Negate.impl.Op.type = fn_decl @Meters.as.Negate.impl.Op [concrete = constants.%Meters.as.Negate.impl.Op] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.8b4 = value_param_pattern [concrete = constants.%self.param_patt.637]
// CHECK:STDOUT:     %self.patt: %pattern_type.8b4 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.840]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.8b4 = out_param_pattern [concrete = constants.%return.param_patt.47b]
// CHECK:STDOUT:     %return.patt: %pattern_type.8b4 = return_slot_pattern %return.param_patt, %Meters.ref [concrete = constants.%return.patt.b31]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Meters.ref: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:     %.loc12_18: Core.Form = init_form %Meters.ref [concrete = constants.%.186]
// CHECK:STDOUT:     %self.param: %Meters = value_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, @Meters.as.Negate.impl.%Meters.ref.loc11_6 [concrete = constants.%Meters]
// CHECK:STDOUT:     %self: %Meters = wrapper_binding self, %self.param
// CHECK:STDOUT:     %return.param: ref %Meters = out_param call_param1
// CHECK:STDOUT:     %return: ref %Meters = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%impl_witness_assoc_constant, %Meters.as.Negate.impl.Op.decl), @Meters.as.Negate.impl [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness %Negate.impl_witness_table [concrete = constants.%Negate.impl_witness.63d]
// CHECK:STDOUT:   %impl_witness_assoc_constant: type = impl_witness_assoc_constant constants.%Meters [concrete = constants.%Meters]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Meters = <poisoned>
// CHECK:STDOUT:   .Op = %Meters.as.Negate.impl.Op.decl
// CHECK:STDOUT:   extend %Negate.ref
// CHECK:STDOUT:   witness = %Negate.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Meters.as.Negate.impl.Op(%self.param: %Meters) -> out %return.param: %Meters {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %self.ref: %Meters = name_ref self, %self
// CHECK:STDOUT:   %value.ref: %Meters.elem = name_ref value, @Meters.%field_decl [concrete = @Meters.%field_decl]
// CHECK:STDOUT:   %.loc12_49.1: ref %i32 = class_element_access %self.ref, element0
// CHECK:STDOUT:   %.loc12_49.2: %i32 = acquire_value %.loc12_49.1
// CHECK:STDOUT:   %impl.elem1: %.200 = impl_witness_access constants.%Negate.impl_witness.c97, element1 [concrete = constants.%Int.as.Negate.impl.Op.c54]
// CHECK:STDOUT:   %bound_method.loc12_44.1: <bound method> = bound_method %.loc12_49.2, %impl.elem1
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem1, @Int.as.Negate.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Negate.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc12_44.2: <bound method> = bound_method %.loc12_49.2, %specific_fn
// CHECK:STDOUT:   %Int.as.Negate.impl.Op.call: init %i32 = call %bound_method.loc12_44.2(%.loc12_49.2)
// CHECK:STDOUT:   %.loc12_55.1: %struct_type.value = struct_literal (%Int.as.Negate.impl.Op.call)
// CHECK:STDOUT:   %.loc12_55.2: ref %i32 = class_element_access %return.param, element0
// CHECK:STDOUT:   %.loc12_55.3: init %i32 to %.loc12_55.2 = in_place_init %Int.as.Negate.impl.Op.call
// CHECK:STDOUT:   %.loc12_55.4: init %Meters to %return.param = class_init (%.loc12_55.3)
// CHECK:STDOUT:   %.loc12_56: init %Meters = converted %.loc12_55.1, %.loc12_55.4
// CHECK:STDOUT:   return %.loc12_56 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Meters.Op__carbon_thunk.Negate.e6777f8445fbbe10(%self.param: ref %Meters, %_.param: ref %Meters) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Op__carbon_thunk.Negate.e6777f8445fbbe10.ref: %Meters.as.Negate.impl.Op.type = name_ref Op__carbon_thunk.Negate.e6777f8445fbbe10, @Meters.as.Negate.impl.%Meters.as.Negate.impl.Op.decl [concrete = constants.%Meters.as.Negate.impl.Op]
// CHECK:STDOUT:   %Meters.as.Negate.impl.Op.bound: <bound method> = bound_method %self.param, %Op__carbon_thunk.Negate.e6777f8445fbbe10.ref
// CHECK:STDOUT:   %.loc11_51.1: ref %Meters = splice_block %_.param {}
// CHECK:STDOUT:   %.loc11_51.2: %Meters = acquire_value %self.param
// CHECK:STDOUT:   %Meters.as.Negate.impl.Op.call: init %Meters to %.loc11_51.1 = call %Meters.as.Negate.impl.Op.bound(%.loc11_51.2)
// CHECK:STDOUT:   assign %_.param, %Meters.as.Negate.impl.Op.call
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
// CHECK:STDOUT:   %Meters.elem: type = unbound_element_type %Meters, %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness.63d: <witness> = impl_witness @Meters.as.Negate.impl.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Meters.as.Negate.impl.Op.type: type = fn_type @Meters.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Meters.as.Negate.impl.Op: %Meters.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Negate.facet.7cd: %Negate.type = facet_value %Meters, (%Negate.impl_witness.63d) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.1bd: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet.7cd) [concrete]
// CHECK:STDOUT:   %Inc.type: type = facet_type <@Inc> [concrete]
// CHECK:STDOUT:   %Inc.impl_witness.37e: <witness> = impl_witness @Meters.as.Inc.impl.%Inc.impl_witness_table [concrete]
// CHECK:STDOUT:   %Meters.as.Inc.impl.Op.type: type = fn_type @Meters.as.Inc.impl.Op [concrete]
// CHECK:STDOUT:   %Meters.as.Inc.impl.Op: %Meters.as.Inc.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Inc.facet.10f: %Inc.type = facet_value %Meters, (%Inc.impl_witness.37e) [concrete]
// CHECK:STDOUT:   %Inc.WithSelf.Op.type.ada: type = fn_type @Inc.WithSelf.Op, @Inc.WithSelf(%Inc.facet.10f) [concrete]
// CHECK:STDOUT:   %.9c8: type = fn_type_with_self_type %Inc.WithSelf.Op.type.ada, %Inc.facet.10f [concrete]
// CHECK:STDOUT:   %n.patt.4be: %pattern_type.8b4 = value_binding_pattern n [concrete]
// CHECK:STDOUT:   %.63a: type = fn_type_with_self_type %Negate.WithSelf.Op.type.1bd, %Negate.facet.7cd [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc27_19.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc27_19.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d89: %SubobjectDestroy.type = facet_value %Meters, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.261: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.859: %Destroy.type = facet_value %Meters, (%DestroyImpl.impl_witness.261, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %m.ref.loc26: ref %Meters = name_ref m, %m
// CHECK:STDOUT:   %impl.elem0.loc26: %.9c8 = impl_witness_access constants.%Inc.impl_witness.37e, element0 [concrete = constants.%Meters.as.Inc.impl.Op]
// CHECK:STDOUT:   %bound_method.loc26: <bound method> = bound_method %m.ref.loc26, %impl.elem0.loc26
// CHECK:STDOUT:   %Meters.as.Inc.impl.Op.call: init %empty_tuple.type = call %bound_method.loc26(%m.ref.loc26)
// CHECK:STDOUT:   %m.ref.loc27: ref %Meters = name_ref m, %m
// CHECK:STDOUT:   %impl.elem1.loc27: %.63a = impl_witness_access constants.%Negate.impl_witness.63d, element1 [concrete = constants.%Meters.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc27: <bound method> = bound_method %m.ref.loc27, %impl.elem1.loc27
// CHECK:STDOUT:   %.loc27_19.1: ref %Meters = temporary_storage
// CHECK:STDOUT:   %.loc27_20: %Meters = acquire_value %m.ref.loc27
// CHECK:STDOUT:   %Meters.as.Negate.impl.Op.call: init %Meters to %.loc27_19.1 = call %bound_method.loc27(%.loc27_20)
// CHECK:STDOUT:   %.loc27_19.2: ref %Meters = temporary %.loc27_19.1, %Meters.as.Negate.impl.Op.call
// CHECK:STDOUT:   %.loc27_19.3: %Meters = acquire_value %.loc27_19.2
// CHECK:STDOUT:   %Meters.ref.loc27: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %n: %Meters = wrapper_binding n, %.loc27_19.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.8b4 = value_binding_pattern n [concrete = constants.%n.patt.4be]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc27_19.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc27_19.4: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc27_19.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc27_19.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc27_19.5: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc27_19.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc27: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc27_19.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_19.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_19.2(%self.param: ref %struct_type.value) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc27_19.1: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc27_19.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc27_19.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc27_19.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc27_19.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc27_19.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc27_19.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc27_19.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_19.3(%self.param: ref %Meters) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %value.ref: %Meters.elem = name_ref value, @Meters.%field_decl [concrete = @Meters.%field_decl]
// CHECK:STDOUT:   %.loc27_19.1: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc27_19.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc27_19.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc27_19.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc27_19.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc27_19.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc27_19.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc27_19.1)
// CHECK:STDOUT:   return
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
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %Meters.elem: type = unbound_element_type %Meters, %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %operator_PlusPlus__carbon_thunk.type: type = fn_type @operator_PlusPlus__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_PlusPlus__carbon_thunk: %operator_PlusPlus__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %n.patt.4be: %pattern_type.8b4 = value_binding_pattern n [concrete]
// CHECK:STDOUT:   %ptr.fc5: type = ptr_type %Meters [concrete]
// CHECK:STDOUT:   %operator_Minus__carbon_thunk.type: type = fn_type @operator_Minus__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Minus__carbon_thunk: %operator_Minus__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.d94 = value_binding_pattern c [concrete]
// CHECK:STDOUT:   %operator_Tilde__carbon_thunk.type: type = fn_type @operator_Tilde__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Tilde__carbon_thunk: %operator_Tilde__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc34_19.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc34_19.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d89: %SubobjectDestroy.type = facet_value %Meters, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.261: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.859: %Destroy.type = facet_value %Meters, (%DestroyImpl.impl_witness.261, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_PlusPlus__carbon_thunk.decl: %operator_PlusPlus__carbon_thunk.type = fn_decl @operator_PlusPlus__carbon_thunk [concrete = constants.%operator_PlusPlus__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %operator_Minus__carbon_thunk.decl: %operator_Minus__carbon_thunk.type = fn_decl @operator_Minus__carbon_thunk [concrete = constants.%operator_Minus__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %operator_Tilde__carbon_thunk.decl: %operator_Tilde__carbon_thunk.type = fn_decl @operator_Tilde__carbon_thunk [concrete = constants.%operator_Tilde__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %d.ref.loc33: ref %D = name_ref d, %d
// CHECK:STDOUT:   %.loc33_5.1: ref %Meters = class_element_access %d.ref.loc33, element0
// CHECK:STDOUT:   %.loc33_5.2: ref %Meters = converted %d.ref.loc33, %.loc33_5.1
// CHECK:STDOUT:   %operator_PlusPlus__carbon_thunk.call: init %empty_tuple.type = call imports.%operator_PlusPlus__carbon_thunk.decl(%.loc33_5.2)
// CHECK:STDOUT:   %d.ref.loc34: ref %D = name_ref d, %d
// CHECK:STDOUT:   %.loc34_19.1: ref %Meters = temporary_storage
// CHECK:STDOUT:   %.loc34_20.1: ref %Meters = class_element_access %d.ref.loc34, element0
// CHECK:STDOUT:   %.loc34_20.2: ref %Meters = converted %d.ref.loc34, %.loc34_20.1
// CHECK:STDOUT:   %.loc34_20.3: %Meters = acquire_value %.loc34_20.2
// CHECK:STDOUT:   %addr.loc34: %ptr.fc5 = addr_of %.loc34_19.1
// CHECK:STDOUT:   %operator_Minus__carbon_thunk.call: init %empty_tuple.type = call imports.%operator_Minus__carbon_thunk.decl(%.loc34_20.3, %addr.loc34)
// CHECK:STDOUT:   %.loc34_19.2: init %Meters to %.loc34_19.1 = mark_in_place_init %operator_Minus__carbon_thunk.call
// CHECK:STDOUT:   %.loc34_19.3: ref %Meters = temporary %.loc34_19.1, %.loc34_19.2
// CHECK:STDOUT:   %.loc34_19.4: %Meters = acquire_value %.loc34_19.3
// CHECK:STDOUT:   %Meters.ref: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %n: %Meters = wrapper_binding n, %.loc34_19.4
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.8b4 = value_binding_pattern n [concrete = constants.%n.patt.4be]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %d.ref.loc35: ref %D = name_ref d, %d
// CHECK:STDOUT:   %.loc35_17.1: ref %Meters = class_element_access %d.ref.loc35, element0
// CHECK:STDOUT:   %.loc35_17.2: ref %Meters = converted %d.ref.loc35, %.loc35_17.1
// CHECK:STDOUT:   %.loc35_17.3: %Meters = acquire_value %.loc35_17.2
// CHECK:STDOUT:   %operator_Tilde__carbon_thunk.call: init %i32 = call imports.%operator_Tilde__carbon_thunk.decl(%.loc35_17.3)
// CHECK:STDOUT:   %.loc35_16.1: %i32 = value_of_initializer %operator_Tilde__carbon_thunk.call
// CHECK:STDOUT:   %.loc35_16.2: %i32 = converted %operator_Tilde__carbon_thunk.call, %.loc35_16.1
// CHECK:STDOUT:   %i32.loc35: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %c: %i32 = wrapper_binding c, %.loc35_16.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %c.patt: %pattern_type.d94 = value_binding_pattern c [concrete = constants.%c.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc34_19.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc34_19.5: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc34_19.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc34_19.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc34_19.6: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc34_19.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc34: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc34_19.3)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34_19.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34_19.2(%self.param: ref %struct_type.value) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc34_19.1: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc34_19.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc34_19.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc34_19.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc34_19.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc34_19.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc34_19.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc34_19.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34_19.3(%self.param: ref %Meters) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %value.ref: %Meters.elem = name_ref value, @Meters.%field_decl [concrete = @Meters.%field_decl]
// CHECK:STDOUT:   %.loc34_19.1: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc34_19.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc34_19.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc34_19.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc34_19.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc34_19.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc34_19.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc34_19.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_derived_cpp_class.carbon = $generic_derived_cpp_class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Meters: type = class_type @Meters [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Meters.elem: type = unbound_element_type %Meters, %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.8b4: type = pattern_type %Meters [concrete]
// CHECK:STDOUT:   %struct_type.value: type = struct_type {.value: %i32} [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %.Self.c98: %Negate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Inc.type: type = facet_type <@Inc> [concrete]
// CHECK:STDOUT:   %Bump.type: type = fn_type @Bump [concrete]
// CHECK:STDOUT:   %Bump: %Bump.type = struct_value () [concrete]
// CHECK:STDOUT:   %Negate.lookup_impl_witness.659: <witness> = lookup_impl_witness %.Self.c98, @Negate [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.2e4: type = impl_witness_access %Negate.lookup_impl_witness.659, element0 [symbolic_self]
// CHECK:STDOUT:   %Negate_where.type.26b: type = facet_type <@Negate where %impl.elem0.2e4 = %Meters> [concrete]
// CHECK:STDOUT:   %Neg.type: type = fn_type @Neg [concrete]
// CHECK:STDOUT:   %Neg: %Neg.type = struct_value () [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %Meters.Op.type.66daca.1: type = fn_type @Meters.Op.1 [concrete]
// CHECK:STDOUT:   %Meters.Op.980f8e.1: %Meters.Op.type.66daca.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.dff: <witness> = custom_witness (%Meters.Op.980f8e.1), @Inc [concrete]
// CHECK:STDOUT:   %Inc.facet.8f0: %Inc.type = facet_value %D, (%custom_witness.dff) [concrete]
// CHECK:STDOUT:   %Bump.specific_fn: <specific function> = specific_function %Bump, @Bump(%Inc.facet.8f0) [concrete]
// CHECK:STDOUT:   %n.patt.4be: %pattern_type.8b4 = value_binding_pattern n [concrete]
// CHECK:STDOUT:   %Meters.Op.type.66daca.2: type = fn_type @Meters.Op.2 [concrete]
// CHECK:STDOUT:   %Meters.Op.980f8e.2: %Meters.Op.type.66daca.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.a1a: <witness> = custom_witness (%Meters, %Meters.Op.980f8e.2), @Negate [concrete]
// CHECK:STDOUT:   %facet_value.0a8: %Negate_where.type.26b = facet_value %D, (%custom_witness.a1a) [concrete]
// CHECK:STDOUT:   %Neg.specific_fn: <specific function> = specific_function %Neg, @Neg(%facet_value.0a8) [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc29_24.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc29_24.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d89: %SubobjectDestroy.type = facet_value %Meters, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.261: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d89) [concrete]
// CHECK:STDOUT:   %Destroy.facet.859: %Destroy.type = facet_value %Meters, (%DestroyImpl.impl_witness.261, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Bump.ref: %Bump.type = name_ref Bump, file.%Bump.decl [concrete = constants.%Bump]
// CHECK:STDOUT:   %d.ref.loc28: ref %D = name_ref d, %d
// CHECK:STDOUT:   %.loc28_8: %D = ref_tag %d.ref.loc28
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Inc.facet.loc28_13.1: %Inc.type = facet_value constants.%D, (constants.%custom_witness.dff) [concrete = constants.%Inc.facet.8f0]
// CHECK:STDOUT:   %.loc28_13.1: %Inc.type = converted constants.%D, %Inc.facet.loc28_13.1 [concrete = constants.%Inc.facet.8f0]
// CHECK:STDOUT:   %Inc.facet.loc28_13.2: %Inc.type = facet_value constants.%D, (constants.%custom_witness.dff) [concrete = constants.%Inc.facet.8f0]
// CHECK:STDOUT:   %.loc28_13.2: %Inc.type = converted constants.%D, %Inc.facet.loc28_13.2 [concrete = constants.%Inc.facet.8f0]
// CHECK:STDOUT:   %Bump.specific_fn: <specific function> = specific_function %Bump.ref, @Bump(constants.%Inc.facet.8f0) [concrete = constants.%Bump.specific_fn]
// CHECK:STDOUT:   %Bump.call: init %empty_tuple.type = call %Bump.specific_fn(%d.ref.loc28)
// CHECK:STDOUT:   %Neg.ref: %Neg.type = name_ref Neg, file.%Neg.decl [concrete = constants.%Neg]
// CHECK:STDOUT:   %d.ref.loc29: ref %D = name_ref d, %d
// CHECK:STDOUT:   %impl_witness_assoc_constant: type = impl_witness_assoc_constant file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %facet_value.loc29_24.1: %Negate_where.type.26b = facet_value constants.%D, (constants.%custom_witness.a1a) [concrete = constants.%facet_value.0a8]
// CHECK:STDOUT:   %.loc29_24.1: %Negate_where.type.26b = converted constants.%D, %facet_value.loc29_24.1 [concrete = constants.%facet_value.0a8]
// CHECK:STDOUT:   %facet_value.loc29_24.2: %Negate_where.type.26b = facet_value constants.%D, (constants.%custom_witness.a1a) [concrete = constants.%facet_value.0a8]
// CHECK:STDOUT:   %.loc29_24.2: %Negate_where.type.26b = converted constants.%D, %facet_value.loc29_24.2 [concrete = constants.%facet_value.0a8]
// CHECK:STDOUT:   %Neg.specific_fn: <specific function> = specific_function %Neg.ref, @Neg(constants.%facet_value.0a8) [concrete = constants.%Neg.specific_fn]
// CHECK:STDOUT:   %.loc29_24.3: ref %Meters = temporary_storage
// CHECK:STDOUT:   %.loc29_23: %D = acquire_value %d.ref.loc29
// CHECK:STDOUT:   %Neg.call: init %Meters to %.loc29_24.3 = call %Neg.specific_fn(%.loc29_23)
// CHECK:STDOUT:   %.loc29_24.4: ref %Meters = temporary %.loc29_24.3, %Neg.call
// CHECK:STDOUT:   %.loc29_24.5: %Meters = acquire_value %.loc29_24.4
// CHECK:STDOUT:   %Meters.ref: type = name_ref Meters, file.%Meters.decl [concrete = constants.%Meters]
// CHECK:STDOUT:   %n: %Meters = wrapper_binding n, %.loc29_24.5
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.8b4 = value_binding_pattern n [concrete = constants.%n.patt.4be]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc29_24.1: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc29_24.6: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc29_24.1 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %Destroy.facet.loc29_24.2: %Destroy.type = facet_value constants.%Meters, (constants.%DestroyImpl.impl_witness.261, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   %.loc29_24.7: %Destroy.type = converted constants.%Meters, %Destroy.facet.loc29_24.2 [concrete = constants.%Destroy.facet.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc29: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc29_24.4)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc29_24.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc29_24.2(%self.param: ref %struct_type.value) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc29_24.1: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc29_24.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc29_24.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc29_24.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc29_24.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc29_24.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc29_24.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc29_24.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc29_24.3(%self.param: ref %Meters) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %value.ref: %Meters.elem = name_ref value, @Meters.%field_decl [concrete = @Meters.%field_decl]
// CHECK:STDOUT:   %.loc29_24.1: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc29_24.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc29_24.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc29_24.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc29_24.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc29_24.3: %Destroy.type = converted constants.%i32, %Destroy.facet.loc29_24.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc29_24.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
