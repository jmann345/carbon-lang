// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/impls/swap.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/impls/swap.carbon

// --- swap_valid.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
namespace ext {
struct AdlBox {
  int n;
};
void swap(AdlBox& a, AdlBox& b);

class FriendBox {
  int n;
  friend void swap(FriendBox& a, FriendBox& b);
};

struct MemberBox {
  int n;
  void swap(MemberBox& other);
};

template <typename T>
struct Pair {
  T x;
};
template <typename T>
void swap(Pair<T>& a, Pair<T>& b);
using IntPair = Pair<int>;

enum class Tag { A, B };
void swap(Tag& a, Tag& b);
}  // namespace ext
''';

class CarbonBox {
  var n: i32;
  impl as Core.Swap {
    fn Op(ref self, ref other: Self) {
      let t: i32 = self.n;
      self.n = other.n;
      other.n = t;
    }
  }
}

fn SwapPair[T: Core.Swap](ref a: T, ref b: T) {
  //@dump-sem-ir-begin
  a.(Core.Swap.Op)(ref b);
  //@dump-sem-ir-end
}

fn TestValid(
    ref a1: Cpp.ext.AdlBox, ref a2: Cpp.ext.AdlBox,
    ref f1: Cpp.ext.FriendBox, ref f2: Cpp.ext.FriendBox,
    ref m1: Cpp.ext.MemberBox, ref m2: Cpp.ext.MemberBox,
    ref p1: Cpp.ext.IntPair, ref p2: Cpp.ext.IntPair,
    ref t1: Cpp.ext.Tag, ref t2: Cpp.ext.Tag,
    ref c1: CarbonBox, ref c2: CarbonBox) {
  //@dump-sem-ir-begin
  SwapPair(ref a1, ref a2);
  SwapPair(ref f1, ref f2);
  SwapPair(ref m1, ref m2);
  SwapPair(ref p1, ref p2);
  SwapPair(ref t1, ref t2);
  SwapPair(ref c1, ref c2);
  //@dump-sem-ir-end
}

// --- fail_no_swap.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
namespace ext {
struct NoSwap { int n; };

struct NonVoidSwap { int n; };
int swap(NonVoidSwap& a, NonVoidSwap& b);

class PrivateMemberSwap {
  void swap(PrivateMemberSwap& other);
};

struct DeletedAdlSwap { int n; };
void swap(DeletedAdlSwap& a, DeletedAdlSwap& b) = delete;
}  // namespace ext
''';

fn SwapPair[T: Core.Swap](ref a: T, ref b: T) {
  a.(Core.Swap.Op)(ref b);
}

fn TestInvalid(
    ref no1: Cpp.ext.NoSwap, ref no2: Cpp.ext.NoSwap,
    ref nv1: Cpp.ext.NonVoidSwap, ref nv2: Cpp.ext.NonVoidSwap,
    ref pr1: Cpp.ext.PrivateMemberSwap, ref pr2: Cpp.ext.PrivateMemberSwap,
    ref dl1: Cpp.ext.DeletedAdlSwap, ref dl2: Cpp.ext.DeletedAdlSwap) {
  SwapPair(ref no1, ref no2);
  SwapPair(ref nv1, ref nv2);
  SwapPair(ref pr1, ref pr2);
  SwapPair(ref dl1, ref dl2);
}
