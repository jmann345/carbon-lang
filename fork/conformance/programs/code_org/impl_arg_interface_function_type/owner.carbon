// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

interface Op { fn Get(); }
class Token {}
impl Token as Op { fn Get() {} }

class Wrap(T: type) {}
interface HasId { fn Id() -> i32; }

impl Wrap(typeof(Token.(Op.Get))) as HasId {
  fn Id() -> i32 { return 13; }
}
