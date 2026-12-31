// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Core library "prelude/types/array";

import library "prelude/default";
import library "prelude/destroy";
import library "prelude/operators/arithmetic";
import library "prelude/operators/as";
import library "prelude/operators/comparison";
import library "prelude/types/int_literal";
import library "prelude/types/int";

private fn MakeArray(T: type, N: IntLiteral) -> type = "array.make_type";

// The type `array(T, N)`.
class Array(T: type, N: IntLiteral) {
  adapt MakeArray(T, N);
}

impl forall [T: UnformedInit, N: IntLiteral] Array(T, N) as UnformedInit {}

impl forall [T: VtablePtrInit, N: IntLiteral] Array(T, N) as VtablePtrInit {
  fn Op(ref self) {
    let size: i32 = N;
    var i: i32 = 0;
    while (i < size) {
      self[i].(VtablePtrInit.Op)();
      i += 1;
    }
  }
}

match_first {
  // An array of no elements has nothing to destroy, whatever `T` is. This is the
  // first `impl`, so that nothing looks up how a `T` is destroyed: for a C++
  // class whose destructor can't be called, that is an error.
  impl forall [T: type] Array(T, 0) as DestroyImpl {
    fn Op(ref self) = "no_op";
  }

  impl forall [T: TrivialDestroy, N: IntLiteral] Array(T, N) as DestroyImpl {
    fn Op(ref self) = "no_op";
  }

  impl forall [T: Destroy, N: IntLiteral] Array(T, N) as DestroyImpl {
    fn Op(ref self) {
      var i: i32 = N;
      while (i > 0) {
        i -= 1;
        SelfDestruct(ref self[i]);
      }
    }
  }
}

// The elements move in the order of their index. The toolchain handles an array
// whose bytes move it, and one of no elements.
impl forall [T: CompleteMovableImpl, N: IntLiteral]
    Array(T, N) as CompleteMovableImpl {
  fn MoveTo(ref self, ref dest: Self) {
    let size: i32 = N;
    var i: i32 = 0;
    while (i < size) {
      self[i].(CompleteMovableImpl.MoveTo)(ref dest[i]);
      i += 1;
    }
  }
  fn EndSource(ref self) {
    var i: i32 = N;
    while (i > 0) {
      i -= 1;
      self[i].(CompleteMovableImpl.EndSource)();
    }
  }
}
