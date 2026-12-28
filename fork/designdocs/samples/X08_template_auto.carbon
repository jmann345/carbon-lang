// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// DESIGN-DOCS-SAMPLE: docs/design/templates.md, "Templates in the 0.1 toolchain", quote
// EXPECT-ERROR: semantics TODO: `HandleAutoTypeLiteral`
// QUOTE: semantics TODO: `HandleAutoTypeLiteral`
// Pins the page's limit on `auto`, which proposal 2200 calls a shortcut for an
// unnamed templated type: `auto` as the type of a parameter is rejected at
// `auto` (fork work item W-039). `let x: auto = F();` and `fn F() -> auto` are
// supported.

fn F() -> i32 { return 3; }

fn G(x: auto) -> i32 {
  return F();
}
