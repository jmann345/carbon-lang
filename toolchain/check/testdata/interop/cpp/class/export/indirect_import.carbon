// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/indirect_import.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/indirect_import.carbon

// --- parts.carbon

library "[[@TEST_NAME]]";

class Part { var n: i32; }

// --- imports_parts.carbon

library "[[@TEST_NAME]]";

import library "parts";

class HasPart { var part: Part; }

// --- indirectly_imports_parts.carbon

library "[[@TEST_NAME]]";

import library "imports_parts";
import Cpp;

// `Part` is in a library that this file has no `import` for.
inline Cpp '''
int Get(const Carbon::HasPart& has_part) { return has_part.part.n; }
''';
