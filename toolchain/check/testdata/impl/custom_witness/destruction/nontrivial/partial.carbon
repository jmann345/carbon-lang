// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/destroy.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/custom_witness/destruction/nontrivial/partial.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/custom_witness/destruction/nontrivial/partial.carbon

// --- types.carbon
library "[[@TEST_NAME]]";

// `HasNonTrivialDestruction.(SubobjectDestroy.Op)` is a no-op because it
// doesn't have any fields that require it to be non-trivial.
// Similarly for other types like this.
class HasNonTrivialDestruction {
  impl as Core.DestroyImpl {
    fn Op(unused self) {}
  }
}

class AlsoHasNonTrivialDestruction {
  impl as Core.DestroyImpl {
    fn Op(unused self) {}
  }
}

abstract class Abstract {
  var x: HasNonTrivialDestruction;
  var y: AlsoHasNonTrivialDestruction;
}

// --- nontrivial_member.carbon
library "[[@TEST_NAME]]";

import library "types";

base class Base {
  var x: HasNonTrivialDestruction;
  var y: AlsoHasNonTrivialDestruction;
}

alias Partial = partial Base;
fn MakePartial() -> Partial;

fn Test() {
  //@dump-sem-ir-begin
  Partial as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Partial as Core.Destroy;

  //@dump-sem-ir-begin
  MakePartial();
  //@dump-sem-ir-end
}

// --- nontrivial_impls_destroy.carbon
library "[[@TEST_NAME]]";

base class Base {
  impl as Core.DestroyImpl {
    fn Op(unused self) {}
  }
}

alias Partial = partial Base;
fn MakePartial() -> Partial;

fn Test() {
  //@dump-sem-ir-begin
  Partial as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Partial as Core.Destroy;

  //@dump-sem-ir-begin
  MakePartial();
  //@dump-sem-ir-end
}


// --- nontrivial_abstract.carbon
library "[[@TEST_NAME]]";

import library "types";

alias Partial = partial Abstract;
fn MakePartial() -> Partial;

fn Test() {
  //@dump-sem-ir-begin
  Partial as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Partial as Core.Destroy;

  //@dump-sem-ir-begin
  MakePartial();
  //@dump-sem-ir-end
}

// --- todo_fail_virtual_call.carbon
library "[[@TEST_NAME]]";

// TODO: Reject the call: `DestroyImpl.Op` should have a `ref self: partial Self`,
// and a `partial` object has no virtual functions (docs/design/classes.md,
// "Partial class type"). For now, the call stops the program that destroys a
// `partial Shape`, because the vtable pointer of the object is null.

base class Shape {
  // CHECK:STDERR:        ╭─┤ todo_fail_virtual_call.carbon:[[@LINE+6]]:19
  // CHECK:STDERR: ->     │   virtual fn Draw(self) {}
  // CHECK:STDERR:        ·                   ━━┳━
  // CHECK:STDERR:        ·                     ┗━━┫ warning: binding `self` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn Draw(self) {}
  impl as Core.DestroyImpl {
    fn Op(ref self) { self.Draw(); }
  }
}

fn MakePartial() -> partial Shape;

fn Test() {
  MakePartial();
}

// --- nontrivial_derived.carbon
library "[[@TEST_NAME]]";

import library "types";

base class Base {
  var x: HasNonTrivialDestruction;
}

base class Derived {
  extend base: Base;
  var y: AlsoHasNonTrivialDestruction;
}

alias Partial = partial Derived;
fn MakePartial() -> Partial;

fn Test() {
  //@dump-sem-ir-begin
  Partial as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Partial as Core.Destroy;

  //@dump-sem-ir-begin
  MakePartial();
  //@dump-sem-ir-end
}


// --- partial_holder.carbon
package Core library "[[@TEST_NAME]]";

import library "prelude/parts/destroy";

// `Core` can apply `partial` to a type parameter, so a specific can give it any
// type.
class PartialHolder(T: Destroy) {
  var x: partial T;
}

// --- partial_of_other_types.carbon
library "[[@TEST_NAME]]";

import Core library "partial_holder";
import library "types";

base class C {
  var x: HasNonTrivialDestruction;
}

fn MakeConst() -> Core.PartialHolder(const C);
fn MakeTuple() -> Core.PartialHolder((C, {.a: C}));

fn Test() {
  //@dump-sem-ir-begin
  MakeConst();
  MakeTuple();
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- nontrivial_member.carbon = $nontrivial_member
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Base.elem.9b3: type = unbound_element_type %Base, %HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %AlsoHasNonTrivialDestruction: type = class_type @AlsoHasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %Base.elem.586: type = unbound_element_type %Base, %AlsoHasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %.edf: type = partial_type %Base [concrete]
// CHECK:STDOUT:   %MakePartial.type: type = fn_type @MakePartial [concrete]
// CHECK:STDOUT:   %MakePartial: %MakePartial.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_11.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.1: %SubobjectDestroy.WithSelf.Op.type.2cb159.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.e92: %DestroyImpl.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.type.153: type = fn_type @.as.DestroyImpl.impl.Op.2, @.as.DestroyImpl.impl.135(%T.e92) [symbolic]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.e7f: %.as.DestroyImpl.impl.Op.type.153 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.717 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_11.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.fd6: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.67f [concrete]
// CHECK:STDOUT:   %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op: %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_11.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.5ff: %Destroy.type = facet_value %AlsoHasNonTrivialDestruction, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.fd6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.1, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.872: %SubobjectDestroy.type = facet_value %.edf, (%custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc18 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.21b: %SubobjectDestroy.type = facet_value %Base, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.3d5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.21b) [concrete]
// CHECK:STDOUT:   %DestroyImpl.facet.96e: %DestroyImpl.type = facet_value %Base, (%DestroyImpl.impl_witness.3d5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.486: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.32b, @.as.DestroyImpl.impl.135(%DestroyImpl.facet.96e) [concrete]
// CHECK:STDOUT:   %Destroy.facet.9f4: %Destroy.type = facet_value %.edf, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.486) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.ee9: @.as.DestroyImpl.impl.135.%.as.DestroyImpl.impl.Op.type (%.as.DestroyImpl.impl.Op.type.153) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @.as.DestroyImpl.impl.135.%.as.DestroyImpl.impl.Op (constants.%.as.DestroyImpl.impl.Op.e7f)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.32b = impl_witness_table (%Core.import_ref.ee9), @.as.DestroyImpl.impl.135 [concrete]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc8_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.ae8: %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc14_24, loaded [concrete = constants.%AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.67f = impl_witness_table (%Main.import_ref.ae8), @AlsoHasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Partial.ref.loc15: type = name_ref Partial, file.%Partial [concrete = constants.%.edf]
// CHECK:STDOUT:   %Core.ref.loc15: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Partial.ref.loc15, (constants.%custom_witness.d60edf.3) [concrete = constants.%SubobjectDestroy.facet.872]
// CHECK:STDOUT:   %.loc15: %SubobjectDestroy.type = converted %Partial.ref.loc15, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.872]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakePartial.ref: %MakePartial.type = name_ref MakePartial, file.%MakePartial.decl [concrete = constants.%MakePartial]
// CHECK:STDOUT:   %.loc21_15.1: ref %.edf = temporary_storage
// CHECK:STDOUT:   %MakePartial.call: init %.edf to %.loc21_15.1 = call %MakePartial.ref()
// CHECK:STDOUT:   %.loc21_15.2: ref %.edf = temporary %.loc21_15.1, %MakePartial.call
// CHECK:STDOUT:   %Destroy.facet.loc21_15.1: %Destroy.type = facet_value constants.%.edf, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.486) [concrete = constants.%Destroy.facet.9f4]
// CHECK:STDOUT:   %.loc21_15.3: %Destroy.type = converted constants.%.edf, %Destroy.facet.loc21_15.1 [concrete = constants.%Destroy.facet.9f4]
// CHECK:STDOUT:   %Destroy.facet.loc21_15.2: %Destroy.type = facet_value constants.%.edf, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.486) [concrete = constants.%Destroy.facet.9f4]
// CHECK:STDOUT:   %.loc21_15.4: %Destroy.type = converted constants.%.edf, %Destroy.facet.loc21_15.2 [concrete = constants.%Destroy.facet.9f4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc21_15.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_11.1(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_11.2(%self.param: ref %AlsoHasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_11.3(%self.param: ref %.edf) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc15_11.1: ref %Base = as_compatible %self.param
// CHECK:STDOUT:   %y.ref: %Base.elem.586 = name_ref y, @Base.%field_decl.loc7 [concrete = @Base.%field_decl.loc7]
// CHECK:STDOUT:   %.loc15_11.2: ref %AlsoHasNonTrivialDestruction = class_element_access %.loc15_11.1, element1
// CHECK:STDOUT:   %Destroy.facet.loc15_11.1: %Destroy.type = facet_value constants.%AlsoHasNonTrivialDestruction, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.fd6) [concrete = constants.%Destroy.facet.5ff]
// CHECK:STDOUT:   %.loc15_11.3: %Destroy.type = converted constants.%AlsoHasNonTrivialDestruction, %Destroy.facet.loc15_11.1 [concrete = constants.%Destroy.facet.5ff]
// CHECK:STDOUT:   %Destroy.facet.loc15_11.2: %Destroy.type = facet_value constants.%AlsoHasNonTrivialDestruction, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.fd6) [concrete = constants.%Destroy.facet.5ff]
// CHECK:STDOUT:   %.loc15_11.4: %Destroy.type = converted constants.%AlsoHasNonTrivialDestruction, %Destroy.facet.loc15_11.2 [concrete = constants.%Destroy.facet.5ff]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc15_11.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc15_11.2)
// CHECK:STDOUT:   %x.ref: %Base.elem.9b3 = name_ref x, @Base.%field_decl.loc6 [concrete = @Base.%field_decl.loc6]
// CHECK:STDOUT:   %.loc15_11.5: ref %HasNonTrivialDestruction = class_element_access %.loc15_11.1, element0
// CHECK:STDOUT:   %Destroy.facet.loc15_11.3: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.1, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc15_11.6: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc15_11.3 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %Destroy.facet.loc15_11.4: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.1, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc15_11.7: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc15_11.4 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc15_11.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc15_11.5)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_impls_destroy.carbon = $nontrivial_impls_destroy
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.aed: <witness> = impl_witness @Base.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %DestroyImpl.facet.cfc: %DestroyImpl.type = facet_value %Base, (%DestroyImpl.impl_witness.aed) [concrete]
// CHECK:STDOUT:   %.edf: type = partial_type %Base [concrete]
// CHECK:STDOUT:   %MakePartial.type: type = fn_type @MakePartial [concrete]
// CHECK:STDOUT:   %MakePartial: %MakePartial.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.1: %SubobjectDestroy.WithSelf.Op.type.2cb159.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.872: %SubobjectDestroy.type = facet_value %.edf, (%custom_witness.d60edf.1) [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.e92: %DestroyImpl.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.type.153: type = fn_type @.as.DestroyImpl.impl.Op.2, @.as.DestroyImpl.impl.135(%T.e92) [symbolic]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.e7f: %.as.DestroyImpl.impl.Op.type.153 = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.5be: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.32b, @.as.DestroyImpl.impl.135(%DestroyImpl.facet.cfc) [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %.edf, (%DestroyImpl.impl_witness.5be, %custom_witness.d60edf.1) [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.import_ref.ee9: @.as.DestroyImpl.impl.135.%.as.DestroyImpl.impl.Op.type (%.as.DestroyImpl.impl.Op.type.153) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @.as.DestroyImpl.impl.135.%.as.DestroyImpl.impl.Op (constants.%.as.DestroyImpl.impl.Op.e7f)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.32b = impl_witness_table (%Core.import_ref.ee9), @.as.DestroyImpl.impl.135 [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Partial.ref.loc14: type = name_ref Partial, file.%Partial [concrete = constants.%.edf]
// CHECK:STDOUT:   %Core.ref.loc14: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Partial.ref.loc14, (constants.%custom_witness.d60edf.1) [concrete = constants.%SubobjectDestroy.facet.872]
// CHECK:STDOUT:   %.loc14: %SubobjectDestroy.type = converted %Partial.ref.loc14, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.872]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakePartial.ref: %MakePartial.type = name_ref MakePartial, file.%MakePartial.decl [concrete = constants.%MakePartial]
// CHECK:STDOUT:   %.loc20_15.1: ref %.edf = temporary_storage
// CHECK:STDOUT:   %MakePartial.call: init %.edf to %.loc20_15.1 = call %MakePartial.ref()
// CHECK:STDOUT:   %.loc20_15.2: ref %.edf = temporary %.loc20_15.1, %MakePartial.call
// CHECK:STDOUT:   %Destroy.facet.loc20_15.1: %Destroy.type = facet_value constants.%.edf, (constants.%DestroyImpl.impl_witness.5be, constants.%custom_witness.d60edf.1) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc20_15.3: %Destroy.type = converted constants.%.edf, %Destroy.facet.loc20_15.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc20_15.2: %Destroy.type = facet_value constants.%.edf, (constants.%DestroyImpl.impl_witness.5be, constants.%custom_witness.d60edf.1) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc20_15.4: %Destroy.type = converted constants.%.edf, %Destroy.facet.loc20_15.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc20_15.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14(%self.param: ref %.edf) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_abstract.carbon = $nontrivial_abstract
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Abstract: type = class_type @Abstract [concrete]
// CHECK:STDOUT:   %AlsoHasNonTrivialDestruction: type = class_type @AlsoHasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %.79f: type = partial_type %Abstract [concrete]
// CHECK:STDOUT:   %MakePartial.type: type = fn_type @MakePartial [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %MakePartial: %MakePartial.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_11.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.1: %SubobjectDestroy.WithSelf.Op.type.2cb159.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.717 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_11.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.fd6: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.67f [concrete]
// CHECK:STDOUT:   %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op: %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_11.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %Abstract.elem.21f: type = unbound_element_type %Abstract, %AlsoHasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.5ff: %Destroy.type = facet_value %AlsoHasNonTrivialDestruction, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.fd6) [concrete]
// CHECK:STDOUT:   %Abstract.elem.da6: type = unbound_element_type %Abstract, %HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.1, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.471: %SubobjectDestroy.type = facet_value %.79f, (%custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.fd2: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.471) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e96: %Destroy.type = facet_value %.79f, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.fd2) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Main.import_ref.a45: %Abstract.elem.da6 = import_ref Main//types, loc19_8, loaded [concrete = %field_decl.443]
// CHECK:STDOUT:   %Main.import_ref.e59: %Abstract.elem.21f = import_ref Main//types, loc20_8, loaded [concrete = %field_decl.44d]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc8_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.ae8: %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc14_24, loaded [concrete = constants.%AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.67f = impl_witness_table (%Main.import_ref.ae8), @AlsoHasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.eb6 = import_ref Main//types, loc20_10, unloaded
// CHECK:STDOUT:   %field_decl.44d: %Abstract.elem.21f = field_decl y, element1, %Main.import_ref.eb6 [concrete] in {}
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Main.import_ref.63f = import_ref Main//types, loc19_10, unloaded
// CHECK:STDOUT:   %field_decl.443: %Abstract.elem.da6 = field_decl x, element0, %Main.import_ref.63f [concrete] in {}
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Partial.ref.loc10: type = name_ref Partial, file.%Partial [concrete = constants.%.79f]
// CHECK:STDOUT:   %Core.ref.loc10: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Partial.ref.loc10, (constants.%custom_witness.d60edf.3) [concrete = constants.%SubobjectDestroy.facet.471]
// CHECK:STDOUT:   %.loc10: %SubobjectDestroy.type = converted %Partial.ref.loc10, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.471]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakePartial.ref: %MakePartial.type = name_ref MakePartial, file.%MakePartial.decl [concrete = constants.%MakePartial]
// CHECK:STDOUT:   %.loc16_15.1: ref %.79f = temporary_storage
// CHECK:STDOUT:   %MakePartial.call: init %.79f to %.loc16_15.1 = call %MakePartial.ref()
// CHECK:STDOUT:   %.loc16_15.2: ref %.79f = temporary %.loc16_15.1, %MakePartial.call
// CHECK:STDOUT:   %Destroy.facet.loc16_15.1: %Destroy.type = facet_value constants.%.79f, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.fd2) [concrete = constants.%Destroy.facet.e96]
// CHECK:STDOUT:   %.loc16_15.3: %Destroy.type = converted constants.%.79f, %Destroy.facet.loc16_15.1 [concrete = constants.%Destroy.facet.e96]
// CHECK:STDOUT:   %Destroy.facet.loc16_15.2: %Destroy.type = facet_value constants.%.79f, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.fd2) [concrete = constants.%Destroy.facet.e96]
// CHECK:STDOUT:   %.loc16_15.4: %Destroy.type = converted constants.%.79f, %Destroy.facet.loc16_15.2 [concrete = constants.%Destroy.facet.e96]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc16_15.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_11.1(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_11.2(%self.param: ref %AlsoHasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_11.3(%self.param: ref %.79f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc10_11.1: ref %Abstract = as_compatible %self.param
// CHECK:STDOUT:   %y.ref: %Abstract.elem.21f = name_ref y, imports.%Main.import_ref.e59 [concrete = imports.%field_decl.44d]
// CHECK:STDOUT:   %.loc10_11.2: ref %AlsoHasNonTrivialDestruction = class_element_access %.loc10_11.1, element1
// CHECK:STDOUT:   %Destroy.facet.loc10_11.1: %Destroy.type = facet_value constants.%AlsoHasNonTrivialDestruction, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.fd6) [concrete = constants.%Destroy.facet.5ff]
// CHECK:STDOUT:   %.loc10_11.3: %Destroy.type = converted constants.%AlsoHasNonTrivialDestruction, %Destroy.facet.loc10_11.1 [concrete = constants.%Destroy.facet.5ff]
// CHECK:STDOUT:   %Destroy.facet.loc10_11.2: %Destroy.type = facet_value constants.%AlsoHasNonTrivialDestruction, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.fd6) [concrete = constants.%Destroy.facet.5ff]
// CHECK:STDOUT:   %.loc10_11.4: %Destroy.type = converted constants.%AlsoHasNonTrivialDestruction, %Destroy.facet.loc10_11.2 [concrete = constants.%Destroy.facet.5ff]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc10_11.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc10_11.2)
// CHECK:STDOUT:   %x.ref: %Abstract.elem.da6 = name_ref x, imports.%Main.import_ref.a45 [concrete = imports.%field_decl.443]
// CHECK:STDOUT:   %.loc10_11.5: ref %HasNonTrivialDestruction = class_element_access %.loc10_11.1, element0
// CHECK:STDOUT:   %Destroy.facet.loc10_11.3: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.1, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc10_11.6: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc10_11.3 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %Destroy.facet.loc10_11.4: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.1, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc10_11.7: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc10_11.4 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc10_11.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc10_11.5)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_derived.carbon = $nontrivial_derived
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Base.elem: type = unbound_element_type %Base, %HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %Derived.elem.93c: type = unbound_element_type %Derived, %Base [concrete]
// CHECK:STDOUT:   %AlsoHasNonTrivialDestruction: type = class_type @AlsoHasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %Derived.elem.f02: type = unbound_element_type %Derived, %AlsoHasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %.546: type = partial_type %Derived [concrete]
// CHECK:STDOUT:   %MakePartial.type: type = fn_type @MakePartial [concrete]
// CHECK:STDOUT:   %MakePartial: %MakePartial.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_11.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.1: %SubobjectDestroy.WithSelf.Op.type.2cb159.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.e92: %DestroyImpl.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.type.153: type = fn_type @.as.DestroyImpl.impl.Op.2, @.as.DestroyImpl.impl.135(%T.e92) [symbolic]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.e7f: %.as.DestroyImpl.impl.Op.type.153 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.717 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_11.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.1, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.21b: %SubobjectDestroy.type = facet_value %Base, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_11.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.fd6: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.67f [concrete]
// CHECK:STDOUT:   %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op: %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_11.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.5ff: %Destroy.type = facet_value %AlsoHasNonTrivialDestruction, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.fd6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.3d5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.21b) [concrete]
// CHECK:STDOUT:   %Destroy.facet.a59: %Destroy.type = facet_value %Base, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.3d5) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.2c6: %SubobjectDestroy.type = facet_value %.546, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.5: %SubobjectDestroy.WithSelf.Op.type.2cb159.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d9e: %SubobjectDestroy.type = facet_value %Derived, (%custom_witness.d60edf.5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b5c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d9e) [concrete]
// CHECK:STDOUT:   %DestroyImpl.facet.91a: %DestroyImpl.type = facet_value %Derived, (%DestroyImpl.impl_witness.b5c) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.a5a: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.32b, @.as.DestroyImpl.impl.135(%DestroyImpl.facet.91a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.bef: %Destroy.type = facet_value %.546, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.a5a) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.ee9: @.as.DestroyImpl.impl.135.%.as.DestroyImpl.impl.Op.type (%.as.DestroyImpl.impl.Op.type.153) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @.as.DestroyImpl.impl.135.%.as.DestroyImpl.impl.Op (constants.%.as.DestroyImpl.impl.Op.e7f)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.32b = impl_witness_table (%Core.import_ref.ee9), @.as.DestroyImpl.impl.135 [concrete]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc8_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Main.import_ref.ae8: %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc14_24, loaded [concrete = constants.%AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.67f = impl_witness_table (%Main.import_ref.ae8), @AlsoHasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Partial.ref.loc19: type = name_ref Partial, file.%Partial [concrete = constants.%.546]
// CHECK:STDOUT:   %Core.ref.loc19: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Partial.ref.loc19, (constants.%custom_witness.d60edf.4) [concrete = constants.%SubobjectDestroy.facet.2c6]
// CHECK:STDOUT:   %.loc19: %SubobjectDestroy.type = converted %Partial.ref.loc19, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.2c6]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakePartial.ref: %MakePartial.type = name_ref MakePartial, file.%MakePartial.decl [concrete = constants.%MakePartial]
// CHECK:STDOUT:   %.loc25_15.1: ref %.546 = temporary_storage
// CHECK:STDOUT:   %MakePartial.call: init %.546 to %.loc25_15.1 = call %MakePartial.ref()
// CHECK:STDOUT:   %.loc25_15.2: ref %.546 = temporary %.loc25_15.1, %MakePartial.call
// CHECK:STDOUT:   %Destroy.facet.loc25_15.1: %Destroy.type = facet_value constants.%.546, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.a5a) [concrete = constants.%Destroy.facet.bef]
// CHECK:STDOUT:   %.loc25_15.3: %Destroy.type = converted constants.%.546, %Destroy.facet.loc25_15.1 [concrete = constants.%Destroy.facet.bef]
// CHECK:STDOUT:   %Destroy.facet.loc25_15.2: %Destroy.type = facet_value constants.%.546, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.a5a) [concrete = constants.%Destroy.facet.bef]
// CHECK:STDOUT:   %.loc25_15.4: %Destroy.type = converted constants.%.546, %Destroy.facet.loc25_15.2 [concrete = constants.%Destroy.facet.bef]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc25_15.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_11.1(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_11.2(%self.param: ref %Base) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref: %Base.elem = name_ref x, @Base.%field_decl [concrete = @Base.%field_decl]
// CHECK:STDOUT:   %.loc19_11.1: ref %HasNonTrivialDestruction = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc19_11.1: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.1, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc19_11.2: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc19_11.1 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %Destroy.facet.loc19_11.2: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.1, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc19_11.3: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc19_11.2 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc19_11.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_11.3(%self.param: ref %AlsoHasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_11.4(%self.param: ref %.546) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc19_11.1: ref %Derived = as_compatible %self.param
// CHECK:STDOUT:   %y.ref: %Derived.elem.f02 = name_ref y, @Derived.%field_decl [concrete = @Derived.%field_decl]
// CHECK:STDOUT:   %.loc19_11.2: ref %AlsoHasNonTrivialDestruction = class_element_access %.loc19_11.1, element1
// CHECK:STDOUT:   %Destroy.facet.loc19_11.1: %Destroy.type = facet_value constants.%AlsoHasNonTrivialDestruction, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.fd6) [concrete = constants.%Destroy.facet.5ff]
// CHECK:STDOUT:   %.loc19_11.3: %Destroy.type = converted constants.%AlsoHasNonTrivialDestruction, %Destroy.facet.loc19_11.1 [concrete = constants.%Destroy.facet.5ff]
// CHECK:STDOUT:   %Destroy.facet.loc19_11.2: %Destroy.type = facet_value constants.%AlsoHasNonTrivialDestruction, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.fd6) [concrete = constants.%Destroy.facet.5ff]
// CHECK:STDOUT:   %.loc19_11.4: %Destroy.type = converted constants.%AlsoHasNonTrivialDestruction, %Destroy.facet.loc19_11.2 [concrete = constants.%Destroy.facet.5ff]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_11.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc19_11.2)
// CHECK:STDOUT:   %base.ref: %Derived.elem.93c = name_ref base, @Derived.%.loc10 [concrete = @Derived.%.loc10]
// CHECK:STDOUT:   %.loc19_11.5: ref %Base = class_element_access %.loc19_11.1, element0
// CHECK:STDOUT:   %Destroy.facet.loc19_11.3: %Destroy.type = facet_value constants.%Base, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.3d5) [concrete = constants.%Destroy.facet.a59]
// CHECK:STDOUT:   %.loc19_11.6: %Destroy.type = converted constants.%Base, %Destroy.facet.loc19_11.3 [concrete = constants.%Destroy.facet.a59]
// CHECK:STDOUT:   %Destroy.facet.loc19_11.4: %Destroy.type = facet_value constants.%Base, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.3d5) [concrete = constants.%Destroy.facet.a59]
// CHECK:STDOUT:   %.loc19_11.7: %Destroy.type = converted constants.%Base, %Destroy.facet.loc19_11.4 [concrete = constants.%Destroy.facet.a59]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_11.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc19_11.5)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- partial_of_other_types.carbon = $partial_of_other_types
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %C.elem: type = unbound_element_type %C, %HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.92f: type = facet_access_type %T.6c2 [symbolic]
// CHECK:STDOUT:   %.01d: type = partial_type %T.as_type.92f [symbolic]
// CHECK:STDOUT:   %PartialHolder.0fa: type = class_type @PartialHolder, @PartialHolder(%T.6c2) [symbolic]
// CHECK:STDOUT:   %PartialHolder.elem.79a: type = unbound_element_type %PartialHolder.0fa, %.01d [symbolic]
// CHECK:STDOUT:   %const.13f: type = const_type %C [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_45.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.1: %SubobjectDestroy.WithSelf.Op.type.2cb159.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.type.bec: type = fn_type @const.as.DestroyImpl.impl.Op.2, @const.as.DestroyImpl.impl.734(%T.6c2) [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.f5d: %const.as.DestroyImpl.impl.Op.type.bec = struct_value () [symbolic]
// CHECK:STDOUT:   %T.e92: %DestroyImpl.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.type.153: type = fn_type @.as.DestroyImpl.impl.Op.2, @.as.DestroyImpl.impl.135(%T.e92) [symbolic]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.e7f: %.as.DestroyImpl.impl.Op.type.153 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.717 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_45.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.1, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4e9: %SubobjectDestroy.type = facet_value %C, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_45.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d14: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.4e9) [concrete]
// CHECK:STDOUT:   %Destroy.facet.fd5: %Destroy.type = facet_value %C, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.d14) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f2c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.ce3, @const.as.DestroyImpl.impl.734(%Destroy.facet.fd5) [concrete]
// CHECK:STDOUT:   %Destroy.facet.a50: %Destroy.type = facet_value %const.13f, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.f2c) [concrete]
// CHECK:STDOUT:   %PartialHolder.e5a: type = class_type @PartialHolder, @PartialHolder(%Destroy.facet.a50) [concrete]
// CHECK:STDOUT:   %MakeConst.type: type = fn_type @MakeConst [concrete]
// CHECK:STDOUT:   %MakeConst: %MakeConst.type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.a.e35: type = struct_type {.a: %C} [concrete]
// CHECK:STDOUT:   %tuple.type.6b3: type = tuple_type (%C, %struct_type.a.e35) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc11_50.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.586: %SubobjectDestroy.type = facet_value %struct_type.a.e35, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc11_50.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.5: %SubobjectDestroy.WithSelf.Op.type.2cb159.5 = struct_value () [concrete]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.75f: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.586) [concrete]
// CHECK:STDOUT:   %Destroy.facet.368: %Destroy.type = facet_value %struct_type.a.e35, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.75f) [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.2d7: %SubobjectDestroy.type = facet_value %tuple.type.6b3, (%custom_witness.d60edf.5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.582: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.2d7) [concrete]
// CHECK:STDOUT:   %Destroy.facet.411: %Destroy.type = facet_value %tuple.type.6b3, (%custom_witness.d60edf.5, %DestroyImpl.impl_witness.582) [concrete]
// CHECK:STDOUT:   %PartialHolder.5a6: type = class_type @PartialHolder, @PartialHolder(%Destroy.facet.411) [concrete]
// CHECK:STDOUT:   %MakeTuple.type: type = fn_type @MakeTuple [concrete]
// CHECK:STDOUT:   %MakeTuple: %MakeTuple.type = struct_value () [concrete]
// CHECK:STDOUT:   %.331: type = partial_type %C [concrete]
// CHECK:STDOUT:   %const.df0: type = const_type %.331 [concrete]
// CHECK:STDOUT:   %PartialHolder.elem.194: type = unbound_element_type %PartialHolder.e5a, %const.df0 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_13.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.6: %SubobjectDestroy.WithSelf.Op.type.2cb159.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_13.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_13.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %DestroyImpl.facet.898: %DestroyImpl.type = facet_value %C, (%DestroyImpl.impl_witness.d14) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.8d9: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.32b, @.as.DestroyImpl.impl.135(%DestroyImpl.facet.898) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7e2: %Destroy.type = facet_value %.331, (%custom_witness.d60edf.6, %DestroyImpl.impl_witness.8d9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.faf: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.ce3, @const.as.DestroyImpl.impl.734(%Destroy.facet.7e2) [concrete]
// CHECK:STDOUT:   %Destroy.facet.b57: %Destroy.type = facet_value %const.df0, (%custom_witness.d60edf.7, %DestroyImpl.impl_witness.faf) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4ea: %SubobjectDestroy.type = facet_value %PartialHolder.e5a, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.bff: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.4ea) [concrete]
// CHECK:STDOUT:   %Destroy.facet.577: %Destroy.type = facet_value %PartialHolder.e5a, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.bff) [concrete]
// CHECK:STDOUT:   %.b44: type = partial_type %tuple.type.6b3 [concrete]
// CHECK:STDOUT:   %PartialHolder.elem.7c8: type = unbound_element_type %PartialHolder.5a6, %.b44 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_13.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.10: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_13.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.10: %SubobjectDestroy.WithSelf.Op.type.2cb159.10 = struct_value () [concrete]
// CHECK:STDOUT:   %DestroyImpl.facet.93c: %DestroyImpl.type = facet_value %tuple.type.6b3, (%DestroyImpl.impl_witness.582) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.0e6: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.32b, @.as.DestroyImpl.impl.135(%DestroyImpl.facet.93c) [concrete]
// CHECK:STDOUT:   %Destroy.facet.65a: %Destroy.type = facet_value %.b44, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.0e6) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.c2d: %SubobjectDestroy.type = facet_value %PartialHolder.5a6, (%custom_witness.d60edf.10) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d46: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.c2d) [concrete]
// CHECK:STDOUT:   %Destroy.facet.013: %Destroy.type = facet_value %PartialHolder.5a6, (%custom_witness.d60edf.10, %DestroyImpl.impl_witness.d46) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.3d0: @PartialHolder.%PartialHolder.elem (%PartialHolder.elem.79a) = import_ref Core//partial_holder, loc{{\d+_\d+}}, loaded [concrete = %field_decl]
// CHECK:STDOUT:   %Core.import_ref.09c: @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op.type (%const.as.DestroyImpl.impl.Op.type.bec) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op (constants.%const.as.DestroyImpl.impl.Op.f5d)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.ce3 = impl_witness_table (%Core.import_ref.09c), @const.as.DestroyImpl.impl.734 [concrete]
// CHECK:STDOUT:   %Core.import_ref.ee9: @.as.DestroyImpl.impl.135.%.as.DestroyImpl.impl.Op.type (%.as.DestroyImpl.impl.Op.type.153) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @.as.DestroyImpl.impl.135.%.as.DestroyImpl.impl.Op (constants.%.as.DestroyImpl.impl.Op.e7f)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.32b = impl_witness_table (%Core.import_ref.ee9), @.as.DestroyImpl.impl.135 [concrete]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc8_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.b4c = import_ref Core//partial_holder, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %field_decl: @PartialHolder.%PartialHolder.elem (%PartialHolder.elem.79a) = field_decl x, element0, %Core.import_ref.b4c [concrete] in {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %MakeConst.ref: %MakeConst.type = name_ref MakeConst, file.%MakeConst.decl [concrete = constants.%MakeConst]
// CHECK:STDOUT:   %.loc15_13.1: ref %PartialHolder.e5a = temporary_storage
// CHECK:STDOUT:   %MakeConst.call: init %PartialHolder.e5a to %.loc15_13.1 = call %MakeConst.ref()
// CHECK:STDOUT:   %.loc15_13.2: ref %PartialHolder.e5a = temporary %.loc15_13.1, %MakeConst.call
// CHECK:STDOUT:   %Destroy.facet.loc15_13.1: %Destroy.type = facet_value constants.%PartialHolder.e5a, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.bff) [concrete = constants.%Destroy.facet.577]
// CHECK:STDOUT:   %.loc15_13.3: %Destroy.type = converted constants.%PartialHolder.e5a, %Destroy.facet.loc15_13.1 [concrete = constants.%Destroy.facet.577]
// CHECK:STDOUT:   %Destroy.facet.loc15_13.2: %Destroy.type = facet_value constants.%PartialHolder.e5a, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.bff) [concrete = constants.%Destroy.facet.577]
// CHECK:STDOUT:   %.loc15_13.4: %Destroy.type = converted constants.%PartialHolder.e5a, %Destroy.facet.loc15_13.2 [concrete = constants.%Destroy.facet.577]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc15: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc15_13.2)
// CHECK:STDOUT:   %MakeTuple.ref: %MakeTuple.type = name_ref MakeTuple, file.%MakeTuple.decl [concrete = constants.%MakeTuple]
// CHECK:STDOUT:   %.loc16_13.1: ref %PartialHolder.5a6 = temporary_storage
// CHECK:STDOUT:   %MakeTuple.call: init %PartialHolder.5a6 to %.loc16_13.1 = call %MakeTuple.ref()
// CHECK:STDOUT:   %.loc16_13.2: ref %PartialHolder.5a6 = temporary %.loc16_13.1, %MakeTuple.call
// CHECK:STDOUT:   %Destroy.facet.loc16_13.1: %Destroy.type = facet_value constants.%PartialHolder.5a6, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.d46) [concrete = constants.%Destroy.facet.013]
// CHECK:STDOUT:   %.loc16_13.3: %Destroy.type = converted constants.%PartialHolder.5a6, %Destroy.facet.loc16_13.1 [concrete = constants.%Destroy.facet.013]
// CHECK:STDOUT:   %Destroy.facet.loc16_13.2: %Destroy.type = facet_value constants.%PartialHolder.5a6, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.d46) [concrete = constants.%Destroy.facet.013]
// CHECK:STDOUT:   %.loc16_13.4: %Destroy.type = converted constants.%PartialHolder.5a6, %Destroy.facet.loc16_13.2 [concrete = constants.%Destroy.facet.013]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc16_13.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_13.1(%self.param: ref %.331) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc15_13.1: ref %C = as_compatible %self.param
// CHECK:STDOUT:   %x.ref: %C.elem = name_ref x, @C.%field_decl [concrete = @C.%field_decl]
// CHECK:STDOUT:   %.loc15_13.2: ref %HasNonTrivialDestruction = class_element_access %.loc15_13.1, element0
// CHECK:STDOUT:   %Destroy.facet.loc15_13.1: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.1, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc15_13.3: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc15_13.1 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %Destroy.facet.loc15_13.2: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.1, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc15_13.4: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc15_13.2 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc15_13.2)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_13.2(%self.param: ref %const.df0) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc15_13.1: ref %C = as_compatible %self.param
// CHECK:STDOUT:   %x.ref: %C.elem = name_ref x, @C.%field_decl [concrete = @C.%field_decl]
// CHECK:STDOUT:   %.loc15_13.2: ref %HasNonTrivialDestruction = class_element_access %.loc15_13.1, element0
// CHECK:STDOUT:   %Destroy.facet.loc15_13.1: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.1, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc15_13.3: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc15_13.1 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %Destroy.facet.loc15_13.2: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.1, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc15_13.4: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc15_13.2 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc15_13.2)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_13.3(%self.param: ref %PartialHolder.e5a) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref: %PartialHolder.elem.194 = name_ref x, imports.%Core.import_ref.3d0 [concrete = imports.%field_decl]
// CHECK:STDOUT:   %.loc15_13.1: ref %const.df0 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc15_13.1: %Destroy.type = facet_value constants.%const.df0, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.faf) [concrete = constants.%Destroy.facet.b57]
// CHECK:STDOUT:   %.loc15_13.2: %Destroy.type = converted constants.%const.df0, %Destroy.facet.loc15_13.1 [concrete = constants.%Destroy.facet.b57]
// CHECK:STDOUT:   %Destroy.facet.loc15_13.2: %Destroy.type = facet_value constants.%const.df0, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.faf) [concrete = constants.%Destroy.facet.b57]
// CHECK:STDOUT:   %.loc15_13.3: %Destroy.type = converted constants.%const.df0, %Destroy.facet.loc15_13.2 [concrete = constants.%Destroy.facet.b57]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc15_13.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_13.1(%self.param: ref %.b44) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc16_13.1: ref %tuple.type.6b3 = as_compatible %self.param
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1]
// CHECK:STDOUT:   %tuple.elem1: ref %struct_type.a.e35 = tuple_access %.loc16_13.1, element1
// CHECK:STDOUT:   %Destroy.facet.loc16_13.1: %Destroy.type = facet_value constants.%struct_type.a.e35, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.75f) [concrete = constants.%Destroy.facet.368]
// CHECK:STDOUT:   %.loc16_13.2: %Destroy.type = converted constants.%struct_type.a.e35, %Destroy.facet.loc16_13.1 [concrete = constants.%Destroy.facet.368]
// CHECK:STDOUT:   %Destroy.facet.loc16_13.2: %Destroy.type = facet_value constants.%struct_type.a.e35, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.75f) [concrete = constants.%Destroy.facet.368]
// CHECK:STDOUT:   %.loc16_13.3: %Destroy.type = converted constants.%struct_type.a.e35, %Destroy.facet.loc16_13.2 [concrete = constants.%Destroy.facet.368]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_13.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%tuple.elem1)
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %tuple.elem0: ref %C = tuple_access %.loc16_13.1, element0
// CHECK:STDOUT:   %Destroy.facet.loc16_13.3: %Destroy.type = facet_value constants.%C, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.d14) [concrete = constants.%Destroy.facet.fd5]
// CHECK:STDOUT:   %.loc16_13.4: %Destroy.type = converted constants.%C, %Destroy.facet.loc16_13.3 [concrete = constants.%Destroy.facet.fd5]
// CHECK:STDOUT:   %Destroy.facet.loc16_13.4: %Destroy.type = facet_value constants.%C, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.d14) [concrete = constants.%Destroy.facet.fd5]
// CHECK:STDOUT:   %.loc16_13.5: %Destroy.type = converted constants.%C, %Destroy.facet.loc16_13.4 [concrete = constants.%Destroy.facet.fd5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc16_13.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_13.2(%self.param: ref %PartialHolder.5a6) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref: %PartialHolder.elem.7c8 = name_ref x, imports.%Core.import_ref.3d0 [concrete = imports.%field_decl]
// CHECK:STDOUT:   %.loc16_13.1: ref %.b44 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc16_13.1: %Destroy.type = facet_value constants.%.b44, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.0e6) [concrete = constants.%Destroy.facet.65a]
// CHECK:STDOUT:   %.loc16_13.2: %Destroy.type = converted constants.%.b44, %Destroy.facet.loc16_13.1 [concrete = constants.%Destroy.facet.65a]
// CHECK:STDOUT:   %Destroy.facet.loc16_13.2: %Destroy.type = facet_value constants.%.b44, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.0e6) [concrete = constants.%Destroy.facet.65a]
// CHECK:STDOUT:   %.loc16_13.3: %Destroy.type = converted constants.%.b44, %Destroy.facet.loc16_13.2 [concrete = constants.%Destroy.facet.65a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc16_13.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
