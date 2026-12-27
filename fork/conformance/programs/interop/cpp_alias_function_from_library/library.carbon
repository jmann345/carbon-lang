// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "reading";

import Cpp inline '''c++
namespace lib {
inline int Read() { return 8; }
}
''';

alias Read = Cpp.lib.Read;
