// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package TextInput library "scan";

import Cpp library "<cctype>";

// Only this non-generic function needs C++.
fn IsSpace(c: char) -> bool { return Cpp.isspace(c as i32) != 0; }

private class Cursor {
  var bytes: str;
  var offset: i64;
}

interface Handler {
  fn Handle(ref self, bytes: str, offset: i64);
}

fn Scan[H: Handler](bytes: str, handler: H*) {
  var input: Cursor = {.bytes = bytes, .offset = 0};
  handler->Handle(input.bytes, input.offset);
}
