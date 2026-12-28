// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL a call that asks for the error supports only a scalar or void result
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -1
//   0
//   -1
//   0
//   4
//   0
//   4
//   0
//
// The constructor of the result throws after its member is made. C++ destroys
// the member, and no destructor of the class runs. It is the same for a call to
// the constructor.

import Core library "io";
import Cpp inline '''c++
struct Part {
  static inline int alive = 0;
  Part() { ++alive; }
  Part(const Part&) { ++alive; }
  ~Part() { --alive; }
};
struct Engine {
  Part part;
  int power;
  explicit Engine(int n) : power(n) { if (n < 0) throw 1; Part::alive += 100; }
  Engine(const Engine& o) : part(o.part), power(o.power) { Part::alive += 100; }
  ~Engine() { Part::alive -= 100; }
};
inline Engine Build(int n) { return Engine(n); }
''';

fn Use(n: i32, call_constructor: bool) -> Core.Result(i32, Cpp.Exception) {
  if (call_constructor) {
    let engine: Cpp.Engine = Cpp.Engine.Engine(n)?;
    return Core.Result(i32, Cpp.Exception).Success(engine.power);
  }
  let engine: Cpp.Engine = Cpp.Build(n)?;
  return Core.Result(i32, Cpp.Exception).Success(engine.power);
}
fn Report(n: i32, call_constructor: bool) {
  match (Use(n, call_constructor)) {
    case .Success(power: i32) => { Core.Print(power); }
    case .Failure(unused e: Cpp.Exception) => { Core.Print(-1); }
  }
  Core.Print(Cpp.Part.alive);
}
fn Run() -> i32 {
  Report(-4, false);
  Report(-4, true);
  Report(4, false);
  Report(4, true);
  return 0;
}
