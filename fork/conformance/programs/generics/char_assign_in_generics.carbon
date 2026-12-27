// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Operator overloading
// EXPECT-EXIT: 0
//
// `Core.Char` implements `Core.AssignWith` for itself and for each type that
// converts to it implicitly, so it satisfies `Core.Assign`, and gets the
// default compound assignment, in checked generic code too
// (docs/design/assignment.md, "Built-in types" and "Defaults").

fn Set[T: Core.Assign](ref a: T, b: T) { a = b; }

fn Inc[T: Core.AddAssignWith(i32)](ref a: T) { a += 1 as i32; }

class CharLike {
  impl as Core.ImplicitAs(char) {
    fn Convert(unused self) -> char { return 'x'; }
  }
}

fn SetFrom[T: Core.AssignWith(CharLike)](ref a: T) {
  let cl: CharLike = {};
  a = cl;
}

fn Run() -> i32 {
  var c: char = 'a';
  let d: char = 'm';
  Set(ref c, d);
  if (c != 'm') { return 1; }
  c = 'a';
  Inc(ref c);
  Inc(ref c);
  if (c != 'c') { return 2; }
  SetFrom(ref c);
  if (c != 'x') { return 3; }
  return 0;
}
