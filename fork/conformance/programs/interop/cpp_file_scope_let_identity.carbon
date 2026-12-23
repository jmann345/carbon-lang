// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   4
//   5
//   30
//   5
//   12
//   8
//   7
//   6
//
// A `let` at file scope refers to a C++ object and does not copy its bytes. A
// `Pinned` object knows its own address, as the end node of a `std::map` does,
// so `Pinned::Get` returns -1 for a copy of the bytes.

import Core library "io";
import Cpp library "<map>";
import Cpp library "<string>";
import Cpp inline '''c++
struct Pinned {
  explicit Pinned(int id) : id(id), self(this) {}
  Pinned(const Pinned& other) : id(other.id), self(this) {}
  int Get() const { return self == this ? id : -1; }
  int id;
  const Pinned* self;
};
inline Pinned MakePinned(int id) { return Pinned(id); }
inline const Pinned& GetPinned() {
  static Pinned pinned(5);
  return pinned;
}

inline std::map<int, int> MakeMap() { return {{1, 10}, {2, 20}}; }
inline int Sum(const std::map<int, int>& map) {
  int sum = 0;
  for (const auto& [key, value] : map) {
    sum += value;
  }
  return sum;
}
inline std::string MakeString() { return "short"; }

struct Shape {
  virtual ~Shape() = default;
  virtual int Area() const = 0;
};
struct Box : Shape {
  explicit Box(int area) : area(area) {}
  int Area() const override { return area; }
  int area;
};
inline Box MakeBox(int area) { return Box(area); }

struct View { const Pinned* pinned; };
inline View MakeView(const Pinned& pinned) { return View{&pinned}; }
inline int GetViewed(const View& view) { return view.pinned->Get(); }

struct Block { int first; int rest[7]; };
inline thread_local int counter = 7;
inline thread_local Block block = {6, {}};
''';

let pinned: Cpp.Pinned = Cpp.MakePinned(1);
let pinned_in_tuple: (Cpp.Pinned, i32) = (Cpp.MakePinned(2), 100);
var variable: Cpp.Pinned = Cpp.MakePinned(3);
let of_variable: Cpp.Pinned = variable;
let pinned_in_struct: {.p: Cpp.Pinned} = {.p = Cpp.MakePinned(4)};
let of_element: Cpp.Pinned = pinned_in_struct.p;
let of_reference: Cpp.Pinned = Cpp.GetPinned();

let map: Cpp.std.map(i32, i32) = Cpp.MakeMap();
let string: Cpp.std.string = Cpp.MakeString();
let shape: Cpp.Shape = Cpp.MakeBox(12);

// The variable holds the address of an object that its initializer created.
var view: Cpp.View = Cpp.MakeView(Cpp.MakePinned(8));

// The address of an object of a thread is found when the program runs.
let ref counter: i32 = Cpp.counter;
let block: Cpp.Block = Cpp.block;

fn Run() -> i32 {
  Core.Print(pinned.Get());
  Core.Print(pinned_in_tuple.0.Get());
  Core.Print(of_variable.Get());
  Core.Print(of_element.Get());
  Core.Print(of_reference.Get());
  Core.Print(Cpp.Sum(map));
  Core.Print(string.size() as i32);
  Core.Print(shape.Area());
  Core.Print(Cpp.GetViewed(view));
  Core.Print(counter);
  Core.Print(block.first);
  return 0;
}
