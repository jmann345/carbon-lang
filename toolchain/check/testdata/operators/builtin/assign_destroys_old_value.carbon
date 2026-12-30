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

// --- incomplete_struct_of_adapter.carbon

library "[[@TEST_NAME]]";

class W {
  adapt i32;
  // CHECK:STDERR:        ╭─┤ incomplete_struct_of_adapter.carbon:[[@LINE+7]]:36
  // CHECK:STDERR: ->     │   impl as Core.DestroyImpl { fn Op(ref self) {} }
  // CHECK:STDERR:        ·                                    ━━━━┳━━━
  // CHECK:STDERR:        ·                                        ┗━━┫ warning: binding `self` unused
  // CHECK:STDERR:        ·                                           ┃          [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  impl as Core.DestroyImpl { fn Op(ref self) {} }
}

fn Make() -> W;

fn Assign(p: {.a: W}*) {
  // The struct type is completed by the assignment, and is initialized by copy:
  // the old value is destroyed before `assign`.
  //@dump-sem-ir-begin
  *p = {.a = Make()};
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

// --- checked_generic.carbon

library "[[@TEST_NAME]]";

fn Assign[T: Core.Copy & Core.Movable](ref a: T, b: T) {
  // Some specifics initialize `assign_storage` before `assign`, and in the others
  // `assign` stores the new value into `a`, so the old value is destroyed before
  // `assign`.
  //@dump-sem-ir-begin
  a = b;
  //@dump-sem-ir-end
}

// --- checked_generic_not_movable.carbon

library "[[@TEST_NAME]]";

fn Assign[T: Core.Copy & Core.Destroy](ref a: T, b: T) {
  // TODO: Diagnose this. No constraint says that the new value can be moved into
  // place, so the old value is not destroyed.
  //@dump-sem-ir-begin
  a = b;
  //@dump-sem-ir-end
}

// --- checked_generic_raw_storage.carbon

library "[[@TEST_NAME]]";

fn Init[T: Core.Copy & Core.Movable](ref m: Core.MaybeUnformed(T), b: T) {
  // Raw storage holds no object yet, so nothing is destroyed.
  //@dump-sem-ir-begin
  m unsafe as T = b;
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.2bd: <witness> = impl_witness @C.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_3.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.2bd, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Assign(%c.param: ref %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %.loc22_5: ref %C = assign_storage %c.ref
// CHECK:STDOUT:   %Make.call: init %C to %.loc22_5 = call %Make.ref()
// CHECK:STDOUT:   assign %.loc22_5, %Make.call
// CHECK:STDOUT:   %Destroy.facet.loc22_3.1: %Destroy.type = facet_value constants.%C, (constants.%DestroyImpl.impl_witness.2bd, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc22_3.1: %Destroy.type = converted constants.%C, %Destroy.facet.loc22_3.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc22_3.2: %Destroy.type = facet_value constants.%C, (constants.%DestroyImpl.impl_witness.2bd, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet]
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
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.3(%self.param: ref %C) = "no_op";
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
// CHECK:STDOUT:   %DestroyImpl.impl_witness.5ec: <witness> = impl_witness @W.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_3.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %W, (%DestroyImpl.impl_witness.5ec, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Assign(%w.param: ref %W) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %w.ref: ref %W = name_ref w, %w
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %Make.call: init %W = call %Make.ref()
// CHECK:STDOUT:   %Destroy.facet.loc22_3.1: %Destroy.type = facet_value constants.%W, (constants.%DestroyImpl.impl_witness.5ec, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc22_3.1: %Destroy.type = converted constants.%W, %Destroy.facet.loc22_3.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc22_3.2: %Destroy.type = facet_value constants.%W, (constants.%DestroyImpl.impl_witness.5ec, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet]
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
// CHECK:STDOUT: --- incomplete_struct_of_adapter.carbon = $incomplete_struct_of_adapter
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %W: type = class_type @W [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.5ec: <witness> = impl_witness @W.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.a: type = struct_type {.a: %W} [concrete]
// CHECK:STDOUT:   %ptr.3bf: type = ptr_type %struct_type.a [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_3.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_3.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.facet.8f2: %Destroy.type = facet_value %W, (%DestroyImpl.impl_witness.5ec, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.e64: %SubobjectDestroy.type = facet_value %struct_type.a, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.312: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.e64) [concrete]
// CHECK:STDOUT:   %Destroy.facet.9ab: %Destroy.type = facet_value %struct_type.a, (%DestroyImpl.impl_witness.312, %custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Assign(%p.param: %ptr.3bf) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %ptr.3bf = name_ref p, %p
// CHECK:STDOUT:   %.loc22_3.1: ref %struct_type.a = deref %p.ref
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %Make.call: init %W = call %Make.ref()
// CHECK:STDOUT:   %.loc22_20.1: %struct_type.a = struct_literal (%Make.call)
// CHECK:STDOUT:   %.loc22_6.1: ref %struct_type.a = assign_storage %.loc22_3.1
// CHECK:STDOUT:   %.loc22_20.2: init %struct_type.a to %.loc22_6.1 = struct_init (%Make.call)
// CHECK:STDOUT:   %.loc22_6.2: init %struct_type.a = converted %.loc22_20.1, %.loc22_20.2
// CHECK:STDOUT:   %Destroy.facet.loc22_3.1: %Destroy.type = facet_value constants.%struct_type.a, (constants.%DestroyImpl.impl_witness.312, constants.%custom_witness.d60edf.4) [concrete = constants.%Destroy.facet.9ab]
// CHECK:STDOUT:   %.loc22_3.2: %Destroy.type = converted constants.%struct_type.a, %Destroy.facet.loc22_3.1 [concrete = constants.%Destroy.facet.9ab]
// CHECK:STDOUT:   %Destroy.facet.loc22_3.2: %Destroy.type = facet_value constants.%struct_type.a, (constants.%DestroyImpl.impl_witness.312, constants.%custom_witness.d60edf.4) [concrete = constants.%Destroy.facet.9ab]
// CHECK:STDOUT:   %.loc22_3.3: %Destroy.type = converted constants.%struct_type.a, %Destroy.facet.loc22_3.2 [concrete = constants.%Destroy.facet.9ab]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc22_3.1)
// CHECK:STDOUT:   assign %.loc22_6.1, %.loc22_6.2
// CHECK:STDOUT:   finish_assign %.loc22_3.1, %.loc22_6.1
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.3(%self.param: ref %W) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.4(%self.param: ref %struct_type.a) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc22_3.1: ref %W = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc22_3.1: %Destroy.type = facet_value constants.%W, (constants.%DestroyImpl.impl_witness.5ec, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet.8f2]
// CHECK:STDOUT:   %.loc22_3.2: %Destroy.type = converted constants.%W, %Destroy.facet.loc22_3.1 [concrete = constants.%Destroy.facet.8f2]
// CHECK:STDOUT:   %Destroy.facet.loc22_3.2: %Destroy.type = facet_value constants.%W, (constants.%DestroyImpl.impl_witness.5ec, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet.8f2]
// CHECK:STDOUT:   %.loc22_3.3: %Destroy.type = converted constants.%W, %Destroy.facet.loc22_3.2 [concrete = constants.%Destroy.facet.8f2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc22_3.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- raw_storage.carbon = $raw_storage
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.2bd: <witness> = impl_witness @C.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc18_36.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %C, (%DestroyImpl.impl_witness.2bd, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %MaybeUnformed.6cc: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Init(%m.param: ref %MaybeUnformed.6cc) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %m.ref: ref %MaybeUnformed.6cc = name_ref m, %m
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
// CHECK:STDOUT: --- checked_generic.carbon = $checked_generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Movable.type: type = facet_type <@Movable> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %facet_type.b89: type = facet_type <@Copy & @Movable> [concrete]
// CHECK:STDOUT:   %pattern_type.104: type = pattern_type %facet_type.b89 [concrete]
// CHECK:STDOUT:   %T.patt.538: %pattern_type.104 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.446: %facet_type.b89 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.987: type = facet_access_type %T.446 [symbolic]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %T.as_type.987 [symbolic]
// CHECK:STDOUT:   %a.param_patt: %pattern_type.c0e = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt: %pattern_type.c0e = wrapper_binding_pattern a, %a.param_patt [symbolic]
// CHECK:STDOUT:   %b.param_patt: %pattern_type.c0e = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt: %pattern_type.c0e = wrapper_binding_pattern b, %b.param_patt [symbolic]
// CHECK:STDOUT:   %MovableImpl.lookup_impl_witness.f12: <witness> = lookup_impl_witness %T.446, @MovableImpl [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.f32: <witness> = lookup_impl_witness %T.446, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %T.as_type.987, (%Copy.lookup_impl_witness.f32) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.1d5: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %.496: type = fn_type_with_self_type %Copy.WithSelf.Op.type.1d5, %Copy.facet [symbolic]
// CHECK:STDOUT:   %impl.elem0.188: %.496 = impl_witness_access %Copy.lookup_impl_witness.f32, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.5fa: <specific function> = specific_impl_function %impl.elem0.188, @Copy.WithSelf.Op(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.f55: <witness> = lookup_impl_witness %T.446, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.86e: <witness> = lookup_impl_witness %T.446, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %T.as_type.987, (%DestroyImpl.lookup_impl_witness.f55, %SubobjectDestroy.lookup_impl_witness.86e) [symbolic]
// CHECK:STDOUT:   %Movable.facet: %Movable.type = facet_value %T.as_type.987, (%DestroyImpl.lookup_impl_witness.f55, %SubobjectDestroy.lookup_impl_witness.86e, %MovableImpl.lookup_impl_witness.f12) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Assign(%T.loc4_12.2: %facet_type.b89) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc4_12.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.f32)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %T.as_type.loc4_47.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.1d5)]
// CHECK:STDOUT:   %.loc9_7: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc9_7 (constants.%.496)]
// CHECK:STDOUT:   %impl.elem0.loc9_7.2: @Assign.%.loc9_7 (%.496) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc9_7.2 (constants.%impl.elem0.188)]
// CHECK:STDOUT:   %specific_impl_fn.loc9_7.2: <specific function> = specific_impl_function %impl.elem0.loc9_7.2, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc9_7.2 (constants.%specific_impl_fn.5fa)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc4_12.1, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.f55)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc4_12.1, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.86e)]
// CHECK:STDOUT:   %Destroy.facet.loc9_3.3: %Destroy.type = facet_value %T.as_type.loc4_47.1, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc9_3.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %MovableImpl.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc4_12.1, @MovableImpl [symbolic = %MovableImpl.lookup_impl_witness (constants.%MovableImpl.lookup_impl_witness.f12)]
// CHECK:STDOUT:   %Movable.facet.loc9_5.5: %Movable.type = facet_value %T.as_type.loc4_47.1, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness, %MovableImpl.lookup_impl_witness) [symbolic = %Movable.facet.loc9_5.5 (constants.%Movable.facet)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @Assign.%T.as_type.loc4_47.1 (%T.as_type.987), %b.param: @Assign.%T.as_type.loc4_47.1 (%T.as_type.987)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: ref @Assign.%T.as_type.loc4_47.1 (%T.as_type.987) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @Assign.%T.as_type.loc4_47.1 (%T.as_type.987) = name_ref b, %b
// CHECK:STDOUT:     %impl.elem0.loc9_7.1: @Assign.%.loc9_7 (%.496) = impl_witness_access constants.%Copy.lookup_impl_witness.f32, element0 [symbolic = %impl.elem0.loc9_7.2 (constants.%impl.elem0.188)]
// CHECK:STDOUT:     %bound_method.loc9_7.1: <bound method> = bound_method %b.ref, %impl.elem0.loc9_7.1
// CHECK:STDOUT:     %specific_impl_fn.loc9_7.1: <specific function> = specific_impl_function %impl.elem0.loc9_7.1, @Copy.WithSelf.Op(constants.%Copy.facet) [symbolic = %specific_impl_fn.loc9_7.2 (constants.%specific_impl_fn.5fa)]
// CHECK:STDOUT:     %bound_method.loc9_7.2: <bound method> = bound_method %b.ref, %specific_impl_fn.loc9_7.1
// CHECK:STDOUT:     %.loc9_5.1: ref @Assign.%T.as_type.loc4_47.1 (%T.as_type.987) = temporary_storage
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @Assign.%T.as_type.loc4_47.1 (%T.as_type.987) to %.loc9_5.1 = call %bound_method.loc9_7.2(%b.ref)
// CHECK:STDOUT:     assign %.loc9_5.1, %Copy.WithSelf.Op.call
// CHECK:STDOUT:     %Destroy.facet.loc9_3.1: %Destroy.type = facet_value constants.%T.as_type.987, (constants.%DestroyImpl.lookup_impl_witness.f55, constants.%SubobjectDestroy.lookup_impl_witness.86e) [symbolic = %Destroy.facet.loc9_3.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %.loc9_3.1: %Destroy.type = converted constants.%T.as_type.987, %Destroy.facet.loc9_3.1 [symbolic = %Destroy.facet.loc9_3.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %Destroy.facet.loc9_3.2: %Destroy.type = facet_value constants.%T.as_type.987, (constants.%DestroyImpl.lookup_impl_witness.f55, constants.%SubobjectDestroy.lookup_impl_witness.86e) [symbolic = %Destroy.facet.loc9_3.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %.loc9_3.2: %Destroy.type = converted constants.%T.as_type.987, %Destroy.facet.loc9_3.2 [symbolic = %Destroy.facet.loc9_3.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%a.ref)
// CHECK:STDOUT:     %Movable.facet.loc9_5.1: %Movable.type = facet_value constants.%T.as_type.987, (constants.%DestroyImpl.lookup_impl_witness.f55, constants.%SubobjectDestroy.lookup_impl_witness.86e, constants.%MovableImpl.lookup_impl_witness.f12) [symbolic = %Movable.facet.loc9_5.5 (constants.%Movable.facet)]
// CHECK:STDOUT:     %.loc9_5.2: %Movable.type = converted constants.%T.as_type.987, %Movable.facet.loc9_5.1 [symbolic = %Movable.facet.loc9_5.5 (constants.%Movable.facet)]
// CHECK:STDOUT:     %Movable.facet.loc9_5.2: %Movable.type = facet_value constants.%T.as_type.987, (constants.%DestroyImpl.lookup_impl_witness.f55, constants.%SubobjectDestroy.lookup_impl_witness.86e, constants.%MovableImpl.lookup_impl_witness.f12) [symbolic = %Movable.facet.loc9_5.5 (constants.%Movable.facet)]
// CHECK:STDOUT:     %.loc9_5.3: %Movable.type = converted constants.%T.as_type.987, %Movable.facet.loc9_5.2 [symbolic = %Movable.facet.loc9_5.5 (constants.%Movable.facet)]
// CHECK:STDOUT:     %Movable.facet.loc9_5.3: %Movable.type = facet_value constants.%T.as_type.987, (constants.%DestroyImpl.lookup_impl_witness.f55, constants.%SubobjectDestroy.lookup_impl_witness.86e, constants.%MovableImpl.lookup_impl_witness.f12) [symbolic = %Movable.facet.loc9_5.5 (constants.%Movable.facet)]
// CHECK:STDOUT:     %.loc9_5.4: %Movable.type = converted constants.%T.as_type.987, %Movable.facet.loc9_5.3 [symbolic = %Movable.facet.loc9_5.5 (constants.%Movable.facet)]
// CHECK:STDOUT:     %Movable.facet.loc9_5.4: %Movable.type = facet_value constants.%T.as_type.987, (constants.%DestroyImpl.lookup_impl_witness.f55, constants.%SubobjectDestroy.lookup_impl_witness.86e, constants.%MovableImpl.lookup_impl_witness.f12) [symbolic = %Movable.facet.loc9_5.5 (constants.%Movable.facet)]
// CHECK:STDOUT:     %.loc9_5.5: %Movable.type = converted constants.%T.as_type.987, %Movable.facet.loc9_5.4 [symbolic = %Movable.facet.loc9_5.5 (constants.%Movable.facet)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %MoveIntoPlace.call: init %empty_tuple.type = call %MoveIntoPlace.specific_fn.1(%.loc9_5.1, %a.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Assign(constants.%T.446) {
// CHECK:STDOUT:   %T.patt.loc4_12.2 => constants.%T.patt.538
// CHECK:STDOUT:   %T.loc4_12.1 => constants.%T.446
// CHECK:STDOUT:   %T.as_type.loc4_47.1 => constants.%T.as_type.987
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.c0e
// CHECK:STDOUT:   %a.param_patt.loc4_45.2 => constants.%a.param_patt
// CHECK:STDOUT:   %a.patt.loc4_45.2 => constants.%a.patt
// CHECK:STDOUT:   %b.param_patt.loc4_51.2 => constants.%b.param_patt
// CHECK:STDOUT:   %b.patt.loc4_51.2 => constants.%b.patt
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- checked_generic_not_movable.carbon = $checked_generic_not_movable
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %pattern_type.fd4: type = pattern_type %facet_type.130 [concrete]
// CHECK:STDOUT:   %T.patt.f2b: %pattern_type.fd4 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.69f: type = facet_access_type %T.745 [symbolic]
// CHECK:STDOUT:   %pattern_type.47b: type = pattern_type %T.as_type.69f [symbolic]
// CHECK:STDOUT:   %a.param_patt: %pattern_type.47b = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt: %pattern_type.47b = wrapper_binding_pattern a, %a.param_patt [symbolic]
// CHECK:STDOUT:   %b.param_patt: %pattern_type.47b = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt: %pattern_type.47b = wrapper_binding_pattern b, %b.param_patt [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.e9d: <witness> = lookup_impl_witness %T.745, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %T.as_type.69f, (%Copy.lookup_impl_witness.e9d) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.987: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %.b96: type = fn_type_with_self_type %Copy.WithSelf.Op.type.987, %Copy.facet [symbolic]
// CHECK:STDOUT:   %impl.elem0.d60: %.b96 = impl_witness_access %Copy.lookup_impl_witness.e9d, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.21e: <specific function> = specific_impl_function %impl.elem0.d60, @Copy.WithSelf.Op(%Copy.facet) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Assign(%T.loc4_12.2: %facet_type.130) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc4_12.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.e9d)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %T.as_type.loc4_47.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.987)]
// CHECK:STDOUT:   %.loc8_7: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc8_7 (constants.%.b96)]
// CHECK:STDOUT:   %impl.elem0.loc8_7.2: @Assign.%.loc8_7 (%.b96) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc8_7.2 (constants.%impl.elem0.d60)]
// CHECK:STDOUT:   %specific_impl_fn.loc8_7.2: <specific function> = specific_impl_function %impl.elem0.loc8_7.2, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc8_7.2 (constants.%specific_impl_fn.21e)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @Assign.%T.as_type.loc4_47.1 (%T.as_type.69f), %b.param: @Assign.%T.as_type.loc4_47.1 (%T.as_type.69f)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: ref @Assign.%T.as_type.loc4_47.1 (%T.as_type.69f) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @Assign.%T.as_type.loc4_47.1 (%T.as_type.69f) = name_ref b, %b
// CHECK:STDOUT:     %impl.elem0.loc8_7.1: @Assign.%.loc8_7 (%.b96) = impl_witness_access constants.%Copy.lookup_impl_witness.e9d, element0 [symbolic = %impl.elem0.loc8_7.2 (constants.%impl.elem0.d60)]
// CHECK:STDOUT:     %bound_method.loc8_7.1: <bound method> = bound_method %b.ref, %impl.elem0.loc8_7.1
// CHECK:STDOUT:     %specific_impl_fn.loc8_7.1: <specific function> = specific_impl_function %impl.elem0.loc8_7.1, @Copy.WithSelf.Op(constants.%Copy.facet) [symbolic = %specific_impl_fn.loc8_7.2 (constants.%specific_impl_fn.21e)]
// CHECK:STDOUT:     %bound_method.loc8_7.2: <bound method> = bound_method %b.ref, %specific_impl_fn.loc8_7.1
// CHECK:STDOUT:     %.loc8_5: ref @Assign.%T.as_type.loc4_47.1 (%T.as_type.69f) = assign_storage %a.ref
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @Assign.%T.as_type.loc4_47.1 (%T.as_type.69f) to %.loc8_5 = call %bound_method.loc8_7.2(%b.ref)
// CHECK:STDOUT:     assign %.loc8_5, %Copy.WithSelf.Op.call
// CHECK:STDOUT:     finish_assign %a.ref, %.loc8_5
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Assign(constants.%T.745) {
// CHECK:STDOUT:   %T.patt.loc4_12.2 => constants.%T.patt.f2b
// CHECK:STDOUT:   %T.loc4_12.1 => constants.%T.745
// CHECK:STDOUT:   %T.as_type.loc4_47.1 => constants.%T.as_type.69f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.47b
// CHECK:STDOUT:   %a.param_patt.loc4_45.2 => constants.%a.param_patt
// CHECK:STDOUT:   %a.patt.loc4_45.2 => constants.%a.patt
// CHECK:STDOUT:   %b.param_patt.loc4_51.2 => constants.%b.param_patt
// CHECK:STDOUT:   %b.patt.loc4_51.2 => constants.%b.patt
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- checked_generic_raw_storage.carbon = $checked_generic_raw_storage
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %facet_type.b89: type = facet_type <@Copy & @Movable> [concrete]
// CHECK:STDOUT:   %pattern_type.104: type = pattern_type %facet_type.b89 [concrete]
// CHECK:STDOUT:   %T.patt.538: %pattern_type.104 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.446: %facet_type.b89 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.987: type = facet_access_type %T.446 [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.f55: <witness> = lookup_impl_witness %T.446, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %T.446, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %T.as_type.987, (%DestroyImpl.lookup_impl_witness.f55, %SubobjectDestroy.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.daf: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet) [symbolic]
// CHECK:STDOUT:   %pattern_type.edc: type = pattern_type %MaybeUnformed.daf [symbolic]
// CHECK:STDOUT:   %m.param_patt: %pattern_type.edc = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %m.patt: %pattern_type.edc = wrapper_binding_pattern m, %m.param_patt [symbolic]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %T.as_type.987 [symbolic]
// CHECK:STDOUT:   %b.param_patt: %pattern_type.c0e = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt: %pattern_type.c0e = wrapper_binding_pattern b, %b.param_patt [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.f32: <witness> = lookup_impl_witness %T.446, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %T.as_type.987, (%Copy.lookup_impl_witness.f32) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.1d5: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %.496: type = fn_type_with_self_type %Copy.WithSelf.Op.type.1d5, %Copy.facet [symbolic]
// CHECK:STDOUT:   %impl.elem0.188: %.496 = impl_witness_access %Copy.lookup_impl_witness.f32, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.5fa: <specific function> = specific_impl_function %impl.elem0.188, @Copy.WithSelf.Op(%Copy.facet) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Init(%T.loc4_10.2: %facet_type.b89) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc4_10.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.f32)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %T.as_type.loc4_65.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.1d5)]
// CHECK:STDOUT:   %.loc7_19: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc7_19 (constants.%.496)]
// CHECK:STDOUT:   %impl.elem0.loc7_19.2: @Init.%.loc7_19 (%.496) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc7_19.2 (constants.%impl.elem0.188)]
// CHECK:STDOUT:   %specific_impl_fn.loc7_19.2: <specific function> = specific_impl_function %impl.elem0.loc7_19.2, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc7_19.2 (constants.%specific_impl_fn.5fa)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%m.param: ref @Init.%MaybeUnformed.loc4_65.1 (%MaybeUnformed.daf), %b.param: @Init.%T.as_type.loc4_65.1 (%T.as_type.987)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %m.ref: ref @Init.%MaybeUnformed.loc4_65.1 (%MaybeUnformed.daf) = name_ref m, %m
// CHECK:STDOUT:     %T.ref.loc7: %facet_type.b89 = name_ref T, %T.loc4_10.2 [symbolic = %T.loc4_10.1 (constants.%T.446)]
// CHECK:STDOUT:     %T.as_type.loc7: type = facet_access_type %T.ref.loc7 [symbolic = %T.as_type.loc4_65.1 (constants.%T.as_type.987)]
// CHECK:STDOUT:     %.loc7_15: type = converted %T.ref.loc7, %T.as_type.loc7 [symbolic = %T.as_type.loc4_65.1 (constants.%T.as_type.987)]
// CHECK:STDOUT:     %.loc7_12.1: ref @Init.%T.as_type.loc4_65.1 (%T.as_type.987) = as_compatible %m.ref
// CHECK:STDOUT:     %.loc7_12.2: ref @Init.%T.as_type.loc4_65.1 (%T.as_type.987) = converted %m.ref, %.loc7_12.1
// CHECK:STDOUT:     %b.ref: @Init.%T.as_type.loc4_65.1 (%T.as_type.987) = name_ref b, %b
// CHECK:STDOUT:     %impl.elem0.loc7_19.1: @Init.%.loc7_19 (%.496) = impl_witness_access constants.%Copy.lookup_impl_witness.f32, element0 [symbolic = %impl.elem0.loc7_19.2 (constants.%impl.elem0.188)]
// CHECK:STDOUT:     %bound_method.loc7_19.1: <bound method> = bound_method %b.ref, %impl.elem0.loc7_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc7_19.1: <specific function> = specific_impl_function %impl.elem0.loc7_19.1, @Copy.WithSelf.Op(constants.%Copy.facet) [symbolic = %specific_impl_fn.loc7_19.2 (constants.%specific_impl_fn.5fa)]
// CHECK:STDOUT:     %bound_method.loc7_19.2: <bound method> = bound_method %b.ref, %specific_impl_fn.loc7_19.1
// CHECK:STDOUT:     %.loc7_17: ref @Init.%T.as_type.loc4_65.1 (%T.as_type.987) = assign_storage %.loc7_12.2
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @Init.%T.as_type.loc4_65.1 (%T.as_type.987) to %.loc7_17 = call %bound_method.loc7_19.2(%b.ref)
// CHECK:STDOUT:     assign %.loc7_17, %Copy.WithSelf.Op.call
// CHECK:STDOUT:     finish_assign %.loc7_12.2, %.loc7_17
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Init(constants.%T.446) {
// CHECK:STDOUT:   %T.patt.loc4_10.2 => constants.%T.patt.538
// CHECK:STDOUT:   %T.loc4_10.1 => constants.%T.446
// CHECK:STDOUT:   %T.as_type.loc4_65.1 => constants.%T.as_type.987
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.lookup_impl_witness.f55
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%SubobjectDestroy.lookup_impl_witness
// CHECK:STDOUT:   %Destroy.facet.loc4_65.1 => constants.%Destroy.facet
// CHECK:STDOUT:   %MaybeUnformed.loc4_65.1 => constants.%MaybeUnformed.daf
// CHECK:STDOUT:   %pattern_type.loc4_43 => constants.%pattern_type.edc
// CHECK:STDOUT:   %m.param_patt.loc4_43.2 => constants.%m.param_patt
// CHECK:STDOUT:   %m.patt.loc4_43.2 => constants.%m.patt
// CHECK:STDOUT:   %pattern_type.loc4_69 => constants.%pattern_type.c0e
// CHECK:STDOUT:   %b.param_patt.loc4_69.2 => constants.%b.param_patt
// CHECK:STDOUT:   %b.patt.loc4_69.2 => constants.%b.patt
// CHECK:STDOUT: }
// CHECK:STDOUT:
