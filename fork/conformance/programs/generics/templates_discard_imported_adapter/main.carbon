// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -1
//   2
//   -102
//   3
//   90
//   4
//   -4
//   5
//   -105
//   6
//   90
//   7
//   -7
//   90
//   8
//   -108
//   90
//   9
//   90
//   10
//   -10
//   90
//
// The factories return three specifics of the same i32 adapter. Two
// have distinct destructors in the library behind the factories. Quiet's
// result has no work. Compare the library, calls here and a template
// whose call and discard are delayed until its specific is known.

import Core library "io";
import library "makers";

fn Drop[template T: type](unused maker: T, n: i32) {
  T.Make(n);
  Core.Print(90);
}

fn Run() {
  InLibrary();
  Core.Print(90);
  First.Make(4);
  Second.Make(5);
  Quiet.Make(6);
  Core.Print(90);

  let a: First = {};
  let b: Second = {};
  let c: Quiet = {};
  Drop(a, 7);
  Drop(b, 8);
  Drop(c, 9);
  Drop(a, 10);
}
