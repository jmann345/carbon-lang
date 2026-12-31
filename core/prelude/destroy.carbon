// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
package Core library "prelude/destroy";

import library "prelude/operators/as";
import library "prelude/operators/bitwise";

interface SubobjectDestroy {
  fn Op(ref self);
}

// TODO: rename to `Destroy` when `require impls` adds a witness table entry.
interface DestroyImpl {
  // TODO: uncomment when `require impls` adds a witness table entry.
  // require impls SubobjectDestroy;

  // TODO: change `Self` to `partial Self`.
  fn Op(ref self);
}

// A type that implements `SubobjectDestroy` and has no `impl` of `DestroyImpl`
// gets one from the toolchain, whose `Op` does nothing.

constraint Destroy {
  extend require impls SubobjectDestroy & DestroyImpl;
}

fn SelfDestruct[T: Destroy](ref t: T) {
    t.(DestroyImpl.Op)();
    t.(SubobjectDestroy.Op)();
}

// TODO: rename to `TrivialDestroy` when `require impls` adds a witness table entry.
interface TrivialDestroyImpl {}

constraint TrivialDestroy {
  extend require impls TrivialDestroyImpl;
  require impls Destroy;
}

// `const T` and `partial T` require unwrapping before they can be destroyed.
final match_first {
  // Blanket impl for all `const`-qualified types with trivial destruction so
  // the `const`-qualified type also has trivial destruction.
  //
  // A unified special-case for all const-qualified types would mean that
  // `const T` has non-trivial destruction, even when `T` has trivial
  // destruction.
  impl forall [T: TrivialDestroy] const T as DestroyImpl {
    fn Op(ref self) = "no_op";
  }

  // Blanket impl for all `const`-qualified types without trivial destruction so
  // `const T` is destroyed using identical logic as `T`.
  //
  // The toolchain automatically calls `Core.SelfDestruct[const T]` for constant
  // objects with non-trivial destruction. Its call to `t.(Core.Destroy.Op)()`
  // matches against `const T as Destroy`. This blanket impl provides users with
  // an automatic passthrough from `const T` to `T`. Without it, `const T`
  // would get the toolchain's default, whose `Op` does nothing, even when `T`'s
  // does something.
  impl forall [T: Destroy] const T as DestroyImpl {
    fn Op(ref self) {
      (&self unsafe as T*)->(DestroyImpl.Op)();
    }
  }
}

// `partial T` is destroyed as `T` is. These impls aren't `final`, because a
// program can have an `impl partial C as Core.DestroyImpl`.
match_first {
  // `partial T` has trivial destruction if `T` does. This asks only for
  // `TrivialDestroyImpl`, which the toolchain decides from `T` itself.
  impl forall [T: TrivialDestroyImpl] partial T as DestroyImpl {
    fn Op(ref self) = "no_op";
  }

  // This requires only `DestroyImpl`, because an abstract class can have an
  // impl of it, although it can't be destroyed except as `partial`.
  impl forall [T: DestroyImpl] partial T as DestroyImpl {
    fn Op(ref self) {
      (&self unsafe as T*)->(DestroyImpl.Op)();
    }
  }
}

// The toolchain decides which types implement this. A program can't.
// TODO: rename to `Movable` when `require impls` adds a witness table entry.
interface MovableImpl {
  // Moves the value into `dest`, which has no live object. The C++ objects that
  // a constructor moved from stay alive.
  fn MoveTo(ref self, ref dest: Self);
  // Destroys these C++ objects.
  fn EndSource(ref self);
}

// The same for an object that isn't the base part of another one, so that
// `dest` was an object of exactly this type. The toolchain uses this for the
// elements of an array. Arrays have an impl in `Core`. A program can't have
// one.
interface CompleteMovableImpl {
  fn MoveTo(ref self, ref dest: Self);
  fn EndSource(ref self);
}

// A completed value of the type can be transferred into the place of any object
// that a reference to the type can designate.
constraint Movable {
  require impls MovableImpl;
  require impls Destroy;
}

// Moves a completed value into the place of an object that was just destroyed.
// The toolchain calls this for an assignment to an object of a dependent type.
fn MoveIntoPlace[T: Movable](ref source: T, ref dest: T) {
  source.(MovableImpl.MoveTo)(ref dest);
  source.(MovableImpl.EndSource)();
}
