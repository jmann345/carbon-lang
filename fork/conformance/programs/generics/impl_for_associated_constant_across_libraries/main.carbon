// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   2
//
// "Every attempt to use an `impl` will see the exact same `impl` definition"
// ("Orphan rule" in docs/design/generics/details.md).

import Core library "io";
import library "base";
import library "local";

fn Run() {
  Core.Print(Constant(HasKey(Local).Key).(HasId.Id)());
  Core.Print(IdOfConstant());
}
