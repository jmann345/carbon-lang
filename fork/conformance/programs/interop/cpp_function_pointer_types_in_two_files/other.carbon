// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "other";

import library "lib";
import Cpp inline '''c++
using Plain = int (*)(int);
''';

fn PlainIsSame() -> i32 { return IsSame(Cpp.Plain, Cpp.Plain); }
