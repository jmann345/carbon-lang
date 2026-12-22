// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL a constructor of an abstract C++ class cannot initialize the base of a Carbon class
// EXPECT-EXIT: 42
//
// A Carbon class extends a C++ class that has a pure virtual function,
// overrides the function, and C++ calls the override
// (docs/design/interoperability/README.md, "Accessing C++ classes, structs, and
// members"). An abstract class can be initialized as a base, for which its
// constructor's result has the partial class type (docs/design/classes.md,
// "Partial class type").

import Cpp inline '''c++
struct Job { virtual ~Job() {} virtual int Execute() = 0; };
inline int Start(Job& job) { return job.Execute(); }
''';

class Answer {
  extend base: Cpp.Job;
  override fn Execute(unused ref self) -> i32 { return 42; }
}

fn Run() -> i32 {
  var job: Answer = {.base = Cpp.Job.Job()};
  return Cpp.Start(ref job);
}
