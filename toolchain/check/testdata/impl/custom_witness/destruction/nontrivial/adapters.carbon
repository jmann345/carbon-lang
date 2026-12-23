// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/destroy.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/custom_witness/destruction/nontrivial/adapters.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/custom_witness/destruction/nontrivial/adapters.carbon

// --- nontrivial_class_adapter.carbon
library "[[@TEST_NAME]]";

// `HasNonTrivialDestruction.(SubobjectDestroy.Op)` is a no-op because it
// doesn't have any fields that require it to be non-trivial.
class HasNonTrivialDestruction {
  impl as Core.DestroyImpl {
    fn Op(unused self) {}
  }
}

class Adapter {
  adapt HasNonTrivialDestruction;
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

// --- nontrivial_destroy_adapter_with_destroy_impl.carbon
library "[[@TEST_NAME]]";

class HasTrivialDestruction {}

class Adapter {
  adapt HasTrivialDestruction;

  impl as Core.DestroyImpl {
    fn Op(unused self) {}
  }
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

// --- nontrivial_struct_adapter.carbon
library "[[@TEST_NAME]]";

class HasNonTrivialDestruction {
  impl as Core.DestroyImpl {
    fn Op(unused self) {}
  }
}

class Adapter {
  adapt {.x: HasNonTrivialDestruction, .y: HasNonTrivialDestruction};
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

// --- nontrivial_nontrivial_tuple_adapter.carbon
library "[[@TEST_NAME]]";

class HasTrivialDestruction {}

class HasNonTrivialDestruction {
  impl as Core.DestroyImpl {
    fn Op(unused self) {}
  }
}

class Adapter {
  adapt (HasNonTrivialDestruction, HasTrivialDestruction);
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

// CHECK:STDOUT: --- nontrivial_class_adapter.carbon = $nontrivial_class_adapter
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness @HasNonTrivialDestruction.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %Adapter: type = class_type @Adapter [concrete]
// CHECK:STDOUT:   %MakeAdapter.type: type = fn_type @MakeAdapter [concrete]
// CHECK:STDOUT:   %MakeAdapter: %MakeAdapter.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_11.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_11.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.57b: %Destroy.type = facet_value %HasNonTrivialDestruction, (%DestroyImpl.impl_witness.d18, %custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4e1: %SubobjectDestroy.type = facet_value %Adapter, (%custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.66a: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.4e1) [concrete]
// CHECK:STDOUT:   %Destroy.facet.b27: %Destroy.type = facet_value %Adapter, (%DestroyImpl.impl_witness.66a, %custom_witness.d60edf.3) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.9f8: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.9f8), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Adapter.ref.loc19: type = name_ref Adapter, file.%Adapter.decl [concrete = constants.%Adapter]
// CHECK:STDOUT:   %Core.ref.loc19: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Adapter.ref.loc19, (constants.%custom_witness.d60edf.3) [concrete = constants.%SubobjectDestroy.facet.4e1]
// CHECK:STDOUT:   %.loc19: %SubobjectDestroy.type = converted %Adapter.ref.loc19, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.4e1]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeAdapter.ref: %MakeAdapter.type = name_ref MakeAdapter, file.%MakeAdapter.decl [concrete = constants.%MakeAdapter]
// CHECK:STDOUT:   %.loc25_15.1: ref %Adapter = temporary_storage
// CHECK:STDOUT:   %MakeAdapter.call: init %Adapter to %.loc25_15.1 = call %MakeAdapter.ref()
// CHECK:STDOUT:   %.loc25_15.2: ref %Adapter = temporary %.loc25_15.1, %MakeAdapter.call
// CHECK:STDOUT:   %Destroy.facet.loc25_15.1: %Destroy.type = facet_value constants.%Adapter, (constants.%DestroyImpl.impl_witness.66a, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet.b27]
// CHECK:STDOUT:   %.loc25_15.3: %Destroy.type = converted constants.%Adapter, %Destroy.facet.loc25_15.1 [concrete = constants.%Destroy.facet.b27]
// CHECK:STDOUT:   %Destroy.facet.loc25_15.2: %Destroy.type = facet_value constants.%Adapter, (constants.%DestroyImpl.impl_witness.66a, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet.b27]
// CHECK:STDOUT:   %.loc25_15.4: %Destroy.type = converted constants.%Adapter, %Destroy.facet.loc25_15.2 [concrete = constants.%Destroy.facet.b27]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc25_15.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_11.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_11.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_11.3(%self.param: ref %Adapter) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc19_11.1: ref %HasNonTrivialDestruction = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc19_11.1: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%DestroyImpl.impl_witness.d18, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   %.loc19_11.2: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc19_11.1 [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   %Destroy.facet.loc19_11.2: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%DestroyImpl.impl_witness.d18, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   %.loc19_11.3: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc19_11.2 [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc19_11.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_destroy_adapter_with_destroy_impl.carbon = $nontrivial_destroy_adapter_with_destroy_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasTrivialDestruction: type = class_type @HasTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %Adapter: type = class_type @Adapter [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1de: <witness> = impl_witness @Adapter.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %MakeAdapter.type: type = fn_type @MakeAdapter [concrete]
// CHECK:STDOUT:   %MakeAdapter: %MakeAdapter.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_11.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4e1: %SubobjectDestroy.type = facet_value %Adapter, (%custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %Adapter, (%DestroyImpl.impl_witness.1de, %custom_witness.d60edf.3) [concrete]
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
// CHECK:STDOUT:   %Adapter.ref.loc17: type = name_ref Adapter, file.%Adapter.decl [concrete = constants.%Adapter]
// CHECK:STDOUT:   %Core.ref.loc17: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Adapter.ref.loc17, (constants.%custom_witness.d60edf.3) [concrete = constants.%SubobjectDestroy.facet.4e1]
// CHECK:STDOUT:   %.loc17: %SubobjectDestroy.type = converted %Adapter.ref.loc17, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.4e1]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeAdapter.ref: %MakeAdapter.type = name_ref MakeAdapter, file.%MakeAdapter.decl [concrete = constants.%MakeAdapter]
// CHECK:STDOUT:   %.loc23_15.1: ref %Adapter = temporary_storage
// CHECK:STDOUT:   %MakeAdapter.call: init %Adapter to %.loc23_15.1 = call %MakeAdapter.ref()
// CHECK:STDOUT:   %.loc23_15.2: ref %Adapter = temporary %.loc23_15.1, %MakeAdapter.call
// CHECK:STDOUT:   %Destroy.facet.loc23_15.1: %Destroy.type = facet_value constants.%Adapter, (constants.%DestroyImpl.impl_witness.1de, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc23_15.3: %Destroy.type = converted constants.%Adapter, %Destroy.facet.loc23_15.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc23_15.2: %Destroy.type = facet_value constants.%Adapter, (constants.%DestroyImpl.impl_witness.1de, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc23_15.4: %Destroy.type = converted constants.%Adapter, %Destroy.facet.loc23_15.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc23_15.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_11.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_11.2(%self.param: ref %HasTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_11.3(%self.param: ref %Adapter) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_struct_adapter.carbon = $nontrivial_struct_adapter
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness @HasNonTrivialDestruction.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %Adapter: type = class_type @Adapter [concrete]
// CHECK:STDOUT:   %struct_type.x.y.222: type = struct_type {.x: %HasNonTrivialDestruction, .y: %HasNonTrivialDestruction} [concrete]
// CHECK:STDOUT:   %MakeAdapter.type: type = fn_type @MakeAdapter [concrete]
// CHECK:STDOUT:   %MakeAdapter: %MakeAdapter.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_11.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_11.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.57b: %Destroy.type = facet_value %HasNonTrivialDestruction, (%DestroyImpl.impl_witness.d18, %custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.69c: %SubobjectDestroy.type = facet_value %struct_type.x.y.222, (%custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_11.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.005: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.69c) [concrete]
// CHECK:STDOUT:   %Destroy.facet.6a6: %Destroy.type = facet_value %struct_type.x.y.222, (%DestroyImpl.impl_witness.005, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4e1: %SubobjectDestroy.type = facet_value %Adapter, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.66a: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.4e1) [concrete]
// CHECK:STDOUT:   %Destroy.facet.b27: %Destroy.type = facet_value %Adapter, (%DestroyImpl.impl_witness.66a, %custom_witness.d60edf.4) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.9f8: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.9f8), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Adapter.ref.loc17: type = name_ref Adapter, file.%Adapter.decl [concrete = constants.%Adapter]
// CHECK:STDOUT:   %Core.ref.loc17: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Adapter.ref.loc17, (constants.%custom_witness.d60edf.4) [concrete = constants.%SubobjectDestroy.facet.4e1]
// CHECK:STDOUT:   %.loc17: %SubobjectDestroy.type = converted %Adapter.ref.loc17, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.4e1]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeAdapter.ref: %MakeAdapter.type = name_ref MakeAdapter, file.%MakeAdapter.decl [concrete = constants.%MakeAdapter]
// CHECK:STDOUT:   %.loc23_15.1: ref %Adapter = temporary_storage
// CHECK:STDOUT:   %MakeAdapter.call: init %Adapter to %.loc23_15.1 = call %MakeAdapter.ref()
// CHECK:STDOUT:   %.loc23_15.2: ref %Adapter = temporary %.loc23_15.1, %MakeAdapter.call
// CHECK:STDOUT:   %Destroy.facet.loc23_15.1: %Destroy.type = facet_value constants.%Adapter, (constants.%DestroyImpl.impl_witness.66a, constants.%custom_witness.d60edf.4) [concrete = constants.%Destroy.facet.b27]
// CHECK:STDOUT:   %.loc23_15.3: %Destroy.type = converted constants.%Adapter, %Destroy.facet.loc23_15.1 [concrete = constants.%Destroy.facet.b27]
// CHECK:STDOUT:   %Destroy.facet.loc23_15.2: %Destroy.type = facet_value constants.%Adapter, (constants.%DestroyImpl.impl_witness.66a, constants.%custom_witness.d60edf.4) [concrete = constants.%Destroy.facet.b27]
// CHECK:STDOUT:   %.loc23_15.4: %Destroy.type = converted constants.%Adapter, %Destroy.facet.loc23_15.2 [concrete = constants.%Destroy.facet.b27]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc23_15.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_11.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_11.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_11.3(%self.param: ref %struct_type.x.y.222) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc17_11.1: ref %HasNonTrivialDestruction = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc17_11.1: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%DestroyImpl.impl_witness.d18, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   %.loc17_11.2: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc17_11.1 [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   %Destroy.facet.loc17_11.2: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%DestroyImpl.impl_witness.d18, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   %.loc17_11.3: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc17_11.2 [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc17_11.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc17_11.1)
// CHECK:STDOUT:   %.loc17_11.4: ref %HasNonTrivialDestruction = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc17_11.3: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%DestroyImpl.impl_witness.d18, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   %.loc17_11.5: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc17_11.3 [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   %Destroy.facet.loc17_11.4: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%DestroyImpl.impl_witness.d18, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   %.loc17_11.6: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc17_11.4 [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc17_11.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc17_11.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_11.4(%self.param: ref %Adapter) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc17_11.1: ref %struct_type.x.y.222 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc17_11.1: %Destroy.type = facet_value constants.%struct_type.x.y.222, (constants.%DestroyImpl.impl_witness.005, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet.6a6]
// CHECK:STDOUT:   %.loc17_11.2: %Destroy.type = converted constants.%struct_type.x.y.222, %Destroy.facet.loc17_11.1 [concrete = constants.%Destroy.facet.6a6]
// CHECK:STDOUT:   %Destroy.facet.loc17_11.2: %Destroy.type = facet_value constants.%struct_type.x.y.222, (constants.%DestroyImpl.impl_witness.005, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet.6a6]
// CHECK:STDOUT:   %.loc17_11.3: %Destroy.type = converted constants.%struct_type.x.y.222, %Destroy.facet.loc17_11.2 [concrete = constants.%Destroy.facet.6a6]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc17_11.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nontrivial_nontrivial_tuple_adapter.carbon = $nontrivial_nontrivial_tuple_adapter
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %HasTrivialDestruction: type = class_type @HasTrivialDestruction [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %HasNonTrivialDestruction: type = class_type @HasNonTrivialDestruction [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d18: <witness> = impl_witness @HasNonTrivialDestruction.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Adapter: type = class_type @Adapter [concrete]
// CHECK:STDOUT:   %tuple.type.aad: type = tuple_type (%HasNonTrivialDestruction, %HasTrivialDestruction) [concrete]
// CHECK:STDOUT:   %MakeAdapter.type: type = fn_type @MakeAdapter [concrete]
// CHECK:STDOUT:   %MakeAdapter: %MakeAdapter.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_11.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_11.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.57b: %Destroy.type = facet_value %HasNonTrivialDestruction, (%DestroyImpl.impl_witness.d18, %custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.35d: %SubobjectDestroy.type = facet_value %tuple.type.aad, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_11.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.5: %SubobjectDestroy.WithSelf.Op.type.2cb159.5 = struct_value () [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.7e7: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.35d) [concrete]
// CHECK:STDOUT:   %Destroy.facet.85c: %Destroy.type = facet_value %tuple.type.aad, (%DestroyImpl.impl_witness.7e7, %custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.4e1: %SubobjectDestroy.type = facet_value %Adapter, (%custom_witness.d60edf.5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.66a: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.4e1) [concrete]
// CHECK:STDOUT:   %Destroy.facet.b27: %Destroy.type = facet_value %Adapter, (%DestroyImpl.impl_witness.66a, %custom_witness.d60edf.5) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.9f8: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.9f8), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/parts/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/parts/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Adapter.ref.loc19: type = name_ref Adapter, file.%Adapter.decl [concrete = constants.%Adapter]
// CHECK:STDOUT:   %Core.ref.loc19: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %SubobjectDestroy.ref: type = name_ref SubobjectDestroy, imports.%Core.SubobjectDestroy [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %SubobjectDestroy.facet: %SubobjectDestroy.type = facet_value %Adapter.ref.loc19, (constants.%custom_witness.d60edf.5) [concrete = constants.%SubobjectDestroy.facet.4e1]
// CHECK:STDOUT:   %.loc19: %SubobjectDestroy.type = converted %Adapter.ref.loc19, %SubobjectDestroy.facet [concrete = constants.%SubobjectDestroy.facet.4e1]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MakeAdapter.ref: %MakeAdapter.type = name_ref MakeAdapter, file.%MakeAdapter.decl [concrete = constants.%MakeAdapter]
// CHECK:STDOUT:   %.loc25_15.1: ref %Adapter = temporary_storage
// CHECK:STDOUT:   %MakeAdapter.call: init %Adapter to %.loc25_15.1 = call %MakeAdapter.ref()
// CHECK:STDOUT:   %.loc25_15.2: ref %Adapter = temporary %.loc25_15.1, %MakeAdapter.call
// CHECK:STDOUT:   %Destroy.facet.loc25_15.1: %Destroy.type = facet_value constants.%Adapter, (constants.%DestroyImpl.impl_witness.66a, constants.%custom_witness.d60edf.5) [concrete = constants.%Destroy.facet.b27]
// CHECK:STDOUT:   %.loc25_15.3: %Destroy.type = converted constants.%Adapter, %Destroy.facet.loc25_15.1 [concrete = constants.%Destroy.facet.b27]
// CHECK:STDOUT:   %Destroy.facet.loc25_15.2: %Destroy.type = facet_value constants.%Adapter, (constants.%DestroyImpl.impl_witness.66a, constants.%custom_witness.d60edf.5) [concrete = constants.%Destroy.facet.b27]
// CHECK:STDOUT:   %.loc25_15.4: %Destroy.type = converted constants.%Adapter, %Destroy.facet.loc25_15.2 [concrete = constants.%Destroy.facet.b27]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc25_15.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_11.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_11.2(%self.param: ref %HasNonTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_11.3(%self.param: ref %HasTrivialDestruction) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_11.4(%self.param: ref %tuple.type.aad) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1]
// CHECK:STDOUT:   %tuple.elem1: ref %HasTrivialDestruction = tuple_access %self.param, element1
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0]
// CHECK:STDOUT:   %tuple.elem0: ref %HasNonTrivialDestruction = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc19_11.1: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%DestroyImpl.impl_witness.d18, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   %.loc19_11.1: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc19_11.1 [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   %Destroy.facet.loc19_11.2: %Destroy.type = facet_value constants.%HasNonTrivialDestruction, (constants.%DestroyImpl.impl_witness.d18, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   %.loc19_11.2: %Destroy.type = converted constants.%HasNonTrivialDestruction, %Destroy.facet.loc19_11.2 [concrete = constants.%Destroy.facet.57b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_11.5(%self.param: ref %Adapter) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc19_11.1: ref %tuple.type.aad = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc19_11.1: %Destroy.type = facet_value constants.%tuple.type.aad, (constants.%DestroyImpl.impl_witness.7e7, constants.%custom_witness.d60edf.4) [concrete = constants.%Destroy.facet.85c]
// CHECK:STDOUT:   %.loc19_11.2: %Destroy.type = converted constants.%tuple.type.aad, %Destroy.facet.loc19_11.1 [concrete = constants.%Destroy.facet.85c]
// CHECK:STDOUT:   %Destroy.facet.loc19_11.2: %Destroy.type = facet_value constants.%tuple.type.aad, (constants.%DestroyImpl.impl_witness.7e7, constants.%custom_witness.d60edf.4) [concrete = constants.%Destroy.facet.85c]
// CHECK:STDOUT:   %.loc19_11.3: %Destroy.type = converted constants.%tuple.type.aad, %Destroy.facet.loc19_11.2 [concrete = constants.%Destroy.facet.85c]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc19_11.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
