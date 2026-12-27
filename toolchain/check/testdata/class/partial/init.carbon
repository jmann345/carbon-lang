// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/partial/init.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/partial/init.carbon

// --- base.carbon

library "[[@TEST_NAME]]";

base class Base {
  fn Make() -> partial Self {
    return {};
  }
}

class Derived {
  extend base: Base;
  fn Make() -> Self {
    //@dump-sem-ir-begin
    return {.base = Base.Make()};
    //@dump-sem-ir-end
  }
}

// --- complete.carbon

library "[[@TEST_NAME]]";

base class Base {
  virtual fn F(unused self) {}
  fn Make() -> partial Self { return {}; }
}
class Adapter {
  adapt Base;
}
class Holder {
  var b: Base;
}

fn TakeValue(b: Base);

// Each complete object gets its vtable pointer, wherever its storage is.
fn Complete() {
  //@dump-sem-ir-begin
  var unused field: Holder = {.b = Base.Make()};
  var unused adapter: Adapter = Base.Make() as Adapter;
  TakeValue(Base.Make());
  //@dump-sem-ir-end
  var unused element: (Base, {}) = (Base.Make(), {});
  let unused value: Base = Base.Make();
  var unused constant: const Base = Base.Make();
}

// --- complete_adapter.carbon

library "[[@TEST_NAME]]";

base class Base {
  virtual fn F(unused self) {}
  fn Make() -> partial Self { return {}; }
}
base class Adapter {
  adapt Base;
  fn Make() -> partial Self { return Base.Make() as (partial Self); }
}
base class AdapterOfAdapter {
  adapt Adapter;
  fn Make() -> partial Self { return Base.Make() as (partial Self); }
}
base class AdapterOfPartial {
  adapt partial Base;
  fn Make() -> partial Self { return Base.Make() as (partial Self); }
}
base class AdapterOfTuple(T: type) {
  adapt (T*, Base);
}
fn MaybeUnformed(T: type) -> type = "maybe_unformed.make_type";
base class AdapterOfUnformed(T: Core.Destroy) {
  adapt MaybeUnformed(T);
}
interface MakeUnformed { fn Make() -> MaybeUnformed(Self); }

// The vtable pointer is that of the class at the end of the chain of adapters.
fn Complete() {
  //@dump-sem-ir-begin
  var unused adapter: Adapter = Adapter.Make();
  var unused with_as: Adapter = Adapter.Make() as Adapter;
  var unused twice: AdapterOfAdapter = AdapterOfAdapter.Make();
  //@dump-sem-ir-end
}

// The object of an adapter of a `partial` class stays partial, until it is
// converted to the class.
fn StayPartial() {
  //@dump-sem-ir-begin
  var unused adapter: AdapterOfPartial = AdapterOfPartial.Make();
  var unused complete: Base = AdapterOfPartial.Make() as Base;
  //@dump-sem-ir-end
}

fn MakeTuple[T: type](p: T*) -> (T*, Base) {
  return (p, Base.Make());
}

// Whatever `T` is, a tuple has no vtable pointer, and its elements are complete.
fn CompleteTuple[T: type](p: T*) -> AdapterOfTuple(T) {
  return MakeTuple(p) as (partial AdapterOfTuple(T));
}

// The object need not be formed, so nothing completes it, whatever `T` is.
fn CompleteUnformed[T: MakeUnformed & Core.Destroy](unused p: T*)
    -> AdapterOfUnformed(T) {
  return T.(MakeUnformed.Make)() as (partial AdapterOfUnformed(T));
}

// --- adapter_as_base_class.carbon

library "[[@TEST_NAME]]";

base class Base {
  virtual fn F(unused self) {}
  fn Make() -> partial Self { return {}; }
}
base class Adapter {
  adapt Base;
  fn Make() -> partial Self { return Base.Make() as (partial Self); }
}
abstract class AbstractAdapter {
  adapt Base;
  fn Make() -> partial Self { return Base.Make() as (partial Self); }
}

base class OnBase {
  extend base: Base;
  // The object in `.base` gets the vtable pointer when that of `OnBase` is
  // complete.
  //@dump-sem-ir-begin
  fn MakeOnBase() -> partial Self { return {.base = Base.Make()}; }
  //@dump-sem-ir-end
}

base class OnAdapter {
  extend base: Adapter;
  // No other class stores the vtable pointer of `Base`, so it is stored here,
  // even in a `partial` object.
  //@dump-sem-ir-begin
  fn MakeOnAdapter() -> partial Self { return {.base = Adapter.Make()}; }
  //@dump-sem-ir-end
}

base class OnAbstractAdapter {
  extend base: AbstractAdapter;
  //@dump-sem-ir-begin
  fn MakeOnAbstractAdapter() -> partial Self {
    return {.base = AbstractAdapter.Make()};
  }
  //@dump-sem-ir-end
}

// --- complete_known_class.carbon

library "[[@TEST_NAME]]";

base class Base(T: type) {
  virtual fn F(unused self) {}
  fn Make() -> partial Self { return {}; }
  // The class is known here, although `T` isn't.
  //@dump-sem-ir-begin
  fn MakeComplete() -> Self { return Make(); }
  //@dump-sem-ir-end
}

fn InTemplate[template T: type](unused p: T*) -> T { return T.Make(); }

fn Call(p: Base({})*) {
  var unused a: Base({}) = Base({}).MakeComplete();
  var unused b: Base({}) = InTemplate(p);
}

// --- fail_complete_unknown_class.carbon

library "[[@TEST_NAME]]";

interface Maker {
  fn Make() -> Self;
}

base class Adapter(T: Core.Destroy) {
  adapt T;
}

class Holder(T: Core.Destroy) {
  var a: Adapter(T);
}

// Only a specific tells whether `T` has a vtable pointer.
fn Implicit[T: Maker & Core.Destroy](unused p: T*) -> Adapter(T) {
  // CHECK:STDERR:        ╭─┤ fail_complete_unknown_class.carbon:[[@LINE+9]]:3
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

fn ExplicitAs[T: Maker & Core.Destroy](unused p: T*) -> Adapter(T) {
  // CHECK:STDERR:        ╭─┤ fail_complete_unknown_class.carbon:[[@LINE+9]]:10
  // CHECK:STDERR: ->     │   return (T.(Maker.Make)() as (partial Adapter(T))) as Adapter(T);
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot convert expression of type
  // CHECK:STDERR:        ·             ┃        `partial Adapter(T as Core.Destroy)` to
  // CHECK:STDERR:        ·             ┃        `Adapter(T as Core.Destroy)` with `as`
  // CHECK:STDERR:        ·             ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return (T.(Maker.Make)() as (partial Adapter(T))) as Adapter(T);
}

fn UnsafeAs[T: Maker & Core.Destroy](unused p: T*) -> Adapter(T) {
  // CHECK:STDERR:        ╭─┤ fail_complete_unknown_class.carbon:[[@LINE+9]]:10
  // CHECK:STDERR: ->     │   return (T.(Maker.Make)() as (partial Adapter(T))) unsafe as Adapter(T);
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot convert expression of type
  // CHECK:STDERR:        ·             ┃        `partial Adapter(T as Core.Destroy)` to
  // CHECK:STDERR:        ·             ┃        `Adapter(T as Core.Destroy)` with `unsafe as`
  // CHECK:STDERR:        ·             ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return (T.(Maker.Make)() as (partial Adapter(T))) unsafe as Adapter(T);
}

fn AsAdapted[T: Maker & Core.Destroy](unused p: T*) -> T {
  // CHECK:STDERR:        ╭─┤ fail_complete_unknown_class.carbon:[[@LINE+8]]:10
  // CHECK:STDERR: ->     │   return (T.(Maker.Make)() as (partial Adapter(T))) as T;
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot convert expression of type
  // CHECK:STDERR:        ·             ┃        `partial Adapter(T as Core.Destroy)` to `T` with `as`
  // CHECK:STDERR:        ·             ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return (T.(Maker.Make)() as (partial Adapter(T))) as T;
}

fn AsField[T: Maker & Core.Destroy](unused p: T*) -> Holder(T) {
  // CHECK:STDERR:        ╭─┤ fail_complete_unknown_class.carbon:[[@LINE+9]]:10
  // CHECK:STDERR: ->     │   return {.a = T.(Maker.Make)() as (partial Adapter(T))};
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·             ┃        `partial Adapter(T as Core.Destroy)` to
  // CHECK:STDERR:        ·             ┃        `Adapter(T as Core.Destroy)`
  // CHECK:STDERR:        ·             ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return {.a = T.(Maker.Make)() as (partial Adapter(T))};
}

// --- fail_todo_unknown_adapter_as_base_class.carbon

library "[[@TEST_NAME]]";

interface Maker {
  fn Make() -> Self;
}
base class Adapter(T: Core.Destroy) {
  adapt T;
}
abstract class AbstractAdapter(T: Core.Destroy) {
  adapt T;
}

base class OnAdapter(T: Maker & Core.Destroy) {
  extend base: Adapter(T);
  fn New() -> partial Self {
    // CHECK:STDERR:        ╭─┤ fail_todo_unknown_adapter_as_base_class.carbon:[[@LINE+9]]:12
    // CHECK:STDERR: ->     │     return {.base = T.(Maker.Make)() as (partial Adapter(T))};
    // CHECK:STDERR:        ·            ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // CHECK:STDERR:        ·            ┗━━┫ error: cannot implicitly convert expression of type
    // CHECK:STDERR:        ·               ┃        `partial Adapter(T as Core.Destroy)` to
    // CHECK:STDERR:        ·               ┃        `Adapter(T as Core.Destroy)`
    // CHECK:STDERR:        ·               ┃        [ConversionFailure]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    return {.base = T.(Maker.Make)() as (partial Adapter(T))};
  }
}

base class OnAbstractAdapter(T: Maker & Core.Destroy) {
  extend base: AbstractAdapter(T);
  fn New() -> partial Self {
    // CHECK:STDERR:        ╭─┤ fail_todo_unknown_adapter_as_base_class.carbon:[[@LINE+8]]:12
    // CHECK:STDERR: ->     │     return {.base = T.(Maker.Make)() as (partial AbstractAdapter(T))};
    // CHECK:STDERR:        ·            ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // CHECK:STDERR:        ·            ┗━━┫ error: semantics TODO:
    // CHECK:STDERR:        ·               ┃        ``abstract` adapter of an unknown type as base class`
    // CHECK:STDERR:        ·               ┃        [SemanticsTodo]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    return {.base = T.(Maker.Make)() as (partial AbstractAdapter(T))};
  }
}

// --- fail_complete_abstract.carbon

library "[[@TEST_NAME]]";

abstract class Abstract {
  virtual fn F(unused self) {}
  fn Make() -> partial Self { return {}; }
}

fn TakeValue(a: Abstract);

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_complete_abstract.carbon:[[@LINE+12]]:13
  // CHECK:STDERR:        │ fn TakeValue(a: Abstract);
  // CHECK:STDERR:        ·              ─────┬─────
  // CHECK:STDERR:        ·                   ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   TakeValue(Abstract.Make());
  // CHECK:STDERR:        ·             ┳━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·             ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·                ┃        `partial Self` to `Abstract`
  // CHECK:STDERR:        ·                ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  TakeValue(Abstract.Make());
}

// CHECK:STDOUT: --- base.carbon = $base
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %.edf: type = partial_type %Base [concrete]
// CHECK:STDOUT:   %Base.Make.type: type = fn_type @Base.Make [concrete]
// CHECK:STDOUT:   %Base.Make: %Base.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %struct_type.base.343: type = struct_type {.base: %.edf} [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Derived {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Derived
// CHECK:STDOUT:   .Base = <poisoned>
// CHECK:STDOUT:   .base = %.loc11
// CHECK:STDOUT:   .Make = %Derived.Make.decl
// CHECK:STDOUT:   extend %Base.ref
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Derived.Make() -> out %return.param: %Derived {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Base.ref: type = name_ref Base, file.%Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:   %Make.ref: %Base.Make.type = name_ref Make, @Base.%Base.Make.decl [concrete = constants.%Base.Make]
// CHECK:STDOUT:   %.loc14_32.1: ref %.edf = class_element_access %return.param, element0
// CHECK:STDOUT:   %Base.Make.call: init %.edf to %.loc14_32.1 = call %Make.ref()
// CHECK:STDOUT:   %.loc14_32.2: %struct_type.base.343 = struct_literal (%Base.Make.call)
// CHECK:STDOUT:   %.loc14_32.3: init %Base = as_compatible %Base.Make.call
// CHECK:STDOUT:   %.loc14_32.4: init %Derived to %return.param = class_init (%.loc14_32.3)
// CHECK:STDOUT:   %.loc14_33: init %Derived = converted %.loc14_32.2, %.loc14_32.4
// CHECK:STDOUT:   return %.loc14_33 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- complete.carbon = $complete
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %.edf: type = partial_type %Base [concrete]
// CHECK:STDOUT:   %Base.Make.type: type = fn_type @Base.Make [concrete]
// CHECK:STDOUT:   %Base.Make: %Base.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %struct_type.vptr: type = struct_type {.<vptr>: %ptr.454} [concrete]
// CHECK:STDOUT:   %Adapter: type = class_type @Adapter [concrete]
// CHECK:STDOUT:   %Holder: type = class_type @Holder [concrete]
// CHECK:STDOUT:   %struct_type.b.a78: type = struct_type {.b: %Base} [concrete]
// CHECK:STDOUT:   %TakeValue.type: type = fn_type @TakeValue [concrete]
// CHECK:STDOUT:   %TakeValue: %TakeValue.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.4e9: type = pattern_type %Holder [concrete]
// CHECK:STDOUT:   %field.patt: %pattern_type.4e9 = ref_binding_pattern field [concrete]
// CHECK:STDOUT:   %field.var_patt: %pattern_type.4e9 = var_pattern %field.patt [concrete]
// CHECK:STDOUT:   %struct_type.b.0ed: type = struct_type {.b: %.edf} [concrete]
// CHECK:STDOUT:   %Base.vtable_ptr: ref %ptr.454 = vtable_ptr @Base.vtable [concrete]
// CHECK:STDOUT:   %pattern_type.e90: type = pattern_type %Adapter [concrete]
// CHECK:STDOUT:   %adapter.patt: %pattern_type.e90 = ref_binding_pattern adapter [concrete]
// CHECK:STDOUT:   %adapter.var_patt: %pattern_type.e90 = var_pattern %adapter.patt [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Base.vtable {
// CHECK:STDOUT:   @Base.%Base.F.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Complete() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %field.var: ref %Holder = var_storage %field.var_patt
// CHECK:STDOUT:   %Base.ref.loc20: type = name_ref Base, file.%Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:   %Make.ref.loc20: %Base.Make.type = name_ref Make, @Base.%Base.Make.decl [concrete = constants.%Base.Make]
// CHECK:STDOUT:   %.loc20_47.1: ref %Base = class_element_access %field.var, element0
// CHECK:STDOUT:   %Base.Make.call.loc20: init %.edf to %.loc20_47.1 = call %Make.ref.loc20()
// CHECK:STDOUT:   %.loc20_47.2: %struct_type.b.0ed = struct_literal (%Base.Make.call.loc20)
// CHECK:STDOUT:   %Base.vtable_ptr.loc20: ref %ptr.454 = vtable_ptr @Base.vtable [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc20_46.1: ref %Base = as_compatible %.loc20_47.1
// CHECK:STDOUT:   %.loc20_46.2: ref %ptr.454 = class_element_access %.loc20_46.1, element0
// CHECK:STDOUT:   %.loc20_46.3: init %ptr.454 to %.loc20_46.2 = in_place_init %Base.vtable_ptr.loc20 [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc20_46.4: init %Base = update_init %Base.Make.call.loc20, %.loc20_46.3
// CHECK:STDOUT:   %.loc20_47.3: init %Base = converted %Base.Make.call.loc20, %.loc20_46.4
// CHECK:STDOUT:   %.loc20_47.4: init %Holder to %field.var = class_init (%.loc20_47.3)
// CHECK:STDOUT:   %.loc20_3: init %Holder = converted %.loc20_47.2, %.loc20_47.4
// CHECK:STDOUT:   assign %field.var, %.loc20_3
// CHECK:STDOUT:   %Holder.ref: type = name_ref Holder, file.%Holder.decl [concrete = constants.%Holder]
// CHECK:STDOUT:   %field: ref %Holder = wrapper_binding field, %field.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %field.patt: %pattern_type.4e9 = ref_binding_pattern field [concrete = constants.%field.patt]
// CHECK:STDOUT:     %field.var_patt: %pattern_type.4e9 = var_pattern %field.patt [concrete = constants.%field.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %adapter.var: ref %Adapter = var_storage %adapter.var_patt
// CHECK:STDOUT:   %Base.ref.loc21: type = name_ref Base, file.%Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:   %Make.ref.loc21: %Base.Make.type = name_ref Make, @Base.%Base.Make.decl [concrete = constants.%Base.Make]
// CHECK:STDOUT:   %.loc21_3: ref %Adapter = splice_block %adapter.var {}
// CHECK:STDOUT:   %Base.Make.call.loc21: init %.edf to %.loc21_3 = call %Make.ref.loc21()
// CHECK:STDOUT:   %Adapter.ref.loc21_48: type = name_ref Adapter, file.%Adapter.decl [concrete = constants.%Adapter]
// CHECK:STDOUT:   %Base.vtable_ptr.loc21: ref %ptr.454 = vtable_ptr @Base.vtable [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc21_43.1: ref %Base = as_compatible %.loc21_3
// CHECK:STDOUT:   %.loc21_43.2: ref %ptr.454 = class_element_access %.loc21_43.1, element0
// CHECK:STDOUT:   %.loc21_43.3: init %ptr.454 to %.loc21_43.2 = in_place_init %Base.vtable_ptr.loc21 [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc21_43.4: init %Base = update_init %Base.Make.call.loc21, %.loc21_43.3
// CHECK:STDOUT:   %.loc21_45.1: init %Adapter = as_compatible %.loc21_43.4
// CHECK:STDOUT:   %.loc21_45.2: init %Adapter = converted %Base.Make.call.loc21, %.loc21_45.1
// CHECK:STDOUT:   assign %adapter.var, %.loc21_45.2
// CHECK:STDOUT:   %Adapter.ref.loc21_23: type = name_ref Adapter, file.%Adapter.decl [concrete = constants.%Adapter]
// CHECK:STDOUT:   %adapter: ref %Adapter = wrapper_binding adapter, %adapter.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %adapter.patt: %pattern_type.e90 = ref_binding_pattern adapter [concrete = constants.%adapter.patt]
// CHECK:STDOUT:     %adapter.var_patt: %pattern_type.e90 = var_pattern %adapter.patt [concrete = constants.%adapter.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %TakeValue.ref: %TakeValue.type = name_ref TakeValue, file.%TakeValue.decl [concrete = constants.%TakeValue]
// CHECK:STDOUT:   %Base.ref.loc22: type = name_ref Base, file.%Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:   %Make.ref.loc22: %Base.Make.type = name_ref Make, @Base.%Base.Make.decl [concrete = constants.%Base.Make]
// CHECK:STDOUT:   %.loc22_23.1: ref %.edf = temporary_storage
// CHECK:STDOUT:   %Base.Make.call.loc22: init %.edf to %.loc22_23.1 = call %Make.ref.loc22()
// CHECK:STDOUT:   %Base.vtable_ptr.loc22: ref %ptr.454 = vtable_ptr @Base.vtable [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc22_23.2: ref %Base = as_compatible %.loc22_23.1
// CHECK:STDOUT:   %.loc22_23.3: ref %ptr.454 = class_element_access %.loc22_23.2, element0
// CHECK:STDOUT:   %.loc22_23.4: init %ptr.454 to %.loc22_23.3 = in_place_init %Base.vtable_ptr.loc22 [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc22_23.5: init %Base = update_init %Base.Make.call.loc22, %.loc22_23.4
// CHECK:STDOUT:   %.loc22_23.6: init %Base = converted %Base.Make.call.loc22, %.loc22_23.5
// CHECK:STDOUT:   %.loc22_23.7: ref %Base = temporary %.loc22_23.1, %.loc22_23.6
// CHECK:STDOUT:   %.loc22_23.8: %Base = acquire_value %.loc22_23.7
// CHECK:STDOUT:   %TakeValue.call: init %empty_tuple.type = call %TakeValue.ref(%.loc22_23.8)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_23.1(%self.param: ref %ptr.454) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_23.2(%self.param: ref %struct_type.vptr) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_23.3(%self.param: ref %Base) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21(%self.param: ref %Adapter) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_3.1(%self.param: ref %struct_type.b.a78) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_3.2(%self.param: ref %Holder) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- complete_adapter.carbon = $complete_adapter
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %pattern_type.912: type = pattern_type %Base [concrete]
// CHECK:STDOUT:   %.edf: type = partial_type %Base [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %struct_type.vptr: type = struct_type {.<vptr>: %ptr.454} [concrete]
// CHECK:STDOUT:   %Adapter: type = class_type @Adapter [concrete]
// CHECK:STDOUT:   %.4e9: type = partial_type %Adapter [concrete]
// CHECK:STDOUT:   %Adapter.Make.type: type = fn_type @Adapter.Make [concrete]
// CHECK:STDOUT:   %Adapter.Make: %Adapter.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %AdapterOfAdapter: type = class_type @AdapterOfAdapter [concrete]
// CHECK:STDOUT:   %.b00: type = partial_type %AdapterOfAdapter [concrete]
// CHECK:STDOUT:   %AdapterOfAdapter.Make.type: type = fn_type @AdapterOfAdapter.Make [concrete]
// CHECK:STDOUT:   %AdapterOfAdapter.Make: %AdapterOfAdapter.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %AdapterOfPartial: type = class_type @AdapterOfPartial [concrete]
// CHECK:STDOUT:   %.16e: type = partial_type %AdapterOfPartial [concrete]
// CHECK:STDOUT:   %AdapterOfPartial.Make.type: type = fn_type @AdapterOfPartial.Make [concrete]
// CHECK:STDOUT:   %AdapterOfPartial.Make: %AdapterOfPartial.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.e90: type = pattern_type %Adapter [concrete]
// CHECK:STDOUT:   %adapter.patt.efd: %pattern_type.e90 = ref_binding_pattern adapter [concrete]
// CHECK:STDOUT:   %adapter.var_patt.652: %pattern_type.e90 = var_pattern %adapter.patt.efd [concrete]
// CHECK:STDOUT:   %Base.vtable_ptr: ref %ptr.454 = vtable_ptr @Base.vtable [concrete]
// CHECK:STDOUT:   %with_as.patt: %pattern_type.e90 = ref_binding_pattern with_as [concrete]
// CHECK:STDOUT:   %with_as.var_patt: %pattern_type.e90 = var_pattern %with_as.patt [concrete]
// CHECK:STDOUT:   %pattern_type.5e3: type = pattern_type %AdapterOfAdapter [concrete]
// CHECK:STDOUT:   %twice.patt: %pattern_type.5e3 = ref_binding_pattern twice [concrete]
// CHECK:STDOUT:   %twice.var_patt: %pattern_type.5e3 = var_pattern %twice.patt [concrete]
// CHECK:STDOUT:   %pattern_type.188: type = pattern_type %AdapterOfPartial [concrete]
// CHECK:STDOUT:   %adapter.patt.427: %pattern_type.188 = ref_binding_pattern adapter [concrete]
// CHECK:STDOUT:   %adapter.var_patt.7f3: %pattern_type.188 = var_pattern %adapter.patt.427 [concrete]
// CHECK:STDOUT:   %complete.patt: %pattern_type.912 = ref_binding_pattern complete [concrete]
// CHECK:STDOUT:   %complete.var_patt: %pattern_type.912 = var_pattern %complete.patt [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Base.vtable {
// CHECK:STDOUT:   @Base.%Base.F.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Complete() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %adapter.var: ref %Adapter = var_storage %adapter.var_patt
// CHECK:STDOUT:   %Adapter.ref.loc32_33: type = name_ref Adapter, file.%Adapter.decl [concrete = constants.%Adapter]
// CHECK:STDOUT:   %Make.ref.loc32: %Adapter.Make.type = name_ref Make, @Adapter.%Adapter.Make.decl [concrete = constants.%Adapter.Make]
// CHECK:STDOUT:   %.loc32_3.1: ref %Adapter = splice_block %adapter.var {}
// CHECK:STDOUT:   %Adapter.Make.call.loc32: init %.4e9 to %.loc32_3.1 = call %Make.ref.loc32()
// CHECK:STDOUT:   %Base.vtable_ptr.loc32: ref %ptr.454 = vtable_ptr @Base.vtable [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc32_46.1: ref %Base = as_compatible %.loc32_3.1
// CHECK:STDOUT:   %.loc32_46.2: ref %ptr.454 = class_element_access %.loc32_46.1, element0
// CHECK:STDOUT:   %.loc32_46.3: init %ptr.454 to %.loc32_46.2 = in_place_init %Base.vtable_ptr.loc32 [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc32_46.4: init %Base = update_init %Adapter.Make.call.loc32, %.loc32_46.3
// CHECK:STDOUT:   %.loc32_3.2: init %Adapter = as_compatible %.loc32_46.4
// CHECK:STDOUT:   %.loc32_3.3: init %Adapter = converted %Adapter.Make.call.loc32, %.loc32_3.2
// CHECK:STDOUT:   assign %adapter.var, %.loc32_3.3
// CHECK:STDOUT:   %Adapter.ref.loc32_23: type = name_ref Adapter, file.%Adapter.decl [concrete = constants.%Adapter]
// CHECK:STDOUT:   %adapter: ref %Adapter = wrapper_binding adapter, %adapter.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %adapter.patt: %pattern_type.e90 = ref_binding_pattern adapter [concrete = constants.%adapter.patt.efd]
// CHECK:STDOUT:     %adapter.var_patt: %pattern_type.e90 = var_pattern %adapter.patt [concrete = constants.%adapter.var_patt.652]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %with_as.var: ref %Adapter = var_storage %with_as.var_patt
// CHECK:STDOUT:   %Adapter.ref.loc33_33: type = name_ref Adapter, file.%Adapter.decl [concrete = constants.%Adapter]
// CHECK:STDOUT:   %Make.ref.loc33: %Adapter.Make.type = name_ref Make, @Adapter.%Adapter.Make.decl [concrete = constants.%Adapter.Make]
// CHECK:STDOUT:   %.loc33_3: ref %Adapter = splice_block %with_as.var {}
// CHECK:STDOUT:   %Adapter.Make.call.loc33: init %.4e9 to %.loc33_3 = call %Make.ref.loc33()
// CHECK:STDOUT:   %Adapter.ref.loc33_51: type = name_ref Adapter, file.%Adapter.decl [concrete = constants.%Adapter]
// CHECK:STDOUT:   %Base.vtable_ptr.loc33: ref %ptr.454 = vtable_ptr @Base.vtable [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc33_46.1: ref %Base = as_compatible %.loc33_3
// CHECK:STDOUT:   %.loc33_46.2: ref %ptr.454 = class_element_access %.loc33_46.1, element0
// CHECK:STDOUT:   %.loc33_46.3: init %ptr.454 to %.loc33_46.2 = in_place_init %Base.vtable_ptr.loc33 [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc33_46.4: init %Base = update_init %Adapter.Make.call.loc33, %.loc33_46.3
// CHECK:STDOUT:   %.loc33_48.1: init %Adapter = as_compatible %.loc33_46.4
// CHECK:STDOUT:   %.loc33_48.2: init %Adapter = converted %Adapter.Make.call.loc33, %.loc33_48.1
// CHECK:STDOUT:   assign %with_as.var, %.loc33_48.2
// CHECK:STDOUT:   %Adapter.ref.loc33_23: type = name_ref Adapter, file.%Adapter.decl [concrete = constants.%Adapter]
// CHECK:STDOUT:   %with_as: ref %Adapter = wrapper_binding with_as, %with_as.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %with_as.patt: %pattern_type.e90 = ref_binding_pattern with_as [concrete = constants.%with_as.patt]
// CHECK:STDOUT:     %with_as.var_patt: %pattern_type.e90 = var_pattern %with_as.patt [concrete = constants.%with_as.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %twice.var: ref %AdapterOfAdapter = var_storage %twice.var_patt
// CHECK:STDOUT:   %AdapterOfAdapter.ref.loc34_40: type = name_ref AdapterOfAdapter, file.%AdapterOfAdapter.decl [concrete = constants.%AdapterOfAdapter]
// CHECK:STDOUT:   %Make.ref.loc34: %AdapterOfAdapter.Make.type = name_ref Make, @AdapterOfAdapter.%AdapterOfAdapter.Make.decl [concrete = constants.%AdapterOfAdapter.Make]
// CHECK:STDOUT:   %.loc34_3.1: ref %AdapterOfAdapter = splice_block %twice.var {}
// CHECK:STDOUT:   %AdapterOfAdapter.Make.call: init %.b00 to %.loc34_3.1 = call %Make.ref.loc34()
// CHECK:STDOUT:   %Base.vtable_ptr.loc34: ref %ptr.454 = vtable_ptr @Base.vtable [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc34_62.1: ref %Base = as_compatible %.loc34_3.1
// CHECK:STDOUT:   %.loc34_62.2: ref %ptr.454 = class_element_access %.loc34_62.1, element0
// CHECK:STDOUT:   %.loc34_62.3: init %ptr.454 to %.loc34_62.2 = in_place_init %Base.vtable_ptr.loc34 [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc34_62.4: init %Base = update_init %AdapterOfAdapter.Make.call, %.loc34_62.3
// CHECK:STDOUT:   %.loc34_3.2: init %AdapterOfAdapter = as_compatible %.loc34_62.4
// CHECK:STDOUT:   %.loc34_3.3: init %AdapterOfAdapter = converted %AdapterOfAdapter.Make.call, %.loc34_3.2
// CHECK:STDOUT:   assign %twice.var, %.loc34_3.3
// CHECK:STDOUT:   %AdapterOfAdapter.ref.loc34_21: type = name_ref AdapterOfAdapter, file.%AdapterOfAdapter.decl [concrete = constants.%AdapterOfAdapter]
// CHECK:STDOUT:   %twice: ref %AdapterOfAdapter = wrapper_binding twice, %twice.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %twice.patt: %pattern_type.5e3 = ref_binding_pattern twice [concrete = constants.%twice.patt]
// CHECK:STDOUT:     %twice.var_patt: %pattern_type.5e3 = var_pattern %twice.patt [concrete = constants.%twice.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34_3.1(%self.param: ref %ptr.454) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34_3.2(%self.param: ref %struct_type.vptr) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34_3.3(%self.param: ref %Base) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34_3.4(%self.param: ref %Adapter) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34_3.5(%self.param: ref %AdapterOfAdapter) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @StayPartial() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %adapter.var: ref %AdapterOfPartial = var_storage %adapter.var_patt
// CHECK:STDOUT:   %AdapterOfPartial.ref.loc42_42: type = name_ref AdapterOfPartial, file.%AdapterOfPartial.decl [concrete = constants.%AdapterOfPartial]
// CHECK:STDOUT:   %Make.ref.loc42: %AdapterOfPartial.Make.type = name_ref Make, @AdapterOfPartial.%AdapterOfPartial.Make.decl [concrete = constants.%AdapterOfPartial.Make]
// CHECK:STDOUT:   %.loc42_3.1: ref %AdapterOfPartial = splice_block %adapter.var {}
// CHECK:STDOUT:   %AdapterOfPartial.Make.call.loc42: init %.16e to %.loc42_3.1 = call %Make.ref.loc42()
// CHECK:STDOUT:   %.loc42_3.2: init %AdapterOfPartial = as_compatible %AdapterOfPartial.Make.call.loc42
// CHECK:STDOUT:   %.loc42_3.3: init %AdapterOfPartial = converted %AdapterOfPartial.Make.call.loc42, %.loc42_3.2
// CHECK:STDOUT:   assign %adapter.var, %.loc42_3.3
// CHECK:STDOUT:   %AdapterOfPartial.ref.loc42_23: type = name_ref AdapterOfPartial, file.%AdapterOfPartial.decl [concrete = constants.%AdapterOfPartial]
// CHECK:STDOUT:   %adapter: ref %AdapterOfPartial = wrapper_binding adapter, %adapter.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %adapter.patt: %pattern_type.188 = ref_binding_pattern adapter [concrete = constants.%adapter.patt.427]
// CHECK:STDOUT:     %adapter.var_patt: %pattern_type.188 = var_pattern %adapter.patt [concrete = constants.%adapter.var_patt.7f3]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete.var: ref %Base = var_storage %complete.var_patt
// CHECK:STDOUT:   %AdapterOfPartial.ref.loc43: type = name_ref AdapterOfPartial, file.%AdapterOfPartial.decl [concrete = constants.%AdapterOfPartial]
// CHECK:STDOUT:   %Make.ref.loc43: %AdapterOfPartial.Make.type = name_ref Make, @AdapterOfPartial.%AdapterOfPartial.Make.decl [concrete = constants.%AdapterOfPartial.Make]
// CHECK:STDOUT:   %.loc43_3: ref %Base = splice_block %complete.var {}
// CHECK:STDOUT:   %AdapterOfPartial.Make.call.loc43: init %.16e to %.loc43_3 = call %Make.ref.loc43()
// CHECK:STDOUT:   %Base.ref.loc43_58: type = name_ref Base, file.%Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:   %Base.vtable_ptr: ref %ptr.454 = vtable_ptr @Base.vtable [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc43_53.1: ref %Base = as_compatible %.loc43_3
// CHECK:STDOUT:   %.loc43_53.2: ref %ptr.454 = class_element_access %.loc43_53.1, element0
// CHECK:STDOUT:   %.loc43_53.3: init %ptr.454 to %.loc43_53.2 = in_place_init %Base.vtable_ptr [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc43_53.4: init %Base = update_init %AdapterOfPartial.Make.call.loc43, %.loc43_53.3
// CHECK:STDOUT:   %.loc43_55: init %Base = converted %AdapterOfPartial.Make.call.loc43, %.loc43_53.4
// CHECK:STDOUT:   assign %complete.var, %.loc43_55
// CHECK:STDOUT:   %Base.ref.loc43_24: type = name_ref Base, file.%Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:   %complete: ref %Base = wrapper_binding complete, %complete.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %complete.patt: %pattern_type.912 = ref_binding_pattern complete [concrete = constants.%complete.patt]
// CHECK:STDOUT:     %complete.var_patt: %pattern_type.912 = var_pattern %complete.patt [concrete = constants.%complete.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc42_3.1(%self.param: ref %.edf) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc42_3.2(%self.param: ref %AdapterOfPartial) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- adapter_as_base_class.carbon = $adapter_as_base_class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %Base.F.type: type = fn_type @Base.F [concrete]
// CHECK:STDOUT:   %Base.F: %Base.F.type = struct_value () [concrete]
// CHECK:STDOUT:   %.edf: type = partial_type %Base [concrete]
// CHECK:STDOUT:   %Base.Make.type: type = fn_type @Base.Make [concrete]
// CHECK:STDOUT:   %Base.Make: %Base.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %Adapter: type = class_type @Adapter [concrete]
// CHECK:STDOUT:   %.4e9: type = partial_type %Adapter [concrete]
// CHECK:STDOUT:   %Adapter.Make.type: type = fn_type @Adapter.Make [concrete]
// CHECK:STDOUT:   %Adapter.Make: %Adapter.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %AbstractAdapter: type = class_type @AbstractAdapter [concrete]
// CHECK:STDOUT:   %.302: type = partial_type %AbstractAdapter [concrete]
// CHECK:STDOUT:   %AbstractAdapter.Make.type: type = fn_type @AbstractAdapter.Make [concrete]
// CHECK:STDOUT:   %AbstractAdapter.Make: %AbstractAdapter.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %OnBase: type = class_type @OnBase [concrete]
// CHECK:STDOUT:   %.ed7: type = partial_type %OnBase [concrete]
// CHECK:STDOUT:   %.7b2: Core.Form = init_form %.ed7 [concrete]
// CHECK:STDOUT:   %pattern_type.d69: type = pattern_type %.ed7 [concrete]
// CHECK:STDOUT:   %return.param_patt.a48: %pattern_type.d69 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.fc9: %pattern_type.d69 = return_slot_pattern %return.param_patt.a48, %.ed7 [concrete]
// CHECK:STDOUT:   %OnBase.MakeOnBase.type: type = fn_type @OnBase.MakeOnBase [concrete]
// CHECK:STDOUT:   %OnBase.MakeOnBase: %OnBase.MakeOnBase.type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.base.343: type = struct_type {.base: %.edf} [concrete]
// CHECK:STDOUT:   %OnAdapter: type = class_type @OnAdapter [concrete]
// CHECK:STDOUT:   %.70c: type = partial_type %OnAdapter [concrete]
// CHECK:STDOUT:   %.7f3: Core.Form = init_form %.70c [concrete]
// CHECK:STDOUT:   %pattern_type.8f5: type = pattern_type %.70c [concrete]
// CHECK:STDOUT:   %return.param_patt.fd2: %pattern_type.8f5 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.eda: %pattern_type.8f5 = return_slot_pattern %return.param_patt.fd2, %.70c [concrete]
// CHECK:STDOUT:   %OnAdapter.MakeOnAdapter.type: type = fn_type @OnAdapter.MakeOnAdapter [concrete]
// CHECK:STDOUT:   %OnAdapter.MakeOnAdapter: %OnAdapter.MakeOnAdapter.type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.base.978: type = struct_type {.base: %.4e9} [concrete]
// CHECK:STDOUT:   %Base.vtable_ptr: ref %ptr.454 = vtable_ptr @Base.vtable [concrete]
// CHECK:STDOUT:   %OnAbstractAdapter: type = class_type @OnAbstractAdapter [concrete]
// CHECK:STDOUT:   %.519: type = partial_type %OnAbstractAdapter [concrete]
// CHECK:STDOUT:   %.ae3: Core.Form = init_form %.519 [concrete]
// CHECK:STDOUT:   %pattern_type.96e: type = pattern_type %.519 [concrete]
// CHECK:STDOUT:   %return.param_patt.bfb: %pattern_type.96e = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.a1d: %pattern_type.96e = return_slot_pattern %return.param_patt.bfb, %.519 [concrete]
// CHECK:STDOUT:   %OnAbstractAdapter.MakeOnAbstractAdapter.type: type = fn_type @OnAbstractAdapter.MakeOnAbstractAdapter [concrete]
// CHECK:STDOUT:   %OnAbstractAdapter.MakeOnAbstractAdapter: %OnAbstractAdapter.MakeOnAbstractAdapter.type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.base.54c: type = struct_type {.base: %.302} [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @OnBase {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %OnBase.MakeOnBase.decl: %OnBase.MakeOnBase.type = fn_decl @OnBase.MakeOnBase [concrete = constants.%OnBase.MakeOnBase] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d69 = out_param_pattern [concrete = constants.%return.param_patt.a48]
// CHECK:STDOUT:     %return.patt: %pattern_type.d69 = return_slot_pattern %return.param_patt, %.loc22_22.1 [concrete = constants.%return.patt.fc9]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, constants.%OnBase [concrete = constants.%OnBase]
// CHECK:STDOUT:     %.loc22_22.1: type = partial_type %Self.ref [concrete = constants.%.ed7]
// CHECK:STDOUT:     %.loc22_22.2: Core.Form = init_form %.loc22_22.1 [concrete = constants.%.7b2]
// CHECK:STDOUT:     %return.param: ref %.ed7 = out_param call_param0
// CHECK:STDOUT:     %return: ref %.ed7 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:   vtable_decl = %vtable_decl
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%OnBase
// CHECK:STDOUT:   .Base = <poisoned>
// CHECK:STDOUT:   .base = %.loc18
// CHECK:STDOUT:   .MakeOnBase = %OnBase.MakeOnBase.decl
// CHECK:STDOUT:   extend %Base.ref
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @OnAdapter {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %OnAdapter.MakeOnAdapter.decl: %OnAdapter.MakeOnAdapter.type = fn_decl @OnAdapter.MakeOnAdapter [concrete = constants.%OnAdapter.MakeOnAdapter] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.8f5 = out_param_pattern [concrete = constants.%return.param_patt.fd2]
// CHECK:STDOUT:     %return.patt: %pattern_type.8f5 = return_slot_pattern %return.param_patt, %.loc31_25.1 [concrete = constants.%return.patt.eda]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, constants.%OnAdapter [concrete = constants.%OnAdapter]
// CHECK:STDOUT:     %.loc31_25.1: type = partial_type %Self.ref [concrete = constants.%.70c]
// CHECK:STDOUT:     %.loc31_25.2: Core.Form = init_form %.loc31_25.1 [concrete = constants.%.7f3]
// CHECK:STDOUT:     %return.param: ref %.70c = out_param call_param0
// CHECK:STDOUT:     %return: ref %.70c = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%OnAdapter
// CHECK:STDOUT:   .Adapter = <poisoned>
// CHECK:STDOUT:   .base = %.loc27
// CHECK:STDOUT:   .MakeOnAdapter = %OnAdapter.MakeOnAdapter.decl
// CHECK:STDOUT:   extend %Adapter.ref
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @OnAbstractAdapter {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %OnAbstractAdapter.MakeOnAbstractAdapter.decl: %OnAbstractAdapter.MakeOnAbstractAdapter.type = fn_decl @OnAbstractAdapter.MakeOnAbstractAdapter [concrete = constants.%OnAbstractAdapter.MakeOnAbstractAdapter] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.96e = out_param_pattern [concrete = constants.%return.param_patt.bfb]
// CHECK:STDOUT:     %return.patt: %pattern_type.96e = return_slot_pattern %return.param_patt, %.loc38_33.1 [concrete = constants.%return.patt.a1d]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, constants.%OnAbstractAdapter [concrete = constants.%OnAbstractAdapter]
// CHECK:STDOUT:     %.loc38_33.1: type = partial_type %Self.ref [concrete = constants.%.519]
// CHECK:STDOUT:     %.loc38_33.2: Core.Form = init_form %.loc38_33.1 [concrete = constants.%.ae3]
// CHECK:STDOUT:     %return.param: ref %.519 = out_param call_param0
// CHECK:STDOUT:     %return: ref %.519 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%OnAbstractAdapter
// CHECK:STDOUT:   .AbstractAdapter = <poisoned>
// CHECK:STDOUT:   .base = %.loc36
// CHECK:STDOUT:   .MakeOnAbstractAdapter = %OnAbstractAdapter.MakeOnAbstractAdapter.decl
// CHECK:STDOUT:   extend %AbstractAdapter.ref
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Base.vtable {
// CHECK:STDOUT:   @Base.%Base.F.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @OnBase.vtable {
// CHECK:STDOUT:   constants.%Base.F
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @OnBase.MakeOnBase() -> out %return.param: %.ed7 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Base.ref: type = name_ref Base, file.%Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:   %Make.ref: %Base.Make.type = name_ref Make, @Base.%Base.Make.decl [concrete = constants.%Base.Make]
// CHECK:STDOUT:   %.loc22_64.1: ref %.edf = class_element_access %return.param, element0
// CHECK:STDOUT:   %Base.Make.call: init %.edf to %.loc22_64.1 = call %Make.ref()
// CHECK:STDOUT:   %.loc22_64.2: %struct_type.base.343 = struct_literal (%Base.Make.call)
// CHECK:STDOUT:   %.loc22_64.3: init %Base = as_compatible %Base.Make.call
// CHECK:STDOUT:   %.loc22_64.4: init %.ed7 to %return.param = class_init (%.loc22_64.3)
// CHECK:STDOUT:   %.loc22_65: init %.ed7 = converted %.loc22_64.2, %.loc22_64.4
// CHECK:STDOUT:   return %.loc22_65 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @OnAdapter.MakeOnAdapter() -> out %return.param: %.70c {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Adapter.ref: type = name_ref Adapter, file.%Adapter.decl [concrete = constants.%Adapter]
// CHECK:STDOUT:   %Make.ref: %Adapter.Make.type = name_ref Make, @Adapter.%Adapter.Make.decl [concrete = constants.%Adapter.Make]
// CHECK:STDOUT:   %.loc31_70.1: ref %Adapter = class_element_access %return.param, element0
// CHECK:STDOUT:   %Adapter.Make.call: init %.4e9 to %.loc31_70.1 = call %Make.ref()
// CHECK:STDOUT:   %.loc31_70.2: %struct_type.base.978 = struct_literal (%Adapter.Make.call)
// CHECK:STDOUT:   %Base.vtable_ptr: ref %ptr.454 = vtable_ptr @Base.vtable [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc31_69.1: ref %Base = as_compatible %.loc31_70.1
// CHECK:STDOUT:   %.loc31_69.2: ref %ptr.454 = class_element_access %.loc31_69.1, element0
// CHECK:STDOUT:   %.loc31_69.3: init %ptr.454 to %.loc31_69.2 = in_place_init %Base.vtable_ptr [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc31_69.4: init %Base = update_init %Adapter.Make.call, %.loc31_69.3
// CHECK:STDOUT:   %.loc31_70.3: init %Adapter = as_compatible %.loc31_69.4
// CHECK:STDOUT:   %.loc31_70.4: init %Adapter = converted %Adapter.Make.call, %.loc31_70.3
// CHECK:STDOUT:   %.loc31_70.5: init %.70c to %return.param = class_init (%.loc31_70.4)
// CHECK:STDOUT:   %.loc31_71: init %.70c = converted %.loc31_70.2, %.loc31_70.5
// CHECK:STDOUT:   return %.loc31_71 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @OnAbstractAdapter.MakeOnAbstractAdapter() -> out %return.param: %.519 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %AbstractAdapter.ref: type = name_ref AbstractAdapter, file.%AbstractAdapter.decl [concrete = constants.%AbstractAdapter]
// CHECK:STDOUT:   %Make.ref: %AbstractAdapter.Make.type = name_ref Make, @AbstractAdapter.%AbstractAdapter.Make.decl [concrete = constants.%AbstractAdapter.Make]
// CHECK:STDOUT:   %.loc39_43.1: ref %.302 = class_element_access %return.param, element0
// CHECK:STDOUT:   %AbstractAdapter.Make.call: init %.302 to %.loc39_43.1 = call %Make.ref()
// CHECK:STDOUT:   %.loc39_43.2: %struct_type.base.54c = struct_literal (%AbstractAdapter.Make.call)
// CHECK:STDOUT:   %Base.vtable_ptr: ref %ptr.454 = vtable_ptr @Base.vtable [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc39_43.3: ref %Base = as_compatible %.loc39_43.1
// CHECK:STDOUT:   %.loc39_43.4: ref %ptr.454 = class_element_access %.loc39_43.3, element0
// CHECK:STDOUT:   %.loc39_43.5: init %ptr.454 to %.loc39_43.4 = in_place_init %Base.vtable_ptr [concrete = constants.%Base.vtable_ptr]
// CHECK:STDOUT:   %.loc39_43.6: init %Base = update_init %AbstractAdapter.Make.call, %.loc39_43.5
// CHECK:STDOUT:   %.loc39_43.7: init %AbstractAdapter = as_compatible %.loc39_43.6
// CHECK:STDOUT:   %.loc39_43.8: init %.519 to %return.param = class_init (%.loc39_43.7)
// CHECK:STDOUT:   %.loc39_44: init %.519 = converted %.loc39_43.2, %.loc39_43.8
// CHECK:STDOUT:   return %.loc39_44 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- complete_known_class.carbon = $complete_known_class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.a4c109.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Base.1ce: type = class_type @Base, @Base(%T.67db0b.1) [symbolic]
// CHECK:STDOUT:   %pattern_type.2be: type = pattern_type %Base.1ce [symbolic]
// CHECK:STDOUT:   %Base.F.type.661: type = fn_type @Base.F, @Base(%T.67db0b.1) [symbolic]
// CHECK:STDOUT:   %Base.F.d25: %Base.F.type.661 = struct_value () [symbolic]
// CHECK:STDOUT:   %.d85: type = partial_type %Base.1ce [symbolic]
// CHECK:STDOUT:   %Base.Make.type.67f: type = fn_type @Base.Make, @Base(%T.67db0b.1) [symbolic]
// CHECK:STDOUT:   %Base.Make.015: %Base.Make.type.67f = struct_value () [symbolic]
// CHECK:STDOUT:   %.550: Core.Form = init_form %Base.1ce [symbolic]
// CHECK:STDOUT:   %return.param_patt.d7f: %pattern_type.2be = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.dd8: %pattern_type.2be = return_slot_pattern %return.param_patt.d7f, %Base.1ce [symbolic]
// CHECK:STDOUT:   %Base.MakeComplete.type.91b: type = fn_type @Base.MakeComplete, @Base(%T.67db0b.1) [symbolic]
// CHECK:STDOUT:   %Base.MakeComplete.95d: %Base.MakeComplete.type.91b = struct_value () [symbolic]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %Base.F.specific_fn.f7f: <specific function> = specific_function %Base.F.d25, @Base.F(%T.67db0b.1) [symbolic]
// CHECK:STDOUT:   %struct_type.vptr: type = struct_type {.<vptr>: %ptr.454} [concrete]
// CHECK:STDOUT:   %complete_type.513: <witness> = complete_type_witness %struct_type.vptr [concrete]
// CHECK:STDOUT:   %require_complete.894: <witness> = require_complete_type %Base.1ce [symbolic]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %Base.Make.specific_fn.1ea: <specific function> = specific_function %Base.Make.015, @Base.Make(%T.67db0b.1) [symbolic]
// CHECK:STDOUT:   %Base.vtable_ptr.167: ref %ptr.454 = vtable_ptr @Base.vtable, @Base(%T.67db0b.1) [symbolic]
// CHECK:STDOUT:   %Base.ec9: type = class_type @Base, @Base(%empty_struct_type) [concrete]
// CHECK:STDOUT:   %Base.F.type.32b: type = fn_type @Base.F, @Base(%empty_struct_type) [concrete]
// CHECK:STDOUT:   %Base.F.9d4: %Base.F.type.32b = struct_value () [concrete]
// CHECK:STDOUT:   %Base.Make.type.a7a: type = fn_type @Base.Make, @Base(%empty_struct_type) [concrete]
// CHECK:STDOUT:   %Base.Make.6b2: %Base.Make.type.a7a = struct_value () [concrete]
// CHECK:STDOUT:   %Base.MakeComplete.type.84e: type = fn_type @Base.MakeComplete, @Base(%empty_struct_type) [concrete]
// CHECK:STDOUT:   %Base.MakeComplete.434: %Base.MakeComplete.type.84e = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.d95: type = pattern_type %Base.ec9 [concrete]
// CHECK:STDOUT:   %Base.F.specific_fn.5c3: <specific function> = specific_function %Base.F.9d4, @Base.F(%empty_struct_type) [concrete]
// CHECK:STDOUT:   %.fcb: Core.Form = init_form %Base.ec9 [concrete]
// CHECK:STDOUT:   %return.param_patt.46a: %pattern_type.d95 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.ebb: %pattern_type.d95 = return_slot_pattern %return.param_patt.46a, %Base.ec9 [concrete]
// CHECK:STDOUT:   %.066: type = partial_type %Base.ec9 [concrete]
// CHECK:STDOUT:   %Base.Make.specific_fn.c442e1.1: <specific function> = specific_function %Base.Make.6b2, @Base.Make(%empty_struct_type) [concrete]
// CHECK:STDOUT:   %Base.vtable_ptr.bff54d.1: ref %ptr.454 = vtable_ptr @Base.vtable, @Base(%empty_struct_type) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @Base(%T.loc4_18.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Base.MakeComplete.type: type = fn_type @Base.MakeComplete, @Base(%T.loc4_18.1) [symbolic = %Base.MakeComplete.type (constants.%Base.MakeComplete.type.91b)]
// CHECK:STDOUT:   %Base.MakeComplete: @Base.%Base.MakeComplete.type (%Base.MakeComplete.type.91b) = struct_value () [symbolic = %Base.MakeComplete (constants.%Base.MakeComplete.95d)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %Base.MakeComplete.decl: @Base.%Base.MakeComplete.type (%Base.MakeComplete.type.91b) = fn_decl @Base.MakeComplete [symbolic = @Base.%Base.MakeComplete (constants.%Base.MakeComplete.95d)] {
// CHECK:STDOUT:       %return.param_patt.loc9_24.1: @Base.MakeComplete.%pattern_type (%pattern_type.2be) = out_param_pattern [symbolic = %return.param_patt.loc9_24.2 (constants.%return.param_patt.d7f)]
// CHECK:STDOUT:       %return.patt.loc9_21.1: @Base.MakeComplete.%pattern_type (%pattern_type.2be) = return_slot_pattern %return.param_patt.loc9_24.1, %Self.ref [symbolic = %return.patt.loc9_21.2 (constants.%return.patt.dd8)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %.loc9_24.4: type = specific_constant constants.%Base.1ce, @Base(constants.%T.67db0b.1) [symbolic = %Base (constants.%Base.1ce)]
// CHECK:STDOUT:       %Self.ref: type = name_ref Self, %.loc9_24.4 [symbolic = %Base (constants.%Base.1ce)]
// CHECK:STDOUT:       %.loc9_24.5: Core.Form = init_form %Self.ref [symbolic = %.loc9_24.2 (constants.%.550)]
// CHECK:STDOUT:       %return.param: ref @Base.MakeComplete.%Base (%Base.1ce) = out_param call_param0
// CHECK:STDOUT:       %return: ref @Base.MakeComplete.%Base (%Base.1ce) = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     complete_type_witness = %complete_type
// CHECK:STDOUT:     vtable_decl = %vtable_decl
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%Base.1ce
// CHECK:STDOUT:     .F = %Base.F.decl
// CHECK:STDOUT:     .Make = %Base.Make.decl
// CHECK:STDOUT:     .MakeComplete = %Base.MakeComplete.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Base.vtable {
// CHECK:STDOUT:   @Base.%Base.F.specific_fn.loc11_1.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Base.MakeComplete(@Base.%T.loc4_18.2: type) {
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic = %T (constants.%T.67db0b.1)]
// CHECK:STDOUT:   %Base: type = class_type @Base, @Base(%T) [symbolic = %Base (constants.%Base.1ce)]
// CHECK:STDOUT:   %.loc9_24.2: Core.Form = init_form %Base [symbolic = %.loc9_24.2 (constants.%.550)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Base [symbolic = %pattern_type (constants.%pattern_type.2be)]
// CHECK:STDOUT:   %return.param_patt.loc9_24.2: @Base.MakeComplete.%pattern_type (%pattern_type.2be) = out_param_pattern [symbolic = %return.param_patt.loc9_24.2 (constants.%return.param_patt.d7f)]
// CHECK:STDOUT:   %return.patt.loc9_21.2: @Base.MakeComplete.%pattern_type (%pattern_type.2be) = return_slot_pattern %return.param_patt.loc9_24.2, %Base [symbolic = %return.patt.loc9_21.2 (constants.%return.patt.dd8)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Base.Make.type: type = fn_type @Base.Make, @Base(%T) [symbolic = %Base.Make.type (constants.%Base.Make.type.67f)]
// CHECK:STDOUT:   %Base.Make: @Base.MakeComplete.%Base.Make.type (%Base.Make.type.67f) = struct_value () [symbolic = %Base.Make (constants.%Base.Make.015)]
// CHECK:STDOUT:   %Base.Make.specific_fn.loc9_38.2: <specific function> = specific_function %Base.Make, @Base.Make(%T) [symbolic = %Base.Make.specific_fn.loc9_38.2 (constants.%Base.Make.specific_fn.1ea)]
// CHECK:STDOUT:   %.loc9_24.3: type = partial_type %Base [symbolic = %.loc9_24.3 (constants.%.d85)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Base [symbolic = %require_complete (constants.%require_complete.894)]
// CHECK:STDOUT:   %Base.vtable_ptr.loc9_43.2: ref %ptr.454 = vtable_ptr @Base.vtable, @Base(%T) [symbolic = %Base.vtable_ptr.loc9_43.2 (constants.%Base.vtable_ptr.167)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() -> out %return.param: @Base.MakeComplete.%Base (%Base.1ce) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc9_38: @Base.MakeComplete.%Base.Make.type (%Base.Make.type.67f) = specific_constant @Base.%Base.Make.decl, @Base(constants.%T.67db0b.1) [symbolic = %Base.Make (constants.%Base.Make.015)]
// CHECK:STDOUT:     %Make.ref: @Base.MakeComplete.%Base.Make.type (%Base.Make.type.67f) = name_ref Make, %.loc9_38 [symbolic = %Base.Make (constants.%Base.Make.015)]
// CHECK:STDOUT:     %Base.Make.specific_fn.loc9_38.1: <specific function> = specific_function %Make.ref, @Base.Make(constants.%T.67db0b.1) [symbolic = %Base.Make.specific_fn.loc9_38.2 (constants.%Base.Make.specific_fn.1ea)]
// CHECK:STDOUT:     %.loc9_24.1: ref @Base.MakeComplete.%Base (%Base.1ce) = splice_block %return.param {}
// CHECK:STDOUT:     %Base.Make.call: init @Base.MakeComplete.%.loc9_24.3 (%.d85) to %.loc9_24.1 = call %Base.Make.specific_fn.loc9_38.1()
// CHECK:STDOUT:     %Base.vtable_ptr.loc9_43.1: ref %ptr.454 = vtable_ptr @Base.vtable, @Base(constants.%T.67db0b.1) [symbolic = %Base.vtable_ptr.loc9_43.2 (constants.%Base.vtable_ptr.167)]
// CHECK:STDOUT:     %.loc9_43.1: ref @Base.MakeComplete.%Base (%Base.1ce) = as_compatible %.loc9_24.1
// CHECK:STDOUT:     %.loc9_43.2: ref %ptr.454 = class_element_access %.loc9_43.1, element0
// CHECK:STDOUT:     %.loc9_43.3: init %ptr.454 to %.loc9_43.2 = in_place_init %Base.vtable_ptr.loc9_43.1 [symbolic = %Base.vtable_ptr.loc9_43.2 (constants.%Base.vtable_ptr.167)]
// CHECK:STDOUT:     %.loc9_43.4: init @Base.MakeComplete.%Base (%Base.1ce) = update_init %Base.Make.call, %.loc9_43.3
// CHECK:STDOUT:     %.loc9_44: init @Base.MakeComplete.%Base (%Base.1ce) = converted %Base.Make.call, %.loc9_43.4
// CHECK:STDOUT:     return %.loc9_44 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Base(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc4_18.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc4_18.1 => constants.%T.67db0b.1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Base.F.type => constants.%Base.F.type.661
// CHECK:STDOUT:   %Base.F => constants.%Base.F.d25
// CHECK:STDOUT:   %Base.Make.type => constants.%Base.Make.type.67f
// CHECK:STDOUT:   %Base.Make => constants.%Base.Make.015
// CHECK:STDOUT:   %Base.MakeComplete.type => constants.%Base.MakeComplete.type.91b
// CHECK:STDOUT:   %Base.MakeComplete => constants.%Base.MakeComplete.95d
// CHECK:STDOUT:   %Base.F.specific_fn.loc11_1.2 => constants.%Base.F.specific_fn.f7f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Base.MakeComplete(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T => constants.%T.67db0b.1
// CHECK:STDOUT:   %Base => constants.%Base.1ce
// CHECK:STDOUT:   %.loc9_24.2 => constants.%.550
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.2be
// CHECK:STDOUT:   %return.param_patt.loc9_24.2 => constants.%return.param_patt.d7f
// CHECK:STDOUT:   %return.patt.loc9_21.2 => constants.%return.patt.dd8
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Base(constants.%empty_struct_type) {
// CHECK:STDOUT:   %T.patt.loc4_18.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc4_18.1 => constants.%empty_struct_type
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Base.F.type => constants.%Base.F.type.32b
// CHECK:STDOUT:   %Base.F => constants.%Base.F.9d4
// CHECK:STDOUT:   %Base.Make.type => constants.%Base.Make.type.a7a
// CHECK:STDOUT:   %Base.Make => constants.%Base.Make.6b2
// CHECK:STDOUT:   %Base.MakeComplete.type => constants.%Base.MakeComplete.type.84e
// CHECK:STDOUT:   %Base.MakeComplete => constants.%Base.MakeComplete.434
// CHECK:STDOUT:   %Base.F.specific_fn.loc11_1.2 => constants.%Base.F.specific_fn.5c3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Base.MakeComplete(constants.%empty_struct_type) {
// CHECK:STDOUT:   %T => constants.%empty_struct_type
// CHECK:STDOUT:   %Base => constants.%Base.ec9
// CHECK:STDOUT:   %.loc9_24.2 => constants.%.fcb
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d95
// CHECK:STDOUT:   %return.param_patt.loc9_24.2 => constants.%return.param_patt.46a
// CHECK:STDOUT:   %return.patt.loc9_21.2 => constants.%return.patt.ebb
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Base.Make.type => constants.%Base.Make.type.a7a
// CHECK:STDOUT:   %Base.Make => constants.%Base.Make.6b2
// CHECK:STDOUT:   %Base.Make.specific_fn.loc9_38.2 => constants.%Base.Make.specific_fn.c442e1.1
// CHECK:STDOUT:   %.loc9_24.3 => constants.%.066
// CHECK:STDOUT:   %require_complete => constants.%complete_type.513
// CHECK:STDOUT:   %Base.vtable_ptr.loc9_43.2 => constants.%Base.vtable_ptr.bff54d.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
