// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// CARBON-BUILD: counter.impl.carbon counter.carbon main.carbon
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   15
//   9
//   7
//
// The API calls Bump before the class declaration. Its write must
// survive that declaration. Whichever file starts first, the two calls
// observe 7 and 8. The other class type keeps its initial value.

import Core library "io";
import library "counter";

fn Run() {
  Core.Print(after_api - old_api);
  Core.Print(OldSum());
  Core.Print(Counter(i32).n);
  Core.Print(Counter(bool).n);
}
