// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Core library "prelude/types/slice";

import library "prelude/copy";
import library "prelude/default";
import library "prelude/destroy";
import library "prelude/operators";
import library "prelude/types/array";
import library "prelude/types/bool";
// The owning-container helpers of the interop section at the end of this file
// (fork/slices/plan.md §1.B.3, D-SL-9); this is the import line SL-1 reserved.
import library "prelude/types/cpp/slice";
import library "prelude/types/int";
import library "prelude/types/int_literal";
import library "prelude/types/string";

private fn PointerOffset[T: type](p: T*, n: i64) -> T* = "pointer.offset";
private fn FailStop(message: str) = "fail_stop";
private fn ArrayData[T: type, N: IntLiteral](p: array(T, N)*) -> T*
    = "pointer.unsafe_convert";

class Slice(T: Copy & Destroy) {
  // A view of the `N` elements of `*p`.
  fn FromArray[N: IntLiteral](p: array(T, N)*) -> Self {
    return {.ptr = ArrayData(p), .size = N};
  }
  // A view of `size` elements starting at `p`. The caller guarantees
  // that `p` names at least `size` valid elements that outlive the view.
  fn UnsafeMake(p: T*, size: i64) -> Self {
    return {.ptr = p, .size = size};
  }
  fn Size(self) -> i64 { return self.size; }
  // The raw pointer to element 0 (the twin of `std::span::data()`); no
  // arithmetic on it is possible from user code.
  fn Data(self) -> T* { return self.ptr; }
  // Bounds-checked read; a violation fails-stop (D-SL-4).
  fn Get(self, i: i64) -> T {
    if (i < 0 or i >= self.size) {
      FailStop("carbon: Core.Slice index out of bounds; terminating\n");
    }
    return *PointerOffset(self.ptr, i);
  }
  // The half-open sub-view `[start, end)`; `0 <= start <= end <= Size()`.
  fn Subslice(self, start: i64, end: i64) -> Self {
    if (start < 0 or end < start or end > self.size) {
      FailStop(
          "carbon: Core.Slice.Subslice range out of bounds; terminating\n");
    }
    return {.ptr = PointerOffset(self.ptr, start), .size = end - start};
  }

  impl as Copy {
    fn Op(self) -> Self { return {.ptr = self.ptr, .size = self.size}; }
  }

  private var ptr: T*;
  private var size: i64;
}

impl forall [T: Copy & Destroy] Slice(T) as UnformedInit {}

// `IndirectIndexWith(i64)` (DR-1 D-DR-7, upstream 6d80ceb58): `Ref` returns
// `ref T`, so `s[i]` is a durable reference and `s[i] = v` writes through;
// `IndexWith(i64)` comes from index.carbon's blanket `final` impl. Subscripts
// are `i64`: an integer literal converts at the index expression
// (check/handle_index.cpp, the literal-subscript rule). Not a blanket
// `IndirectIndexWith(U: ImplicitAs(i64))` impl: for `U = IntLiteral` its `Ref`
// would apply a compile-time-only conversion to a runtime `subscript`. `final`,
// so that in a generic body `s[i]` on a `Slice(T)` has type `T` — a symbolic
// query resolves only final impls, and through a non-final impl `.ElementType`
// stays the abstract `Slice(T).(IndirectIndexWith(i64).ElementType)`.
final impl forall [T: Copy & Destroy] Slice(T) as IndirectIndexWith(i64)
    where .ElementType = T {
  fn Ref(self, subscript: i64) -> ref T {
    if (subscript < 0 or subscript >= self.Size()) {
      FailStop("carbon: Core.Slice index out of bounds; terminating\n");
    }
    return *PointerOffset(self.Data(), subscript);
  }
}

// `const` can be added to the element type (D-SL-10).
impl forall [T: Copy & Destroy] Slice(T) as ImplicitAs(Slice(const T)) {
  fn Convert(self) -> Slice(const T) {
    return Slice(const T).UnsafeMake(self.Data() as const T*, self.Size());
  }
}

// Owning C++ container -> view (D-SL-9; fork/slices/plan.md §1.B.3). A C++
// class with `data()` and `size()` members implements `CppContiguousRange`
// through the witness the toolchain synthesizes (the helpers are
// prelude/types/cpp/slice.carbon's) and converts implicitly to
// `Slice(Element)`, where `Element` is the pointee of `data()`'s result: when
// the container has both a `const` and a non-`const` `data()`, the synthesized
// witness selects the `const` one, so a `std::vector<int>` views as
// `Slice(const i32)` -- the type a `std::span<const int>` parameter imports as.
// The impl lives here, apart from its helpers: the orphan rule anchors it on
// `Slice` in the interface argument (impl_validation.cpp `DiagnoseOrphanImpl`),
// and impl lookup imports candidates only from the libraries of the query's
// types (impl_lookup.cpp `FindAssociatedImportIRs`). The projection `C.Element`
// in the interface argument is the impl/lookup/access.carbon shape
// (`impl forall [T: Z where .Z1 impls Y] T as X(T.Z1.(Y.Y1))`).
impl forall [C: CppContiguous where .Element impls Copy & Destroy]
    C as ImplicitAs(Slice(C.Element)) {
  fn Convert(self) -> Slice(C.Element) {
    return Slice(C.Element).UnsafeMake(
        self.Data().(CppDataPointer.Raw)(), self.Size().(CppSizeToI64.Op)());
  }
}
