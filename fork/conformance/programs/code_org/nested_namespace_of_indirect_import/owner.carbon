// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Shapes library "owner";

import Core library "io";

namespace Detail;
namespace Detail.Inner;
class Detail.Inner.Owner {
  var value: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.value); } }
}
