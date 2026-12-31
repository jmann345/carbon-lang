// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Single inheritance
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   1
//   1
//   1
//   1
//   1
//   1
//   1
//   1
//   0
//   0

// Whether the compiler can prove that a completed value can be transferred into
// the place of any object that a reference to the type can designate. A base has
// to keep the dynamic type of the enclosing object, so its fields move one by
// one. Storage that can be empty can only move by its bytes, and nothing
// replaces a `const` object.

import Core library "io";

base class Plain { var n: i32; }
base class Dynamic { var n: i32; virtual fn Id(unused self) -> i32 { return 1; } }
base class Middle { extend base: Dynamic; }
class Final { extend base: Dynamic; }
class Holder { var member: Dynamic; }
class OfHolder { adapt Holder; }
class OfDynamic { adapt Dynamic; }
class OfOfDynamic { adapt OfDynamic; }

interface Answer { fn Get() -> i32; }
class Ask(T: type) {}
match_first {
  impl forall [T: Core.Movable] Ask(T) as Answer {
    fn Get() -> i32 { return 1; }
  }
  impl forall [T: type] Ask(T) as Answer {
    fn Get() -> i32 { return 0; }
  }
}

fn Print(generic T: type) { Core.Print((Ask(T) as Answer).Get()); }

fn Run() {
  Print(i32);
  Print(Plain);
  Print(Dynamic);
  Print(Middle);
  Print(Final);
  Print(Holder);
  Print(OfHolder);
  Print(OfDynamic);
  Print(OfOfDynamic);
  Print((Dynamic, i32));
  Print(Core.MaybeUnformed(Dynamic));
  Print(const i32);
}
