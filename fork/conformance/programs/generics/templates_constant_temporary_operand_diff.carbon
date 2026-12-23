// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
//
// Differential pair: templates_constant_temporary_operand_diff.diff.cpp does the
// same in C++. In a template, an operation on a temporary object is performed
// for each specific. It works on the object that the specific makes, also if
// the value of the object is a constant: what a method writes is what the
// destructor sees, and each object is destroyed once. The object depends on the
// template's parameter, or on a parameter of an enclosing checked generic class,
// or on none, and the operation is a method, a template method, a method of an
// interface that the template gets as an argument, or one of a field. Each
// function is used with two arguments.

import Core library "io";

interface Update {
  fn Go(ref self) -> i32;
}

interface Read {
  fn Go(self) -> i32;
}

class Counter {
  var n: i32;
  fn Increment(ref self) -> i32 {
    self.n += 1;
    return self.n;
  }
  fn Add[template T: type](ref self, x: T) -> i32 {
    self.n += x;
    return self.n;
  }
  fn Get(self) -> i32 { return self.n; }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.n); }
  }
  impl as Update {
    fn Go(ref self) -> i32 {
      self.n += 10;
      return self.n;
    }
  }
  impl as Read {
    fn Go(self) -> i32 { return self.n; }
  }
}

impl i32 as Update {
  fn Go(ref self) -> i32 {
    self += 20;
    return self;
  }
}

impl i32 as Read {
  fn Go(self) -> i32 { return self; }
}

class Pair {
  var counters: (Counter, Counter);
}

eval fn Make(n: i32) -> Counter { return {.n = n}; }

// The object depends on the template's parameter.
fn OfTemplate(template N: i32) {
  Core.Print(({.n = N} as Counter).Increment());
  Core.Print(({.n = N} as Counter).Get());
  Core.Print(({.n = N} as Counter).Add(N));
  Core.Print(({.counters = ({.n = N}, {.n = 5})} as Pair)
                 .counters.1.Increment());
  Core.Print(Make(N).Increment());
}

// The operation depends on it, and the object does not.
fn OfOther(template I: type) {
  Core.Print(({.n = 6} as Counter).(I.Go)());
  Core.Print(({.n = 7} as Counter).n.(I.Go)());
  Core.Print(Make(8).(I.Go)());
}

// The object depends on a checked generic parameter.
fn OfGeneric(generic N: i32) {
  Core.Print(({.n = N} as Counter).Increment());
  Core.Print(({.n = N} as Counter).Get());
}

// The object depends on a checked generic parameter, and the operation on a
// template parameter.
class Outer(N: i32) {
  fn AddTo[template T: type](x: T) {
    Core.Print(({.n = N} as Counter).Add(x));
  }
  fn Call(template I: type) {
    Core.Print(({.n = N} as Counter).(I.Go)());
    Core.Print(({.n = N} as Counter).n.(I.Go)());
  }
}

fn Run() {
  OfTemplate(1);
  OfTemplate(2);
  Core.Print(1000);
  OfOther(Update);
  OfOther(Read);
  Core.Print(2000);
  OfGeneric(3);
  OfGeneric(4);
  Core.Print(3000);
  Outer(30).AddTo(5 as i32);
  Outer(40).AddTo(6 as i32);
  Outer(30).Call(Update);
  Outer(40).Call(Read);
}
