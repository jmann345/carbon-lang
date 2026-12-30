// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   1
//   2
//   2
//
// The imported result type and its direct spelling must select the same
// impl as the owner. Only the other enclosing type uses the blanket impl.

import Core library "io";
import library "base";
import library "owner";

class Other {}

fn Run() {
  Core.Print(typeof(Make()).(HasId.Id)());
  Core.Print(Wrap(Outer(Other).Key).(HasId.Id)());
  Core.Print(Wrap(Outer(Local).Key).(HasId.Id)());
  Core.Print(FromOwner());
}
