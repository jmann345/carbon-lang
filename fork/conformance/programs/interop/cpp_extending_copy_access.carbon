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
//   2
//   2
//   1
//   1
//   7
//
// A deleted or inaccessible copy leaves the fallback available. Derived
// has a public copy constructor that can call the protected base constructor.

import Core library "io";
import Cpp inline '''c++
struct DeletedCopy {
  DeletedCopy(const DeletedCopy&) = delete;
};
class PrivateCopy {
  PrivateCopy(const PrivateCopy&) {}
};
inline int copies = 0;
struct ProtectedCopy {
  int n;
  ProtectedCopy(int n) : n(n) {}
 protected:
  ProtectedCopy(const ProtectedCopy& other) : n(other.n) { ++copies; }
};
struct Derived : ProtectedCopy {
  Derived(int n) : ProtectedCopy(n) {}
  Derived(const Derived&) = default;
};
inline int Read(const Derived& value) { return value.n; }
''';

class Deleted { extend adapt Cpp.DeletedCopy; }
class Hidden { extend adapt Cpp.PrivateCopy; }
class Restricted { extend adapt Cpp.ProtectedCopy; }
class Allowed { extend adapt Cpp.Derived; }

interface Kind { fn Get() -> i32; }
match_first {
  impl forall [T: Core.Copy] T as Kind { fn Get() -> i32 { return 1; } }
  impl forall [T: type] T as Kind { fn Get() -> i32 { return 2; } }
}

fn Query(generic T: type) -> i32 { return T.(Kind.Get)(); }
fn Duplicate(x: Allowed) -> Allowed { return x; }

fn Run() {
  Core.Print(Deleted.(Kind.Get)());
  Core.Print(Hidden.(Kind.Get)());
  Core.Print(Restricted.(Kind.Get)());
  Core.Print(Allowed.(Kind.Get)());
  Core.Print(Query(Deleted));
  Core.Print(Query(Hidden));
  Core.Print(Query(Restricted));
  Core.Print(Query(Allowed));

  var x: Allowed = Cpp.Derived.Derived(7) as Allowed;
  var y: Allowed = Duplicate(x);
  Core.Print(Cpp.copies);
  Core.Print(Cpp.Read(y as Cpp.Derived));
}
