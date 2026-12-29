// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   4
//   10
//   20
//   11
//   20
//   5
//   6
//   7
//   8
//   30
//   40
//
// Classes and functions with the same name in different functions, or in
// different blocks of one function, are different ones. So are the specifics of
// a generic function or class that have them as arguments.

import Core library "io";

interface Named {
  fn Name(self) -> i32;
}
fn GetName[T: Named](x: T) -> i32 { return x.(Named.Name)(); }

base class Shape {
  virtual fn Sides(unused self) -> i32 { return 0; }
}
fn CountSides(shape: Shape*) -> i32 { return shape->Sides(); }

class Tagged(T: Core.Destroy) {
  var value: T;
  var tag: i32;
  fn Tag(self) -> i32 { return self.tag; }
}

fn Block(first: bool) -> i32 {
  if (first) {
    class Local { fn Get() -> i32 { return 1; } }
    return Local.Get();
  }
  class Local;
  class Local { fn Get() -> i32 { return 2; } }
  return Local.Get();
}

fn Function() -> i32 {
  fn Local() -> i32 { return 3; }
  return Local();
}

// The classes in the functions of `A` and `B` have a static member, an impl, a
// virtual function, or a size of their own.
class A {
  fn Next() -> i32 {
    class Local { static var next: i32 = 10; }
    let result: i32 = Local.next;
    ++Local.next;
    return result;
  }
  fn Name() -> i32 {
    class Local {
      impl as Named { fn Name(unused self) -> i32 { return 5; } }
    }
    let local: Local = {};
    return GetName(local);
  }
  fn Sides() -> i32 {
    class Local {
      extend base: Shape;
      override fn Sides(unused self) -> i32 { return 7; }
    }
    var local: Local = {.base = {}};
    return CountSides(&local);
  }
  fn Tag() -> i32 {
    class Local { var a: i32; }
    let tagged: Tagged(Local) = {.value = {.a = 1}, .tag = 30};
    return tagged.Tag();
  }
}

class B {
  fn Function() -> i32 {
    fn Local() -> i32 { return 4; }
    return Local();
  }
  fn Next() -> i32 {
    class Local { static var next: i32 = 20; }
    return Local.next;
  }
  fn Name() -> i32 {
    class Local {
      impl as Named { fn Name(unused self) -> i32 { return 6; } }
    }
    let local: Local = {};
    return GetName(local);
  }
  fn Sides() -> i32 {
    class Local {
      extend base: Shape;
      override fn Sides(unused self) -> i32 { return 8; }
    }
    var local: Local = {.base = {}};
    return CountSides(&local);
  }
  fn Tag() -> i32 {
    class Local { var a: i64; var b: i64; }
    let tagged: Tagged(Local) = {.value = {.a = 1, .b = 2}, .tag = 40};
    return tagged.Tag();
  }
}

fn Run() -> i32 {
  Core.Print(Block(true));
  Core.Print(Block(false));
  Core.Print(Function());
  Core.Print(B.Function());
  Core.Print(A.Next());
  Core.Print(B.Next());
  Core.Print(A.Next());
  Core.Print(B.Next());
  Core.Print(A.Name());
  Core.Print(B.Name());
  Core.Print(A.Sides());
  Core.Print(B.Sides());
  Core.Print(A.Tag());
  Core.Print(B.Tag());
  return 0;
}
