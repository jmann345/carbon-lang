// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/import_redeclared.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/import_redeclared.carbon

// --- lib.carbon

library "[[@TEST_NAME]]";

interface I;
interface I {
  fn F(self) -> Self;
}

class C;
class C {
  var n: i32;
  // CHECK:STDERR:        ╭─┤ lib.carbon:[[@LINE+6]]:13
  // CHECK:STDERR: ->     │   fn Method(self) {}
  // CHECK:STDERR:        ·             ━━┳━
  // CHECK:STDERR:        ·               ┗━━┫ warning: binding `self` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Method(self) {}
}

impl C as I;
impl C as I {
  fn F(self) -> C { return {.n = self.n}; }
}

class Generic(T: type);
class Generic(T: type) {
  var x: T;
}

impl forall [T: Core.Copy] Generic(T) as I;
impl forall [T: Core.Copy] Generic(T) as I {
  fn F(self) -> Generic(T) { return {.x = self.x}; }
}

// --- mid.carbon

library "[[@TEST_NAME]]";

import library "lib";

fn GetC() -> C;
fn GetGeneric() -> Generic(i32);
fn CallF[T: I](unused x: T) {}

// --- only_mid.carbon

library "[[@TEST_NAME]]";

import library "mid";

// The impl is found by the file of the class, which this file doesn't import.
fn F() {
  GetC().Method();
  CallF(GetC());
  CallF(GetGeneric());
}

// --- mid_and_lib.carbon

library "[[@TEST_NAME]]";

import library "mid";
import library "lib";

// There is one `C` with one impl, and one `Generic`.
//@dump-sem-ir-begin
fn F() -> C {
  return GetC().(I.F)();
}
//@dump-sem-ir-end

fn G() -> Generic(i32) {
  return GetGeneric().(I.F)();
}

// --- lib_and_mid.carbon

library "[[@TEST_NAME]]";

import library "lib";
import library "mid";

fn Use(c: C, g: Generic(i32)) {
  c.(I.F)();
  g.(I.F)();
}

fn F() {
  Use(GetC(), GetGeneric());
}

// CHECK:STDOUT: --- mid_and_lib.carbon = $mid_and_lib
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %.a44: Core.Form = init_form %C [concrete]
// CHECK:STDOUT:   %pattern_type.98b: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %return.param_patt.89a: %pattern_type.98b = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.e4a: %pattern_type.98b = return_slot_pattern %return.param_patt.89a, %C [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %GetC.type: type = fn_type @GetC [concrete]
// CHECK:STDOUT:   %GetC: %GetC.type = struct_value () [concrete]
// CHECK:STDOUT:   %I.type: type = facet_type <@I> [concrete]
// CHECK:STDOUT:   %Self.185: %I.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %I.WithSelf.F.type.5fb: type = fn_type @I.WithSelf.F, @I.WithSelf(%Self.185) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.F.c32: %I.WithSelf.F.type.5fb = struct_value () [symbolic]
// CHECK:STDOUT:   %I.assoc_type: type = assoc_entity_type @I [concrete]
// CHECK:STDOUT:   %assoc0.2e2: %I.assoc_type = assoc_entity element0, imports.%Main.F [concrete]
// CHECK:STDOUT:   %I.impl_witness.291: <witness> = impl_witness imports.%I.impl_witness_table.c03 [concrete]
// CHECK:STDOUT:   %I.facet.7b0: %I.type = facet_value %C, (%I.impl_witness.291) [concrete]
// CHECK:STDOUT:   %I.WithSelf.F.type.ca2: type = fn_type @I.WithSelf.F, @I.WithSelf(%I.facet.7b0) [concrete]
// CHECK:STDOUT:   %.8ac: type = fn_type_with_self_type %I.WithSelf.F.type.ca2, %I.facet.7b0 [concrete]
// CHECK:STDOUT:   %C.as.I.impl.F.type: type = fn_type @C.as.I.impl.F [concrete]
// CHECK:STDOUT:   %C.as.I.impl.F: %C.as.I.impl.F.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.GetC: %GetC.type = import_ref Main//mid, GetC, loaded [concrete = constants.%GetC]
// CHECK:STDOUT:   %Main.I: type = import_ref Main//lib, I, loaded [concrete = constants.%I.type]
// CHECK:STDOUT:   %Main.C: type = import_ref Main//lib, C, loaded [concrete = constants.%C]
// CHECK:STDOUT:   %Main.import_ref.fb1: %I.assoc_type = import_ref Main//lib, loc6_21, loaded [concrete = constants.%assoc0.2e2]
// CHECK:STDOUT:   %Main.F: @I.WithSelf.%I.WithSelf.F.type (%I.WithSelf.F.type.5fb) = import_ref Main//lib, F, loaded [symbolic = @I.WithSelf.%I.WithSelf.F (constants.%I.WithSelf.F.c32)]
// CHECK:STDOUT:   %Main.import_ref.668: %C.as.I.impl.F.type = import_ref Main//lib, loc23_19, loaded [concrete = constants.%C.as.I.impl.F]
// CHECK:STDOUT:   %I.impl_witness_table.c03 = impl_witness_table (%Main.import_ref.668), @C.as.I.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.98b = out_param_pattern [concrete = constants.%return.param_patt.89a]
// CHECK:STDOUT:     %return.patt: %pattern_type.98b = return_slot_pattern %return.param_patt, %C.ref [concrete = constants.%return.patt.e4a]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %C.ref: type = name_ref C, imports.%Main.C [concrete = constants.%C]
// CHECK:STDOUT:     %.loc9_11.2: Core.Form = init_form %C.ref [concrete = constants.%.a44]
// CHECK:STDOUT:     %return.param: ref %C = out_param call_param0
// CHECK:STDOUT:     %return: ref %C = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() -> out %return.param: %C {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %GetC.ref: %GetC.type = name_ref GetC, imports.%Main.GetC [concrete = constants.%GetC]
// CHECK:STDOUT:   %.loc10_15.1: ref %C = temporary_storage
// CHECK:STDOUT:   %GetC.call: init %C to %.loc10_15.1 = call %GetC.ref()
// CHECK:STDOUT:   %I.ref: type = name_ref I, imports.%Main.I [concrete = constants.%I.type]
// CHECK:STDOUT:   %F.ref: %I.assoc_type = name_ref F, imports.%Main.import_ref.fb1 [concrete = constants.%assoc0.2e2]
// CHECK:STDOUT:   %impl.elem0: %.8ac = impl_witness_access constants.%I.impl_witness.291, element0 [concrete = constants.%C.as.I.impl.F]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %GetC.call, %impl.elem0
// CHECK:STDOUT:   %.loc9_11.1: ref %C = splice_block %return.param {}
// CHECK:STDOUT:   %.loc10_15.2: ref %C = temporary %.loc10_15.1, %GetC.call
// CHECK:STDOUT:   %.loc10_15.3: %C = acquire_value %.loc10_15.2
// CHECK:STDOUT:   %C.as.I.impl.F.call: init %C to %.loc9_11.1 = call %bound_method(%.loc10_15.3)
// CHECK:STDOUT:   return %C.as.I.impl.F.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_15.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc10_15.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_15.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc10_15.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_15.3(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc10_15.3(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
