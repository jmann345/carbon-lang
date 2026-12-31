// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/partial/adapter.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/partial/adapter.carbon

// --- complete_adapter.carbon

library "[[@TEST_NAME]]";

base class Base {
  virtual fn F(unused self) {}
  fn Make() -> partial Self { return {}; }
}
base class Adapter {
  adapt Base;
  fn Make() -> partial Self { return Base.Make() as (partial Self); }
}
base class AdapterOfAdapter {
  adapt Adapter;
  fn Make() -> partial Self { return Base.Make() as (partial Self); }
}
base class AdapterOfPartial {
  adapt partial Base;
  fn Make() -> partial Self { return Base.Make() as (partial Self); }
}

// The vtable pointer is that of the class at the end of the chain of adapters.
fn Complete() {
  //@dump-sem-ir-begin
  var unused adapter: Adapter = Adapter.Make();
  var unused twice: const AdapterOfAdapter = AdapterOfAdapter.Make();
  //@dump-sem-ir-end
}

// The object of an adapter of a `partial` class stays partial, until it is
// converted to the class.
fn StayPartial() {
  //@dump-sem-ir-begin
  var unused adapter: AdapterOfPartial = AdapterOfPartial.Make();
  //@dump-sem-ir-end
}

// --- adapter_as_base_class.carbon

library "[[@TEST_NAME]]";

base class Base {
  virtual fn F(unused self) {}
  fn Make() -> partial Self { return {}; }
}
base class Adapter {
  adapt Base;
  fn Make() -> partial Self { return Base.Make() as (partial Self); }
}

base class OnAdapter {
  extend base: Adapter;
  // No derived class stores the vtable pointer of `Base`, so it is stored here,
  // even in a `partial` object.
  //@dump-sem-ir-begin
  fn Make() -> partial Self { return {.base = Adapter.Make()}; }
  //@dump-sem-ir-end
}

// --- unknown_class.carbon

library "[[@TEST_NAME]]";

base class Adapter(T: Core.Destroy) {
  adapt T;
}

interface Maker {
  fn Make() -> Self;
}

// TODO: Only a specific tells whether `T` has a vtable pointer. Store it there.
// Here the object has it already, because it was complete before.
fn Complete[T: Maker & Core.Destroy](unused p: T*) -> Adapter(T) {
  //@dump-sem-ir-begin
  return T.(Maker.Make)() as (partial Adapter(T));
  //@dump-sem-ir-end
}

// --- complete_adapted.carbon

library "[[@TEST_NAME]]";

base class Base {
  virtual fn F(unused self) {}
  fn Make() -> partial Self { return {}; }
}
base class Derived {
  extend base: Base;
  fn Make() -> partial Self { return {.base = Base.Make()}; }
}
base class AdapterOfPartial {
  adapt partial Derived;
  fn Make() -> Self { return Derived.Make() as Self; }
  fn MakePartial() -> partial Self { return Derived.Make() as (partial Self); }
}

// The conversion to the class completes the object, and the vtable pointer is
// that of the class.
fn Complete() {
  //@dump-sem-ir-begin
  var unused object: Derived = AdapterOfPartial.Make() as Derived;
  var unused from_partial: Derived = AdapterOfPartial.MakePartial() as Derived;
  let unused value: Base = AdapterOfPartial.Make() as Base;
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- complete_adapter.carbon = $complete_adapter
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %.edf: type = partial_type %Base [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %Adapter: type = class_type @Adapter [concrete]
// CHECK:STDOUT:   %.4e9: type = partial_type %Adapter [concrete]
// CHECK:STDOUT:   %Adapter.Make.type: type = fn_type @Adapter.Make [concrete]
// CHECK:STDOUT:   %Adapter.Make: %Adapter.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %AdapterOfAdapter: type = class_type @AdapterOfAdapter [concrete]
// CHECK:STDOUT:   %.b00: type = partial_type %AdapterOfAdapter [concrete]
// CHECK:STDOUT:   %AdapterOfAdapter.Make.type: type = fn_type @AdapterOfAdapter.Make [concrete]
// CHECK:STDOUT:   %AdapterOfAdapter.Make: %AdapterOfAdapter.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %AdapterOfPartial: type = class_type @AdapterOfPartial [concrete]
// CHECK:STDOUT:   %.16e: type = partial_type %AdapterOfPartial [concrete]
// CHECK:STDOUT:   %AdapterOfPartial.Make.type: type = fn_type @AdapterOfPartial.Make [concrete]
// CHECK:STDOUT:   %AdapterOfPartial.Make: %AdapterOfPartial.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.e90: type = pattern_type %Adapter [concrete]
// CHECK:STDOUT:   %adapter.patt.efd: %pattern_type.e90 = ref_binding_pattern adapter [concrete]
// CHECK:STDOUT:   %adapter.var_patt.652: %pattern_type.e90 = var_pattern %adapter.patt.efd [concrete]
// CHECK:STDOUT:   %Base.vtable_ptr: ref %ptr.454 = vtable_ptr @Base.vtable [concrete]
// CHECK:STDOUT:   %const.46f: type = const_type %AdapterOfAdapter [concrete]
// CHECK:STDOUT:   %pattern_type.b04: type = pattern_type %const.46f [concrete]
// CHECK:STDOUT:   %twice.patt: %pattern_type.b04 = ref_binding_pattern twice [concrete]
// CHECK:STDOUT:   %twice.var_patt: %pattern_type.b04 = var_pattern %twice.patt [concrete]
// CHECK:STDOUT:   %pattern_type.188: type = pattern_type %AdapterOfPartial [concrete]
// CHECK:STDOUT:   %adapter.patt.427: %pattern_type.188 = ref_binding_pattern adapter [concrete]
// CHECK:STDOUT:   %adapter.var_patt.7f3: %pattern_type.188 = var_pattern %adapter.patt.427 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Base.vtable {
// CHECK:STDOUT:   invalid
// CHECK:STDOUT:   @Base.%Base.F.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Complete() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %adapter.var: ref %Adapter = var_storage %adapter.var_patt
// CHECK:STDOUT:   %Adapter.ref.loc24_33: type = name_ref Adapter, file.%Adapter.decl [concrete = constants.%Adapter]
// CHECK:STDOUT:   %Make.ref.loc24: %Adapter.Make.type = name_ref Make, @Adapter.%Adapter.Make.decl [concrete = constants.%Adapter.Make]
// CHECK:STDOUT:   %.loc24_3.1: ref %Adapter = splice_block %adapter.var {}
// CHECK:STDOUT:   %Adapter.Make.call: init %.4e9 to %.loc24_3.1 = call %Make.ref.loc24()
// CHECK:STDOUT:   %.loc24_46.1: ref %Base = as_compatible %.loc24_3.1
// CHECK:STDOUT:   %Base.vtable_ptr.loc24: ref %ptr.454 = vtable_ptr @Base.vtable [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc24_46.2: ref %ptr.454 = class_element_access %.loc24_46.1, element0
// CHECK:STDOUT:   %.loc24_46.3: init %ptr.454 to %.loc24_46.2 = in_place_init %Base.vtable_ptr.loc24 [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc24_46.4: init %Adapter = update_init %Adapter.Make.call, %.loc24_46.3
// CHECK:STDOUT:   %.loc24_3.2: init %Adapter = converted %Adapter.Make.call, %.loc24_46.4
// CHECK:STDOUT:   assign %adapter.var, %.loc24_3.2
// CHECK:STDOUT:   %Adapter.ref.loc24_23: type = name_ref Adapter, file.%Adapter.decl [concrete = constants.%Adapter]
// CHECK:STDOUT:   %adapter: ref %Adapter = wrapper_binding adapter, %adapter.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %adapter.patt: %pattern_type.e90 = ref_binding_pattern adapter [concrete = constants.%adapter.patt.efd]
// CHECK:STDOUT:     %adapter.var_patt: %pattern_type.e90 = var_pattern %adapter.patt [concrete = constants.%adapter.var_patt.652]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %twice.var: ref %const.46f = var_storage %twice.var_patt
// CHECK:STDOUT:   %AdapterOfAdapter.ref.loc25_46: type = name_ref AdapterOfAdapter, file.%AdapterOfAdapter.decl [concrete = constants.%AdapterOfAdapter]
// CHECK:STDOUT:   %Make.ref.loc25: %AdapterOfAdapter.Make.type = name_ref Make, @AdapterOfAdapter.%AdapterOfAdapter.Make.decl [concrete = constants.%AdapterOfAdapter.Make]
// CHECK:STDOUT:   %.loc25_3.1: ref %const.46f = splice_block %twice.var {}
// CHECK:STDOUT:   %AdapterOfAdapter.Make.call: init %.b00 to %.loc25_3.1 = call %Make.ref.loc25()
// CHECK:STDOUT:   %.loc25_68.1: ref %Base = as_compatible %.loc25_3.1
// CHECK:STDOUT:   %Base.vtable_ptr.loc25: ref %ptr.454 = vtable_ptr @Base.vtable [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc25_68.2: ref %ptr.454 = class_element_access %.loc25_68.1, element0
// CHECK:STDOUT:   %.loc25_68.3: init %ptr.454 to %.loc25_68.2 = in_place_init %Base.vtable_ptr.loc25 [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc25_68.4: init %const.46f = update_init %AdapterOfAdapter.Make.call, %.loc25_68.3
// CHECK:STDOUT:   %.loc25_3.2: init %const.46f = converted %AdapterOfAdapter.Make.call, %.loc25_68.4
// CHECK:STDOUT:   assign %twice.var, %.loc25_3.2
// CHECK:STDOUT:   %.loc25_21: type = splice_block %const [concrete = constants.%const.46f] {
// CHECK:STDOUT:     %AdapterOfAdapter.ref.loc25_27: type = name_ref AdapterOfAdapter, file.%AdapterOfAdapter.decl [concrete = constants.%AdapterOfAdapter]
// CHECK:STDOUT:     %const: type = const_type %AdapterOfAdapter.ref.loc25_27 [concrete = constants.%const.46f]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %twice: ref %const.46f = wrapper_binding twice, %twice.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %twice.patt: %pattern_type.b04 = ref_binding_pattern twice [concrete = constants.%twice.patt]
// CHECK:STDOUT:     %twice.var_patt: %pattern_type.b04 = var_pattern %twice.patt [concrete = constants.%twice.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_3.1(%self.param: ref %Base) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc25_3.1(%self.param: ref %Base) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_3.2(%self.param: ref %Adapter) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc25_3.2(%self.param: ref %Adapter) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_3.3(%self.param: ref %AdapterOfAdapter) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc25_3.3(%self.param: ref %AdapterOfAdapter) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_3.4(%self.param: ref %const.46f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @StayPartial() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %adapter.var: ref %AdapterOfPartial = var_storage %adapter.var_patt
// CHECK:STDOUT:   %AdapterOfPartial.ref.loc33_42: type = name_ref AdapterOfPartial, file.%AdapterOfPartial.decl [concrete = constants.%AdapterOfPartial]
// CHECK:STDOUT:   %Make.ref: %AdapterOfPartial.Make.type = name_ref Make, @AdapterOfPartial.%AdapterOfPartial.Make.decl [concrete = constants.%AdapterOfPartial.Make]
// CHECK:STDOUT:   %.loc33_3.1: ref %AdapterOfPartial = splice_block %adapter.var {}
// CHECK:STDOUT:   %AdapterOfPartial.Make.call: init %.16e to %.loc33_3.1 = call %Make.ref()
// CHECK:STDOUT:   %.loc33_3.2: init %AdapterOfPartial = as_compatible %AdapterOfPartial.Make.call
// CHECK:STDOUT:   %.loc33_3.3: init %AdapterOfPartial = converted %AdapterOfPartial.Make.call, %.loc33_3.2
// CHECK:STDOUT:   assign %adapter.var, %.loc33_3.3
// CHECK:STDOUT:   %AdapterOfPartial.ref.loc33_23: type = name_ref AdapterOfPartial, file.%AdapterOfPartial.decl [concrete = constants.%AdapterOfPartial]
// CHECK:STDOUT:   %adapter: ref %AdapterOfPartial = wrapper_binding adapter, %adapter.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %adapter.patt: %pattern_type.188 = ref_binding_pattern adapter [concrete = constants.%adapter.patt.427]
// CHECK:STDOUT:     %adapter.var_patt: %pattern_type.188 = var_pattern %adapter.patt [concrete = constants.%adapter.var_patt.7f3]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc33_3.1(%self.param: ref %.edf) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc33_3.2(%self.param: ref %AdapterOfPartial) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc33(%self.param: ref %AdapterOfPartial) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- adapter_as_base_class.carbon = $adapter_as_base_class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %Adapter: type = class_type @Adapter [concrete]
// CHECK:STDOUT:   %.4e9: type = partial_type %Adapter [concrete]
// CHECK:STDOUT:   %Adapter.Make.type: type = fn_type @Adapter.Make [concrete]
// CHECK:STDOUT:   %Adapter.Make: %Adapter.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %OnAdapter: type = class_type @OnAdapter [concrete]
// CHECK:STDOUT:   %.70c: type = partial_type %OnAdapter [concrete]
// CHECK:STDOUT:   %.7f3: Core.Form = init_form %.70c [concrete]
// CHECK:STDOUT:   %pattern_type.8f5: type = pattern_type %.70c [concrete]
// CHECK:STDOUT:   %return.param_patt.fd2: %pattern_type.8f5 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.eda: %pattern_type.8f5 = return_slot_pattern %return.param_patt.fd2, %.70c [concrete]
// CHECK:STDOUT:   %OnAdapter.Make.type: type = fn_type @OnAdapter.Make [concrete]
// CHECK:STDOUT:   %OnAdapter.Make: %OnAdapter.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.base.978: type = struct_type {.base: %.4e9} [concrete]
// CHECK:STDOUT:   %Base.vtable_ptr: ref %ptr.454 = vtable_ptr @Base.vtable [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @OnAdapter {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %OnAdapter.Make.decl: %OnAdapter.Make.type = fn_decl @OnAdapter.Make [concrete = constants.%OnAdapter.Make] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.8f5 = out_param_pattern [concrete = constants.%return.param_patt.fd2]
// CHECK:STDOUT:     %return.patt: %pattern_type.8f5 = return_slot_pattern %return.param_patt, %.loc18_16.1 [concrete = constants.%return.patt.eda]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, constants.%OnAdapter [concrete = constants.%OnAdapter]
// CHECK:STDOUT:     %.loc18_16.1: type = partial_type %Self.ref [concrete = constants.%.70c]
// CHECK:STDOUT:     %.loc18_16.2: Core.Form = init_form %.loc18_16.1 [concrete = constants.%.7f3]
// CHECK:STDOUT:     %return.param: ref %.70c = out_param call_param0
// CHECK:STDOUT:     %return: ref %.70c = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%OnAdapter
// CHECK:STDOUT:   .Adapter = <poisoned>
// CHECK:STDOUT:   .base = %.loc14
// CHECK:STDOUT:   .Make = %OnAdapter.Make.decl
// CHECK:STDOUT:   extend %Adapter.ref
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Base.vtable {
// CHECK:STDOUT:   invalid
// CHECK:STDOUT:   @Base.%Base.F.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @OnAdapter.Make() -> out %return.param: %.70c {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Adapter.ref: type = name_ref Adapter, file.%Adapter.decl [concrete = constants.%Adapter]
// CHECK:STDOUT:   %Make.ref: %Adapter.Make.type = name_ref Make, @Adapter.%Adapter.Make.decl [concrete = constants.%Adapter.Make]
// CHECK:STDOUT:   %.loc18_61.1: ref %.4e9 = class_element_access %return.param, element0
// CHECK:STDOUT:   %Adapter.Make.call: init %.4e9 to %.loc18_61.1 = call %Make.ref()
// CHECK:STDOUT:   %.loc18_61.2: %struct_type.base.978 = struct_literal (%Adapter.Make.call)
// CHECK:STDOUT:   %.loc18_61.3: ref %Adapter = class_element_access %return.param, element0
// CHECK:STDOUT:   %.loc18_61.4: ref %Base = as_compatible %.loc18_61.3
// CHECK:STDOUT:   %Base.vtable_ptr: ref %ptr.454 = vtable_ptr @Base.vtable [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc18_61.5: ref %ptr.454 = class_element_access %.loc18_61.4, element0
// CHECK:STDOUT:   %.loc18_61.6: init %ptr.454 to %.loc18_61.5 = in_place_init %Base.vtable_ptr [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc18_61.7: init %Adapter = update_init %Adapter.Make.call, %.loc18_61.6
// CHECK:STDOUT:   %.loc18_61.8: init %Adapter = as_compatible %.loc18_61.7
// CHECK:STDOUT:   %.loc18_61.9: init %.70c to %return.param = class_init (%.loc18_61.8)
// CHECK:STDOUT:   %.loc18_62: init %.70c = converted %.loc18_61.2, %.loc18_61.9
// CHECK:STDOUT:   return %.loc18_62 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- unknown_class.carbon = $unknown_class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %Adapter.type: type = parameterized_class_name_type @Adapter [concrete]
// CHECK:STDOUT:   %Adapter.generic: %Adapter.type = struct_value () [concrete]
// CHECK:STDOUT:   %Maker.type: type = facet_type <@Maker> [concrete]
// CHECK:STDOUT:   %Maker.assoc_type: type = assoc_entity_type @Maker [concrete]
// CHECK:STDOUT:   %assoc0.479: %Maker.assoc_type = assoc_entity element0, @Maker.WithSelf.%Maker.WithSelf.Make.decl [concrete]
// CHECK:STDOUT:   %facet_type.23a: type = facet_type <@Maker & @Destroy> [concrete]
// CHECK:STDOUT:   %pattern_type.44b: type = pattern_type %facet_type.23a [concrete]
// CHECK:STDOUT:   %T.patt.3a3: %pattern_type.44b = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.c30: %facet_type.23a = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.c05: type = facet_access_type %T.c30 [symbolic]
// CHECK:STDOUT:   %ptr.6f1: type = ptr_type %T.as_type.c05 [symbolic]
// CHECK:STDOUT:   %pattern_type.2dc: type = pattern_type %ptr.6f1 [symbolic]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.2dc = value_param_pattern [symbolic]
// CHECK:STDOUT:   %p.patt: %pattern_type.2dc = wrapper_binding_pattern p, %p.param_patt [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %T.c30, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.cc5: <witness> = lookup_impl_witness %T.c30, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %T.as_type.c05, (%DestroyImpl.lookup_impl_witness.cc5, %SubobjectDestroy.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %Adapter.8d3: type = class_type @Adapter, @Adapter(%Destroy.facet) [symbolic]
// CHECK:STDOUT:   %.213: Core.Form = init_form %Adapter.8d3 [symbolic]
// CHECK:STDOUT:   %pattern_type.9d7: type = pattern_type %Adapter.8d3 [symbolic]
// CHECK:STDOUT:   %return.param_patt.b3f: %pattern_type.9d7 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.11d: %pattern_type.9d7 = return_slot_pattern %return.param_patt.b3f, %Adapter.8d3 [symbolic]
// CHECK:STDOUT:   %Maker.lookup_impl_witness: <witness> = lookup_impl_witness %T.c30, @Maker [symbolic]
// CHECK:STDOUT:   %Maker.facet: %Maker.type = facet_value %T.as_type.c05, (%Maker.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %Maker.WithSelf.Make.type.d34: type = fn_type @Maker.WithSelf.Make, @Maker.WithSelf(%Maker.facet) [symbolic]
// CHECK:STDOUT:   %.ca1: type = fn_type_with_self_type %Maker.WithSelf.Make.type.d34, %Maker.facet [symbolic]
// CHECK:STDOUT:   %impl.elem0.561: %.ca1 = impl_witness_access %Maker.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.d60: <specific function> = specific_impl_function %impl.elem0.561, @Maker.WithSelf.Make(%Maker.facet) [symbolic]
// CHECK:STDOUT:   %.f91: type = partial_type %Adapter.8d3 [symbolic]
// CHECK:STDOUT:   %require_complete.a02: <witness> = require_complete_type %.f91 [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Complete(%T.loc14_14.2: %facet_type.23a) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Maker.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc14_14.1, @Maker [symbolic = %Maker.lookup_impl_witness (constants.%Maker.lookup_impl_witness)]
// CHECK:STDOUT:   %Maker.facet.loc16_11.2: %Maker.type = facet_value %T.as_type.loc14_49.1, (%Maker.lookup_impl_witness) [symbolic = %Maker.facet.loc16_11.2 (constants.%Maker.facet)]
// CHECK:STDOUT:   %Maker.WithSelf.Make.type: type = fn_type @Maker.WithSelf.Make, @Maker.WithSelf(%Maker.facet.loc16_11.2) [symbolic = %Maker.WithSelf.Make.type (constants.%Maker.WithSelf.Make.type.d34)]
// CHECK:STDOUT:   %.loc16_11.2: type = fn_type_with_self_type %Maker.WithSelf.Make.type, %Maker.facet.loc16_11.2 [symbolic = %.loc16_11.2 (constants.%.ca1)]
// CHECK:STDOUT:   %impl.elem0.loc16_11.2: @Complete.%.loc16_11.2 (%.ca1) = impl_witness_access %Maker.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc16_11.2 (constants.%impl.elem0.561)]
// CHECK:STDOUT:   %specific_impl_fn.loc16_11.2: <specific function> = specific_impl_function %impl.elem0.loc16_11.2, @Maker.WithSelf.Make(%Maker.facet.loc16_11.2) [symbolic = %specific_impl_fn.loc16_11.2 (constants.%specific_impl_fn.d60)]
// CHECK:STDOUT:   %.loc16_31.2: type = partial_type %Adapter.loc14_64.1 [symbolic = %.loc16_31.2 (constants.%.f91)]
// CHECK:STDOUT:   %require_complete.loc16: <witness> = require_complete_type %.loc16_31.2 [symbolic = %require_complete.loc16 (constants.%require_complete.a02)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%p.param: @Complete.%ptr.loc14_49.1 (%ptr.6f1)) -> out %return.param: @Complete.%Adapter.loc14_64.1 (%Adapter.8d3) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %T.ref.loc16_10: %facet_type.23a = name_ref T, %T.loc14_14.2 [symbolic = %T.loc14_14.1 (constants.%T.c30)]
// CHECK:STDOUT:     %Maker.ref.loc16: type = name_ref Maker, file.%Maker.decl [concrete = constants.%Maker.type]
// CHECK:STDOUT:     %Make.ref: %Maker.assoc_type = name_ref Make, @Maker.WithSelf.%assoc0 [concrete = constants.%assoc0.479]
// CHECK:STDOUT:     %T.as_type.loc16_11: type = facet_access_type %T.ref.loc16_10 [symbolic = %T.as_type.loc14_49.1 (constants.%T.as_type.c05)]
// CHECK:STDOUT:     %Maker.facet.loc16_11.1: %Maker.type = facet_value %T.as_type.loc16_11, (constants.%Maker.lookup_impl_witness) [symbolic = %Maker.facet.loc16_11.2 (constants.%Maker.facet)]
// CHECK:STDOUT:     %.loc16_11.1: %Maker.type = converted %T.ref.loc16_10, %Maker.facet.loc16_11.1 [symbolic = %Maker.facet.loc16_11.2 (constants.%Maker.facet)]
// CHECK:STDOUT:     %impl.elem0.loc16_11.1: @Complete.%.loc16_11.2 (%.ca1) = impl_witness_access constants.%Maker.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc16_11.2 (constants.%impl.elem0.561)]
// CHECK:STDOUT:     %specific_impl_fn.loc16_11.1: <specific function> = specific_impl_function %impl.elem0.loc16_11.1, @Maker.WithSelf.Make(constants.%Maker.facet) [symbolic = %specific_impl_fn.loc16_11.2 (constants.%specific_impl_fn.d60)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %Maker.WithSelf.Make.call: init @Complete.%T.as_type.loc14_49.1 (%T.as_type.c05) to %.loc14_64.1 = call %specific_impl_fn.loc16_11.1()
// CHECK:STDOUT:     %Adapter.ref.loc16: %Adapter.type = name_ref Adapter, file.%Adapter.decl [concrete = constants.%Adapter.generic]
// CHECK:STDOUT:     %T.ref.loc16_47: %facet_type.23a = name_ref T, %T.loc14_14.2 [symbolic = %T.loc14_14.1 (constants.%T.c30)]
// CHECK:STDOUT:     %T.as_type.loc16_48: type = facet_access_type %T.ref.loc16_47 [symbolic = %T.as_type.loc14_49.1 (constants.%T.as_type.c05)]
// CHECK:STDOUT:     %Destroy.facet.loc16: %Destroy.type = facet_value %T.as_type.loc16_48, (constants.%DestroyImpl.lookup_impl_witness.cc5, constants.%SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc14_64.1 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %.loc16_48: %Destroy.type = converted %T.ref.loc16_47, %Destroy.facet.loc16 [symbolic = %Destroy.facet.loc14_64.1 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %Adapter.loc16: type = class_type @Adapter, @Adapter(constants.%Destroy.facet) [symbolic = %Adapter.loc14_64.1 (constants.%Adapter.8d3)]
// CHECK:STDOUT:     %.loc16_31.1: type = partial_type %Adapter.loc16 [symbolic = %.loc16_31.2 (constants.%.f91)]
// CHECK:STDOUT:     %.loc16_27.1: init @Complete.%.loc16_31.2 (%.f91) = as_compatible %Maker.WithSelf.Make.call
// CHECK:STDOUT:     %.loc16_27.2: init @Complete.%.loc16_31.2 (%.f91) = converted %Maker.WithSelf.Make.call, %.loc16_27.1
// CHECK:STDOUT:     %.loc16_50.1: init @Complete.%Adapter.loc14_64.1 (%Adapter.8d3) = as_compatible %.loc16_27.2
// CHECK:STDOUT:     %.loc16_50.2: init @Complete.%Adapter.loc14_64.1 (%Adapter.8d3) = converted %.loc16_27.2, %.loc16_50.1
// CHECK:STDOUT:     return %.loc16_50.2 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Complete(constants.%T.c30) {
// CHECK:STDOUT:   %T.patt.loc14_14.2 => constants.%T.patt.3a3
// CHECK:STDOUT:   %T.loc14_14.1 => constants.%T.c30
// CHECK:STDOUT:   %T.as_type.loc14_49.1 => constants.%T.as_type.c05
// CHECK:STDOUT:   %ptr.loc14_49.1 => constants.%ptr.6f1
// CHECK:STDOUT:   %pattern_type.loc14_46 => constants.%pattern_type.2dc
// CHECK:STDOUT:   %p.param_patt.loc14_46.2 => constants.%p.param_patt
// CHECK:STDOUT:   %p.patt.loc14_46.2 => constants.%p.patt
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.lookup_impl_witness.cc5
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%SubobjectDestroy.lookup_impl_witness
// CHECK:STDOUT:   %Destroy.facet.loc14_64.1 => constants.%Destroy.facet
// CHECK:STDOUT:   %Adapter.loc14_64.1 => constants.%Adapter.8d3
// CHECK:STDOUT:   %.loc14_64.2 => constants.%.213
// CHECK:STDOUT:   %pattern_type.loc14_64 => constants.%pattern_type.9d7
// CHECK:STDOUT:   %return.param_patt.loc14_64.2 => constants.%return.param_patt.b3f
// CHECK:STDOUT:   %return.patt.loc14_52.2 => constants.%return.patt.11d
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- complete_adapted.carbon = $complete_adapted
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %pattern_type.912: type = pattern_type %Base [concrete]
// CHECK:STDOUT:   %Base.F.type: type = fn_type @Base.F [concrete]
// CHECK:STDOUT:   %Base.F: %Base.F.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %.546: type = partial_type %Derived [concrete]
// CHECK:STDOUT:   %AdapterOfPartial: type = class_type @AdapterOfPartial [concrete]
// CHECK:STDOUT:   %AdapterOfPartial.Make.type: type = fn_type @AdapterOfPartial.Make [concrete]
// CHECK:STDOUT:   %AdapterOfPartial.Make: %AdapterOfPartial.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %.16e: type = partial_type %AdapterOfPartial [concrete]
// CHECK:STDOUT:   %AdapterOfPartial.MakePartial.type: type = fn_type @AdapterOfPartial.MakePartial [concrete]
// CHECK:STDOUT:   %AdapterOfPartial.MakePartial: %AdapterOfPartial.MakePartial.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.746: type = pattern_type %Derived [concrete]
// CHECK:STDOUT:   %object.patt: %pattern_type.746 = ref_binding_pattern object [concrete]
// CHECK:STDOUT:   %object.var_patt: %pattern_type.746 = var_pattern %object.patt [concrete]
// CHECK:STDOUT:   %Derived.vtable_ptr: ref %ptr.454 = vtable_ptr @Derived.vtable [concrete]
// CHECK:STDOUT:   %from_partial.patt: %pattern_type.746 = ref_binding_pattern from_partial [concrete]
// CHECK:STDOUT:   %from_partial.var_patt: %pattern_type.746 = var_pattern %from_partial.patt [concrete]
// CHECK:STDOUT:   %value.patt: %pattern_type.912 = value_binding_pattern value [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Base.vtable {
// CHECK:STDOUT:   invalid
// CHECK:STDOUT:   @Base.%Base.F.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Derived.vtable {
// CHECK:STDOUT:   invalid
// CHECK:STDOUT:   constants.%Base.F
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Complete() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %object.var: ref %Derived = var_storage %object.var_patt
// CHECK:STDOUT:   %AdapterOfPartial.ref.loc22: type = name_ref AdapterOfPartial, file.%AdapterOfPartial.decl [concrete = constants.%AdapterOfPartial]
// CHECK:STDOUT:   %Make.ref.loc22: %AdapterOfPartial.Make.type = name_ref Make, @AdapterOfPartial.%AdapterOfPartial.Make.decl [concrete = constants.%AdapterOfPartial.Make]
// CHECK:STDOUT:   %.loc22_3: ref %Derived = splice_block %object.var {}
// CHECK:STDOUT:   %AdapterOfPartial.Make.call.loc22: init %AdapterOfPartial to %.loc22_3 = call %Make.ref.loc22()
// CHECK:STDOUT:   %Derived.ref.loc22_59: type = name_ref Derived, file.%Derived.decl [concrete = constants.%Derived]
// CHECK:STDOUT:   %.loc22_54.1: ref %Derived = as_compatible %.loc22_3
// CHECK:STDOUT:   %Derived.vtable_ptr.loc22: ref %ptr.454 = vtable_ptr @Derived.vtable [concrete = constants.%Derived.vtable_ptr]
// CHECK:STDOUT:   %.loc22_54.2: ref %Base = class_element_access %.loc22_54.1, element0
// CHECK:STDOUT:   %.loc22_54.3: ref %ptr.454 = class_element_access %.loc22_54.2, element0
// CHECK:STDOUT:   %.loc22_54.4: init %ptr.454 to %.loc22_54.3 = in_place_init %Derived.vtable_ptr.loc22 [concrete = constants.%Derived.vtable_ptr]
// CHECK:STDOUT:   %.loc22_54.5: init %AdapterOfPartial = update_init %AdapterOfPartial.Make.call.loc22, %.loc22_54.4
// CHECK:STDOUT:   %.loc22_56.1: init %Derived = as_compatible %.loc22_54.5
// CHECK:STDOUT:   %.loc22_56.2: init %Derived = converted %AdapterOfPartial.Make.call.loc22, %.loc22_56.1
// CHECK:STDOUT:   assign %object.var, %.loc22_56.2
// CHECK:STDOUT:   %Derived.ref.loc22_22: type = name_ref Derived, file.%Derived.decl [concrete = constants.%Derived]
// CHECK:STDOUT:   %object: ref %Derived = wrapper_binding object, %object.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %object.patt: %pattern_type.746 = ref_binding_pattern object [concrete = constants.%object.patt]
// CHECK:STDOUT:     %object.var_patt: %pattern_type.746 = var_pattern %object.patt [concrete = constants.%object.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %from_partial.var: ref %Derived = var_storage %from_partial.var_patt
// CHECK:STDOUT:   %AdapterOfPartial.ref.loc23: type = name_ref AdapterOfPartial, file.%AdapterOfPartial.decl [concrete = constants.%AdapterOfPartial]
// CHECK:STDOUT:   %MakePartial.ref: %AdapterOfPartial.MakePartial.type = name_ref MakePartial, @AdapterOfPartial.%AdapterOfPartial.MakePartial.decl [concrete = constants.%AdapterOfPartial.MakePartial]
// CHECK:STDOUT:   %.loc23_3: ref %Derived = splice_block %from_partial.var {}
// CHECK:STDOUT:   %AdapterOfPartial.MakePartial.call: init %.16e to %.loc23_3 = call %MakePartial.ref()
// CHECK:STDOUT:   %Derived.ref.loc23_72: type = name_ref Derived, file.%Derived.decl [concrete = constants.%Derived]
// CHECK:STDOUT:   %.loc23_67.1: ref %Derived = as_compatible %.loc23_3
// CHECK:STDOUT:   %Derived.vtable_ptr.loc23: ref %ptr.454 = vtable_ptr @Derived.vtable [concrete = constants.%Derived.vtable_ptr]
// CHECK:STDOUT:   %.loc23_67.2: ref %Base = class_element_access %.loc23_67.1, element0
// CHECK:STDOUT:   %.loc23_67.3: ref %ptr.454 = class_element_access %.loc23_67.2, element0
// CHECK:STDOUT:   %.loc23_67.4: init %ptr.454 to %.loc23_67.3 = in_place_init %Derived.vtable_ptr.loc23 [concrete = constants.%Derived.vtable_ptr]
// CHECK:STDOUT:   %.loc23_67.5: init %AdapterOfPartial = update_init %AdapterOfPartial.MakePartial.call, %.loc23_67.4
// CHECK:STDOUT:   %.loc23_69.1: init %Derived = as_compatible %.loc23_67.5
// CHECK:STDOUT:   %.loc23_69.2: init %Derived = converted %AdapterOfPartial.MakePartial.call, %.loc23_69.1
// CHECK:STDOUT:   assign %from_partial.var, %.loc23_69.2
// CHECK:STDOUT:   %Derived.ref.loc23_28: type = name_ref Derived, file.%Derived.decl [concrete = constants.%Derived]
// CHECK:STDOUT:   %from_partial: ref %Derived = wrapper_binding from_partial, %from_partial.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %from_partial.patt: %pattern_type.746 = ref_binding_pattern from_partial [concrete = constants.%from_partial.patt]
// CHECK:STDOUT:     %from_partial.var_patt: %pattern_type.746 = var_pattern %from_partial.patt [concrete = constants.%from_partial.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %AdapterOfPartial.ref.loc24: type = name_ref AdapterOfPartial, file.%AdapterOfPartial.decl [concrete = constants.%AdapterOfPartial]
// CHECK:STDOUT:   %Make.ref.loc24: %AdapterOfPartial.Make.type = name_ref Make, @AdapterOfPartial.%AdapterOfPartial.Make.decl [concrete = constants.%AdapterOfPartial.Make]
// CHECK:STDOUT:   %.loc24_50.1: ref %AdapterOfPartial = temporary_storage
// CHECK:STDOUT:   %AdapterOfPartial.Make.call.loc24: init %AdapterOfPartial to %.loc24_50.1 = call %Make.ref.loc24()
// CHECK:STDOUT:   %Base.ref.loc24_55: type = name_ref Base, file.%Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:   %.loc24_50.2: ref %Derived = as_compatible %.loc24_50.1
// CHECK:STDOUT:   %Derived.vtable_ptr.loc24: ref %ptr.454 = vtable_ptr @Derived.vtable [concrete = constants.%Derived.vtable_ptr]
// CHECK:STDOUT:   %.loc24_50.3: ref %Base = class_element_access %.loc24_50.2, element0
// CHECK:STDOUT:   %.loc24_50.4: ref %ptr.454 = class_element_access %.loc24_50.3, element0
// CHECK:STDOUT:   %.loc24_50.5: init %ptr.454 to %.loc24_50.4 = in_place_init %Derived.vtable_ptr.loc24 [concrete = constants.%Derived.vtable_ptr]
// CHECK:STDOUT:   %.loc24_50.6: init %AdapterOfPartial = update_init %AdapterOfPartial.Make.call.loc24, %.loc24_50.5
// CHECK:STDOUT:   %.loc24_50.7: ref %AdapterOfPartial = temporary %.loc24_50.1, %.loc24_50.6
// CHECK:STDOUT:   %.loc24_52.1: ref %Base = class_element_access %.loc24_50.7, element0
// CHECK:STDOUT:   %.loc24_52.2: ref %Base = converted %AdapterOfPartial.Make.call.loc24, %.loc24_52.1
// CHECK:STDOUT:   %.loc24_52.3: %Base = acquire_value %.loc24_52.2
// CHECK:STDOUT:   %Base.ref.loc24_21: type = name_ref Base, file.%Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:   %value: %Base = wrapper_binding value, %.loc24_52.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %value.patt: %pattern_type.912 = value_binding_pattern value [concrete = constants.%value.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_50.1(%self.param: ref %Base) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc24_50.1(%self.param: ref %Base) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_50.2(%self.param: ref %.546) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_50.3(%self.param: ref %Derived) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc24_50.2(%self.param: ref %Derived) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_50.4(%self.param: ref %AdapterOfPartial) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc24_50.3(%self.param: ref %AdapterOfPartial) = "no_op";
// CHECK:STDOUT:
