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

class Plain { var n: i32; }
class First {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(ref self); }
}
class Second {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(ref self); }
}

// --- imports_parts.carbon

library "[[@TEST_NAME]]";

import library "parts";

class HasPlain { var plain: Plain; }
class HasFirst { var first: First; }
class HasSecond { var second: Second; }

// --- indirectly_imports_parts.carbon

library "[[@TEST_NAME]]";

import library "imports_parts";
import Cpp;

// The classes of the fields are in a library that this file has no `import` for.
// They belong to the package of this file all the same.
inline Cpp '''
int Get(const Carbon::HasPlain& p, const Carbon::HasFirst& f,
        const Carbon::HasSecond& s) {
  return p.plain.n + f.first.n + s.second.n;
}
''';
