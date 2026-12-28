// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 6
// EXPECT-STDOUT:
//   999
//
// A choice type can be extended with an out-of-line `impl`
// (docs/design/sum_types.md). An `impl` of `Core.Copy` for one choice type is
// more specific than the copy the language provides for every choice type, so
// a copy of that choice type uses it (docs/design/generics/details.md, "Lookup
// resolution and specialization"). Another choice type still copies as before.

import Core library "io";

choice K {
  A,
  B(n: i32)
}

impl K as Core.Copy {
  fn Op(self) -> K {
    Core.Print(999);
    match (self) {
      case .B(n: i32) => { return K.B(n + 1); }
      default => { return K.B(6); }
    }
  }
}

choice Plain {
  X,
  Y(n: i32)
}

fn Dup[T: Core.Copy](x: T) -> T { return x; }

fn Run() -> i32 {
  let p: Plain = Dup(Plain.Y(0));
  match (Dup(K.A)) {
    case .B(n: i32) => {
      match (p) {
        case .Y(m: i32) => { return n + m; }
        default => { return 0; }
      }
    }
    default => { return 0; }
  }
}
