// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

private fn Hidden() {}
class Wrap(T: type) {}
interface HasId { fn Id() -> i32; }

impl Wrap(typeof(Hidden)) as HasId {
  fn Id() -> i32 { return 12; }
}

fn Make() -> Wrap(typeof(Hidden)) { return {}; }
