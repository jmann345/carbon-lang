// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE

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

// The vtable pointer is that of the class at the end of the chain of adapters.
fn Complete() {
  //@dump-sem-ir-begin
  var unused adapter: Adapter = Adapter.Make();
  var unused twice: const AdapterOfAdapter = AdapterOfAdapter.Make();
  //@dump-sem-ir-end
}

// The object of an adapter of a `partial` class stays partial, until it is
// converted to the class.
fn StayPartial() {
  //@dump-sem-ir-begin
  var unused adapter: AdapterOfPartial = AdapterOfPartial.Make();
  //@dump-sem-ir-end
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

base class OnAdapter {
  extend base: Adapter;
  // No derived class stores the vtable pointer of `Base`, so it is stored here,
  // even in a `partial` object.
  //@dump-sem-ir-begin
  fn Make() -> partial Self { return {.base = Adapter.Make()}; }
  //@dump-sem-ir-end
}

// --- unknown_class.carbon

library "[[@TEST_NAME]]";

base class Adapter(T: Core.Destroy) {
  adapt T;
}

interface Maker {
  fn Make() -> partial Adapter(Self);
}

// TODO: Only a specific tells whether `T` has a vtable pointer. Store it there.
fn Complete[T: Maker & Core.Destroy](unused p: T*) -> Adapter(T) {
  //@dump-sem-ir-begin
  return T.(Maker.Make)();
  //@dump-sem-ir-end
}
