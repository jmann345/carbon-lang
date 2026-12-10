// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: Slices
// EXPECT-EXIT: 0
//
// Differential pair: slices_diff.diff.cpp is the equivalent C++17 program.
// Exercises `Core.Buf(i32)` heap storage, `Core.Slice(i32)` views over both
// heap buffers and stack arrays, `.Subslice(...)`, write-through in-place
// insertion sort, generic slice reversal, aliasing verification, and
// range-based `for` iteration over runtime LCG inputs.

import Core library "io";

fn StepSeed(s: i32) -> i32 {
  return (s * 1103 + 12345) % 65521;
}

fn InsertionSort(s: Core.Slice(i32)) {
  var i: i64 = 1;
  while (i < s.Size()) {
    let key: i32 = s[i];
    var j: i64 = i - 1;
    while (j >= 0 and s[j] > key) {
      s[j + 1] = s[j];
      j = j - 1;
    }
    s[j + 1] = key;
    ++i;
  }
}

fn ReverseSlice[T: Core.Copy & Core.Destroy](s: Core.Slice(T)) {
  var lo: i64 = 0;
  var hi: i64 = s.Size() - 1;
  while (lo < hi) {
    let tmp: T = s[lo];
    s[lo] = s[hi];
    s[hi] = tmp;
    ++lo;
    hi = hi - 1;
  }
}

fn WeightedHash(s: Core.Slice(i32)) -> i32 {
  var h: i32 = 17;
  for (v: i32 in s) {
    h = (h * 31 + v + 1000) % 1000003;
  }
  return h;
}

fn Run() -> i32 {
  var state: i32 = 6421;

  // Heap-backed Core.Buf(i32) with subslice write-through sort.
  var buf: Core.Buf(i32) = Core.Buf(i32).Make(12, 0);
  var i: i64 = 0;
  while (i < buf.Size()) {
    state = StepSeed(state);
    let elem: i32 = (state % 401) - 200;
    if (i % 2 == 0) {
      buf.Set(i, elem);
    } else {
      buf[i] = elem;
    }
    ++i;
  }

  let full_buf: Core.Slice(i32) = buf.AsSlice();
  let mid_buf: Core.Slice(i32) = full_buf.Subslice(2, 10);
  Core.Print(mid_buf.Size() as i32);
  Core.Print(WeightedHash(full_buf));

  InsertionSort(mid_buf);
  // Boundary elements outside [2, 10) must be unchanged; middle is sorted.
  Core.Print(buf[0]);
  Core.Print(buf[1]);
  Core.Print(buf[10]);
  Core.Print(buf[11]);
  Core.Print(WeightedHash(mid_buf));
  Core.Print(WeightedHash(full_buf));

  // Stack-array-backed Core.Slice(i32): sort subslice then reverse via generic.
  var arr: array(i32, 8) = (0, 0, 0, 0, 0, 0, 0, 0);
  for (k: i32 in Core.Range(8)) {
    state = StepSeed(state);
    arr[k] = (state % 307) - 150;
  }
  let arr_view: Core.Slice(i32) = Core.Slice(i32).FromArray(&arr);
  let sub: Core.Slice(i32) = arr_view.Subslice(1, 7);
  InsertionSort(sub);
  Core.Print(WeightedHash(sub));
  ReverseSlice(sub);
  for (x: i32 in arr_view) {
    Core.Print(x);
  }
  return 0;
}
