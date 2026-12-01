// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// EXPECT-EXIT: 0
//
// Differential conformance test exercising `Core.PrintStr` and `Core.EOF`,
// both declared in `core/io.carbon` and defined in `core/io.impl.carbon`,
// linked automatically by `carbon link` via the Core runtime archive. Uses
// runtime-computed loops and `Core.StringBuf` accumulation so outputs cannot
// be constant-folded away.

import Core library "io";

fn EmitPattern(steps: i32, seed: i32) -> i32 {
  var buf: Core.StringBuf = Core.StringBuf.Make("");
  var state: i32 = seed;
  var i: i32 = 0;
  var total_bytes: i32 = 0;
  while (i < steps) {
    state = (state * 37 + 13) % 97;
    if (state % 3 == 0) {
      buf += "alpha-";
    } else if (state % 3 == 1) {
      buf += "beta:";
    } else {
      buf += "gamma/";
    }
    ++i;
  }
  Core.PrintStr(buf);
  Core.PrintStr("\n");
  total_bytes = buf.Size() as i32;
  return total_bytes;
}

fn Run() -> i32 {
  // Literal string and empty string through `Core.PrintStr`.
  Core.PrintStr("core-io-begin\n");
  Core.PrintStr("");

  // Runtime-constructed strings across multiple loop parameters.
  let n1: i32 = EmitPattern(5, 7);
  let n2: i32 = EmitPattern(8, 29);
  Core.Print(n1);
  Core.Print(n2);
  Core.Print(Core.EOF());

  Core.PrintStr("core-io-end\n");
  return 0;
}
