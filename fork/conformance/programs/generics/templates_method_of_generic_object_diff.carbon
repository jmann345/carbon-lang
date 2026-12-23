// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
//
// Differential pair: templates_method_of_generic_object_diff.diff.cpp does the
// same in C++. A template method of a checked generic class calls template
// methods of objects whose type depends on the class's parameter: a field, a
// local variable, an object behind a pointer, a temporary, an element of an
// array, a base class part, and a method of an interface. The class is used
// with two types.

import Core library "io";

interface Count {
  fn Bump(ref self, n: i32) -> i32;
}

impl i32 as Count {
  fn Bump(ref self, n: i32) -> i32 { self += n; return self; }
}

impl bool as Count {
  fn Bump(ref self, n: i32) -> i32 { self = not self; return n; }
}

base class Total(T: Core.Copy) {
  fn Add[template U: type](ref self, x: U) -> i32 {
    self.total += x;
    return self.total;
  }
  fn With[template U: type](self, x: U) -> i32 { return self.total + x; }

  var last: T;
  var total: i32;
}

class Named(T: Core.Copy) {
  extend base: Total(T);
  var id: i32;
}

class Owner(T: Core.Copy & Core.Destroy & Count) {
  fn Field[template U: type](ref self, x: U) -> i32 {
    return self.sum.Add(x) * 100 + self.sum.With(x);
  }
  fn Local[template U: type](self, x: U) -> i32 {
    var local: Total(T) = {.last = self.sum.last, .total = 10};
    let first: i32 = local.Add(x);
    return first * 100 + local.With(x);
  }
  fn Pointer[template U: type](ref self, x: U) -> i32 {
    let p: Total(T)* = &self.sum;
    return p->Add(p->Add(x));
  }
  fn Temporary[template U: type](self, x: U) -> i32 {
    return ({.last = self.sum.last, .total = 20} as Total(T)).Add(x);
  }
  fn Elements[template U: type](self, x: U) -> i32 {
    var elements: array(Total(T), 2) = ({.last = self.sum.last, .total = 1},
                                        {.last = self.sum.last, .total = 2});
    var result: i32 = 0;
    for (i: i32 in Core.Range(2)) {
      result = result * 100 + elements[i].Add(x);
    }
    return result;
  }
  fn Base[template U: type](self, x: U) -> i32 {
    var named: Named(T) = {.base = {.last = self.sum.last, .total = 3},
                           .id = 5};
    return named.Add(x) * 100 + named.With(named.id);
  }
  fn Interface[template U: type](ref self, x: U) -> i32 {
    return self.sum.last.(Count.Bump)(x);
  }

  var sum: Total(T);
}

fn CallAll(generic T: Core.Copy & Core.Destroy & Count, last: T, x: i32) {
  var owner: Owner(T) = {.sum = {.last = last, .total = x}};
  Core.Print(owner.Field(x));
  Core.Print(owner.Local(x));
  Core.Print(owner.Pointer(x));
  Core.Print(owner.Temporary(x));
  Core.Print(owner.Elements(x));
  Core.Print(owner.Base(x));
  Core.Print(owner.Interface(x));
  Core.Print(owner.sum.total);
}

fn Run() {
  CallAll(i32, 40 as i32, 7);
  CallAll(bool, true, 8);
}
