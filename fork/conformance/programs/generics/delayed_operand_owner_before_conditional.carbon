// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   111
//   123456
//   200
//   1256
//   221
//   123456
//   0
//   0
//   100
//   1256
//   111
//   123456
//   200
//   1256
//   221
//   123456
//   0
//   0
//   100
//   1256
//
// Accessing the field keeps its owner (1) alive. The conversion creates
// a separate parameter (2) before the optional C++ object (3). Take reads
// the live count in its units digit. Destruction records 4, 5 and 6 in
// reverse order, skipping 4 if the C++ object was never made.

import Core library "io";
import Cpp inline '''c++
inline int events = 0;
inline int current = 0;
inline int live = 0;
inline void Note(int step, int id) {
  if (step == 1) current = id;
  events = 10 * events + (current == id ? step : 9);
}
struct Ticket {
  int id;
  explicit Ticket(int n) : id(n) { ++live; Note(3, id); }
  Ticket(const Ticket&) = delete;
  ~Ticket() { --live; Note(4, id); }
};
inline int Read(const Ticket& ticket) { return ticket.id; }
inline int Live() { return live; }
inline int Trace() {
  int result = events;
  events = 0;
  return result;
}
''';

class Key { var id: i32; }
class Owner {
  var key: Key;
  impl as Core.DestroyImpl { fn Op(ref self) { Cpp.Note(6, self.key.id); } }
}
fn Make(id: i32) -> Owner {
  Cpp.Note(1, id);
  return {.key = {.id = id}};
}

class Target {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Cpp.Note(5, self.id); } }
}
impl Key as Core.ImplicitAs(Target) {
  fn Convert(self) -> Target {
    Cpp.Note(2, self.id);
    return {.id = self.id};
  }
}
fn Take(var x: Target, n: i32) -> i32 {
  return 100 * x.id + 10 * n + Cpp.Live();
}

interface Number { fn Id() -> i32; }
class One { fn Id() -> i32 { return 1; } }
class Two { fn Id() -> i32 { return 2; } }
impl One as Number { fn Id() -> i32 { return One.Id(); } }
impl Two as Number { fn Id() -> i32 { return Two.Id(); } }

fn Checked[T: Number](unused tag: T, skip: bool, omit: bool) {
  Core.Print(if skip then 0 else
      Take(Make(T.(Number.Id)()).key,
           if omit then 0 else Cpp.Read(Cpp.Ticket.Ticket(T.(Number.Id)()))));
  Core.Print(Cpp.Trace());
}

fn Delayed[template T: type](unused tag: T, skip: bool, omit: bool) {
  Core.Print(if skip then 0 else
      Take(Make(T.Id()).key,
           if omit then 0 else Cpp.Read(Cpp.Ticket.Ticket(T.Id()))));
  Core.Print(Cpp.Trace());
}

fn Run() {
  let a: One = {};
  let b: Two = {};
  Checked(a, false, false);
  Checked(b, false, true);
  Checked(b, false, false);
  Checked(a, true, false);
  Checked(a, false, true);
  Delayed(a, false, false);
  Delayed(b, false, true);
  Delayed(b, false, false);
  Delayed(a, true, false);
  Delayed(a, false, true);
}
