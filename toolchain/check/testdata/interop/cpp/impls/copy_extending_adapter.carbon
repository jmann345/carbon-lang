// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/impls/copy_extending_adapter.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/impls/copy_extending_adapter.carbon

// --- types.h

struct DeletedCopy {
  DeletedCopy(const DeletedCopy&) = delete;
};

class PrivateCopy {
 private:
  PrivateCopy(const PrivateCopy&);
};

class ProtectedCopy {
 protected:
  ProtectedCopy(const ProtectedCopy&);
};

struct PublicCopy {
  PublicCopy(const PublicCopy&);
};

struct Derived : ProtectedCopy {
  Derived(const Derived&) = default;
};

// --- fail_copy_adapter_deleted.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";

class W { extend adapt Cpp.DeletedCopy; }

fn Duplicate(x: W) -> W {
  // CHECK:STDERR:        ╭─┤ fail_copy_adapter_deleted.carbon:[[@LINE+6]]:10
  // CHECK:STDERR: ->     │   return x;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `W` [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return x;
}

// --- fail_copy_adapter_private.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";

class W { extend adapt Cpp.PrivateCopy; }

fn Duplicate(x: W) -> W {
  // CHECK:STDERR:        ╭─┤ fail_copy_adapter_private.carbon:[[@LINE+6]]:10
  // CHECK:STDERR: ->     │   return x;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `W` [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return x;
}

// --- fail_copy_adapter_protected.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";

class W { extend adapt Cpp.ProtectedCopy; }

fn Duplicate(x: W) -> W {
  // CHECK:STDERR:        ╭─┤ fail_copy_adapter_protected.carbon:[[@LINE+6]]:10
  // CHECK:STDERR: ->     │   return x;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `W` [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return x;
}

// --- copy_adapter_public.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";

class W { extend adapt Cpp.PublicCopy; }

fn Duplicate(x: W) -> W {
  //@dump-sem-ir-begin
  return x;
  //@dump-sem-ir-end
}

// --- copy_adapter_derived.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";

// The public copy constructor of Derived may copy its protected base.
class W { extend adapt Cpp.Derived; }

fn Duplicate(x: W) -> W {
  //@dump-sem-ir-begin
  return x;
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- copy_adapter_public.carbon = $copy_adapter_public
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %W: type = class_type @W [concrete]
// CHECK:STDOUT:   %PublicCopy: type = class_type @PublicCopy [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %PublicCopy.PublicCopy.type: type = fn_type @PublicCopy.PublicCopy [concrete]
// CHECK:STDOUT:   %PublicCopy.PublicCopy: %PublicCopy.PublicCopy.type = struct_value () [concrete]
// CHECK:STDOUT:   %const.72f: type = const_type %PublicCopy [concrete]
// CHECK:STDOUT:   %ptr.d27: type = ptr_type %const.72f [concrete]
// CHECK:STDOUT:   %ptr.d7b: type = ptr_type %PublicCopy [concrete]
// CHECK:STDOUT:   %PublicCopy__carbon_thunk.type: type = fn_type @PublicCopy__carbon_thunk [concrete]
// CHECK:STDOUT:   %PublicCopy__carbon_thunk: %PublicCopy__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %PublicCopy.Op.type: type = fn_type @PublicCopy.Op [concrete]
// CHECK:STDOUT:   %PublicCopy.Op: %PublicCopy.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d0d: <witness> = custom_witness (%PublicCopy.Op), @Copy [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.loc10 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.facet.06d: %Copy.type = facet_value %PublicCopy, (%custom_witness.d0d) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.20e: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.06d) [concrete]
// CHECK:STDOUT:   %.199: type = fn_type_with_self_type %Copy.WithSelf.Op.type.20e, %Copy.facet.06d [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.f84: %Copy.type = facet_value %W, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7e8: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.f84) [concrete]
// CHECK:STDOUT:   %.fe9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.7e8, %Copy.facet.f84 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %PublicCopy.PublicCopy.decl: %PublicCopy.PublicCopy.type = fn_decl @PublicCopy.PublicCopy [concrete = constants.%PublicCopy.PublicCopy] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %PublicCopy__carbon_thunk.decl: %PublicCopy__carbon_thunk.type = fn_decl @PublicCopy__carbon_thunk [concrete = constants.%PublicCopy__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Duplicate(%x.param: %W) -> out %return.param: %W {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref: %W = name_ref x, %x
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.fe9 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %x.ref, %impl.elem0
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %W to %.loc8_23.1 = call %bound_method(%x.ref)
// CHECK:STDOUT:   return %Copy.WithSelf.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Copy.WithSelf.Op.loc10(%self.param: %W) -> out %return.param: %W {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc10_10.1: ref %PublicCopy = as_compatible %return.param
// CHECK:STDOUT:   %.loc10_10.2: %PublicCopy = as_compatible %self.param
// CHECK:STDOUT:   %impl.elem0: %.199 = impl_witness_access constants.%custom_witness.d0d, element0 [concrete = constants.%PublicCopy.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc10_10.2, %impl.elem0
// CHECK:STDOUT:   %.loc10_10.3: ref %PublicCopy = temporary_storage
// CHECK:STDOUT:   %Op.ref: %PublicCopy.PublicCopy.type = name_ref Op, imports.%PublicCopy.PublicCopy.decl [concrete = constants.%PublicCopy.PublicCopy]
// CHECK:STDOUT:   %.loc10_10.4: ref %PublicCopy = splice_block %.loc10_10.1 {}
// CHECK:STDOUT:   %.loc10_10.5: ref %PublicCopy = value_as_ref %.loc10_10.2
// CHECK:STDOUT:   %addr.loc10_10.1: %ptr.d7b = addr_of %.loc10_10.5
// CHECK:STDOUT:   %.loc10_10.6: %ptr.d27 = as_compatible %addr.loc10_10.1
// CHECK:STDOUT:   %.loc10_10.7: %ptr.d27 = converted %addr.loc10_10.1, %.loc10_10.6
// CHECK:STDOUT:   %addr.loc10_10.2: %ptr.d7b = addr_of %.loc10_10.4
// CHECK:STDOUT:   %PublicCopy__carbon_thunk.call: init %empty_tuple.type = call imports.%PublicCopy__carbon_thunk.decl(%.loc10_10.7, %addr.loc10_10.2)
// CHECK:STDOUT:   %.loc10_10.8: init %PublicCopy to %.loc10_10.4 = mark_in_place_init %PublicCopy__carbon_thunk.call
// CHECK:STDOUT:   %.loc10_10.9: init %W = as_compatible %.loc10_10.8
// CHECK:STDOUT:   return %.loc10_10.9 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- copy_adapter_derived.carbon = $copy_adapter_derived
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %W: type = class_type @W [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Derived.Derived.type: type = fn_type @Derived.Derived [concrete]
// CHECK:STDOUT:   %Derived.Derived: %Derived.Derived.type = struct_value () [concrete]
// CHECK:STDOUT:   %const.dec: type = const_type %Derived [concrete]
// CHECK:STDOUT:   %ptr.c67: type = ptr_type %const.dec [concrete]
// CHECK:STDOUT:   %ptr.976: type = ptr_type %Derived [concrete]
// CHECK:STDOUT:   %Derived__carbon_thunk.type: type = fn_type @Derived__carbon_thunk [concrete]
// CHECK:STDOUT:   %Derived__carbon_thunk: %Derived__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Derived.Op.type: type = fn_type @Derived.Op [concrete]
// CHECK:STDOUT:   %Derived.Op: %Derived.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d0d: <witness> = custom_witness (%Derived.Op), @Copy [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.loc11 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.facet.0c9: %Copy.type = facet_value %Derived, (%custom_witness.d0d) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.5bf: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.0c9) [concrete]
// CHECK:STDOUT:   %.f97: type = fn_type_with_self_type %Copy.WithSelf.Op.type.5bf, %Copy.facet.0c9 [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.f84: %Copy.type = facet_value %W, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7e8: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.f84) [concrete]
// CHECK:STDOUT:   %.fe9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.7e8, %Copy.facet.f84 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Derived.Derived.decl: %Derived.Derived.type = fn_decl @Derived.Derived [concrete = constants.%Derived.Derived] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Derived__carbon_thunk.decl: %Derived__carbon_thunk.type = fn_decl @Derived__carbon_thunk [concrete = constants.%Derived__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Duplicate(%x.param: %W) -> out %return.param: %W {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref: %W = name_ref x, %x
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.fe9 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %x.ref, %impl.elem0
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %W to %.loc9_23.1 = call %bound_method(%x.ref)
// CHECK:STDOUT:   return %Copy.WithSelf.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Copy.WithSelf.Op.loc11(%self.param: %W) -> out %return.param: %W {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc11_10.1: ref %Derived = as_compatible %return.param
// CHECK:STDOUT:   %.loc11_10.2: %Derived = as_compatible %self.param
// CHECK:STDOUT:   %impl.elem0: %.f97 = impl_witness_access constants.%custom_witness.d0d, element0 [concrete = constants.%Derived.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc11_10.2, %impl.elem0
// CHECK:STDOUT:   %.loc11_10.3: ref %Derived = temporary_storage
// CHECK:STDOUT:   %Op.ref: %Derived.Derived.type = name_ref Op, imports.%Derived.Derived.decl [concrete = constants.%Derived.Derived]
// CHECK:STDOUT:   %.loc11_10.4: ref %Derived = splice_block %.loc11_10.1 {}
// CHECK:STDOUT:   %.loc11_10.5: ref %Derived = value_as_ref %.loc11_10.2
// CHECK:STDOUT:   %addr.loc11_10.1: %ptr.976 = addr_of %.loc11_10.5
// CHECK:STDOUT:   %.loc11_10.6: %ptr.c67 = as_compatible %addr.loc11_10.1
// CHECK:STDOUT:   %.loc11_10.7: %ptr.c67 = converted %addr.loc11_10.1, %.loc11_10.6
// CHECK:STDOUT:   %addr.loc11_10.2: %ptr.976 = addr_of %.loc11_10.4
// CHECK:STDOUT:   %Derived__carbon_thunk.call: init %empty_tuple.type = call imports.%Derived__carbon_thunk.decl(%.loc11_10.7, %addr.loc11_10.2)
// CHECK:STDOUT:   %.loc11_10.8: init %Derived to %.loc11_10.4 = mark_in_place_init %Derived__carbon_thunk.call
// CHECK:STDOUT:   %.loc11_10.9: init %W = as_compatible %.loc11_10.8
// CHECK:STDOUT:   return %.loc11_10.9 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
