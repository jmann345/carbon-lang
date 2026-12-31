// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-STDOUT:
//   6
//   70
//   6
//   6
//   8
//   8
//   8
//   8
//   3
//   0
//
// A conversion function that returns an object of a derived class, or a
// reference to one, converts to a base class that can't be copied, that is
// abstract, or that is virtual. The object is destroyed once.

import Core library "io";
import Cpp inline '''c++
struct Named { int id = 5; };
struct Unique {
  int key = 6;
  Unique() {}
  Unique(const Unique&) = delete;
};
struct Shape {
  int side = 7;
  virtual int Area() const = 0;
};
struct Tile : Named, Unique, Shape {
  int Area() const override { return side * 10; }
};
struct Weighed {
  int grams = 8;
  virtual ~Weighed() {}
};
inline int live = 0;
struct Load : Named, virtual Weighed {
  Load() { ++live; }
  Load(const Load&) { ++live; }
  ~Load() { --live; }
};

inline Tile tile;
struct TileRef {
  operator const Tile&() const { return tile; }
};
struct MakeTile {
  operator Tile() const { return Tile(); }
};
struct MakeLoad {
  operator Load() const { return Load(); }
};

inline int Key(const Unique& u) { return u.key; }
inline int Area(const Shape& s) { return s.Area(); }
inline int Grams(Weighed w) { return w.grams; }
inline int Live(const Weighed& w) { return live + 2; }
''';

fn Key(u: Cpp.Unique) -> i32 { return u.key; }
fn Grams(w: Cpp.Weighed) -> i32 { return w.grams; }
fn ToWeighed(m: Cpp.MakeLoad) -> Cpp.Weighed { return m; }

fn Weigh(m: Cpp.MakeLoad) {
  Core.Print(Grams(m));
  Core.Print(Cpp.Grams(m));
  var w: Cpp.Weighed = m;
  Core.Print(w.grams);
  Core.Print(ToWeighed(m).grams);
}

fn CountLive(m: Cpp.MakeLoad) { Core.Print(Cpp.Live(m)); }

fn Run() -> i32 {
  let ref_to_tile: Cpp.TileRef = Cpp.TileRef.TileRef();
  Core.Print(Cpp.Key(ref_to_tile));
  Core.Print(Cpp.Area(ref_to_tile));
  Core.Print(Key(ref_to_tile));
  Core.Print(Cpp.Key(Cpp.MakeTile.MakeTile()));

  let load: Cpp.MakeLoad = Cpp.MakeLoad.MakeLoad();
  Weigh(load);
  CountLive(load);
  Core.Print(Cpp.live);
  return 0;
}
