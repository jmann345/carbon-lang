// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   21
//   20
//   -20
//   3
//   9
//   24
//   30
//
// C++ uses a class that is a member of another class. If C++ only passes pointers
// to it on, the enclosing class can have something that has no C++ type.

import Core library "io";
import Cpp;

class Outer {
  base class Inner {
    var i: i32;
    fn Get(self: Self) -> i32 { return self.i; }
    fn Three() -> i32 { return 3; }
    impl as Core.Negate where .Result = i32 {
      fn Op(self: Self) -> i32 { return -self.i; }
    }
    class Deep {
      var d: i32;
    }
  }
  var inner: Inner;
}

fn Make(i: i32) -> Outer.Inner { return {.i = i}; }
fn Add(p: Outer.Inner*, n: i32) { p->i += n; }
fn MakeDeep(d: i32) -> Outer.Inner.Deep { return {.d = d}; }

class OuterWithTuple {
  var pair: (i32, i32);
  class Inner { var i: i32; }
}
var inner_with_tuple: OuterWithTuple.Inner = {.i = 30};
fn Find() -> OuterWithTuple.Inner* { return &inner_with_tuple; }
fn Read(p: OuterWithTuple.Inner*) -> i32 { return p->i; }

inline Cpp '''
using Inner = decltype(Carbon::Make(0));
int UseAdd() { Inner inner = Carbon::Make(20); Carbon::Add(&inner, 1); return inner.i; }
int UseGet() { return Carbon::Make(20).Get(); }
int UseNegate() { return -Carbon::Make(20); }
int UseThree() { return Inner::Three(); }
int UseDeep() { return Carbon::MakeDeep(9).d; }
struct Derived : Inner { int Sum() const { return Get() + i; } };
int UseDerived() { Derived d; d.i = 12; return d.Sum(); }
int UsePointer() { return Carbon::Read(Carbon::Find()); }
''';

fn Run() -> i32 {
  Core.Print(Cpp.UseAdd());
  Core.Print(Cpp.UseGet());
  Core.Print(Cpp.UseNegate());
  Core.Print(Cpp.UseThree());
  Core.Print(Cpp.UseDeep());
  Core.Print(Cpp.UseDerived());
  Core.Print(Cpp.UsePointer());
  return 0;
}
