// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE

// --- fail_plain_extend_impl.carbon
library "[[@TEST_NAME]]";

interface Named {}

class Handle {
  adapt (i32, i32);
  extend impl as Named {}
}

fn Test() {
  Handle as Named;
  // Extending Named alone gives Handle no access to the tuple's Copy impl.
  Handle as Core.Copy;
}

// --- fail_plain_adapt_copy_class.carbon
library "[[@TEST_NAME]]";

interface Named {}

class Item {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self; }
}

class Plain {
  adapt Item;
  extend impl as Named {}
}

class Extended {
  extend adapt Item;
  extend impl as Named {}
}

class Explicit {
  adapt Item;
  extend impl as Core.Copy { fn Op(self) -> Self; }
}

fn Test() {
  Extended as Core.Copy;
  Explicit as Core.Copy;
  // Plain neither inherits Item's Copy impl nor supplies its own.
  Plain as Core.Copy;
}

// --- fail_adapt_noncopyable_class.carbon
library "[[@TEST_NAME]]";

class Item { var n: i32; }
class Wrapped { extend adapt Item; }

// Returning x requires a copy. Lookup stops at Item, which has no Copy impl.
fn Duplicate(x: Wrapped) -> Wrapped { return x; }

// --- fail_adapt_tuple_constraint.carbon
library "[[@TEST_NAME]]";

class Item { var n: i32; }
class Pair(T: type) { extend adapt (T, i32); }

fn Test() {
  Pair(i32) as Core.Copy;
  // The tuple's Copy impl requires both elements to implement Copy.
  Pair(Item) as Core.Copy;
}

// --- fail_adapt_checked_unconstrained.carbon
library "[[@TEST_NAME]]";

class Pair(T: type) { extend adapt (T, i32); }

fn Bounded(generic T: Core.Copy) { Pair(T) as Core.Copy; }

// Checking this definition requires evidence that T implements Copy.
fn Unbounded(generic T: type) { Pair(T) as Core.Copy; }

// --- fail_adapt_conditional_impl.carbon
library "[[@TEST_NAME]]";

class Item { var n: i32; }
class Wrapped(unused T: type) { extend adapt Item; }

impl forall [T: Core.Copy] Wrapped(T) as Core.Copy {
  fn Op(self) -> Self;
}

fn Test() {
  Wrapped(i32) as Core.Copy;
  // Item fails the direct impl's constraint and provides no inherited impl.
  Wrapped(Item) as Core.Copy;
}

// --- fail_adapt_copy_before_definition.carbon
library "[[@TEST_NAME]]";

class Wrapper { extend adapt i32; }
impl Wrapper as Core.Copy;

// The declared impl takes precedence. Its Op is unavailable until defined.
fn Duplicate(x: Wrapper) -> Wrapper { return x.(Core.Copy.Op)(); }

impl Wrapper as Core.Copy { fn Op(self) -> Self; }

// --- fail_adapt_copy_late_impl.carbon
library "[[@TEST_NAME]]";

class Wrapper { extend adapt i32; }

fn Test() {
  // The later impl would change this earlier lookup through i32.
  Wrapper as Core.Copy;
}

impl Wrapper as Core.Copy { fn Op(self) -> Self; }

// --- fail_adapt_copy_late_inner_impl.carbon
library "[[@TEST_NAME]]";

class Inner { extend adapt i32; }
class Outer { extend adapt Inner; }

fn Test() {
  // The later impl for Inner conflicts even though only Outer is queried.
  Outer as Core.Copy;
}

impl Inner as Core.Copy { fn Op(self) -> Self; }

// --- adapter_source.carbon
library "[[@TEST_NAME]]";

interface Named {}

class Plain {
  adapt i32;
  extend impl as Named {}
}

class Extended {
  extend adapt i32;
  extend impl as Named {}
}

// --- fail_adapt_import_chain.carbon
library "[[@TEST_NAME]]";

import library "adapter_source";

class Outer { extend adapt Plain; }

fn Test() {
  Extended as Core.Copy;
  // Lookup stops at the imported plain adapter before reaching i32.
  Outer as Core.Copy;
}
