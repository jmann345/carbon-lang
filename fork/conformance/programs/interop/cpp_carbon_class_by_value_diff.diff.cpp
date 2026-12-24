// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// The C++ side of cpp_carbon_class_by_value_diff.carbon: the same functions,
// with C++ classes in place of the Carbon ones.

#include <cstdio>
#include <functional>
#include <string>
#include <utility>
#include <vector>

struct Tracked {
  inline static int made, copied, moved, gone, wrong_address;
  Tracked* self;
  int id;
  explicit Tracked(int id) : self(this), id(id) { ++made; }
  Tracked(const Tracked& other) : self(this), id(other.id) {
    ++copied;
    wrong_address += other.self != &other;
  }
  Tracked(Tracked&& other) : self(this), id(other.id) {
    ++moved;
    wrong_address += other.self != &other;
  }
  Tracked& operator=(const Tracked& other) {
    id = other.id;
    return *this;
  }
  ~Tracked() {
    ++gone;
    wrong_address += self != this;
  }
};

inline void Show(const char* what, int value) {
  std::printf("%s: %d, made %d copied %d moved %d gone %d wrong %d\n", what,
              value, Tracked::made, Tracked::copied, Tracked::moved,
              Tracked::gone, Tracked::wrong_address);
}

// How many objects are still there. A call from Carbon can move an object once
// more than C++ does.
inline void ShowRest() {
  std::printf("rest %d wrong %d\n",
              Tracked::made + Tracked::copied + Tracked::moved - Tracked::gone,
              Tracked::wrong_address);
}

inline std::string LongText() {
  return "a string that is too long to be stored in the object";
}

namespace Classes {
struct Point {
  int x, y;
};
struct Named {
  Point place;
  Tracked tracked;
};
struct Shape {
  Tracked tracked;
};
struct Circle : Shape {
  int radius;
};
template <typename T>
struct BoxOf {
  int n;
  T item;
};
using Box = BoxOf<Tracked>;
struct Text {
  std::string text;
};

inline Named MakeNamed(int n) { return {{n, n}, Tracked(n)}; }
inline Circle MakeCircle(int n) { return {{Tracked(n)}, n}; }
inline Box MakeBox(int n) { return {n, Tracked(n)}; }
inline Text MakeText() { return {LongText()}; }
inline int IdOf(Named named) { return named.tracked.id; }
}  // namespace Classes

using namespace Classes;

inline int TakeNamed(Named named) { return named.tracked.id + named.place.y; }
inline int TakeCircle(Circle circle) { return circle.tracked.id; }
inline int TakeBox(Box box) { return box.item.id; }
inline Named Pass(Named named) { return named; }
inline Box Later(int n) {
  Box box = MakeBox(n);
  box.n = 1;
  return box;
}
inline int Double(Text text) {
  text.text += text.text;
  return static_cast<int>(text.text.size());
}
struct Taker {
  virtual int Take(Named named) { return named.tracked.id; }
  virtual ~Taker() {}
};
struct LoudTaker : Taker {
  int Take(Named named) override { return named.tracked.id + 100; }
};
inline void Calls() {
  Show("function", TakeNamed(MakeNamed(1)));
  Show("derived", TakeCircle(MakeCircle(2)));
  Show("generic", TakeBox(MakeBox(3)));
  Show("result", Pass(MakeNamed(4)).tracked.id);
  Show("named result", Later(5).item.id);
  int (*pointer)(Named) = &TakeNamed;
  Show("pointer", pointer(MakeNamed(6)));
  std::function<int(Named)> function = [](Named n) { return n.tracked.id; };
  Show("std::function", function(MakeNamed(7)));
  LoudTaker loud;
  Taker& taker = loud;
  Show("virtual", taker.Take(MakeNamed(8)));
  Show("parameter", IdOf(MakeNamed(9)));
  {
    std::vector<Named> names;
    for (int i = 0; i < 3; ++i) {
      names.push_back(MakeNamed(i));
    }
    Show("vector", TakeNamed(names[2]));
  }
  Show("end of vector", 0);
  std::printf("%d\n", Double(MakeText()));
}

int main() {
  Calls();
  std::printf("%d\n", TakeNamed(MakeNamed(1)));
  std::printf("%d\n", TakeCircle(MakeCircle(2)));
  std::printf("%d\n", TakeBox(MakeBox(3)));
  std::printf("%d\n", TakeNamed(Pass(MakeNamed(4))));
  std::printf("%d\n", Double(MakeText()));
  ShowRest();
}
