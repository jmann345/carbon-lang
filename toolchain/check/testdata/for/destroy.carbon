// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/for.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/for/destroy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/for/destroy.carbon

// The variable of a `for` is destroyed in the blocks where a pass ends: that of
// `break` and that of the end of the body. The block after the loop, which the
// end of the range also reaches, destroys only the last optional element and the
// range.

// --- variable.carbon

library "[[@TEST_NAME]]";

class Element {
  impl as Core.Copy { fn Op(self) -> Self; }
  impl as Core.DestroyImpl { fn Op(ref self); }
}

class Range {
  impl as Core.DestroyImpl { fn Op(ref self); }
  impl as Core.Iterate where .ElementType = Element and .CursorType = () {
    fn NewCursor(self) -> ();
    fn Next(self, ref cursor: ()) -> Core.Optional(Element);
  }
}

fn MakeRange() -> Range;
fn IsLast(element: Element) -> bool;

//@dump-sem-ir-begin
fn For() {
  for (var element: Element in MakeRange()) {
    if (IsLast(element)) {
      break;
    }
  }
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- variable.carbon = $variable
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Element: type = class_type @Element [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.e36: <witness> = impl_witness @Element.as.Copy.impl.%Copy.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.06f: type = pattern_type %Element [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %Element, (%Copy.impl_witness.e36) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.2f2: <witness> = impl_witness @Element.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %Range: type = class_type @Range [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.304: <witness> = impl_witness @Range.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %T.dd2: %Copy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.39d: type = facet_access_type %T.dd2 [symbolic]
// CHECK:STDOUT:   %Optional.83b: type = class_type @Optional, @Optional(%T.dd2) [symbolic]
// CHECK:STDOUT:   %Optional.elem.e40: type = unbound_element_type %Optional.83b, %T.as_type.39d [symbolic]
// CHECK:STDOUT:   %Optional.elem.864: type = unbound_element_type %Optional.83b, bool [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.430: type = fn_type @Optional.Get, @Optional(%T.dd2) [symbolic]
// CHECK:STDOUT:   %Optional.Get.7a9: %Optional.Get.type.430 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.a24: type = fn_type @Optional.HasValue, @Optional(%T.dd2) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.558: %Optional.HasValue.type.a24 = struct_value () [symbolic]
// CHECK:STDOUT:   %Iterate.impl_witness: <witness> = impl_witness @Range.as.Iterate.impl.%Iterate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Range.as.Iterate.impl.NewCursor.type: type = fn_type @Range.as.Iterate.impl.NewCursor [concrete]
// CHECK:STDOUT:   %Range.as.Iterate.impl.NewCursor: %Range.as.Iterate.impl.NewCursor.type = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.bcf: type = class_type @Optional, @Optional(%Copy.facet) [concrete]
// CHECK:STDOUT:   %Range.as.Iterate.impl.Next.type: type = fn_type @Range.as.Iterate.impl.Next [concrete]
// CHECK:STDOUT:   %Range.as.Iterate.impl.Next: %Range.as.Iterate.impl.Next.type = struct_value () [concrete]
// CHECK:STDOUT:   %Iterate.facet.be3: %Iterate.type = facet_value %Range, (%Iterate.impl_witness) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.c4e: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.be3) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.0e8: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.be3) [concrete]
// CHECK:STDOUT:   %MakeRange.type: type = fn_type @MakeRange [concrete]
// CHECK:STDOUT:   %MakeRange: %MakeRange.type = struct_value () [concrete]
// CHECK:STDOUT:   %IsLast.type: type = fn_type @IsLast [concrete]
// CHECK:STDOUT:   %IsLast: %IsLast.type = struct_value () [concrete]
// CHECK:STDOUT:   %For.type: type = fn_type @For [concrete]
// CHECK:STDOUT:   %For: %For.type = struct_value () [concrete]
// CHECK:STDOUT:   %element.patt.562: %pattern_type.06f = ref_binding_pattern element [concrete]
// CHECK:STDOUT:   %element.var_patt: %pattern_type.06f = var_pattern %element.patt.562 [concrete]
// CHECK:STDOUT:   %.206: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.c4e, %Iterate.facet.be3 [concrete]
// CHECK:STDOUT:   %.483: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.0e8, %Iterate.facet.be3 [concrete]
// CHECK:STDOUT:   %Optional.HasValue.type.524: type = fn_type @Optional.HasValue, @Optional(%Copy.facet) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.92c: %Optional.HasValue.type.524 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.2e8: type = fn_type @Optional.Get, @Optional(%Copy.facet) [concrete]
// CHECK:STDOUT:   %Optional.Get.008: %Optional.Get.type.2e8 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.elem.3d7: type = unbound_element_type %Optional.bcf, bool [concrete]
// CHECK:STDOUT:   %Optional.elem.758: type = unbound_element_type %Optional.bcf, %Element [concrete]
// CHECK:STDOUT:   %struct_type.has_value.value.6b4: type = struct_type {.has_value: bool, .value: %Element} [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %Optional.HasValue.92c, @Optional.HasValue(%Copy.facet) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Optional.Get.008, @Optional.Get(%Copy.facet) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_8.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.ac3: %Destroy.type = facet_value %Element, (%DestroyImpl.impl_witness.2f2, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_43.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.5: %SubobjectDestroy.WithSelf.Op.type.6870fd.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f76: %SubobjectDestroy.type = facet_value %Optional.bcf, (%custom_witness.b80ef6.5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.578: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f76) [concrete]
// CHECK:STDOUT:   %Destroy.facet.914: %Destroy.type = facet_value %Optional.bcf, (%DestroyImpl.impl_witness.578, %custom_witness.b80ef6.5) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_42 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.7: %SubobjectDestroy.WithSelf.Op.type.6870fd.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.30f: %Destroy.type = facet_value %Range, (%DestroyImpl.impl_witness.304, %custom_witness.b80ef6.7) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.338: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.a24) = import_ref Core//prelude/parts/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.558)]
// CHECK:STDOUT:   %Core.import_ref.b1a: @Optional.%Optional.Get.type (%Optional.Get.type.430) = import_ref Core//prelude/parts/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.7a9)]
// CHECK:STDOUT:   %Core.import_ref.b42: @Optional.%Optional.elem.1 (%Optional.elem.864) = import_ref Core//prelude/parts/iterate, inst{{[0-9A-F]+}} [indirect], loaded [concrete = %field_decl.13c]
// CHECK:STDOUT:   %Core.import_ref.0a0: @Optional.%Optional.elem.2 (%Optional.elem.e40) = import_ref Core//prelude/parts/iterate, inst{{[0-9A-F]+}} [indirect], loaded [concrete = %field_decl.c67]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.b77 = import_ref Core//prelude/parts/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %field_decl.c67: @Optional.%Optional.elem.2 (%Optional.elem.e40) = field_decl value, element1, %Core.import_ref.b77 [concrete] in {}
// CHECK:STDOUT:   %Core.import_ref.b0d0 = import_ref Core//prelude/parts/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %field_decl.13c: @Optional.%Optional.elem.1 (%Optional.elem.864) = field_decl has_value, element0, %Core.import_ref.b0d0 [concrete] in {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %For.decl: %For.type = fn_decl @For [concrete = constants.%For] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @For() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %element.var: ref %Element = var_storage %element.var_patt
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %element.patt: %pattern_type.06f = ref_binding_pattern element [concrete = constants.%element.patt.562]
// CHECK:STDOUT:     %element.var_patt: %pattern_type.06f = var_pattern %element.patt [concrete = constants.%element.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MakeRange.ref: %MakeRange.type = name_ref MakeRange, file.%MakeRange.decl [concrete = constants.%MakeRange]
// CHECK:STDOUT:   %.loc22_42.1: ref %Range = temporary_storage
// CHECK:STDOUT:   %MakeRange.call: init %Range to %.loc22_42.1 = call %MakeRange.ref()
// CHECK:STDOUT:   %.loc22_42.2: ref %Range = temporary %.loc22_42.1, %MakeRange.call
// CHECK:STDOUT:   %impl.elem2: %.206 = impl_witness_access constants.%Iterate.impl_witness, element2 [concrete = constants.%Range.as.Iterate.impl.NewCursor]
// CHECK:STDOUT:   %bound_method.loc22_43.1: <bound method> = bound_method %.loc22_42.2, %impl.elem2
// CHECK:STDOUT:   %.loc22_42.3: %Range = acquire_value %.loc22_42.2
// CHECK:STDOUT:   %Range.as.Iterate.impl.NewCursor.call: init %empty_tuple.type = call %bound_method.loc22_43.1(%.loc22_42.3)
// CHECK:STDOUT:   %var: ref %empty_tuple.type = var_storage invalid
// CHECK:STDOUT:   assign %var, %Range.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.483 = impl_witness_access constants.%Iterate.impl_witness, element3 [concrete = constants.%Range.as.Iterate.impl.Next]
// CHECK:STDOUT:   %bound_method.loc22_43.2: <bound method> = bound_method %.loc22_42.2, %impl.elem3
// CHECK:STDOUT:   %.loc22_43.1: ref %Optional.bcf = temporary_storage
// CHECK:STDOUT:   %.loc22_42.4: %Range = acquire_value %.loc22_42.2
// CHECK:STDOUT:   %Range.as.Iterate.impl.Next.call: init %Optional.bcf to %.loc22_43.1 = call %bound_method.loc22_43.2(%.loc22_42.4, %var)
// CHECK:STDOUT:   %.loc22_43.2: ref %Optional.bcf = temporary %.loc22_43.1, %Range.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc22_43.3: %Optional.HasValue.type.524 = specific_constant imports.%Core.import_ref.338, @Optional(constants.%Copy.facet) [concrete = constants.%Optional.HasValue.92c]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.524 = name_ref HasValue, %.loc22_43.3 [concrete = constants.%Optional.HasValue.92c]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc22_43.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%Copy.facet) [concrete = constants.%Optional.HasValue.specific_fn]
// CHECK:STDOUT:   %bound_method.loc22_43.3: <bound method> = bound_method %.loc22_43.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc22_43.4: %Optional.bcf = acquire_value %.loc22_43.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc22_43.3(%.loc22_43.4)
// CHECK:STDOUT:   %.loc22_43.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc22_43.6: bool = converted %Optional.HasValue.call, %.loc22_43.5
// CHECK:STDOUT:   if %.loc22_43.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc22_43.7: %Optional.Get.type.2e8 = specific_constant imports.%Core.import_ref.b1a, @Optional(constants.%Copy.facet) [concrete = constants.%Optional.Get.008]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.2e8 = name_ref Get, %.loc22_43.7 [concrete = constants.%Optional.Get.008]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc22_43.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%Copy.facet) [concrete = constants.%Optional.Get.specific_fn]
// CHECK:STDOUT:   %bound_method.loc22_43.4: <bound method> = bound_method %.loc22_43.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc22_8.1: ref %Element = splice_block %element.var {}
// CHECK:STDOUT:   %.loc22_43.8: %Optional.bcf = acquire_value %.loc22_43.2
// CHECK:STDOUT:   %Optional.Get.call: init %Element to %.loc22_8.1 = call %bound_method.loc22_43.4(%.loc22_43.8)
// CHECK:STDOUT:   assign %element.var, %Optional.Get.call
// CHECK:STDOUT:   %Element.ref: type = name_ref Element, file.%Element.decl [concrete = constants.%Element]
// CHECK:STDOUT:   %element: ref %Element = wrapper_binding element, %element.var
// CHECK:STDOUT:   %IsLast.ref: %IsLast.type = name_ref IsLast, file.%IsLast.decl [concrete = constants.%IsLast]
// CHECK:STDOUT:   %element.ref: ref %Element = name_ref element, %element
// CHECK:STDOUT:   %.loc23_16: %Element = acquire_value %element.ref
// CHECK:STDOUT:   %IsLast.call: init bool = call %IsLast.ref(%.loc23_16)
// CHECK:STDOUT:   %.loc23_24.1: bool = value_of_initializer %IsLast.call
// CHECK:STDOUT:   %.loc23_24.2: bool = converted %IsLast.call, %.loc23_24.1
// CHECK:STDOUT:   if %.loc23_24.2 br !if.then else br !if.else
// CHECK:STDOUT:
// CHECK:STDOUT: !if.then:
// CHECK:STDOUT:   %Destroy.facet.loc22_8.1: %Destroy.type = facet_value constants.%Element, (constants.%DestroyImpl.impl_witness.2f2, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.ac3]
// CHECK:STDOUT:   %.loc22_8.2: %Destroy.type = converted constants.%Element, %Destroy.facet.loc22_8.1 [concrete = constants.%Destroy.facet.ac3]
// CHECK:STDOUT:   %Destroy.facet.loc22_8.2: %Destroy.type = facet_value constants.%Element, (constants.%DestroyImpl.impl_witness.2f2, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.ac3]
// CHECK:STDOUT:   %.loc22_8.3: %Destroy.type = converted constants.%Element, %Destroy.facet.loc22_8.2 [concrete = constants.%Destroy.facet.ac3]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc22_8.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%element.var)
// CHECK:STDOUT:   br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !if.else:
// CHECK:STDOUT:   %Destroy.facet.loc22_8.3: %Destroy.type = facet_value constants.%Element, (constants.%DestroyImpl.impl_witness.2f2, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.ac3]
// CHECK:STDOUT:   %.loc22_8.4: %Destroy.type = converted constants.%Element, %Destroy.facet.loc22_8.3 [concrete = constants.%Destroy.facet.ac3]
// CHECK:STDOUT:   %Destroy.facet.loc22_8.4: %Destroy.type = facet_value constants.%Element, (constants.%DestroyImpl.impl_witness.2f2, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.ac3]
// CHECK:STDOUT:   %.loc22_8.5: %Destroy.type = converted constants.%Element, %Destroy.facet.loc22_8.4 [concrete = constants.%Destroy.facet.ac3]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc22_8.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%element.var)
// CHECK:STDOUT:   %Destroy.facet.loc22_43.1: %Destroy.type = facet_value constants.%Optional.bcf, (constants.%DestroyImpl.impl_witness.578, constants.%custom_witness.b80ef6.5) [concrete = constants.%Destroy.facet.914]
// CHECK:STDOUT:   %.loc22_43.9: %Destroy.type = converted constants.%Optional.bcf, %Destroy.facet.loc22_43.1 [concrete = constants.%Destroy.facet.914]
// CHECK:STDOUT:   %Destroy.facet.loc22_43.2: %Destroy.type = facet_value constants.%Optional.bcf, (constants.%DestroyImpl.impl_witness.578, constants.%custom_witness.b80ef6.5) [concrete = constants.%Destroy.facet.914]
// CHECK:STDOUT:   %.loc22_43.10: %Destroy.type = converted constants.%Optional.bcf, %Destroy.facet.loc22_43.2 [concrete = constants.%Destroy.facet.914]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc22_43.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc22_43.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc22_43.3: %Destroy.type = facet_value constants.%Optional.bcf, (constants.%DestroyImpl.impl_witness.578, constants.%custom_witness.b80ef6.5) [concrete = constants.%Destroy.facet.914]
// CHECK:STDOUT:   %.loc22_43.11: %Destroy.type = converted constants.%Optional.bcf, %Destroy.facet.loc22_43.3 [concrete = constants.%Destroy.facet.914]
// CHECK:STDOUT:   %Destroy.facet.loc22_43.4: %Destroy.type = facet_value constants.%Optional.bcf, (constants.%DestroyImpl.impl_witness.578, constants.%custom_witness.b80ef6.5) [concrete = constants.%Destroy.facet.914]
// CHECK:STDOUT:   %.loc22_43.12: %Destroy.type = converted constants.%Optional.bcf, %Destroy.facet.loc22_43.4 [concrete = constants.%Destroy.facet.914]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc22_43.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc22_43.2)
// CHECK:STDOUT:   %Destroy.facet.loc22_42.1: %Destroy.type = facet_value constants.%Range, (constants.%DestroyImpl.impl_witness.304, constants.%custom_witness.b80ef6.7) [concrete = constants.%Destroy.facet.30f]
// CHECK:STDOUT:   %.loc22_42.5: %Destroy.type = converted constants.%Range, %Destroy.facet.loc22_42.1 [concrete = constants.%Destroy.facet.30f]
// CHECK:STDOUT:   %Destroy.facet.loc22_42.2: %Destroy.type = facet_value constants.%Range, (constants.%DestroyImpl.impl_witness.304, constants.%custom_witness.b80ef6.7) [concrete = constants.%Destroy.facet.30f]
// CHECK:STDOUT:   %.loc22_42.6: %Destroy.type = converted constants.%Range, %Destroy.facet.loc22_42.2 [concrete = constants.%Destroy.facet.30f]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc22_42: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc22_42.2)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_8.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_8.2(%self.param: ref %Element) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_43.1(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_43.2(%self.param: ref %struct_type.has_value.value.6b4) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc22_43.1: ref %Element = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc22_43.1: %Destroy.type = facet_value constants.%Element, (constants.%DestroyImpl.impl_witness.2f2, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.ac3]
// CHECK:STDOUT:   %.loc22_43.2: %Destroy.type = converted constants.%Element, %Destroy.facet.loc22_43.1 [concrete = constants.%Destroy.facet.ac3]
// CHECK:STDOUT:   %Destroy.facet.loc22_43.2: %Destroy.type = facet_value constants.%Element, (constants.%DestroyImpl.impl_witness.2f2, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.ac3]
// CHECK:STDOUT:   %.loc22_43.3: %Destroy.type = converted constants.%Element, %Destroy.facet.loc22_43.2 [concrete = constants.%Destroy.facet.ac3]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc22_43.1)
// CHECK:STDOUT:   %.loc22_43.4: ref bool = struct_access %self.param, element0
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_43.3(%self.param: ref %Optional.bcf) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %value.ref: %Optional.elem.758 = name_ref value, imports.%Core.import_ref.0a0 [concrete = imports.%field_decl.c67]
// CHECK:STDOUT:   %.loc22_43.1: ref %Element = class_element_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc22_43.1: %Destroy.type = facet_value constants.%Element, (constants.%DestroyImpl.impl_witness.2f2, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.ac3]
// CHECK:STDOUT:   %.loc22_43.2: %Destroy.type = converted constants.%Element, %Destroy.facet.loc22_43.1 [concrete = constants.%Destroy.facet.ac3]
// CHECK:STDOUT:   %Destroy.facet.loc22_43.2: %Destroy.type = facet_value constants.%Element, (constants.%DestroyImpl.impl_witness.2f2, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.ac3]
// CHECK:STDOUT:   %.loc22_43.3: %Destroy.type = converted constants.%Element, %Destroy.facet.loc22_43.2 [concrete = constants.%Destroy.facet.ac3]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc22_43.1)
// CHECK:STDOUT:   %has_value.ref: %Optional.elem.3d7 = name_ref has_value, imports.%Core.import_ref.b42 [concrete = imports.%field_decl.13c]
// CHECK:STDOUT:   %.loc22_43.4: ref bool = class_element_access %self.param, element0
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_43.4(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_42(%self.param: ref %Range) = "no_op";
// CHECK:STDOUT:
