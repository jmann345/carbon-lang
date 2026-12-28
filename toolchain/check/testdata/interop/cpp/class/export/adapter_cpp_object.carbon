// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/adapter_cpp_object.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/adapter_cpp_object.carbon

// --- traits.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
template<typename T>
struct Lazy {
  int n;
  Lazy() = default;
  Lazy(const Lazy&) { T::missing(); }
  Lazy& operator=(const Lazy&) {
    T::missing();
    return *this;
  }
};
using Resource = Lazy<int>;

struct Restricted {
  int n;
  Restricted() = default;
 private:
  Restricted(const Restricted&);
};

struct NonAssignable {
  int n;
  NonAssignable() = default;
  NonAssignable(const NonAssignable&);
  NonAssignable& operator=(const NonAssignable&) = delete;
};
''';

class Adapter { adapt Cpp.Resource; }
class OfRestricted { adapt Cpp.Restricted; }
class OfNonAssignable { adapt Cpp.NonAssignable; }

inline Cpp '''c++
// Checking a trait does not instantiate the special member bodies.
static_assert(!__is_empty(Carbon::Adapter));
static_assert(__is_constructible(Carbon::Adapter, const Carbon::Adapter&));
static_assert(__is_assignable(Carbon::Adapter&, const Carbon::Adapter&));

// A private copy or deleted assignment must not remove the adapter's
// existing C++ operations.
static_assert(__is_constructible(Carbon::OfRestricted,
                                 const Carbon::OfRestricted&));
static_assert(__is_assignable(Carbon::OfNonAssignable&,
                              const Carbon::OfNonAssignable&));
''';

// --- unusable_operations.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct ExplicitCopy {
  ExplicitCopy() = default;
  explicit ExplicitCopy(const ExplicitCopy&) {}
  ExplicitCopy& operator=(ExplicitCopy) { return *this; }
};
// The argument to operator= cannot use the explicit copy constructor.
static_assert(!__is_assignable(ExplicitCopy&, const ExplicitCopy&));

struct NoCopy {
  NoCopy() = default;
  NoCopy(const NoCopy&) __attribute__((unavailable("no copies")));
};

struct NoAssignment {
  NoAssignment() = default;
  NoAssignment(const NoAssignment&) {}
  NoAssignment& operator=(const NoAssignment&)
      __attribute__((diagnose_if(true, "no assignment", "error")));
};
''';

class A { adapt Cpp.ExplicitCopy; }
class B { adapt Cpp.NoCopy; }
class C { adapt Cpp.NoAssignment; }

inline Cpp '''c++
// Actually use each operation. Checking the declaration alone can miss
// an error in the definition of the adapter's implicit special member.
inline void Exercise() {
  Carbon::A a, other;
  a = other;
  Carbon::B b, copy(b);
  Carbon::C c, source;
  c = source;
}
''';

fn Test() { Cpp.Exercise(); }

// --- fail_late_adapter_copy.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct T {
  T() = default;
  T(const T& x) : n(x.n + 1) {}
  T& operator=(const T&) = default;
  int n = 1;
};
''';

// CHECK:STDERR:        ╭─┤ fail_late_adapter_copy.carbon:[[@LINE+13]]:1
// CHECK:STDERR: ->     │ class Adapter { adapt Cpp.T; }
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: found `impl` that would change the result of an earlier use of
// CHECK:STDERR:        ·    ┃        `Adapter as Copy`, which found no `impl`
// CHECK:STDERR:        ·    ┃        [PoisonedImplLookupEmptyResult]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ impl Adapter as Core.Copy {
// CHECK:STDERR:        · ─────────────┬─────────────
// CHECK:STDERR:        ·              ╰──┤ the use would select the `impl` here but it was not found yet
// CHECK:STDERR:        ·                 │ [PoisonedImplLookupEmptyResultNoteBadImpl]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class Adapter { adapt Cpp.T; }

// Completing the adapter has committed to the C++ copy operation.
inline Cpp '''c++
static_assert(sizeof(Carbon::Adapter) == sizeof(T));
''';

impl Adapter as Core.Copy {
  fn Op(unused self) -> Adapter { return Cpp.T.T() as Adapter; }
}
