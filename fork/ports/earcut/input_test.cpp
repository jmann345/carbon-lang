// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Keep the previous C++ reader independent of Carbon's ReadPolygon.
#include <cmath>
#include <iostream>
#include <limits>

#include "bridge.h"

namespace {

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

}  // namespace

auto main() -> int {
  for (int row = 0; row < 9; ++row) {
    Mesh mesh;
    std::cout << Read(&mesh);
    for (int offset : mesh.offsets) {
      std::cout << ' ' << offset;
    }
    std::cout << " |";
    for (const auto& point : mesh.points) {
      std::cout << ' ' << point.x << ' ' << point.y;
    }
    std::cout << '\n';
  }
  return std::cout.flush() ? 0 : 1;
}
