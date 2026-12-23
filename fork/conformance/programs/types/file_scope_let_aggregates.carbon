// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   123
//   123
//   123
//   123
//   12
//   1234
//   12
//   123
//   123
//   123
//   123
//   12
//   12
//   123
//   1234
//   12
//   12
//   12
//
// A `let` at file scope or in a class has the value of its initializer for the
// whole run of the program, whatever its type is: tuples, structs, arrays,
// adapters and `Core.Optional`, nested in each other, with and without a class.
// The value is the same as that of a local `let`. Each line of the output has
// the values of one `let`, or of the `let`s of one pattern, in order: they are
// the numbers from 1.

import Core library "io";

class C {
  var id: i32;
  var other: i64;
}

fn MakeC(id: i32) -> C { return {.id = id, .other = 100}; }
fn Id(n: i32) -> i32 { return n; }
fn MakePair(n: i32) -> (C, i32) { return (MakeC(n), n + 1); }

// Initializers that run at the start of the program.
let nested_tuple: ((i32, i32), i32) = ((Id(1), 2), 3);
let nested_struct: {.a: {.x: i32, .y: i32}, .b: i32} =
    {.a = {.x = 1, .y = Id(2)}, .b = 3};
let nested_class: ((C, i32), i32) = ((MakeC(1), 2), 3);
let array_in_tuple: (array(i32, 2), i32) = ((Id(1), 2), 3);
let one_tuple: (C,) = (MakeC(1),);
let one_struct: {.c: C} = {.c = MakeC(2)};
let deep: (((C, i32), i32), (C,)) = (((MakeC(1), 2), 3), (MakeC(4),));
let from_function: (C, i32) = MakePair(1);
let (first: (C, i32), last: i32) = (MakePair(1), 3);
let {.x = left: (C, i32), .y = right: {.c: C}} =
    {.x = MakePair(1), .y = {.c = MakeC(3)}};

// Values of other bindings and of variables.
var variable: ((C, i32), C) = (MakePair(1), MakeC(3));
let whole: ((C, i32), C) = variable;
let element: (C, i32) = variable.0;
let again: ((C, i32), i32) = (element, 3);

// Initializers that are constants.
let constant_tuple: (C, i32) = ({.id = 1, .other = 100}, 2);
let constant_array: (array(i32, 2), C) = ((1, 2), {.id = 3, .other = 100});
let constant_deep: ((C, i32), (i32, (C,))) =
    (({.id = 1, .other = 100}, 2), (3, ({.id = 4, .other = 100},)));

class PairAdapter { adapt (C, i32); }
let adapted: PairAdapter = MakePair(1) as PairAdapter;

let optional: (Core.Optional(i32), i32) = (Core.Optional(i32).Some(1), 2);

class Scope {
  let pair: (C, i32) = (MakeC(1), 2);
  fn First() -> i32 { return pair.0.id; }
}

// Writes over the stack that the initializers used.
fn UseStack(n: i32) -> i32 {
  var values: array(i32, 8) = (n, n, n, n, n, n, n, n);
  return values[n];
}

fn Three(a: i32, b: i32, c: i32) { Core.Print(a * 100 + b * 10 + c); }
fn Four(a: i32, b: i32, c: i32, d: i32) {
  Core.Print(a * 1000 + b * 100 + c * 10 + d);
}

fn Run() -> i32 {
  if (UseStack(7) != 7) { return 1; }

  Three(nested_tuple.0.0, nested_tuple.0.1, nested_tuple.1);
  Three(nested_struct.a.x, nested_struct.a.y, nested_struct.b);
  Three(nested_class.0.0.id, nested_class.0.1, nested_class.1);
  Three(array_in_tuple.0[0], array_in_tuple.0[1], array_in_tuple.1);
  Three(0, one_tuple.0.id, one_struct.c.id);
  Four(deep.0.0.0.id, deep.0.0.1, deep.0.1, deep.1.0.id);
  Three(0, from_function.0.id, from_function.1);
  Three(first.0.id, first.1, last);
  Three(left.0.id, left.1, right.c.id);
  Three(whole.0.0.id, whole.0.1, whole.1.id);
  Three(again.0.0.id, again.0.1, again.1);
  Three(0, element.0.id, element.1);

  Three(0, constant_tuple.0.id, constant_tuple.1);
  Three(constant_array.0[0], constant_array.0[1], constant_array.1.id);
  Four(constant_deep.0.0.id, constant_deep.0.1, constant_deep.1.0,
       constant_deep.1.1.0.id);

  Three(0, (adapted as (C, i32)).0.id, (adapted as (C, i32)).1);
  Three(0, optional.0.Get(), optional.1);
  Three(0, Scope.First(), Scope.pair.1);
  return 0;
}
