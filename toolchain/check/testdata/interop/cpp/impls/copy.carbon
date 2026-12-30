// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/impls/copy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/impls/copy.carbon

// --- types.h

class Copyable {
 public:
  Copyable(const Copyable&);
};

class ExplicitCopy {
 public:
  explicit ExplicitCopy(const ExplicitCopy&);
};

class DeletedCopy {
 public:
  DeletedCopy(const DeletedCopy&) = delete;
};

class MoveOnly {
 public:
  MoveOnly(MoveOnly&&);
};

class DeletedMove {
 public:
  DeletedMove(DeletedMove&&) = delete;
};

class NonConstCopy {
 public:
  NonConstCopy(NonConstCopy&);
};

class AmbiguousCopy {
 public:
  AmbiguousCopy(const AmbiguousCopy&, int = 0);
  AmbiguousCopy(const AmbiguousCopy&, char = 0);
};

class PrivateCopy {
 private:
  PrivateCopy(const PrivateCopy&);
};

class ProtectedCopy {
 protected:
  ProtectedCopy(const ProtectedCopy&);
};

// --- copy_copyable.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";

fn CopyCopyable(c: Cpp.Copyable) -> Cpp.Copyable {
  //@dump-sem-ir-begin
  return c;
  //@dump-sem-ir-end
}

fn CopyExplicitCopy(c: Cpp.ExplicitCopy) -> Cpp.ExplicitCopy {
  //@dump-sem-ir-begin
  return c;
  //@dump-sem-ir-end
}

// --- fail_copy_noncopyable.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";

fn CopyDeletedCopy(c: Cpp.DeletedCopy) -> Cpp.DeletedCopy {
  // CHECK:STDERR:        ╭─┤ fail_copy_noncopyable.carbon:[[@LINE+7]]:10
  // CHECK:STDERR: ->     │   return c;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `Cpp.DeletedCopy`
  // CHECK:STDERR:        ·             ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return c;
}

fn CopyMoveOnly(c: Cpp.MoveOnly) -> Cpp.MoveOnly {
  // CHECK:STDERR:        ╭─┤ fail_copy_noncopyable.carbon:[[@LINE+7]]:10
  // CHECK:STDERR: ->     │   return c;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `Cpp.MoveOnly`
  // CHECK:STDERR:        ·             ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return c;
}

fn CopyDeletedMove(c: Cpp.DeletedMove) -> Cpp.DeletedMove {
  // CHECK:STDERR:        ╭─┤ fail_copy_noncopyable.carbon:[[@LINE+7]]:10
  // CHECK:STDERR: ->     │   return c;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `Cpp.DeletedMove`
  // CHECK:STDERR:        ·             ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return c;
}

fn CopyNonConstCopy(c: Cpp.NonConstCopy) -> Cpp.NonConstCopy {
  // TODO: List candidates here.
  // CHECK:STDERR:        ╭─┤ fail_copy_noncopyable.carbon:[[@LINE+7]]:10
  // CHECK:STDERR: ->     │   return c;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `Cpp.NonConstCopy`
  // CHECK:STDERR:        ·             ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return c;
}

fn CopyAmbiguousCopy(c: Cpp.AmbiguousCopy) -> Cpp.AmbiguousCopy {
  // TODO: List candidates here.
  // CHECK:STDERR:        ╭─┤ fail_copy_noncopyable.carbon:[[@LINE+7]]:10
  // CHECK:STDERR: ->     │   return c;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `Cpp.AmbiguousCopy`
  // CHECK:STDERR:        ·             ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return c;
}

fn CopyPrivateCopy(c: Cpp.PrivateCopy) -> Cpp.PrivateCopy {
  // CHECK:STDERR:        ╭─┤ fail_copy_noncopyable.carbon:[[@LINE+7]]:10
  // CHECK:STDERR: ->     │   return c;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `Cpp.PrivateCopy`
  // CHECK:STDERR:        ·             ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return c;
}

fn CopyProtectedCopy(c: Cpp.ProtectedCopy) -> Cpp.ProtectedCopy {
  // CHECK:STDERR:        ╭─┤ fail_copy_noncopyable.carbon:[[@LINE+7]]:10
  // CHECK:STDERR: ->     │   return c;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `Cpp.ProtectedCopy`
  // CHECK:STDERR:        ·             ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return c;
}

// --- fail_copy_from_derived.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";

// Copying a base into an independent result is not base initialization.
// Checking Get first must not make the constructor available to Outside.
class Derived {
  extend base: Cpp.ProtectedCopy;
  fn Get(self) -> Cpp.ProtectedCopy {
    // CHECK:STDERR:        ╭─┤ fail_copy_from_derived.carbon:[[@LINE+7]]:12
    // CHECK:STDERR: ->     │     return self.base;
    // CHECK:STDERR:        ·            ━━━━┳━━━━
    // CHECK:STDERR:        ·                ┗━━┫ error: cannot copy value of type `Cpp.ProtectedCopy`
    // CHECK:STDERR:        ·                   ┃        [CopyOfUncopyableType]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    return self.base;
  }
}

fn Outside(x: Cpp.ProtectedCopy) -> Cpp.ProtectedCopy {
  // CHECK:STDERR:        ╭─┤ fail_copy_from_derived.carbon:[[@LINE+7]]:10
  // CHECK:STDERR: ->     │   return x;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `Cpp.ProtectedCopy`
  // CHECK:STDERR:        ·             ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return x;
}

// --- copy_generically.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";

fn Copy[T: Core.Copy](c: T) -> T {
  return c;
}

fn DoCopy(c: Cpp.Copyable) -> Cpp.Copyable {
  //@dump-sem-ir-begin
  return Copy(c);
  //@dump-sem-ir-end
}

class Wrap(T: Core.Copy) {}

fn EqualWitnesses(p: Wrap(Cpp.Copyable)*) -> Wrap(Cpp.Copyable)* {
  //@dump-sem-ir-begin
  return p;
  //@dump-sem-ir-end
}


// --- fail_generic_field_name.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";

// Checking the field requires a function to copy Cpp.Copyable. Its
// parameters are ordinary bindings. The field still needs a name.
class Box(T: Core.Copy) { var value: T; }
// CHECK:STDERR:        ╭─┤ fail_generic_field_name.carbon:[[@LINE+7]]:19
// CHECK:STDERR: ->     │ class Outer { var _: Box(Cpp.Copyable); }
// CHECK:STDERR:        ·                   ━━━━━━━━━━┳━━━━━━━━━
// CHECK:STDERR:        ·                             ┗━━┫ error: expected identifier in field declaration
// CHECK:STDERR:        ·                                ┃        [FieldNamedUnderscore]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class Outer { var _: Box(Cpp.Copyable); }

// CHECK:STDOUT: --- copy_copyable.carbon = $copy_copyable
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Copyable: type = class_type @Copyable [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copyable.Copyable.type: type = fn_type @Copyable.Copyable [concrete]
// CHECK:STDOUT:   %Copyable.Copyable: %Copyable.Copyable.type = struct_value () [concrete]
// CHECK:STDOUT:   %const.d6a: type = const_type %Copyable [concrete]
// CHECK:STDOUT:   %ptr.f70: type = ptr_type %const.d6a [concrete]
// CHECK:STDOUT:   %ptr.6cb: type = ptr_type %Copyable [concrete]
// CHECK:STDOUT:   %Copyable__carbon_thunk.type: type = fn_type @Copyable__carbon_thunk [concrete]
// CHECK:STDOUT:   %Copyable__carbon_thunk: %Copyable__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copyable.Op.type: type = fn_type @Copyable.Op [concrete]
// CHECK:STDOUT:   %Copyable.Op: %Copyable.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.0ca: <witness> = custom_witness (%Copyable.Op), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.643: %Copy.type = facet_value %Copyable, (%custom_witness.0ca) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.387: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.643) [concrete]
// CHECK:STDOUT:   %.3eb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.387, %Copy.facet.643 [concrete]
// CHECK:STDOUT:   %ExplicitCopy: type = class_type @ExplicitCopy [concrete]
// CHECK:STDOUT:   %ExplicitCopy.ExplicitCopy.type: type = fn_type @ExplicitCopy.ExplicitCopy [concrete]
// CHECK:STDOUT:   %ExplicitCopy.ExplicitCopy: %ExplicitCopy.ExplicitCopy.type = struct_value () [concrete]
// CHECK:STDOUT:   %const.af8: type = const_type %ExplicitCopy [concrete]
// CHECK:STDOUT:   %ptr.613: type = ptr_type %const.af8 [concrete]
// CHECK:STDOUT:   %ptr.12a: type = ptr_type %ExplicitCopy [concrete]
// CHECK:STDOUT:   %ExplicitCopy__carbon_thunk.type: type = fn_type @ExplicitCopy__carbon_thunk [concrete]
// CHECK:STDOUT:   %ExplicitCopy__carbon_thunk: %ExplicitCopy__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ExplicitCopy.Op.type: type = fn_type @ExplicitCopy.Op [concrete]
// CHECK:STDOUT:   %ExplicitCopy.Op: %ExplicitCopy.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.382: <witness> = custom_witness (%ExplicitCopy.Op), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.560: %Copy.type = facet_value %ExplicitCopy, (%custom_witness.382) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.241: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.560) [concrete]
// CHECK:STDOUT:   %.7ac: type = fn_type_with_self_type %Copy.WithSelf.Op.type.241, %Copy.facet.560 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Copyable.Copyable.decl: %Copyable.Copyable.type = fn_decl @Copyable.Copyable [concrete = constants.%Copyable.Copyable] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Copyable__carbon_thunk.decl: %Copyable__carbon_thunk.type = fn_decl @Copyable__carbon_thunk [concrete = constants.%Copyable__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ExplicitCopy.ExplicitCopy.decl: %ExplicitCopy.ExplicitCopy.type = fn_decl @ExplicitCopy.ExplicitCopy [concrete = constants.%ExplicitCopy.ExplicitCopy] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ExplicitCopy__carbon_thunk.decl: %ExplicitCopy__carbon_thunk.type = fn_decl @ExplicitCopy__carbon_thunk [concrete = constants.%ExplicitCopy__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @CopyCopyable(%c.param: %Copyable) -> out %return.param: %Copyable {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: %Copyable = name_ref c, %c
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.3eb = impl_witness_access constants.%custom_witness.0ca, element0 [concrete = constants.%Copyable.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %c.ref, %impl.elem0
// CHECK:STDOUT:   %.loc8_10.1: ref %Copyable = temporary_storage
// CHECK:STDOUT:   %Op.ref: %Copyable.Copyable.type = name_ref Op, imports.%Copyable.Copyable.decl [concrete = constants.%Copyable.Copyable]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc8_10.2: ref %Copyable = value_as_ref %c.ref
// CHECK:STDOUT:   %addr.loc8_10.1: %ptr.6cb = addr_of %.loc8_10.2
// CHECK:STDOUT:   %.loc8_10.3: %ptr.f70 = as_compatible %addr.loc8_10.1
// CHECK:STDOUT:   %.loc8_10.4: %ptr.f70 = converted %addr.loc8_10.1, %.loc8_10.3
// CHECK:STDOUT:   %addr.loc8_10.2: %ptr.6cb = addr_of %.loc6_40.1
// CHECK:STDOUT:   %Copyable__carbon_thunk.call: init %empty_tuple.type = call imports.%Copyable__carbon_thunk.decl(%.loc8_10.4, %addr.loc8_10.2)
// CHECK:STDOUT:   %.loc8_10.5: init %Copyable to %.loc6_40.1 = mark_in_place_init %Copyable__carbon_thunk.call
// CHECK:STDOUT:   return %.loc8_10.5 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @CopyExplicitCopy(%c.param: %ExplicitCopy) -> out %return.param: %ExplicitCopy {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref: %ExplicitCopy = name_ref c, %c
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.7ac = impl_witness_access constants.%custom_witness.382, element0 [concrete = constants.%ExplicitCopy.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %c.ref, %impl.elem0
// CHECK:STDOUT:   %.loc14_10.1: ref %ExplicitCopy = temporary_storage
// CHECK:STDOUT:   %Op.ref: %ExplicitCopy.ExplicitCopy.type = name_ref Op, imports.%ExplicitCopy.ExplicitCopy.decl [concrete = constants.%ExplicitCopy.ExplicitCopy]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc14_10.2: ref %ExplicitCopy = value_as_ref %c.ref
// CHECK:STDOUT:   %addr.loc14_10.1: %ptr.12a = addr_of %.loc14_10.2
// CHECK:STDOUT:   %.loc14_10.3: %ptr.613 = as_compatible %addr.loc14_10.1
// CHECK:STDOUT:   %.loc14_10.4: %ptr.613 = converted %addr.loc14_10.1, %.loc14_10.3
// CHECK:STDOUT:   %addr.loc14_10.2: %ptr.12a = addr_of %.loc12_48.1
// CHECK:STDOUT:   %ExplicitCopy__carbon_thunk.call: init %empty_tuple.type = call imports.%ExplicitCopy__carbon_thunk.decl(%.loc14_10.4, %addr.loc14_10.2)
// CHECK:STDOUT:   %.loc14_10.5: init %ExplicitCopy to %.loc12_48.1 = mark_in_place_init %ExplicitCopy__carbon_thunk.call
// CHECK:STDOUT:   return %.loc14_10.5 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- copy_generically.carbon = $copy_generically
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Copy.type.b77: type = facet_type <@Copy.1> [concrete]
// CHECK:STDOUT:   %Copy.type.705: type = fn_type @Copy.loc6 [concrete]
// CHECK:STDOUT:   %Copy: %Copy.type.705 = struct_value () [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.656: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.d16: %ptr.as.Copy.impl.Op.type.656 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copyable: type = class_type @Copyable [concrete]
// CHECK:STDOUT:   %Copyable.Op.type: type = fn_type @Copyable.Op [concrete]
// CHECK:STDOUT:   %Copyable.Op: %Copyable.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.0ca: <witness> = custom_witness (%Copyable.Op), @Copy.1 [concrete]
// CHECK:STDOUT:   %Copy.facet.643: %Copy.type.b77 = facet_value %Copyable, (%custom_witness.0ca) [concrete]
// CHECK:STDOUT:   %Copy.specific_fn: <specific function> = specific_function %Copy, @Copy.loc6(%Copy.facet.643) [concrete]
// CHECK:STDOUT:   %Wrap.822: type = class_type @Wrap, @Wrap(%Copy.facet.643) [concrete]
// CHECK:STDOUT:   %ptr.364: type = ptr_type %Wrap.822 [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.bc4: <witness> = impl_witness imports.%Copy.impl_witness_table.661, @ptr.as.Copy.impl(%Wrap.822) [concrete]
// CHECK:STDOUT:   %Copy.facet.b70: %Copy.type.b77 = facet_value %ptr.364, (%Copy.impl_witness.bc4) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.1a2: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b70) [concrete]
// CHECK:STDOUT:   %.a30: type = fn_type_with_self_type %Copy.WithSelf.Op.type.1a2, %Copy.facet.b70 [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.46f: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%Wrap.822) [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.bad: %ptr.as.Copy.impl.Op.type.46f = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %ptr.as.Copy.impl.Op.bad, @ptr.as.Copy.impl.Op(%Wrap.822) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e21: @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op.type (%ptr.as.Copy.impl.Op.type.656) = import_ref Core//prelude/parts/copy, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op (constants.%ptr.as.Copy.impl.Op.d16)]
// CHECK:STDOUT:   %Copy.impl_witness_table.661 = impl_witness_table (%Core.import_ref.e21), @ptr.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DoCopy(%c.param: %Copyable) -> out %return.param: %Copyable {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Copy.ref: %Copy.type.705 = name_ref Copy, file.%Copy.decl [concrete = constants.%Copy]
// CHECK:STDOUT:   %c.ref: %Copyable = name_ref c, %c
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Copy.facet.loc12_16.1: %Copy.type.b77 = facet_value constants.%Copyable, (constants.%custom_witness.0ca) [concrete = constants.%Copy.facet.643]
// CHECK:STDOUT:   %.loc12_16.1: %Copy.type.b77 = converted constants.%Copyable, %Copy.facet.loc12_16.1 [concrete = constants.%Copy.facet.643]
// CHECK:STDOUT:   %Copy.facet.loc12_16.2: %Copy.type.b77 = facet_value constants.%Copyable, (constants.%custom_witness.0ca) [concrete = constants.%Copy.facet.643]
// CHECK:STDOUT:   %.loc12_16.2: %Copy.type.b77 = converted constants.%Copyable, %Copy.facet.loc12_16.2 [concrete = constants.%Copy.facet.643]
// CHECK:STDOUT:   %Copy.specific_fn: <specific function> = specific_function %Copy.ref, @Copy.loc6(constants.%Copy.facet.643) [concrete = constants.%Copy.specific_fn]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Copy.call: init %Copyable to %.loc10_34.1 = call %Copy.specific_fn(%c.ref)
// CHECK:STDOUT:   return %Copy.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @EqualWitnesses(%p.param: %ptr.364) -> out %return.param: %ptr.364 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %ptr.364 = name_ref p, %p
// CHECK:STDOUT:   %impl.elem0: %.a30 = impl_witness_access constants.%Copy.impl_witness.bc4, element0 [concrete = constants.%ptr.as.Copy.impl.Op.bad]
// CHECK:STDOUT:   %bound_method.loc20_10.1: <bound method> = bound_method %p.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.Copy.impl.Op(constants.%Wrap.822) [concrete = constants.%ptr.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc20_10.2: <bound method> = bound_method %p.ref, %specific_fn
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.call: init %ptr.364 = call %bound_method.loc20_10.2(%p.ref)
// CHECK:STDOUT:   return %ptr.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
