// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-STDOUT:
//   2
//   1
//   3

// A member of a C++ class template that takes a `T&` gets the variable that it
// is called with when `T` is a pointer to a pointer, too, so the caller sees
// what it writes there. A Carbon class can be the target of the inner pointer.

import Core library "io";
import Cpp;

inline Cpp '''
template <typename T>
class Slot {
 public:
  explicit Slot(T value) : value_(value) {}
  void Exchange(T& other) {
    T value = value_;
    value_ = other;
    other = value;
  }

 private:
  T value_;
};
''';

class Node { var value: i32; }

fn Run() -> i32 {
  var first: i32 = 1;
  var second: i32 = 2;
  var to_first: i32* = &first;
  var to_second: i32* = &second;
  var current: i32** = &to_first;
  var slot: Cpp.Slot(i32**) = Cpp.Slot(i32**).Slot(&to_second);

  slot.Exchange(ref current);
  Core.Print(**current);
  slot.Exchange(ref current);
  Core.Print(**current);

  var node: Node = {.value = 3};
  var other: Node = {.value = 4};
  var to_node: Node* = &node;
  var to_other: Node* = &other;
  var current_node: Node** = &to_other;
  var node_slot: Cpp.Slot(Node**) = Cpp.Slot(Node**).Slot(&to_node);
  node_slot.Exchange(ref current_node);
  Core.Print((**current_node).value);
  return 0;
}
