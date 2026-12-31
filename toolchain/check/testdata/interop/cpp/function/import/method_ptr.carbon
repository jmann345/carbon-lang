// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/import/method_ptr.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/import/method_ptr.carbon

// --- method_ptr.h

class C {
 public:
  void Method(int i) const;
};
using MethodPtrType = void(C::*)() const;

auto GetMethodPtr() -> MethodPtrType;
void TakeMethodPtr(MethodPtrType);

template <typename C>
void TakeGenericMethodPtr(void(C::* ptr)() const);

// --- relay_method_ptr.carbon
library "[[@TEST_NAME]]";

import Cpp library "method_ptr.h";

fn G() {
  //@dump-sem-ir-begin
  Cpp.TakeMethodPtr(Cpp.GetMethodPtr());
  //@dump-sem-ir-end
}

// --- convert_method_ptr.carbon
library "[[@TEST_NAME]]";

import Cpp;

class C {
  fn Method(self);
}

inline Cpp '''c++
using MethodPtrType = void(Carbon::C::*)() const;
''';

fn G() {
  //@dump-sem-ir-begin
  var unused ptr: Cpp.MethodPtrType = C.Method;
  //@dump-sem-ir-end
}

// --- pass_method_ptr.carbon
library "[[@TEST_NAME]]";

import Cpp library "method_ptr.h";

class C {
  fn Method(self);
}

fn F() {
  //@dump-sem-ir-begin
  Cpp.TakeGenericMethodPtr(C.Method);
  //@dump-sem-ir-end
}

// --- fail_todo_call_method_ptr.carbon
library "[[@TEST_NAME]]";

import Cpp library "method_ptr.h";

fn F(c: Cpp.C) {
  // CHECK:STDERR:        ╭─┤ fail_todo_call_method_ptr.carbon:[[@LINE+47]]:3
  // CHECK:STDERR: ->     │   c.(Cpp.GetMethodPtr())(42);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: member name of type `<C++ type void (C::*)(void) const>` in
  // CHECK:STDERR:        ·      ┃        compound member access is not an instance member or an interface
  // CHECK:STDERR:        ·      ┃        member
  // CHECK:STDERR:        ·      ┃        [CompoundMemberAccessDoesNotUseBase]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_todo_call_method_ptr.carbon:[[@LINE+38]]:3
  // CHECK:STDERR: ->     │   c.(Cpp.GetMethodPtr())(42);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·      ┃        `invoking a C++ member function pointer is unsupported`
  // CHECK:STDERR:        ·      ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_todo_call_method_ptr.carbon:[[@LINE+30]]:3
  // CHECK:STDERR: ->     │   c.(Cpp.GetMethodPtr())(42);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━┳━━━━━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `Unsupported: fenced thunk for potentially-throwing C++ function pointer could not be built`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ·                ╰──┤ in thunk for C++ function pointer type used here
  // CHECK:STDERR:        ·                   │ [InCppFunctionPointerThunk]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR: ->     ╭─┤ <no location>
  // CHECK:STDERR:        · ┗━━┫ error: called object type 'void (C::*)() const' is not a function or
  // CHECK:STDERR:        ·    ┃        function pointer
  // CHECK:STDERR:        ·    ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ fail_todo_call_method_ptr.carbon:[[@LINE+14]]:3
  // CHECK:STDERR:        │   c.(Cpp.GetMethodPtr())(42);
  // CHECK:STDERR:        ·   ─────────────┬────────────
  // CHECK:STDERR:        ·                ╰──┤ in thunk for C++ function pointer type used here
  // CHECK:STDERR:        ·                   │ [InCppFunctionPointerThunk]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_todo_call_method_ptr.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   c.(Cpp.GetMethodPtr())(42);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━┳━━━━━━━━━━━━
  // CHECK:STDERR:        ·                ┗━━┫ error: 1 argument passed to function expecting 0 arguments
  // CHECK:STDERR:        ·                   ┃        [CallArgCountMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  c.(Cpp.GetMethodPtr())(42);
}

// --- fail_pass_function_for_method.carbon
library "[[@TEST_NAME]]";

import Cpp library "method_ptr.h";

fn F(ref c: Cpp.C);

fn G() {
  // CHECK:STDERR:        ╭─┤ fail_pass_function_for_method.carbon:[[@LINE+14]]:39
  // CHECK:STDERR:        │ fn F(ref c: Cpp.C);
  // CHECK:STDERR:        · ─────────┬─────────
  // CHECK:STDERR:        ·          ╰──┤ function exported with pointer type `void (*)(class C &)`
  // CHECK:STDERR:        ·             │ [ExportedFromFunction]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var unused ptr: Cpp.MethodPtrType = F;
  // CHECK:STDERR:        ·                                       ┳
  // CHECK:STDERR:        ·                                       ┗━━┫ error: can't convert exported
  // CHECK:STDERR:        ·                                          ┃        function pointer to
  // CHECK:STDERR:        ·                                          ┃        `void (C::*)(void) const`
  // CHECK:STDERR:        ·                                          ┃        [ExportedFunctionPtrTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused ptr: Cpp.MethodPtrType = F;
}

// --- fail_todo_convert_virtual_method.carbon
library "[[@TEST_NAME]]";

import Cpp;

base class C {
  virtual fn Method(self);
}

inline Cpp '''c++
using MethodPtrType = void(Carbon::C::*)() const;
''';

fn G() {
  // CHECK:STDERR:        ╭─┤ fail_todo_convert_virtual_method.carbon:[[@LINE+9]]:39
  // CHECK:STDERR: ->     │   var unused ptr: Cpp.MethodPtrType = C.Method;
  // CHECK:STDERR:        ·                                       ━━━━┳━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `can't convert virtual method to a C++ member function pointer`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused ptr: Cpp.MethodPtrType = C.Method;
}

// --- fail_wrong_parent_type.carbon
library "[[@TEST_NAME]]";

import Cpp library "method_ptr.h";

class C {
  fn Method(self);
}

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_wrong_parent_type.carbon:[[@LINE+15]]:39
  // CHECK:STDERR:        │   fn Method(self);
  // CHECK:STDERR:        ·   ┬───────────────
  // CHECK:STDERR:        ·   ╰──┤ function exported with pointer type
  // CHECK:STDERR:        ·      │ `void (Carbon::Main::C::*)(void) const`
  // CHECK:STDERR:        ·      │ [ExportedFromFunction]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var unused ptr: Cpp.MethodPtrType = C.Method;
  // CHECK:STDERR:        ·                                       ┳━━━━━━━
  // CHECK:STDERR:        ·                                       ┗━━┫ error: can't convert exported member
  // CHECK:STDERR:        ·                                          ┃        function pointer to
  // CHECK:STDERR:        ·                                          ┃        `void (C::*)(void) const`
  // CHECK:STDERR:        ·                                          ┃        [ExportedFunctionPtrTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused ptr: Cpp.MethodPtrType = C.Method;
}

// --- fail_type_mismatch.carbon
library "[[@TEST_NAME]]";

import Cpp;

class C {
  fn Method(self, i: i32);
}

inline Cpp '''c++
using MethodPtrType = void(Carbon::C::*)(float) const;
''';

fn G() {
  //@dump-sem-ir-begin
  // CHECK:STDERR:        ╭─┤ fail_type_mismatch.carbon:[[@LINE+15]]:39
  // CHECK:STDERR:        │   fn Method(self, i: i32);
  // CHECK:STDERR:        ·   ┬───────────────────────
  // CHECK:STDERR:        ·   ╰──┤ function exported with pointer type
  // CHECK:STDERR:        ·      │ `void (Carbon::Main::C::*)(int) const`
  // CHECK:STDERR:        ·      │ [ExportedFromFunction]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var unused ptr: Cpp.MethodPtrType = C.Method;
  // CHECK:STDERR:        ·                                       ━━━━┳━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: can't convert exported member function pointer to
  // CHECK:STDERR:        · ┃        `void (Carbon::Main::C::*)(float) const`
  // CHECK:STDERR:        · ┃        [ExportedFunctionPtrTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused ptr: Cpp.MethodPtrType = C.Method;
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- relay_method_ptr.carbon = $relay_method_ptr
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %TakeMethodPtr.cpp_overload_set.type: type = cpp_overload_set_type @TakeMethodPtr.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakeMethodPtr.cpp_overload_set.value: %TakeMethodPtr.cpp_overload_set.type = cpp_overload_set_value @TakeMethodPtr.cpp_overload_set [concrete]
// CHECK:STDOUT:   %GetMethodPtr.cpp_overload_set.type: type = cpp_overload_set_type @GetMethodPtr.cpp_overload_set [concrete]
// CHECK:STDOUT:   %GetMethodPtr.cpp_overload_set.value: %GetMethodPtr.cpp_overload_set.type = cpp_overload_set_value @GetMethodPtr.cpp_overload_set [concrete]
// CHECK:STDOUT:   %.edd: type = cpp_fn_ptr_type clang_function_pointer_type65000000 [concrete]
// CHECK:STDOUT:   %ptr.ede: type = ptr_type %.edd [concrete]
// CHECK:STDOUT:   %GetMethodPtr__carbon_thunk.type: type = fn_type @GetMethodPtr__carbon_thunk [concrete]
// CHECK:STDOUT:   %GetMethodPtr__carbon_thunk: %GetMethodPtr__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %TakeMethodPtr__carbon_thunk.type: type = fn_type @TakeMethodPtr__carbon_thunk [concrete]
// CHECK:STDOUT:   %TakeMethodPtr__carbon_thunk: %TakeMethodPtr__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.2ae: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.5ce: %Copy.WithSelf.Op.type.2ae = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.579: <witness> = custom_witness (%Copy.WithSelf.Op.5ce), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.a81: %Copy.type = facet_value %.edd, (%custom_witness.579) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.d15: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.a81) [concrete]
// CHECK:STDOUT:   %.0e2: type = fn_type_with_self_type %Copy.WithSelf.Op.type.d15, %Copy.facet.a81 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .TakeMethodPtr = %TakeMethodPtr.cpp_overload_set.value
// CHECK:STDOUT:     .GetMethodPtr = %GetMethodPtr.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %TakeMethodPtr.cpp_overload_set.value: %TakeMethodPtr.cpp_overload_set.type = cpp_overload_set_value @TakeMethodPtr.cpp_overload_set [concrete = constants.%TakeMethodPtr.cpp_overload_set.value]
// CHECK:STDOUT:   %GetMethodPtr.cpp_overload_set.value: %GetMethodPtr.cpp_overload_set.type = cpp_overload_set_value @GetMethodPtr.cpp_overload_set [concrete = constants.%GetMethodPtr.cpp_overload_set.value]
// CHECK:STDOUT:   %GetMethodPtr__carbon_thunk.decl: %GetMethodPtr__carbon_thunk.type = fn_decl @GetMethodPtr__carbon_thunk [concrete = constants.%GetMethodPtr__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %TakeMethodPtr__carbon_thunk.decl: %TakeMethodPtr__carbon_thunk.type = fn_decl @TakeMethodPtr__carbon_thunk [concrete = constants.%TakeMethodPtr__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref.loc7_3: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %TakeMethodPtr.ref: %TakeMethodPtr.cpp_overload_set.type = name_ref TakeMethodPtr, imports.%TakeMethodPtr.cpp_overload_set.value [concrete = constants.%TakeMethodPtr.cpp_overload_set.value]
// CHECK:STDOUT:   %Cpp.ref.loc7_21: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %GetMethodPtr.ref: %GetMethodPtr.cpp_overload_set.type = name_ref GetMethodPtr, imports.%GetMethodPtr.cpp_overload_set.value [concrete = constants.%GetMethodPtr.cpp_overload_set.value]
// CHECK:STDOUT:   %.loc7_38.1: ref %.edd = temporary_storage
// CHECK:STDOUT:   %addr.loc7_38: %ptr.ede = addr_of %.loc7_38.1
// CHECK:STDOUT:   %GetMethodPtr__carbon_thunk.call: init %empty_tuple.type = call imports.%GetMethodPtr__carbon_thunk.decl(%addr.loc7_38)
// CHECK:STDOUT:   %.loc7_38.2: init %.edd to %.loc7_38.1 = mark_in_place_init %GetMethodPtr__carbon_thunk.call
// CHECK:STDOUT:   %.loc7_38.3: ref %.edd = temporary %.loc7_38.1, %.loc7_38.2
// CHECK:STDOUT:   %.loc7_38.4: %.edd = acquire_value %.loc7_38.3
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.0e2 = impl_witness_access constants.%custom_witness.579, element0 [concrete = constants.%Copy.WithSelf.Op.5ce]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc7_38.4, %impl.elem0
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %.edd = call %bound_method(%.loc7_38.4)
// CHECK:STDOUT:   %.loc7_38.5: ref %.edd = temporary_storage
// CHECK:STDOUT:   %.loc7_38.6: ref %.edd = temporary %.loc7_38.5, %Copy.WithSelf.Op.call
// CHECK:STDOUT:   %addr.loc7_39: %ptr.ede = addr_of %.loc7_38.6
// CHECK:STDOUT:   %TakeMethodPtr__carbon_thunk.call: init %empty_tuple.type = call imports.%TakeMethodPtr__carbon_thunk.decl(%addr.loc7_39)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7(%self.param: ref %.edd) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc7(%self.param: ref %.edd) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- convert_method_ptr.carbon = $convert_method_ptr
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %C.Method.type: type = fn_type @C.Method [concrete]
// CHECK:STDOUT:   %C.Method: %C.Method.type = struct_value () [concrete]
// CHECK:STDOUT:   %.7a6: type = cpp_fn_ptr_type clang_function_pointer_type55000000 [concrete]
// CHECK:STDOUT:   %pattern_type.988: type = pattern_type %.7a6 [concrete]
// CHECK:STDOUT:   %ptr.patt: %pattern_type.988 = ref_binding_pattern ptr [concrete]
// CHECK:STDOUT:   %ptr.var_patt: %pattern_type.988 = var_pattern %ptr.patt [concrete]
// CHECK:STDOUT:   %.46d: %.7a6 = cpp_addr_of_fn %C.Method, @C.Method [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.2ae: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.5ce: %Copy.WithSelf.Op.type.2ae = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.579: <witness> = custom_witness (%Copy.WithSelf.Op.5ce), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.ed5: %Copy.type = facet_value %.7a6, (%custom_witness.579) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c47: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.ed5) [concrete]
// CHECK:STDOUT:   %.187: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c47, %Copy.facet.ed5 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound: <bound method> = bound_method %.46d, %Copy.WithSelf.Op.5ce [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .MethodPtrType = constants.%.7a6
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %ptr.var: ref %.7a6 = var_storage %ptr.var_patt
// CHECK:STDOUT:   %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:   %Method.ref: %C.Method.type = name_ref Method, @C.%C.Method.decl [concrete = constants.%C.Method]
// CHECK:STDOUT:   %.loc15_3.1: %.7a6 = cpp_addr_of_fn %Method.ref, @C.Method [concrete = constants.%.46d]
// CHECK:STDOUT:   %.loc15_3.2: %.7a6 = converted %Method.ref, %.loc15_3.1 [concrete = constants.%.46d]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.187 = impl_witness_access constants.%custom_witness.579, element0 [concrete = constants.%Copy.WithSelf.Op.5ce]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc15_3.2, %impl.elem0 [concrete = constants.%Copy.WithSelf.Op.bound]
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %.7a6 = call %bound_method(%.loc15_3.2) [concrete = constants.%.46d]
// CHECK:STDOUT:   assign %ptr.var, %Copy.WithSelf.Op.call
// CHECK:STDOUT:   %.loc15_22: type = splice_block %MethodPtrType.ref [concrete = constants.%.7a6] {
// CHECK:STDOUT:     %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %MethodPtrType.ref: type = name_ref MethodPtrType, constants.%.7a6 [concrete = constants.%.7a6]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ptr: ref %.7a6 = wrapper_binding ptr, %ptr.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %ptr.patt: %pattern_type.988 = ref_binding_pattern ptr [concrete = constants.%ptr.patt]
// CHECK:STDOUT:     %ptr.var_patt: %pattern_type.988 = var_pattern %ptr.patt [concrete = constants.%ptr.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @C.Method.cpp_thunk(%self.param: ref %C) [cpp_thunk @C.%C.Method.decl] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc15: %C = acquire_value %self.param
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15(%self.param: ref %.7a6) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc15(%self.param: ref %.7a6) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- pass_method_ptr.carbon = $pass_method_ptr
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %C.Method.type: type = fn_type @C.Method [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %C.Method: %C.Method.type = struct_value () [concrete]
// CHECK:STDOUT:   %TakeGenericMethodPtr.cpp_overload_set.type: type = cpp_overload_set_type @TakeGenericMethodPtr.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakeGenericMethodPtr.cpp_overload_set.value: %TakeGenericMethodPtr.cpp_overload_set.type = cpp_overload_set_value @TakeGenericMethodPtr.cpp_overload_set [concrete]
// CHECK:STDOUT:   %.7a6: type = cpp_fn_ptr_type clang_function_pointer_type75000000 [concrete]
// CHECK:STDOUT:   %ptr.df5: type = ptr_type %.7a6 [concrete]
// CHECK:STDOUT:   %TakeGenericMethodPtr__carbon_thunk.type: type = fn_type @TakeGenericMethodPtr__carbon_thunk [concrete]
// CHECK:STDOUT:   %TakeGenericMethodPtr__carbon_thunk: %TakeGenericMethodPtr__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %.46d: %.7a6 = cpp_addr_of_fn %C.Method, @C.Method [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.2ae: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.5ce: %Copy.WithSelf.Op.type.2ae = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.579: <witness> = custom_witness (%Copy.WithSelf.Op.5ce), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.ed5: %Copy.type = facet_value %.7a6, (%custom_witness.579) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c47: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.ed5) [concrete]
// CHECK:STDOUT:   %.187: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c47, %Copy.facet.ed5 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound: <bound method> = bound_method %.46d, %Copy.WithSelf.Op.5ce [concrete]
// CHECK:STDOUT:   %.ef5: ref %.7a6 = temporary invalid, %.46d [concrete]
// CHECK:STDOUT:   %addr: %ptr.df5 = addr_of %.ef5 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .TakeGenericMethodPtr = %TakeGenericMethodPtr.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %TakeGenericMethodPtr.cpp_overload_set.value: %TakeGenericMethodPtr.cpp_overload_set.type = cpp_overload_set_value @TakeGenericMethodPtr.cpp_overload_set [concrete = constants.%TakeGenericMethodPtr.cpp_overload_set.value]
// CHECK:STDOUT:   %TakeGenericMethodPtr__carbon_thunk.decl: %TakeGenericMethodPtr__carbon_thunk.type = fn_decl @TakeGenericMethodPtr__carbon_thunk [concrete = constants.%TakeGenericMethodPtr__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %TakeGenericMethodPtr.ref: %TakeGenericMethodPtr.cpp_overload_set.type = name_ref TakeGenericMethodPtr, imports.%TakeGenericMethodPtr.cpp_overload_set.value [concrete = constants.%TakeGenericMethodPtr.cpp_overload_set.value]
// CHECK:STDOUT:   %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:   %Method.ref: %C.Method.type = name_ref Method, @C.%C.Method.decl [concrete = constants.%C.Method]
// CHECK:STDOUT:   %.loc11_29.1: %.7a6 = cpp_addr_of_fn %Method.ref, @C.Method [concrete = constants.%.46d]
// CHECK:STDOUT:   %.loc11_29.2: %.7a6 = converted %Method.ref, %.loc11_29.1 [concrete = constants.%.46d]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.187 = impl_witness_access constants.%custom_witness.579, element0 [concrete = constants.%Copy.WithSelf.Op.5ce]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc11_29.2, %impl.elem0 [concrete = constants.%Copy.WithSelf.Op.bound]
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %.7a6 = call %bound_method(%.loc11_29.2) [concrete = constants.%.46d]
// CHECK:STDOUT:   %.loc11_29.3: ref %.7a6 = temporary_storage
// CHECK:STDOUT:   %.loc11_29.4: ref %.7a6 = temporary %.loc11_29.3, %Copy.WithSelf.Op.call [concrete = constants.%.ef5]
// CHECK:STDOUT:   %addr: %ptr.df5 = addr_of %.loc11_29.4 [concrete = constants.%addr]
// CHECK:STDOUT:   %TakeGenericMethodPtr__carbon_thunk.call: init %empty_tuple.type = call imports.%TakeGenericMethodPtr__carbon_thunk.decl(%addr)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11(%self.param: ref %.7a6) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc11(%self.param: ref %.7a6) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_type_mismatch.carbon = $fail_type_mismatch
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %C.Method.type: type = fn_type @C.Method [concrete]
// CHECK:STDOUT:   %C.Method: %C.Method.type = struct_value () [concrete]
// CHECK:STDOUT:   %.c8a: type = cpp_fn_ptr_type clang_function_pointer_type43000000 [concrete]
// CHECK:STDOUT:   %pattern_type.5d4: type = pattern_type %.c8a [concrete]
// CHECK:STDOUT:   %ptr.patt: %pattern_type.5d4 = ref_binding_pattern ptr [concrete]
// CHECK:STDOUT:   %ptr.var_patt: %pattern_type.5d4 = var_pattern %ptr.patt [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .MethodPtrType = constants.%.c8a
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %ptr.var: ref %.c8a = var_storage %ptr.var_patt
// CHECK:STDOUT:   %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:   %Method.ref: %C.Method.type = name_ref Method, @C.%C.Method.decl [concrete = constants.%C.Method]
// CHECK:STDOUT:   assign %ptr.var, <error>
// CHECK:STDOUT:   %.loc30: type = splice_block %MethodPtrType.ref [concrete = constants.%.c8a] {
// CHECK:STDOUT:     %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %MethodPtrType.ref: type = name_ref MethodPtrType, constants.%.c8a [concrete = constants.%.c8a]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ptr: ref %.c8a = wrapper_binding ptr, %ptr.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %ptr.patt: %pattern_type.5d4 = ref_binding_pattern ptr [concrete = constants.%ptr.patt]
// CHECK:STDOUT:     %ptr.var_patt: %pattern_type.5d4 = var_pattern %ptr.patt [concrete = constants.%ptr.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @C.Method.cpp_thunk(%self.param: ref %C, %_.param: %i32) [cpp_thunk @C.%C.Method.decl] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc30: %C = acquire_value %self.param
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc30(%self.param: ref %.c8a) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc30(%self.param: ref %.c8a) = "no_op";
// CHECK:STDOUT:
