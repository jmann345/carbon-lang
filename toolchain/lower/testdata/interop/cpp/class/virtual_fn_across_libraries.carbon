// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions --share-cpp-ast
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_fn_across_libraries.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_fn_across_libraries.carbon

// --- animal.h
struct Animal {
  virtual auto sound() -> int { return 1; }
};

inline auto SoundOf(Animal& a) -> int { return a.sound(); }

// --- animals.carbon
library "animals";

import Cpp library "animal.h";

base class Dog {
  extend base: Cpp.Animal;
  override fn sound(unused ref self) -> i32 { return 2; }
  virtual fn Legs(unused self) -> i32 { return 3; }
}

fn MakeAnimal() -> Cpp.Animal {
  return Cpp.Animal.Animal();
}

fn SoundOfDog(d: Dog*) -> i32 {
  return Cpp.SoundOf(ref *d);
}

fn LegsOf(d: Dog*) -> i32 {
  return d->Legs();
}

// --- main.carbon
library "main";

import library "animals";

class Puppy {
  extend base: Dog;
  override fn sound(unused ref self) -> i32 { return 5; }
  override fn Legs(unused self) -> i32 { return 6; }
}

fn Run() -> i32 {
  var p: Puppy = {.base = {.base = MakeAnimal()}};
  // CHECK:STDERR:        ╭─┤ main.carbon:[[@LINE+8]]:10
  // CHECK:STDERR: ->     │   return SoundOfDog(&p) + LegsOf(&p);
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: name `Core.AddWith` implicitly referenced here, but not
  // CHECK:STDERR:        ·             ┃        found
  // CHECK:STDERR:        ·             ┃        [CoreNameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return SoundOfDog(&p) + LegsOf(&p);
}
