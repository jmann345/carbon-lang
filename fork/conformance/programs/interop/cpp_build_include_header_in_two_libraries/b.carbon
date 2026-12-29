// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";

import Cpp inline '''c++
#include "fork/conformance/programs/interop/cpp_build_include_header_in_two_libraries/counter.h"
''';

fn CountInB() -> i32 { return Cpp.Count(); }
fn HiddenInB() -> i32 { return Cpp.Hidden(); }
