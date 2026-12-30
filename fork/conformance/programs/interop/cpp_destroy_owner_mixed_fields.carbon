// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   90
//   8
//   7
//   12
//   0
//   90
//   8
//   6
//   12
//
// The Carbon array has its own operation. The native resource and the
// Carbon sibling each have a destructor. C++ changes the live resource
// so its destructor must see 6. The owner runs first, followed by each
// field exactly once in reverse declaration order.

import Core library "io";
import Cpp;

fn Note(n: i32) { Core.Print(n); }

inline Cpp '''c++
struct Resource {
  int id;
  explicit Resource(int id) : id(id) {}
  ~Resource() { Carbon::Note(id); }
};
''';

class Item { var n: i32; }
impl array(Item, 2) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(10 * self[0].n + self[1].n); }
}

class Peer {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.n); } }
}

class Owner(T: type) {
  var items: array(Item, 2);
  var resource: T;
  var peer: Peer;
  impl as Core.DestroyImpl { fn Op(ref unused self) { Core.Print(90); } }
}

fn Make() -> Owner(Cpp.Resource) {
  return {.items = ({.n = 1}, {.n = 2}), .resource = Cpp.Resource.Resource(7),
          .peer = {.n = 8}};
}

fn InCarbon() { var unused x: Owner(Cpp.Resource) = Make(); }

inline Cpp '''c++
inline void InCpp() {
  auto x = Carbon::Make();
  x.resource.id = 6;
}
''';

fn Run() {
  InCarbon();
  Core.Print(0);
  Cpp.InCpp();
}
