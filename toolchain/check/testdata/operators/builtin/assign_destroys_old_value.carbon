// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/builtin/assign_destroys_old_value.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/builtin/assign_destroys_old_value.carbon

// --- class.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
  // CHECK:STDERR:        ╭─┤ class.carbon:[[@LINE+7]]:36
  // CHECK:STDERR: ->     │   impl as Core.DestroyImpl { fn Op(ref self) {} }
  // CHECK:STDERR:        ·                                    ━━━━┳━━━
  // CHECK:STDERR:        ·                                        ┗━━┫ warning: binding `self` unused
  // CHECK:STDERR:        ·                                           ┃          [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  impl as Core.DestroyImpl { fn Op(ref self) {} }
}

fn Make() -> C;

fn Assign(ref c: C) {
  // The new value is made in `assign_storage`; the old value of `c` is then
  // destroyed, and `finish_assign` moves the new value in.
  //@dump-sem-ir-begin
  c = Make();
  //@dump-sem-ir-end
}

// --- adapter.carbon

library "[[@TEST_NAME]]";

class W {
  adapt i32;
  // CHECK:STDERR:        ╭─┤ adapter.carbon:[[@LINE+7]]:36
  // CHECK:STDERR: ->     │   impl as Core.DestroyImpl { fn Op(ref self) {} }
  // CHECK:STDERR:        ·                                    ━━━━┳━━━
  // CHECK:STDERR:        ·                                        ┗━━┫ warning: binding `self` unused
  // CHECK:STDERR:        ·                                           ┃          [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  impl as Core.DestroyImpl { fn Op(ref self) {} }
}

fn Make() -> W;

fn Assign(ref w: W) {
  // The new value is computed by copy; the old value of `w` is destroyed before
  // `assign` stores it.
  //@dump-sem-ir-begin
  w = Make();
  //@dump-sem-ir-end
}

// --- raw_storage.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
  // CHECK:STDERR:        ╭─┤ raw_storage.carbon:[[@LINE+7]]:36
  // CHECK:STDERR: ->     │   impl as Core.DestroyImpl { fn Op(ref self) {} }
  // CHECK:STDERR:        ·                                    ━━━━┳━━━
  // CHECK:STDERR:        ·                                        ┗━━┫ warning: binding `self` unused
  // CHECK:STDERR:        ·                                           ┃          [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  impl as Core.DestroyImpl { fn Op(ref self) {} }
}

fn Make() -> C;

fn Init(ref m: Core.MaybeUnformed(C)) {
  // Raw storage holds no object yet, so nothing is destroyed.
  //@dump-sem-ir-begin
  m unsafe as C = Make();
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- class.carbon = $class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.505: <witness> = impl_witness @C.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_3.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.505, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Assign(%c.param: ref %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %.loc22_5: ref %C = assign_storage %c.ref
// CHECK:STDOUT:   %Make.call: init %C to %.loc22_5 = call %Make.ref()
// CHECK:STDOUT:   assign %.loc22_5, %Make.call
// CHECK:STDOUT:   %Destroy.facet.loc22_3.1: %Destroy.type = facet_value constants.%C, (constants.%DestroyImpl.impl_witness.505, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc22_3.1: %Destroy.type = converted constants.%C, %Destroy.facet.loc22_3.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc22_3.2: %Destroy.type = facet_value constants.%C, (constants.%DestroyImpl.impl_witness.505, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc22_3.2: %Destroy.type = converted constants.%C, %Destroy.facet.loc22_3.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%c.ref)
// CHECK:STDOUT:   finish_assign %c.ref, %.loc22_5
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.3(%self.param: ref %struct_type.n) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.4(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- adapter.carbon = $adapter
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %W: type = class_type @W [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1d7: <witness> = impl_witness @W.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_3.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %W, (%DestroyImpl.impl_witness.1d7, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Assign(%w.param: ref %W) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %w.ref: ref %W = name_ref w, %w
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %Make.call: init %W = call %Make.ref()
// CHECK:STDOUT:   %Destroy.facet.loc22_3.1: %Destroy.type = facet_value constants.%W, (constants.%DestroyImpl.impl_witness.1d7, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc22_3.1: %Destroy.type = converted constants.%W, %Destroy.facet.loc22_3.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc22_3.2: %Destroy.type = facet_value constants.%W, (constants.%DestroyImpl.impl_witness.1d7, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc22_3.2: %Destroy.type = converted constants.%W, %Destroy.facet.loc22_3.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%w.ref)
// CHECK:STDOUT:   assign %w.ref, %Make.call
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.3(%self.param: ref %W) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- raw_storage.carbon = $raw_storage
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.505: <witness> = impl_witness @C.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc18_36.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.505, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %MaybeUnformed.161: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Init(%m.param: ref %MaybeUnformed.161) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %m.ref: ref %MaybeUnformed.161 = name_ref m, %m
// CHECK:STDOUT:   %C.ref.loc21: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:   %.loc21_12.1: ref %C = as_compatible %m.ref
// CHECK:STDOUT:   %.loc21_12.2: ref %C = converted %m.ref, %.loc21_12.1
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %.loc21_17: ref %C = assign_storage %.loc21_12.2
// CHECK:STDOUT:   %Make.call: init %C to %.loc21_17 = call %Make.ref()
// CHECK:STDOUT:   assign %.loc21_17, %Make.call
// CHECK:STDOUT:   finish_assign %.loc21_12.2, %.loc21_17
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
