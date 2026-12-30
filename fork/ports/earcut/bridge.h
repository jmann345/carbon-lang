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
  Node* _Nonnull next_z;
  bool steiner;
};
struct Sample {
  double x;
  double y;
};
struct Mesh {
  Node nil{0, 0, 0, &nil, &nil, &nil, false};
  std::vector<int> offsets;
  std::vector<Sample> points;
  std::deque<Node> arena;
  std::vector<int> indices;
};

inline auto Nil(Mesh* m) -> Node* _Nonnull { return &m->nil; }

inline auto Count(Mesh* m) -> int {
  return static_cast<int>(m->offsets.size() - 1);
}

inline auto PositiveInfinity() -> double {
  return std::numeric_limits<double>::infinity();
}

// Only the scalar stream operations are shared with the Carbon reader.
inline auto AtEndOfInput() -> bool {
  std::cin >> std::ws;
  return std::cin.eof() && !std::cin.bad();
}

inline auto ReadInteger(int* value) -> bool {
  return static_cast<bool>(std::cin >> *value);
}

inline auto ReadNumber(double* value) -> bool {
  return static_cast<bool>(std::cin >> *value);
}

inline auto Write(Mesh* m) -> void {
  std::cout << m->indices.size();
  for (int i : m->indices) {
    std::cout << ' ' << i;
  }
  std::cout << '\n';
}

inline auto FlushOutput() -> bool {
  return static_cast<bool>(std::cout.flush());
}

#pragma clang assume_nonnull end

#endif  // CARBON_FORK_PORTS_EARCUT_BRIDGE_H_
