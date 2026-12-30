// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/parts/as.carbon

// --- min_prelude/parts/destroy.carbon

package Core library "prelude/parts/destroy";

export import library "prelude/parts/as";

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

// As in core/prelude/destroy.carbon, provide the default before checking
// calls to Op below. Discarding their results can ask if () needs destruction.
impl forall [T: SubobjectDestroy] T as DestroyImpl {
  fn Op(ref self) = "no_op";
}

constraint Destroy {
  extend require impls SubobjectDestroy & DestroyImpl;
}

// TODO: Replace the impls for `partial T` below by this one when
// `require impls` adds a witness table entry:
//
// impl forall [T: Destroy] partial T as Destroy { alias Op = T.Op; }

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

match_first {
  impl forall [T: TrivialDestroy] const T as DestroyImpl {
    fn Op(ref self) = "no_op";
  }

  impl forall [T: Destroy] const T as DestroyImpl {
    fn Op(ref self) {
      (&self unsafe as T*)->(DestroyImpl.Op)();
    }
  }

  impl forall [T: TrivialDestroyImpl] partial T as DestroyImpl {
    fn Op(ref self) = "no_op";
  }

  impl forall [T: DestroyImpl] partial T as DestroyImpl {
    fn Op(ref self) {
      (&self unsafe as T*)->(DestroyImpl.Op)();
    }
  }
}

// The toolchain decides which types implement this. A program can't.
// TODO: rename to `Movable` when `require impls` adds a witness table entry.
interface MovableImpl {}

constraint Movable {
  extend require impls MovableImpl;
  require impls Destroy;
}
