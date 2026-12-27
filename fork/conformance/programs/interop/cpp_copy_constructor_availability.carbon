// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   2
//   2
//   1
//   2
//   1
//   2
//   2
//   2
//   1
//   2
//   1
//
// An unusable copy constructor leaves the fallback impl available. Both
// direct and checked generic queries must select it without trying a copy.

import Core library "io";
import Cpp inline '''c++
struct DeletedCopy {
  DeletedCopy(const DeletedCopy&) = delete;
};
struct PrivateCopy {
 private:
  PrivateCopy(const PrivateCopy&) {}
};
struct ProtectedCopy {
 protected:
  ProtectedCopy(const ProtectedCopy&) {}
};
struct DeletedBest {
  DeletedBest(const DeletedBest&) = delete;
  DeletedBest(const volatile DeletedBest&) {}
};
struct MutableDeleted {
  MutableDeleted(MutableDeleted&) = delete;
  MutableDeleted(const MutableDeleted&) {}
};
struct PublicCopy {
  PublicCopy(const PublicCopy&) {}
};
''';

interface Kind { fn Get() -> i32; }
match_first {
  impl forall [T: Core.Copy] T as Kind { fn Get() -> i32 { return 1; } }
  impl forall [T: type] T as Kind { fn Get() -> i32 { return 2; } }
}

fn Query(generic T: type) -> i32 { return T.(Kind.Get)(); }

fn Run() {
  Core.Print(Cpp.DeletedCopy.(Kind.Get)());
  Core.Print(Cpp.PrivateCopy.(Kind.Get)());
  Core.Print(Cpp.ProtectedCopy.(Kind.Get)());
  Core.Print(Cpp.PublicCopy.(Kind.Get)());
  Core.Print(Cpp.DeletedBest.(Kind.Get)());
  Core.Print(Cpp.MutableDeleted.(Kind.Get)());

  Core.Print(Query(Cpp.DeletedCopy));
  Core.Print(Query(Cpp.PrivateCopy));
  Core.Print(Query(Cpp.ProtectedCopy));
  Core.Print(Query(Cpp.PublicCopy));
  Core.Print(Query(Cpp.DeletedBest));
  Core.Print(Query(Cpp.MutableDeleted));
}
