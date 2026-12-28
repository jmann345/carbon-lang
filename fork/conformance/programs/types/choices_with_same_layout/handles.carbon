// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "handles";

class Handle {
  extend adapt i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { self = (0 as i32) as Handle; }
  }
}

choice Imported { Some(h: Handle), None }
