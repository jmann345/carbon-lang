// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/array.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/custom_witness/destruction/nontrivial/arrays.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/custom_witness/destruction/nontrivial/arrays.carbon

// TODO: builtin array type destruction should be trivial, and defer to
// `Core.Array as Core.Destroy`.

// --- types.carbon
library "[[@TEST_NAME]]";

// `HasNonTrivialDestruction.(SubobjectDestroy.Op)` is a no-op because it
// doesn't have any fields that require it to be non-trivial.
class HasNonTrivialDestruction {
  impl as Core.DestroyImpl {
    fn Op(unused self) {}
  }
}

// --- nontrivial_one_element.carbon
library "[[@TEST_NAME]]";

import library "types";

alias Array = array(HasNonTrivialDestruction, 1);
fn MakeArray() -> Array;

fn Test() {
  //@dump-sem-ir-begin
  Array as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Array as Core.Destroy;

  //@dump-sem-ir-begin
  MakeArray();
  //@dump-sem-ir-end
}

// --- nontrivial_multiple_elements.carbon
library "[[@TEST_NAME]]";

import library "types";

alias Array = array(HasNonTrivialDestruction, 2);
fn MakeArray() -> Array;

fn Test() {
  //@dump-sem-ir-begin
  Array as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Array as Core.Destroy;

  //@dump-sem-ir-begin
  MakeArray();
  //@dump-sem-ir-end
}

// --- nontrivial_array_of_array_one_element_both.carbon
library "[[@TEST_NAME]]";

import library "types";

alias Array = array(array(HasNonTrivialDestruction, 1), 1);
fn MakeArray() -> Array;

fn Test() {
  //@dump-sem-ir-begin
  Array as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Array as Core.Destroy;

  //@dump-sem-ir-begin
  MakeArray();
  //@dump-sem-ir-end
}

// --- nontrivial_array_of_array_one_element_inner.carbon
library "[[@TEST_NAME]]";

import library "types";

alias Array = array(array(HasNonTrivialDestruction, 1), 4);
fn MakeArray() -> Array;

fn Test() {
  //@dump-sem-ir-begin
  Array as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Array as Core.Destroy;

  //@dump-sem-ir-begin
  MakeArray();
  //@dump-sem-ir-end
}

// --- nontrivial_array_of_array_one_element_outer.carbon
library "[[@TEST_NAME]]";

import library "types";

alias Array = array(array(HasNonTrivialDestruction, 4), 1);
fn MakeArray() -> Array;

fn Test() {
  //@dump-sem-ir-begin
  Array as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Array as Core.Destroy;

  //@dump-sem-ir-begin
  MakeArray();
  //@dump-sem-ir-end
}

// --- nontrivial_array_of_array_multiple_elements_both.carbon
library "[[@TEST_NAME]]";

import library "types";

alias Array = array(array(HasNonTrivialDestruction, 4), 43);
fn MakeArray() -> Array;

fn Test() {
  //@dump-sem-ir-begin
  Array as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Array as Core.Destroy;

  //@dump-sem-ir-begin
  MakeArray();
  //@dump-sem-ir-end
}

// --- nontrivial_array_adapter_one_element.carbon
library "[[@TEST_NAME]]";

// Not in `adapters.carbon`, since that file uses a smaller `min_prelude` than arrays.

import library "types";

class Adapter {
  adapt array(HasNonTrivialDestruction, 1);
}

fn MakeAdapter() -> Adapter;

fn Test() {
  //@dump-sem-ir-begin
  Adapter as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Adapter as Core.Destroy;

  //@dump-sem-ir-begin
  MakeAdapter();
  //@dump-sem-ir-end
}

// --- nontrivial_array_adapter_multiple_elements.carbon
library "[[@TEST_NAME]]";

// Not in `adapters.carbon`, since that file uses a smaller `min_prelude` than arrays.

import library "types";

class Adapter {
  adapt array(HasNonTrivialDestruction, 3);
}

fn MakeAdapter() -> Adapter;

fn Test() {
  //@dump-sem-ir-begin
  Adapter as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Adapter as Core.Destroy;

  //@dump-sem-ir-begin
  MakeAdapter();
  //@dump-sem-ir-end
}

// --- nontrivial_const_array_one_element.carbon
library "[[@TEST_NAME]]";

// Not in `const.carbon`, since that file uses a smaller `min_prelude` than arrays.

import library "types";

alias Array = const array(HasNonTrivialDestruction, 1);
fn MakeArray() -> Array;

fn Test() {
  //@dump-sem-ir-begin
  Array as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Array as Core.Destroy;

  //@dump-sem-ir-begin
  MakeArray();
  //@dump-sem-ir-end
}

// --- nontrivial_const_array_multiple_elements.carbon
library "[[@TEST_NAME]]";

// Not in `consnt.carbon`, since that file uses a smaller `min_prelude` than arrays.

import library "types";

alias Array = const array(HasNonTrivialDestruction, 4);
fn MakeArray() -> Array;

fn Test() {
  //@dump-sem-ir-begin
  Array as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Array as Core.Destroy;

  //@dump-sem-ir-begin
  MakeArray();
  //@dump-sem-ir-end
}

// --- nontrivial_array_of_const_one_element.carbon
library "[[@TEST_NAME]]";

// Not in `const.carbon`, since that file uses a smaller `min_prelude` than arrays.

import library "types";

alias Array = array(const HasNonTrivialDestruction, 1);
fn MakeArray() -> Array;

fn Test() {
  //@dump-sem-ir-begin
  Array as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Array as Core.Destroy;

  //@dump-sem-ir-begin
  MakeArray();
  //@dump-sem-ir-end
}

// --- nontrivial_array_of_const_multiple_elements.carbon
library "[[@TEST_NAME]]";

// Not in `const.carbon`, since that file uses a smaller `min_prelude` than arrays.

import library "types";

alias Array = array(const HasNonTrivialDestruction, 6);
fn MakeArray() -> Array;

fn Test() {
  //@dump-sem-ir-begin
  Array as Core.SubobjectDestroy;
  //@dump-sem-ir-end

  Array as Core.Destroy;

  //@dump-sem-ir-begin
  MakeArray();
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- nontrivial_one_element.carbon = $nontrivial_one_element
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Array.type: type = parameterized_class_name_type @Array [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Array.generic: %Array.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.5b4: Core.IntLiteral = symbolic_binding N, 1 [symbolic]
// CHECK:STDOUT:   %Array.1a9: type = class_type @Array, @Array(%HasNonTrivialDestruction, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %MakeArray.type: type = fn_type @MakeArray [concrete]
// CHECK:STDOUT:   %MakeArray: %MakeArray.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_9.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.717 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_9.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.17d: %SubobjectDestroy.type = facet_value %Array.1a9, (%custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.type.927: type = fn_type @Array.as.DestroyImpl.impl.Op.3, @Array.as.DestroyImpl.impl.b84(%T.6c2, %N.5b4) [symbolic]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.70e: %Array.as.DestroyImpl.impl.Op.type.927 = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b15: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.1c5, @Array.as.DestroyImpl.impl.b84(%Destroy.facet.9e0, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7f6: %Destroy.type = facet_value %Array.1a9, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.b15) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Array = %Core.Array
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Array: %Array.type = import_ref Core//prelude/parts/array, Array, loaded [concrete = constants.%Array.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc7_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.import_ref.2f34: @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op.type (%Array.as.DestroyImpl.impl.Op.type.927) = import_ref Core//prelude/parts/array, loc{{\d+_\d+}}, loaded [symbolic = @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op (constants.%Array.as.DestroyImpl.impl.Op.70e)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.1c5 = impl_witness_table (%Core.import_ref.2f34), @Array.as.DestroyImpl.impl.b84 [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Array.ref.loc10: type = name_ref Array, file.%Array.loc5_7 [concrete = constants.%Array.1a9]
// CHECK:STDOUT:   %Core.ref.loc10: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Array.ref.loc10, (constants.%custom_witness.d60edf.3) [concrete = constants.%SubobjectDestroy.facet.17d]
// CHECK:STDOUT:   %.loc10: %SubobjectDestroy.type = converted %Array.ref.loc10, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.17d]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeArray.ref: %MakeArray.type = name_ref MakeArray, file.%MakeArray.decl [concrete = constants.%MakeArray]
// CHECK:STDOUT:   %.loc16_13.1: ref %Array.1a9 = temporary_storage
// CHECK:STDOUT:   %MakeArray.call: init %Array.1a9 to %.loc16_13.1 = call %MakeArray.ref()
// CHECK:STDOUT:   %.loc16_13.2: ref %Array.1a9 = temporary %.loc16_13.1, %MakeArray.call
// CHECK:STDOUT:   %Destroy.facet.loc16_13.1: %Destroy.type = facet_value constants.%Array.1a9, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.b15) [concrete = constants.%Destroy.facet.7f6]
// CHECK:STDOUT:   %.loc16_13.3: %Destroy.type = converted constants.%Array.1a9, %Destroy.facet.loc16_13.1 [concrete = constants.%Destroy.facet.7f6]
// CHECK:STDOUT:   %Destroy.facet.loc16_13.2: %Destroy.type = facet_value constants.%Array.1a9, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.b15) [concrete = constants.%Destroy.facet.7f6]
// CHECK:STDOUT:   %.loc16_13.4: %Destroy.type = converted constants.%Array.1a9, %Destroy.facet.loc16_13.2 [concrete = constants.%Destroy.facet.7f6]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc16_13.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.3(%self.param: ref %Array.1a9) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_multiple_elements.carbon = $nontrivial_multiple_elements
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %Array.type: type = parameterized_class_name_type @Array [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Array.generic: %Array.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.5b4: Core.IntLiteral = symbolic_binding N, 1 [symbolic]
// CHECK:STDOUT:   %Array.0e1: type = class_type @Array, @Array(%HasNonTrivialDestruction, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %MakeArray.type: type = fn_type @MakeArray [concrete]
// CHECK:STDOUT:   %MakeArray: %MakeArray.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_9.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.717 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_9.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.20a: %SubobjectDestroy.type = facet_value %Array.0e1, (%custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.type.927: type = fn_type @Array.as.DestroyImpl.impl.Op.3, @Array.as.DestroyImpl.impl.b84(%T.6c2, %N.5b4) [symbolic]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.70e: %Array.as.DestroyImpl.impl.Op.type.927 = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.391: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.1c5, @Array.as.DestroyImpl.impl.b84(%Destroy.facet.9e0, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %Destroy.facet.404: %Destroy.type = facet_value %Array.0e1, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.391) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Array = %Core.Array
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Array: %Array.type = import_ref Core//prelude/parts/array, Array, loaded [concrete = constants.%Array.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc7_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.import_ref.2f34: @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op.type (%Array.as.DestroyImpl.impl.Op.type.927) = import_ref Core//prelude/parts/array, loc{{\d+_\d+}}, loaded [symbolic = @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op (constants.%Array.as.DestroyImpl.impl.Op.70e)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.1c5 = impl_witness_table (%Core.import_ref.2f34), @Array.as.DestroyImpl.impl.b84 [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Array.ref.loc10: type = name_ref Array, file.%Array.loc5_7 [concrete = constants.%Array.0e1]
// CHECK:STDOUT:   %Core.ref.loc10: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Array.ref.loc10, (constants.%custom_witness.d60edf.3) [concrete = constants.%SubobjectDestroy.facet.20a]
// CHECK:STDOUT:   %.loc10: %SubobjectDestroy.type = converted %Array.ref.loc10, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.20a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeArray.ref: %MakeArray.type = name_ref MakeArray, file.%MakeArray.decl [concrete = constants.%MakeArray]
// CHECK:STDOUT:   %.loc16_13.1: ref %Array.0e1 = temporary_storage
// CHECK:STDOUT:   %MakeArray.call: init %Array.0e1 to %.loc16_13.1 = call %MakeArray.ref()
// CHECK:STDOUT:   %.loc16_13.2: ref %Array.0e1 = temporary %.loc16_13.1, %MakeArray.call
// CHECK:STDOUT:   %Destroy.facet.loc16_13.1: %Destroy.type = facet_value constants.%Array.0e1, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.391) [concrete = constants.%Destroy.facet.404]
// CHECK:STDOUT:   %.loc16_13.3: %Destroy.type = converted constants.%Array.0e1, %Destroy.facet.loc16_13.1 [concrete = constants.%Destroy.facet.404]
// CHECK:STDOUT:   %Destroy.facet.loc16_13.2: %Destroy.type = facet_value constants.%Array.0e1, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.391) [concrete = constants.%Destroy.facet.404]
// CHECK:STDOUT:   %.loc16_13.4: %Destroy.type = converted constants.%Array.0e1, %Destroy.facet.loc16_13.2 [concrete = constants.%Destroy.facet.404]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc16_13.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.3(%self.param: ref %Array.0e1) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_array_of_array_one_element_both.carbon = $nontrivial_array_of_array_one_element_both
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Array.type: type = parameterized_class_name_type @Array [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Array.generic: %Array.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.5b4: Core.IntLiteral = symbolic_binding N, 1 [symbolic]
// CHECK:STDOUT:   %Array.1a9: type = class_type @Array, @Array(%HasNonTrivialDestruction, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %Array.882: type = class_type @Array, @Array(%Array.1a9, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %MakeArray.type: type = fn_type @MakeArray [concrete]
// CHECK:STDOUT:   %MakeArray: %MakeArray.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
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
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.974: %SubobjectDestroy.type = facet_value %Array.882, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.type.927: type = fn_type @Array.as.DestroyImpl.impl.Op.3, @Array.as.DestroyImpl.impl.b84(%T.6c2, %N.5b4) [symbolic]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.70e: %Array.as.DestroyImpl.impl.Op.type.927 = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b15: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.1c5, @Array.as.DestroyImpl.impl.b84(%Destroy.facet.9e0, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7f6: %Destroy.type = facet_value %Array.1a9, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.b15) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.7aa: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.1c5, @Array.as.DestroyImpl.impl.b84(%Destroy.facet.7f6, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %Destroy.facet.6ea: %Destroy.type = facet_value %Array.882, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.7aa) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Array = %Core.Array
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Array: %Array.type = import_ref Core//prelude/parts/array, Array, loaded [concrete = constants.%Array.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc7_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.import_ref.2f34: @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op.type (%Array.as.DestroyImpl.impl.Op.type.927) = import_ref Core//prelude/parts/array, loc{{\d+_\d+}}, loaded [symbolic = @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op (constants.%Array.as.DestroyImpl.impl.Op.70e)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.1c5 = impl_witness_table (%Core.import_ref.2f34), @Array.as.DestroyImpl.impl.b84 [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Array.ref.loc10: type = name_ref Array, file.%Array.loc5_7 [concrete = constants.%Array.882]
// CHECK:STDOUT:   %Core.ref.loc10: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Array.ref.loc10, (constants.%custom_witness.d60edf.4) [concrete = constants.%SubobjectDestroy.facet.974]
// CHECK:STDOUT:   %.loc10: %SubobjectDestroy.type = converted %Array.ref.loc10, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.974]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeArray.ref: %MakeArray.type = name_ref MakeArray, file.%MakeArray.decl [concrete = constants.%MakeArray]
// CHECK:STDOUT:   %.loc16_13.1: ref %Array.882 = temporary_storage
// CHECK:STDOUT:   %MakeArray.call: init %Array.882 to %.loc16_13.1 = call %MakeArray.ref()
// CHECK:STDOUT:   %.loc16_13.2: ref %Array.882 = temporary %.loc16_13.1, %MakeArray.call
// CHECK:STDOUT:   %Destroy.facet.loc16_13.1: %Destroy.type = facet_value constants.%Array.882, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.7aa) [concrete = constants.%Destroy.facet.6ea]
// CHECK:STDOUT:   %.loc16_13.3: %Destroy.type = converted constants.%Array.882, %Destroy.facet.loc16_13.1 [concrete = constants.%Destroy.facet.6ea]
// CHECK:STDOUT:   %Destroy.facet.loc16_13.2: %Destroy.type = facet_value constants.%Array.882, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.7aa) [concrete = constants.%Destroy.facet.6ea]
// CHECK:STDOUT:   %.loc16_13.4: %Destroy.type = converted constants.%Array.882, %Destroy.facet.loc16_13.2 [concrete = constants.%Destroy.facet.6ea]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc16_13.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.3(%self.param: ref %Array.1a9) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.4(%self.param: ref %Array.882) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_array_of_array_one_element_inner.carbon = $nontrivial_array_of_array_one_element_inner
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Array.type: type = parameterized_class_name_type @Array [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Array.generic: %Array.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.5b4: Core.IntLiteral = symbolic_binding N, 1 [symbolic]
// CHECK:STDOUT:   %Array.1a9: type = class_type @Array, @Array(%HasNonTrivialDestruction, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %int_4.0c1: Core.IntLiteral = int_value 4 [concrete]
// CHECK:STDOUT:   %Array.129: type = class_type @Array, @Array(%Array.1a9, %int_4.0c1) [concrete]
// CHECK:STDOUT:   %MakeArray.type: type = fn_type @MakeArray [concrete]
// CHECK:STDOUT:   %MakeArray: %MakeArray.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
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
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4cf: %SubobjectDestroy.type = facet_value %Array.129, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.type.927: type = fn_type @Array.as.DestroyImpl.impl.Op.3, @Array.as.DestroyImpl.impl.b84(%T.6c2, %N.5b4) [symbolic]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.70e: %Array.as.DestroyImpl.impl.Op.type.927 = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b15: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.1c5, @Array.as.DestroyImpl.impl.b84(%Destroy.facet.9e0, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7f6: %Destroy.type = facet_value %Array.1a9, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.b15) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.817: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.1c5, @Array.as.DestroyImpl.impl.b84(%Destroy.facet.7f6, %int_4.0c1) [concrete]
// CHECK:STDOUT:   %Destroy.facet.0a6: %Destroy.type = facet_value %Array.129, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.817) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Array = %Core.Array
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Array: %Array.type = import_ref Core//prelude/parts/array, Array, loaded [concrete = constants.%Array.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc7_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.import_ref.2f34: @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op.type (%Array.as.DestroyImpl.impl.Op.type.927) = import_ref Core//prelude/parts/array, loc{{\d+_\d+}}, loaded [symbolic = @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op (constants.%Array.as.DestroyImpl.impl.Op.70e)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.1c5 = impl_witness_table (%Core.import_ref.2f34), @Array.as.DestroyImpl.impl.b84 [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Array.ref.loc10: type = name_ref Array, file.%Array.loc5_7 [concrete = constants.%Array.129]
// CHECK:STDOUT:   %Core.ref.loc10: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Array.ref.loc10, (constants.%custom_witness.d60edf.4) [concrete = constants.%SubobjectDestroy.facet.4cf]
// CHECK:STDOUT:   %.loc10: %SubobjectDestroy.type = converted %Array.ref.loc10, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.4cf]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeArray.ref: %MakeArray.type = name_ref MakeArray, file.%MakeArray.decl [concrete = constants.%MakeArray]
// CHECK:STDOUT:   %.loc16_13.1: ref %Array.129 = temporary_storage
// CHECK:STDOUT:   %MakeArray.call: init %Array.129 to %.loc16_13.1 = call %MakeArray.ref()
// CHECK:STDOUT:   %.loc16_13.2: ref %Array.129 = temporary %.loc16_13.1, %MakeArray.call
// CHECK:STDOUT:   %Destroy.facet.loc16_13.1: %Destroy.type = facet_value constants.%Array.129, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.817) [concrete = constants.%Destroy.facet.0a6]
// CHECK:STDOUT:   %.loc16_13.3: %Destroy.type = converted constants.%Array.129, %Destroy.facet.loc16_13.1 [concrete = constants.%Destroy.facet.0a6]
// CHECK:STDOUT:   %Destroy.facet.loc16_13.2: %Destroy.type = facet_value constants.%Array.129, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.817) [concrete = constants.%Destroy.facet.0a6]
// CHECK:STDOUT:   %.loc16_13.4: %Destroy.type = converted constants.%Array.129, %Destroy.facet.loc16_13.2 [concrete = constants.%Destroy.facet.0a6]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc16_13.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.3(%self.param: ref %Array.1a9) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.4(%self.param: ref %Array.129) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_array_of_array_one_element_outer.carbon = $nontrivial_array_of_array_one_element_outer
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %int_4.0c1: Core.IntLiteral = int_value 4 [concrete]
// CHECK:STDOUT:   %Array.type: type = parameterized_class_name_type @Array [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Array.generic: %Array.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.5b4: Core.IntLiteral = symbolic_binding N, 1 [symbolic]
// CHECK:STDOUT:   %Array.11f: type = class_type @Array, @Array(%HasNonTrivialDestruction, %int_4.0c1) [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Array.a89: type = class_type @Array, @Array(%Array.11f, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %MakeArray.type: type = fn_type @MakeArray [concrete]
// CHECK:STDOUT:   %MakeArray: %MakeArray.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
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
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.1a5: %SubobjectDestroy.type = facet_value %Array.a89, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.type.927: type = fn_type @Array.as.DestroyImpl.impl.Op.3, @Array.as.DestroyImpl.impl.b84(%T.6c2, %N.5b4) [symbolic]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.70e: %Array.as.DestroyImpl.impl.Op.type.927 = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b54: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.1c5, @Array.as.DestroyImpl.impl.b84(%Destroy.facet.9e0, %int_4.0c1) [concrete]
// CHECK:STDOUT:   %Destroy.facet.2c9: %Destroy.type = facet_value %Array.11f, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.b54) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.0fa: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.1c5, @Array.as.DestroyImpl.impl.b84(%Destroy.facet.2c9, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %Destroy.facet.d6e: %Destroy.type = facet_value %Array.a89, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.0fa) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Array = %Core.Array
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Array: %Array.type = import_ref Core//prelude/parts/array, Array, loaded [concrete = constants.%Array.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc7_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.import_ref.2f34: @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op.type (%Array.as.DestroyImpl.impl.Op.type.927) = import_ref Core//prelude/parts/array, loc{{\d+_\d+}}, loaded [symbolic = @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op (constants.%Array.as.DestroyImpl.impl.Op.70e)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.1c5 = impl_witness_table (%Core.import_ref.2f34), @Array.as.DestroyImpl.impl.b84 [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Array.ref.loc10: type = name_ref Array, file.%Array.loc5_7 [concrete = constants.%Array.a89]
// CHECK:STDOUT:   %Core.ref.loc10: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Array.ref.loc10, (constants.%custom_witness.d60edf.4) [concrete = constants.%SubobjectDestroy.facet.1a5]
// CHECK:STDOUT:   %.loc10: %SubobjectDestroy.type = converted %Array.ref.loc10, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.1a5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeArray.ref: %MakeArray.type = name_ref MakeArray, file.%MakeArray.decl [concrete = constants.%MakeArray]
// CHECK:STDOUT:   %.loc16_13.1: ref %Array.a89 = temporary_storage
// CHECK:STDOUT:   %MakeArray.call: init %Array.a89 to %.loc16_13.1 = call %MakeArray.ref()
// CHECK:STDOUT:   %.loc16_13.2: ref %Array.a89 = temporary %.loc16_13.1, %MakeArray.call
// CHECK:STDOUT:   %Destroy.facet.loc16_13.1: %Destroy.type = facet_value constants.%Array.a89, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.0fa) [concrete = constants.%Destroy.facet.d6e]
// CHECK:STDOUT:   %.loc16_13.3: %Destroy.type = converted constants.%Array.a89, %Destroy.facet.loc16_13.1 [concrete = constants.%Destroy.facet.d6e]
// CHECK:STDOUT:   %Destroy.facet.loc16_13.2: %Destroy.type = facet_value constants.%Array.a89, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.0fa) [concrete = constants.%Destroy.facet.d6e]
// CHECK:STDOUT:   %.loc16_13.4: %Destroy.type = converted constants.%Array.a89, %Destroy.facet.loc16_13.2 [concrete = constants.%Destroy.facet.d6e]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc16_13.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.3(%self.param: ref %Array.11f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.4(%self.param: ref %Array.a89) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_array_of_array_multiple_elements_both.carbon = $nontrivial_array_of_array_multiple_elements_both
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %int_4.0c1: Core.IntLiteral = int_value 4 [concrete]
// CHECK:STDOUT:   %Array.type: type = parameterized_class_name_type @Array [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Array.generic: %Array.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.5b4: Core.IntLiteral = symbolic_binding N, 1 [symbolic]
// CHECK:STDOUT:   %Array.11f: type = class_type @Array, @Array(%HasNonTrivialDestruction, %int_4.0c1) [concrete]
// CHECK:STDOUT:   %int_43.1d4: Core.IntLiteral = int_value 43 [concrete]
// CHECK:STDOUT:   %Array.330: type = class_type @Array, @Array(%Array.11f, %int_43.1d4) [concrete]
// CHECK:STDOUT:   %MakeArray.type: type = fn_type @MakeArray [concrete]
// CHECK:STDOUT:   %MakeArray: %MakeArray.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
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
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.296: %SubobjectDestroy.type = facet_value %Array.330, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.type.927: type = fn_type @Array.as.DestroyImpl.impl.Op.3, @Array.as.DestroyImpl.impl.b84(%T.6c2, %N.5b4) [symbolic]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.70e: %Array.as.DestroyImpl.impl.Op.type.927 = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b54: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.1c5, @Array.as.DestroyImpl.impl.b84(%Destroy.facet.9e0, %int_4.0c1) [concrete]
// CHECK:STDOUT:   %Destroy.facet.2c9: %Destroy.type = facet_value %Array.11f, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.b54) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d82: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.1c5, @Array.as.DestroyImpl.impl.b84(%Destroy.facet.2c9, %int_43.1d4) [concrete]
// CHECK:STDOUT:   %Destroy.facet.972: %Destroy.type = facet_value %Array.330, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.d82) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Array = %Core.Array
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Array: %Array.type = import_ref Core//prelude/parts/array, Array, loaded [concrete = constants.%Array.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc7_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.import_ref.2f34: @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op.type (%Array.as.DestroyImpl.impl.Op.type.927) = import_ref Core//prelude/parts/array, loc{{\d+_\d+}}, loaded [symbolic = @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op (constants.%Array.as.DestroyImpl.impl.Op.70e)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.1c5 = impl_witness_table (%Core.import_ref.2f34), @Array.as.DestroyImpl.impl.b84 [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Array.ref.loc10: type = name_ref Array, file.%Array.loc5_7 [concrete = constants.%Array.330]
// CHECK:STDOUT:   %Core.ref.loc10: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Array.ref.loc10, (constants.%custom_witness.d60edf.4) [concrete = constants.%SubobjectDestroy.facet.296]
// CHECK:STDOUT:   %.loc10: %SubobjectDestroy.type = converted %Array.ref.loc10, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.296]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeArray.ref: %MakeArray.type = name_ref MakeArray, file.%MakeArray.decl [concrete = constants.%MakeArray]
// CHECK:STDOUT:   %.loc16_13.1: ref %Array.330 = temporary_storage
// CHECK:STDOUT:   %MakeArray.call: init %Array.330 to %.loc16_13.1 = call %MakeArray.ref()
// CHECK:STDOUT:   %.loc16_13.2: ref %Array.330 = temporary %.loc16_13.1, %MakeArray.call
// CHECK:STDOUT:   %Destroy.facet.loc16_13.1: %Destroy.type = facet_value constants.%Array.330, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.d82) [concrete = constants.%Destroy.facet.972]
// CHECK:STDOUT:   %.loc16_13.3: %Destroy.type = converted constants.%Array.330, %Destroy.facet.loc16_13.1 [concrete = constants.%Destroy.facet.972]
// CHECK:STDOUT:   %Destroy.facet.loc16_13.2: %Destroy.type = facet_value constants.%Array.330, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.d82) [concrete = constants.%Destroy.facet.972]
// CHECK:STDOUT:   %.loc16_13.4: %Destroy.type = converted constants.%Array.330, %Destroy.facet.loc16_13.2 [concrete = constants.%Destroy.facet.972]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc16_13.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.3(%self.param: ref %Array.11f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_9.4(%self.param: ref %Array.330) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_array_adapter_one_element.carbon = $nontrivial_array_adapter_one_element
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Adapter: type = class_type @Adapter [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Array.type: type = parameterized_class_name_type @Array [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Array.generic: %Array.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.5b4: Core.IntLiteral = symbolic_binding N, 1 [symbolic]
// CHECK:STDOUT:   %Array.1a9: type = class_type @Array, @Array(%HasNonTrivialDestruction, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %MakeAdapter.type: type = fn_type @MakeAdapter [concrete]
// CHECK:STDOUT:   %MakeAdapter: %MakeAdapter.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_11.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.717 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_11.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_11.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.type.927: type = fn_type @Array.as.DestroyImpl.impl.Op.3, @Array.as.DestroyImpl.impl.b84(%T.6c2, %N.5b4) [symbolic]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.70e: %Array.as.DestroyImpl.impl.Op.type.927 = struct_value () [symbolic]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b15: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.1c5, @Array.as.DestroyImpl.impl.b84(%Destroy.facet.9e0, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7f6: %Destroy.type = facet_value %Array.1a9, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.b15) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4e1: %SubobjectDestroy.type = facet_value %Adapter, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ae5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.4e1) [concrete]
// CHECK:STDOUT:   %Destroy.facet.09f: %Destroy.type = facet_value %Adapter, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.ae5) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Array = %Core.Array
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Array: %Array.type = import_ref Core//prelude/parts/array, Array, loaded [concrete = constants.%Array.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc7_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.2f34: @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op.type (%Array.as.DestroyImpl.impl.Op.type.927) = import_ref Core//prelude/parts/array, loc{{\d+_\d+}}, loaded [symbolic = @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op (constants.%Array.as.DestroyImpl.impl.Op.70e)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.1c5 = impl_witness_table (%Core.import_ref.2f34), @Array.as.DestroyImpl.impl.b84 [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Adapter.ref.loc15: type = name_ref Adapter, file.%Adapter.decl [concrete = constants.%Adapter]
// CHECK:STDOUT:   %Core.ref.loc15: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Adapter.ref.loc15, (constants.%custom_witness.d60edf.4) [concrete = constants.%SubobjectDestroy.facet.4e1]
// CHECK:STDOUT:   %.loc15: %SubobjectDestroy.type = converted %Adapter.ref.loc15, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.4e1]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeAdapter.ref: %MakeAdapter.type = name_ref MakeAdapter, file.%MakeAdapter.decl [concrete = constants.%MakeAdapter]
// CHECK:STDOUT:   %.loc21_15.1: ref %Adapter = temporary_storage
// CHECK:STDOUT:   %MakeAdapter.call: init %Adapter to %.loc21_15.1 = call %MakeAdapter.ref()
// CHECK:STDOUT:   %.loc21_15.2: ref %Adapter = temporary %.loc21_15.1, %MakeAdapter.call
// CHECK:STDOUT:   %Destroy.facet.loc21_15.1: %Destroy.type = facet_value constants.%Adapter, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.ae5) [concrete = constants.%Destroy.facet.09f]
// CHECK:STDOUT:   %.loc21_15.3: %Destroy.type = converted constants.%Adapter, %Destroy.facet.loc21_15.1 [concrete = constants.%Destroy.facet.09f]
// CHECK:STDOUT:   %Destroy.facet.loc21_15.2: %Destroy.type = facet_value constants.%Adapter, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.ae5) [concrete = constants.%Destroy.facet.09f]
// CHECK:STDOUT:   %.loc21_15.4: %Destroy.type = converted constants.%Adapter, %Destroy.facet.loc21_15.2 [concrete = constants.%Destroy.facet.09f]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc21_15.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_11.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_11.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_11.3(%self.param: ref %Array.1a9) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_11.4(%self.param: ref %Adapter) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc15_11.1: ref %Array.1a9 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc15_11.1: %Destroy.type = facet_value constants.%Array.1a9, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.b15) [concrete = constants.%Destroy.facet.7f6]
// CHECK:STDOUT:   %.loc15_11.2: %Destroy.type = converted constants.%Array.1a9, %Destroy.facet.loc15_11.1 [concrete = constants.%Destroy.facet.7f6]
// CHECK:STDOUT:   %Destroy.facet.loc15_11.2: %Destroy.type = facet_value constants.%Array.1a9, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.b15) [concrete = constants.%Destroy.facet.7f6]
// CHECK:STDOUT:   %.loc15_11.3: %Destroy.type = converted constants.%Array.1a9, %Destroy.facet.loc15_11.2 [concrete = constants.%Destroy.facet.7f6]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc15_11.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_array_adapter_multiple_elements.carbon = $nontrivial_array_adapter_multiple_elements
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Adapter: type = class_type @Adapter [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %Array.type: type = parameterized_class_name_type @Array [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Array.generic: %Array.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.5b4: Core.IntLiteral = symbolic_binding N, 1 [symbolic]
// CHECK:STDOUT:   %Array.c18: type = class_type @Array, @Array(%HasNonTrivialDestruction, %int_3.1ba) [concrete]
// CHECK:STDOUT:   %MakeAdapter.type: type = fn_type @MakeAdapter [concrete]
// CHECK:STDOUT:   %MakeAdapter: %MakeAdapter.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_11.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.717 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_11.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_11.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.type.927: type = fn_type @Array.as.DestroyImpl.impl.Op.3, @Array.as.DestroyImpl.impl.b84(%T.6c2, %N.5b4) [symbolic]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.70e: %Array.as.DestroyImpl.impl.Op.type.927 = struct_value () [symbolic]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.83f: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.1c5, @Array.as.DestroyImpl.impl.b84(%Destroy.facet.9e0, %int_3.1ba) [concrete]
// CHECK:STDOUT:   %Destroy.facet.a5a: %Destroy.type = facet_value %Array.c18, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.83f) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4e1: %SubobjectDestroy.type = facet_value %Adapter, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ae5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.4e1) [concrete]
// CHECK:STDOUT:   %Destroy.facet.09f: %Destroy.type = facet_value %Adapter, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.ae5) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Array = %Core.Array
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Array: %Array.type = import_ref Core//prelude/parts/array, Array, loaded [concrete = constants.%Array.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc7_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.2f34: @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op.type (%Array.as.DestroyImpl.impl.Op.type.927) = import_ref Core//prelude/parts/array, loc{{\d+_\d+}}, loaded [symbolic = @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op (constants.%Array.as.DestroyImpl.impl.Op.70e)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.1c5 = impl_witness_table (%Core.import_ref.2f34), @Array.as.DestroyImpl.impl.b84 [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Adapter.ref.loc15: type = name_ref Adapter, file.%Adapter.decl [concrete = constants.%Adapter]
// CHECK:STDOUT:   %Core.ref.loc15: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Adapter.ref.loc15, (constants.%custom_witness.d60edf.4) [concrete = constants.%SubobjectDestroy.facet.4e1]
// CHECK:STDOUT:   %.loc15: %SubobjectDestroy.type = converted %Adapter.ref.loc15, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.4e1]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeAdapter.ref: %MakeAdapter.type = name_ref MakeAdapter, file.%MakeAdapter.decl [concrete = constants.%MakeAdapter]
// CHECK:STDOUT:   %.loc21_15.1: ref %Adapter = temporary_storage
// CHECK:STDOUT:   %MakeAdapter.call: init %Adapter to %.loc21_15.1 = call %MakeAdapter.ref()
// CHECK:STDOUT:   %.loc21_15.2: ref %Adapter = temporary %.loc21_15.1, %MakeAdapter.call
// CHECK:STDOUT:   %Destroy.facet.loc21_15.1: %Destroy.type = facet_value constants.%Adapter, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.ae5) [concrete = constants.%Destroy.facet.09f]
// CHECK:STDOUT:   %.loc21_15.3: %Destroy.type = converted constants.%Adapter, %Destroy.facet.loc21_15.1 [concrete = constants.%Destroy.facet.09f]
// CHECK:STDOUT:   %Destroy.facet.loc21_15.2: %Destroy.type = facet_value constants.%Adapter, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.ae5) [concrete = constants.%Destroy.facet.09f]
// CHECK:STDOUT:   %.loc21_15.4: %Destroy.type = converted constants.%Adapter, %Destroy.facet.loc21_15.2 [concrete = constants.%Destroy.facet.09f]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc21_15.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_11.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_11.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_11.3(%self.param: ref %Array.c18) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_11.4(%self.param: ref %Adapter) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc15_11.1: ref %Array.c18 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc15_11.1: %Destroy.type = facet_value constants.%Array.c18, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.83f) [concrete = constants.%Destroy.facet.a5a]
// CHECK:STDOUT:   %.loc15_11.2: %Destroy.type = converted constants.%Array.c18, %Destroy.facet.loc15_11.1 [concrete = constants.%Destroy.facet.a5a]
// CHECK:STDOUT:   %Destroy.facet.loc15_11.2: %Destroy.type = facet_value constants.%Array.c18, (constants.%custom_witness.d60edf.3, constants.%DestroyImpl.impl_witness.83f) [concrete = constants.%Destroy.facet.a5a]
// CHECK:STDOUT:   %.loc15_11.3: %Destroy.type = converted constants.%Array.c18, %Destroy.facet.loc15_11.2 [concrete = constants.%Destroy.facet.a5a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc15_11.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_const_array_one_element.carbon = $nontrivial_const_array_one_element
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Array.type: type = parameterized_class_name_type @Array [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Array.generic: %Array.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.5b4: Core.IntLiteral = symbolic_binding N, 1 [symbolic]
// CHECK:STDOUT:   %Array.1a9: type = class_type @Array, @Array(%HasNonTrivialDestruction, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %const.8aa: type = const_type %Array.1a9 [concrete]
// CHECK:STDOUT:   %MakeArray.type: type = fn_type @MakeArray [concrete]
// CHECK:STDOUT:   %MakeArray: %MakeArray.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.type.bec: type = fn_type @const.as.DestroyImpl.impl.Op.2, @const.as.DestroyImpl.impl.734(%T.6c2) [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.f5d: %const.as.DestroyImpl.impl.Op.type.bec = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_9.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.717 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_9.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_9.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4a7: %SubobjectDestroy.type = facet_value %const.8aa, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.type.927: type = fn_type @Array.as.DestroyImpl.impl.Op.3, @Array.as.DestroyImpl.impl.b84(%T.6c2, %N.5b4) [symbolic]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.70e: %Array.as.DestroyImpl.impl.Op.type.927 = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b15: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.1c5, @Array.as.DestroyImpl.impl.b84(%Destroy.facet.9e0, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7f6: %Destroy.type = facet_value %Array.1a9, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.b15) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.dc6: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.ce3, @const.as.DestroyImpl.impl.734(%Destroy.facet.7f6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.ac8: %Destroy.type = facet_value %const.8aa, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.dc6) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Array = %Core.Array
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Array: %Array.type = import_ref Core//prelude/parts/array, Array, loaded [concrete = constants.%Array.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.09c: @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op.type (%const.as.DestroyImpl.impl.Op.type.bec) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op (constants.%const.as.DestroyImpl.impl.Op.f5d)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.ce3 = impl_witness_table (%Core.import_ref.09c), @const.as.DestroyImpl.impl.734 [concrete]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc7_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.import_ref.2f34: @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op.type (%Array.as.DestroyImpl.impl.Op.type.927) = import_ref Core//prelude/parts/array, loc{{\d+_\d+}}, loaded [symbolic = @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op (constants.%Array.as.DestroyImpl.impl.Op.70e)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.1c5 = impl_witness_table (%Core.import_ref.2f34), @Array.as.DestroyImpl.impl.b84 [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Array.ref.loc12: type = name_ref Array, file.%Array.loc7_7 [concrete = constants.%const.8aa]
// CHECK:STDOUT:   %Core.ref.loc12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Array.ref.loc12, (constants.%custom_witness.d60edf.4) [concrete = constants.%SubobjectDestroy.facet.4a7]
// CHECK:STDOUT:   %.loc12: %SubobjectDestroy.type = converted %Array.ref.loc12, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.4a7]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeArray.ref: %MakeArray.type = name_ref MakeArray, file.%MakeArray.decl [concrete = constants.%MakeArray]
// CHECK:STDOUT:   %.loc18_13.1: ref %const.8aa = temporary_storage
// CHECK:STDOUT:   %MakeArray.call: init %const.8aa to %.loc18_13.1 = call %MakeArray.ref()
// CHECK:STDOUT:   %.loc18_13.2: ref %const.8aa = temporary %.loc18_13.1, %MakeArray.call
// CHECK:STDOUT:   %Destroy.facet.loc18_13.1: %Destroy.type = facet_value constants.%const.8aa, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.dc6) [concrete = constants.%Destroy.facet.ac8]
// CHECK:STDOUT:   %.loc18_13.3: %Destroy.type = converted constants.%const.8aa, %Destroy.facet.loc18_13.1 [concrete = constants.%Destroy.facet.ac8]
// CHECK:STDOUT:   %Destroy.facet.loc18_13.2: %Destroy.type = facet_value constants.%const.8aa, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.dc6) [concrete = constants.%Destroy.facet.ac8]
// CHECK:STDOUT:   %.loc18_13.4: %Destroy.type = converted constants.%const.8aa, %Destroy.facet.loc18_13.2 [concrete = constants.%Destroy.facet.ac8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc18_13.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_9.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_9.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_9.3(%self.param: ref %Array.1a9) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_9.4(%self.param: ref %const.8aa) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_const_array_multiple_elements.carbon = $nontrivial_const_array_multiple_elements
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %int_4.0c1: Core.IntLiteral = int_value 4 [concrete]
// CHECK:STDOUT:   %Array.type: type = parameterized_class_name_type @Array [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Array.generic: %Array.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.5b4: Core.IntLiteral = symbolic_binding N, 1 [symbolic]
// CHECK:STDOUT:   %Array.11f: type = class_type @Array, @Array(%HasNonTrivialDestruction, %int_4.0c1) [concrete]
// CHECK:STDOUT:   %const.c0c: type = const_type %Array.11f [concrete]
// CHECK:STDOUT:   %MakeArray.type: type = fn_type @MakeArray [concrete]
// CHECK:STDOUT:   %MakeArray: %MakeArray.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.type.bec: type = fn_type @const.as.DestroyImpl.impl.Op.2, @const.as.DestroyImpl.impl.734(%T.6c2) [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.f5d: %const.as.DestroyImpl.impl.Op.type.bec = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_9.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.717 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_9.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_9.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.2b9: %SubobjectDestroy.type = facet_value %const.c0c, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.type.927: type = fn_type @Array.as.DestroyImpl.impl.Op.3, @Array.as.DestroyImpl.impl.b84(%T.6c2, %N.5b4) [symbolic]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.70e: %Array.as.DestroyImpl.impl.Op.type.927 = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.b54: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.1c5, @Array.as.DestroyImpl.impl.b84(%Destroy.facet.9e0, %int_4.0c1) [concrete]
// CHECK:STDOUT:   %Destroy.facet.2c9: %Destroy.type = facet_value %Array.11f, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.b54) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d9d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.ce3, @const.as.DestroyImpl.impl.734(%Destroy.facet.2c9) [concrete]
// CHECK:STDOUT:   %Destroy.facet.da7: %Destroy.type = facet_value %const.c0c, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.d9d) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Array = %Core.Array
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Array: %Array.type = import_ref Core//prelude/parts/array, Array, loaded [concrete = constants.%Array.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.09c: @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op.type (%const.as.DestroyImpl.impl.Op.type.bec) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op (constants.%const.as.DestroyImpl.impl.Op.f5d)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.ce3 = impl_witness_table (%Core.import_ref.09c), @const.as.DestroyImpl.impl.734 [concrete]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc7_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.import_ref.2f34: @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op.type (%Array.as.DestroyImpl.impl.Op.type.927) = import_ref Core//prelude/parts/array, loc{{\d+_\d+}}, loaded [symbolic = @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op (constants.%Array.as.DestroyImpl.impl.Op.70e)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.1c5 = impl_witness_table (%Core.import_ref.2f34), @Array.as.DestroyImpl.impl.b84 [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Array.ref.loc12: type = name_ref Array, file.%Array.loc7_7 [concrete = constants.%const.c0c]
// CHECK:STDOUT:   %Core.ref.loc12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Array.ref.loc12, (constants.%custom_witness.d60edf.4) [concrete = constants.%SubobjectDestroy.facet.2b9]
// CHECK:STDOUT:   %.loc12: %SubobjectDestroy.type = converted %Array.ref.loc12, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.2b9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeArray.ref: %MakeArray.type = name_ref MakeArray, file.%MakeArray.decl [concrete = constants.%MakeArray]
// CHECK:STDOUT:   %.loc18_13.1: ref %const.c0c = temporary_storage
// CHECK:STDOUT:   %MakeArray.call: init %const.c0c to %.loc18_13.1 = call %MakeArray.ref()
// CHECK:STDOUT:   %.loc18_13.2: ref %const.c0c = temporary %.loc18_13.1, %MakeArray.call
// CHECK:STDOUT:   %Destroy.facet.loc18_13.1: %Destroy.type = facet_value constants.%const.c0c, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.d9d) [concrete = constants.%Destroy.facet.da7]
// CHECK:STDOUT:   %.loc18_13.3: %Destroy.type = converted constants.%const.c0c, %Destroy.facet.loc18_13.1 [concrete = constants.%Destroy.facet.da7]
// CHECK:STDOUT:   %Destroy.facet.loc18_13.2: %Destroy.type = facet_value constants.%const.c0c, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.d9d) [concrete = constants.%Destroy.facet.da7]
// CHECK:STDOUT:   %.loc18_13.4: %Destroy.type = converted constants.%const.c0c, %Destroy.facet.loc18_13.2 [concrete = constants.%Destroy.facet.da7]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc18_13.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_9.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_9.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_9.3(%self.param: ref %Array.11f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_9.4(%self.param: ref %const.c0c) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_array_of_const_one_element.carbon = $nontrivial_array_of_const_one_element
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %const.85d: type = const_type %HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Array.type: type = parameterized_class_name_type @Array [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Array.generic: %Array.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.5b4: Core.IntLiteral = symbolic_binding N, 1 [symbolic]
// CHECK:STDOUT:   %Array.728: type = class_type @Array, @Array(%const.85d, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %MakeArray.type: type = fn_type @MakeArray [concrete]
// CHECK:STDOUT:   %MakeArray: %MakeArray.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.type.bec: type = fn_type @const.as.DestroyImpl.impl.Op.2, @const.as.DestroyImpl.impl.734(%T.6c2) [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.f5d: %const.as.DestroyImpl.impl.Op.type.bec = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_9.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.717 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_9.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_9.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.ff3: %SubobjectDestroy.type = facet_value %Array.728, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.type.927: type = fn_type @Array.as.DestroyImpl.impl.Op.3, @Array.as.DestroyImpl.impl.b84(%T.6c2, %N.5b4) [symbolic]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.70e: %Array.as.DestroyImpl.impl.Op.type.927 = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.883: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.ce3, @const.as.DestroyImpl.impl.734(%Destroy.facet.9e0) [concrete]
// CHECK:STDOUT:   %Destroy.facet.214: %Destroy.type = facet_value %const.85d, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.883) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.66e: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.1c5, @Array.as.DestroyImpl.impl.b84(%Destroy.facet.214, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %Destroy.facet.53e: %Destroy.type = facet_value %Array.728, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.66e) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Array = %Core.Array
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Array: %Array.type = import_ref Core//prelude/parts/array, Array, loaded [concrete = constants.%Array.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.09c: @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op.type (%const.as.DestroyImpl.impl.Op.type.bec) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op (constants.%const.as.DestroyImpl.impl.Op.f5d)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.ce3 = impl_witness_table (%Core.import_ref.09c), @const.as.DestroyImpl.impl.734 [concrete]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc7_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.import_ref.2f34: @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op.type (%Array.as.DestroyImpl.impl.Op.type.927) = import_ref Core//prelude/parts/array, loc{{\d+_\d+}}, loaded [symbolic = @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op (constants.%Array.as.DestroyImpl.impl.Op.70e)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.1c5 = impl_witness_table (%Core.import_ref.2f34), @Array.as.DestroyImpl.impl.b84 [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Array.ref.loc12: type = name_ref Array, file.%Array.loc7_7 [concrete = constants.%Array.728]
// CHECK:STDOUT:   %Core.ref.loc12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Array.ref.loc12, (constants.%custom_witness.d60edf.4) [concrete = constants.%SubobjectDestroy.facet.ff3]
// CHECK:STDOUT:   %.loc12: %SubobjectDestroy.type = converted %Array.ref.loc12, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.ff3]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeArray.ref: %MakeArray.type = name_ref MakeArray, file.%MakeArray.decl [concrete = constants.%MakeArray]
// CHECK:STDOUT:   %.loc18_13.1: ref %Array.728 = temporary_storage
// CHECK:STDOUT:   %MakeArray.call: init %Array.728 to %.loc18_13.1 = call %MakeArray.ref()
// CHECK:STDOUT:   %.loc18_13.2: ref %Array.728 = temporary %.loc18_13.1, %MakeArray.call
// CHECK:STDOUT:   %Destroy.facet.loc18_13.1: %Destroy.type = facet_value constants.%Array.728, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.66e) [concrete = constants.%Destroy.facet.53e]
// CHECK:STDOUT:   %.loc18_13.3: %Destroy.type = converted constants.%Array.728, %Destroy.facet.loc18_13.1 [concrete = constants.%Destroy.facet.53e]
// CHECK:STDOUT:   %Destroy.facet.loc18_13.2: %Destroy.type = facet_value constants.%Array.728, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.66e) [concrete = constants.%Destroy.facet.53e]
// CHECK:STDOUT:   %.loc18_13.4: %Destroy.type = converted constants.%Array.728, %Destroy.facet.loc18_13.2 [concrete = constants.%Destroy.facet.53e]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc18_13.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_9.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_9.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_9.3(%self.param: ref %const.85d) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_9.4(%self.param: ref %Array.728) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_array_of_const_multiple_elements.carbon = $nontrivial_array_of_const_multiple_elements
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %const.85d: type = const_type %HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %int_6.462: Core.IntLiteral = int_value 6 [concrete]
// CHECK:STDOUT:   %Array.type: type = parameterized_class_name_type @Array [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Array.generic: %Array.type = struct_value () [concrete]
// CHECK:STDOUT:   %N.5b4: Core.IntLiteral = symbolic_binding N, 1 [symbolic]
// CHECK:STDOUT:   %Array.97c: type = class_type @Array, @Array(%const.85d, %int_6.462) [concrete]
// CHECK:STDOUT:   %MakeArray.type: type = fn_type @MakeArray [concrete]
// CHECK:STDOUT:   %MakeArray: %MakeArray.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.6c2: %Destroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.type.bec: type = fn_type @const.as.DestroyImpl.impl.Op.2, @const.as.DestroyImpl.impl.734(%T.6c2) [symbolic]
// CHECK:STDOUT:   %const.as.DestroyImpl.impl.Op.f5d: %const.as.DestroyImpl.impl.Op.type.bec = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_9.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.717 [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type: type = fn_type @HasNonTrivialDestruction.as.DestroyImpl.impl.Op [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction.as.DestroyImpl.impl.Op: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_9.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc12_9.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.bd7: %SubobjectDestroy.type = facet_value %Array.97c, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.type.927: type = fn_type @Array.as.DestroyImpl.impl.Op.3, @Array.as.DestroyImpl.impl.b84(%T.6c2, %N.5b4) [symbolic]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.70e: %Array.as.DestroyImpl.impl.Op.type.927 = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.9e0: %Destroy.type = facet_value %HasNonTrivialDestruction, (%custom_witness.d60edf.2, %DestroyImpl.impl_witness.d18) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.883: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.ce3, @const.as.DestroyImpl.impl.734(%Destroy.facet.9e0) [concrete]
// CHECK:STDOUT:   %Destroy.facet.214: %Destroy.type = facet_value %const.85d, (%custom_witness.d60edf.3, %DestroyImpl.impl_witness.883) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.bec: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.1c5, @Array.as.DestroyImpl.impl.b84(%Destroy.facet.214, %int_6.462) [concrete]
// CHECK:STDOUT:   %Destroy.facet.615: %Destroy.type = facet_value %Array.97c, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.bec) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Array = %Core.Array
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Array: %Array.type = import_ref Core//prelude/parts/array, Array, loaded [concrete = constants.%Array.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.09c: @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op.type (%const.as.DestroyImpl.impl.Op.type.bec) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @const.as.DestroyImpl.impl.734.%const.as.DestroyImpl.impl.Op (constants.%const.as.DestroyImpl.impl.Op.f5d)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.ce3 = impl_witness_table (%Core.import_ref.09c), @const.as.DestroyImpl.impl.734 [concrete]
// CHECK:STDOUT:   %Main.import_ref.3d3: %HasNonTrivialDestruction.as.DestroyImpl.impl.Op.type = import_ref Main//types, loc7_24, loaded [concrete = constants.%HasNonTrivialDestruction.as.DestroyImpl.impl.Op]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.717 = impl_witness_table (%Main.import_ref.3d3), @HasNonTrivialDestruction.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.import_ref.2f34: @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op.type (%Array.as.DestroyImpl.impl.Op.type.927) = import_ref Core//prelude/parts/array, loc{{\d+_\d+}}, loaded [symbolic = @Array.as.DestroyImpl.impl.b84.%Array.as.DestroyImpl.impl.Op (constants.%Array.as.DestroyImpl.impl.Op.70e)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.1c5 = impl_witness_table (%Core.import_ref.2f34), @Array.as.DestroyImpl.impl.b84 [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Array.ref.loc12: type = name_ref Array, file.%Array.loc7_7 [concrete = constants.%Array.97c]
// CHECK:STDOUT:   %Core.ref.loc12: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Array.ref.loc12, (constants.%custom_witness.d60edf.4) [concrete = constants.%SubobjectDestroy.facet.bd7]
// CHECK:STDOUT:   %.loc12: %SubobjectDestroy.type = converted %Array.ref.loc12, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.bd7]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeArray.ref: %MakeArray.type = name_ref MakeArray, file.%MakeArray.decl [concrete = constants.%MakeArray]
// CHECK:STDOUT:   %.loc18_13.1: ref %Array.97c = temporary_storage
// CHECK:STDOUT:   %MakeArray.call: init %Array.97c to %.loc18_13.1 = call %MakeArray.ref()
// CHECK:STDOUT:   %.loc18_13.2: ref %Array.97c = temporary %.loc18_13.1, %MakeArray.call
// CHECK:STDOUT:   %Destroy.facet.loc18_13.1: %Destroy.type = facet_value constants.%Array.97c, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.bec) [concrete = constants.%Destroy.facet.615]
// CHECK:STDOUT:   %.loc18_13.3: %Destroy.type = converted constants.%Array.97c, %Destroy.facet.loc18_13.1 [concrete = constants.%Destroy.facet.615]
// CHECK:STDOUT:   %Destroy.facet.loc18_13.2: %Destroy.type = facet_value constants.%Array.97c, (constants.%custom_witness.d60edf.4, constants.%DestroyImpl.impl_witness.bec) [concrete = constants.%Destroy.facet.615]
// CHECK:STDOUT:   %.loc18_13.4: %Destroy.type = converted constants.%Array.97c, %Destroy.facet.loc18_13.2 [concrete = constants.%Destroy.facet.615]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc18_13.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_9.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_9.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_9.3(%self.param: ref %const.85d) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_9.4(%self.param: ref %Array.97c) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
