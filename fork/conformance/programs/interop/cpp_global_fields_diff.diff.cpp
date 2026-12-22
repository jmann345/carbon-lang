// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential C++ equivalent of cpp_global_fields_diff.carbon: the same
// declarations, reads and writes. printf("%d\n", ...) prints what Core.Print
// does.

#include <cstdint>
#include <cstdio>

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

namespace {

auto Print(int value) -> void { std::printf("%d\n", value); }

auto Increment(int* p) -> void { *p += 1; }

}  // namespace

auto main() -> int {
  Print(rect.lo.x);
  Print(rect.lo.y);
  Print(rect.hi.x);
  Print(rect.hi.y);
  Print(rect.tags[0]);
  Print(rect.tags[2]);
  Print(record.count);
  Print(tile.id);
  Print(tile.rank);
  Print(tile.lo.y);
  Print(tile.hi.x);
  Print(tile.tags[1]);
  Print(tile.color);
  Print(word.low);
  Print(pair.first);
  Print(pair.second);
  Print(points[1].y);
  Print(limit.y);
  Print(origin.y);
  Print(config::size.y);
  Print(Screen::cursor.line);
  Print(Screen::corner.y);
  Print(record.kind);
  Print(record.code);
  if (record.active) {
    Print(1);
  }

  rect.lo.y = 1;
  rect.hi.y += 2;
  rect.tags[1] = 3;
  Increment(&rect.tags[2]);
  Print(RectDigest());
  tile.rank = 4;
  tile.hi.x = 5;
  Increment(&tile.color);
  Print(TileDigest());
  record.code = 6;
  record.active = false;
  record.count = 7;
  Print(RecordDigest());

  Print(rect.hi.Sum());
  Point copy = tile.hi;
  copy.y += 1;
  Print(copy.Sum());
  Print(tile.hi.Sum());
  return 0;
}
