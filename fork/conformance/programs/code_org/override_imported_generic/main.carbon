// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   101
//   1
//   8
//   102
//   1
//   80
//   102
//   2
//   3
//   9
//   104
//   5
//   6
//
// Classes that extend a generic class of another library, with and without an
// override: with the signature of the base's function and with one that needs
// conversions, in a generic class and in one that isn't, over three libraries.

import Core library "io";
import library "node";
import library "middle";

class Plain {
  extend base: Node(i32);
}

class Deep {
  extend base: Middle(i32);
  override fn Id(self) -> i32 { return 10 * self.base.base.base.id; }
}

class Other(T: type) {
  extend base: Middle(T);
  override fn Map(unused self, input: Input) -> Input {
    return {.value = input.value + 3};
  }
  override fn Kind(unused self) -> i32 { return 5; }
  override fn Extra(unused self) -> i32 { return 6; }
}

fn Print(node: Node(i32)*) {
  Core.Print(IdOf(node));
  Core.Print(MapOf(node, 100));
  Core.Print(KindOf(node));
}

fn PrintExtra(middle: Middle(i32)*) { Core.Print(middle->Extra()); }

fn Run() {
  var plain: Plain = {.base = {.id = 7}};
  Print(&plain);
  var leaf: Leaf(i32) = {.base = {.id = 8}};
  Print(&leaf);
  var deep: Deep = {.base = {.base = {.base = {.id = 8}}}};
  Print(&deep);
  PrintExtra(&deep);
  var other: Other(i32) = {.base = {.base = {.base = {.id = 9}}}};
  Print(&other);
  PrintExtra(&other);
}
