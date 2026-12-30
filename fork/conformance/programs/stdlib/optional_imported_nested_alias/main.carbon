// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: Optional
// KNOWN-FAIL: LINK-FAIL the imported nested Optional leaves the inner Optional's SubobjectDestroy.Op undefined
// EXPECT-EXIT: 42

import library "values";

fn Run() -> i32 {
  var nested: Nested = Nested.Some(Item.Some(42));
  return nested.Get().Get();
}
