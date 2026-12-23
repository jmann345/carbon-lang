// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a `let` in a generic function names a class literal, a field of which a function returns
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -6
//   6
//
// A generic function binds a literal of a generic class, one field of which a
// function returns. That field is initialized in place, in the temporary object
// that `entry` names. The object is destroyed when `TagOf` returns, before its
// result is printed.

import Core library "io";

class Tag {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.id); }
  }
}

fn MakeTag(id: i32) -> Tag { return {.id = id}; }

class Entry(T: Core.Copy & Core.Destroy) {
  var key: T;
  var tag: Tag;
}

fn TagOf[T: Core.Copy & Core.Destroy](key: T) -> i32 {
  let entry: Entry(T) = {.key = key, .tag = MakeTag(6)};
  return entry.tag.id;
}

fn Run() -> i32 {
  Core.Print(TagOf(1 as i32));
  return 0;
}
