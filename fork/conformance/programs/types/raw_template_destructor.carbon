// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   100
//   11
//   100
//   11
//   100
//   200
//   100
//
// No AssignWith. Each slot gets its first object before its only destruction.
// The destructor never reads the slot, even if the compiler calls it early.

import Core library "io";

class Record {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n + 10}; }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(100); }
  }
}

fn Checked[T: Core.Copy & Core.Destroy](ref raw: Core.MaybeUnformed(T), src: T) {
  raw unsafe as T = src;
}

fn Template[template T: Core.Copy & Core.Destroy](
    ref raw: Core.MaybeUnformed(T), src: T) {
  raw unsafe as T = src;
}

fn Run() -> i32 {
  var source: Record = {.n = 1};
  var raw: Core.MaybeUnformed(Record);
  raw unsafe as Record = source;
  Core.Print((raw unsafe as Record).n);
  Core.SelfDestruct(ref (raw unsafe as Record));
  Checked(ref raw, source);
  Core.Print((raw unsafe as Record).n);
  Core.SelfDestruct(ref (raw unsafe as Record));
  Template(ref raw, source);
  Core.Print((raw unsafe as Record).n);
  Core.SelfDestruct(ref (raw unsafe as Record));
  Core.Print(200);
  return 0;
}
