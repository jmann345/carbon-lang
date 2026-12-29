// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   60
//   10
//   30
//   7
//   8
//
// C++ uses pointers to Carbon classes that it only knows by name, as it does with
// its own (docs/design/interoperability/philosophy_and_goals.md, "Incomplete
// types"). A call with such a pointer looks for functions next to the class, and
// asks whether the class is complete, but that is no error.

import Core library "io";
import library "ticket";
import Cpp;

// Defined below, after the C++ code that uses it.
class Node;
fn NextOf(n: Node*) -> Node*;

inline Cpp '''c++
#include <vector>

inline bool IsSet(Carbon::Ticket* t) { return t != nullptr; }

template <class T>
int Count(const std::vector<T*>& items) {
  int n = 0;
  for (T* item : items) {
    n += IsSet(item);
  }
  return n;
}

inline bool IsCheaper(Carbon::Ticket* a, Carbon::Ticket* b) {
  return Carbon::Price(a) < Carbon::Price(b);
}

struct Summary {
  int count = 0;
  int sum = 0;
  Carbon::Ticket* cheapest = nullptr;
  Carbon::Ticket* dearest = nullptr;
};

inline Summary Summarize() {
  std::vector<Carbon::Ticket*> tickets;
  tickets.push_back(Carbon::Issue(20));
  tickets.push_back(Carbon::Issue(10));
  tickets.push_back(Carbon::Issue(30));
  Summary s;
  s.count = Count(tickets);
  s.cheapest = s.dearest = tickets[0];
  for (Carbon::Ticket* t : tickets) {
    s.sum += Carbon::Price(t);
    if (IsCheaper(t, s.cheapest)) {
      s.cheapest = t;
    }
    if (IsCheaper(s.dearest, t)) {
      s.dearest = t;
    }
  }
  return s;
}

inline Carbon::Node* Skip(Carbon::Node* n, int count) {
  return count == 0 ? n : Skip(Carbon::NextOf(n), count - 1);
}
''';

class Node {
  var value: i32;
  var next: Core.Optional(Node*);
}

fn NextOf(n: Node*) -> Node* { return n->next.Get(); }

// C++ sees the fields from here on.
inline Cpp '''c++
inline int ValueAfter(Carbon::Node* n, int count) {
  return Skip(n, count)->value;
}
''';

fn Run() {
  var s: Cpp.Summary = Cpp.Summarize();
  Core.Print(s.count);
  Core.Print(s.sum);
  Core.Print(Price(s.cheapest.Get()));
  Core.Print(Price(s.dearest.Get()));

  var third: Node = {.value = 8, .next = Core.Optional(Node*).None()};
  var second: Node = {.value = 7, .next = Core.Optional(Node*).Some(&third)};
  var first: Node = {.value = 6, .next = Core.Optional(Node*).Some(&second)};
  Core.Print(Cpp.ValueAfter(&first, 1));
  Core.Print(Cpp.ValueAfter(&first, 2));
}
