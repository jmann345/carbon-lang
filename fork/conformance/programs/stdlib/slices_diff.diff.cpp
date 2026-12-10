// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// C++17 oracle for stdlib/slices_diff.carbon.

#include <cstdint>
#include <cstdio>
#include <vector>

static auto StepSeed(int s) -> int { return (s * 1103 + 12345) % 65521; }

struct IntSlice {
  int* data;
  std::int64_t size;

  auto Subslice(std::int64_t start, std::int64_t end) const -> IntSlice {
    return {data + start, end - start};
  }
};

static auto InsertionSort(IntSlice s) -> void {
  for (std::int64_t i = 1; i < s.size; ++i) {
    int key = s.data[i];
    std::int64_t j = i - 1;
    while (j >= 0 && s.data[j] > key) {
      s.data[j + 1] = s.data[j];
      j = j - 1;
    }
    s.data[j + 1] = key;
  }
}

static auto ReverseSlice(IntSlice s) -> void {
  std::int64_t lo = 0;
  std::int64_t hi = s.size - 1;
  while (lo < hi) {
    int tmp = s.data[lo];
    s.data[lo] = s.data[hi];
    s.data[hi] = tmp;
    ++lo;
    hi = hi - 1;
  }
}

static auto WeightedHash(IntSlice s) -> int {
  int h = 17;
  for (std::int64_t i = 0; i < s.size; ++i) {
    h = (h * 31 + s.data[i] + 1000) % 1000003;
  }
  return h;
}

auto main() -> int {
  int state = 6421;

  std::vector<int> buf(12, 0);
  for (std::int64_t i = 0; i < 12; ++i) {
    state = StepSeed(state);
    int elem = (state % 401) - 200;
    buf[i] = elem;
  }

  IntSlice full_buf = {buf.data(), 12};
  IntSlice mid_buf = full_buf.Subslice(2, 10);
  std::printf("%d\n", static_cast<int>(mid_buf.size));
  std::printf("%d\n", WeightedHash(full_buf));

  InsertionSort(mid_buf);
  std::printf("%d\n", buf[0]);
  std::printf("%d\n", buf[1]);
  std::printf("%d\n", buf[10]);
  std::printf("%d\n", buf[11]);
  std::printf("%d\n", WeightedHash(mid_buf));
  std::printf("%d\n", WeightedHash(full_buf));

  int arr[8] = {0};
  for (int k = 0; k < 8; ++k) {
    state = StepSeed(state);
    arr[k] = (state % 307) - 150;
  }
  IntSlice arr_view = {arr, 8};
  IntSlice sub = arr_view.Subslice(1, 7);
  InsertionSort(sub);
  std::printf("%d\n", WeightedHash(sub));
  ReverseSlice(sub);
  for (int x : arr) {
    std::printf("%d\n", x);
  }
  return 0;
}
