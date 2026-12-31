// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   1
//   98
//   0
//   6
//   53
//   3
//   9
//   98
//
// Carbon code can use a `constexpr` variable of C++ whatever its type is, also
// if Carbon has no constant with its value.

import Core library "io";
import Cpp inline '''c++
#include <string_view>

struct Point { int x; int y; };
inline int Nine() { return 9; }
inline constexpr int numbers[] = {5, 6, 7};

inline constexpr int number = 7;
inline constexpr bool yes = true;
inline constexpr const char* name = "abc";
inline constexpr const int* nothing = nullptr;
inline constexpr const int* second = numbers + 1;
inline constexpr Point point = {5, 3};
inline constexpr std::string_view view = "abc";
inline constexpr int (*function)() = Nine;
struct Holder { static constexpr const char* name = "abc"; };

inline int SecondLetter(const char* text) { return text[1]; }
inline int Read(const int* pointer) { return pointer ? *pointer : 0; }
inline int Join(Point p) { return p.x * 10 + p.y; }
inline int Size(std::string_view text) { return static_cast<int>(text.size()); }
inline int Call(int (*callee)()) { return callee(); }
''';

fn Run() {
  Core.Print(Cpp.number);
  Core.Print(if Cpp.yes then 1 else 0);
  Core.Print(Cpp.SecondLetter(Cpp.name));
  Core.Print(Cpp.Read(Cpp.nothing));
  Core.Print(Cpp.Read(Cpp.second));
  Core.Print(Cpp.Join(Cpp.point));
  Core.Print(Cpp.Size(Cpp.view));
  Core.Print(Cpp.Call(Cpp.function));
  let copy: auto = Cpp.Holder.name;
  Core.Print(Cpp.SecondLetter(copy));
}
