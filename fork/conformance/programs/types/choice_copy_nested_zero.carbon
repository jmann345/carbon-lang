// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   17
//   40
//   43
//
// Two empty rows and zero columns of length two both contain no Records.
// Copying Packet must leave the first use of Record's Copy to Run, where
// the impl below prints 40 and returns a record with count 43.

import Core library "io";

class Node { var n: i32; }
alias Record = {.p: Node*, .count: i32};

union Bits {
  var rows: array(array(Record, 0), 2);
  var columns: array(array(Record, 2), 0);
  var number: i32;
}

choice Packet { Hold(value: Bits), Empty }

fn RoundTrip(input: Bits) -> i32 {
  var first: Packet = Packet.Hold(input);
  var second: Packet = first;
  match (second) {
    case .Hold(ref bits: Bits) => { return bits.number; }
    default => { return -1; }
  }
}

impl Record as Core.Copy {
  fn Op(self) -> Self {
    Core.Print(self.count);
    return {.p = self.p, .count = self.count + 3};
  }
}

fn Run() {
  var input: Bits = {.number = 17};
  Core.Print(RoundTrip(input));
  var n: Node = {.n = 40};
  var src: Record = {.p = &n, .count = n.n};
  var dst: Record = src;
  Core.Print(dst.count);
}
