// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/assign_moves_parts.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/assign_moves_parts.carbon

// ============================================================================
// An assignment moves a C++ object that is a part of a Carbon object by the
// constructor that C++ selects for an xvalue (docs/design/moves.md).
// ============================================================================

// --- types.h

struct Copy {
  Copy(const Copy&);
  ~Copy();
};
struct Move {
  Move(Move&&);
  ~Move();
};
struct MoveDeleted {
  MoveDeleted(const MoveDeleted&);
  MoveDeleted(MoveDeleted&&) = delete;
  ~MoveDeleted();
};

// --- moves_parts.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";

class C {
  var copy: Cpp.Copy;
  var n: (i32, i32);
  var move: Cpp.Move;
}

fn Make() -> C;

// The new value is complete before `c` is destroyed. Then the parts move in
// order, and those that a constructor moved from are destroyed in reverse.
fn Assign(ref c: C) {
  //@dump-sem-ir-begin
  c = Make();
  //@dump-sem-ir-end
}

// --- first_write_to_raw_storage.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";

fn Make() -> (Cpp.Move, i32);

// There is no old value, so the new one is made in its place.
fn Initialize(ref s: Core.MaybeUnformed((Cpp.Move, i32))) {
  //@dump-sem-ir-begin
  s unsafe as (Cpp.Move, i32) = Make();
  //@dump-sem-ir-end
}

// --- todo_not_moved.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";

fn MakeTuple() -> (Cpp.MoveDeleted, i32);

// TODO: Diagnose this. C++ selects a deleted constructor, so the new value
// can't be moved. It is made over the old value without destroying that.
fn AssignMoveDeleted(ref t: (Cpp.MoveDeleted, i32)) {
  //@dump-sem-ir-begin
  t = MakeTuple();
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- moves_parts.carbon = $moves_parts
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %Copy: type = class_type @Copy [concrete]
// CHECK:STDOUT:   %C.elem.2f6: type = unbound_element_type %C, %Copy [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %C.elem.b84: type = unbound_element_type %C, %tuple.type.35f [concrete]
// CHECK:STDOUT:   %Move: type = class_type @Move [concrete]
// CHECK:STDOUT:   %C.elem.d3e: type = unbound_element_type %C, %Move [concrete]
// CHECK:STDOUT:   %pattern_type.98b: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.cpp_destructor.type: type = fn_type @Copy.cpp_destructor [concrete]
// CHECK:STDOUT:   %Copy.cpp_destructor: %Copy.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.fa2: <witness> = custom_witness (%Copy.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %Move.cpp_destructor.type: type = fn_type @Move.cpp_destructor [concrete]
// CHECK:STDOUT:   %Move.cpp_destructor: %Move.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.342: <witness> = custom_witness (%Move.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %self.param_patt.99a: %pattern_type.98b = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.cbd: %pattern_type.98b = wrapper_binding_pattern self, %self.param_patt.99a [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc18_5.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.4: type = fn_type @DestroyImpl.WithSelf.Op.loc18_5.4 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.4: %DestroyImpl.WithSelf.Op.type.dc99b6.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.4: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.4), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.e51: %Destroy.type = facet_value %Move, (%custom_witness.342, %custom_witness.07e1bc.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.5: type = fn_type @DestroyImpl.WithSelf.Op.loc18_5.5 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.5: %DestroyImpl.WithSelf.Op.type.dc99b6.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.5: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.5), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.235: %Destroy.type = facet_value %Copy, (%custom_witness.fa2, %custom_witness.07e1bc.5) [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.6: type = fn_type @DestroyImpl.WithSelf.Op.loc18_5.6 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.6: %DestroyImpl.WithSelf.Op.type.dc99b6.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.6: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.6), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.5d9: %Destroy.type = facet_value %C, (%custom_witness.d60edf.4, %custom_witness.07e1bc.6) [concrete]
// CHECK:STDOUT:   %_.param_patt.6b5: %pattern_type.98b = ref_param_pattern [concrete]
// CHECK:STDOUT:   %_.patt.437: %pattern_type.98b = wrapper_binding_pattern _, %_.param_patt.6b5 [concrete]
// CHECK:STDOUT:   %MovableImpl.WithSelf.MoveTo.type.b77: type = fn_type @MovableImpl.WithSelf.MoveTo.loc18 [concrete]
// CHECK:STDOUT:   %MovableImpl.WithSelf.MoveTo.761: %MovableImpl.WithSelf.MoveTo.type.b77 = struct_value () [concrete]
// CHECK:STDOUT:   %const.808: type = const_type %Copy [concrete]
// CHECK:STDOUT:   %ptr.75c: type = ptr_type %const.808 [concrete]
// CHECK:STDOUT:   %ptr.fcc: type = ptr_type %Copy [concrete]
// CHECK:STDOUT:   %Copy__carbon_thunk.type: type = fn_type @Copy__carbon_thunk [concrete]
// CHECK:STDOUT:   %Copy__carbon_thunk: %Copy__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.030: type = ptr_type %Move [concrete]
// CHECK:STDOUT:   %Move__carbon_thunk.type: type = fn_type @Move__carbon_thunk [concrete]
// CHECK:STDOUT:   %Move__carbon_thunk: %Move__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %MovableImpl.WithSelf.EndSource.type.c61: type = fn_type @MovableImpl.WithSelf.EndSource.loc18 [concrete]
// CHECK:STDOUT:   %MovableImpl.WithSelf.EndSource.b79: %MovableImpl.WithSelf.EndSource.type.c61 = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Copy__carbon_thunk.decl: %Copy__carbon_thunk.type = fn_decl @Copy__carbon_thunk [concrete = constants.%Copy__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Move__carbon_thunk.decl: %Move__carbon_thunk.type = fn_decl @Move__carbon_thunk [concrete = constants.%Move__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %MovableImpl.WithSelf.MoveTo.decl: %MovableImpl.WithSelf.MoveTo.type.b77 = fn_decl @MovableImpl.WithSelf.MoveTo.loc18 [concrete = constants.%MovableImpl.WithSelf.MoveTo.761] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.98b = ref_param_pattern [concrete = constants.%self.param_patt.99a]
// CHECK:STDOUT:     %self.patt: %pattern_type.98b = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.cbd]
// CHECK:STDOUT:     %_.param_patt: %pattern_type.98b = ref_param_pattern [concrete = constants.%_.param_patt.6b5]
// CHECK:STDOUT:     %_.patt: %pattern_type.98b = wrapper_binding_pattern _, %_.param_patt [concrete = constants.%_.patt.437]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %C = ref_param call_param0
// CHECK:STDOUT:     %self: ref %C = wrapper_binding self, %self.param
// CHECK:STDOUT:     %_.param: ref %C = ref_param call_param1
// CHECK:STDOUT:     %_: ref %C = wrapper_binding _, %_.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MovableImpl.WithSelf.EndSource.decl: %MovableImpl.WithSelf.EndSource.type.c61 = fn_decl @MovableImpl.WithSelf.EndSource.loc18 [concrete = constants.%MovableImpl.WithSelf.EndSource.b79] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.98b = ref_param_pattern [concrete = constants.%self.param_patt.99a]
// CHECK:STDOUT:     %self.patt: %pattern_type.98b = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.cbd]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %C = ref_param call_param0
// CHECK:STDOUT:     %self: ref %C = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Assign(%c.param: ref %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %.loc18_5: ref %C = temporary_storage
// CHECK:STDOUT:   %Make.call: init %C to %.loc18_5 = call %Make.ref()
// CHECK:STDOUT:   assign %.loc18_5, %Make.call
// CHECK:STDOUT:   %Destroy.facet.loc18_3.1: %Destroy.type = facet_value constants.%C, (constants.%custom_witness.d60edf.4, constants.%custom_witness.07e1bc.6) [concrete = constants.%Destroy.facet.5d9]
// CHECK:STDOUT:   %.loc18_3.1: %Destroy.type = converted constants.%C, %Destroy.facet.loc18_3.1 [concrete = constants.%Destroy.facet.5d9]
// CHECK:STDOUT:   %Destroy.facet.loc18_3.2: %Destroy.type = facet_value constants.%C, (constants.%custom_witness.d60edf.4, constants.%custom_witness.07e1bc.6) [concrete = constants.%Destroy.facet.5d9]
// CHECK:STDOUT:   %.loc18_3.2: %Destroy.type = converted constants.%C, %Destroy.facet.loc18_3.2 [concrete = constants.%Destroy.facet.5d9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%c.ref)
// CHECK:STDOUT:   %MovableImpl.WithSelf.MoveTo.bound: <bound method> = bound_method %.loc18_5, generated.%MovableImpl.WithSelf.MoveTo.decl
// CHECK:STDOUT:   %MovableImpl.WithSelf.MoveTo.call: init %empty_tuple.type = call %MovableImpl.WithSelf.MoveTo.bound(%.loc18_5, %c.ref)
// CHECK:STDOUT:   %MovableImpl.WithSelf.EndSource.bound: <bound method> = bound_method %.loc18_5, generated.%MovableImpl.WithSelf.EndSource.decl
// CHECK:STDOUT:   %MovableImpl.WithSelf.EndSource.call: init %empty_tuple.type = call %MovableImpl.WithSelf.EndSource.bound(%.loc18_5)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_5.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc18_5.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_5.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc18_5.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_5.3(%self.param: ref %tuple.type.35f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc18_5.3(%self.param: ref %tuple.type.35f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc18_5.4(%self.param: ref %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %move.ref: %C.elem.d3e = name_ref move, @C.%field_decl.loc9 [concrete = @C.%field_decl.loc9]
// CHECK:STDOUT:   %.loc18_5.1: ref %Move = class_element_access %self.param, element2
// CHECK:STDOUT:   %Destroy.facet.loc18_5.1: %Destroy.type = facet_value constants.%Move, (constants.%custom_witness.342, constants.%custom_witness.07e1bc.4) [concrete = constants.%Destroy.facet.e51]
// CHECK:STDOUT:   %.loc18_5.2: %Destroy.type = converted constants.%Move, %Destroy.facet.loc18_5.1 [concrete = constants.%Destroy.facet.e51]
// CHECK:STDOUT:   %Destroy.facet.loc18_5.2: %Destroy.type = facet_value constants.%Move, (constants.%custom_witness.342, constants.%custom_witness.07e1bc.4) [concrete = constants.%Destroy.facet.e51]
// CHECK:STDOUT:   %.loc18_5.3: %Destroy.type = converted constants.%Move, %Destroy.facet.loc18_5.2 [concrete = constants.%Destroy.facet.e51]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc18_5.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc18_5.1)
// CHECK:STDOUT:   %n.ref: %C.elem.b84 = name_ref n, @C.%field_decl.loc8 [concrete = @C.%field_decl.loc8]
// CHECK:STDOUT:   %.loc18_5.4: ref %tuple.type.35f = class_element_access %self.param, element1
// CHECK:STDOUT:   %copy.ref: %C.elem.2f6 = name_ref copy, @C.%field_decl.loc7 [concrete = @C.%field_decl.loc7]
// CHECK:STDOUT:   %.loc18_5.5: ref %Copy = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc18_5.3: %Destroy.type = facet_value constants.%Copy, (constants.%custom_witness.fa2, constants.%custom_witness.07e1bc.5) [concrete = constants.%Destroy.facet.235]
// CHECK:STDOUT:   %.loc18_5.6: %Destroy.type = converted constants.%Copy, %Destroy.facet.loc18_5.3 [concrete = constants.%Destroy.facet.235]
// CHECK:STDOUT:   %Destroy.facet.loc18_5.4: %Destroy.type = facet_value constants.%Copy, (constants.%custom_witness.fa2, constants.%custom_witness.07e1bc.5) [concrete = constants.%Destroy.facet.235]
// CHECK:STDOUT:   %.loc18_5.7: %Destroy.type = converted constants.%Copy, %Destroy.facet.loc18_5.4 [concrete = constants.%Destroy.facet.235]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc18_5.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc18_5.5)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc18_5.4(%self.param: ref %Move) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc18_5.5(%self.param: ref %Copy) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc18_5.6(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @MovableImpl.WithSelf.MoveTo.loc18(%self.param: ref %C, %_.param: ref %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %copy.ref.loc18_5.1: %C.elem.2f6 = name_ref copy, @C.%field_decl.loc7 [concrete = @C.%field_decl.loc7]
// CHECK:STDOUT:   %.loc18_5.1: ref %Copy = class_element_access %_.param, element0
// CHECK:STDOUT:   %copy.ref.loc18_5.2: %C.elem.2f6 = name_ref copy, @C.%field_decl.loc7 [concrete = @C.%field_decl.loc7]
// CHECK:STDOUT:   %.loc18_5.2: ref %Copy = class_element_access %self.param, element0
// CHECK:STDOUT:   %.loc18_5.3: ref %Copy = splice_block %.loc18_5.1 {}
// CHECK:STDOUT:   %.loc18_5.4: %Copy = acquire_value %.loc18_5.2
// CHECK:STDOUT:   %.loc18_5.5: ref %Copy = value_as_ref %.loc18_5.4
// CHECK:STDOUT:   %addr.loc18_5.1: %ptr.fcc = addr_of %.loc18_5.5
// CHECK:STDOUT:   %.loc18_5.6: %ptr.75c = as_compatible %addr.loc18_5.1
// CHECK:STDOUT:   %.loc18_5.7: %ptr.75c = converted %addr.loc18_5.1, %.loc18_5.6
// CHECK:STDOUT:   %addr.loc18_5.2: %ptr.fcc = addr_of %.loc18_5.3
// CHECK:STDOUT:   %Copy__carbon_thunk.call: init %empty_tuple.type = call imports.%Copy__carbon_thunk.decl(%.loc18_5.7, %addr.loc18_5.2)
// CHECK:STDOUT:   %.loc18_5.8: init %Copy to %.loc18_5.3 = mark_in_place_init %Copy__carbon_thunk.call
// CHECK:STDOUT:   assign %.loc18_5.1, %.loc18_5.8
// CHECK:STDOUT:   %n.ref.loc18_5.1: %C.elem.b84 = name_ref n, @C.%field_decl.loc8 [concrete = @C.%field_decl.loc8]
// CHECK:STDOUT:   %.loc18_5.9: ref %tuple.type.35f = class_element_access %_.param, element1
// CHECK:STDOUT:   %n.ref.loc18_5.2: %C.elem.b84 = name_ref n, @C.%field_decl.loc8 [concrete = @C.%field_decl.loc8]
// CHECK:STDOUT:   %.loc18_5.10: ref %tuple.type.35f = class_element_access %self.param, element1
// CHECK:STDOUT:   finish_assign %.loc18_5.9, %.loc18_5.10
// CHECK:STDOUT:   %move.ref.loc18_5.1: %C.elem.d3e = name_ref move, @C.%field_decl.loc9 [concrete = @C.%field_decl.loc9]
// CHECK:STDOUT:   %.loc18_5.11: ref %Move = class_element_access %_.param, element2
// CHECK:STDOUT:   %move.ref.loc18_5.2: %C.elem.d3e = name_ref move, @C.%field_decl.loc9 [concrete = @C.%field_decl.loc9]
// CHECK:STDOUT:   %.loc18_5.12: ref %Move = class_element_access %self.param, element2
// CHECK:STDOUT:   %.loc18_5.13: ref %Move = splice_block %.loc18_5.11 {}
// CHECK:STDOUT:   %addr.loc18_5.3: %ptr.030 = addr_of %.loc18_5.12
// CHECK:STDOUT:   %addr.loc18_5.4: %ptr.030 = addr_of %.loc18_5.13
// CHECK:STDOUT:   %Move__carbon_thunk.call: init %empty_tuple.type = call imports.%Move__carbon_thunk.decl(%addr.loc18_5.3, %addr.loc18_5.4)
// CHECK:STDOUT:   %.loc18_5.14: init %Move to %.loc18_5.13 = mark_in_place_init %Move__carbon_thunk.call
// CHECK:STDOUT:   assign %.loc18_5.11, %.loc18_5.14
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @MovableImpl.WithSelf.EndSource.loc18(%self.param: ref %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %copy.ref: %C.elem.2f6 = name_ref copy, @C.%field_decl.loc7 [concrete = @C.%field_decl.loc7]
// CHECK:STDOUT:   %.loc18_5.1: ref %Copy = class_element_access %self.param, element0
// CHECK:STDOUT:   %n.ref: %C.elem.b84 = name_ref n, @C.%field_decl.loc8 [concrete = @C.%field_decl.loc8]
// CHECK:STDOUT:   %.loc18_5.2: ref %tuple.type.35f = class_element_access %self.param, element1
// CHECK:STDOUT:   %move.ref: %C.elem.d3e = name_ref move, @C.%field_decl.loc9 [concrete = @C.%field_decl.loc9]
// CHECK:STDOUT:   %.loc18_5.3: ref %Move = class_element_access %self.param, element2
// CHECK:STDOUT:   %Destroy.facet.loc18_5.1: %Destroy.type = facet_value constants.%Move, (constants.%custom_witness.342, constants.%custom_witness.07e1bc.4) [concrete = constants.%Destroy.facet.e51]
// CHECK:STDOUT:   %.loc18_5.4: %Destroy.type = converted constants.%Move, %Destroy.facet.loc18_5.1 [concrete = constants.%Destroy.facet.e51]
// CHECK:STDOUT:   %Destroy.facet.loc18_5.2: %Destroy.type = facet_value constants.%Move, (constants.%custom_witness.342, constants.%custom_witness.07e1bc.4) [concrete = constants.%Destroy.facet.e51]
// CHECK:STDOUT:   %.loc18_5.5: %Destroy.type = converted constants.%Move, %Destroy.facet.loc18_5.2 [concrete = constants.%Destroy.facet.e51]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc18_5.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc18_5.3)
// CHECK:STDOUT:   %Destroy.facet.loc18_5.3: %Destroy.type = facet_value constants.%Copy, (constants.%custom_witness.fa2, constants.%custom_witness.07e1bc.5) [concrete = constants.%Destroy.facet.235]
// CHECK:STDOUT:   %.loc18_5.6: %Destroy.type = converted constants.%Copy, %Destroy.facet.loc18_5.3 [concrete = constants.%Destroy.facet.235]
// CHECK:STDOUT:   %Destroy.facet.loc18_5.4: %Destroy.type = facet_value constants.%Copy, (constants.%custom_witness.fa2, constants.%custom_witness.07e1bc.5) [concrete = constants.%Destroy.facet.235]
// CHECK:STDOUT:   %.loc18_5.7: %Destroy.type = converted constants.%Copy, %Destroy.facet.loc18_5.4 [concrete = constants.%Destroy.facet.235]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc18_5.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc18_5.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- first_write_to_raw_storage.carbon = $first_write_to_raw_storage
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Move: type = class_type @Move [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.315: type = tuple_type (type, type) [concrete]
// CHECK:STDOUT:   %tuple: %tuple.type.315 = tuple_value (%Move, %i32) [concrete]
// CHECK:STDOUT:   %tuple.type.d72: type = tuple_type (%Move, %i32) [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_56.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.type.dc99b6.4: type = fn_type @DestroyImpl.WithSelf.Op.loc9_56.4 [concrete]
// CHECK:STDOUT:   %DestroyImpl.WithSelf.Op.54989c.4: %DestroyImpl.WithSelf.Op.type.dc99b6.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.07e1bc.4: <witness> = custom_witness (%DestroyImpl.WithSelf.Op.54989c.4), @DestroyImpl [concrete]
// CHECK:STDOUT:   %Destroy.facet.b20: %Destroy.type = facet_value %tuple.type.d72, (%custom_witness.d60edf.3, %custom_witness.07e1bc.4) [concrete]
// CHECK:STDOUT:   %MaybeUnformed.9e9: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.b20) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Move = %Move.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Move.decl: type = class_decl @Move [concrete = constants.%Move] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Initialize(%s.param: ref %MaybeUnformed.9e9) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %s.ref: ref %MaybeUnformed.9e9 = name_ref s, %s
// CHECK:STDOUT:   %Cpp.ref.loc11: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Move.ref.loc11: type = name_ref Move, imports.%Move.decl [concrete = constants.%Move]
// CHECK:STDOUT:   %i32.loc11: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %.loc11_29.1: %tuple.type.315 = tuple_literal (%Move.ref.loc11, %i32.loc11) [concrete = constants.%tuple]
// CHECK:STDOUT:   %.loc11_29.2: type = converted %.loc11_29.1, constants.%tuple.type.d72 [concrete = constants.%tuple.type.d72]
// CHECK:STDOUT:   %.loc11_12.1: ref %tuple.type.d72 = as_compatible %s.ref
// CHECK:STDOUT:   %.loc11_12.2: ref %tuple.type.d72 = converted %s.ref, %.loc11_12.1
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %.loc11_31: ref %tuple.type.d72 = assign_storage %.loc11_12.2
// CHECK:STDOUT:   %Make.call: init %tuple.type.d72 to %.loc11_31 = call %Make.ref()
// CHECK:STDOUT:   assign %.loc11_31, %Make.call
// CHECK:STDOUT:   finish_assign %.loc11_12.2, %.loc11_31
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- todo_not_moved.carbon = $todo_not_moved
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %MoveDeleted: type = class_type @MoveDeleted [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.864: type = tuple_type (%MoveDeleted, %i32) [concrete]
// CHECK:STDOUT:   %MakeTuple.type: type = fn_type @MakeTuple [concrete]
// CHECK:STDOUT:   %MakeTuple: %MakeTuple.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @AssignMoveDeleted(%t.param: ref %tuple.type.864) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %t.ref: ref %tuple.type.864 = name_ref t, %t
// CHECK:STDOUT:   %MakeTuple.ref: %MakeTuple.type = name_ref MakeTuple, file.%MakeTuple.decl [concrete = constants.%MakeTuple]
// CHECK:STDOUT:   %.loc12: ref %tuple.type.864 = assign_storage %t.ref
// CHECK:STDOUT:   %MakeTuple.call: init %tuple.type.864 to %.loc12 = call %MakeTuple.ref()
// CHECK:STDOUT:   assign %.loc12, %MakeTuple.call
// CHECK:STDOUT:   finish_assign %t.ref, %.loc12
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
