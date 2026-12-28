// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_FORK_PORTS_EARCUT_BRIDGE_H_
#define CARBON_FORK_PORTS_EARCUT_BRIDGE_H_

// Host storage for Earcut. New vertices keep a stable address until the
// polygon is released. The sentinel is distinct from every real point.
#include <cmath>
#include <deque>
#include <iostream>
#include <limits>
#include <vector>

#pragma clang assume_nonnull begin
struct Node {
  int i;
  double x;
  double y;
  Node* _Nonnull prev;
  Node* _Nonnull next;
};
struct Sample {
  double x;
  double y;
};
struct Mesh {
  Node nil{0, 0, 0, &nil, &nil};
  std::vector<int> offsets;
  std::vector<Sample> points;
  std::deque<Node> arena;
  std::vector<int> indices;
};

inline auto Create() -> Mesh* _Nonnull { return new Mesh; }
inline auto Release(Mesh* m) -> void { delete m; }
inline auto Nil(Mesh* m) -> Node* _Nonnull { return &m->nil; }
inline auto New(Mesh* m, int i, double x, double y) -> Node* _Nonnull {
  Node* nil = &m->nil;
  m->arena.push_back({i, x, y, nil, nil});
  return &m->arena.back();
}

inline auto Count(Mesh* m) -> int {
  return static_cast<int>(m->offsets.size() - 1);
}
inline auto Start(Mesh* m, int ring) -> int { return m->offsets.at(ring); }
inline auto X(Mesh* m, int i) -> double { return m->points.at(i).x; }
inline auto Y(Mesh* m, int i) -> double { return m->points.at(i).y; }
inline auto Append(Mesh* m, int i) -> void { m->indices.push_back(i); }

// The input is a stream of polygons. Each ring starts with a vertex count
// followed by pairs of coordinates. Return 0 at EOF and -1 for a short record.
inline auto Read(Mesh* m) -> int {
  int rings;
  std::cin >> std::ws;
  if (std::cin.eof() && !std::cin.bad()) {
    return 0;
  }
  if (!(std::cin >> rings) || rings < 0) {
    return -1;
  }
  m->offsets.push_back(0);
  for (int r = 0; r < rings; ++r) {
    int count;
    if (!(std::cin >> count) || count < 0 ||
        count > std::numeric_limits<int>::max() - m->offsets.back()) {
      return -1;
    }
    for (int i = 0; i < count; ++i) {
      Sample sample;
      if (!(std::cin >> sample.x >> sample.y) || !std::isfinite(sample.x) ||
          !std::isfinite(sample.y)) {
        return -1;
      }
      m->points.push_back(sample);
    }
    m->offsets.push_back(static_cast<int>(m->points.size()));
  }
  return 1;
}

inline auto Write(Mesh* m) -> void {
  std::cout << m->indices.size();
  for (int i : m->indices) {
    std::cout << ' ' << i;
  }
  std::cout << '\n';
}

#pragma clang assume_nonnull end

#endif  // CARBON_FORK_PORTS_EARCUT_BRIDGE_H_
