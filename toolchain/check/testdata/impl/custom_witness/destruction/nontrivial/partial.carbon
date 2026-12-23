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

// --- todo_fail_virtual_call_in_destructor.carbon
library "[[@TEST_NAME]]";

base class Base {
  virtual fn F(self);

  impl as Core.DestroyImpl {
    // TODO: `self` should be a `partial Self`, on which a virtual function can't
    // be called. The vtable pointer of an object of type `partial Base` is null.
    fn Op(ref self) { self.F(); }
  }
}

fn MakePartial() -> partial Base;

fn Test() {
  MakePartial();
}

// --- nontrivial_abstract_impls_destroy.carbon
library "[[@TEST_NAME]]";

// `Abstract` has a destructor, but no `SubobjectDestroy`.
abstract class Abstract {
  impl as Core.DestroyImpl {
    fn Op(unused self) {}
  }
}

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

// --- nontrivial_generic.carbon
library "[[@TEST_NAME]]";

import library "types";

base class Base {
  var x: HasNonTrivialDestruction;
}

fn DestroyGeneric[T: Core.Destroy](p: partial T*) {
  //@dump-sem-ir-begin
  Core.SelfDestruct(ref *p);
  //@dump-sem-ir-end
}

class Holder(T: type) {
  var x: partial T;
}

fn Test(p: Holder(Base)*, q: Holder((HasNonTrivialDestruction,))*,
        r: Holder({})*) {
  DestroyGeneric(&p->x);
  DestroyGeneric(&q->x);
  DestroyGeneric(&r->x);
}

// CHECK:STDOUT: --- nontrivial_member.carbon = $nontrivial_member
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Base.elem.9b3: type = unbound_element_type %Base, %HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %AlsoHasNonTrivialDestruction: type = class_type @AlsoHasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %Base.elem.586: type = unbound_element_type %Base, %AlsoHasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %struct_type.x.y.ea4: type = struct_type {.x: %HasNonTrivialDestruction, .y: %AlsoHasNonTrivialDestruction} [concrete]
// CHECK:STDOUT:   %.edf: type = partial_type %Base [concrete]
// CHECK:STDOUT:   %MakePartial.type: type = fn_type @MakePartial [concrete]
// CHECK:STDOUT:   %MakePartial: %MakePartial.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.c5d: %DestroyImpl.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.type.449: type = fn_type @.as.DestroyImpl.impl.Op.2, @.as.DestroyImpl.impl.6e4(%T.c5d) [symbolic]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.454: %.as.DestroyImpl.impl.Op.type.449 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_11.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.8d4: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.107 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_11.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.5ff: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.df7 [concrete]
// CHECK:STDOUT:   %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op: %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.7aa: %Destroy.type = facet_value %AlsoHasNonTrivialDestruction, (%custom_witness.b80ef6.3, %DestroyImpl.impl_witness.5ff) [concrete]
// CHECK:STDOUT:   %Destroy.facet.39f: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.b80ef6.2, %DestroyImpl.impl_witness.8d4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_11.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.5: %SubobjectDestroy.WithSelf.Op.type.6870fd.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.961: %SubobjectDestroy.type = facet_value %.edf, (%custom_witness.b80ef6.5) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc18 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.92f: %SubobjectDestroy.type = facet_value %Base, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.cb8: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.92f) [concrete]
// CHECK:STDOUT:   %DestroyImpl.facet.64d: %DestroyImpl.type = facet_value %Base, (%DestroyImpl.impl_witness.cb8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1a5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a36, @.as.DestroyImpl.impl.6e4(%DestroyImpl.facet.64d) [concrete]
// CHECK:STDOUT:   %Destroy.facet.bb4: %Destroy.type = facet_value %.edf, (%custom_witness.b80ef6.5, %DestroyImpl.impl_witness.1a5) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.bdb: @.as.DestroyImpl.impl.6e4.%.as.DestroyImpl.impl.Op.type (%.as.DestroyImpl.impl.Op.type.449) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @.as.DestroyImpl.impl.6e4.%.as.DestroyImpl.impl.Op (constants.%.as.DestroyImpl.impl.Op.454)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a36 = impl_witness_table (%Core.import_ref.bdb), @.as.DestroyImpl.impl.6e4 [concrete]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.546: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc8_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.107 = impl_witness_table (%Main.import_ref.546), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.307: %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc14_24, loaded [concrete = constants.%AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.df7 = impl_witness_table (%Main.import_ref.307), @AlsoHasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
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
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Partial.ref.loc15, (constants.%custom_witness.b80ef6.5) [concrete = constants.%SubobjectDestroy.facet.961]
// CHECK:STDOUT:   %.loc15: %SubobjectDestroy.type = converted %Partial.ref.loc15, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.961]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakePartial.ref: %MakePartial.type = name_ref MakePartial, file.%MakePartial.decl [concrete = constants.%MakePartial]
// CHECK:STDOUT:   %.loc21_15.1: ref %.edf = temporary_storage
// CHECK:STDOUT:   %MakePartial.call: init %.edf to %.loc21_15.1 = call %MakePartial.ref()
// CHECK:STDOUT:   %.loc21_15.2: ref %.edf = temporary %.loc21_15.1, %MakePartial.call
// CHECK:STDOUT:   %Destroy.facet.loc21_15.1: %Destroy.type = facet_value constants.%.edf, (constants.%custom_witness.b80ef6.5, constants.%DestroyImpl.impl_witness.1a5) [concrete = constants.%Destroy.facet.bb4]
// CHECK:STDOUT:   %.loc21_15.3: %Destroy.type = converted constants.%.edf, %Destroy.facet.loc21_15.1 [concrete = constants.%Destroy.facet.bb4]
// CHECK:STDOUT:   %Destroy.facet.loc21_15.2: %Destroy.type = facet_value constants.%.edf, (constants.%custom_witness.b80ef6.5, constants.%DestroyImpl.impl_witness.1a5) [concrete = constants.%Destroy.facet.bb4]
// CHECK:STDOUT:   %.loc21_15.4: %Destroy.type = converted constants.%.edf, %Destroy.facet.loc21_15.2 [concrete = constants.%Destroy.facet.bb4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc21_15.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_11.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_11.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_11.3(%self.param: ref %AlsoHasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_11.4(%self.param: ref %struct_type.x.y.ea4) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc15_11.1: ref %AlsoHasNonTrivialDestruction = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc15_11.1: %Destroy.type = facet_value constants.%AlsoHasNonTrivialDestruction, (constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.5ff) [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   %.loc15_11.2: %Destroy.type = converted constants.%AlsoHasNonTrivialDestruction, %Destroy.facet.loc15_11.1 [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   %Destroy.facet.loc15_11.2: %Destroy.type = facet_value constants.%AlsoHasNonTrivialDestruction, (constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.5ff) [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   %.loc15_11.3: %Destroy.type = converted constants.%AlsoHasNonTrivialDestruction, %Destroy.facet.loc15_11.2 [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc15_11.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc15_11.1)
// CHECK:STDOUT:   %.loc15_11.4: ref %HasNonTrivialDestruction = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc15_11.3: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.8d4) [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   %.loc15_11.5: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc15_11.3 [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   %Destroy.facet.loc15_11.4: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.8d4) [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   %.loc15_11.6: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc15_11.4 [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc15_11.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc15_11.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_11.5(%self.param: ref %.edf) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc15_11.1: ref %Base = as_compatible %self.param
// CHECK:STDOUT:   %y.ref: %Base.elem.586 = name_ref y, @Base.%field_decl.loc7 [concrete = @Base.%field_decl.loc7]
// CHECK:STDOUT:   %.loc15_11.2: ref %AlsoHasNonTrivialDestruction = class_element_access %.loc15_11.1, element1
// CHECK:STDOUT:   %Destroy.facet.loc15_11.1: %Destroy.type = facet_value constants.%AlsoHasNonTrivialDestruction, (constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.5ff) [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   %.loc15_11.3: %Destroy.type = converted constants.%AlsoHasNonTrivialDestruction, %Destroy.facet.loc15_11.1 [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   %Destroy.facet.loc15_11.2: %Destroy.type = facet_value constants.%AlsoHasNonTrivialDestruction, (constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.5ff) [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   %.loc15_11.4: %Destroy.type = converted constants.%AlsoHasNonTrivialDestruction, %Destroy.facet.loc15_11.2 [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc15_11.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc15_11.2)
// CHECK:STDOUT:   %x.ref: %Base.elem.9b3 = name_ref x, @Base.%field_decl.loc6 [concrete = @Base.%field_decl.loc6]
// CHECK:STDOUT:   %.loc15_11.5: ref %HasNonTrivialDestruction = class_element_access %.loc15_11.1, element0
// CHECK:STDOUT:   %Destroy.facet.loc15_11.3: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.8d4) [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   %.loc15_11.6: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc15_11.3 [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   %Destroy.facet.loc15_11.4: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.8d4) [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   %.loc15_11.7: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc15_11.4 [concrete = constants.%Destroy.facet.39f]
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.0b4: <witness> = impl_witness @Base.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %DestroyImpl.facet.d04: %DestroyImpl.type = facet_value %Base, (%DestroyImpl.impl_witness.0b4) [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %.edf: type = partial_type %Base [concrete]
// CHECK:STDOUT:   %MakePartial.type: type = fn_type @MakePartial [concrete]
// CHECK:STDOUT:   %MakePartial: %MakePartial.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.c5d: %DestroyImpl.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.type.449: type = fn_type @.as.DestroyImpl.impl.Op.2, @.as.DestroyImpl.impl.6e4(%T.c5d) [symbolic]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.454: %.as.DestroyImpl.impl.Op.type.449 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_11.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.961: %SubobjectDestroy.type = facet_value %.edf, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.8c6: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a36, @.as.DestroyImpl.impl.6e4(%DestroyImpl.facet.d04) [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %.edf, (%DestroyImpl.impl_witness.8c6, %custom_witness.b80ef6.2) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.bdb: @.as.DestroyImpl.impl.6e4.%.as.DestroyImpl.impl.Op.type (%.as.DestroyImpl.impl.Op.type.449) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @.as.DestroyImpl.impl.6e4.%.as.DestroyImpl.impl.Op (constants.%.as.DestroyImpl.impl.Op.454)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a36 = impl_witness_table (%Core.import_ref.bdb), @.as.DestroyImpl.impl.6e4 [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Partial.ref.loc14: type = name_ref Partial, file.%Partial [concrete = constants.%.edf]
// CHECK:STDOUT:   %Core.ref.loc14: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Partial.ref.loc14, (constants.%custom_witness.b80ef6.2) [concrete = constants.%SubobjectDestroy.facet.961]
// CHECK:STDOUT:   %.loc14: %SubobjectDestroy.type = converted %Partial.ref.loc14, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.961]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakePartial.ref: %MakePartial.type = name_ref MakePartial, file.%MakePartial.decl [concrete = constants.%MakePartial]
// CHECK:STDOUT:   %.loc20_15.1: ref %.edf = temporary_storage
// CHECK:STDOUT:   %MakePartial.call: init %.edf to %.loc20_15.1 = call %MakePartial.ref()
// CHECK:STDOUT:   %.loc20_15.2: ref %.edf = temporary %.loc20_15.1, %MakePartial.call
// CHECK:STDOUT:   %Destroy.facet.loc20_15.1: %Destroy.type = facet_value constants.%.edf, (constants.%DestroyImpl.impl_witness.8c6, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc20_15.3: %Destroy.type = converted constants.%.edf, %Destroy.facet.loc20_15.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc20_15.2: %Destroy.type = facet_value constants.%.edf, (constants.%DestroyImpl.impl_witness.8c6, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc20_15.4: %Destroy.type = converted constants.%.edf, %Destroy.facet.loc20_15.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc20_15.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_11.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_11.2(%self.param: ref %.edf) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_abstract_impls_destroy.carbon = $nontrivial_abstract_impls_destroy
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Abstract: type = class_type @Abstract [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.8b0: <witness> = impl_witness @Abstract.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %DestroyImpl.facet.46f: %DestroyImpl.type = facet_value %Abstract, (%DestroyImpl.impl_witness.8b0) [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %.79f: type = partial_type %Abstract [concrete]
// CHECK:STDOUT:   %MakePartial.type: type = fn_type @MakePartial [concrete]
// CHECK:STDOUT:   %MakePartial: %MakePartial.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.c5d: %DestroyImpl.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.type.449: type = fn_type @.as.DestroyImpl.impl.Op.2, @.as.DestroyImpl.impl.6e4(%T.c5d) [symbolic]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.454: %.as.DestroyImpl.impl.Op.type.449 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_11.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.3fe: %SubobjectDestroy.type = facet_value %.79f, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.944: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a36, @.as.DestroyImpl.impl.6e4(%DestroyImpl.facet.46f) [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %.79f, (%DestroyImpl.impl_witness.944, %custom_witness.b80ef6.2) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.bdb: @.as.DestroyImpl.impl.6e4.%.as.DestroyImpl.impl.Op.type (%.as.DestroyImpl.impl.Op.type.449) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @.as.DestroyImpl.impl.6e4.%.as.DestroyImpl.impl.Op (constants.%.as.DestroyImpl.impl.Op.454)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a36 = impl_witness_table (%Core.import_ref.bdb), @.as.DestroyImpl.impl.6e4 [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Partial.ref.loc15: type = name_ref Partial, file.%Partial [concrete = constants.%.79f]
// CHECK:STDOUT:   %Core.ref.loc15: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Partial.ref.loc15, (constants.%custom_witness.b80ef6.2) [concrete = constants.%SubobjectDestroy.facet.3fe]
// CHECK:STDOUT:   %.loc15: %SubobjectDestroy.type = converted %Partial.ref.loc15, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.3fe]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakePartial.ref: %MakePartial.type = name_ref MakePartial, file.%MakePartial.decl [concrete = constants.%MakePartial]
// CHECK:STDOUT:   %.loc21_15.1: ref %.79f = temporary_storage
// CHECK:STDOUT:   %MakePartial.call: init %.79f to %.loc21_15.1 = call %MakePartial.ref()
// CHECK:STDOUT:   %.loc21_15.2: ref %.79f = temporary %.loc21_15.1, %MakePartial.call
// CHECK:STDOUT:   %Destroy.facet.loc21_15.1: %Destroy.type = facet_value constants.%.79f, (constants.%DestroyImpl.impl_witness.944, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc21_15.3: %Destroy.type = converted constants.%.79f, %Destroy.facet.loc21_15.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc21_15.2: %Destroy.type = facet_value constants.%.79f, (constants.%DestroyImpl.impl_witness.944, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc21_15.4: %Destroy.type = converted constants.%.79f, %Destroy.facet.loc21_15.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc21_15.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_11.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_11.2(%self.param: ref %.79f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_abstract.carbon = $nontrivial_abstract
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Abstract: type = class_type @Abstract [concrete]
// CHECK:STDOUT:   %AlsoHasNonTrivialDestruction: type = class_type @AlsoHasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %struct_type.x.y.ea4: type = struct_type {.x: %HasNonTrivialDestruction, .y: %AlsoHasNonTrivialDestruction} [concrete]
// CHECK:STDOUT:   %.79f: type = partial_type %Abstract [concrete]
// CHECK:STDOUT:   %MakePartial.type: type = fn_type @MakePartial [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %MakePartial: %MakePartial.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_11.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.8d4: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.107 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_11.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.5ff: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.df7 [concrete]
// CHECK:STDOUT:   %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op: %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.7aa: %Destroy.type = facet_value %AlsoHasNonTrivialDestruction, (%custom_witness.b80ef6.3, %DestroyImpl.impl_witness.5ff) [concrete]
// CHECK:STDOUT:   %Destroy.facet.39f: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.b80ef6.2, %DestroyImpl.impl_witness.8d4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_11.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.5: %SubobjectDestroy.WithSelf.Op.type.6870fd.5 = struct_value () [concrete]
// CHECK:STDOUT:   %Abstract.elem.21f: type = unbound_element_type %Abstract, %AlsoHasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %Abstract.elem.da6: type = unbound_element_type %Abstract, %HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.3fe: %SubobjectDestroy.type = facet_value %.79f, (%custom_witness.b80ef6.5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.2e3: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.3fe) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c5d: %Destroy.type = facet_value %.79f, (%custom_witness.b80ef6.5, %DestroyImpl.impl_witness.2e3) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.546: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc8_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.107 = impl_witness_table (%Main.import_ref.546), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.307: %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc14_24, loaded [concrete = constants.%AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.df7 = impl_witness_table (%Main.import_ref.307), @AlsoHasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Main.import_ref.eb6 = import_ref Main//types, loc20_10, unloaded
// CHECK:STDOUT:   %field_decl.44d: %Abstract.elem.21f = field_decl y, element1, %Main.import_ref.eb6 [concrete] in {}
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
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Partial.ref.loc10, (constants.%custom_witness.b80ef6.5) [concrete = constants.%SubobjectDestroy.facet.3fe]
// CHECK:STDOUT:   %.loc10: %SubobjectDestroy.type = converted %Partial.ref.loc10, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.3fe]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakePartial.ref: %MakePartial.type = name_ref MakePartial, file.%MakePartial.decl [concrete = constants.%MakePartial]
// CHECK:STDOUT:   %.loc16_15.1: ref %.79f = temporary_storage
// CHECK:STDOUT:   %MakePartial.call: init %.79f to %.loc16_15.1 = call %MakePartial.ref()
// CHECK:STDOUT:   %.loc16_15.2: ref %.79f = temporary %.loc16_15.1, %MakePartial.call
// CHECK:STDOUT:   %Destroy.facet.loc16_15.1: %Destroy.type = facet_value constants.%.79f, (constants.%custom_witness.b80ef6.5, constants.%DestroyImpl.impl_witness.2e3) [concrete = constants.%Destroy.facet.c5d]
// CHECK:STDOUT:   %.loc16_15.3: %Destroy.type = converted constants.%.79f, %Destroy.facet.loc16_15.1 [concrete = constants.%Destroy.facet.c5d]
// CHECK:STDOUT:   %Destroy.facet.loc16_15.2: %Destroy.type = facet_value constants.%.79f, (constants.%custom_witness.b80ef6.5, constants.%DestroyImpl.impl_witness.2e3) [concrete = constants.%Destroy.facet.c5d]
// CHECK:STDOUT:   %.loc16_15.4: %Destroy.type = converted constants.%.79f, %Destroy.facet.loc16_15.2 [concrete = constants.%Destroy.facet.c5d]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc16_15.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_11.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_11.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_11.3(%self.param: ref %AlsoHasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_11.4(%self.param: ref %struct_type.x.y.ea4) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc10_11.1: ref %AlsoHasNonTrivialDestruction = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc10_11.1: %Destroy.type = facet_value constants.%AlsoHasNonTrivialDestruction, (constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.5ff) [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   %.loc10_11.2: %Destroy.type = converted constants.%AlsoHasNonTrivialDestruction, %Destroy.facet.loc10_11.1 [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   %Destroy.facet.loc10_11.2: %Destroy.type = facet_value constants.%AlsoHasNonTrivialDestruction, (constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.5ff) [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   %.loc10_11.3: %Destroy.type = converted constants.%AlsoHasNonTrivialDestruction, %Destroy.facet.loc10_11.2 [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc10_11.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc10_11.1)
// CHECK:STDOUT:   %.loc10_11.4: ref %HasNonTrivialDestruction = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc10_11.3: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.8d4) [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   %.loc10_11.5: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc10_11.3 [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   %Destroy.facet.loc10_11.4: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.8d4) [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   %.loc10_11.6: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc10_11.4 [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc10_11.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc10_11.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_11.5(%self.param: ref %.79f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc10_11.1: ref %Abstract = as_compatible %self.param
// CHECK:STDOUT:   %y.ref: %Abstract.elem.21f = name_ref y, imports.%Main.import_ref.e59 [concrete = imports.%field_decl.44d]
// CHECK:STDOUT:   %.loc10_11.2: ref %AlsoHasNonTrivialDestruction = class_element_access %.loc10_11.1, element1
// CHECK:STDOUT:   %Destroy.facet.loc10_11.1: %Destroy.type = facet_value constants.%AlsoHasNonTrivialDestruction, (constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.5ff) [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   %.loc10_11.3: %Destroy.type = converted constants.%AlsoHasNonTrivialDestruction, %Destroy.facet.loc10_11.1 [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   %Destroy.facet.loc10_11.2: %Destroy.type = facet_value constants.%AlsoHasNonTrivialDestruction, (constants.%custom_witness.b80ef6.3, constants.%DestroyImpl.impl_witness.5ff) [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   %.loc10_11.4: %Destroy.type = converted constants.%AlsoHasNonTrivialDestruction, %Destroy.facet.loc10_11.2 [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc10_11.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc10_11.2)
// CHECK:STDOUT:   %x.ref: %Abstract.elem.da6 = name_ref x, imports.%Main.import_ref.a45 [concrete = imports.%field_decl.443]
// CHECK:STDOUT:   %.loc10_11.5: ref %HasNonTrivialDestruction = class_element_access %.loc10_11.1, element0
// CHECK:STDOUT:   %Destroy.facet.loc10_11.3: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.8d4) [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   %.loc10_11.6: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc10_11.3 [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   %Destroy.facet.loc10_11.4: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.8d4) [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   %.loc10_11.7: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc10_11.4 [concrete = constants.%Destroy.facet.39f]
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
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Base.elem: type = unbound_element_type %Base, %HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %struct_type.x.11f: type = struct_type {.x: %HasNonTrivialDestruction} [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %Derived.elem.93c: type = unbound_element_type %Derived, %Base [concrete]
// CHECK:STDOUT:   %AlsoHasNonTrivialDestruction: type = class_type @AlsoHasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %Derived.elem.f02: type = unbound_element_type %Derived, %AlsoHasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %struct_type.base.y.a60: type = struct_type {.base: %Base, .y: %AlsoHasNonTrivialDestruction} [concrete]
// CHECK:STDOUT:   %.546: type = partial_type %Derived [concrete]
// CHECK:STDOUT:   %MakePartial.type: type = fn_type @MakePartial [concrete]
// CHECK:STDOUT:   %MakePartial: %MakePartial.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.c5d: %DestroyImpl.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.type.449: type = fn_type @.as.DestroyImpl.impl.Op.2, @.as.DestroyImpl.impl.6e4(%T.c5d) [symbolic]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.454: %.as.DestroyImpl.impl.Op.type.449 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_11.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.8d4: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.107 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.39f: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.b80ef6.2, %DestroyImpl.impl_witness.8d4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_11.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.92f: %SubobjectDestroy.type = facet_value %Base, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_11.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.5: %SubobjectDestroy.WithSelf.Op.type.6870fd.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.5ff: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.df7 [concrete]
// CHECK:STDOUT:   %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op: %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.7aa: %Destroy.type = facet_value %AlsoHasNonTrivialDestruction, (%custom_witness.b80ef6.5, %DestroyImpl.impl_witness.5ff) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.cb8: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.92f) [concrete]
// CHECK:STDOUT:   %Destroy.facet.deb: %Destroy.type = facet_value %Base, (%custom_witness.b80ef6.4, %DestroyImpl.impl_witness.cb8) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_11.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.7: %SubobjectDestroy.WithSelf.Op.type.6870fd.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.46f: %SubobjectDestroy.type = facet_value %.546, (%custom_witness.b80ef6.7) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b85: %SubobjectDestroy.type = facet_value %Derived, (%custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.a97: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b85) [concrete]
// CHECK:STDOUT:   %DestroyImpl.facet.247: %DestroyImpl.type = facet_value %Derived, (%DestroyImpl.impl_witness.a97) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.46b: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a36, @.as.DestroyImpl.impl.6e4(%DestroyImpl.facet.247) [concrete]
// CHECK:STDOUT:   %Destroy.facet.ae1: %Destroy.type = facet_value %.546, (%custom_witness.b80ef6.7, %DestroyImpl.impl_witness.46b) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.bdb: @.as.DestroyImpl.impl.6e4.%.as.DestroyImpl.impl.Op.type (%.as.DestroyImpl.impl.Op.type.449) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @.as.DestroyImpl.impl.6e4.%.as.DestroyImpl.impl.Op (constants.%.as.DestroyImpl.impl.Op.454)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a36 = impl_witness_table (%Core.import_ref.bdb), @.as.DestroyImpl.impl.6e4 [concrete]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.546: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc8_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.107 = impl_witness_table (%Main.import_ref.546), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Main.import_ref.307: %AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc14_24, loaded [concrete = constants.%AlsoHasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.df7 = impl_witness_table (%Main.import_ref.307), @AlsoHasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Partial.ref.loc19: type = name_ref Partial, file.%Partial [concrete = constants.%.546]
// CHECK:STDOUT:   %Core.ref.loc19: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Partial.ref.loc19, (constants.%custom_witness.b80ef6.7) [concrete = constants.%SubobjectDestroy.facet.46f]
// CHECK:STDOUT:   %.loc19: %SubobjectDestroy.type = converted %Partial.ref.loc19, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.46f]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakePartial.ref: %MakePartial.type = name_ref MakePartial, file.%MakePartial.decl [concrete = constants.%MakePartial]
// CHECK:STDOUT:   %.loc25_15.1: ref %.546 = temporary_storage
// CHECK:STDOUT:   %MakePartial.call: init %.546 to %.loc25_15.1 = call %MakePartial.ref()
// CHECK:STDOUT:   %.loc25_15.2: ref %.546 = temporary %.loc25_15.1, %MakePartial.call
// CHECK:STDOUT:   %Destroy.facet.loc25_15.1: %Destroy.type = facet_value constants.%.546, (constants.%custom_witness.b80ef6.7, constants.%DestroyImpl.impl_witness.46b) [concrete = constants.%Destroy.facet.ae1]
// CHECK:STDOUT:   %.loc25_15.3: %Destroy.type = converted constants.%.546, %Destroy.facet.loc25_15.1 [concrete = constants.%Destroy.facet.ae1]
// CHECK:STDOUT:   %Destroy.facet.loc25_15.2: %Destroy.type = facet_value constants.%.546, (constants.%custom_witness.b80ef6.7, constants.%DestroyImpl.impl_witness.46b) [concrete = constants.%Destroy.facet.ae1]
// CHECK:STDOUT:   %.loc25_15.4: %Destroy.type = converted constants.%.546, %Destroy.facet.loc25_15.2 [concrete = constants.%Destroy.facet.ae1]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc25_15.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_11.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_11.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_11.3(%self.param: ref %struct_type.x.11f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc19_11.1: ref %HasNonTrivialDestruction = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc19_11.1: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.8d4) [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   %.loc19_11.2: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc19_11.1 [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   %Destroy.facet.loc19_11.2: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.8d4) [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   %.loc19_11.3: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc19_11.2 [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc19_11.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_11.4(%self.param: ref %Base) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref: %Base.elem = name_ref x, @Base.%field_decl [concrete = @Base.%field_decl]
// CHECK:STDOUT:   %.loc19_11.1: ref %HasNonTrivialDestruction = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc19_11.1: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.8d4) [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   %.loc19_11.2: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc19_11.1 [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   %Destroy.facet.loc19_11.2: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.8d4) [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   %.loc19_11.3: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc19_11.2 [concrete = constants.%Destroy.facet.39f]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc19_11.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_11.5(%self.param: ref %AlsoHasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_11.6(%self.param: ref %struct_type.base.y.a60) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc19_11.1: ref %AlsoHasNonTrivialDestruction = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc19_11.1: %Destroy.type = facet_value constants.%AlsoHasNonTrivialDestruction, (constants.%custom_witness.b80ef6.5, constants.%DestroyImpl.impl_witness.5ff) [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   %.loc19_11.2: %Destroy.type = converted constants.%AlsoHasNonTrivialDestruction, %Destroy.facet.loc19_11.1 [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   %Destroy.facet.loc19_11.2: %Destroy.type = facet_value constants.%AlsoHasNonTrivialDestruction, (constants.%custom_witness.b80ef6.5, constants.%DestroyImpl.impl_witness.5ff) [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   %.loc19_11.3: %Destroy.type = converted constants.%AlsoHasNonTrivialDestruction, %Destroy.facet.loc19_11.2 [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_11.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc19_11.1)
// CHECK:STDOUT:   %.loc19_11.4: ref %Base = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc19_11.3: %Destroy.type = facet_value constants.%Base, (constants.%custom_witness.b80ef6.4, constants.%DestroyImpl.impl_witness.cb8) [concrete = constants.%Destroy.facet.deb]
// CHECK:STDOUT:   %.loc19_11.5: %Destroy.type = converted constants.%Base, %Destroy.facet.loc19_11.3 [concrete = constants.%Destroy.facet.deb]
// CHECK:STDOUT:   %Destroy.facet.loc19_11.4: %Destroy.type = facet_value constants.%Base, (constants.%custom_witness.b80ef6.4, constants.%DestroyImpl.impl_witness.cb8) [concrete = constants.%Destroy.facet.deb]
// CHECK:STDOUT:   %.loc19_11.6: %Destroy.type = converted constants.%Base, %Destroy.facet.loc19_11.4 [concrete = constants.%Destroy.facet.deb]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_11.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc19_11.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_11.7(%self.param: ref %.546) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc19_11.1: ref %Derived = as_compatible %self.param
// CHECK:STDOUT:   %y.ref: %Derived.elem.f02 = name_ref y, @Derived.%field_decl [concrete = @Derived.%field_decl]
// CHECK:STDOUT:   %.loc19_11.2: ref %AlsoHasNonTrivialDestruction = class_element_access %.loc19_11.1, element1
// CHECK:STDOUT:   %Destroy.facet.loc19_11.1: %Destroy.type = facet_value constants.%AlsoHasNonTrivialDestruction, (constants.%custom_witness.b80ef6.5, constants.%DestroyImpl.impl_witness.5ff) [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   %.loc19_11.3: %Destroy.type = converted constants.%AlsoHasNonTrivialDestruction, %Destroy.facet.loc19_11.1 [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   %Destroy.facet.loc19_11.2: %Destroy.type = facet_value constants.%AlsoHasNonTrivialDestruction, (constants.%custom_witness.b80ef6.5, constants.%DestroyImpl.impl_witness.5ff) [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   %.loc19_11.4: %Destroy.type = converted constants.%AlsoHasNonTrivialDestruction, %Destroy.facet.loc19_11.2 [concrete = constants.%Destroy.facet.7aa]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_11.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc19_11.2)
// CHECK:STDOUT:   %base.ref: %Derived.elem.93c = name_ref base, @Derived.%.loc10 [concrete = @Derived.%.loc10]
// CHECK:STDOUT:   %.loc19_11.5: ref %Base = class_element_access %.loc19_11.1, element0
// CHECK:STDOUT:   %Destroy.facet.loc19_11.3: %Destroy.type = facet_value constants.%Base, (constants.%custom_witness.b80ef6.4, constants.%DestroyImpl.impl_witness.cb8) [concrete = constants.%Destroy.facet.deb]
// CHECK:STDOUT:   %.loc19_11.6: %Destroy.type = converted constants.%Base, %Destroy.facet.loc19_11.3 [concrete = constants.%Destroy.facet.deb]
// CHECK:STDOUT:   %Destroy.facet.loc19_11.4: %Destroy.type = facet_value constants.%Base, (constants.%custom_witness.b80ef6.4, constants.%DestroyImpl.impl_witness.cb8) [concrete = constants.%Destroy.facet.deb]
// CHECK:STDOUT:   %.loc19_11.7: %Destroy.type = converted constants.%Base, %Destroy.facet.loc19_11.4 [concrete = constants.%Destroy.facet.deb]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_11.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc19_11.5)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_generic.carbon = $nontrivial_generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Base.elem: type = unbound_element_type %Base, %HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %pattern_type.96a: type = pattern_type %Destroy.type [concrete]
// CHECK:STDOUT:   %T.patt.b6e: %pattern_type.96a = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d3e: %Destroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.541: type = facet_access_type %T.d3e [symbolic]
// CHECK:STDOUT:   %.4dc: type = partial_type %T.as_type.541 [symbolic]
// CHECK:STDOUT:   %ptr.bf2: type = ptr_type %.4dc [symbolic]
// CHECK:STDOUT:   %pattern_type.4d3: type = pattern_type %ptr.bf2 [symbolic]
// CHECK:STDOUT:   %p.param_patt.5d5: %pattern_type.4d3 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %p.patt.0df: %pattern_type.4d3 = wrapper_binding_pattern p, %p.param_patt.5d5 [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %TrivialDestroy.type: type = facet_type <@TrivialDestroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.d40: %TrivialDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.type.a9c: type = fn_type @.as.DestroyImpl.impl.Op.1, @.as.DestroyImpl.impl.3a0(%T.d40) [symbolic]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.b31: %.as.DestroyImpl.impl.Op.type.a9c = struct_value () [symbolic]
// CHECK:STDOUT:   %T.c5d: %DestroyImpl.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.type.449: type = fn_type @.as.DestroyImpl.impl.Op.2, @.as.DestroyImpl.impl.6e4(%T.c5d) [symbolic]
// CHECK:STDOUT:   %.as.DestroyImpl.impl.Op.454: %.as.DestroyImpl.impl.Op.type.449 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.e36: <witness> = lookup_impl_witness %.4dc, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.b00: <witness> = lookup_impl_witness %.4dc, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.a27: %Destroy.type = facet_value %.4dc, (%DestroyImpl.lookup_impl_witness.e36, %SubobjectDestroy.lookup_impl_witness.b00) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.6fe: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.a27) [symbolic]
// CHECK:STDOUT:   %tuple.type.050: type = tuple_type (%HasNonTrivialDestruction) [concrete]
// CHECK:STDOUT:   %.edf: type = partial_type %Base [concrete]
// CHECK:STDOUT:   %ptr.a87: type = ptr_type %.edf [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_23.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.81d: %SubobjectDestroy.type = facet_value %empty_struct_type, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.9f3: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.81d) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_23.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.8d4: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.107 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.a96: %Destroy.type = facet_value %HasNonTrivialDestruction, (%DestroyImpl.impl_witness.8d4, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_23.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.92f: %SubobjectDestroy.type = facet_value %Base, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.cb8: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.92f) [concrete]
// CHECK:STDOUT:   %Destroy.facet.1e4: %Destroy.type = facet_value %Base, (%DestroyImpl.impl_witness.cb8, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %pattern_type.19a: type = pattern_type %ptr.a87 [concrete]
// CHECK:STDOUT:   %p.param_patt.61f: %pattern_type.19a = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt.ca6: %pattern_type.19a = wrapper_binding_pattern p, %p.param_patt.61f [concrete]
// CHECK:STDOUT:   %.dad: type = partial_type %tuple.type.050 [concrete]
// CHECK:STDOUT:   %ptr.15a: type = ptr_type %.dad [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.5: %SubobjectDestroy.WithSelf.Op.type.6870fd.5 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.803: %SubobjectDestroy.type = facet_value %tuple.type.050, (%custom_witness.b80ef6.5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.2cb: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.803) [concrete]
// CHECK:STDOUT:   %Destroy.facet.4bf: %Destroy.type = facet_value %tuple.type.050, (%DestroyImpl.impl_witness.2cb, %custom_witness.b80ef6.5) [concrete]
// CHECK:STDOUT:   %pattern_type.5b9: type = pattern_type %ptr.15a [concrete]
// CHECK:STDOUT:   %p.param_patt.fe3: %pattern_type.5b9 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt.9ed: %pattern_type.5b9 = wrapper_binding_pattern p, %p.param_patt.fe3 [concrete]
// CHECK:STDOUT:   %.ed4: type = partial_type %empty_struct_type [concrete]
// CHECK:STDOUT:   %ptr.5a3: type = ptr_type %.ed4 [concrete]
// CHECK:STDOUT:   %Destroy.facet.c1c: %Destroy.type = facet_value %empty_struct_type, (%DestroyImpl.impl_witness.9f3, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %pattern_type.4eb: type = pattern_type %ptr.5a3 [concrete]
// CHECK:STDOUT:   %p.param_patt.12e: %pattern_type.4eb = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt.a48: %pattern_type.4eb = wrapper_binding_pattern p, %p.param_patt.12e [concrete]
// CHECK:STDOUT:   %complete_type.e7f: <witness> = complete_type_witness %ptr.a87 [concrete]
// CHECK:STDOUT:   %DestroyImpl.facet.64d: %DestroyImpl.type = facet_value %Base, (%DestroyImpl.impl_witness.cb8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1a5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a36, @.as.DestroyImpl.impl.6e4(%DestroyImpl.facet.64d) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc11_27.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.40c: %Destroy.type = facet_value %.edf, (%DestroyImpl.impl_witness.1a5, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.0b1: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.40c) [concrete]
// CHECK:STDOUT:   %complete_type.3ac: <witness> = complete_type_witness %ptr.15a [concrete]
// CHECK:STDOUT:   %DestroyImpl.facet.309: %DestroyImpl.type = facet_value %tuple.type.050, (%DestroyImpl.impl_witness.2cb) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.fae: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a36, @.as.DestroyImpl.impl.6e4(%DestroyImpl.facet.309) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc11_27.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.7: %SubobjectDestroy.WithSelf.Op.type.6870fd.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.039: %Destroy.type = facet_value %.dad, (%DestroyImpl.impl_witness.fae, %custom_witness.b80ef6.7) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2c6: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.039) [concrete]
// CHECK:STDOUT:   %complete_type.d04: <witness> = complete_type_witness %ptr.5a3 [concrete]
// CHECK:STDOUT:   %custom_witness.447: <witness> = custom_witness (), @TrivialDestroyImpl [concrete]
// CHECK:STDOUT:   %TrivialDestroy.facet.b5f: %TrivialDestroy.type = facet_value %empty_struct_type, (%DestroyImpl.impl_witness.9f3, %custom_witness.b80ef6.1, %custom_witness.447) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.5b8: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e23, @.as.DestroyImpl.impl.3a0(%TrivialDestroy.facet.b5f) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc11_27.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.8: %SubobjectDestroy.WithSelf.Op.type.6870fd.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.ef3: %Destroy.type = facet_value %.ed4, (%DestroyImpl.impl_witness.5b8, %custom_witness.b80ef6.8) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.1ce: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.ef3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.c7d: @.as.DestroyImpl.impl.3a0.%.as.DestroyImpl.impl.Op.type (%.as.DestroyImpl.impl.Op.type.a9c) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @.as.DestroyImpl.impl.3a0.%.as.DestroyImpl.impl.Op (constants.%.as.DestroyImpl.impl.Op.b31)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e23 = impl_witness_table (%Core.import_ref.c7d), @.as.DestroyImpl.impl.3a0 [concrete]
// CHECK:STDOUT:   %Core.import_ref.bdb: @.as.DestroyImpl.impl.6e4.%.as.DestroyImpl.impl.Op.type (%.as.DestroyImpl.impl.Op.type.449) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @.as.DestroyImpl.impl.6e4.%.as.DestroyImpl.impl.Op (constants.%.as.DestroyImpl.impl.Op.454)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a36 = impl_witness_table (%Core.import_ref.bdb), @.as.DestroyImpl.impl.6e4 [concrete]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Main.import_ref.546: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc8_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.107 = impl_witness_table (%Main.import_ref.546), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @DestroyGeneric(%T.loc9_20.2: %Destroy.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %.loc9_39.1, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.e36)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %.loc9_39.1, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.b00)]
// CHECK:STDOUT:   %Destroy.facet.loc11_27.3: %Destroy.type = facet_value %.loc9_39.1, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc11_27.3 (constants.%Destroy.facet.a27)]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.loc11_7.2: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(%Destroy.facet.loc11_27.3) [symbolic = %SelfDestruct.specific_fn.loc11_7.2 (constants.%SelfDestruct.specific_fn.6fe)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%p.param: @DestroyGeneric.%ptr.loc9_48.1 (%ptr.bf2)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Core.ref.loc11: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %SelfDestruct.ref: %SelfDestruct.type = name_ref SelfDestruct, imports.%Core.SelfDestruct [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:     %p.ref: @DestroyGeneric.%ptr.loc9_48.1 (%ptr.bf2) = name_ref p, %p
// CHECK:STDOUT:     %.loc11_25: ref @DestroyGeneric.%.loc9_39.1 (%.4dc) = deref %p.ref
// CHECK:STDOUT:     %.loc11_21: @DestroyGeneric.%.loc9_39.1 (%.4dc) = ref_tag %.loc11_25
// CHECK:STDOUT:     %Destroy.facet.loc11_27.1: %Destroy.type = facet_value constants.%.4dc, (constants.%DestroyImpl.lookup_impl_witness.e36, constants.%SubobjectDestroy.lookup_impl_witness.b00) [symbolic = %Destroy.facet.loc11_27.3 (constants.%Destroy.facet.a27)]
// CHECK:STDOUT:     %.loc11_27.1: %Destroy.type = converted constants.%.4dc, %Destroy.facet.loc11_27.1 [symbolic = %Destroy.facet.loc11_27.3 (constants.%Destroy.facet.a27)]
// CHECK:STDOUT:     %Destroy.facet.loc11_27.2: %Destroy.type = facet_value constants.%.4dc, (constants.%DestroyImpl.lookup_impl_witness.e36, constants.%SubobjectDestroy.lookup_impl_witness.b00) [symbolic = %Destroy.facet.loc11_27.3 (constants.%Destroy.facet.a27)]
// CHECK:STDOUT:     %.loc11_27.2: %Destroy.type = converted constants.%.4dc, %Destroy.facet.loc11_27.2 [symbolic = %Destroy.facet.loc11_27.3 (constants.%Destroy.facet.a27)]
// CHECK:STDOUT:     %SelfDestruct.specific_fn.loc11_7.1: <specific function> = specific_function %SelfDestruct.ref, @SelfDestruct(constants.%Destroy.facet.a27) [symbolic = %SelfDestruct.specific_fn.loc11_7.2 (constants.%SelfDestruct.specific_fn.6fe)]
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.loc11_7.1(%.loc11_25)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_27.1(%self.param: ref %.edf) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc11_27.1: ref %Base = as_compatible %self.param
// CHECK:STDOUT:   %x.ref: %Base.elem = name_ref x, @Base.%field_decl [concrete = @Base.%field_decl]
// CHECK:STDOUT:   %.loc11_27.2: ref %HasNonTrivialDestruction = class_element_access %.loc11_27.1, element0
// CHECK:STDOUT:   %Destroy.facet.loc11_27.1: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%DestroyImpl.impl_witness.8d4, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.a96]
// CHECK:STDOUT:   %.loc11_27.3: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc11_27.1 [concrete = constants.%Destroy.facet.a96]
// CHECK:STDOUT:   %Destroy.facet.loc11_27.2: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%DestroyImpl.impl_witness.8d4, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.a96]
// CHECK:STDOUT:   %.loc11_27.4: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc11_27.2 [concrete = constants.%Destroy.facet.a96]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc11_27.2)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_27.2(%self.param: ref %.dad) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc11_27.1: ref %tuple.type.050 = as_compatible %self.param
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %tuple.elem0: ref %HasNonTrivialDestruction = tuple_access %.loc11_27.1, element0
// CHECK:STDOUT:   %Destroy.facet.loc11_27.1: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%DestroyImpl.impl_witness.8d4, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.a96]
// CHECK:STDOUT:   %.loc11_27.2: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc11_27.1 [concrete = constants.%Destroy.facet.a96]
// CHECK:STDOUT:   %Destroy.facet.loc11_27.2: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%DestroyImpl.impl_witness.8d4, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.a96]
// CHECK:STDOUT:   %.loc11_27.3: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc11_27.2 [concrete = constants.%Destroy.facet.a96]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_27.3(%self.param: ref %.ed4) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @DestroyGeneric(constants.%T.d3e) {
// CHECK:STDOUT:   %T.patt.loc9_20.2 => constants.%T.patt.b6e
// CHECK:STDOUT:   %T.loc9_20.1 => constants.%T.d3e
// CHECK:STDOUT:   %T.as_type.loc9_39.1 => constants.%T.as_type.541
// CHECK:STDOUT:   %.loc9_39.1 => constants.%.4dc
// CHECK:STDOUT:   %ptr.loc9_48.1 => constants.%ptr.bf2
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.4d3
// CHECK:STDOUT:   %p.param_patt.loc9_37.2 => constants.%p.param_patt.5d5
// CHECK:STDOUT:   %p.patt.loc9_37.2 => constants.%p.patt.0df
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @DestroyGeneric(constants.%Destroy.facet.1e4) {
// CHECK:STDOUT:   %T.patt.loc9_20.2 => constants.%T.patt.b6e
// CHECK:STDOUT:   %T.loc9_20.1 => constants.%Destroy.facet.1e4
// CHECK:STDOUT:   %T.as_type.loc9_39.1 => constants.%Base
// CHECK:STDOUT:   %.loc9_39.1 => constants.%.edf
// CHECK:STDOUT:   %ptr.loc9_48.1 => constants.%ptr.a87
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.19a
// CHECK:STDOUT:   %p.param_patt.loc9_37.2 => constants.%p.param_patt.61f
// CHECK:STDOUT:   %p.patt.loc9_37.2 => constants.%p.patt.ca6
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.e7f
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.impl_witness.1a5
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%custom_witness.b80ef6.6
// CHECK:STDOUT:   %Destroy.facet.loc11_27.3 => constants.%Destroy.facet.40c
// CHECK:STDOUT:   %SelfDestruct.specific_fn.loc11_7.2 => constants.%SelfDestruct.specific_fn.0b1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @DestroyGeneric(constants.%Destroy.facet.4bf) {
// CHECK:STDOUT:   %T.patt.loc9_20.2 => constants.%T.patt.b6e
// CHECK:STDOUT:   %T.loc9_20.1 => constants.%Destroy.facet.4bf
// CHECK:STDOUT:   %T.as_type.loc9_39.1 => constants.%tuple.type.050
// CHECK:STDOUT:   %.loc9_39.1 => constants.%.dad
// CHECK:STDOUT:   %ptr.loc9_48.1 => constants.%ptr.15a
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.5b9
// CHECK:STDOUT:   %p.param_patt.loc9_37.2 => constants.%p.param_patt.fe3
// CHECK:STDOUT:   %p.patt.loc9_37.2 => constants.%p.patt.9ed
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.3ac
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.impl_witness.fae
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%custom_witness.b80ef6.7
// CHECK:STDOUT:   %Destroy.facet.loc11_27.3 => constants.%Destroy.facet.039
// CHECK:STDOUT:   %SelfDestruct.specific_fn.loc11_7.2 => constants.%SelfDestruct.specific_fn.2c6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @DestroyGeneric(constants.%Destroy.facet.c1c) {
// CHECK:STDOUT:   %T.patt.loc9_20.2 => constants.%T.patt.b6e
// CHECK:STDOUT:   %T.loc9_20.1 => constants.%Destroy.facet.c1c
// CHECK:STDOUT:   %T.as_type.loc9_39.1 => constants.%empty_struct_type
// CHECK:STDOUT:   %.loc9_39.1 => constants.%.ed4
// CHECK:STDOUT:   %ptr.loc9_48.1 => constants.%ptr.5a3
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.4eb
// CHECK:STDOUT:   %p.param_patt.loc9_37.2 => constants.%p.param_patt.12e
// CHECK:STDOUT:   %p.patt.loc9_37.2 => constants.%p.patt.a48
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.d04
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.impl_witness.5b8
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%custom_witness.b80ef6.8
// CHECK:STDOUT:   %Destroy.facet.loc11_27.3 => constants.%Destroy.facet.ef3
// CHECK:STDOUT:   %SelfDestruct.specific_fn.loc11_7.2 => constants.%SelfDestruct.specific_fn.1ce
// CHECK:STDOUT: }
// CHECK:STDOUT:
