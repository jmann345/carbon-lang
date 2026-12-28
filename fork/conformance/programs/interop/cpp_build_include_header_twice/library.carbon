// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "library";

import Cpp inline '''c++
#include "fork/conformance/programs/interop/cpp_build_include_header_twice/counter.h"
''';

fn CountInLibrary() -> i32 { return Cpp.Count(); }
fn HiddenInLibrary() -> i32 { return Cpp.Hidden(); }
