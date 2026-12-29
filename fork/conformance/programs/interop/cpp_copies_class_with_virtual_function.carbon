// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: RUN-FAIL a virtual call in Carbon crashes on an object that C++ has copied, if the root of the class is a Carbon class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//

import Core library "io";
import Cpp;

base class Dog {
  var bones: i32;
  virtual fn Get(self) -> i32 { return self.bones; }
}

fn CallGet(dog: Dog*) -> i32 { return dog->Get(); }

inline Cpp '''c++
inline int CopyAndGet(const Carbon::Dog& dog) {
  Carbon::Dog copy = dog;
  return Carbon::CallGet(&copy);
}
''';

fn Run() {
  var dog: Dog = {.bones = 4};
  Core.Print(Cpp.CopyAndGet(dog));
}
