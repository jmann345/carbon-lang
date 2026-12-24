// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// KNOWN-FAIL: OUTPUT-MISMATCH other files do not see an `impl` in the impl file for a class that the API file only declares, and use the blanket `impl`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   2
//
// Every use of an `impl` has to see the same one ("Orphan rule" in
// docs/design/generics/details.md). So the design has `impl Hidden as HasId;` in
// the API file, and makes it an error to leave it out. The toolchain can't
// define such an `impl` in the impl file yet (`impl_declared_in_api_file`), and
// accepts this program instead. When it can, this program has to declare the
// `impl` in the API file.

import Core library "io";
import library "shapes";

fn Run() {
  Core.Print(Hidden.(HasId.Id)());
  Core.Print(HiddenIdInImplFile());
}
