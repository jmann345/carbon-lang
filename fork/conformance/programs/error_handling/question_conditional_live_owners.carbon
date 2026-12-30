// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   9
//   1
//   2
//   3
//   14
//   -3
//   -2
//   -1
//   41
//   1
//   2
//   3
//   14
//   24
//   -3
//   -2
//   -1
//   41
//   1
//   2
//   3
//   14
//   24
//   104
//   -3
//   -2
//   -1
//   1
//   22
//   -1
//   41
//   1
//   2
//   13
//   23
//   103
//   -2
//   -1
//   1
//   22
//   202
//   -1
//   51
//   -9
//   0
//
// Owner 9 lives across calls. The first argument converts to owner 1.
// The selected arm makes 2 and may copy 9 to make 3. The two probes
// print 10 or 20 plus the number of live owners. The first can exit before
// the arm has saved any addresses. The second can exit after it has.
// Round two skips the arm and must ignore addresses from round one.

import Core library "io";

class Owner {
  var id: i32;
  var live: i32*;
  impl as Core.Copy {
    fn Op(self) -> Self {
      ++*self.live;
      Core.Print(3);
      return {.id = 3, .live = self.live};
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      --*self.live;
      Core.Print(-self.id);
    }
  }
}
fn Make(id: i32, live: i32*) -> Owner {
  ++*live;
  Core.Print(id);
  return {.id = id, .live = live};
}
class Source { var live: i32*; }
impl Source as Core.ImplicitAs(Owner) {
  fn Convert(self) -> Owner { return Make(1, self.live); }
}

class Copied { fn Read(var x: Owner) -> bool { return x.id > 0; } }
class Borrowed { fn Read(x: Owner) -> bool { return x.id > 0; } }
fn Ready(x: Owner) -> bool { return x.id == 2; }
fn Both(a: bool, b: bool) -> bool { return a and b; }

fn Probe(live: i32*, tag: i32, ok: bool) -> Core.Optional(bool) {
  Core.Print(tag + (*live));
  if (ok) { return Core.Optional(bool).Some(true); }
  return Core.Optional(bool).None();
}
fn Take(x: Owner, selected: bool, unused done: bool) {
  if (selected) {
    Core.Print(100 + (*x.live));
  } else {
    Core.Print(200 + (*x.live));
  }
}

// The first probe can fail in the arm. The outer probe can fail on
// either iteration. Zero lets both iterations finish.
fn Attempt(template Reader: type, named: Owner, fail_at: i32)
    -> Core.Optional(bool) {
  let source: Source = {.live = named.live};
  var round: i32 = 0;
  while (round < 2) {
    ++round;
    Take(source,
         if round == 1
         then (Both(Ready(Make(2, named.live)), Reader.Read(named)) and
               Probe(named.live, 10, fail_at != 1)?)
         else false,
         Probe(named.live, 20, fail_at != (round + 1))?);
  }
  return Core.Optional(bool).Some(true);
}

fn Show(result: Core.Optional(bool), live: i32*) {
  if (result.HasValue()) {
    Core.Print(50 + (*live));
  } else {
    Core.Print(40 + (*live));
  }
}
fn Compare(live: i32*) {
  var named: Owner = Make(9, live);
  Show(Attempt(Copied, named, 1), live);
  Show(Attempt(Copied, named, 2), live);
  Show(Attempt(Copied, named, 3), live);
  Show(Attempt(Borrowed, named, 0), live);
}
fn Run() {
  var live: i32 = 0;
  Compare(&live);
  Core.Print(live);
}
