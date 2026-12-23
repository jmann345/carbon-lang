// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/adapter/destroy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/adapter/destroy.carbon

// Fork (OP-2, fork/optional2/plan.md §4): an adapter declares no fields, and
// its object is an object of the adapted type (docs/design/classes.md,
// "Adapters"), so destroying an adapter destroys it as the adapted type (fork
// design F-016): the adapter's `SubobjectDestroy` calls the adapted type's
// `SelfDestruct` when that type has destruction work, and is the no-op builtin
// when it has none.

// --- destructible.carbon

library "[[@TEST_NAME]]";

class P {
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

class AdaptP {
  adapt P;
}

class AdaptAdaptP {
  adapt AdaptP;
}

fn MakeP() -> P;

//@dump-sem-ir-begin
fn F() {
  var unused a: AdaptP = MakeP() as AdaptP;
  var unused b: AdaptAdaptP = MakeP() as AdaptAdaptP;
}
//@dump-sem-ir-end

// --- trivial.carbon

library "[[@TEST_NAME]]";

class AdaptI32 {
  adapt i32;
}

fn MakeAdaptI32() -> AdaptI32;

//@dump-sem-ir-begin
fn G() {
  var unused c: AdaptI32 = MakeAdaptI32();
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- destructible.carbon = $destructible
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %P: type = class_type @P [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f86: <witness> = impl_witness @P.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %AdaptP: type = class_type @AdaptP [concrete]
// CHECK:STDOUT:   %AdaptAdaptP: type = class_type @AdaptAdaptP [concrete]
// CHECK:STDOUT:   %MakeP.type: type = fn_type @MakeP [concrete]
// CHECK:STDOUT:   %MakeP: %MakeP.type = struct_value () [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.c89: type = pattern_type %AdaptP [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type.c89 = ref_binding_pattern a [concrete]
// CHECK:STDOUT:   %a.var_patt: %pattern_type.c89 = var_pattern %a.patt [concrete]
// CHECK:STDOUT:   %pattern_type.bc6: type = pattern_type %AdaptAdaptP [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.bc6 = ref_binding_pattern b [concrete]
// CHECK:STDOUT:   %b.var_patt: %pattern_type.bc6 = var_pattern %b.patt [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc23_3.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc23_3.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.9cd: %Destroy.type = facet_value %P, (%DestroyImpl.impl_witness.f86, %custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.7da: %SubobjectDestroy.type = facet_value %AdaptP, (%custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc23_3.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d47: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.7da) [concrete]
// CHECK:STDOUT:   %Destroy.facet.aaf: %Destroy.type = facet_value %AdaptP, (%DestroyImpl.impl_witness.d47, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.444: %SubobjectDestroy.type = facet_value %AdaptAdaptP, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.bc5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.444) [concrete]
// CHECK:STDOUT:   %Destroy.facet.2e5: %Destroy.type = facet_value %AdaptAdaptP, (%DestroyImpl.impl_witness.bc5, %custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.9f8: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.9f8), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.var: ref %AdaptP = var_storage %a.var_patt
// CHECK:STDOUT:   %MakeP.ref.loc22: %MakeP.type = name_ref MakeP, file.%MakeP.decl [concrete = constants.%MakeP]
// CHECK:STDOUT:   %.loc22_3.1: ref %AdaptP = splice_block %a.var {}
// CHECK:STDOUT:   %MakeP.call.loc22: init %P to %.loc22_3.1 = call %MakeP.ref.loc22()
// CHECK:STDOUT:   %AdaptP.ref.loc22_37: type = name_ref AdaptP, file.%AdaptP.decl [concrete = constants.%AdaptP]
// CHECK:STDOUT:   %.loc22_34.1: init %AdaptP = as_compatible %MakeP.call.loc22
// CHECK:STDOUT:   %.loc22_34.2: init %AdaptP = converted %MakeP.call.loc22, %.loc22_34.1
// CHECK:STDOUT:   assign %a.var, %.loc22_34.2
// CHECK:STDOUT:   %AdaptP.ref.loc22_17: type = name_ref AdaptP, file.%AdaptP.decl [concrete = constants.%AdaptP]
// CHECK:STDOUT:   %a: ref %AdaptP = wrapper_binding a, %a.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.c89 = ref_binding_pattern a [concrete = constants.%a.patt]
// CHECK:STDOUT:     %a.var_patt: %pattern_type.c89 = var_pattern %a.patt [concrete = constants.%a.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b.var: ref %AdaptAdaptP = var_storage %b.var_patt
// CHECK:STDOUT:   %MakeP.ref.loc23: %MakeP.type = name_ref MakeP, file.%MakeP.decl [concrete = constants.%MakeP]
// CHECK:STDOUT:   %.loc23_3.1: ref %AdaptAdaptP = splice_block %b.var {}
// CHECK:STDOUT:   %MakeP.call.loc23: init %P to %.loc23_3.1 = call %MakeP.ref.loc23()
// CHECK:STDOUT:   %AdaptAdaptP.ref.loc23_42: type = name_ref AdaptAdaptP, file.%AdaptAdaptP.decl [concrete = constants.%AdaptAdaptP]
// CHECK:STDOUT:   %.loc23_39.1: init %AdaptAdaptP = as_compatible %MakeP.call.loc23
// CHECK:STDOUT:   %.loc23_39.2: init %AdaptAdaptP = converted %MakeP.call.loc23, %.loc23_39.1
// CHECK:STDOUT:   assign %b.var, %.loc23_39.2
// CHECK:STDOUT:   %AdaptAdaptP.ref.loc23_17: type = name_ref AdaptAdaptP, file.%AdaptAdaptP.decl [concrete = constants.%AdaptAdaptP]
// CHECK:STDOUT:   %b: ref %AdaptAdaptP = wrapper_binding b, %b.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.bc6 = ref_binding_pattern b [concrete = constants.%b.patt]
// CHECK:STDOUT:     %b.var_patt: %pattern_type.bc6 = var_pattern %b.patt [concrete = constants.%b.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Destroy.facet.loc23_3.1: %Destroy.type = facet_value constants.%AdaptAdaptP, (constants.%DestroyImpl.impl_witness.bc5, constants.%custom_witness.d60edf.4) [concrete = constants.%Destroy.facet.2e5]
// CHECK:STDOUT:   %.loc23_3.2: %Destroy.type = converted constants.%AdaptAdaptP, %Destroy.facet.loc23_3.1 [concrete = constants.%Destroy.facet.2e5]
// CHECK:STDOUT:   %Destroy.facet.loc23_3.2: %Destroy.type = facet_value constants.%AdaptAdaptP, (constants.%DestroyImpl.impl_witness.bc5, constants.%custom_witness.d60edf.4) [concrete = constants.%Destroy.facet.2e5]
// CHECK:STDOUT:   %.loc23_3.3: %Destroy.type = converted constants.%AdaptAdaptP, %Destroy.facet.loc23_3.2 [concrete = constants.%Destroy.facet.2e5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc23: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%b.var)
// CHECK:STDOUT:   %Destroy.facet.loc22_3.1: %Destroy.type = facet_value constants.%AdaptP, (constants.%DestroyImpl.impl_witness.d47, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet.aaf]
// CHECK:STDOUT:   %.loc22_3.2: %Destroy.type = converted constants.%AdaptP, %Destroy.facet.loc22_3.1 [concrete = constants.%Destroy.facet.aaf]
// CHECK:STDOUT:   %Destroy.facet.loc22_3.2: %Destroy.type = facet_value constants.%AdaptP, (constants.%DestroyImpl.impl_witness.d47, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet.aaf]
// CHECK:STDOUT:   %.loc22_3.3: %Destroy.type = converted constants.%AdaptP, %Destroy.facet.loc22_3.2 [concrete = constants.%Destroy.facet.aaf]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc22: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%a.var)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_3.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_3.2(%self.param: ref %P) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_3.3(%self.param: ref %AdaptP) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc23_3.1: ref %P = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc23_3.1: %Destroy.type = facet_value constants.%P, (constants.%DestroyImpl.impl_witness.f86, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet.9cd]
// CHECK:STDOUT:   %.loc23_3.2: %Destroy.type = converted constants.%P, %Destroy.facet.loc23_3.1 [concrete = constants.%Destroy.facet.9cd]
// CHECK:STDOUT:   %Destroy.facet.loc23_3.2: %Destroy.type = facet_value constants.%P, (constants.%DestroyImpl.impl_witness.f86, constants.%custom_witness.d60edf.2) [concrete = constants.%Destroy.facet.9cd]
// CHECK:STDOUT:   %.loc23_3.3: %Destroy.type = converted constants.%P, %Destroy.facet.loc23_3.2 [concrete = constants.%Destroy.facet.9cd]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc23_3.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_3.4(%self.param: ref %AdaptAdaptP) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc23_3.1: ref %AdaptP = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc23_3.1: %Destroy.type = facet_value constants.%AdaptP, (constants.%DestroyImpl.impl_witness.d47, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet.aaf]
// CHECK:STDOUT:   %.loc23_3.2: %Destroy.type = converted constants.%AdaptP, %Destroy.facet.loc23_3.1 [concrete = constants.%Destroy.facet.aaf]
// CHECK:STDOUT:   %Destroy.facet.loc23_3.2: %Destroy.type = facet_value constants.%AdaptP, (constants.%DestroyImpl.impl_witness.d47, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet.aaf]
// CHECK:STDOUT:   %.loc23_3.3: %Destroy.type = converted constants.%AdaptP, %Destroy.facet.loc23_3.2 [concrete = constants.%Destroy.facet.aaf]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc23_3.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- trivial.carbon = $trivial
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %AdaptI32: type = class_type @AdaptI32 [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %pattern_type.009: type = pattern_type %AdaptI32 [concrete]
// CHECK:STDOUT:   %MakeAdaptI32.type: type = fn_type @MakeAdaptI32 [concrete]
// CHECK:STDOUT:   %MakeAdaptI32: %MakeAdaptI32.type = struct_value () [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.009 = ref_binding_pattern c [concrete]
// CHECK:STDOUT:   %c.var_patt: %pattern_type.009 = var_pattern %c.patt [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.var: ref %AdaptI32 = var_storage %c.var_patt
// CHECK:STDOUT:   %MakeAdaptI32.ref: %MakeAdaptI32.type = name_ref MakeAdaptI32, file.%MakeAdaptI32.decl [concrete = constants.%MakeAdaptI32]
// CHECK:STDOUT:   %MakeAdaptI32.call: init %AdaptI32 = call %MakeAdaptI32.ref()
// CHECK:STDOUT:   assign %c.var, %MakeAdaptI32.call
// CHECK:STDOUT:   %AdaptI32.ref: type = name_ref AdaptI32, file.%AdaptI32.decl [concrete = constants.%AdaptI32]
// CHECK:STDOUT:   %c: ref %AdaptI32 = wrapper_binding c, %c.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %c.patt: %pattern_type.009 = ref_binding_pattern c [concrete = constants.%c.patt]
// CHECK:STDOUT:     %c.var_patt: %pattern_type.009 = var_pattern %c.patt [concrete = constants.%c.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_3.3(%self.param: ref %AdaptI32) = "no_op";
// CHECK:STDOUT:
