// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 42
//
// The termination rule only rejects a query that gets strictly more
// complicated when the same `impl` is considered again. Recursing into smaller
// types, or into a more specialized `impl`, is still allowed.

class Wraps(T: type) {}
class Optional(T: type) {}
class C {}
class D {}

interface Depth {
  fn Get() -> i32;
}

impl C as Depth {
  fn Get() -> i32 { return 1; }
}

// The same `impl` is considered for `Wraps(Wraps(C))`, then `Wraps(C)`.
impl forall [T: Depth] Wraps(T) as Depth {
  fn Get() -> i32 { return T.(Depth.Get)() + 10; }
}

// `D impls Depth` through `Optional(D)`, whose `impl` is more specialized than
// the one that grows, so the growing `impl` is never considered again.
impl Optional(D) as Depth {
  fn Get() -> i32 { return 20; }
}
impl forall [A: type where Optional(.Self) impls Depth] A as Depth {
  fn Get() -> i32 { return Optional(A).(Depth.Get)(); }
}

fn GetDepth[T: Depth](unused x: T) -> i32 { return T.(Depth.Get)(); }

fn Run() -> i32 {
  let w: Wraps(Wraps(C)) = {};
  let d: D = {};
  return GetDepth(w) + GetDepth(d) + 1;
}
