// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// DESIGN-DOCS-SAMPLE: docs/design/interoperability/README.md, "Using Carbon from C++", block
// EXPECT-ERROR: semantics TODO: `binding maps to a non-type template parameter`

import Cpp;

class Letter(C: char) {
  var v: i32;
}

inline Cpp '''c++
Carbon::Letter<'a'>* p;
''';
