// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

private constraint Hidden {}
class Wrap(T: type) {}
interface HasId { fn Id() -> i32; }

impl Wrap(Hidden) as HasId {
  fn Id() -> i32 { return 11; }
}

fn Make() -> Wrap(Hidden) { return {}; }
