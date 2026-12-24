// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   24
//   21
//   1
//
// C++ classes hold and extend a Carbon class that C++ cannot copy, because it has
// a `std::mutex`. The Carbon class has a function with its name that C++ cannot
// call. That is no error, because C++ constructs and copies no such object.

import Core library "io";
import Cpp inline '''c++
#include <mutex>
#include <type_traits>
inline std::mutex MakeMutex() { return std::mutex(); }
''';

class Limits;
base class Queue {
  var lock: Cpp.std.mutex;
  var length: i32;
  fn Queue(limits: Limits) -> Self;
}

inline Cpp '''c++
struct Service {
  Carbon::Queue queue;
};
struct NamedQueue : Carbon::Queue {
  int Twice() const { return 2 * length; }
};
template <typename T>
struct Holder {
  T value;
};

int Length(const Carbon::Queue& queue) { return queue.length; }
int ServiceLength(const Service& service) { return 20 + service.queue.length; }
int Add(Carbon::Queue& queue, int n) {
  std::lock_guard<std::mutex> guard(queue.lock);
  return queue.length += n;
}
bool CanDestroy() {
  return std::is_destructible_v<NamedQueue> &&
         std::is_destructible_v<Holder<Carbon::Queue>>;
}
int AsService(Carbon::Queue& queue) {
  return ServiceLength(reinterpret_cast<Service&>(queue));
}
''';

class Limits { var maximum: i32; }
fn Queue.Queue(limits: Limits) -> Self {
  return {.lock = Cpp.MakeMutex(), .length = limits.maximum};
}

fn Run() {
  var queue: Queue = Queue.Queue({.maximum = 4});
  Core.Print(Cpp.Length(queue));
  Core.Print(Cpp.AsService(ref queue));
  Core.Print(Cpp.Add(ref queue, 17));
  Core.Print(if Cpp.CanDestroy() then 1 else 0);
}
