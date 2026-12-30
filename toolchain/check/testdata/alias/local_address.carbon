// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// EXTRA-ARGS: --dump-sem-ir-ranges=only
// AUTOUPDATE

// --- runtime_pointer.carbon

library "[[@TEST_NAME]]";

fn Read() -> i32 {
  var local: i32 = 7;
  //@dump-sem-ir-begin
  let p: i32* = &local;
  return *p;
  //@dump-sem-ir-end
}

// --- fail_local_alias.carbon

library "[[@TEST_NAME]]";

fn Read() -> i32 {
  var local: i32 = 7;
  // Each call has its own local variable, so its address is a runtime value.
  alias P = &local;
  return *P;
}
