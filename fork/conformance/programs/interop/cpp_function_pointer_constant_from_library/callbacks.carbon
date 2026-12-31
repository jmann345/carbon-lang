// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "callbacks";

import Cpp inline '''c++
#ifndef CALLBACKS_H_
#define CALLBACKS_H_
using Callback = int (*)(int);
inline int Call(Callback callback, int n) { return callback(n); }
#endif
''';

fn Twice(n: i32) -> i32 { return 2 * n; }

let twice: Cpp.Callback = Twice;
