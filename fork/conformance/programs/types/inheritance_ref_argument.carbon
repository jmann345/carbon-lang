// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Single inheritance
// EXPECT-STDOUT:
//   11
//   12
//   13
//   14
//   15
//   16

// A `ref` parameter is bound to the caller's object, so a write through it is
// seen there, also when the argument is converted to a base class or gains a
// `const` (docs/design/pattern_matching.md, "Name binding patterns").

import Core library "io";

interface Countable {
  fn SetCount(ref self, count: i32);
}

base class Animal {
  fn SetLegs(ref self, legs: i32) { self.legs = legs; }
  var legs: i32;
}

class Dog {
  extend base: Animal;
  impl as Countable {
    fn SetCount(ref self, count: i32) { self.tricks = count; }
  }
  var tricks: i32;
}

fn Set(ref target: i32, value: i32) { target = value; }
fn SetLegs(ref animal: Animal, legs: i32) { animal.legs = legs; }
fn Forward(ref dog: Dog, legs: i32) { SetLegs(ref dog, legs); }
fn Count[T: Countable](ref counted: T, count: i32) { counted.SetCount(count); }
fn TemplateSetLegs[template T: type](ref animal: T, legs: i32) {
  SetLegs(ref animal, legs);
}
fn ReadLegs(ref animal: const Animal) -> i32 { return animal.legs; }

fn Run() -> i32 {
  var dog: Dog = {.base = {.legs = 0}, .tricks = 0};
  var pointer: Dog* = &dog;

  Forward(ref dog, 11);
  Core.Print(ReadLegs(ref dog));
  SetLegs(ref *pointer, 12);
  Core.Print(ReadLegs(ref dog));
  dog.SetLegs(13);
  Core.Print(ReadLegs(ref dog));
  Set(ref dog.legs, 14);
  Core.Print(ReadLegs(ref dog));
  TemplateSetLegs(ref dog, 15);
  Core.Print(ReadLegs(ref dog));
  Count(ref dog, 16);
  Core.Print(dog.tricks);
  return 0;
}
