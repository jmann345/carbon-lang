// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/partial/init_generic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/partial/init_generic.carbon

// --- fail_complete_type_parameter.carbon

library "[[@TEST_NAME]]";

interface Maker {
  fn Make() -> partial Self;
}

base class Adapter(T: Core.Destroy) {
  adapt T;
}

class Holder(T: Maker & Core.Destroy) {
  var t: T;
}

// Only a specific tells whether `T` has a vtable pointer.
fn AsReturn[T: Maker & Core.Destroy](unused p: T*) -> T {
  // CHECK:STDERR:        ╭─┤ fail_complete_type_parameter.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   return T.(Maker.Make)();
  // CHECK:STDERR:        ·   ━━━┳━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·      ┗━━┫ error: cannot implicitly convert expression of type `partial T` to `T`
  // CHECK:STDERR:        ·         ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return T.(Maker.Make)();
}

fn AsField[T: Maker & Core.Destroy](unused p: T*) -> Holder(T) {
  // CHECK:STDERR:        ╭─┤ fail_complete_type_parameter.carbon:[[@LINE+8]]:10
  // CHECK:STDERR: ->     │   return {.t = T.(Maker.Make)()};
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot implicitly convert expression of type `partial T` to
  // CHECK:STDERR:        ·             ┃        `T`
  // CHECK:STDERR:        ·             ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return {.t = T.(Maker.Make)()};
}

fn UnsafeAs[T: Maker & Core.Destroy](unused p: T*) -> T {
  // CHECK:STDERR:        ╭─┤ fail_complete_type_parameter.carbon:[[@LINE+8]]:10
  // CHECK:STDERR: ->     │   return T.(Maker.Make)() unsafe as T;
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot convert expression of type `partial T` to `T` with
  // CHECK:STDERR:        ·             ┃        `unsafe as`
  // CHECK:STDERR:        ·             ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return T.(Maker.Make)() unsafe as T;
}

fn AsAdapter[T: Maker & Core.Destroy](unused p: T*) -> Adapter(T) {
  // CHECK:STDERR:        ╭─┤ fail_complete_type_parameter.carbon:[[@LINE+17]]:10
  // CHECK:STDERR: ->     │   return T.(Maker.Make)() as (partial Adapter(T));
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot convert expression of type `partial T` to
  // CHECK:STDERR:        ·             ┃        `partial Adapter(T as Core.Destroy)` with `as`
  // CHECK:STDERR:        ·             ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_complete_type_parameter.carbon:[[@LINE+9]]:3
  // CHECK:STDERR: ->     │   return T.(Maker.Make)() as (partial Adapter(T));
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·      ┃        `partial Adapter(T as Core.Destroy)` to
  // CHECK:STDERR:        ·      ┃        `Adapter(T as Core.Destroy)`
  // CHECK:STDERR:        ·      ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return T.(Maker.Make)() as (partial Adapter(T));
}

fn ExplicitAsAdapter[T: Maker & Core.Destroy](unused p: T*) -> Adapter(T) {
  // CHECK:STDERR:        ╭─┤ fail_complete_type_parameter.carbon:[[@LINE+8]]:10
  // CHECK:STDERR: ->     │   return T.(Maker.Make)() as Adapter(T);
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot convert expression of type `partial T` to
  // CHECK:STDERR:        ·             ┃        `Adapter(T as Core.Destroy)` with `as`
  // CHECK:STDERR:        ·             ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return T.(Maker.Make)() as Adapter(T);
}

// --- template.carbon

library "[[@TEST_NAME]]";

base class Base {
  virtual fn F(unused self) {}
  fn Make() -> partial Self { return {}; }
}
class Final {
  adapt Base;
}

fn MakePartial[template T: type](unused p: T*) -> partial T {
  return Base.Make() as (partial T);
}

// A template can form `partial` types of final classes. They convert like those
// of other classes.
fn Complete(p: Final*) {
  //@dump-sem-ir-begin
  var unused object: Final = MakePartial(p);
  //@dump-sem-ir-end
}

// --- destroy_type_parameter.carbon

library "[[@TEST_NAME]]";

// Only a specific tells how the object is destroyed.
fn Local(generic T: Core.Destroy, unused p: (partial T)*) {
  var unused object: partial T;
}

class Holder(T: Core.Destroy) {
  var object: partial T;
}

fn LocalHolder[T: Core.Destroy](unused p: Holder(T)*) {
  var unused holder: Holder(T);
}

// CHECK:STDOUT: --- template.carbon = $template
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %Final: type = class_type @Final [concrete]
// CHECK:STDOUT:   %MakePartial.type: type = fn_type @MakePartial [concrete]
// CHECK:STDOUT:   %MakePartial: %MakePartial.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.3a3: type = ptr_type %Final [concrete]
// CHECK:STDOUT:   %pattern_type.712: type = pattern_type %Final [concrete]
// CHECK:STDOUT:   %object.patt: %pattern_type.712 = ref_binding_pattern object [concrete]
// CHECK:STDOUT:   %object.var_patt: %pattern_type.712 = var_pattern %object.patt [concrete]
// CHECK:STDOUT:   %.2401: type = partial_type %Final [concrete]
// CHECK:STDOUT:   %MakePartial.specific_fn: <specific function> = specific_function %MakePartial, @MakePartial(%Final) [concrete]
// CHECK:STDOUT:   %Base.vtable_ptr: ref %ptr.454 = vtable_ptr @Base.vtable [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Base.vtable {
// CHECK:STDOUT:   invalid
// CHECK:STDOUT:   @Base.%Base.F.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Complete(%p.param: %ptr.3a3) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %object.var: ref %Final = var_storage %object.var_patt
// CHECK:STDOUT:   %MakePartial.ref: %MakePartial.type = name_ref MakePartial, file.%MakePartial.decl [concrete = constants.%MakePartial]
// CHECK:STDOUT:   %p.ref: %ptr.3a3 = name_ref p, %p
// CHECK:STDOUT:   %MakePartial.specific_fn: <specific function> = specific_function %MakePartial.ref, @MakePartial(constants.%Final) [concrete = constants.%MakePartial.specific_fn]
// CHECK:STDOUT:   %.loc20_3.1: ref %Final = splice_block %object.var {}
// CHECK:STDOUT:   %MakePartial.call: init %.2401 to %.loc20_3.1 = call %MakePartial.specific_fn(%p.ref)
// CHECK:STDOUT:   %.loc20_43.1: ref %Base = as_compatible %.loc20_3.1
// CHECK:STDOUT:   %Base.vtable_ptr: ref %ptr.454 = vtable_ptr @Base.vtable [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc20_43.2: ref %ptr.454 = class_element_access %.loc20_43.1, element0
// CHECK:STDOUT:   %.loc20_43.3: init %ptr.454 to %.loc20_43.2 = in_place_init %Base.vtable_ptr [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc20_43.4: init %Final = update_init %MakePartial.call, %.loc20_43.3
// CHECK:STDOUT:   %.loc20_3.2: init %Final = converted %MakePartial.call, %.loc20_43.4
// CHECK:STDOUT:   assign %object.var, %.loc20_3.2
// CHECK:STDOUT:   %Final.ref.loc20: type = name_ref Final, file.%Final.decl [concrete = constants.%Final]
// CHECK:STDOUT:   %object: ref %Final = wrapper_binding object, %object.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %object.patt: %pattern_type.712 = ref_binding_pattern object [concrete = constants.%object.patt]
// CHECK:STDOUT:     %object.var_patt: %pattern_type.712 = var_pattern %object.patt [concrete = constants.%object.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_3.1(%self.param: ref %Base) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc20_3.1(%self.param: ref %Base) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_3.2(%self.param: ref %Final) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc20_3.2(%self.param: ref %Final) = "no_op";
// CHECK:STDOUT:
