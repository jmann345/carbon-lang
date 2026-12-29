// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "library";

import Cpp inline '''c++
int Seven() { return 7; }
int cpp_library = Seven();
''';

var carbon_library: i32 = Cpp.cpp_library + 1;

fn GetLibrary() -> i32 { return carbon_library; }
