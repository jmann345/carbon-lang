// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

fn Same(p: i32*) -> i32* { return p; }

class Owner {
  adapt i32*;
  impl as Core.Copy {
    fn Op(self) -> Self { ++*(self as i32*); return Same(self as i32*) as Self; }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { --*(self as i32*); } }
}
fn Own(live: i32*) -> Owner { ++*live; return Same(live) as Owner; }
choice Item { Full(owner: Owner), Empty }
choice Maybe(T: type) { Some(value: T), None }
