// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-STDOUT:
//   5
//   6
//   7
//   100

// A C++ conversion function that returns a reference, such as that of
// `std::reference_wrapper`, gives a `ref` parameter the object that it refers
// to: that of the parameter's type, or the subobject of its base class.

import Core library "io";
import Cpp;

inline Cpp '''
struct Label { int label = 100; };
struct Counter { int count = 0; };
struct LabeledCounter : Label, Counter {};

class CounterRef {
 public:
  explicit CounterRef(LabeledCounter& counter) : counter_(&counter) {}
  operator LabeledCounter&() const { return *counter_; }

 private:
  LabeledCounter* counter_;
};

void SetInCpp(LabeledCounter& counter) { counter.count = 5; }
''';

fn SetDerived(ref counter: Cpp.LabeledCounter) { counter.count = 6; }
fn SetBase(ref counter: Cpp.Counter) { counter.count = 7; }

fn Run() -> i32 {
  var counter: Cpp.LabeledCounter = Cpp.LabeledCounter.LabeledCounter();
  var wrapper: Cpp.CounterRef = Cpp.CounterRef.CounterRef(ref counter);

  Cpp.SetInCpp(ref wrapper);
  Core.Print(counter.count);
  SetDerived(ref wrapper);
  Core.Print(counter.count);
  SetBase(ref wrapper);
  Core.Print(counter.count);
  Core.Print(counter.label);
  return 0;
}
