// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_subscript_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_subscript_holdout.carbon

// --- ramp.carbon
library "ramp";

base class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

impl Ramp as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, i: i32) -> i32 { return self.start + i; }
}
impl Ramp as Core.IndexWith(bool) where .ElementType = i32 {
  fn At(self, b: bool) -> ElementType { return if b then self.start else 0; }
}

// --- cpp_first_cross_library.carbon
library "[[@TEST_NAME]]";

import library "ramp";
import Cpp;

inline Cpp '''
struct D : Carbon::Ramp {};
inline D MakeD(int v) { return {Carbon::Ramp::Make(v)}; }
inline int IndexInCpp() {
  const Carbon::Ramp r = Carbon::Ramp::Make(30);
  D d = MakeD(2);
  return r[10] + r[true] + d[0] + d[false];
}
''';

fn Run() -> i32 {
  let r: Ramp = Ramp.Make(1);
  let d: Cpp.D = Cpp.MakeD(3);
  let i: i32 = 4;
  let b: bool = true;
  //@dump-sem-ir-begin
  let x: i32 = r[b];
  let y: i32 = d[i];
  let z: i32 = d[b];
  //@dump-sem-ir-end
  return x + y + z + Cpp.IndexInCpp();
}

// --- converted_cpp_subscript.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Key {
  int k;
  operator int() const { return k; }
};
inline Key MakeKey(int k) { return {k}; }
''';

class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

impl Ramp as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, i: i32) -> i32 { return self.start + i; }
}

inline Cpp '''
inline int IndexByKeyInCpp() {
  const Carbon::Ramp r = Carbon::Ramp::Make(30);
  return r[MakeKey(12)];
}
''';

// No `IndexWith(Cpp.Key)` impl exists. C++ reaches the `IndexWith(i32)` export
// through `Key`'s conversion, so Carbon's `r[key]` calls that export.
fn Run() -> i32 {
  let r: Ramp = Ramp.Make(1);
  let key: Cpp.Key = Cpp.MakeKey(2);
  //@dump-sem-ir-begin
  let x: i32 = r[key];
  //@dump-sem-ir-end
  return x + Cpp.IndexByKeyInCpp();
}

// --- fail_impl_error.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

// CHECK:STDERR:        ╭─┤ fail_impl_error.carbon:[[@LINE+9]]:55
// CHECK:STDERR: ->     │ impl Ramp as Core.IndexWith(i32) where .ElementType = Undeclared {
// CHECK:STDERR:        ·                                                       ┳━━━━━━━━━
// CHECK:STDERR:        ·                                                       ┗━━┫ error: name
// CHECK:STDERR:        ·                                                          ┃        `Undeclared`
// CHECK:STDERR:        ·                                                          ┃        not found
// CHECK:STDERR:        ·                                                          ┃        [NameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl Ramp as Core.IndexWith(i32) where .ElementType = Undeclared {
  fn At(self, i: i32) -> i32 { return self.start + i; }
}

inline Cpp '''
inline int IndexInCpp() {
  const Carbon::Ramp r = Carbon::Ramp::Make(30);
  // CHECK:STDERR:        ╭─┤ fail_impl_error.carbon:[[@LINE+8]]:11
  // CHECK:STDERR: ->     │   return r[0];
  // CHECK:STDERR:        ·          ╸╻╺
  // CHECK:STDERR:        ·           ┗━━┫ error: type 'const Carbon::Ramp' (aka 'const Carbon::Main::Ramp')
  // CHECK:STDERR:        ·              ┃        does not provide a subscript operator
  // CHECK:STDERR:        ·              ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return r[0];
}
''';

fn Run() -> i32 {
  return Cpp.IndexInCpp();
}

// CHECK:STDOUT: --- cpp_first_cross_library.carbon = $cpp_first_cross_library
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Ramp: type = class_type @Ramp [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %IndexWith.type.778: type = facet_type <@IndexWith, @IndexWith(bool)> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %IndexWith.impl_witness.2c8: <witness> = impl_witness imports.%IndexWith.impl_witness_table.064 [concrete]
// CHECK:STDOUT:   %Ramp.as.IndexWith.impl.At.type.f6be33.2: type = fn_type @Ramp.as.IndexWith.impl.At.2 [concrete]
// CHECK:STDOUT:   %Ramp.as.IndexWith.impl.At.25eb93.2: %Ramp.as.IndexWith.impl.At.type.f6be33.2 = struct_value () [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %x.patt.16f: %pattern_type.d94 = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %IndexWith.facet.be1: %IndexWith.type.778 = facet_value %Ramp, (%IndexWith.impl_witness.2c8) [concrete]
// CHECK:STDOUT:   %IndexWith.WithSelf.At.type.b78: type = fn_type @IndexWith.WithSelf.At, @IndexWith.WithSelf(bool, %IndexWith.facet.be1) [concrete]
// CHECK:STDOUT:   %.ef3: type = fn_type_with_self_type %IndexWith.WithSelf.At.type.b78, %IndexWith.facet.be1 [concrete]
// CHECK:STDOUT:   %y.patt: %pattern_type.d94 = value_binding_pattern y [concrete]
// CHECK:STDOUT:   %operator_Subscript__carbon_thunk.type.1f7622.1: type = fn_type @operator_Subscript__carbon_thunk.1 [concrete]
// CHECK:STDOUT:   %operator_Subscript__carbon_thunk.8fe9f1.1: %operator_Subscript__carbon_thunk.type.1f7622.1 = struct_value () [concrete]
// CHECK:STDOUT:   %z.patt: %pattern_type.d94 = value_binding_pattern z [concrete]
// CHECK:STDOUT:   %ptr.bb2: type = ptr_type bool [concrete]
// CHECK:STDOUT:   %operator_Subscript__carbon_thunk.type.1f7622.2: type = fn_type @operator_Subscript__carbon_thunk.2 [concrete]
// CHECK:STDOUT:   %operator_Subscript__carbon_thunk.8fe9f1.2: %operator_Subscript__carbon_thunk.type.1f7622.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.5e1: <witness> = impl_witness imports.%Copy.impl_witness_table.bda [concrete]
// CHECK:STDOUT:   %Copy.facet.7af: %Copy.type = facet_value bool, (%Copy.impl_witness.5e1) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c98: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.7af) [concrete]
// CHECK:STDOUT:   %.68a: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c98, %Copy.facet.7af [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc24 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a87: %SubobjectDestroy.type = facet_value bool, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.778: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a87) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e68: %Destroy.type = facet_value bool, (%DestroyImpl.impl_witness.778, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.import_ref.2ba884.2 = import_ref Main//ramp, loc11_35, unloaded
// CHECK:STDOUT:   %Main.import_ref.b7b16e.2: %Ramp.as.IndexWith.impl.At.type.f6be33.2 = import_ref Main//ramp, loc12_39, loaded [concrete = constants.%Ramp.as.IndexWith.impl.At.25eb93.2]
// CHECK:STDOUT:   %IndexWith.impl_witness_table.064 = impl_witness_table (%Main.import_ref.2ba884.2, %Main.import_ref.b7b16e.2), @Ramp.as.IndexWith.impl.663 [concrete]
// CHECK:STDOUT:   %operator_Subscript__carbon_thunk.decl.3a15c0.1: %operator_Subscript__carbon_thunk.type.1f7622.1 = fn_decl @operator_Subscript__carbon_thunk.1 [concrete = constants.%operator_Subscript__carbon_thunk.8fe9f1.1] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %operator_Subscript__carbon_thunk.decl.3a15c0.2: %operator_Subscript__carbon_thunk.type.1f7622.2 = fn_decl @operator_Subscript__carbon_thunk.2 [concrete = constants.%operator_Subscript__carbon_thunk.8fe9f1.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.9c3: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.bda = impl_witness_table (%Core.import_ref.9c3), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %r.ref: %Ramp = name_ref r, %r
// CHECK:STDOUT:   %b.ref.loc22: bool = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1.loc22: %.ef3 = impl_witness_access constants.%IndexWith.impl_witness.2c8, element1 [concrete = constants.%Ramp.as.IndexWith.impl.At.25eb93.2]
// CHECK:STDOUT:   %bound_method.loc22: <bound method> = bound_method %r.ref, %impl.elem1.loc22
// CHECK:STDOUT:   %Ramp.as.IndexWith.impl.At.call: init %i32 = call %bound_method.loc22(%r.ref, %b.ref.loc22)
// CHECK:STDOUT:   %.loc22_19.1: %i32 = value_of_initializer %Ramp.as.IndexWith.impl.At.call
// CHECK:STDOUT:   %.loc22_19.2: %i32 = converted %Ramp.as.IndexWith.impl.At.call, %.loc22_19.1
// CHECK:STDOUT:   %i32.loc22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %x: %i32 = wrapper_binding x, %.loc22_19.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = value_binding_pattern x [concrete = constants.%x.patt.16f]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %d.ref.loc23: %D = name_ref d, %d
// CHECK:STDOUT:   %i.ref: %i32 = name_ref i, %i
// CHECK:STDOUT:   %.loc23_16.1: ref %Ramp = class_element_access %d.ref.loc23, element0
// CHECK:STDOUT:   %.loc23_16.2: ref %Ramp = converted %d.ref.loc23, %.loc23_16.1
// CHECK:STDOUT:   %.loc23_16.3: %Ramp = acquire_value %.loc23_16.2
// CHECK:STDOUT:   %operator_Subscript__carbon_thunk.call.loc23: init %i32 = call imports.%operator_Subscript__carbon_thunk.decl.3a15c0.1(%.loc23_16.3, %i.ref)
// CHECK:STDOUT:   %.loc23_19.1: %i32 = value_of_initializer %operator_Subscript__carbon_thunk.call.loc23
// CHECK:STDOUT:   %.loc23_19.2: %i32 = converted %operator_Subscript__carbon_thunk.call.loc23, %.loc23_19.1
// CHECK:STDOUT:   %i32.loc23: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %y: %i32 = wrapper_binding y, %.loc23_19.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %y.patt: %pattern_type.d94 = value_binding_pattern y [concrete = constants.%y.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %d.ref.loc24: %D = name_ref d, %d
// CHECK:STDOUT:   %b.ref.loc24: bool = name_ref b, %b
// CHECK:STDOUT:   %.loc24_16.1: ref %Ramp = class_element_access %d.ref.loc24, element0
// CHECK:STDOUT:   %.loc24_16.2: ref %Ramp = converted %d.ref.loc24, %.loc24_16.1
// CHECK:STDOUT:   %.loc24_16.3: %Ramp = acquire_value %.loc24_16.2
// CHECK:STDOUT:   %impl.elem0.loc24: %.68a = impl_witness_access constants.%Copy.impl_witness.5e1, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc24: <bound method> = bound_method %b.ref.loc24, %impl.elem0.loc24
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call: init bool = call %bound_method.loc24(%b.ref.loc24)
// CHECK:STDOUT:   %.loc24_18.1: ref bool = temporary_storage
// CHECK:STDOUT:   %.loc24_18.2: ref bool = temporary %.loc24_18.1, %bool.as.Copy.impl.Op.call
// CHECK:STDOUT:   %addr.loc24: %ptr.bb2 = addr_of %.loc24_18.2
// CHECK:STDOUT:   %operator_Subscript__carbon_thunk.call.loc24: init %i32 = call imports.%operator_Subscript__carbon_thunk.decl.3a15c0.2(%.loc24_16.3, %addr.loc24)
// CHECK:STDOUT:   %.loc24_19.1: %i32 = value_of_initializer %operator_Subscript__carbon_thunk.call.loc24
// CHECK:STDOUT:   %.loc24_19.2: %i32 = converted %operator_Subscript__carbon_thunk.call.loc24, %.loc24_19.1
// CHECK:STDOUT:   %i32.loc24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %z: %i32 = wrapper_binding z, %.loc24_19.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %z.patt: %pattern_type.d94 = value_binding_pattern z [concrete = constants.%z.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.facet.loc24_18.1: %Destroy.type = facet_value bool, (constants.%DestroyImpl.impl_witness.778, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %.loc24_18.3: %Destroy.type = converted bool, %Destroy.facet.loc24_18.1 [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %Destroy.facet.loc24_18.2: %Destroy.type = facet_value bool, (constants.%DestroyImpl.impl_witness.778, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   %.loc24_18.4: %Destroy.type = converted bool, %Destroy.facet.loc24_18.2 [concrete = constants.%Destroy.facet.e68]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc24: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc24_18.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- converted_cpp_subscript.carbon = $converted_cpp_subscript
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Ramp: type = class_type @Ramp [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %Key: type = class_type @Key [concrete]
// CHECK:STDOUT:   %x.patt.16f: %pattern_type.d94 = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %operator_Subscript__carbon_thunk.type: type = fn_type @operator_Subscript__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Subscript__carbon_thunk: %operator_Subscript__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %__carbon_thunk.type: type = fn_type @__carbon_thunk [concrete]
// CHECK:STDOUT:   %__carbon_thunk: %__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_Subscript__carbon_thunk.decl: %operator_Subscript__carbon_thunk.type = fn_decl @operator_Subscript__carbon_thunk [concrete = constants.%operator_Subscript__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %__carbon_thunk.decl: %__carbon_thunk.type = fn_decl @__carbon_thunk [concrete = constants.%__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %r.ref: %Ramp = name_ref r, %r
// CHECK:STDOUT:   %key.ref: %Key = name_ref key, %key
// CHECK:STDOUT:   %__carbon_thunk.call: init %i32 = call imports.%__carbon_thunk.decl(%key.ref)
// CHECK:STDOUT:   %.loc35_18.1: %i32 = value_of_initializer %__carbon_thunk.call
// CHECK:STDOUT:   %.loc35_18.2: %i32 = converted %key.ref, %.loc35_18.1
// CHECK:STDOUT:   %operator_Subscript__carbon_thunk.call: init %i32 = call imports.%operator_Subscript__carbon_thunk.decl(%r.ref, %.loc35_18.2)
// CHECK:STDOUT:   %.loc35_21.1: %i32 = value_of_initializer %operator_Subscript__carbon_thunk.call
// CHECK:STDOUT:   %.loc35_21.2: %i32 = converted %operator_Subscript__carbon_thunk.call, %.loc35_21.1
// CHECK:STDOUT:   %i32.loc35: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %x: %i32 = wrapper_binding x, %.loc35_21.2
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = value_binding_pattern x [concrete = constants.%x.patt.16f]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
