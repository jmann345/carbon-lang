// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// KNOWN-FAIL: OUTPUT-MISMATCH the entry point skips destruction of the returned error
// EXPECT-EXIT: 1
// EXPECT-STDOUT:
//   2
//   3
//
// Run destroys its local 2. The entry point owns the copy 3 in Failure
// and must destroy it before exiting.

import Core library "io";

class Tag {
  adapt i32;

  impl as Core.Copy {
    fn Op(self) -> Self { return ((self as i32) + 1) as Self; }
  }

  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(self as i32); }
  }
}

fn Make(n: i32) -> Tag { return (n + 0) as Tag; }

fn Run() -> Core.Result(i32, Tag) {
  var src: Tag = Make(2);
  return Core.Result(i32, Tag).Failure(src);
}
