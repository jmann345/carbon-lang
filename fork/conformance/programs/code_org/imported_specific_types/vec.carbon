// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "vec";

class Entry(T: type) {
  var value: i32;
  var weight: i64;
}

class Range { var first: i32; var last: i32; }

base class Vec(T: type) {
  var size: i32;
  virtual fn At(self, index: Entry(T)) -> Entry(T) {
    var entry: Entry(T) = {.value = index.value + self.size, .weight = 1};
    return {.value = entry.value, .weight = entry.weight};
  }
  virtual fn All(self, unused range: Range) -> Range {
    return {.first = 0, .last = self.size};
  }
  virtual fn Size(self) -> i32 { return self.size; }
}

// This library forms `Vec(i32)`, so that a file that uses these gets it from
// here.
fn MakeVec(size: i32) -> Vec(i32) { return {.size = size}; }
fn AtOne(vec: Vec(i32)*) -> i32 {
  let entry: Entry(i32) = vec->At({.value = 1, .weight = 2});
  return entry.value;
}
let constant: Vec(i32) = {.size = 3};
