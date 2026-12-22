// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
//
// Differential pair: cpp_global_fields_diff.diff.cpp does the same in C++, with
// the same declarations. Carbon names the fields of C++ objects that exist
// before `Run`: at namespace scope, `const`, `constexpr`, static data members,
// a union and a template specialization, with nested classes, arrays, fields
// with padding before them and fields of a second base class. It reads each
// field, writes some of them, and takes the address of one; functions compiled
// by Clang then report where the writes went.

import Core library "io";

import Cpp inline '''c++
#include <cstdint>

struct Point {
  int x;
  int y;
  int Sum() const { return x * 100 + y; }
};
struct Rect {
  Point lo;
  Point hi;
  int tags[3];
};
struct Record {
  std::int8_t kind;
  double weight;
  std::int16_t code;
  bool active;
  int count;
};
struct Named {
  int id;
  int rank;
};
struct Tile : Named, Rect {
  int color;
};
union Word {
  std::int64_t whole;
  std::int32_t low;
};
template <typename T>
struct Pair {
  T first;
  T second;
};

inline Rect rect = {{10, 11}, {12, 13}, {14, 15, 16}};
inline Record record = {1, 2.5, 3, true, 4};
inline Tile tile = {{20, 21}, {{22, 23}, {24, 25}, {26, 27, 28}}, 29};
inline Word word = {30};
inline Pair<int> pair = {31, 32};
inline Point points[2] = {{33, 34}, {35, 36}};
inline const Point limit = {37, 38};
inline constexpr Point origin = {39, 40};
namespace config {
inline Point size = {41, 42};
}
struct Screen {
  struct Cursor {
    int column;
    int line;
  };
  inline static Cursor cursor = {43, 44};
  static constexpr Point corner = {45, 46};
};

inline int RectDigest() {
  return rect.lo.x + rect.lo.y * 10 + rect.hi.x * 100 + rect.hi.y * 1000 +
         rect.tags[0] * 10000 + rect.tags[1] * 100000 + rect.tags[2] * 1000000;
}
inline int TileDigest() {
  return tile.id + tile.rank * 10 + tile.lo.x * 100 + tile.lo.y * 1000 +
         tile.hi.x * 10000 + tile.hi.y * 100000 + tile.color * 1000000;
}
inline int RecordDigest() {
  return record.kind + static_cast<int>(record.weight * 2.0) * 10 +
         record.code * 100 + (record.active ? 1000 : 0) + record.count * 10000;
}
''';

fn Increment(p: i32*) { *p += 1; }

fn Run() -> i32 {
  Core.Print(Cpp.rect.lo.x);
  Core.Print(Cpp.rect.lo.y);
  Core.Print(Cpp.rect.hi.x);
  Core.Print(Cpp.rect.hi.y);
  Core.Print(Cpp.rect.tags[0]);
  Core.Print(Cpp.rect.tags[2]);
  Core.Print(Cpp.record.count);
  Core.Print(Cpp.tile.id);
  Core.Print(Cpp.tile.rank);
  Core.Print(Cpp.tile.lo.y);
  Core.Print(Cpp.tile.hi.x);
  Core.Print(Cpp.tile.tags[1]);
  Core.Print(Cpp.tile.color);
  Core.Print(Cpp.word.low);
  Core.Print(Cpp.pair.first);
  Core.Print(Cpp.pair.second);
  Core.Print(Cpp.points[1].y);
  Core.Print(Cpp.limit.y);
  Core.Print(Cpp.origin.y);
  Core.Print(Cpp.config.size.y);
  Core.Print(Cpp.Screen.cursor.line);
  Core.Print(Cpp.Screen.corner.y);
  Core.Print(Cpp.record.kind as i32);
  Core.Print(Cpp.record.code as i32);
  if (Cpp.record.active) { Core.Print(1); }

  // Each write must reach its own field and no other.
  Cpp.rect.lo.y = 1;
  Cpp.rect.hi.y += 2;
  Cpp.rect.tags[1] = 3;
  Increment(&Cpp.rect.tags[2]);
  Core.Print(Cpp.RectDigest());
  Cpp.tile.rank = 4;
  Cpp.tile.hi.x = 5;
  Increment(&Cpp.tile.color);
  Core.Print(Cpp.TileDigest());
  Cpp.record.code = 6;
  Cpp.record.active = false;
  Cpp.record.count = 7;
  Core.Print(Cpp.RecordDigest());

  // A field that is itself an object.
  Core.Print(Cpp.rect.hi.Sum());
  var copy: Cpp.Point = Cpp.tile.hi;
  copy.y += 1;
  Core.Print(copy.Sum());
  Core.Print(Cpp.tile.hi.Sum());
  return 0;
}
