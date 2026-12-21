// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_subscript.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_subscript.carbon

// --- at.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

//@dump-sem-ir-begin
impl Ramp as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, i: i32) -> i32 { return self.start + i; }
}
//@dump-sem-ir-end

inline Cpp '''
inline int IndexInCpp(int a, int b) {
  Carbon::Ramp r = Carbon::Ramp::Make(a);
  return r[b];
}
''';

fn Run() -> i32 {
  return Cpp.IndexInCpp(40, 2);
}

// --- two_subscript_types.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

impl Ramp as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, i: i32) -> i32 { return self.start + i; }
}
impl Ramp as Core.IndexWith(bool) where .ElementType = bool {
  fn At(unused self, b: bool) -> bool { return b; }
}

inline Cpp '''
inline int BothInCpp() {
  const Carbon::Ramp r = Carbon::Ramp::Make(40);
  return r[true] ? r[2] : 0;
}
''';

fn Run() -> i32 {
  return Cpp.BothInCpp();
}

// --- carbon_after_cpp_use.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

impl Ramp as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, i: i32) -> i32 { return self.start + i; }
}

inline Cpp '''
inline int IndexInCpp(int a, int b) {
  Carbon::Ramp r = Carbon::Ramp::Make(a);
  return r[b];
}
''';

fn Run() -> i32 {
  let r: Ramp = Ramp.Make(1);
  let i: i32 = 2;
  //@dump-sem-ir-begin
  let x: i32 = r[i];
  //@dump-sem-ir-end
  return x + Cpp.IndexInCpp(30, 9);
}

// --- derived_cpp_class.carbon
library "[[@TEST_NAME]]";

import Cpp;

base class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

impl Ramp as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, i: i32) -> i32 { return self.start + i; }
}

inline Cpp '''
struct D : Carbon::Ramp {};
inline D MakeD(int v) { return {Carbon::Ramp::Make(v)}; }
inline int IndexDerivedInCpp(int a, int b) {
  D d = MakeD(a);
  return d[b];
}
''';

// A C++ class derived from `Ramp` reaches the export through its base, so
// Carbon's `d[i]` calls the export.
fn Run() -> i32 {
  let d: Cpp.D = Cpp.MakeD(1);
  let i: i32 = 2;
  //@dump-sem-ir-begin
  let x: i32 = d[i];
  //@dump-sem-ir-end
  return x + Cpp.IndexDerivedInCpp(30, 9);
}

// --- cpp_subscript_type.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Key { int k; };
inline Key MakeKey(int k) { return {k}; }
''';

class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

impl Ramp as Core.IndexWith(Cpp.Key) where .ElementType = i32 {
  fn At(self, key: Cpp.Key) -> i32 { return self.start + key.k; }
}

inline Cpp '''
inline int IndexByKeyInCpp(int a, int b) {
  const Carbon::Ramp r = Carbon::Ramp::Make(a);
  return r[MakeKey(b)];
}
''';

// The subscript type is a C++ class, so Carbon's `r[key]` also runs a C++
// lookup, which finds the export; Carbon still calls its impl directly.
fn Run() -> i32 {
  let r: Ramp = Ramp.Make(1);
  let key: Cpp.Key = Cpp.MakeKey(2);
  //@dump-sem-ir-begin
  let x: i32 = r[key];
  //@dump-sem-ir-end
  return x + Cpp.IndexByKeyInCpp(30, 9);
}

// --- fail_generic_index_derived_cpp_class.carbon
library "[[@TEST_NAME]]";

import Cpp;

base class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

impl Ramp as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, i: i32) -> i32 { return self.start + i; }
}

inline Cpp '''
struct D : Carbon::Ramp {};
inline D MakeD(int v) { return {Carbon::Ramp::Make(v)}; }
''';

fn Index[T: Core.IndexWith(i32) where .ElementType = i32](t: T, i: i32)
    -> i32 {
  return t[i];
}

// Impl lookup builds no C++ witness for `Core.IndexWith`, so a generic
// constraint finds no impl for `Cpp.D`, though `d[i]` works in concrete code.
fn Run() -> i32 {
  let d: Cpp.D = Cpp.MakeD(1);
  // CHECK:STDERR:        ╭─┤ fail_generic_index_derived_cpp_class.carbon:[[@LINE+14]]:10
  // CHECK:STDERR:        │ fn Index[T: Core.IndexWith(i32) where .ElementType = i32](t: T, i: i32)
  // CHECK:STDERR:        · ─────────────────────────┬─────────────────────────────────────────────
  // CHECK:STDERR:        ·                          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                             │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Index(d, 2);
  // CHECK:STDERR:        ·          ━━━━━┳━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: cannot convert type `Cpp.D` into type implementing
  // CHECK:STDERR:        · ┃        `Core.IndexWith(i32) where .(Core.IndexWith(i32).ElementType) = i32`
  // CHECK:STDERR:        · ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Index(d, 2);
}

// --- fail_assign_through_subscript.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

impl Ramp as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, i: i32) -> i32 { return self.start + i; }
}

// `At` returns its element by value, so C++ cannot assign through it.
inline Cpp '''
inline void AssignInCpp() {
  Carbon::Ramp r = Carbon::Ramp::Make(1);
  // CHECK:STDERR:        ╭─┤ fail_assign_through_subscript.carbon:[[@LINE+6]]:8
  // CHECK:STDERR: ->     │   r[0] = 3;
  // CHECK:STDERR:        ·   ──── ┳
  // CHECK:STDERR:        ·        ┗━━┫ error: expression is not assignable [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  r[0] = 3;
}
''';

// --- fail_indirect_index_only.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Cell {
  var ptr: i32*;
  fn Make(p: i32*) -> Cell { return {.ptr = p}; }
}

// Only `IndirectIndexWith`; the `IndexWith` that the prelude gives it is a
// generic impl, which is not exported.
impl Cell as Core.IndirectIndexWith(i32) where .ElementType = i32 {
  fn Ref(self, unused i: i32) -> ref i32 { return *self.ptr; }
}

inline Cpp '''
inline int IndexCellInCpp() {
  int n = 1;
  Carbon::Cell c = Carbon::Cell::Make(&n);
  // CHECK:STDERR:        ╭─┤ fail_indirect_index_only.carbon:[[@LINE+8]]:11
  // CHECK:STDERR: ->     │   return c[0];
  // CHECK:STDERR:        ·          ╴╻╶
  // CHECK:STDERR:        ·           ┗━━┫ error: type 'Carbon::Cell' (aka 'Carbon::Main::Cell') does not
  // CHECK:STDERR:        ·              ┃        provide a subscript operator
  // CHECK:STDERR:        ·              ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return c[0];
}
''';

// --- fail_no_impl.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

inline Cpp '''
inline int IndexWithoutImpl() {
  Carbon::Ramp r = Carbon::Ramp::Make(1);
  // CHECK:STDERR:        ╭─┤ fail_no_impl.carbon:[[@LINE+8]]:11
  // CHECK:STDERR: ->     │   return r[0];
  // CHECK:STDERR:        ·          ╴╻╶
  // CHECK:STDERR:        ·           ┗━━┫ error: type 'Carbon::Ramp' (aka 'Carbon::Main::Ramp') does not
  // CHECK:STDERR:        ·              ┃        provide a subscript operator
  // CHECK:STDERR:        ·              ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return r[0];
}
''';

// CHECK:STDOUT: --- at.carbon = $at
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Ramp: type = class_type @Ramp [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %Ramp.elem: type = unbound_element_type %Ramp, %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.915: type = pattern_type %Ramp [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %IndexWith.type.df6: type = generic_interface_type @IndexWith [concrete]
// CHECK:STDOUT:   %IndexWith.generic: %IndexWith.type.df6 = struct_value () [concrete]
// CHECK:STDOUT:   %SubscriptType: type = symbolic_binding SubscriptType, 0 [symbolic]
// CHECK:STDOUT:   %IndexWith.assoc_type.783: type = assoc_entity_type @IndexWith, @IndexWith(%SubscriptType) [symbolic]
// CHECK:STDOUT:   %IndexWith.type.dc4: type = facet_type <@IndexWith, @IndexWith(%i32)> [concrete]
// CHECK:STDOUT:   %.Self.frozen.11f: %IndexWith.type.dc4 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %IndexWith.assoc_type.3f2: type = assoc_entity_type @IndexWith, @IndexWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc0.3fe: %IndexWith.assoc_type.3f2 = assoc_entity element0, imports.%Core.import_ref.fc2 [concrete]
// CHECK:STDOUT:   %.Self.frozen.as_type.dec: type = facet_access_type %.Self.frozen.11f [symbolic_self]
// CHECK:STDOUT:   %assoc0.276285.2: %IndexWith.assoc_type.783 = assoc_entity element0, imports.%Core.import_ref.6b6e53.2 [symbolic]
// CHECK:STDOUT:   %.a06: <witness> = impl_self_witness %.Self.frozen.11f, @IndexWith, @IndexWith(%i32) [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.102: type = impl_witness_access %.a06, element0 [symbolic_self]
// CHECK:STDOUT:   %.Self.697: %IndexWith.type.dc4 = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %.ab3: <witness> = impl_self_witness %.Self.697, @IndexWith, @IndexWith(%i32) [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.79a: type = impl_witness_access %.ab3, element0 [symbolic_self]
// CHECK:STDOUT:   %IndexWith_where.type.c88: type = facet_type <@IndexWith, @IndexWith(%i32) where %impl.elem0.79a = %i32> [concrete]
// CHECK:STDOUT:   %.c54: <witness> = impl_self_witness %Ramp, @IndexWith, @IndexWith(%i32) [concrete]
// CHECK:STDOUT:   %IndexWith.impl_witness.085: <witness> = impl_witness @Ramp.as.IndexWith.impl.%IndexWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %self.param_patt.e68: %pattern_type.915 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.59f: %pattern_type.915 = wrapper_binding_pattern self, %self.param_patt.e68 [concrete]
// CHECK:STDOUT:   %i.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %i.patt: %pattern_type.d94 = wrapper_binding_pattern i, %i.param_patt [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Ramp.as.IndexWith.impl.At.type: type = fn_type @Ramp.as.IndexWith.impl.At [concrete]
// CHECK:STDOUT:   %Ramp.as.IndexWith.impl.At: %Ramp.as.IndexWith.impl.At.type = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.2ef: type = generic_interface_type @AddWith [concrete]
// CHECK:STDOUT:   %AddWith.generic: %AddWith.type.2ef = struct_value () [concrete]
// CHECK:STDOUT:   %AddWith.type.ff2: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.543: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.9b8: %Int.as.AddWith.impl.Op.type.543 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.0ff: type = generic_interface_type @ImplicitAs [concrete]
// CHECK:STDOUT:   %ImplicitAs.generic: %ImplicitAs.type.0ff = struct_value () [concrete]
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
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .IndexWith = %Core.IndexWith
// CHECK:STDOUT:     .AddWith = %Core.AddWith
// CHECK:STDOUT:     .ImplicitAs = %Core.ImplicitAs
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.IndexWith: %IndexWith.type.df6 = import_ref Core//prelude/operators/index, IndexWith, loaded [concrete = constants.%IndexWith.generic]
// CHECK:STDOUT:   %Core.import_ref.ef0: @IndexWith.WithSelf.%IndexWith.assoc_type (%IndexWith.assoc_type.783) = import_ref Core//prelude/operators/index, loc{{\d+_\d+}}, loaded [symbolic = @IndexWith.WithSelf.%assoc0 (constants.%assoc0.276285.2)]
// CHECK:STDOUT:   %Core.import_ref.fc2: type = import_ref Core//prelude/operators/index, loc{{\d+_\d+}}, loaded [concrete = %ElementType]
// CHECK:STDOUT:   %Core.import_ref.6b6e53.2 = import_ref Core//prelude/operators/index, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %ElementType: type = assoc_const_decl @ElementType [concrete] {}
// CHECK:STDOUT:   %Core.AddWith: %AddWith.type.2ef = import_ref Core//prelude/operators/arithmetic, AddWith, loaded [concrete = constants.%AddWith.generic]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.7d7: @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.543) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.9b8)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.174 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.7d7), @Int.as.AddWith.impl.d0c [concrete]
// CHECK:STDOUT:   %Core.ImplicitAs: %ImplicitAs.type.0ff = import_ref Core//prelude/operators/as, ImplicitAs, loaded [concrete = constants.%ImplicitAs.generic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   impl_decl @Ramp.as.IndexWith.impl [concrete] {} {
// CHECK:STDOUT:     %Ramp.ref: type = name_ref Ramp, file.%Ramp.decl [concrete = constants.%Ramp]
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %IndexWith.ref: %IndexWith.type.df6 = name_ref IndexWith, imports.%Core.IndexWith [concrete = constants.%IndexWith.generic]
// CHECK:STDOUT:     %i32.loc11_29: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %IndexWith.type: type = facet_type <@IndexWith, @IndexWith(constants.%i32)> [concrete = constants.%IndexWith.type.dc4]
// CHECK:STDOUT:     %.Self.frozen: %IndexWith.type.dc4 = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.11f]
// CHECK:STDOUT:     %base_facet_type = requirement_base_facet_type %IndexWith.type [concrete]
// CHECK:STDOUT:     %.Self.ref: %IndexWith.type.dc4 = name_ref .Self, %.Self.frozen [symbolic_self = constants.%.Self.frozen.11f]
// CHECK:STDOUT:     %.Self.as_type: type = facet_access_type %.Self.ref [symbolic_self = constants.%.Self.frozen.as_type.dec]
// CHECK:STDOUT:     %.loc11_40.1: type = converted %.Self.ref, %.Self.as_type [symbolic_self = constants.%.Self.frozen.as_type.dec]
// CHECK:STDOUT:     %.loc11_40.2: %IndexWith.assoc_type.3f2 = specific_constant imports.%Core.import_ref.ef0, @IndexWith.WithSelf(constants.%i32, constants.%.Self.frozen.11f) [concrete = constants.%assoc0.3fe]
// CHECK:STDOUT:     %ElementType.ref: %IndexWith.assoc_type.3f2 = name_ref ElementType, %.loc11_40.2 [concrete = constants.%assoc0.3fe]
// CHECK:STDOUT:     %impl.elem0.loc11_40.1: type = impl_witness_access constants.%.a06, element0 [symbolic_self = constants.%impl.elem0.102]
// CHECK:STDOUT:     %i32.loc11_55: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %rewrite.loc11_53.1 = requirement_rewrite %impl.elem0.loc11_40.1, %i32.loc11_55 [concrete]
// CHECK:STDOUT:     %impl.elem0.loc11_40.2: type = impl_witness_access constants.%.ab3, element0 [symbolic_self = constants.%impl.elem0.79a]
// CHECK:STDOUT:     %rewrite.loc11_53.2 = requirement_rewrite %impl.elem0.loc11_40.2, %i32.loc11_55 [concrete]
// CHECK:STDOUT:     %.loc11_34: type = where_expr [concrete = constants.%IndexWith_where.type.c88] {
// CHECK:STDOUT:       %base_facet_type = requirement_base_facet_type %IndexWith.type [concrete]
// CHECK:STDOUT:       %rewrite.loc11_53.2 = requirement_rewrite %impl.elem0.loc11_40.2, %i32.loc11_55 [concrete]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc11: <witness> = impl_self_witness @Ramp.as.IndexWith.impl.%Ramp.ref, @IndexWith, @IndexWith(constants.%i32) [concrete = constants.%.c54]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @Ramp.as.IndexWith.impl: %Ramp.ref as %IndexWith.type {
// CHECK:STDOUT:   %Ramp.as.IndexWith.impl.At.decl: %Ramp.as.IndexWith.impl.At.type = fn_decl @Ramp.as.IndexWith.impl.At [concrete = constants.%Ramp.as.IndexWith.impl.At] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.915 = value_param_pattern [concrete = constants.%self.param_patt.e68]
// CHECK:STDOUT:     %self.patt: %pattern_type.915 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.59f]
// CHECK:STDOUT:     %i.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%i.param_patt]
// CHECK:STDOUT:     %i.patt: %pattern_type.d94 = wrapper_binding_pattern i, %i.param_patt [concrete = constants.%i.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc12_26 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc12_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc12_26: Core.Form = init_form %i32.loc12_26 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %self.param: %Ramp = value_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, @Ramp.as.IndexWith.impl.%Ramp.ref [concrete = constants.%Ramp]
// CHECK:STDOUT:     %self: %Ramp = wrapper_binding self, %self.param
// CHECK:STDOUT:     %i.param: %i32 = value_param call_param1
// CHECK:STDOUT:     %i32.loc12_18: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i: %i32 = wrapper_binding i, %i.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param2
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IndexWith.impl_witness_table = impl_witness_table (%impl_witness_assoc_constant, %Ramp.as.IndexWith.impl.At.decl), @Ramp.as.IndexWith.impl [concrete]
// CHECK:STDOUT:   %IndexWith.impl_witness: <witness> = impl_witness %IndexWith.impl_witness_table [concrete = constants.%IndexWith.impl_witness.085]
// CHECK:STDOUT:   %impl_witness_assoc_constant: type = impl_witness_assoc_constant constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .At = %Ramp.as.IndexWith.impl.At.decl
// CHECK:STDOUT:   extend %IndexWith.type
// CHECK:STDOUT:   witness = %IndexWith.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Ramp.as.IndexWith.impl.At(%self.param: %Ramp, %i.param: %i32) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %self.ref: %Ramp = name_ref self, %self
// CHECK:STDOUT:   %start.ref: %Ramp.elem = name_ref start, @Ramp.%field_decl [concrete = @Ramp.%field_decl]
// CHECK:STDOUT:   %.loc12_43.1: ref %i32 = class_element_access %self.ref, element0
// CHECK:STDOUT:   %.loc12_43.2: %i32 = acquire_value %.loc12_43.1
// CHECK:STDOUT:   %i.ref: %i32 = name_ref i, %i
// CHECK:STDOUT:   %impl.elem1: %.abe = impl_witness_access constants.%AddWith.impl_witness.d3a, element1 [concrete = constants.%Int.as.AddWith.impl.Op.f9e]
// CHECK:STDOUT:   %bound_method.loc12_50.1: <bound method> = bound_method %.loc12_43.2, %impl.elem1
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.3df]
// CHECK:STDOUT:   %bound_method.loc12_50.2: <bound method> = bound_method %.loc12_43.2, %specific_fn
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc12_50.2(%.loc12_43.2, %i.ref)
// CHECK:STDOUT:   return %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Ramp.At__carbon_thunk.IndexWith.At.36df3f0982557271(%self.param: ref %Ramp, %_.param.loc11_59.1: ref %i32, %_.param.loc11_59.2: ref %i32) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %At__carbon_thunk.IndexWith.At.36df3f0982557271.ref: %Ramp.as.IndexWith.impl.At.type = name_ref At__carbon_thunk.IndexWith.At.36df3f0982557271, @Ramp.as.IndexWith.impl.%Ramp.as.IndexWith.impl.At.decl [concrete = constants.%Ramp.as.IndexWith.impl.At]
// CHECK:STDOUT:   %Ramp.as.IndexWith.impl.At.bound: <bound method> = bound_method %self.param, %At__carbon_thunk.IndexWith.At.36df3f0982557271.ref
// CHECK:STDOUT:   %.loc11_59.1: %Ramp = acquire_value %self.param
// CHECK:STDOUT:   %.loc11_59.2: %i32 = acquire_value %_.param.loc11_59.1
// CHECK:STDOUT:   %Ramp.as.IndexWith.impl.At.call: init %i32 = call %Ramp.as.IndexWith.impl.At.bound(%.loc11_59.1, %.loc11_59.2)
// CHECK:STDOUT:   assign %_.param.loc11_59.2, %Ramp.as.IndexWith.impl.At.call
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- carbon_after_cpp_use.carbon = $carbon_after_cpp_use
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Ramp: type = class_type @Ramp [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %IndexWith.type.dc4: type = facet_type <@IndexWith, @IndexWith(%i32)> [concrete]
// CHECK:STDOUT:   %IndexWith.impl_witness.085: <witness> = impl_witness @Ramp.as.IndexWith.impl.%IndexWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %Ramp.as.IndexWith.impl.At.type: type = fn_type @Ramp.as.IndexWith.impl.At [concrete]
// CHECK:STDOUT:   %Ramp.as.IndexWith.impl.At: %Ramp.as.IndexWith.impl.At.type = struct_value () [concrete]
// CHECK:STDOUT:   %IndexWith.facet.4c7: %IndexWith.type.dc4 = facet_value %Ramp, (%IndexWith.impl_witness.085) [concrete]
// CHECK:STDOUT:   %IndexWith.WithSelf.At.type.5b5: type = fn_type @IndexWith.WithSelf.At, @IndexWith.WithSelf(%i32, %IndexWith.facet.4c7) [concrete]
// CHECK:STDOUT:   %x.patt.16f: %pattern_type.d94 = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %.9ec: type = fn_type_with_self_type %IndexWith.WithSelf.At.type.5b5, %IndexWith.facet.4c7 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %r.ref: %Ramp = name_ref r, %r
// CHECK:STDOUT:   %i.ref: %i32 = name_ref i, %i
// CHECK:STDOUT:   %impl.elem1.loc25: %.9ec = impl_witness_access constants.%IndexWith.impl_witness.085, element1 [concrete = constants.%Ramp.as.IndexWith.impl.At]
// CHECK:STDOUT:   %bound_method.loc25: <bound method> = bound_method %r.ref, %impl.elem1.loc25
// CHECK:STDOUT:   %Ramp.as.IndexWith.impl.At.call: init %i32 = call %bound_method.loc25(%r.ref, %i.ref)
// CHECK:STDOUT:   %.loc25_19.1: %i32 = value_of_initializer %Ramp.as.IndexWith.impl.At.call
// CHECK:STDOUT:   %.loc25_19.2: %i32 = converted %Ramp.as.IndexWith.impl.At.call, %.loc25_19.1
// CHECK:STDOUT:   %i32.loc25: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %x: %i32 = wrapper_binding x, %.loc25_19.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = value_binding_pattern x [concrete = constants.%x.patt.16f]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- derived_cpp_class.carbon = $derived_cpp_class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Ramp: type = class_type @Ramp [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %x.patt.16f: %pattern_type.d94 = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %operator_Subscript__carbon_thunk.type: type = fn_type @operator_Subscript__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Subscript__carbon_thunk: %operator_Subscript__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_Subscript__carbon_thunk.decl: %operator_Subscript__carbon_thunk.type = fn_decl @operator_Subscript__carbon_thunk [concrete = constants.%operator_Subscript__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %d.ref: %D = name_ref d, %d
// CHECK:STDOUT:   %i.ref: %i32 = name_ref i, %i
// CHECK:STDOUT:   %.loc29_16.1: ref %Ramp = class_element_access %d.ref, element0
// CHECK:STDOUT:   %.loc29_16.2: ref %Ramp = converted %d.ref, %.loc29_16.1
// CHECK:STDOUT:   %.loc29_16.3: %Ramp = acquire_value %.loc29_16.2
// CHECK:STDOUT:   %operator_Subscript__carbon_thunk.call: init %i32 = call imports.%operator_Subscript__carbon_thunk.decl(%.loc29_16.3, %i.ref)
// CHECK:STDOUT:   %.loc29_19.1: %i32 = value_of_initializer %operator_Subscript__carbon_thunk.call
// CHECK:STDOUT:   %.loc29_19.2: %i32 = converted %operator_Subscript__carbon_thunk.call, %.loc29_19.1
// CHECK:STDOUT:   %i32.loc29: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %x: %i32 = wrapper_binding x, %.loc29_19.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = value_binding_pattern x [concrete = constants.%x.patt.16f]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- cpp_subscript_type.carbon = $cpp_subscript_type
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Ramp: type = class_type @Ramp [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %Key: type = class_type @Key [concrete]
// CHECK:STDOUT:   %IndexWith.type.a04: type = facet_type <@IndexWith, @IndexWith(%Key)> [concrete]
// CHECK:STDOUT:   %IndexWith.impl_witness.0d8: <witness> = impl_witness @Ramp.as.IndexWith.impl.%IndexWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %Ramp.as.IndexWith.impl.At.type: type = fn_type @Ramp.as.IndexWith.impl.At [concrete]
// CHECK:STDOUT:   %Ramp.as.IndexWith.impl.At: %Ramp.as.IndexWith.impl.At.type = struct_value () [concrete]
// CHECK:STDOUT:   %IndexWith.facet.006: %IndexWith.type.a04 = facet_value %Ramp, (%IndexWith.impl_witness.0d8) [concrete]
// CHECK:STDOUT:   %IndexWith.WithSelf.At.type.dfb: type = fn_type @IndexWith.WithSelf.At, @IndexWith.WithSelf(%Key, %IndexWith.facet.006) [concrete]
// CHECK:STDOUT:   %x.patt.16f: %pattern_type.d94 = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %.624: type = fn_type_with_self_type %IndexWith.WithSelf.At.type.dfb, %IndexWith.facet.006 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %r.ref: %Ramp = name_ref r, %r
// CHECK:STDOUT:   %key.ref: %Key = name_ref key, %key
// CHECK:STDOUT:   %impl.elem1.loc32: %.624 = impl_witness_access constants.%IndexWith.impl_witness.0d8, element1 [concrete = constants.%Ramp.as.IndexWith.impl.At]
// CHECK:STDOUT:   %bound_method.loc32: <bound method> = bound_method %r.ref, %impl.elem1.loc32
// CHECK:STDOUT:   %Ramp.as.IndexWith.impl.At.call: init %i32 = call %bound_method.loc32(%r.ref, %key.ref)
// CHECK:STDOUT:   %.loc32_21.1: %i32 = value_of_initializer %Ramp.as.IndexWith.impl.At.call
// CHECK:STDOUT:   %.loc32_21.2: %i32 = converted %Ramp.as.IndexWith.impl.At.call, %.loc32_21.1
// CHECK:STDOUT:   %i32.loc32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %x: %i32 = wrapper_binding x, %.loc32_21.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = value_binding_pattern x [concrete = constants.%x.patt.16f]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
