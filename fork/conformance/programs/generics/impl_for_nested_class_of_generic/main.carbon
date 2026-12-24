// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: OUTPUT-MISMATCH an `impl` for a nested class of a generic class is not found from another file, which uses the blanket `impl`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   2
//
// Every use of an `impl` has to see the same one ("Orphan rule" in
// docs/design/generics/details.md).

import Core library "io";
import library "library";

fn Run() {
  Core.Print(Outer(Item).Inner.(HasId.Id)());
  Core.Print(IdInLibrary());
}
