// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// KNOWN-FAIL: OUTPUT-MISMATCH the name of a function in a namespace of an indirectly imported library lacks the package, so a function of a package with the name of the namespace is called
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1006
//   5
//
// `Shape` contains an object of the class `Owner` in the namespace `NS` of this
// package. The package `NS` has a class `Owner` too, with another destructor.

import library "shape";
import NS library "package_ns";

fn Run() {
  var unused shape: Shape = Make(5);
  var unused other: NS.Owner = {.n = 6};
}
