// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE

// --- introduces_vptr.carbon
library "[[@TEST_NAME]]";

base class Base {
  var n: i32;
  virtual fn F(unused self) {}
  eval fn Make(n: i32) -> partial Self { return {.n = n}; }
}

base class Adapter {
  adapt Base;
  eval fn Make(n: i32) -> partial Self {
    return Base.Make(n) as (partial Self);
  }
}

eval fn Make(n: i32) -> Adapter { return Adapter.Make(n); }

//@dump-sem-ir-begin
let a: Adapter = Make(1);
//@dump-sem-ir-end

// --- inherits_vptr.carbon
library "[[@TEST_NAME]]";

base class Base {
  var n: i32;
  virtual fn F(unused self) {}
}

base class Derived {
  extend base: Base;
  eval fn Make(n: i32) -> partial Self { return {.base = {.n = n}}; }
}

base class Adapter {
  adapt Derived;
  eval fn Make(n: i32) -> partial Self {
    return Derived.Make(n) as (partial Self);
  }
}

eval fn Make(n: i32) -> Adapter { return Adapter.Make(n); }

// TODO: The vptr in the base class object should be set, too.
//@dump-sem-ir-begin
let a: Adapter = Make(1);
//@dump-sem-ir-end

