// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/none.carbon
//
// AUTOUPDATE

package Core library "[[@TEST_NAME]]";

interface SubobjectDestroy { fn Op(ref self); }
interface DestroyImpl { fn Op(ref self); }
interface TrivialDestroyImpl {}

alias Unit = ();
impl Unit as DestroyImpl {
  fn Op(unused ref self) {}
}

// Return the initializer directly. There is no discarded call here.
fn SelfDestruct[T: DestroyImpl](ref t: T) -> () {
  return t.(DestroyImpl.Op)();
}

// This independent caller must clean up its discarded result exactly once.
fn Invoke[T: DestroyImpl](ref t: T) {
  //@dump-sem-ir-begin
  t.(DestroyImpl.Op)();
  //@dump-sem-ir-end
}
