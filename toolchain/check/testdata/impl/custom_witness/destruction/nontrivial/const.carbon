// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/destroy.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/custom_witness/destruction/nontrivial/const.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/custom_witness/destruction/nontrivial/const.carbon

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

// --- nontrivial_const_struct.carbon
library "[[@TEST_NAME]]";

import library "types";

alias Struct = const {.x: HasNonTrivialDestruction};
fn MakeStruct() -> Struct;

fn Test() {
  //@dump-sem-ir-begin
  Struct as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Struct as Core.Destroy;

  //@dump-sem-ir-begin
  MakeStruct();
  //@dump-sem-ir-end
}

// --- fail_todo_nontrivial_const_tuple.carbon
library "[[@TEST_NAME]]";

// TODO: const tuples are apparently not correctly indexed in
// `MakeSubobjectDestroyOpBody`.

import library "types";

alias Tuple = const (HasNonTrivialDestruction,);
fn Make() -> Tuple;

fn Test() {
  //@dump-sem-ir-begin
  // CHECK:STDERR:        ╭─┤ fail_todo_nontrivial_const_tuple.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Tuple as Core.SubobjectDestroy;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: type `const (HasNonTrivialDestruction,)` does not support tuple
  // CHECK:STDERR:        ·      ┃        indexing; only tuples can be indexed that way
  // CHECK:STDERR:        ·      ┃        [TupleIndexOnANonTupleType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Tuple as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Tuple as Core.Destroy;

  //@dump-sem-ir-begin
  var unused x: Tuple = Make();
  //@dump-sem-ir-end
}

// --- nontrivial_tuple_with_const_element.carbon
library "[[@TEST_NAME]]";

import library "types";

alias Tuple = (const HasNonTrivialDestruction,);
fn Make() -> Tuple;

fn Test() {
  //@dump-sem-ir-begin
  Tuple as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Tuple as Core.Destroy;

  //@dump-sem-ir-begin
  var unused x: Tuple = Make();
  //@dump-sem-ir-end
}

// --- nontrivial_const_adapter.carbon
library "[[@TEST_NAME]]";

import library "types";

class Adapter {
  adapt HasNonTrivialDestruction;
}

alias Const = const Adapter;
fn MakeConst() -> Const;

fn Test() {
  //@dump-sem-ir-begin
  Const as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Const as Core.Destroy;

  //@dump-sem-ir-begin
  MakeConst();
  //@dump-sem-ir-end
}

// --- nontrivial_const_class.carbon
library "[[@TEST_NAME]]";

import library "types";

alias Class = const HasNonTrivialDestruction;
fn MakeClass() -> Class;

fn Test() {
  //@dump-sem-ir-begin
  Class as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Class as Core.Destroy;

  //@dump-sem-ir-begin
  MakeClass();
  //@dump-sem-ir-end
}

// --- nontrivial_const_class_with_field.carbon
library "[[@TEST_NAME]]";

import library "types";

class C {
  var x: HasNonTrivialDestruction;

  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

alias Class = const C;
fn MakeClass() -> Class;

fn Test() {
  //@dump-sem-ir-begin
  Class as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Class as Core.Destroy;

  //@dump-sem-ir-begin
  MakeClass();
  //@dump-sem-ir-end
}

// --- nontrivial_const_generic.carbon
library "[[@TEST_NAME]]";

import library "types";

alias Class = const HasNonTrivialDestruction;
fn MakeClass() -> Class*;

fn DestroyGeneric[T: Core.Destroy](ref x: T) {
  // Explicitly call `Core.SelfDestruct` so destruction happens inside the
  // generic body through the `T: Core.Destroy` witness rather than at the
  // concrete call site (as happens for a `var` parameter).
  //@dump-sem-ir-begin
  Core.SelfDestruct(ref x);
  //@dump-sem-ir-end
}

fn Test(p: Class*) {
  //@dump-sem-ir-begin
  Class as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Class as Core.Destroy;
  DestroyGeneric(ref *p);
}

// --- nontrivial_const_partial.carbon
library "[[@TEST_NAME]]";

import library "types";

base class Base {
  var x: HasNonTrivialDestruction;
}

alias Const = const (partial Base);
fn MakeConst() -> Const;

fn Test() {
  //@dump-sem-ir-begin
  Const as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Const as Core.Destroy;

  //@dump-sem-ir-begin
  MakeConst();
  //@dump-sem-ir-end
}

// --- nontrivial_const_dynamic_class.carbon
library "[[@TEST_NAME]]";

base class NonTrivialDynamicClass {
  virtual fn F(self);

  impl as Core.DestroyImpl {
    fn Op(unused self) {}
  }
}

alias Class = const NonTrivialDynamicClass;
fn MakeClass() -> Class;

fn Test() {
  //@dump-sem-ir-begin
  Class as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Class as Core.Destroy;

  //@dump-sem-ir-begin
  MakeClass();
  //@dump-sem-ir-end
}

// --- fail_nontrivial_const_abstract_class.carbon
library "[[@TEST_NAME]]";

abstract class NonTrivialAbstract {
  impl as Core.DestroyImpl {
    fn Op(unused self) {}
  }
}

alias Const = const NonTrivialAbstract;
fn Make() -> Const;

fn Test() {
  //@dump-sem-ir-begin
  // CHECK:STDERR:        ╭─┤ fail_nontrivial_const_abstract_class.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Const as Core.SubobjectDestroy;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Const` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.SubobjectDestroy`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Const as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  // CHECK:STDERR:        ╭─┤ fail_nontrivial_const_abstract_class.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   Const as Core.Destroy;
  // CHECK:STDERR:        ·   ━┳━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·    ┗━━┫ error: cannot convert type `Const` into type implementing `Core.Destroy`
  // CHECK:STDERR:        ·       ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Const as Core.Destroy;

  //@dump-sem-ir-begin
  // CHECK:STDERR:        ╭─┤ fail_nontrivial_const_abstract_class.carbon:[[@LINE+30]]:17
  // CHECK:STDERR:        │ abstract class NonTrivialAbstract {
  // CHECK:STDERR:        · ─────────────────┬─────────────────
  // CHECK:STDERR:        ·                  ╰──┤ uses class that was declared abstract here
  // CHECK:STDERR:        ·                     │ [ClassAbstractHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var unused x: Const = Make();
  // CHECK:STDERR:        ·                 ┳━━━━
  // CHECK:STDERR:        ·                 ┗━━┫ error: binding pattern has abstract type
  // CHECK:STDERR:        ·                    ┃        `const NonTrivialAbstract` in `var` pattern
  // CHECK:STDERR:        ·                    ┃        [AbstractTypeInVarPattern]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_nontrivial_const_abstract_class.carbon:[[@LINE+17]]:25
  // CHECK:STDERR:        │ abstract class NonTrivialAbstract {
  // CHECK:STDERR:        · ─────────────────┬─────────────────
  // CHECK:STDERR:        ·                  ╰──┤ uses class that was declared abstract here
  // CHECK:STDERR:        ·                     │ [ClassAbstractHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn Make() -> Const;
  // CHECK:STDERR:        ·           ────┬───
  // CHECK:STDERR:        ·               ╰──┤ return type declared here [IncompleteReturnTypeHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var unused x: Const = Make();
  // CHECK:STDERR:        ·                         ┳━━━━━
  // CHECK:STDERR:        ·                         ┗━━┫ error: function returns abstract type
  // CHECK:STDERR:        ·                            ┃        `const NonTrivialAbstract`
  // CHECK:STDERR:        ·                            ┃        [AbstractTypeInFunctionReturnType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused x: Const = Make();
  //@dump-sem-ir-end
}

// --- nontrivial_const_class_derived_from_nontrivial_abstract.carbon
library "[[@TEST_NAME]]";

abstract class NonTrivialAbstract {
  impl as Core.DestroyImpl {
    fn Op(unused self) {}
  }
}

class Derived {
  extend base: NonTrivialAbstract;
}

alias Class = const Derived;
fn MakeClass() -> Class;

fn Test() {
  //@dump-sem-ir-begin
  Class as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Class as Core.Destroy;

  //@dump-sem-ir-begin
  MakeClass();
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- nontrivial_const_struct.carbon = $nontrivial_const_struct
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %struct_type.x.11f: type = struct_type {.x: %HasNonTrivialDestruction} [concrete]
// CHECK:STDOUT:   %const.937: type = const_type %struct_type.x.11f [concrete]
// CHECK:STDOUT:   %MakeStruct.type: type = fn_type @MakeStruct [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %MakeStruct: %MakeStruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.type.bec: type = fn_type @const.as.DestroyImpl.impl.Op.2, @const.as.DestroyImpl.impl.734(%T.6c2) [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.f5d: %const.as.DestroyImpl.impl.Op.type.bec = struct_value () [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_10.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.717 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_10.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.07c: %SubobjectDestroy.type = facet_value %struct_type.x.11f, (%custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_10.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %const.85d: type = const_type %HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_10.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.5: %SubobjectDestroy.WithSelf.Op.type.2cb159.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.883: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.ce3, @const.as.DestroyImpl.impl.734(%Destroy.facet.9e0) [concrete]
// CHECK:STDOUT:   %Destroy.facet.214: %Destroy.type = facet_value %const.85d, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.883) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d78: %SubobjectDestroy.type = facet_value %const.937, (%custom_witness.d60edf.5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.2b0: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.07c) [concrete]
// CHECK:STDOUT:   %Destroy.facet.82b: %Destroy.type = facet_value %struct_type.x.11f, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.2b0) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d8a: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.ce3, @const.as.DestroyImpl.impl.734(%Destroy.facet.82b) [concrete]
// CHECK:STDOUT:   %Destroy.facet.8c9: %Destroy.type = facet_value %const.937, (%custom_witness.d60edf.5, %DestroyImpl.impl_witness.d8a) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.09c: @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op.type (%const.as.DestroyImpl.impl.Op.type.bec) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op (constants.%const.as.DestroyImpl.impl.Op.f5d)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.ce3 = impl_witness_table (%Core.import_ref.09c), @const.as.DestroyImpl.impl.734 [concrete]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc8_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Struct.ref.loc10: type = name_ref Struct, file.%Struct [concrete = constants.%const.937]
// CHECK:STDOUT:   %Core.ref.loc10: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Struct.ref.loc10, (constants.%custom_witness.d60edf.5) [concrete = constants.%SubobjectDestroy.facet.d78]
// CHECK:STDOUT:   %.loc10: %SubobjectDestroy.type = converted %Struct.ref.loc10, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.d78]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeStruct.ref: %MakeStruct.type = name_ref MakeStruct, file.%MakeStruct.decl [concrete = constants.%MakeStruct]
// CHECK:STDOUT:   %.loc16_14.1: ref %const.937 = temporary_storage
// CHECK:STDOUT:   %MakeStruct.call: init %const.937 to %.loc16_14.1 = call %MakeStruct.ref()
// CHECK:STDOUT:   %.loc16_14.2: ref %const.937 = temporary %.loc16_14.1, %MakeStruct.call
// CHECK:STDOUT:   %Destroy.facet.loc16_14.1: %Destroy.type = facet_value constants.%const.937, (constants.%custom_witness.d60edf.5, constants.%DestroyImpl.impl_witness.d8a) [concrete = constants.%Destroy.facet.8c9]
// CHECK:STDOUT:   %.loc16_14.3: %Destroy.type = converted constants.%const.937, %Destroy.facet.loc16_14.1 [concrete = constants.%Destroy.facet.8c9]
// CHECK:STDOUT:   %Destroy.facet.loc16_14.2: %Destroy.type = facet_value constants.%const.937, (constants.%custom_witness.d60edf.5, constants.%DestroyImpl.impl_witness.d8a) [concrete = constants.%Destroy.facet.8c9]
// CHECK:STDOUT:   %.loc16_14.4: %Destroy.type = converted constants.%const.937, %Destroy.facet.loc16_14.2 [concrete = constants.%Destroy.facet.8c9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc16_14.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_10.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_10.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_10.3(%self.param: ref %struct_type.x.11f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc10_10.1: ref %HasNonTrivialDestruction = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc10_10.1: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc10_10.2: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc10_10.1 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %Destroy.facet.loc10_10.2: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc10_10.3: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc10_10.2 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc10_10.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_10.4(%self.param: ref %const.937) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc10_10.1: ref %const.85d = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc10_10.1: %Destroy.type = facet_value constants.%const.85d, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.883) [concrete = constants.%Destroy.facet.214]
// CHECK:STDOUT:   %.loc10_10.2: %Destroy.type = converted constants.%const.85d, %Destroy.facet.loc10_10.1 [concrete = constants.%Destroy.facet.214]
// CHECK:STDOUT:   %Destroy.facet.loc10_10.2: %Destroy.type = facet_value constants.%const.85d, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.883) [concrete = constants.%Destroy.facet.214]
// CHECK:STDOUT:   %.loc10_10.3: %Destroy.type = converted constants.%const.85d, %Destroy.facet.loc10_10.2 [concrete = constants.%Destroy.facet.214]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc10_10.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_10.5(%self.param: ref %const.85d) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_todo_nontrivial_const_tuple.carbon = $fail_todo_nontrivial_const_tuple
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %tuple.type.050: type = tuple_type (%HasNonTrivialDestruction) [concrete]
// CHECK:STDOUT:   %const.05f: type = const_type %tuple.type.050 [concrete]
// CHECK:STDOUT:   %pattern_type.bf2: type = pattern_type %const.05f [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.type.bec: type = fn_type @const.as.DestroyImpl.impl.Op.2, @const.as.DestroyImpl.impl.734(%T.6c2) [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.f5d: %const.as.DestroyImpl.impl.Op.type.bec = struct_value () [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_9.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.717 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_9.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.065: %SubobjectDestroy.type = facet_value %tuple.type.050, (%custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc21_9.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.699: %SubobjectDestroy.type = facet_value %const.05f, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.518: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.065) [concrete]
// CHECK:STDOUT:   %Destroy.facet.5bc: %Destroy.type = facet_value %tuple.type.050, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.518) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6fc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.ce3, @const.as.DestroyImpl.impl.734(%Destroy.facet.5bc) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e5a: %Destroy.type = facet_value %const.05f, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.6fc) [concrete]
// CHECK:STDOUT:   %x.patt: %pattern_type.bf2 = ref_binding_pattern x [concrete]
// CHECK:STDOUT:   %x.var_patt: %pattern_type.bf2 = var_pattern %x.patt [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.09c: @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op.type (%const.as.DestroyImpl.impl.Op.type.bec) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op (constants.%const.as.DestroyImpl.impl.Op.f5d)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.ce3 = impl_witness_table (%Core.import_ref.09c), @const.as.DestroyImpl.impl.734 [concrete]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc8_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Tuple.ref.loc21: type = name_ref Tuple, file.%Tuple [concrete = constants.%const.05f]
// CHECK:STDOUT:   %Core.ref.loc21: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Tuple.ref.loc21, (constants.%custom_witness.d60edf.4) [concrete = constants.%SubobjectDestroy.facet.699]
// CHECK:STDOUT:   %.loc21: %SubobjectDestroy.type = converted %Tuple.ref.loc21, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.699]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %x.var: ref %const.05f = var_storage %x.var_patt
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %.loc27_3.1: ref %const.05f = splice_block %x.var {}
// CHECK:STDOUT:   %Make.call: init %const.05f to %.loc27_3.1 = call %Make.ref()
// CHECK:STDOUT:   assign %x.var, %Make.call
// CHECK:STDOUT:   %Tuple.ref.loc27: type = name_ref Tuple, file.%Tuple [concrete = constants.%const.05f]
// CHECK:STDOUT:   %x: ref %const.05f = wrapper_binding x, %x.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.bf2 = ref_binding_pattern x [concrete = constants.%x.patt]
// CHECK:STDOUT:     %x.var_patt: %pattern_type.bf2 = var_pattern %x.patt [concrete = constants.%x.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Destroy.facet.loc27_3.1: %Destroy.type = facet_value constants.%const.05f, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.6fc) [concrete = constants.%Destroy.facet.e5a]
// CHECK:STDOUT:   %.loc27_3.2: %Destroy.type = converted constants.%const.05f, %Destroy.facet.loc27_3.1 [concrete = constants.%Destroy.facet.e5a]
// CHECK:STDOUT:   %Destroy.facet.loc27_3.2: %Destroy.type = facet_value constants.%const.05f, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.6fc) [concrete = constants.%Destroy.facet.e5a]
// CHECK:STDOUT:   %.loc27_3.3: %Destroy.type = converted constants.%const.05f, %Destroy.facet.loc27_3.2 [concrete = constants.%Destroy.facet.e5a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%x.var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_9.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_9.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_9.3(%self.param: ref %tuple.type.050) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %tuple.elem0: ref %HasNonTrivialDestruction = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc21_9.1: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc21_9.1: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc21_9.1 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %Destroy.facet.loc21_9.2: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc21_9.2: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc21_9.2 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21_9.4(%self.param: ref %const.05f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_tuple_with_const_element.carbon = $nontrivial_tuple_with_const_element
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %const.85d: type = const_type %HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %tuple.type.ad0: type = tuple_type (type) [concrete]
// CHECK:STDOUT:   %tuple: %tuple.type.ad0 = tuple_value (%const.85d) [concrete]
// CHECK:STDOUT:   %tuple.type.ae8: type = tuple_type (%const.85d) [concrete]
// CHECK:STDOUT:   %pattern_type.28a: type = pattern_type %tuple.type.ae8 [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.type.bec: type = fn_type @const.as.DestroyImpl.impl.Op.2, @const.as.DestroyImpl.impl.734(%T.6c2) [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.f5d: %const.as.DestroyImpl.impl.Op.type.bec = struct_value () [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_9.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.717 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_9.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_9.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.883: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.ce3, @const.as.DestroyImpl.impl.734(%Destroy.facet.9e0) [concrete]
// CHECK:STDOUT:   %Destroy.facet.214: %Destroy.type = facet_value %const.85d, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.883) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.250: %SubobjectDestroy.type = facet_value %tuple.type.ae8, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.80b: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.250) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c19: %Destroy.type = facet_value %tuple.type.ae8, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.80b) [concrete]
// CHECK:STDOUT:   %x.patt: %pattern_type.28a = ref_binding_pattern x [concrete]
// CHECK:STDOUT:   %x.var_patt: %pattern_type.28a = var_pattern %x.patt [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.09c: @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op.type (%const.as.DestroyImpl.impl.Op.type.bec) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op (constants.%const.as.DestroyImpl.impl.Op.f5d)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.ce3 = impl_witness_table (%Core.import_ref.09c), @const.as.DestroyImpl.impl.734 [concrete]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc8_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Tuple.ref.loc10: %tuple.type.ad0 = name_ref Tuple, file.%Tuple [concrete = constants.%tuple]
// CHECK:STDOUT:   %Core.ref.loc10: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value constants.%tuple.type.ae8, (constants.%custom_witness.d60edf.4) [concrete = constants.%SubobjectDestroy.facet.250]
// CHECK:STDOUT:   %.loc10: %SubobjectDestroy.type = converted %Tuple.ref.loc10, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.250]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %x.var: ref %tuple.type.ae8 = var_storage %x.var_patt
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %.loc16_3.1: ref %tuple.type.ae8 = splice_block %x.var {}
// CHECK:STDOUT:   %Make.call: init %tuple.type.ae8 to %.loc16_3.1 = call %Make.ref()
// CHECK:STDOUT:   assign %x.var, %Make.call
// CHECK:STDOUT:   %.loc16_17.1: type = splice_block %.loc16_17.2 [concrete = constants.%tuple.type.ae8] {
// CHECK:STDOUT:     %Tuple.ref.loc16: %tuple.type.ad0 = name_ref Tuple, file.%Tuple [concrete = constants.%tuple]
// CHECK:STDOUT:     %.loc16_17.2: type = converted %Tuple.ref.loc16, constants.%tuple.type.ae8 [concrete = constants.%tuple.type.ae8]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %x: ref %tuple.type.ae8 = wrapper_binding x, %x.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.28a = ref_binding_pattern x [concrete = constants.%x.patt]
// CHECK:STDOUT:     %x.var_patt: %pattern_type.28a = var_pattern %x.patt [concrete = constants.%x.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Destroy.facet.loc16_3.1: %Destroy.type = facet_value constants.%tuple.type.ae8, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.80b) [concrete = constants.%Destroy.facet.c19]
// CHECK:STDOUT:   %.loc16_3.2: %Destroy.type = converted constants.%tuple.type.ae8, %Destroy.facet.loc16_3.1 [concrete = constants.%Destroy.facet.c19]
// CHECK:STDOUT:   %Destroy.facet.loc16_3.2: %Destroy.type = facet_value constants.%tuple.type.ae8, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.80b) [concrete = constants.%Destroy.facet.c19]
// CHECK:STDOUT:   %.loc16_3.3: %Destroy.type = converted constants.%tuple.type.ae8, %Destroy.facet.loc16_3.2 [concrete = constants.%Destroy.facet.c19]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%x.var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.3(%self.param: ref %const.85d) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.4(%self.param: ref %tuple.type.ae8) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %tuple.elem0: ref %const.85d = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc10_9.1: %Destroy.type = facet_value constants.%const.85d, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.883) [concrete = constants.%Destroy.facet.214]
// CHECK:STDOUT:   %.loc10_9.1: %Destroy.type = converted constants.%const.85d, %Destroy.facet.loc10_9.1 [concrete = constants.%Destroy.facet.214]
// CHECK:STDOUT:   %Destroy.facet.loc10_9.2: %Destroy.type = facet_value constants.%const.85d, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.883) [concrete = constants.%Destroy.facet.214]
// CHECK:STDOUT:   %.loc10_9.2: %Destroy.type = converted constants.%const.85d, %Destroy.facet.loc10_9.2 [concrete = constants.%Destroy.facet.214]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_const_adapter.carbon = $nontrivial_const_adapter
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Adapter: type = class_type @Adapter [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %const.b42: type = const_type %Adapter [concrete]
// CHECK:STDOUT:   %MakeConst.type: type = fn_type @MakeConst [concrete]
// CHECK:STDOUT:   %MakeConst: %MakeConst.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.type.bec: type = fn_type @const.as.DestroyImpl.impl.Op.2, @const.as.DestroyImpl.impl.734(%T.6c2) [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.f5d: %const.as.DestroyImpl.impl.Op.type.bec = struct_value () [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_9.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.717 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_9.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4e1: %SubobjectDestroy.type = facet_value %Adapter, (%custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_9.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.df9: %SubobjectDestroy.type = facet_value %const.b42, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ae5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.4e1) [concrete]
// CHECK:STDOUT:   %Destroy.facet.09f: %Destroy.type = facet_value %Adapter, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.ae5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e00: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.ce3, @const.as.DestroyImpl.impl.734(%Destroy.facet.09f) [concrete]
// CHECK:STDOUT:   %Destroy.facet.d75: %Destroy.type = facet_value %const.b42, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.e00) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.09c: @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op.type (%const.as.DestroyImpl.impl.Op.type.bec) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op (constants.%const.as.DestroyImpl.impl.Op.f5d)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.ce3 = impl_witness_table (%Core.import_ref.09c), @const.as.DestroyImpl.impl.734 [concrete]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc8_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Const.ref.loc14: type = name_ref Const, file.%Const [concrete = constants.%const.b42]
// CHECK:STDOUT:   %Core.ref.loc14: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Const.ref.loc14, (constants.%custom_witness.d60edf.4) [concrete = constants.%SubobjectDestroy.facet.df9]
// CHECK:STDOUT:   %.loc14: %SubobjectDestroy.type = converted %Const.ref.loc14, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.df9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeConst.ref: %MakeConst.type = name_ref MakeConst, file.%MakeConst.decl [concrete = constants.%MakeConst]
// CHECK:STDOUT:   %.loc20_13.1: ref %const.b42 = temporary_storage
// CHECK:STDOUT:   %MakeConst.call: init %const.b42 to %.loc20_13.1 = call %MakeConst.ref()
// CHECK:STDOUT:   %.loc20_13.2: ref %const.b42 = temporary %.loc20_13.1, %MakeConst.call
// CHECK:STDOUT:   %Destroy.facet.loc20_13.1: %Destroy.type = facet_value constants.%const.b42, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.e00) [concrete = constants.%Destroy.facet.d75]
// CHECK:STDOUT:   %.loc20_13.3: %Destroy.type = converted constants.%const.b42, %Destroy.facet.loc20_13.1 [concrete = constants.%Destroy.facet.d75]
// CHECK:STDOUT:   %Destroy.facet.loc20_13.2: %Destroy.type = facet_value constants.%const.b42, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.e00) [concrete = constants.%Destroy.facet.d75]
// CHECK:STDOUT:   %.loc20_13.4: %Destroy.type = converted constants.%const.b42, %Destroy.facet.loc20_13.2 [concrete = constants.%Destroy.facet.d75]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc20_13.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_9.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_9.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_9.3(%self.param: ref %Adapter) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc14_9.1: ref %HasNonTrivialDestruction = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc14_9.1: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc14_9.2: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc14_9.1 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %Destroy.facet.loc14_9.2: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc14_9.3: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc14_9.2 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc14_9.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_9.4(%self.param: ref %const.b42) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc14_9.1: ref %HasNonTrivialDestruction = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc14_9.1: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc14_9.2: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc14_9.1 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %Destroy.facet.loc14_9.2: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc14_9.3: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc14_9.2 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc14_9.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_const_class.carbon = $nontrivial_const_class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %const.85d: type = const_type %HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %MakeClass.type: type = fn_type @MakeClass [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %MakeClass: %MakeClass.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.type.bec: type = fn_type @const.as.DestroyImpl.impl.Op.2, @const.as.DestroyImpl.impl.734(%T.6c2) [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.f5d: %const.as.DestroyImpl.impl.Op.type.bec = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_9.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.717 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_9.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.e42: %SubobjectDestroy.type = facet_value %const.85d, (%custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.883: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.ce3, @const.as.DestroyImpl.impl.734(%Destroy.facet.9e0) [concrete]
// CHECK:STDOUT:   %Destroy.facet.214: %Destroy.type = facet_value %const.85d, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.883) [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.09c: @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op.type (%const.as.DestroyImpl.impl.Op.type.bec) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op (constants.%const.as.DestroyImpl.impl.Op.f5d)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.ce3 = impl_witness_table (%Core.import_ref.09c), @const.as.DestroyImpl.impl.734 [concrete]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc8_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Class.ref.loc10: type = name_ref Class, file.%Class [concrete = constants.%const.85d]
// CHECK:STDOUT:   %Core.ref.loc10: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Class.ref.loc10, (constants.%custom_witness.d60edf.3) [concrete = constants.%SubobjectDestroy.facet.e42]
// CHECK:STDOUT:   %.loc10: %SubobjectDestroy.type = converted %Class.ref.loc10, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.e42]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeClass.ref: %MakeClass.type = name_ref MakeClass, file.%MakeClass.decl [concrete = constants.%MakeClass]
// CHECK:STDOUT:   %.loc16_13.1: ref %const.85d = temporary_storage
// CHECK:STDOUT:   %MakeClass.call: init %const.85d to %.loc16_13.1 = call %MakeClass.ref()
// CHECK:STDOUT:   %.loc16_13.2: ref %const.85d = temporary %.loc16_13.1, %MakeClass.call
// CHECK:STDOUT:   %Destroy.facet.loc16_13.1: %Destroy.type = facet_value constants.%const.85d, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.883) [concrete = constants.%Destroy.facet.214]
// CHECK:STDOUT:   %.loc16_13.3: %Destroy.type = converted constants.%const.85d, %Destroy.facet.loc16_13.1 [concrete = constants.%Destroy.facet.214]
// CHECK:STDOUT:   %Destroy.facet.loc16_13.2: %Destroy.type = facet_value constants.%const.85d, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.883) [concrete = constants.%Destroy.facet.214]
// CHECK:STDOUT:   %.loc16_13.4: %Destroy.type = converted constants.%const.85d, %Destroy.facet.loc16_13.2 [concrete = constants.%Destroy.facet.214]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc16_13.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.3(%self.param: ref %const.85d) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_const_class_with_field.carbon = $nontrivial_const_class_with_field
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %C.elem: type = unbound_element_type %C, %HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.2bd: <witness> = impl_witness @C.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %struct_type.x.11f: type = struct_type {.x: %HasNonTrivialDestruction} [concrete]
// CHECK:STDOUT:   %const.13f: type = const_type %C [concrete]
// CHECK:STDOUT:   %MakeClass.type: type = fn_type @MakeClass [concrete]
// CHECK:STDOUT:   %MakeClass: %MakeClass.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.type.bec: type = fn_type @const.as.DestroyImpl.impl.Op.2, @const.as.DestroyImpl.impl.734(%T.6c2) [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.f5d: %const.as.DestroyImpl.impl.Op.type.bec = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc18_9.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.717 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.57b: %Destroy.type = facet_value %HasNonTrivialDestruction, (%DestroyImpl.impl_witness.d18, %custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc18_9.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc18_9.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.5: %SubobjectDestroy.WithSelf.Op.type.2cb159.5 = struct_value () [concrete]
// CHECK:STDOUT:   %const.85d: type = const_type %HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc18_9.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.6: %SubobjectDestroy.WithSelf.Op.type.2cb159.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.27b: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.ce3, @const.as.DestroyImpl.impl.734(%Destroy.facet.57b) [concrete]
// CHECK:STDOUT:   %Destroy.facet.73a: %Destroy.type = facet_value %const.85d, (%DestroyImpl.impl_witness.27b, %custom_witness.d60edf.5) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.28c: %SubobjectDestroy.type = facet_value %const.13f, (%custom_witness.d60edf.6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.508: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.2bd, %custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.aea: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.ce3, @const.as.DestroyImpl.impl.734(%Destroy.facet.508) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c0f: %Destroy.type = facet_value %const.13f, (%DestroyImpl.impl_witness.aea, %custom_witness.d60edf.6) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.import_ref.09c: @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op.type (%const.as.DestroyImpl.impl.Op.type.bec) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op (constants.%const.as.DestroyImpl.impl.Op.f5d)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.ce3 = impl_witness_table (%Core.import_ref.09c), @const.as.DestroyImpl.impl.734 [concrete]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc8_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Class.ref.loc18: type = name_ref Class, file.%Class [concrete = constants.%const.13f]
// CHECK:STDOUT:   %Core.ref.loc18: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Class.ref.loc18, (constants.%custom_witness.d60edf.6) [concrete = constants.%SubobjectDestroy.facet.28c]
// CHECK:STDOUT:   %.loc18: %SubobjectDestroy.type = converted %Class.ref.loc18, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.28c]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeClass.ref: %MakeClass.type = name_ref MakeClass, file.%MakeClass.decl [concrete = constants.%MakeClass]
// CHECK:STDOUT:   %.loc24_13.1: ref %const.13f = temporary_storage
// CHECK:STDOUT:   %MakeClass.call: init %const.13f to %.loc24_13.1 = call %MakeClass.ref()
// CHECK:STDOUT:   %.loc24_13.2: ref %const.13f = temporary %.loc24_13.1, %MakeClass.call
// CHECK:STDOUT:   %Destroy.facet.loc24_13.1: %Destroy.type = facet_value constants.%const.13f, (constants.%DestroyImpl.impl_witness.aea, constants.%custom_witness.d60edf.6) [concrete = constants.%Destroy.facet.c0f]
// CHECK:STDOUT:   %.loc24_13.3: %Destroy.type = converted constants.%const.13f, %Destroy.facet.loc24_13.1 [concrete = constants.%Destroy.facet.c0f]
// CHECK:STDOUT:   %Destroy.facet.loc24_13.2: %Destroy.type = facet_value constants.%const.13f, (constants.%DestroyImpl.impl_witness.aea, constants.%custom_witness.d60edf.6) [concrete = constants.%Destroy.facet.c0f]
// CHECK:STDOUT:   %.loc24_13.4: %Destroy.type = converted constants.%const.13f, %Destroy.facet.loc24_13.2 [concrete = constants.%Destroy.facet.c0f]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc24_13.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_9.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_9.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_9.3(%self.param: ref %struct_type.x.11f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc18_9.1: ref %HasNonTrivialDestruction = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc18_9.1: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%DestroyImpl.impl_witness.d18, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   %.loc18_9.2: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc18_9.1 [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   %Destroy.facet.loc18_9.2: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%DestroyImpl.impl_witness.d18, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   %.loc18_9.3: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc18_9.2 [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc18_9.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_9.4(%self.param: ref %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref: %C.elem = name_ref x, @C.%field_decl [concrete = @C.%field_decl]
// CHECK:STDOUT:   %.loc18_9.1: ref %HasNonTrivialDestruction = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc18_9.1: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%DestroyImpl.impl_witness.d18, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   %.loc18_9.2: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc18_9.1 [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   %Destroy.facet.loc18_9.2: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%DestroyImpl.impl_witness.d18, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   %.loc18_9.3: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc18_9.2 [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc18_9.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_9.5(%self.param: ref %const.13f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref: %C.elem = name_ref x, @C.%field_decl [concrete = @C.%field_decl]
// CHECK:STDOUT:   %.loc18_9.1: ref %const.85d = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc18_9.1: %Destroy.type = facet_value constants.%const.85d, (constants.%DestroyImpl.impl_witness.27b, constants.%custom_witness.d60edf.5) [concrete = constants.%Destroy.facet.73a]
// CHECK:STDOUT:   %.loc18_9.2: %Destroy.type = converted constants.%const.85d, %Destroy.facet.loc18_9.1 [concrete = constants.%Destroy.facet.73a]
// CHECK:STDOUT:   %Destroy.facet.loc18_9.2: %Destroy.type = facet_value constants.%const.85d, (constants.%DestroyImpl.impl_witness.27b, constants.%custom_witness.d60edf.5) [concrete = constants.%Destroy.facet.73a]
// CHECK:STDOUT:   %.loc18_9.3: %Destroy.type = converted constants.%const.85d, %Destroy.facet.loc18_9.2 [concrete = constants.%Destroy.facet.73a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc18_9.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_9.6(%self.param: ref %const.85d) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_const_generic.carbon = $nontrivial_const_generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %const.85d: type = const_type %HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %ptr.6b3: type = ptr_type %const.85d [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %pattern_type.96a: type = pattern_type %Destroy.type [concrete]
// CHECK:STDOUT:   %T.patt.4e8: %pattern_type.96a = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.92f: type = facet_access_type %T.6c2 [symbolic]
// CHECK:STDOUT:   %pattern_type.c94: type = pattern_type %T.as_type.92f [symbolic]
// CHECK:STDOUT:   %x.param_patt.798: %pattern_type.c94 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.909: %pattern_type.c94 = wrapper_binding_pattern x, %x.param_patt.798 [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.173: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%T.6c2) [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.type.bec: type = fn_type @const.as.DestroyImpl.impl.Op.2, @const.as.DestroyImpl.impl.734(%T.6c2) [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.f5d: %const.as.DestroyImpl.impl.Op.type.bec = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_9.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.717 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.18d: type = pattern_type %const.85d [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_9.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.e42: %SubobjectDestroy.type = facet_value %const.85d, (%custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %Destroy.facet.57b: %Destroy.type = facet_value %HasNonTrivialDestruction, (%DestroyImpl.impl_witness.d18, %custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.27b: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.ce3, @const.as.DestroyImpl.impl.734(%Destroy.facet.57b) [concrete]
// CHECK:STDOUT:   %Destroy.facet.73a: %Destroy.type = facet_value %const.85d, (%DestroyImpl.impl_witness.27b, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %x.param_patt.c9c: %pattern_type.18d = ref_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.fcb: %pattern_type.18d = wrapper_binding_pattern x, %x.param_patt.c9c [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.433: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.73a) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.09c: @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op.type (%const.as.DestroyImpl.impl.Op.type.bec) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op (constants.%const.as.DestroyImpl.impl.Op.f5d)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.ce3 = impl_witness_table (%Core.import_ref.09c), @const.as.DestroyImpl.impl.734 [concrete]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc8_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @DestroyGeneric(%T.loc8_20.2: %Destroy.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.specific_fn.loc13_7.2: <specific function> = specific_function constants.%SelfDestruct, @SelfDestruct(%T.loc8_20.1) [symbolic = %SelfDestruct.specific_fn.loc13_7.2 (constants.%SelfDestruct.specific_fn.173)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: ref @DestroyGeneric.%T.as_type.loc8_43.1 (%T.as_type.92f)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Core.ref.loc13: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %SelfDestruct.ref: %SelfDestruct.type = name_ref SelfDestruct, imports.%Core.SelfDestruct [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:     %x.ref: ref @DestroyGeneric.%T.as_type.loc8_43.1 (%T.as_type.92f) = name_ref x, %x
// CHECK:STDOUT:     %.loc13_21: @DestroyGeneric.%T.as_type.loc8_43.1 (%T.as_type.92f) = ref_tag %x.ref
// CHECK:STDOUT:     %.loc13_26.1: %Destroy.type = converted constants.%T.as_type.92f, constants.%T.6c2 [symbolic = %T.loc8_20.1 (constants.%T.6c2)]
// CHECK:STDOUT:     %.loc13_26.2: %Destroy.type = converted constants.%T.as_type.92f, constants.%T.6c2 [symbolic = %T.loc8_20.1 (constants.%T.6c2)]
// CHECK:STDOUT:     %SelfDestruct.specific_fn.loc13_7.1: <specific function> = specific_function %SelfDestruct.ref, @SelfDestruct(constants.%T.6c2) [symbolic = %SelfDestruct.specific_fn.loc13_7.2 (constants.%SelfDestruct.specific_fn.173)]
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.loc13_7.1(%x.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test(%p.param: %ptr.6b3) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Class.ref.loc19: type = name_ref Class, file.%Class [concrete = constants.%const.85d]
// CHECK:STDOUT:   %Core.ref.loc19: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Class.ref.loc19, (constants.%custom_witness.d60edf.3) [concrete = constants.%SubobjectDestroy.facet.e42]
// CHECK:STDOUT:   %.loc19: %SubobjectDestroy.type = converted %Class.ref.loc19, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.e42]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_9.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_9.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_9.3(%self.param: ref %const.85d) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @DestroyGeneric(constants.%T.6c2) {
// CHECK:STDOUT:   %T.patt.loc8_20.2 => constants.%T.patt.4e8
// CHECK:STDOUT:   %T.loc8_20.1 => constants.%T.6c2
// CHECK:STDOUT:   %T.as_type.loc8_43.1 => constants.%T.as_type.92f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.c94
// CHECK:STDOUT:   %x.param_patt.loc8_41.2 => constants.%x.param_patt.798
// CHECK:STDOUT:   %x.patt.loc8_41.2 => constants.%x.patt.909
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @DestroyGeneric(constants.%Destroy.facet.73a) {
// CHECK:STDOUT:   %T.patt.loc8_20.2 => constants.%T.patt.4e8
// CHECK:STDOUT:   %T.loc8_20.1 => constants.%Destroy.facet.73a
// CHECK:STDOUT:   %T.as_type.loc8_43.1 => constants.%const.85d
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.18d
// CHECK:STDOUT:   %x.param_patt.loc8_41.2 => constants.%x.param_patt.c9c
// CHECK:STDOUT:   %x.patt.loc8_41.2 => constants.%x.patt.fcb
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.357
// CHECK:STDOUT:   %SelfDestruct.specific_fn.loc13_7.2 => constants.%SelfDestruct.specific_fn.433
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_const_partial.carbon = $nontrivial_const_partial
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Base.elem: type = unbound_element_type %Base, %HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %struct_type.x.11f: type = struct_type {.x: %HasNonTrivialDestruction} [concrete]
// CHECK:STDOUT:   %.edf: type = partial_type %Base [concrete]
// CHECK:STDOUT:   %const.6cc: type = const_type %.edf [concrete]
// CHECK:STDOUT:   %MakeConst.type: type = fn_type @MakeConst [concrete]
// CHECK:STDOUT:   %MakeConst: %MakeConst.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.type.bec: type = fn_type @const.as.DestroyImpl.impl.Op.2, @const.as.DestroyImpl.impl.734(%T.6c2) [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.f5d: %const.as.DestroyImpl.impl.Op.type.bec = struct_value () [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_9.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.717 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_9.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.872: %SubobjectDestroy.type = facet_value %.edf, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_9.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.5: %SubobjectDestroy.WithSelf.Op.type.2cb159.5 = struct_value () [concrete]
// CHECK:STDOUT:   %const.82d: type = const_type %Base [concrete]
// CHECK:STDOUT:   %.67d: type = partial_type %const.82d [concrete]
// CHECK:STDOUT:   %const.85d: type = const_type %HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_9.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.6: %SubobjectDestroy.WithSelf.Op.type.2cb159.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.883: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.ce3, @const.as.DestroyImpl.impl.734(%Destroy.facet.9e0) [concrete]
// CHECK:STDOUT:   %Destroy.facet.214: %Destroy.type = facet_value %const.85d, (%custom_witness.d60edf.5, %DestroyImpl.impl_witness.883) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.30e: %SubobjectDestroy.type = facet_value %const.6cc, (%custom_witness.d60edf.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ead: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.872) [concrete]
// CHECK:STDOUT:   %Destroy.facet.f73: %Destroy.type = facet_value %.edf, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.ead) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.65e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.ce3, @const.as.DestroyImpl.impl.734(%Destroy.facet.f73) [concrete]
// CHECK:STDOUT:   %Destroy.facet.663: %Destroy.type = facet_value %const.6cc, (%custom_witness.d60edf.6, %DestroyImpl.impl_witness.65e) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.09c: @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op.type (%const.as.DestroyImpl.impl.Op.type.bec) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op (constants.%const.as.DestroyImpl.impl.Op.f5d)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.ce3 = impl_witness_table (%Core.import_ref.09c), @const.as.DestroyImpl.impl.734 [concrete]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc8_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Const.ref.loc14: type = name_ref Const, file.%Const [concrete = constants.%const.6cc]
// CHECK:STDOUT:   %Core.ref.loc14: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Const.ref.loc14, (constants.%custom_witness.d60edf.6) [concrete = constants.%SubobjectDestroy.facet.30e]
// CHECK:STDOUT:   %.loc14: %SubobjectDestroy.type = converted %Const.ref.loc14, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.30e]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeConst.ref: %MakeConst.type = name_ref MakeConst, file.%MakeConst.decl [concrete = constants.%MakeConst]
// CHECK:STDOUT:   %.loc20_13.1: ref %const.6cc = temporary_storage
// CHECK:STDOUT:   %MakeConst.call: init %const.6cc to %.loc20_13.1 = call %MakeConst.ref()
// CHECK:STDOUT:   %.loc20_13.2: ref %const.6cc = temporary %.loc20_13.1, %MakeConst.call
// CHECK:STDOUT:   %Destroy.facet.loc20_13.1: %Destroy.type = facet_value constants.%const.6cc, (constants.%custom_witness.d60edf.6, constants.%DestroyImpl.impl_witness.65e) [concrete = constants.%Destroy.facet.663]
// CHECK:STDOUT:   %.loc20_13.3: %Destroy.type = converted constants.%const.6cc, %Destroy.facet.loc20_13.1 [concrete = constants.%Destroy.facet.663]
// CHECK:STDOUT:   %Destroy.facet.loc20_13.2: %Destroy.type = facet_value constants.%const.6cc, (constants.%custom_witness.d60edf.6, constants.%DestroyImpl.impl_witness.65e) [concrete = constants.%Destroy.facet.663]
// CHECK:STDOUT:   %.loc20_13.4: %Destroy.type = converted constants.%const.6cc, %Destroy.facet.loc20_13.2 [concrete = constants.%Destroy.facet.663]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc20_13.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_9.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_9.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_9.3(%self.param: ref %struct_type.x.11f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc14_9.1: ref %HasNonTrivialDestruction = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc14_9.1: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc14_9.2: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc14_9.1 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %Destroy.facet.loc14_9.2: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc14_9.3: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc14_9.2 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc14_9.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_9.4(%self.param: ref %.edf) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref: %Base.elem = name_ref x, @Base.%field_decl [concrete = @Base.%field_decl]
// CHECK:STDOUT:   %.loc14_9.1: ref %HasNonTrivialDestruction = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc14_9.1: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc14_9.2: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc14_9.1 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %Destroy.facet.loc14_9.2: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%custom_witness.d60edf.2, constants.%DestroyImpl.impl_witness.d18) [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   %.loc14_9.3: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc14_9.2 [concrete = constants.%Destroy.facet.9e0]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc14_9.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_9.5(%self.param: ref %const.6cc) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref: %Base.elem = name_ref x, @Base.%field_decl [concrete = @Base.%field_decl]
// CHECK:STDOUT:   %.loc14_9.1: ref %.67d = as_compatible %self.param
// CHECK:STDOUT:   %.loc14_9.2: ref %.67d = converted %self.param, %.loc14_9.1
// CHECK:STDOUT:   %.loc14_9.3: ref %const.85d = class_element_access %.loc14_9.2, element0
// CHECK:STDOUT:   %Destroy.facet.loc14_9.1: %Destroy.type = facet_value constants.%const.85d, (constants.%custom_witness.d60edf.5, constants.%DestroyImpl.impl_witness.883) [concrete = constants.%Destroy.facet.214]
// CHECK:STDOUT:   %.loc14_9.4: %Destroy.type = converted constants.%const.85d, %Destroy.facet.loc14_9.1 [concrete = constants.%Destroy.facet.214]
// CHECK:STDOUT:   %Destroy.facet.loc14_9.2: %Destroy.type = facet_value constants.%const.85d, (constants.%custom_witness.d60edf.5, constants.%DestroyImpl.impl_witness.883) [concrete = constants.%Destroy.facet.214]
// CHECK:STDOUT:   %.loc14_9.5: %Destroy.type = converted constants.%const.85d, %Destroy.facet.loc14_9.2 [concrete = constants.%Destroy.facet.214]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc14_9.3)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_9.6(%self.param: ref %const.85d) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_const_dynamic_class.carbon = $nontrivial_const_dynamic_class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %NonTrivialDynamicClass: type = class_type @NonTrivialDynamicClass [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d83: <witness> = impl_witness @NonTrivialDynamicClass.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %struct_type.vptr: type = struct_type {.<vptr>: %ptr.454} [concrete]
// CHECK:STDOUT:   %const.a62: type = const_type %NonTrivialDynamicClass [concrete]
// CHECK:STDOUT:   %MakeClass.type: type = fn_type @MakeClass [concrete]
// CHECK:STDOUT:   %MakeClass: %MakeClass.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.type.bec: type = fn_type @const.as.DestroyImpl.impl.Op.2, @const.as.DestroyImpl.impl.734(%T.6c2) [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.f5d: %const.as.DestroyImpl.impl.Op.type.bec = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_9.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_9.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.297: %SubobjectDestroy.type = facet_value %const.a62, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %Destroy.facet.74c: %Destroy.type = facet_value %NonTrivialDynamicClass, (%DestroyImpl.impl_witness.d83, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.842: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.ce3, @const.as.DestroyImpl.impl.734(%Destroy.facet.74c) [concrete]
// CHECK:STDOUT:   %Destroy.facet.9d5: %Destroy.type = facet_value %const.a62, (%DestroyImpl.impl_witness.842, %custom_witness.d60edf.4) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.09c: @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op.type (%const.as.DestroyImpl.impl.Op.type.bec) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op (constants.%const.as.DestroyImpl.impl.Op.f5d)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.ce3 = impl_witness_table (%Core.import_ref.09c), @const.as.DestroyImpl.impl.734 [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @NonTrivialDynamicClass.vtable {
// CHECK:STDOUT:   @NonTrivialDynamicClass.%NonTrivialDynamicClass.F.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Class.ref.loc16: type = name_ref Class, file.%Class [concrete = constants.%const.a62]
// CHECK:STDOUT:   %Core.ref.loc16: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Class.ref.loc16, (constants.%custom_witness.d60edf.4) [concrete = constants.%SubobjectDestroy.facet.297]
// CHECK:STDOUT:   %.loc16: %SubobjectDestroy.type = converted %Class.ref.loc16, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.297]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeClass.ref: %MakeClass.type = name_ref MakeClass, file.%MakeClass.decl [concrete = constants.%MakeClass]
// CHECK:STDOUT:   %.loc22_13.1: ref %const.a62 = temporary_storage
// CHECK:STDOUT:   %MakeClass.call: init %const.a62 to %.loc22_13.1 = call %MakeClass.ref()
// CHECK:STDOUT:   %.loc22_13.2: ref %const.a62 = temporary %.loc22_13.1, %MakeClass.call
// CHECK:STDOUT:   %Destroy.facet.loc22_13.1: %Destroy.type = facet_value constants.%const.a62, (constants.%DestroyImpl.impl_witness.842, constants.%custom_witness.d60edf.4) [concrete = constants.%Destroy.facet.9d5]
// CHECK:STDOUT:   %.loc22_13.3: %Destroy.type = converted constants.%const.a62, %Destroy.facet.loc22_13.1 [concrete = constants.%Destroy.facet.9d5]
// CHECK:STDOUT:   %Destroy.facet.loc22_13.2: %Destroy.type = facet_value constants.%const.a62, (constants.%DestroyImpl.impl_witness.842, constants.%custom_witness.d60edf.4) [concrete = constants.%Destroy.facet.9d5]
// CHECK:STDOUT:   %.loc22_13.4: %Destroy.type = converted constants.%const.a62, %Destroy.facet.loc22_13.2 [concrete = constants.%Destroy.facet.9d5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc22_13.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_9.1(%self.param: ref %ptr.454) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_9.2(%self.param: ref %struct_type.vptr) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_9.3(%self.param: ref %NonTrivialDynamicClass) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_9.4(%self.param: ref %const.a62) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_nontrivial_const_abstract_class.carbon = $fail_nontrivial_const_abstract_class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %NonTrivialAbstract: type = class_type @NonTrivialAbstract [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %const.e27: type = const_type %NonTrivialAbstract [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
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
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Const.ref.loc22: type = name_ref Const, file.%Const [concrete = constants.%const.e27]
// CHECK:STDOUT:   %Core.ref.loc22: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %x.var: ref <error> = var_storage %x.var_patt [concrete = <error>]
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %Make.call: init <error> = call %Make.ref()
// CHECK:STDOUT:   assign %x.var, <error>
// CHECK:STDOUT:   %Const.ref.loc65: type = name_ref Const, file.%Const [concrete = constants.%const.e27]
// CHECK:STDOUT:   %x: <error> = wrapper_binding x, <error> [concrete = <error>]
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: <error> = ref_binding_pattern x [concrete = <error>]
// CHECK:STDOUT:     %x.var_patt: <error> = var_pattern %x.patt [concrete = <error>]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_const_class_derived_from_nontrivial_abstract.carbon = $nontrivial_const_class_derived_from_nontrivial_abstract
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %NonTrivialAbstract: type = class_type @NonTrivialAbstract [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b85: <witness> = impl_witness @NonTrivialAbstract.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %NonTrivialAbstract.as.DestroyImpl.impl.Op.type.4d7fbb.1: type = fn_type @NonTrivialAbstract.as.DestroyImpl.impl.Op.loc5_24.1 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %NonTrivialAbstract.as.DestroyImpl.impl.Op.85f12c.1: %NonTrivialAbstract.as.DestroyImpl.impl.Op.type.4d7fbb.1 = struct_value () [concrete]
// CHECK:STDOUT:   %DestroyImpl.facet.d38: %DestroyImpl.type = facet_value %NonTrivialAbstract, (%DestroyImpl.impl_witness.b85) [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.475: type = fn_type @DestroyImpl.WithSelf.Op, @DestroyImpl.WithSelf(%DestroyImpl.facet.d38) [concrete]
// CHECK:STDOUT:   %NonTrivialAbstract.as.DestroyImpl.impl.Op.type.4d7fbb.2: type = fn_type @NonTrivialAbstract.as.DestroyImpl.impl.Op.loc5_24.2 [concrete]
// CHECK:STDOUT:   %NonTrivialAbstract.as.DestroyImpl.impl.Op.85f12c.2: %NonTrivialAbstract.as.DestroyImpl.impl.Op.type.4d7fbb.2 = struct_value () [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %Derived.elem: type = unbound_element_type %Derived, %NonTrivialAbstract [concrete]
// CHECK:STDOUT:   %const.bdc: type = const_type %Derived [concrete]
// CHECK:STDOUT:   %MakeClass.type: type = fn_type @MakeClass [concrete]
// CHECK:STDOUT:   %MakeClass: %MakeClass.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %.d8e: type = partial_type %NonTrivialAbstract [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.type.bec: type = fn_type @const.as.DestroyImpl.impl.Op.2, @const.as.DestroyImpl.impl.734(%T.6c2) [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.f5d: %const.as.DestroyImpl.impl.Op.type.bec = struct_value () [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc18_9.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %.908: type = fn_type_with_self_type %DestroyImpl.WithSelf.Op.type.475, %DestroyImpl.facet.d38 [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d9e: %SubobjectDestroy.type = facet_value %Derived, (%custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc18_9.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %const.e27: type = const_type %NonTrivialAbstract [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.3c9: %SubobjectDestroy.type = facet_value %const.bdc, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b5c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d9e) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e9f: %Destroy.type = facet_value %Derived, (%DestroyImpl.impl_witness.b5c, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.bc1: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.ce3, @const.as.DestroyImpl.impl.734(%Destroy.facet.e9f) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e6a: %Destroy.type = facet_value %const.bdc, (%DestroyImpl.impl_witness.bc1, %custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.import_ref.09c: @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op.type (%const.as.DestroyImpl.impl.Op.type.bec) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op (constants.%const.as.DestroyImpl.impl.Op.f5d)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.ce3 = impl_witness_table (%Core.import_ref.09c), @const.as.DestroyImpl.impl.734 [concrete]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Class.ref.loc18: type = name_ref Class, file.%Class [concrete = constants.%const.bdc]
// CHECK:STDOUT:   %Core.ref.loc18: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Class.ref.loc18, (constants.%custom_witness.d60edf.4) [concrete = constants.%SubobjectDestroy.facet.3c9]
// CHECK:STDOUT:   %.loc18: %SubobjectDestroy.type = converted %Class.ref.loc18, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.3c9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeClass.ref: %MakeClass.type = name_ref MakeClass, file.%MakeClass.decl [concrete = constants.%MakeClass]
// CHECK:STDOUT:   %.loc24_13.1: ref %const.bdc = temporary_storage
// CHECK:STDOUT:   %MakeClass.call: init %const.bdc to %.loc24_13.1 = call %MakeClass.ref()
// CHECK:STDOUT:   %.loc24_13.2: ref %const.bdc = temporary %.loc24_13.1, %MakeClass.call
// CHECK:STDOUT:   %Destroy.facet.loc24_13.1: %Destroy.type = facet_value constants.%const.bdc, (constants.%DestroyImpl.impl_witness.bc1, constants.%custom_witness.d60edf.4) [concrete = constants.%Destroy.facet.e6a]
// CHECK:STDOUT:   %.loc24_13.3: %Destroy.type = converted constants.%const.bdc, %Destroy.facet.loc24_13.1 [concrete = constants.%Destroy.facet.e6a]
// CHECK:STDOUT:   %Destroy.facet.loc24_13.2: %Destroy.type = facet_value constants.%const.bdc, (constants.%DestroyImpl.impl_witness.bc1, constants.%custom_witness.d60edf.4) [concrete = constants.%Destroy.facet.e6a]
// CHECK:STDOUT:   %.loc24_13.4: %Destroy.type = converted constants.%const.bdc, %Destroy.facet.loc24_13.2 [concrete = constants.%Destroy.facet.e6a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc24_13.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_9.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_9.2(%self.param: ref %.d8e) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_9.3(%self.param: ref %Derived) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %base.ref: %Derived.elem = name_ref base, @Derived.%.loc10 [concrete = @Derived.%.loc10]
// CHECK:STDOUT:   %.loc18_9.1: ref %NonTrivialAbstract = class_element_access %self.param, element0
// CHECK:STDOUT:   %impl.elem0: %.908 = impl_witness_access constants.%DestroyImpl.impl_witness.b85, element0 [concrete = constants.%NonTrivialAbstract.as.DestroyImpl.impl.Op.85f12c.2]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc18_9.1, %impl.elem0
// CHECK:STDOUT:   %Op.ref: %NonTrivialAbstract.as.DestroyImpl.impl.Op.type.4d7fbb.1 = name_ref Op, @NonTrivialAbstract.as.DestroyImpl.impl.%NonTrivialAbstract.as.DestroyImpl.impl.Op.decl.loc5_24.1 [concrete = constants.%NonTrivialAbstract.as.DestroyImpl.impl.Op.85f12c.1]
// CHECK:STDOUT:   %NonTrivialAbstract.as.DestroyImpl.impl.Op.bound: <bound method> = bound_method %.loc18_9.1, %Op.ref
// CHECK:STDOUT:   %.loc18_9.2: %NonTrivialAbstract = acquire_value %.loc18_9.1
// CHECK:STDOUT:   %NonTrivialAbstract.as.DestroyImpl.impl.Op.call: init %empty_tuple.type = call %NonTrivialAbstract.as.DestroyImpl.impl.Op.bound(%.loc18_9.2)
// CHECK:STDOUT:   %.loc18_9.3: ref %.d8e = as_compatible %.loc18_9.1
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_9.4(%self.param: ref %const.bdc) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %base.ref: %Derived.elem = name_ref base, @Derived.%.loc10 [concrete = @Derived.%.loc10]
// CHECK:STDOUT:   %.loc18_9.1: ref %const.e27 = class_element_access %self.param, element0
// CHECK:STDOUT:   %.loc18_9.2: ref %NonTrivialAbstract = as_compatible %.loc18_9.1
// CHECK:STDOUT:   %impl.elem0: %.908 = impl_witness_access constants.%DestroyImpl.impl_witness.b85, element0 [concrete = constants.%NonTrivialAbstract.as.DestroyImpl.impl.Op.85f12c.2]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc18_9.2, %impl.elem0
// CHECK:STDOUT:   %Op.ref: %NonTrivialAbstract.as.DestroyImpl.impl.Op.type.4d7fbb.1 = name_ref Op, @NonTrivialAbstract.as.DestroyImpl.impl.%NonTrivialAbstract.as.DestroyImpl.impl.Op.decl.loc5_24.1 [concrete = constants.%NonTrivialAbstract.as.DestroyImpl.impl.Op.85f12c.1]
// CHECK:STDOUT:   %NonTrivialAbstract.as.DestroyImpl.impl.Op.bound: <bound method> = bound_method %.loc18_9.2, %Op.ref
// CHECK:STDOUT:   %.loc18_9.3: %NonTrivialAbstract = acquire_value %.loc18_9.2
// CHECK:STDOUT:   %NonTrivialAbstract.as.DestroyImpl.impl.Op.call: init %empty_tuple.type = call %NonTrivialAbstract.as.DestroyImpl.impl.Op.bound(%.loc18_9.3)
// CHECK:STDOUT:   %.loc18_9.4: ref %.d8e = as_compatible %.loc18_9.1
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
