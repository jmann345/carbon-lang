// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   2
//   1
//   2
//   2
//   1
//   2
//   2
//   1
//   2
//   2
//   1
//
// An unusable copy constructor leaves the second impl available. Lookup
// through an extending adapter and in a checked generic agrees with lookup
// on the C++ type itself. None of these queries performs a copy.

import Core library "io";
import Cpp inline '''c++
struct DeletedCopy {
  DeletedCopy(const DeletedCopy&) = delete;
};
struct PrivateCopy {
 private:
  PrivateCopy(const PrivateCopy&) {}
};
struct PublicCopy {
  PublicCopy(const PublicCopy&) {}
};
''';

class DeletedAdapter { extend adapt Cpp.DeletedCopy; }
class PrivateAdapter { extend adapt Cpp.PrivateCopy; }
class PublicAdapter { extend adapt Cpp.PublicCopy; }

interface Kind { fn Get() -> i32; }
match_first {
  impl forall [T: Core.Copy] T as Kind { fn Get() -> i32 { return 1; } }
  impl forall [T: type] T as Kind { fn Get() -> i32 { return 2; } }
}

fn Query(generic T: type) -> i32 { return T.(Kind.Get)(); }

fn Run() {
  Core.Print(Query(DeletedAdapter));
  Core.Print(Query(PrivateAdapter));
  Core.Print(Query(PublicAdapter));

  Core.Print(Cpp.DeletedCopy.(Kind.Get)());
  Core.Print(Cpp.PrivateCopy.(Kind.Get)());
  Core.Print(Cpp.PublicCopy.(Kind.Get)());

  Core.Print(DeletedAdapter.(Kind.Get)());
  Core.Print(PrivateAdapter.(Kind.Get)());
  Core.Print(PublicAdapter.(Kind.Get)());

  Core.Print(Query(Cpp.DeletedCopy));
  Core.Print(Query(Cpp.PrivateCopy));
  Core.Print(Query(Cpp.PublicCopy));
}
