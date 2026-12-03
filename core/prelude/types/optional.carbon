// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Core library "prelude/types/optional";

import library "prelude/copy";
import library "prelude/default";
import library "prelude/destroy";
import library "prelude/match";
import library "prelude/operators/as";
import library "prelude/operators/bitwise";
import library "prelude/try";
import library "prelude/operators/comparison";
import library "prelude/types/maybe_unformed";
import library "prelude/types/string";
import library "prelude/types/uint";
// TODO: Decide how to expose this in the public API.
private interface OptionalStorage {
  let Type: Destroy;
  fn None() -> Type;
  fn Some(self) -> Type;
  fn Has(value: Type) -> bool;
  fn Get(value: Type) -> Self;
  // Copying can also be performed by Get(value).Some(), but Get returns by
  // copy, so that performs two copies.
  fn Copy(value: Type) -> Type;
}
// Fork amendment (2026-10-13, F-015): designed in docs/design/optional.md.
// TODO: We don't have an approved design for an `Optional` type yet, but it's
// used by the design for `Iterate`. The API here is a placeholder.
class Optional(T: OptionalStorage) {
  fn None() -> Self {
    return T.None() as Self;
  }
  fn Some(value: T) -> Self {
    return value.Some() as Self;
  }
  fn HasValue(self) -> bool {
    return T.Has(self as T.Type);
  }
  fn Get(self) -> T;
  // Defined at the end of this file, where an empty value fails-stop
  // (fork, OP-2, W-173).

  // TODO: Use `private adapt` or `unsafe adapt` once available.
  adapt T.Type;
}

// Only `Optional(T*)` is `UnformedInit`: see the end of this file (OP-2).

impl forall [T: OptionalStorage] Optional(T) as Copy {
  fn Op(self) -> Self {
    return T.Copy(self as T.Type) as Optional(T);
  }
}

// `Optional` is a `Try` operand with the unit break type (decision D9 of
// docs/design/error_handling.md): `o?` continues with the held value and
// propagates absence as `()`, so there is no implicit bridge between
// `Optional` and `Result` — an `Optional?` inside a `Result`-returning
// function is a `()`-to-`E` conversion error. The signature is the design
// sketch's ("The `Core.Try` interface") modulo the bound: `OptionalStorage`
// is what this placeholder class forces on `T`, and `Destroy` is required
// because `Branch` moves a `T` payload into `ControlFlow` (the `ImplicitAs`
// impls below need the same); the body dispatches through the placeholder
// `HasValue()`/`Get()` API because `Optional` is not a choice
// (fork/eh/plan.md D-EH-1) — the sketch's `match` form applies once an
// approved `Optional` design makes it one, and is observationally the same
// split.
final impl forall [T: Destroy & OptionalStorage] Optional(T) as Try
    where .ContinueType = T and .BreakType = () {
  fn Branch(self) -> ControlFlow(T, ()) {
    if (self.HasValue()) {
      return ControlFlow(T, ()).Continue(self.Get());
    }
    return ControlFlow(T, ()).Break(());
  }
  fn FromBreak(unused b: ()) -> Self { return Optional(T).None(); }
}

// Support for converting a `T` to an `Optional(U)` if `T` converts to `U`.
// Once we have match_first, this can be rewritten more simply as:
//
// match_first {
//   impl forall [T: OptionalStorage]
//       T as ImplicitAs(Optional(T)) {
//     fn Convert(self: T) -> Optional(T) {
//       return Optional(T).Some(self);
//     }
//   }
//
//   impl forall [T: Destroy & OptionalStorage, U: ImplicitAs(T)]
//       U as ImplicitAs(Optional(T)) {
//     fn Convert(self: U) -> Optional(T) {
//       return Optional(T).Some(self.Convert());
//     }
//   }
// }

private interface OptionalAs(T: OptionalStorage) {
  fn Convert(self) -> Optional(T);
}

final impl forall [T: OptionalStorage]
    T as OptionalAs(T) {
  fn Convert(self) -> Optional(T) {
    return Optional(T).Some(self);
  }
}

impl forall [T: Destroy & OptionalStorage, U: ImplicitAs(T)]
    U as OptionalAs(T) {
  fn Convert(self) -> Optional(T) {
    return Optional(T).Some(self.Convert());
  }
}

impl forall [T: Destroy & OptionalStorage,
             U: Destroy & OptionalStorage & ImplicitAs(T)]
    Optional(U) as OptionalAs(T) {
  fn Convert(self) -> Optional(T) {
    if (self.HasValue()) {
      return Optional(T).Some(self.Get().Convert());
    }
    return Optional(T).None();
  }
}

impl forall [T: OptionalStorage, U: OptionalAs(T)]
    U as ImplicitAs(Optional(T)) {
  fn Convert(self) -> Optional(T) {
    return self.Convert();
  }
}

// By default, an `Optional(T)` is stored as a pair of a `bool` and a
// `MaybeUnformed(T)`, with the `MaybeUnformed(T)` left uninitialized if the
// `bool` is `false`.
//
// TODO: Revisit this once we have choice types implemented in the toolchain.
private class DefaultOptionalStorage(T: Copy & Destroy) {
  var value: MaybeUnformed(T);
  var has_value: bool;
}

private fn MakeUninitializedOptionalStorage(generic T: Copy & Destroy)
    -> DefaultOptionalStorage(T) = "make_uninitialized";

impl forall [T: Copy & Destroy] T as OptionalStorage
    where .Type = DefaultOptionalStorage(T) {
  fn None() -> DefaultOptionalStorage(T) {
    returned var me: DefaultOptionalStorage(T) =
        MakeUninitializedOptionalStorage(T);
    me.has_value = false;
    return var;
  }
  fn Some(self) -> DefaultOptionalStorage(T) {
    // TODO: This whole function should be just
    //   return {.value = self, .has_value = true};
    // but that requires that `T` implements `ImplicitAs(MaybeUnformed(T))`.
    returned var me: DefaultOptionalStorage(T) =
        MakeUninitializedOptionalStorage(T);
    me.value unsafe as T = self;
    me.has_value = true;
    return var;
  }
  fn Has(value: DefaultOptionalStorage(T)) -> bool {
    return value.has_value;
  }
  fn Get(value: DefaultOptionalStorage(T)) -> T {
    return value.value unsafe as T;
  }
  fn Copy(value: DefaultOptionalStorage(T)) -> DefaultOptionalStorage(T) {
    if (Has(value)) {
      return (value.value unsafe as T).(Some)();
    } else {
      return None();
    }
  }
}

private fn PointerIsNull[T: type](value: MaybeUnformed(T*)) -> bool = "pointer.is_null";

private fn MakeUninitializedOptionalPointer(generic T: type)
    -> MaybeUnformed(T*) = "make_uninitialized";

// For pointers, we use a null pointer value as the "None" value. This allows
// `Optional(T*)` to be ABI-compatible with a C++ nullable pointer.
final impl forall [T: type] T* as OptionalStorage
    where .Type = MaybeUnformed(T*) {
  fn None() -> MaybeUnformed(T*) = "pointer.make_null";
  fn Some(self) -> MaybeUnformed(T*) {
    returned var result: MaybeUnformed(T*) =
        MakeUninitializedOptionalPointer(T);
    result unsafe as T* = self;
    return var;
  }
  fn Has(value: MaybeUnformed(T*)) -> bool {
    return not PointerIsNull(value);
  }
  fn Get(value: MaybeUnformed(T*)) -> T* {
    return value unsafe as T*;
  }
  fn Copy(value: MaybeUnformed(T*)) -> MaybeUnformed(T*) = "primitive_copy";
}

// Fork (OP-1, F-015, docs/design/optional.md): comparison when `T` compares,
// with the semantics of C++ `std::optional`'s relational operators and Rust's
// `Option`. Two empty values are equal; an empty and a non-empty value are
// not; two non-empty values compare as their values do under `T`'s own
// operator; and an empty value orders before every non-empty one. Each
// function tests `HasValue()` before it reads a value, so the storage of an
// empty operand is never read.
//
// Fork (OP-1, W-352): the payloads are compared in place, with no `Copy` or
// `Destroy` of `T` per operand, as comparison_operators.md asks of `EqWith`
// and `OrderedWith` ("should have no observable side-effects"). Each storage
// compares through these private interfaces: the default storage reads its
// `MaybeUnformed(T)` field as a `T` value; any other storage, which in 0.1 is
// only the pointer niche, compares the values `T.Get` returns, a primitive
// copy of the pointer, when the program makes the pointer type comparable.
private interface OptionalStorageEq(T: Destroy & OptionalStorage & Eq) {
  fn PayloadEqual(a: Self, b: Self) -> bool;
  fn PayloadNotEqual(a: Self, b: Self) -> bool;
}

impl forall [T: Destroy & OptionalStorage & Eq]
    T.(OptionalStorage.Type) as OptionalStorageEq(T) {
  fn PayloadEqual(a: Self, b: Self) -> bool { return T.Get(a) == T.Get(b); }
  fn PayloadNotEqual(a: Self, b: Self) -> bool {
    return T.Get(a) != T.Get(b);
  }
}

impl forall [T: Copy & Destroy & Eq]
    DefaultOptionalStorage(T) as OptionalStorageEq(T) {
  fn PayloadEqual(a: Self, b: Self) -> bool {
    return (a.value unsafe as T) == (b.value unsafe as T);
  }
  fn PayloadNotEqual(a: Self, b: Self) -> bool {
    return (a.value unsafe as T) != (b.value unsafe as T);
  }
}

private interface OptionalStorageOrdered(
    T: Destroy & OptionalStorage & Ordered) {
  fn PayloadLess(a: Self, b: Self) -> bool;
  fn PayloadLessOrEquivalent(a: Self, b: Self) -> bool;
  fn PayloadGreater(a: Self, b: Self) -> bool;
  fn PayloadGreaterOrEquivalent(a: Self, b: Self) -> bool;
}

impl forall [T: Destroy & OptionalStorage & Ordered]
    T.(OptionalStorage.Type) as OptionalStorageOrdered(T) {
  fn PayloadLess(a: Self, b: Self) -> bool { return T.Get(a) < T.Get(b); }
  fn PayloadLessOrEquivalent(a: Self, b: Self) -> bool {
    return T.Get(a) <= T.Get(b);
  }
  fn PayloadGreater(a: Self, b: Self) -> bool { return T.Get(a) > T.Get(b); }
  fn PayloadGreaterOrEquivalent(a: Self, b: Self) -> bool {
    return T.Get(a) >= T.Get(b);
  }
}

impl forall [T: Copy & Destroy & Ordered]
    DefaultOptionalStorage(T) as OptionalStorageOrdered(T) {
  fn PayloadLess(a: Self, b: Self) -> bool {
    return (a.value unsafe as T) < (b.value unsafe as T);
  }
  fn PayloadLessOrEquivalent(a: Self, b: Self) -> bool {
    return (a.value unsafe as T) <= (b.value unsafe as T);
  }
  fn PayloadGreater(a: Self, b: Self) -> bool {
    return (a.value unsafe as T) > (b.value unsafe as T);
  }
  fn PayloadGreaterOrEquivalent(a: Self, b: Self) -> bool {
    return (a.value unsafe as T) >= (b.value unsafe as T);
  }
}

final impl forall [T: Destroy & OptionalStorage & Eq]
    Optional(T) as EqWith(Optional(T)) {
  fn Equal(self, other: Optional(T)) -> bool {
    if (self.HasValue() != other.HasValue()) {
      return false;
    }
    if (not self.HasValue()) {
      return true;
    }
    return T.Type.(OptionalStorageEq(T).PayloadEqual)(self as T.Type,
                                                      other as T.Type);
  }
  fn NotEqual(self, other: Optional(T)) -> bool {
    if (self.HasValue() != other.HasValue()) {
      return true;
    }
    if (not self.HasValue()) {
      return false;
    }
    return T.Type.(OptionalStorageEq(T).PayloadNotEqual)(self as T.Type,
                                                         other as T.Type);
  }
}

final impl forall [T: Destroy & OptionalStorage & Ordered]
    Optional(T) as OrderedWith(Optional(T)) {
  fn Less(self, other: Optional(T)) -> bool {
    if (not other.HasValue()) {
      return false;
    }
    if (not self.HasValue()) {
      return true;
    }
    return T.Type.(OptionalStorageOrdered(T).PayloadLess)(self as T.Type,
                                                          other as T.Type);
  }
  fn LessOrEquivalent(self, other: Optional(T)) -> bool {
    if (not self.HasValue()) {
      return true;
    }
    if (not other.HasValue()) {
      return false;
    }
    return T.Type.(OptionalStorageOrdered(T).PayloadLessOrEquivalent)(
        self as T.Type, other as T.Type);
  }
  fn Greater(self, other: Optional(T)) -> bool {
    if (not self.HasValue()) {
      return false;
    }
    if (not other.HasValue()) {
      return true;
    }
    return T.Type.(OptionalStorageOrdered(T).PayloadGreater)(self as T.Type,
                                                             other as T.Type);
  }
  fn GreaterOrEquivalent(self, other: Optional(T)) -> bool {
    if (not other.HasValue()) {
      return true;
    }
    if (not self.HasValue()) {
      return false;
    }
    return T.Type.(OptionalStorageOrdered(T).PayloadGreaterOrEquivalent)(
        self as T.Type, other as T.Type);
  }
}

// Fork (OP-2, F-015, docs/design/optional.md): an Optional owns the value it
// holds. The default storage destroys its value when it holds one, and the
// `Optional` adapter is destroyed as its storage. The pointer niche's
// `MaybeUnformed(T*)` declares no `Destroy`, so `Optional(T*)` stays trivially
// destructible and a union may hold one. `OptionalStorage.Type` is `Destroy`
// so that a checked generic can destroy an `Optional(T)` it creates.
impl forall [T: Copy & Destroy] DefaultOptionalStorage(T) as Destroy {
  fn Op(ref self) {
    if (self.has_value) {
      (self.value unsafe as T).(Destroy.SelfDestruct)();
    }
  }
}

// An unformed default storage would leave `has_value` uninitialized, and its
// `Destroy` reads it, so only the pointer niche is `UnformedInit`: as for
// `Buf` (buf.carbon), `var o: Optional(T);` is an error for a non-pointer `T`
// (fork, OP-2).
impl forall [T: type] Optional(T*) as UnformedInit {}

private fn FailStop(message: str) = "fail_stop";

// `Get()` requires `HasValue()`. On an empty value it fails-stop, as a
// `Core.Slice` bounds violation does, so it never reads unformed storage and
// never returns the null pointer of the niche (fork, OP-2, W-173).
fn Optional(T: OptionalStorage).Get(self) -> T {
  if (not self.HasValue()) {
    FailStop("carbon: Core.Optional.Get on an empty value; terminating\n");
  }
  return T.Get(self as T.Type);
}

// Choice view carrying the alternatives of `Core.Optional(T)` for `Core.Match`.
// `None()` takes an empty parameter list to match the factory function
// `Optional(T).None()`.
choice OptionalMatchView(T: type) {
  Some(value: T),
  None()
}

final impl forall [T: Destroy & OptionalStorage] Optional(T) as Match
    where .ViewType = OptionalMatchView(T) {
  fn MatchView(self) -> OptionalMatchView(T) {
    if (self.HasValue()) {
      return OptionalMatchView(T).Some(self.Get());
    }
    return OptionalMatchView(T).None();
  }
}
