// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// EXTRA-ARGS: --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/range_for.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/range_for.carbon

// --- methods_return_same_type.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
class MutableRange {
  struct Iterator {
    auto operator*() const -> int&;
    auto operator++() -> Iterator&;
    friend auto operator==(Iterator, Iterator) -> bool;
    friend auto operator!=(Iterator, Iterator) -> bool;
  };
public:
  auto begin() -> Iterator;
  auto end() -> Iterator;
};

class ConstRange {
  struct Iterator {
    auto operator*() const -> const int&;
    auto operator++() -> Iterator&;
    friend auto operator==(Iterator, Iterator) -> bool;
    friend auto operator!=(Iterator, Iterator) -> bool;
  };
public:
  auto begin() const -> Iterator;
  auto end() const -> Iterator;
};
''';

fn TestIterate[R: Core.Iterate where .ElementType = i32](r: R) {
  var sum: i32 = 0;

  //@dump-sem-ir-begin
  for (i: i32 in r) {
    sum += i;
  }
  //@dump-sem-ir-end
}

fn TestIterateDriver(var m: Cpp.MutableRange, c: Cpp.ConstRange) {
  TestIterate(m);
  TestIterate(c);
}

fn TestRangeFor(var m: Cpp.MutableRange, c: Cpp.ConstRange) {
  var sum: i32 = 0;

  //@dump-sem-ir-begin
  for (i: i32 in m) {
    sum += i;
  }
  //@dump-sem-ir-end

  //@dump-sem-ir-begin
  for (i: i32 in c) {
    sum += i;
  }
  //@dump-sem-ir-end
}

// --- methods_return_different_types.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct DiffValueType {
  auto operator+=(const DiffValueType&) -> DiffValueType&;
};

class DiffMutableRange {
  struct Iterator {
    auto operator*() const -> DiffValueType&;
    auto operator++() -> Iterator&;
  };

  struct Sentinel {
    friend auto operator==(Iterator, Sentinel) -> bool;
    friend auto operator!=(Iterator, Sentinel) -> bool;
  };
public:
  auto begin() -> Iterator;
  auto end() -> Sentinel;
};

class DiffConstRange {
  struct Iterator {
    auto operator*() const -> DiffValueType;
    auto operator++() -> Iterator&;
  };

  struct Sentinel {
    friend auto operator==(Iterator, Sentinel) -> bool;
    friend auto operator!=(Iterator, Sentinel) -> bool;
  };
public:
  auto begin() const -> Iterator;
  auto end() -> Sentinel;
};
''';

fn TestIterate[R: Core.Iterate where .ElementType = Cpp.DiffValueType](var r: R) {
  var sum: Cpp.DiffValueType = Cpp.DiffValueType.DiffValueType();

  //@dump-sem-ir-begin
  for (i: Cpp.DiffValueType in r) {
    sum += i;
  }
  //@dump-sem-ir-end
}

fn TestIterateDriver(var m: Cpp.DiffMutableRange, c: Cpp.DiffConstRange) {
  TestIterate(m);
  TestIterate(c);
}

fn TestRangeFor(var m: Cpp.DiffMutableRange, c: Cpp.DiffConstRange) {
  var sum: Cpp.DiffValueType = Cpp.DiffValueType.DiffValueType();

  //@dump-sem-ir-begin
  for (i: Cpp.DiffValueType in m) {
    sum += i;
  }

  for (i: Cpp.DiffValueType in c) {
    sum += i;
  }
  //@dump-sem-ir-end
}

// --- method_overloads.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct OverloadValueType {};

class Range {
  template<typename T>
  struct Iterator {
    auto operator*() const -> T&;
    auto operator++() -> Iterator&;
    friend auto operator==(Iterator, Iterator) -> bool;
    friend auto operator!=(Iterator, Iterator) -> bool;
  };

public:
  auto begin() const -> Iterator<const OverloadValueType>;
  auto end() const -> Iterator<const OverloadValueType>;

  auto begin() -> Iterator<OverloadValueType>;
  auto end() -> Iterator<OverloadValueType>;
};
''';

fn TestIterate[R: Core.Iterate where .ElementType = Cpp.OverloadValueType](var r: R) {
  //@dump-sem-ir-begin
  for (_: Cpp.OverloadValueType in r) {}
  //@dump-sem-ir-end
}

fn TestIterateDriver(r: Cpp.Range) {
  TestIterate(r);
}

fn TestRangeFor(var r: Cpp.Range) {
  //@dump-sem-ir-begin
  for (_: Cpp.OverloadValueType in r) {}
  //@dump-sem-ir-end
}

// --- adl_return_same_types.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
namespace N {
class ConstRange {
  struct Iterator {
    auto operator*() const -> const double&;
    auto operator++() -> Iterator&;
    friend auto operator==(Iterator, Iterator) -> bool;
    friend auto operator!=(Iterator, Iterator) -> bool;
  };
public:
  friend auto begin(const ConstRange&) -> Iterator;
  friend auto end(const ConstRange&) -> Iterator;
};
} // namespace N
''';

fn TestIterate[R: Core.Iterate where .ElementType = f64](r: R) {
  var sum: f64 = 0.0;

  //@dump-sem-ir-begin
  for (i: f64 in r) {
    sum += i;
  }
  //@dump-sem-ir-end
}

fn TestIterateDriver(c: Cpp.N.ConstRange) {
  TestIterate(c);
}

fn TestRangeFor(c: Cpp.N.ConstRange) {
  var sum: f64 = 0;

  //@dump-sem-ir-begin
  for (i: f64 in c) {
    sum += i;
  }
  //@dump-sem-ir-end
}

// --- fail_todo_adl_returns_same_types_mutable.carbon

// TODO: merge with adl_returns_same_types.carbon when passing.

library "[[@TEST_NAME]]";

import Cpp inline '''c++
namespace N {
class MutableRange {
  struct Iterator {
    auto operator*() const -> double&;
    auto operator++() -> Iterator&;
    friend auto operator==(Iterator, Iterator) -> bool;
    friend auto operator!=(Iterator, Iterator) -> bool;
  };
public:
  // CHECK:STDERR:        ╭─┤ fail_todo_adl_returns_same_types_mutable.carbon:[[@LINE+21]]:15
  // CHECK:STDERR: ->     │   friend auto begin(MutableRange&) -> Iterator;
  // CHECK:STDERR:        ·               ┳                  ┬
  // CHECK:STDERR:        ·               ┗━━━━━━━━━━━━━━━━━━━━━┫ error: value expression passed to
  // CHECK:STDERR:        ·                                  │  ┃        reference parameter
  // CHECK:STDERR:        ·                                  │  ┃        [ValueForRefParam]
  // CHECK:STDERR:        ·                                  ╰────┤ initializing function parameter
  // CHECK:STDERR:        ·                                       │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn TestIterate[R: Core.Iterate where .ElementType = f64](r: R) {
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/iterate.carbon
  // CHECK:STDERR:        │   fn Begin(self) -> Iterator;
  // CHECK:STDERR:        ·   ─────────────┬─────────────
  // CHECK:STDERR:        ·                ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·                   │ [ThunkSignature]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  friend auto begin(MutableRange&) -> Iterator;
  // CHECK:STDERR:        ╭─┤ fail_todo_adl_returns_same_types_mutable.carbon:[[@LINE+21]]:15
  // CHECK:STDERR: ->     │   friend auto end(MutableRange&) -> Iterator;
  // CHECK:STDERR:        ·               ┳                ┬
  // CHECK:STDERR:        ·               ┗━━━━━━━━━━━━━━━━━━━┫ error: value expression passed to reference
  // CHECK:STDERR:        ·                                │  ┃        parameter
  // CHECK:STDERR:        ·                                │  ┃        [ValueForRefParam]
  // CHECK:STDERR:        ·                                ╰────┤ initializing function parameter
  // CHECK:STDERR:        ·                                     │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn TestIterate[R: Core.Iterate where .ElementType = f64](r: R) {
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/iterate.carbon
  // CHECK:STDERR:        │   fn End(self) -> Sentinel;
  // CHECK:STDERR:        ·   ────────────┬────────────
  // CHECK:STDERR:        ·               ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·                  │ [ThunkSignature]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  friend auto end(MutableRange&) -> Iterator;
};
} // namespace N
''';

fn TestIterate[R: Core.Iterate where .ElementType = f64](r: R) {
  var sum: f64 = 0.0;

  //@dump-sem-ir-begin
  for (i: f64 in r) {
    sum += i;
  }
  //@dump-sem-ir-end
}

fn TestIterateDriver(var m: Cpp.N.MutableRange) {
  TestIterate(m);
}

fn TestRangeFor(var m: Cpp.N.MutableRange) {
  var sum: f64 = 0;

  //@dump-sem-ir-begin
  for (i: f64 in m) {
    sum += i;
  }
  //@dump-sem-ir-end
}

// --- adl_returns_different_types.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
namespace DiffADL {
struct ValueType {
  auto operator+=(const ValueType& other) -> ValueType&;
};

class ConstRange {
  struct Iterator {
    auto operator*() const -> ValueType;
    auto operator++() -> Iterator&;
  };

  struct Sentinel {
    friend auto operator==(Iterator, Sentinel) -> bool;
    friend auto operator!=(Iterator, Sentinel) -> bool;
  };
public:
  friend auto begin(const ConstRange&) -> Iterator;
  friend auto end(const ConstRange&) -> Sentinel;
};
} // namespace DiffADL
''';

fn TestIterate[R: Core.Iterate where .ElementType = Cpp.DiffADL.ValueType](r: R) {
  var sum: Cpp.DiffADL.ValueType = Cpp.DiffADL.ValueType.ValueType();

  //@dump-sem-ir-begin
  for (i: Cpp.DiffADL.ValueType in r) {
    sum += i;
  }
  //@dump-sem-ir-end
}

fn TestIterateDriver(c: Cpp.DiffADL.ConstRange) {
  TestIterate(c);
}

fn TestRangeFor(c: Cpp.DiffADL.ConstRange) {
  var sum: Cpp.DiffADL.ValueType = Cpp.DiffADL.ValueType.ValueType();

  //@dump-sem-ir-begin
  for (i: Cpp.DiffADL.ValueType in c) {
    sum += i;
  }
  //@dump-sem-ir-end
}

// --- fail_todo_adl_returns_different_types_mutable.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
namespace DiffMutableADL {
struct ValueType {
  auto operator+=(const ValueType& other) -> ValueType&;
};

class MutableRange {
  struct Iterator {
    auto operator*() const -> ValueType&;
    auto operator++() -> Iterator&;
  };

  struct Sentinel {
    friend auto operator==(Sentinel, Iterator) -> bool;
    friend auto operator!=(Sentinel, Iterator) -> bool;
  };
public:
  // CHECK:STDERR:        ╭─┤ fail_todo_adl_returns_different_types_mutable.carbon:[[@LINE+21]]:15
  // CHECK:STDERR: ->     │   friend auto begin(MutableRange&) -> Iterator;
  // CHECK:STDERR:        ·               ┳                  ┬
  // CHECK:STDERR:        ·               ┗━━━━━━━━━━━━━━━━━━━━━┫ error: value expression passed to
  // CHECK:STDERR:        ·                                  │  ┃        reference parameter
  // CHECK:STDERR:        ·                                  │  ┃        [ValueForRefParam]
  // CHECK:STDERR:        ·                                  ╰────┤ initializing function parameter
  // CHECK:STDERR:        ·                                       │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn TestIterate[R: Core.Iterate where .ElementType = Cpp.DiffMutableADL.Val...
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/iterate.carbon
  // CHECK:STDERR:        │   fn Begin(self) -> Iterator;
  // CHECK:STDERR:        ·   ─────────────┬─────────────
  // CHECK:STDERR:        ·                ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·                   │ [ThunkSignature]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  friend auto begin(MutableRange&) -> Iterator;
  // CHECK:STDERR:        ╭─┤ fail_todo_adl_returns_different_types_mutable.carbon:[[@LINE+21]]:15
  // CHECK:STDERR: ->     │   friend auto end(MutableRange&) -> Sentinel;
  // CHECK:STDERR:        ·               ┳                ┬
  // CHECK:STDERR:        ·               ┗━━━━━━━━━━━━━━━━━━━┫ error: value expression passed to reference
  // CHECK:STDERR:        ·                                │  ┃        parameter
  // CHECK:STDERR:        ·                                │  ┃        [ValueForRefParam]
  // CHECK:STDERR:        ·                                ╰────┤ initializing function parameter
  // CHECK:STDERR:        ·                                     │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn TestIterate[R: Core.Iterate where .ElementType = Cpp.DiffMutableADL.Val...
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/iterate.carbon
  // CHECK:STDERR:        │   fn End(self) -> Sentinel;
  // CHECK:STDERR:        ·   ────────────┬────────────
  // CHECK:STDERR:        ·               ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·                  │ [ThunkSignature]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  friend auto end(MutableRange&) -> Sentinel;
};
}
''';

fn TestIterate[R: Core.Iterate where .ElementType = Cpp.DiffMutableADL.ValueType](r: R) {
  var sum: Cpp.DiffMutableADL.ValueType = Cpp.DiffMutableADL.ValueType.ValueType();

  //@dump-sem-ir-begin
  for (i: Cpp.DiffMutableADL.ValueType in r) {
    sum += i;
  }
  //@dump-sem-ir-end
}

fn TestIterateDriver(var m: Cpp.DiffMutableADL.MutableRange) {
  // CHECK:STDERR:        ╭─┤ fail_todo_adl_returns_different_types_mutable.carbon:[[@LINE+28]]:3
  // CHECK:STDERR:        │ fn TestIterate[R: Core.Iterate where .ElementType = Cpp.DiffMutableADL.Val...
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   TestIterate(m);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·      ┃        `Rewriting operator== using operator== is not supported`
  // CHECK:STDERR:        ·      ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_todo_adl_returns_different_types_mutable.carbon:[[@LINE+15]]:3
  // CHECK:STDERR:        │ fn TestIterate[R: Core.Iterate where .ElementType = Cpp.DiffMutableADL.Val...
  // CHECK:STDERR:        ·    ─────┬─────
  // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·            │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   TestIterate(m);
  // CHECK:STDERR:        ·   ━━━━━━━┳━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: cannot convert type `Cpp.DiffMutableADL.MutableRange` into type
  // CHECK:STDERR:        · ┃        implementing
  // CHECK:STDERR:        · ┃        `Core.Iterate where .(Core.Iterate.ElementType) = Cpp.DiffMutableADL.ValueType as Core.Copy & Core.Destroy`
  // CHECK:STDERR:        · ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  TestIterate(m);
}

fn TestRangeFor(var m: Cpp.DiffMutableADL.MutableRange) {
  var sum: Cpp.DiffMutableADL.ValueType = Cpp.DiffMutableADL.ValueType.ValueType();

  //@dump-sem-ir-begin
  // CHECK:STDERR:        ╭─┤ fail_todo_adl_returns_different_types_mutable.carbon:[[@LINE+9]]:7
  // CHECK:STDERR: ->     │   for (i: Cpp.DiffMutableADL.ValueType in m) {
  // CHECK:STDERR:        ·       ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: cannot access member of interface `Core.Iterate` in type
  // CHECK:STDERR:        ·          ┃        `Cpp.DiffMutableADL.MutableRange` that does not implement that
  // CHECK:STDERR:        ·          ┃        interface
  // CHECK:STDERR:        ·          ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  for (i: Cpp.DiffMutableADL.ValueType in m) {
    sum += i;
  }
  //@dump-sem-ir-end
}

// --- fail_todo_adl_overloads.carbon

import Cpp inline '''c++
namespace OverloadADL {
struct ValueType {
  auto operator+=(const ValueType&) -> ValueType&;
};

class MutableAndConstRange {
  struct Iterator {
    auto operator*() const -> ValueType&;
    auto operator++() -> Iterator&;

    friend auto operator==(Iterator, Iterator) -> bool;
    friend auto operator!=(Iterator, Iterator) -> bool;
  };

  struct ConstIterator {
    auto operator*() const -> ValueType&;
    auto operator++() -> Iterator&;

    friend auto operator==(ConstIterator, ConstIterator) -> bool;
    friend auto operator!=(ConstIterator, ConstIterator) -> bool;
  };
  public:
    // CHECK:STDERR:        ╭─┤ fail_todo_adl_overloads.carbon:[[@LINE+22]]:17
    // CHECK:STDERR: ->     │     friend auto begin(MutableAndConstRange&) -> Iterator;
    // CHECK:STDERR:        ·                 ┳                          ┬
    // CHECK:STDERR:        ·                 ┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┫ error: value expression passed
    // CHECK:STDERR:        ·                                            │  ┃        to reference parameter
    // CHECK:STDERR:        ·                                            │  ┃        [ValueForRefParam]
    // CHECK:STDERR:        ·                                            ╰────┤ initializing function
    // CHECK:STDERR:        ·                                                 │ parameter
    // CHECK:STDERR:        ·                                                 │ [InCallToFunctionParam]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR:        │ fn TestIterate[R: Core.Iterate where .ElementType = Cpp.OverloadADL.ValueT...
    // CHECK:STDERR:        ·    ─────┬─────
    // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
    // CHECK:STDERR:        ·            │ [DeductionGenericHere]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR:        ├─┤ {{.*}}/prelude/iterate.carbon
    // CHECK:STDERR:        │   fn Begin(self) -> Iterator;
    // CHECK:STDERR:        ·   ─────────────┬─────────────
    // CHECK:STDERR:        ·                ╰──┤ while building thunk to match the signature of this function
    // CHECK:STDERR:        ·                   │ [ThunkSignature]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    friend auto begin(MutableAndConstRange&) -> Iterator;
    // CHECK:STDERR:        ╭─┤ fail_todo_adl_overloads.carbon:[[@LINE+21]]:17
    // CHECK:STDERR: ->     │     friend auto end(MutableAndConstRange&) -> Iterator;
    // CHECK:STDERR:        ·                 ┳                        ┬
    // CHECK:STDERR:        ·                 ┗━━━━━━━━━━━━━━━━━━━━━━━━━━━┫ error: value expression passed to
    // CHECK:STDERR:        ·                                          │  ┃        reference parameter
    // CHECK:STDERR:        ·                                          │  ┃        [ValueForRefParam]
    // CHECK:STDERR:        ·                                          ╰────┤ initializing function parameter
    // CHECK:STDERR:        ·                                               │ [InCallToFunctionParam]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR:        │ fn TestIterate[R: Core.Iterate where .ElementType = Cpp.OverloadADL.ValueT...
    // CHECK:STDERR:        ·    ─────┬─────
    // CHECK:STDERR:        ·         ╰──┤ while deducing parameters of generic declared here
    // CHECK:STDERR:        ·            │ [DeductionGenericHere]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR:        ├─┤ {{.*}}/prelude/iterate.carbon
    // CHECK:STDERR:        │   fn End(self) -> Sentinel;
    // CHECK:STDERR:        ·   ────────────┬────────────
    // CHECK:STDERR:        ·               ╰──┤ while building thunk to match the signature of this function
    // CHECK:STDERR:        ·                  │ [ThunkSignature]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    friend auto end(MutableAndConstRange&) -> Iterator;

    friend auto begin(const MutableAndConstRange&) -> ConstIterator;
    friend auto end(const MutableAndConstRange&) -> ConstIterator;
};
}
''';

fn TestIterate[R: Core.Iterate where .ElementType = Cpp.OverloadADL.ValueType](r: R) {
  var sum: Cpp.OverloadADL.ValueType = Cpp.OverloadADL.ValueType.ValueType();

  //@dump-sem-ir-begin
  for (i: Cpp.OverloadADL.ValueType in r) {
    sum += i;
  }
  //@dump-sem-ir-end
}

fn TestIterateDriver(var mc: Cpp.OverloadADL.MutableAndConstRange) {
  TestIterate(mc);
}

fn TestRangeFor(var mc: Cpp.OverloadADL.MutableAndConstRange) {
  var sum: Cpp.OverloadADL.ValueType = Cpp.OverloadADL.ValueType.ValueType();

  //@dump-sem-ir-begin
  for (i: Cpp.OverloadADL.ValueType in mc) {
    sum += i;
  }
  //@dump-sem-ir-end
}

// --- fail_never_valid.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
class NoBeginEnd {};

struct NoBeginMethod {
  auto end() -> int;
};

struct NoEndMethod {
  auto begin() -> int;
};

struct NoBeginADL {
  friend auto end(NoBeginADL) -> int;
};

struct NoEndADL {
  friend auto begin(NoEndADL) -> int;
};

struct BeginMethodEndADL {
  auto begin() -> int;
  friend auto end(BeginMethodEndADL) -> int;
};

struct BeginADLEndMethod {
  friend auto begin(BeginADLEndMethod) -> int;
  auto end() -> int;
};

struct BeginFieldEndMethod {
  int begin;
  auto end() -> int;
};

struct BeginMethodEndField {
  auto begin() -> int;
  int end;
};

struct BeginMethodDeleted {
  auto begin() = delete;
  auto end() -> int;
};

struct EndMethodDeleted {
  auto begin() -> int;
  auto end() = delete;
};

struct BeginFunctionDeleted {
  friend auto begin(const BeginFunctionDeleted&) = delete;
  friend auto end(const BeginFunctionDeleted&) -> int;
};

struct EndFunctionDeleted {
  friend auto begin(const EndFunctionDeleted&) -> int;
  friend auto end(const EndFunctionDeleted&) = delete;
};
''';

fn Test[R: Core.Iterate](unused r: R) {}

fn TestDriver(var no_begin_end: Cpp.NoBeginEnd,
              var no_begin_method: Cpp.NoBeginMethod,
              var no_end_method: Cpp.NoEndMethod,
              var no_begin_adl: Cpp.NoBeginADL,
              var no_end_adl: Cpp.NoEndADL,
              var begin_method_end_adl: Cpp.BeginMethodEndADL,
              var begin_adl_end_method: Cpp.BeginADLEndMethod,
              var begin_field_end_method: Cpp.BeginFieldEndMethod,
              var begin_method_end_field: Cpp.BeginMethodEndField,
              var begin_method_deleted: Cpp.BeginMethodDeleted,
              var end_method_deleted: Cpp.EndMethodDeleted,
              var begin_function_deleted: Cpp.BeginFunctionDeleted,
              var end_function_deleted: Cpp.EndFunctionDeleted)
{
  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn Test[R: Core.Iterate](unused r: R) {}
  // CHECK:STDERR:        ·    ──┬─
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Test(no_begin_end);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.NoBeginEnd` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Iterate`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Test(no_begin_end);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn Test[R: Core.Iterate](unused r: R) {}
  // CHECK:STDERR:        ·    ──┬─
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Test(no_begin_method);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.NoBeginMethod` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Iterate`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Test(no_begin_method);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn Test[R: Core.Iterate](unused r: R) {}
  // CHECK:STDERR:        ·    ──┬─
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Test(no_end_method);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.NoEndMethod` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Iterate`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Test(no_end_method);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn Test[R: Core.Iterate](unused r: R) {}
  // CHECK:STDERR:        ·    ──┬─
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Test(no_begin_adl);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.NoBeginADL` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Iterate`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Test(no_begin_adl);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn Test[R: Core.Iterate](unused r: R) {}
  // CHECK:STDERR:        ·    ──┬─
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Test(no_end_adl);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.NoEndADL` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Iterate`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Test(no_end_adl);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn Test[R: Core.Iterate](unused r: R) {}
  // CHECK:STDERR:        ·    ──┬─
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Test(begin_method_end_adl);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.BeginMethodEndADL` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Iterate`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Test(begin_method_end_adl);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn Test[R: Core.Iterate](unused r: R) {}
  // CHECK:STDERR:        ·    ──┬─
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Test(begin_adl_end_method);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.BeginADLEndMethod` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Iterate`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Test(begin_adl_end_method);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn Test[R: Core.Iterate](unused r: R) {}
  // CHECK:STDERR:        ·    ──┬─
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Test(begin_field_end_method);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.BeginFieldEndMethod` into type
  // CHECK:STDERR:        ·      ┃        implementing `Core.Iterate`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Test(begin_field_end_method);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn Test[R: Core.Iterate](unused r: R) {}
  // CHECK:STDERR:        ·    ──┬─
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Test(begin_method_end_field);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.BeginMethodEndField` into type
  // CHECK:STDERR:        ·      ┃        implementing `Core.Iterate`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Test(begin_method_end_field);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+30]]:28
  // CHECK:STDERR:        │   auto begin() = delete;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ 'begin' has been explicitly marked deleted here
  // CHECK:STDERR:        ·           │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn Test[R: Core.Iterate](unused r: R) {}
  // CHECK:STDERR:        ·    ──┬─
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Test(begin_method_deleted);
  // CHECK:STDERR:        ·                            ┳
  // CHECK:STDERR:        ·                            ┗━━┫ error: attempt to use a deleted function
  // CHECK:STDERR:        ·                               ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn Test[R: Core.Iterate](unused r: R) {}
  // CHECK:STDERR:        ·    ──┬─
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Test(begin_method_deleted);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.BeginMethodDeleted` into type
  // CHECK:STDERR:        ·      ┃        implementing `Core.Iterate`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Test(begin_method_deleted);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+29]]:26
  // CHECK:STDERR:        │   auto end() = delete;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ 'end' has been explicitly marked deleted here [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn Test[R: Core.Iterate](unused r: R) {}
  // CHECK:STDERR:        ·    ──┬─
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Test(end_method_deleted);
  // CHECK:STDERR:        ·                          ┳
  // CHECK:STDERR:        ·                          ┗━━┫ error: attempt to use a deleted function
  // CHECK:STDERR:        ·                             ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn Test[R: Core.Iterate](unused r: R) {}
  // CHECK:STDERR:        ·    ──┬─
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Test(end_method_deleted);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.EndMethodDeleted` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Iterate`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Test(end_method_deleted);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+30]]:30
  // CHECK:STDERR:        │   friend auto begin(const BeginFunctionDeleted&) = delete;
  // CHECK:STDERR:        ·               ┬
  // CHECK:STDERR:        ·               ╰──┤ candidate function has been explicitly deleted
  // CHECK:STDERR:        ·                  │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn Test[R: Core.Iterate](unused r: R) {}
  // CHECK:STDERR:        ·    ──┬─
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Test(begin_function_deleted);
  // CHECK:STDERR:        ·                              ┳
  // CHECK:STDERR:        ·                              ┗━━┫ error: call to deleted function 'begin'
  // CHECK:STDERR:        ·                                 ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn Test[R: Core.Iterate](unused r: R) {}
  // CHECK:STDERR:        ·    ──┬─
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Test(begin_function_deleted);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.BeginFunctionDeleted` into type
  // CHECK:STDERR:        ·      ┃        implementing `Core.Iterate`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Test(begin_function_deleted);

  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+30]]:28
  // CHECK:STDERR:        │   friend auto end(const EndFunctionDeleted&) = delete;
  // CHECK:STDERR:        ·               ┬
  // CHECK:STDERR:        ·               ╰──┤ candidate function has been explicitly deleted
  // CHECK:STDERR:        ·                  │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn Test[R: Core.Iterate](unused r: R) {}
  // CHECK:STDERR:        ·    ──┬─
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Test(end_function_deleted);
  // CHECK:STDERR:        ·                            ┳
  // CHECK:STDERR:        ·                            ┗━━┫ error: call to deleted function 'end'
  // CHECK:STDERR:        ·                               ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_never_valid.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn Test[R: Core.Iterate](unused r: R) {}
  // CHECK:STDERR:        ·    ──┬─
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Test(end_function_deleted);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.EndFunctionDeleted` into type
  // CHECK:STDERR:        ·      ┃        implementing `Core.Iterate`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Test(end_function_deleted);
}

// CHECK:STDOUT: --- methods_return_same_type.carbon = $methods_return_same_type
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.7f6: type = fn_type @Optional.Get, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.Get.d28: %Optional.Get.type.7f6 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.4b0: type = fn_type @Optional.HasValue, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.05f: %Optional.HasValue.type.4b0 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.6f0: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.74f: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.188: %T.as_type.as.OptionalStorage.impl.Get.type.74f = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.8aa: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.8ed: %T.as_type.as.OptionalStorage.impl.Has.type.8aa = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.695: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.39d: %T.as_type.as.OptionalStorage.impl.Some.type.695 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.38d: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.f46: %T.as_type.as.OptionalStorage.impl.None.type.38d = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.c3c: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.103: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.020: %Destroy.type = facet_value %DefaultOptionalStorage.6f0, (%SubobjectDestroy.lookup_impl_witness.c3c, %DestroyImpl.lookup_impl_witness.103) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N.586: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N.586) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.1: type = fn_type @SubobjectDestroy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.1: %SubobjectDestroy.WithSelf.Op.type.2cb159.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ac2: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.2: type = class_type @Int, @Int(%To) [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %CppRange.type: type = facet_type <@CppRange> [concrete]
// CHECK:STDOUT:   %.Self.ef5: %CppRange.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.28b: <witness> = lookup_impl_witness %.Self.ef5, @CppRangeForIterate [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.3c7: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.28b, element0 [symbolic_self]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.1aa: <witness> = lookup_impl_witness %impl.elem0.3c7, @CppUnsafeDeref [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.13e: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.1aa, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange_where.type.4d3: type = facet_type <@CppRange where %impl.elem0.13e impls @Copy> [concrete]
// CHECK:STDOUT:   %T.896: %CppRange_where.type.4d3 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.a7d: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.896) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.02f: %T.as_type.as.Iterate.impl.Next.type.a7d = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.e96: <witness> = lookup_impl_witness %T.896, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.7c1: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.e96, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.8d9: <witness> = lookup_impl_witness %impl.elem0.7c1, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.8fd: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.8d9, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.c0f: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.896) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.396: %T.as_type.as.Iterate.impl.NewCursor.type.c0f = struct_value () [symbolic]
// CHECK:STDOUT:   %impl.elem1.88a: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.e96, element1 [symbolic]
// CHECK:STDOUT:   %tuple.type.ac9: type = tuple_type (%impl.elem0.7c1, %impl.elem1.88a) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.217: <witness> = lookup_impl_witness %tuple.type.ac9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.b2e: <witness> = lookup_impl_witness %tuple.type.ac9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.59a: %Destroy.type = facet_value %tuple.type.ac9, (%SubobjectDestroy.lookup_impl_witness.217, %DestroyImpl.lookup_impl_witness.b2e) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.5cd: <witness> = lookup_impl_witness %impl.elem0.8fd, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.f40: <witness> = lookup_impl_witness %impl.elem0.8fd, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.467: <witness> = lookup_impl_witness %impl.elem0.8fd, @Copy [symbolic]
// CHECK:STDOUT:   %facet_value.692: %facet_type.130 = facet_value %impl.elem0.8fd, (%SubobjectDestroy.lookup_impl_witness.5cd, %DestroyImpl.lookup_impl_witness.f40, %Copy.lookup_impl_witness.467) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.586) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.d4f: %facet_type.130 = facet_value %i32, (%custom_witness.d60edf.1, %DestroyImpl.impl_witness.ac2, %Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.1b4: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.d4f> [concrete]
// CHECK:STDOUT:   %pattern_type.104: type = pattern_type %Iterate_where.type.1b4 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.104 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.1b4 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.617: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt.527: %pattern_type.617 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt.6a9: %pattern_type.617 = wrapper_binding_pattern r, %r.param_patt.527 [symbolic]
// CHECK:STDOUT:   %facet_type.e61: type = facet_type <@IntFitsIn, @IntFitsIn(%Int.f670f2.2) & @AnyInt> [symbolic]
// CHECK:STDOUT:   %From.776: %facet_type.e61 = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.021: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%To, %From.776) [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.c43: %From.as_type.as.ImplicitAs.impl.Convert.type.021 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.type.9fe: type = fn_type @Int.as.AnyInt.impl.AsInt, @Int.as.AnyInt.impl(%N.586) [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.c51: %Int.as.AnyInt.impl.AsInt.type.9fe = struct_value () [symbolic]
// CHECK:STDOUT:   %i.patt.dd2: %pattern_type.d94 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.ec0: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.347: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.ec0) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.b67: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.347) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.44a: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.347) [symbolic]
// CHECK:STDOUT:   %.142: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.b67, %Iterate.facet.347 [symbolic]
// CHECK:STDOUT:   %impl.elem2.2bd: %.142 = impl_witness_access %Iterate.lookup_impl_witness.ec0, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.1aa: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.ec0, element1 [symbolic]
// CHECK:STDOUT:   %as_type.a20: type = facet_access_type %impl.elem1.1aa [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.f68: <specific function> = specific_impl_function %impl.elem2.2bd, @Iterate.WithSelf.NewCursor(%Iterate.facet.347) [symbolic]
// CHECK:STDOUT:   %.0ee: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.44a, %Iterate.facet.347 [symbolic]
// CHECK:STDOUT:   %impl.elem3.cf9: %.0ee = impl_witness_access %Iterate.lookup_impl_witness.ec0, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.dd6: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.d4f) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.31d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.533, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.d4f) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.ab4: %Destroy.type = facet_value %DefaultOptionalStorage.dd6, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.31d) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.8f0: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.d4f) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.956: %OptionalStorage.type = facet_value %i32, (%OptionalStorage.impl_witness.8f0) [concrete]
// CHECK:STDOUT:   %Optional.bc7: type = class_type @Optional, @Optional(%OptionalStorage.facet.956) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.46b: <specific function> = specific_impl_function %impl.elem3.cf9, @Iterate.WithSelf.Next(%Iterate.facet.347) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.c72: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.956) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.265: %Optional.HasValue.type.c72 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.f80: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.956) [concrete]
// CHECK:STDOUT:   %Optional.Get.e68: %Optional.Get.type.f80 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.ffb: <specific function> = specific_function %Optional.HasValue.265, @Optional.HasValue(%OptionalStorage.facet.956) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.9a5: <specific function> = specific_function %Optional.Get.e68, @Optional.Get(%OptionalStorage.facet.956) [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.243: type = facet_type <@AddAssignWith, @AddAssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.2 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.4b4882.1: type = fn_type @Int.as.AddAssignWith.impl.Op.1, @Int.as.AddAssignWith.impl(%N.586, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.b7ae8f.1: %Int.as.AddAssignWith.impl.Op.type.4b4882.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.4b4882.2: type = fn_type @Int.as.AddAssignWith.impl.Op.2, @Int.as.AddAssignWith.impl(%N.586, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.b7ae8f.2: %Int.as.AddAssignWith.impl.Op.type.4b4882.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.53e: type = facet_type <@IntFitsIn, @IntFitsIn(%i32) & @AnyInt> [concrete]
// CHECK:STDOUT:   %custom_witness.633: <witness> = custom_witness (), @IntFitsIn, @IntFitsIn(%i32) [concrete]
// CHECK:STDOUT:   %AnyInt.impl_witness.5e0: <witness> = impl_witness imports.%AnyInt.impl_witness_table, @Int.as.AnyInt.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.cba: %facet_type.53e = facet_value %i32, (%custom_witness.633, %AnyInt.impl_witness.5e0) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.54a: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.883, @From.as_type.as.ImplicitAs.impl(%int_32, %facet_value.cba) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.a05: %ImplicitAs.type.c90 = facet_value %i32, (%ImplicitAs.impl_witness.54a) [concrete]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.1e3: <witness> = impl_witness imports.%AddAssignWith.impl_witness_table.158, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.a05) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.7c0: %AddAssignWith.type.243 = facet_value %i32, (%AddAssignWith.impl_witness.1e3) [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.e7d: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%i32, %AddAssignWith.facet.7c0) [concrete]
// CHECK:STDOUT:   %.41d: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.e7d, %AddAssignWith.facet.7c0 [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.758273.1: type = fn_type @Int.as.AddAssignWith.impl.Op.2, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.a05) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.549aa9.1: %Int.as.AddAssignWith.impl.Op.type.758273.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.type.758273.2: type = fn_type @Int.as.AddAssignWith.impl.Op.1, @Int.as.AddAssignWith.impl(%int_32, %ImplicitAs.facet.a05) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.549aa9.2: %Int.as.AddAssignWith.impl.Op.type.758273.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.2aca84.1: <specific function> = specific_function %Int.as.AddAssignWith.impl.Op.549aa9.2, @Int.as.AddAssignWith.impl.Op.1(%int_32, %ImplicitAs.facet.a05) [concrete]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.2aca84.2: <specific function> = specific_function %Int.as.AddAssignWith.impl.Op.549aa9.1, @Int.as.AddAssignWith.impl.Op.2(%int_32, %ImplicitAs.facet.a05) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc34 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.52f: %SubobjectDestroy.type = facet_value %Optional.bc7, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.85f: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.52f) [concrete]
// CHECK:STDOUT:   %Destroy.facet.4ff: %Destroy.type = facet_value %Optional.bc7, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.85f) [concrete]
// CHECK:STDOUT:   %MutableRange: type = class_type @MutableRange [concrete]
// CHECK:STDOUT:   %pattern_type.e63: type = pattern_type %MutableRange [concrete]
// CHECK:STDOUT:   %ConstRange: type = class_type @ConstRange [concrete]
// CHECK:STDOUT:   %pattern_type.0ba: type = pattern_type %ConstRange [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %Iterator.c86: type = class_type @Iterator.1 [concrete]
// CHECK:STDOUT:   %MutableRange.Begin.type: type = fn_type @MutableRange.Begin [concrete]
// CHECK:STDOUT:   %MutableRange.Begin: %MutableRange.Begin.type = struct_value () [concrete]
// CHECK:STDOUT:   %MutableRange.End.type: type = fn_type @MutableRange.End [concrete]
// CHECK:STDOUT:   %MutableRange.End: %MutableRange.End.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.c6a: <witness> = custom_witness (%Iterator.c86, %Iterator.c86, %MutableRange.Begin, %MutableRange.End), @CppRangeForIterate [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.119fc5.1: type = fn_type @Iterator.Op.1 [concrete]
// CHECK:STDOUT:   %Iterator.Op.645a90.1: %Iterator.Op.type.119fc5.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d73: <witness> = custom_witness (%Iterator.Op.645a90.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.38d: %SubobjectDestroy.type = facet_value %Iterator.c86, (%custom_witness.d73) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.85c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.38d) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.119fc5.2: type = fn_type @Iterator.Op.2 [concrete]
// CHECK:STDOUT:   %Iterator.Op.645a90.2: %Iterator.Op.type.119fc5.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b95: <witness> = custom_witness (%i32, %Iterator.Op.645a90.2), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.119fc5.3: type = fn_type @Iterator.Op.3 [concrete]
// CHECK:STDOUT:   %Iterator.Op.645a90.3: %Iterator.Op.type.119fc5.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.f56: <witness> = custom_witness (%Iterator.Op.645a90.3), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type.ca8475.1: type = fn_type @Equal.1 [concrete]
// CHECK:STDOUT:   %Equal.285b15.1: %Equal.type.ca8475.1 = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type.53d9ee.1: type = fn_type @NotEqual.1 [concrete]
// CHECK:STDOUT:   %NotEqual.119263.1: %NotEqual.type.53d9ee.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.dbd: <witness> = custom_witness (%Equal.285b15.1, %NotEqual.119263.1), @EqWith, @EqWith(%Iterator.c86) [concrete]
// CHECK:STDOUT:   %facet_value.4f9: %CppRange_where.type.4d3 = facet_value %MutableRange, (%custom_witness.d73, %DestroyImpl.impl_witness.85c, %custom_witness.d60edf.1, %DestroyImpl.impl_witness.ac2, %Copy.impl_witness.2b9, %custom_witness.d73, %DestroyImpl.impl_witness.85c, %custom_witness.b95, %custom_witness.f56, %custom_witness.dbd, %custom_witness.c6a) [concrete]
// CHECK:STDOUT:   %tuple.type.b54: type = tuple_type (%Iterator.c86, %Iterator.c86) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.10: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.10: %SubobjectDestroy.WithSelf.Op.type.2cb159.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.7bb2: %SubobjectDestroy.type = facet_value %tuple.type.b54, (%custom_witness.d60edf.10) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.9f7: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.7bb2) [concrete]
// CHECK:STDOUT:   %Destroy.facet.633: %Destroy.type = facet_value %tuple.type.b54, (%custom_witness.d60edf.10, %DestroyImpl.impl_witness.9f7) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.7f3: <witness> = impl_witness imports.%Iterate.impl_witness_table.e41, @T.as_type.as.Iterate.impl(%facet_value.4f9) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.a59: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.4f9) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.0a3: %T.as_type.as.Iterate.impl.NewCursor.type.a59 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.1e8: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.4f9) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.025: %T.as_type.as.Iterate.impl.Next.type.1e8 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.e21: %Iterate_where.type.1b4 = facet_value %MutableRange, (%Iterate.impl_witness.7f3) [concrete]
// CHECK:STDOUT:   %r.param_patt.c79: %pattern_type.e63 = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.94f: %pattern_type.e63 = wrapper_binding_pattern r, %r.param_patt.c79 [concrete]
// CHECK:STDOUT:   %Iterator.0e9: type = class_type @Iterator.2 [concrete]
// CHECK:STDOUT:   %ConstRange.Begin.type: type = fn_type @ConstRange.Begin [concrete]
// CHECK:STDOUT:   %ConstRange.Begin: %ConstRange.Begin.type = struct_value () [concrete]
// CHECK:STDOUT:   %ConstRange.End.type: type = fn_type @ConstRange.End [concrete]
// CHECK:STDOUT:   %ConstRange.End: %ConstRange.End.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.1cd: <witness> = custom_witness (%Iterator.0e9, %Iterator.0e9, %ConstRange.Begin, %ConstRange.End), @CppRangeForIterate [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.7ff32b.1: type = fn_type @Iterator.Op.4 [concrete]
// CHECK:STDOUT:   %Iterator.Op.5c17c4.1: %Iterator.Op.type.7ff32b.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.aea: <witness> = custom_witness (%Iterator.Op.5c17c4.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a26: %SubobjectDestroy.type = facet_value %Iterator.0e9, (%custom_witness.aea) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.0d1: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a26) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.7ff32b.2: type = fn_type @Iterator.Op.5 [concrete]
// CHECK:STDOUT:   %Iterator.Op.5c17c4.2: %Iterator.Op.type.7ff32b.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.373: <witness> = custom_witness (%i32, %Iterator.Op.5c17c4.2), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.7ff32b.3: type = fn_type @Iterator.Op.6 [concrete]
// CHECK:STDOUT:   %Iterator.Op.5c17c4.3: %Iterator.Op.type.7ff32b.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b7a: <witness> = custom_witness (%Iterator.Op.5c17c4.3), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type.ca8475.2: type = fn_type @Equal.2 [concrete]
// CHECK:STDOUT:   %Equal.285b15.2: %Equal.type.ca8475.2 = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type.53d9ee.2: type = fn_type @NotEqual.2 [concrete]
// CHECK:STDOUT:   %NotEqual.119263.2: %NotEqual.type.53d9ee.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b01: <witness> = custom_witness (%Equal.285b15.2, %NotEqual.119263.2), @EqWith, @EqWith(%Iterator.0e9) [concrete]
// CHECK:STDOUT:   %facet_value.707: %CppRange_where.type.4d3 = facet_value %ConstRange, (%custom_witness.aea, %DestroyImpl.impl_witness.0d1, %custom_witness.d60edf.1, %DestroyImpl.impl_witness.ac2, %Copy.impl_witness.2b9, %custom_witness.aea, %DestroyImpl.impl_witness.0d1, %custom_witness.373, %custom_witness.b7a, %custom_witness.b01, %custom_witness.1cd) [concrete]
// CHECK:STDOUT:   %tuple.type.4be: type = tuple_type (%Iterator.0e9, %Iterator.0e9) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.11: type = fn_type @SubobjectDestroy.WithSelf.Op.10 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.11: %SubobjectDestroy.WithSelf.Op.type.2cb159.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.11: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.11), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.3a4: %SubobjectDestroy.type = facet_value %tuple.type.4be, (%custom_witness.d60edf.11) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f53: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.3a4) [concrete]
// CHECK:STDOUT:   %Destroy.facet.25a: %Destroy.type = facet_value %tuple.type.4be, (%custom_witness.d60edf.11, %DestroyImpl.impl_witness.f53) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.5be: <witness> = impl_witness imports.%Iterate.impl_witness_table.e41, @T.as_type.as.Iterate.impl(%facet_value.707) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.bcf: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.707) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.5d1: %T.as_type.as.Iterate.impl.NewCursor.type.bcf = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.767: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.707) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.039: %T.as_type.as.Iterate.impl.Next.type.767 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.2d9: %Iterate_where.type.1b4 = facet_value %ConstRange, (%Iterate.impl_witness.5be) [concrete]
// CHECK:STDOUT:   %r.param_patt.83e: %pattern_type.0ba = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.c21: %pattern_type.0ba = wrapper_binding_pattern r, %r.param_patt.83e [concrete]
// CHECK:STDOUT:   %Iterate.facet.688: %Iterate.type = facet_value %MutableRange, (%Iterate.impl_witness.7f3) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.0ac: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.688) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.70c: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.688) [concrete]
// CHECK:STDOUT:   %.1e3: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.0ac, %Iterate.facet.688 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn.df3: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.0a3, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.4f9) [concrete]
// CHECK:STDOUT:   %.7b7: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.70c, %Iterate.facet.688 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn.ed9: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.025, @T.as_type.as.Iterate.impl.Next(%facet_value.4f9) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.776: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.633) [concrete]
// CHECK:STDOUT:   %Iterate.facet.234: %Iterate.type = facet_value %ConstRange, (%Iterate.impl_witness.5be) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.bed: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.234) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.8b9: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.234) [concrete]
// CHECK:STDOUT:   %.84b: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.bed, %Iterate.facet.234 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn.318: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.5d1, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.707) [concrete]
// CHECK:STDOUT:   %.ed3: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.8b9, %Iterate.facet.234 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn.61d: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.039, @T.as_type.as.Iterate.impl.Next(%facet_value.707) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.803: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.25a) [concrete]
// CHECK:STDOUT:   %complete_type.26d: <witness> = complete_type_witness %tuple.type.b54 [concrete]
// CHECK:STDOUT:   %complete_type.933: <witness> = complete_type_witness %tuple.type.4be [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.d9a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.020)]
// CHECK:STDOUT:   %Core.import_ref.2e6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.38d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.f46)]
// CHECK:STDOUT:   %Core.import_ref.8049: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.695) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.39d)]
// CHECK:STDOUT:   %Core.import_ref.f49: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.8aa) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.8ed)]
// CHECK:STDOUT:   %Core.import_ref.c8c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.74f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.188)]
// CHECK:STDOUT:   %Core.import_ref.1cf = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.f67 = impl_witness_table (%Core.import_ref.d9a, %Core.import_ref.2e6, %Core.import_ref.8049, %Core.import_ref.f49, %Core.import_ref.c8c, %Core.import_ref.1cf), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.191: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.4b0) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.05f)]
// CHECK:STDOUT:   %Core.import_ref.6c47c: @Optional.%Optional.Get.type (%Optional.Get.type.7f6) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.d28)]
// CHECK:STDOUT:   %Core.import_ref.28a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.28a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.409: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.692)]
// CHECK:STDOUT:   %Core.import_ref.edb: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.59a)]
// CHECK:STDOUT:   %Core.import_ref.e2f: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.c0f) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.396)]
// CHECK:STDOUT:   %Core.import_ref.caf: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.a7d) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.02f)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.e41 = impl_witness_table (%Core.import_ref.409, %Core.import_ref.edb, %Core.import_ref.e2f, %Core.import_ref.caf), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.043: @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert.type (%From.as_type.as.ImplicitAs.impl.Convert.type.021) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert (constants.%From.as_type.as.ImplicitAs.impl.Convert.c43)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.883 = impl_witness_table (%Core.import_ref.043), @From.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.f5f: Core.IntLiteral = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%N (constants.%N.586)]
// CHECK:STDOUT:   %Core.import_ref.e37: @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt.type (%Int.as.AnyInt.impl.AsInt.type.9fe) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt (constants.%Int.as.AnyInt.impl.AsInt.c51)]
// CHECK:STDOUT:   %AnyInt.impl_witness_table = impl_witness_table (%Core.import_ref.f5f, %Core.import_ref.e37), @Int.as.AnyInt.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cb3: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.533 = impl_witness_table (%Core.import_ref.cb3), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.97d: @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.type.2 (%Int.as.AddAssignWith.impl.Op.type.4b4882.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.2 (constants.%Int.as.AddAssignWith.impl.Op.b7ae8f.1)]
// CHECK:STDOUT:   %AddAssignWith.impl_witness_table.158 = impl_witness_table (%Core.import_ref.97d), @Int.as.AddAssignWith.impl [concrete]
// CHECK:STDOUT:   %Core.Op.9ba: @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.type.1 (%Int.as.AddAssignWith.impl.Op.type.4b4882.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddAssignWith.impl.%Int.as.AddAssignWith.impl.Op.1 (constants.%Int.as.AddAssignWith.impl.Op.b7ae8f.2)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc30_17.2: %Iterate_where.type.1b4) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc30_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.ec0)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc30_61.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.347)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.b67)]
// CHECK:STDOUT:   %.loc34_19.17: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc34_19.17 (constants.%.142)]
// CHECK:STDOUT:   %impl.elem2.loc34_19.2: @TestIterate.%.loc34_19.17 (%.142) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc34_19.2 (constants.%impl.elem2.2bd)]
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.3: <specific function> = specific_impl_function %impl.elem2.loc34_19.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc34_19.3 (constants.%specific_impl_fn.f68)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.44a)]
// CHECK:STDOUT:   %.loc34_19.18: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc34_19.18 (constants.%.0ee)]
// CHECK:STDOUT:   %impl.elem3.loc34_19.2: @TestIterate.%.loc34_19.18 (%.0ee) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc34_19.2 (constants.%impl.elem3.cf9)]
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.4: <specific function> = specific_impl_function %impl.elem3.loc34_19.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc34_19.4 (constants.%specific_impl_fn.46b)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc30_61.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.d94 = value_binding_pattern i [concrete = constants.%i.patt.dd2]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc30_61.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc34_19.1: @TestIterate.%.loc34_19.17 (%.142) = impl_witness_access constants.%Iterate.lookup_impl_witness.ec0, element2 [symbolic = %impl.elem2.loc34_19.2 (constants.%impl.elem2.2bd)]
// CHECK:STDOUT:     %bound_method.loc34_19.1: <bound method> = bound_method %r.ref, %impl.elem2.loc34_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc34_19.1: <specific function> = specific_impl_function %impl.elem2.loc34_19.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.347) [symbolic = %specific_impl_fn.loc34_19.3 (constants.%specific_impl_fn.f68)]
// CHECK:STDOUT:     %bound_method.loc34_19.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc34_19.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.a20) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.a20) to %var = call %bound_method.loc34_19.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc34_19.1: @TestIterate.%.loc34_19.18 (%.0ee) = impl_witness_access constants.%Iterate.lookup_impl_witness.ec0, element3 [symbolic = %impl.elem3.loc34_19.2 (constants.%impl.elem3.cf9)]
// CHECK:STDOUT:     %bound_method.loc34_19.3: <bound method> = bound_method %r.ref, %impl.elem3.loc34_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc34_19.2: <specific function> = specific_impl_function %impl.elem3.loc34_19.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.347) [symbolic = %specific_impl_fn.loc34_19.4 (constants.%specific_impl_fn.46b)]
// CHECK:STDOUT:     %bound_method.loc34_19.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc34_19.2
// CHECK:STDOUT:     %.loc34_19.1: ref %Optional.bc7 = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.bc7 to %.loc34_19.1 = call %bound_method.loc34_19.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc34_19.2: ref %Optional.bc7 = temporary %.loc34_19.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc34_19.3: %Optional.HasValue.type.c72 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.956) [concrete = constants.%Optional.HasValue.265]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.c72 = name_ref HasValue, %.loc34_19.3 [concrete = constants.%Optional.HasValue.265]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc34_19.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.956) [concrete = constants.%Optional.HasValue.specific_fn.ffb]
// CHECK:STDOUT:     %bound_method.loc34_19.5: <bound method> = bound_method %.loc34_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc34_19.4: %Optional.bc7 = acquire_value %.loc34_19.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc34_19.5(%.loc34_19.4)
// CHECK:STDOUT:     %.loc34_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc34_19.6: bool = converted %Optional.HasValue.call, %.loc34_19.5
// CHECK:STDOUT:     if %.loc34_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc34_19.7: %Optional.Get.type.f80 = specific_constant imports.%Core.import_ref.6c47c, @Optional(constants.%OptionalStorage.facet.956) [concrete = constants.%Optional.Get.e68]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.f80 = name_ref Get, %.loc34_19.7 [concrete = constants.%Optional.Get.e68]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc34_19.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.956) [concrete = constants.%Optional.Get.specific_fn.9a5]
// CHECK:STDOUT:     %bound_method.loc34_19.6: <bound method> = bound_method %.loc34_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc34_19.8: %Optional.bc7 = acquire_value %.loc34_19.2
// CHECK:STDOUT:     %Optional.Get.call: init %i32 = call %bound_method.loc34_19.6(%.loc34_19.8)
// CHECK:STDOUT:     %.loc34_19.9: %i32 = value_of_initializer %Optional.Get.call
// CHECK:STDOUT:     %.loc34_19.10: %i32 = converted %Optional.Get.call, %.loc34_19.9
// CHECK:STDOUT:     %i32.loc34: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i: %i32 = wrapper_binding i, %.loc34_19.10
// CHECK:STDOUT:     %sum.ref: ref %i32 = name_ref sum, %sum
// CHECK:STDOUT:     %i.ref: %i32 = name_ref i, %i
// CHECK:STDOUT:     %impl.elem0.loc35: %.41d = impl_witness_access constants.%AddAssignWith.impl_witness.1e3, element0 [concrete = constants.%Int.as.AddAssignWith.impl.Op.549aa9.2]
// CHECK:STDOUT:     %bound_method.loc35_9.1: <bound method> = bound_method %sum.ref, %impl.elem0.loc35
// CHECK:STDOUT:     %specific_fn.loc35: <specific function> = specific_function %impl.elem0.loc35, @Int.as.AddAssignWith.impl.Op.1(constants.%int_32, constants.%ImplicitAs.facet.a05) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.2aca84.1]
// CHECK:STDOUT:     %bound_method.loc35_9.2: <bound method> = bound_method %sum.ref, %specific_fn.loc35
// CHECK:STDOUT:     %.loc35: %Int.as.AddAssignWith.impl.Op.type.758273.1 = specific_constant imports.%Core.Op.9ba, @Int.as.AddAssignWith.impl(constants.%int_32, constants.%ImplicitAs.facet.a05) [concrete = constants.%Int.as.AddAssignWith.impl.Op.549aa9.1]
// CHECK:STDOUT:     %Op.ref: %Int.as.AddAssignWith.impl.Op.type.758273.1 = name_ref Op, %.loc35 [concrete = constants.%Int.as.AddAssignWith.impl.Op.549aa9.1]
// CHECK:STDOUT:     %Int.as.AddAssignWith.impl.Op.bound: <bound method> = bound_method %sum.ref, %Op.ref
// CHECK:STDOUT:     %Int.as.AddAssignWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddAssignWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.a05) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.2aca84.2]
// CHECK:STDOUT:     %bound_method.loc35_9.3: <bound method> = bound_method %sum.ref, %Int.as.AddAssignWith.impl.Op.specific_fn
// CHECK:STDOUT:     %Int.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc35_9.3(%sum.ref, %i.ref)
// CHECK:STDOUT:     %Destroy.facet.loc34_19.1: %Destroy.type = facet_value constants.%Optional.bc7, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:     %.loc34_19.11: %Destroy.type = converted constants.%Optional.bc7, %Destroy.facet.loc34_19.1 [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:     %Destroy.facet.loc34_19.2: %Destroy.type = facet_value constants.%Optional.bc7, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:     %.loc34_19.12: %Destroy.type = converted constants.%Optional.bc7, %Destroy.facet.loc34_19.2 [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc34_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc34_19.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc34_19.3: %Destroy.type = facet_value constants.%Optional.bc7, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:     %.loc34_19.13: %Destroy.type = converted constants.%Optional.bc7, %Destroy.facet.loc34_19.3 [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:     %Destroy.facet.loc34_19.4: %Destroy.type = facet_value constants.%Optional.bc7, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:     %.loc34_19.14: %Destroy.type = converted constants.%Optional.bc7, %Destroy.facet.loc34_19.4 [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc34_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc34_19.2)
// CHECK:STDOUT:     %.loc34_19.15: %Destroy.type = converted constants.%as_type.a20, constants.%impl.elem1.1aa [symbolic = %impl.elem1 (constants.%impl.elem1.1aa)]
// CHECK:STDOUT:     %.loc34_19.16: %Destroy.type = converted constants.%as_type.a20, constants.%impl.elem1.1aa [symbolic = %impl.elem1 (constants.%impl.elem1.1aa)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc34_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34(%self.param: ref %Optional.bc7) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc34_19.1: ref %DefaultOptionalStorage.dd6 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc34_19.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.dd6, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.31d) [concrete = constants.%Destroy.facet.ab4]
// CHECK:STDOUT:   %.loc34_19.2: %Destroy.type = converted constants.%DefaultOptionalStorage.dd6, %Destroy.facet.loc34_19.1 [concrete = constants.%Destroy.facet.ab4]
// CHECK:STDOUT:   %Destroy.facet.loc34_19.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.dd6, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.31d) [concrete = constants.%Destroy.facet.ab4]
// CHECK:STDOUT:   %.loc34_19.3: %Destroy.type = converted constants.%DefaultOptionalStorage.dd6, %Destroy.facet.loc34_19.2 [concrete = constants.%Destroy.facet.ab4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc34_19.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestRangeFor(%m.param: ref %MutableRange, %c.param: %ConstRange) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt.loc49: %pattern_type.d94 = value_binding_pattern i [concrete = constants.%i.patt.dd2]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %m.ref: ref %MutableRange = name_ref m, %m
// CHECK:STDOUT:   %impl.elem2.loc49: %.1e3 = impl_witness_access constants.%Iterate.impl_witness.7f3, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.0a3]
// CHECK:STDOUT:   %bound_method.loc49_19.1: <bound method> = bound_method %m.ref, %impl.elem2.loc49
// CHECK:STDOUT:   %specific_fn.loc49_19.1: <specific function> = specific_function %impl.elem2.loc49, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.4f9) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.df3]
// CHECK:STDOUT:   %bound_method.loc49_19.2: <bound method> = bound_method %m.ref, %specific_fn.loc49_19.1
// CHECK:STDOUT:   %var.loc49: ref %tuple.type.b54 = var_storage invalid
// CHECK:STDOUT:   %.loc49_18.1: %MutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call.loc49: init %tuple.type.b54 to %var.loc49 = call %bound_method.loc49_19.2(%.loc49_18.1)
// CHECK:STDOUT:   assign %var.loc49, %T.as_type.as.Iterate.impl.NewCursor.call.loc49
// CHECK:STDOUT:   br !for.next.loc49
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next.loc49:
// CHECK:STDOUT:   %impl.elem3.loc49: %.7b7 = impl_witness_access constants.%Iterate.impl_witness.7f3, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.025]
// CHECK:STDOUT:   %bound_method.loc49_19.3: <bound method> = bound_method %m.ref, %impl.elem3.loc49
// CHECK:STDOUT:   %specific_fn.loc49_19.2: <specific function> = specific_function %impl.elem3.loc49, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.4f9) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn.ed9]
// CHECK:STDOUT:   %bound_method.loc49_19.4: <bound method> = bound_method %m.ref, %specific_fn.loc49_19.2
// CHECK:STDOUT:   %.loc49_19.1: ref %Optional.bc7 = temporary_storage
// CHECK:STDOUT:   %.loc49_18.2: %MutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call.loc49: init %Optional.bc7 to %.loc49_19.1 = call %bound_method.loc49_19.4(%.loc49_18.2, %var.loc49)
// CHECK:STDOUT:   %.loc49_19.2: ref %Optional.bc7 = temporary %.loc49_19.1, %T.as_type.as.Iterate.impl.Next.call.loc49
// CHECK:STDOUT:   %.loc49_19.3: %Optional.HasValue.type.c72 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.956) [concrete = constants.%Optional.HasValue.265]
// CHECK:STDOUT:   %HasValue.ref.loc49: %Optional.HasValue.type.c72 = name_ref HasValue, %.loc49_19.3 [concrete = constants.%Optional.HasValue.265]
// CHECK:STDOUT:   %Optional.HasValue.bound.loc49: <bound method> = bound_method %.loc49_19.2, %HasValue.ref.loc49
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.loc49: <specific function> = specific_function %HasValue.ref.loc49, @Optional.HasValue(constants.%OptionalStorage.facet.956) [concrete = constants.%Optional.HasValue.specific_fn.ffb]
// CHECK:STDOUT:   %bound_method.loc49_19.5: <bound method> = bound_method %.loc49_19.2, %Optional.HasValue.specific_fn.loc49
// CHECK:STDOUT:   %.loc49_19.4: %Optional.bc7 = acquire_value %.loc49_19.2
// CHECK:STDOUT:   %Optional.HasValue.call.loc49: init bool = call %bound_method.loc49_19.5(%.loc49_19.4)
// CHECK:STDOUT:   %.loc49_19.5: bool = value_of_initializer %Optional.HasValue.call.loc49
// CHECK:STDOUT:   %.loc49_19.6: bool = converted %Optional.HasValue.call.loc49, %.loc49_19.5
// CHECK:STDOUT:   if %.loc49_19.6 br !for.body.loc49 else br !for.done.loc49
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body.loc49:
// CHECK:STDOUT:   %.loc49_19.7: %Optional.Get.type.f80 = specific_constant imports.%Core.import_ref.6c47c, @Optional(constants.%OptionalStorage.facet.956) [concrete = constants.%Optional.Get.e68]
// CHECK:STDOUT:   %Get.ref.loc49: %Optional.Get.type.f80 = name_ref Get, %.loc49_19.7 [concrete = constants.%Optional.Get.e68]
// CHECK:STDOUT:   %Optional.Get.bound.loc49: <bound method> = bound_method %.loc49_19.2, %Get.ref.loc49
// CHECK:STDOUT:   %Optional.Get.specific_fn.loc49: <specific function> = specific_function %Get.ref.loc49, @Optional.Get(constants.%OptionalStorage.facet.956) [concrete = constants.%Optional.Get.specific_fn.9a5]
// CHECK:STDOUT:   %bound_method.loc49_19.6: <bound method> = bound_method %.loc49_19.2, %Optional.Get.specific_fn.loc49
// CHECK:STDOUT:   %.loc49_19.8: %Optional.bc7 = acquire_value %.loc49_19.2
// CHECK:STDOUT:   %Optional.Get.call.loc49: init %i32 = call %bound_method.loc49_19.6(%.loc49_19.8)
// CHECK:STDOUT:   %.loc49_19.9: %i32 = value_of_initializer %Optional.Get.call.loc49
// CHECK:STDOUT:   %.loc49_19.10: %i32 = converted %Optional.Get.call.loc49, %.loc49_19.9
// CHECK:STDOUT:   %i32.loc49: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i.loc49: %i32 = wrapper_binding i, %.loc49_19.10
// CHECK:STDOUT:   %sum.ref.loc50: ref %i32 = name_ref sum, %sum
// CHECK:STDOUT:   %i.ref.loc50: %i32 = name_ref i, %i.loc49
// CHECK:STDOUT:   %impl.elem0.loc50: %.41d = impl_witness_access constants.%AddAssignWith.impl_witness.1e3, element0 [concrete = constants.%Int.as.AddAssignWith.impl.Op.549aa9.2]
// CHECK:STDOUT:   %bound_method.loc50_9.1: <bound method> = bound_method %sum.ref.loc50, %impl.elem0.loc50
// CHECK:STDOUT:   %specific_fn.loc50: <specific function> = specific_function %impl.elem0.loc50, @Int.as.AddAssignWith.impl.Op.1(constants.%int_32, constants.%ImplicitAs.facet.a05) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.2aca84.1]
// CHECK:STDOUT:   %bound_method.loc50_9.2: <bound method> = bound_method %sum.ref.loc50, %specific_fn.loc50
// CHECK:STDOUT:   %.loc50: %Int.as.AddAssignWith.impl.Op.type.758273.1 = specific_constant imports.%Core.Op.9ba, @Int.as.AddAssignWith.impl(constants.%int_32, constants.%ImplicitAs.facet.a05) [concrete = constants.%Int.as.AddAssignWith.impl.Op.549aa9.1]
// CHECK:STDOUT:   %Op.ref.loc50: %Int.as.AddAssignWith.impl.Op.type.758273.1 = name_ref Op, %.loc50 [concrete = constants.%Int.as.AddAssignWith.impl.Op.549aa9.1]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.bound.loc50: <bound method> = bound_method %sum.ref.loc50, %Op.ref.loc50
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.loc50: <specific function> = specific_function %Op.ref.loc50, @Int.as.AddAssignWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.a05) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.2aca84.2]
// CHECK:STDOUT:   %bound_method.loc50_9.3: <bound method> = bound_method %sum.ref.loc50, %Int.as.AddAssignWith.impl.Op.specific_fn.loc50
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.call.loc50: init %empty_tuple.type = call %bound_method.loc50_9.3(%sum.ref.loc50, %i.ref.loc50)
// CHECK:STDOUT:   %Destroy.facet.loc49_19.1: %Destroy.type = facet_value constants.%Optional.bc7, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   %.loc49_19.11: %Destroy.type = converted constants.%Optional.bc7, %Destroy.facet.loc49_19.1 [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   %Destroy.facet.loc49_19.2: %Destroy.type = facet_value constants.%Optional.bc7, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   %.loc49_19.12: %Destroy.type = converted constants.%Optional.bc7, %Destroy.facet.loc49_19.2 [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc49_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc49_19.2)
// CHECK:STDOUT:   br !for.next.loc49
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done.loc49:
// CHECK:STDOUT:   %Destroy.facet.loc49_19.3: %Destroy.type = facet_value constants.%Optional.bc7, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   %.loc49_19.13: %Destroy.type = converted constants.%Optional.bc7, %Destroy.facet.loc49_19.3 [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   %Destroy.facet.loc49_19.4: %Destroy.type = facet_value constants.%Optional.bc7, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   %.loc49_19.14: %Destroy.type = converted constants.%Optional.bc7, %Destroy.facet.loc49_19.4 [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc49_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc49_19.2)
// CHECK:STDOUT:   %Destroy.facet.loc49_19.5: %Destroy.type = facet_value constants.%tuple.type.b54, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.9f7) [concrete = constants.%Destroy.facet.633]
// CHECK:STDOUT:   %.loc49_19.15: %Destroy.type = converted constants.%tuple.type.b54, %Destroy.facet.loc49_19.5 [concrete = constants.%Destroy.facet.633]
// CHECK:STDOUT:   %Destroy.facet.loc49_19.6: %Destroy.type = facet_value constants.%tuple.type.b54, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.9f7) [concrete = constants.%Destroy.facet.633]
// CHECK:STDOUT:   %.loc49_19.16: %Destroy.type = converted constants.%tuple.type.b54, %Destroy.facet.loc49_19.6 [concrete = constants.%Destroy.facet.633]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc49_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var.loc49)
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt.loc55: %pattern_type.d94 = value_binding_pattern i [concrete = constants.%i.patt.dd2]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c.ref: %ConstRange = name_ref c, %c
// CHECK:STDOUT:   %impl.elem2.loc55: %.84b = impl_witness_access constants.%Iterate.impl_witness.5be, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.5d1]
// CHECK:STDOUT:   %bound_method.loc55_19.1: <bound method> = bound_method %c.ref, %impl.elem2.loc55
// CHECK:STDOUT:   %specific_fn.loc55_19.1: <specific function> = specific_function %impl.elem2.loc55, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.707) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.318]
// CHECK:STDOUT:   %bound_method.loc55_19.2: <bound method> = bound_method %c.ref, %specific_fn.loc55_19.1
// CHECK:STDOUT:   %var.loc55: ref %tuple.type.4be = var_storage invalid
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call.loc55: init %tuple.type.4be to %var.loc55 = call %bound_method.loc55_19.2(%c.ref)
// CHECK:STDOUT:   assign %var.loc55, %T.as_type.as.Iterate.impl.NewCursor.call.loc55
// CHECK:STDOUT:   br !for.next.loc55
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next.loc55:
// CHECK:STDOUT:   %impl.elem3.loc55: %.ed3 = impl_witness_access constants.%Iterate.impl_witness.5be, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.039]
// CHECK:STDOUT:   %bound_method.loc55_19.3: <bound method> = bound_method %c.ref, %impl.elem3.loc55
// CHECK:STDOUT:   %specific_fn.loc55_19.2: <specific function> = specific_function %impl.elem3.loc55, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.707) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn.61d]
// CHECK:STDOUT:   %bound_method.loc55_19.4: <bound method> = bound_method %c.ref, %specific_fn.loc55_19.2
// CHECK:STDOUT:   %.loc55_19.1: ref %Optional.bc7 = temporary_storage
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call.loc55: init %Optional.bc7 to %.loc55_19.1 = call %bound_method.loc55_19.4(%c.ref, %var.loc55)
// CHECK:STDOUT:   %.loc55_19.2: ref %Optional.bc7 = temporary %.loc55_19.1, %T.as_type.as.Iterate.impl.Next.call.loc55
// CHECK:STDOUT:   %.loc55_19.3: %Optional.HasValue.type.c72 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.956) [concrete = constants.%Optional.HasValue.265]
// CHECK:STDOUT:   %HasValue.ref.loc55: %Optional.HasValue.type.c72 = name_ref HasValue, %.loc55_19.3 [concrete = constants.%Optional.HasValue.265]
// CHECK:STDOUT:   %Optional.HasValue.bound.loc55: <bound method> = bound_method %.loc55_19.2, %HasValue.ref.loc55
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.loc55: <specific function> = specific_function %HasValue.ref.loc55, @Optional.HasValue(constants.%OptionalStorage.facet.956) [concrete = constants.%Optional.HasValue.specific_fn.ffb]
// CHECK:STDOUT:   %bound_method.loc55_19.5: <bound method> = bound_method %.loc55_19.2, %Optional.HasValue.specific_fn.loc55
// CHECK:STDOUT:   %.loc55_19.4: %Optional.bc7 = acquire_value %.loc55_19.2
// CHECK:STDOUT:   %Optional.HasValue.call.loc55: init bool = call %bound_method.loc55_19.5(%.loc55_19.4)
// CHECK:STDOUT:   %.loc55_19.5: bool = value_of_initializer %Optional.HasValue.call.loc55
// CHECK:STDOUT:   %.loc55_19.6: bool = converted %Optional.HasValue.call.loc55, %.loc55_19.5
// CHECK:STDOUT:   if %.loc55_19.6 br !for.body.loc55 else br !for.done.loc55
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body.loc55:
// CHECK:STDOUT:   %.loc55_19.7: %Optional.Get.type.f80 = specific_constant imports.%Core.import_ref.6c47c, @Optional(constants.%OptionalStorage.facet.956) [concrete = constants.%Optional.Get.e68]
// CHECK:STDOUT:   %Get.ref.loc55: %Optional.Get.type.f80 = name_ref Get, %.loc55_19.7 [concrete = constants.%Optional.Get.e68]
// CHECK:STDOUT:   %Optional.Get.bound.loc55: <bound method> = bound_method %.loc55_19.2, %Get.ref.loc55
// CHECK:STDOUT:   %Optional.Get.specific_fn.loc55: <specific function> = specific_function %Get.ref.loc55, @Optional.Get(constants.%OptionalStorage.facet.956) [concrete = constants.%Optional.Get.specific_fn.9a5]
// CHECK:STDOUT:   %bound_method.loc55_19.6: <bound method> = bound_method %.loc55_19.2, %Optional.Get.specific_fn.loc55
// CHECK:STDOUT:   %.loc55_19.8: %Optional.bc7 = acquire_value %.loc55_19.2
// CHECK:STDOUT:   %Optional.Get.call.loc55: init %i32 = call %bound_method.loc55_19.6(%.loc55_19.8)
// CHECK:STDOUT:   %.loc55_19.9: %i32 = value_of_initializer %Optional.Get.call.loc55
// CHECK:STDOUT:   %.loc55_19.10: %i32 = converted %Optional.Get.call.loc55, %.loc55_19.9
// CHECK:STDOUT:   %i32.loc55: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i.loc55: %i32 = wrapper_binding i, %.loc55_19.10
// CHECK:STDOUT:   %sum.ref.loc56: ref %i32 = name_ref sum, %sum
// CHECK:STDOUT:   %i.ref.loc56: %i32 = name_ref i, %i.loc55
// CHECK:STDOUT:   %impl.elem0.loc56: %.41d = impl_witness_access constants.%AddAssignWith.impl_witness.1e3, element0 [concrete = constants.%Int.as.AddAssignWith.impl.Op.549aa9.2]
// CHECK:STDOUT:   %bound_method.loc56_9.1: <bound method> = bound_method %sum.ref.loc56, %impl.elem0.loc56
// CHECK:STDOUT:   %specific_fn.loc56: <specific function> = specific_function %impl.elem0.loc56, @Int.as.AddAssignWith.impl.Op.1(constants.%int_32, constants.%ImplicitAs.facet.a05) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.2aca84.1]
// CHECK:STDOUT:   %bound_method.loc56_9.2: <bound method> = bound_method %sum.ref.loc56, %specific_fn.loc56
// CHECK:STDOUT:   %.loc56: %Int.as.AddAssignWith.impl.Op.type.758273.1 = specific_constant imports.%Core.Op.9ba, @Int.as.AddAssignWith.impl(constants.%int_32, constants.%ImplicitAs.facet.a05) [concrete = constants.%Int.as.AddAssignWith.impl.Op.549aa9.1]
// CHECK:STDOUT:   %Op.ref.loc56: %Int.as.AddAssignWith.impl.Op.type.758273.1 = name_ref Op, %.loc56 [concrete = constants.%Int.as.AddAssignWith.impl.Op.549aa9.1]
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.bound.loc56: <bound method> = bound_method %sum.ref.loc56, %Op.ref.loc56
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.specific_fn.loc56: <specific function> = specific_function %Op.ref.loc56, @Int.as.AddAssignWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.a05) [concrete = constants.%Int.as.AddAssignWith.impl.Op.specific_fn.2aca84.2]
// CHECK:STDOUT:   %bound_method.loc56_9.3: <bound method> = bound_method %sum.ref.loc56, %Int.as.AddAssignWith.impl.Op.specific_fn.loc56
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.call.loc56: init %empty_tuple.type = call %bound_method.loc56_9.3(%sum.ref.loc56, %i.ref.loc56)
// CHECK:STDOUT:   %Destroy.facet.loc55_19.1: %Destroy.type = facet_value constants.%Optional.bc7, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   %.loc55_19.11: %Destroy.type = converted constants.%Optional.bc7, %Destroy.facet.loc55_19.1 [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   %Destroy.facet.loc55_19.2: %Destroy.type = facet_value constants.%Optional.bc7, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   %.loc55_19.12: %Destroy.type = converted constants.%Optional.bc7, %Destroy.facet.loc55_19.2 [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc55_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%.loc55_19.2)
// CHECK:STDOUT:   br !for.next.loc55
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done.loc55:
// CHECK:STDOUT:   %Destroy.facet.loc55_19.3: %Destroy.type = facet_value constants.%Optional.bc7, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   %.loc55_19.13: %Destroy.type = converted constants.%Optional.bc7, %Destroy.facet.loc55_19.3 [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   %Destroy.facet.loc55_19.4: %Destroy.type = facet_value constants.%Optional.bc7, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   %.loc55_19.14: %Destroy.type = converted constants.%Optional.bc7, %Destroy.facet.loc55_19.4 [concrete = constants.%Destroy.facet.4ff]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc55_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc55_19.2)
// CHECK:STDOUT:   %Destroy.facet.loc55_19.5: %Destroy.type = facet_value constants.%tuple.type.4be, (constants.%custom_witness.d60edf.11, constants.%DestroyImpl.impl_witness.f53) [concrete = constants.%Destroy.facet.25a]
// CHECK:STDOUT:   %.loc55_19.15: %Destroy.type = converted constants.%tuple.type.4be, %Destroy.facet.loc55_19.5 [concrete = constants.%Destroy.facet.25a]
// CHECK:STDOUT:   %Destroy.facet.loc55_19.6: %Destroy.type = facet_value constants.%tuple.type.4be, (constants.%custom_witness.d60edf.11, constants.%DestroyImpl.impl_witness.f53) [concrete = constants.%Destroy.facet.25a]
// CHECK:STDOUT:   %.loc55_19.16: %Destroy.type = converted constants.%tuple.type.4be, %Destroy.facet.loc55_19.6 [concrete = constants.%Destroy.facet.25a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc55_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%var.loc55)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc30_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc30_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc30_61.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.617
// CHECK:STDOUT:   %r.param_patt.loc30_59.2 => constants.%r.param_patt.527
// CHECK:STDOUT:   %r.patt.loc30_59.2 => constants.%r.patt.6a9
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.e21) {
// CHECK:STDOUT:   %R.patt.loc30_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc30_17.1 => constants.%facet_value.e21
// CHECK:STDOUT:   %R.as_type.loc30_61.1 => constants.%MutableRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e63
// CHECK:STDOUT:   %r.param_patt.loc30_59.2 => constants.%r.param_patt.c79
// CHECK:STDOUT:   %r.patt.loc30_59.2 => constants.%r.patt.94f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc30 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.7f3
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.688
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.0ac
// CHECK:STDOUT:   %.loc34_19.17 => constants.%.1e3
// CHECK:STDOUT:   %impl.elem2.loc34_19.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.0a3
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.df3
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.633
// CHECK:STDOUT:   %as_type => constants.%tuple.type.b54
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.26d
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.70c
// CHECK:STDOUT:   %.loc34_19.18 => constants.%.7b7
// CHECK:STDOUT:   %impl.elem3.loc34_19.2 => constants.%T.as_type.as.Iterate.impl.Next.025
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn.ed9
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.776
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.2d9) {
// CHECK:STDOUT:   %R.patt.loc30_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc30_17.1 => constants.%facet_value.2d9
// CHECK:STDOUT:   %R.as_type.loc30_61.1 => constants.%ConstRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.0ba
// CHECK:STDOUT:   %r.param_patt.loc30_59.2 => constants.%r.param_patt.83e
// CHECK:STDOUT:   %r.patt.loc30_59.2 => constants.%r.patt.c21
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc30 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.5be
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.234
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.bed
// CHECK:STDOUT:   %.loc34_19.17 => constants.%.84b
// CHECK:STDOUT:   %impl.elem2.loc34_19.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.5d1
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.318
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.25a
// CHECK:STDOUT:   %as_type => constants.%tuple.type.4be
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.933
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.8b9
// CHECK:STDOUT:   %.loc34_19.18 => constants.%.ed3
// CHECK:STDOUT:   %impl.elem3.loc34_19.2 => constants.%T.as_type.as.Iterate.impl.Next.039
// CHECK:STDOUT:   %specific_impl_fn.loc34_19.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn.61d
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.803
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- methods_return_different_types.carbon = $methods_return_different_types
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.7f6: type = fn_type @Optional.Get, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.Get.d28: %Optional.Get.type.7f6 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.4b0: type = fn_type @Optional.HasValue, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.05f: %Optional.HasValue.type.4b0 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.6f0: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.74f: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.188: %T.as_type.as.OptionalStorage.impl.Get.type.74f = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.8aa: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.8ed: %T.as_type.as.OptionalStorage.impl.Has.type.8aa = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.695: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.39d: %T.as_type.as.OptionalStorage.impl.Some.type.695 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.38d: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.f46: %T.as_type.as.OptionalStorage.impl.None.type.38d = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.c3c: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.103: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.020: %Destroy.type = facet_value %DefaultOptionalStorage.6f0, (%SubobjectDestroy.lookup_impl_witness.c3c, %DestroyImpl.lookup_impl_witness.103) [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange.type: type = facet_type <@CppRange> [concrete]
// CHECK:STDOUT:   %.Self.ef5: %CppRange.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.28b: <witness> = lookup_impl_witness %.Self.ef5, @CppRangeForIterate [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.3c7: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.28b, element0 [symbolic_self]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.1aa: <witness> = lookup_impl_witness %impl.elem0.3c7, @CppUnsafeDeref [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.13e: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.1aa, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange_where.type.4d3: type = facet_type <@CppRange where %impl.elem0.13e impls @Copy> [concrete]
// CHECK:STDOUT:   %T.896: %CppRange_where.type.4d3 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.a7d: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.896) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.02f: %T.as_type.as.Iterate.impl.Next.type.a7d = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.e96: <witness> = lookup_impl_witness %T.896, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.7c1: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.e96, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.8d9: <witness> = lookup_impl_witness %impl.elem0.7c1, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.8fd: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.8d9, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.c0f: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.896) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.396: %T.as_type.as.Iterate.impl.NewCursor.type.c0f = struct_value () [symbolic]
// CHECK:STDOUT:   %impl.elem1.88a: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.e96, element1 [symbolic]
// CHECK:STDOUT:   %tuple.type.ac9: type = tuple_type (%impl.elem0.7c1, %impl.elem1.88a) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.217: <witness> = lookup_impl_witness %tuple.type.ac9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.b2e: <witness> = lookup_impl_witness %tuple.type.ac9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.59a: %Destroy.type = facet_value %tuple.type.ac9, (%SubobjectDestroy.lookup_impl_witness.217, %DestroyImpl.lookup_impl_witness.b2e) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.5cd: <witness> = lookup_impl_witness %impl.elem0.8fd, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.f40: <witness> = lookup_impl_witness %impl.elem0.8fd, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.467: <witness> = lookup_impl_witness %impl.elem0.8fd, @Copy [symbolic]
// CHECK:STDOUT:   %facet_value.692: %facet_type.130 = facet_value %impl.elem0.8fd, (%SubobjectDestroy.lookup_impl_witness.5cd, %DestroyImpl.lookup_impl_witness.f40, %Copy.lookup_impl_witness.467) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %DiffValueType: type = class_type @DiffValueType [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %pattern_type.149: type = pattern_type %DiffValueType [concrete]
// CHECK:STDOUT:   %DiffValueType.Op.type.6b3357.1: type = fn_type @DiffValueType.Op.1 [concrete]
// CHECK:STDOUT:   %DiffValueType.Op.c06794.1: %DiffValueType.Op.type.6b3357.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5df: <witness> = custom_witness (%DiffValueType.Op.c06794.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.09e: %SubobjectDestroy.type = facet_value %DiffValueType, (%custom_witness.5df) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.dbf: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.09e) [concrete]
// CHECK:STDOUT:   %const.879: type = const_type %DiffValueType [concrete]
// CHECK:STDOUT:   %ptr.816: type = ptr_type %const.879 [concrete]
// CHECK:STDOUT:   %ptr.cd0: type = ptr_type %DiffValueType [concrete]
// CHECK:STDOUT:   %DiffValueType.Op.type.6b3357.2: type = fn_type @DiffValueType.Op.2 [concrete]
// CHECK:STDOUT:   %DiffValueType.Op.c06794.2: %DiffValueType.Op.type.6b3357.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.3a1: <witness> = custom_witness (%DiffValueType.Op.c06794.2), @Copy [concrete]
// CHECK:STDOUT:   %facet_value.1df: %facet_type.130 = facet_value %DiffValueType, (%custom_witness.5df, %DestroyImpl.impl_witness.dbf, %custom_witness.3a1) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.093: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.1df> [concrete]
// CHECK:STDOUT:   %pattern_type.fa4: type = pattern_type %Iterate_where.type.093 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.fa4 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.093 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.666f: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.patt.aef: %pattern_type.666f = ref_binding_pattern r [symbolic]
// CHECK:STDOUT:   %r.param_patt.b48: %pattern_type.666f = var_param_pattern %r.patt.aef [symbolic]
// CHECK:STDOUT:   %i.patt.ec6: %pattern_type.149 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.b59: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.efc: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.b59) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.608: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.efc) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.1a3: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.efc) [symbolic]
// CHECK:STDOUT:   %.f2c: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.608, %Iterate.facet.efc [symbolic]
// CHECK:STDOUT:   %impl.elem2.d92: %.f2c = impl_witness_access %Iterate.lookup_impl_witness.b59, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.e1e: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.b59, element1 [symbolic]
// CHECK:STDOUT:   %as_type.bd1: type = facet_access_type %impl.elem1.e1e [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.214: <specific function> = specific_impl_function %impl.elem2.d92, @Iterate.WithSelf.NewCursor(%Iterate.facet.efc) [symbolic]
// CHECK:STDOUT:   %.9ed: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.1a3, %Iterate.facet.efc [symbolic]
// CHECK:STDOUT:   %impl.elem3.522: %.9ed = impl_witness_access %Iterate.lookup_impl_witness.b59, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.0f5: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.1df) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6c1: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.533, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.1df) [concrete]
// CHECK:STDOUT:   %Destroy.facet.0f2: %Destroy.type = facet_value %DiffValueType, (%custom_witness.5df, %DestroyImpl.impl_witness.dbf) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.fa4: %Destroy.type = facet_value %DefaultOptionalStorage.0f5, (%custom_witness.d60edf.7, %DestroyImpl.impl_witness.6c1) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.0e7: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.1df) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.4dc: %OptionalStorage.type = facet_value %DiffValueType, (%OptionalStorage.impl_witness.0e7) [concrete]
// CHECK:STDOUT:   %Optional.11d: type = class_type @Optional, @Optional(%OptionalStorage.facet.4dc) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.625: <specific function> = specific_impl_function %impl.elem3.522, @Iterate.WithSelf.Next(%Iterate.facet.efc) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.294: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.4dc) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.f68: %Optional.HasValue.type.294 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.e21: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.4dc) [concrete]
// CHECK:STDOUT:   %Optional.Get.bc2: %Optional.Get.type.e21 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.e7f: <specific function> = specific_function %Optional.HasValue.f68, @Optional.HasValue(%OptionalStorage.facet.4dc) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.ccb: <specific function> = specific_function %Optional.Get.bc2, @Optional.Get(%OptionalStorage.facet.4dc) [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.type: type = fn_type @operator_PlusEqual__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk: %operator_PlusEqual__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc44 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.63b: %SubobjectDestroy.type = facet_value %Optional.11d, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.743: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.63b) [concrete]
// CHECK:STDOUT:   %Destroy.facet.347: %Destroy.type = facet_value %Optional.11d, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.743) [concrete]
// CHECK:STDOUT:   %DiffMutableRange: type = class_type @DiffMutableRange [concrete]
// CHECK:STDOUT:   %pattern_type.611: type = pattern_type %DiffMutableRange [concrete]
// CHECK:STDOUT:   %DiffConstRange: type = class_type @DiffConstRange [concrete]
// CHECK:STDOUT:   %pattern_type.7dd: type = pattern_type %DiffConstRange [concrete]
// CHECK:STDOUT:   %Iterator.8c4: type = class_type @Iterator.1 [concrete]
// CHECK:STDOUT:   %Sentinel.10f: type = class_type @Sentinel.1 [concrete]
// CHECK:STDOUT:   %DiffMutableRange.Begin.type: type = fn_type @DiffMutableRange.Begin [concrete]
// CHECK:STDOUT:   %DiffMutableRange.Begin: %DiffMutableRange.Begin.type = struct_value () [concrete]
// CHECK:STDOUT:   %DiffMutableRange.End.type: type = fn_type @DiffMutableRange.End [concrete]
// CHECK:STDOUT:   %DiffMutableRange.End: %DiffMutableRange.End.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.17c: <witness> = custom_witness (%Iterator.8c4, %Sentinel.10f, %DiffMutableRange.Begin, %DiffMutableRange.End), @CppRangeForIterate [concrete]
// CHECK:STDOUT:   %Sentinel.Op.type.44c: type = fn_type @Sentinel.Op.1 [concrete]
// CHECK:STDOUT:   %Sentinel.Op.e7b: %Sentinel.Op.type.44c = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.a00: <witness> = custom_witness (%Sentinel.Op.e7b), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.2c5: %SubobjectDestroy.type = facet_value %Sentinel.10f, (%custom_witness.a00) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.389: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.2c5) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.52fc60.1: type = fn_type @Iterator.Op.1 [concrete]
// CHECK:STDOUT:   %Iterator.Op.8264f7.1: %Iterator.Op.type.52fc60.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.ef9: <witness> = custom_witness (%DiffValueType, %Iterator.Op.8264f7.1), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.52fc60.2: type = fn_type @Iterator.Op.2 [concrete]
// CHECK:STDOUT:   %Iterator.Op.8264f7.2: %Iterator.Op.type.52fc60.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.3e8: <witness> = custom_witness (%Iterator.Op.8264f7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.8f8: %SubobjectDestroy.type = facet_value %Iterator.8c4, (%custom_witness.3e8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.758: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.8f8) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.52fc60.3: type = fn_type @Iterator.Op.3 [concrete]
// CHECK:STDOUT:   %Iterator.Op.8264f7.3: %Iterator.Op.type.52fc60.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5d8: <witness> = custom_witness (%Iterator.Op.8264f7.3), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type.ca8475.1: type = fn_type @Equal.1 [concrete]
// CHECK:STDOUT:   %Equal.285b15.1: %Equal.type.ca8475.1 = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type.53d9ee.1: type = fn_type @NotEqual.1 [concrete]
// CHECK:STDOUT:   %NotEqual.119263.1: %NotEqual.type.53d9ee.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d609: <witness> = custom_witness (%Equal.285b15.1, %NotEqual.119263.1), @EqWith, @EqWith(%Sentinel.10f) [concrete]
// CHECK:STDOUT:   %facet_value.5fa: %CppRange_where.type.4d3 = facet_value %DiffMutableRange, (%custom_witness.a00, %DestroyImpl.impl_witness.389, %custom_witness.5df, %DestroyImpl.impl_witness.dbf, %custom_witness.3a1, %custom_witness.3e8, %DestroyImpl.impl_witness.758, %custom_witness.ef9, %custom_witness.5d8, %custom_witness.d609, %custom_witness.17c) [concrete]
// CHECK:STDOUT:   %tuple.type.ae9: type = tuple_type (%Iterator.8c4, %Sentinel.10f) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.935: %SubobjectDestroy.type = facet_value %tuple.type.ae9, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.9f4: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.935) [concrete]
// CHECK:STDOUT:   %Destroy.facet.deb: %Destroy.type = facet_value %tuple.type.ae9, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.9f4) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.3b6: <witness> = impl_witness imports.%Iterate.impl_witness_table.e41, @T.as_type.as.Iterate.impl(%facet_value.5fa) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.b889: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.5fa) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.acc: %T.as_type.as.Iterate.impl.NewCursor.type.b889 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.a59: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.5fa) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.0d6: %T.as_type.as.Iterate.impl.Next.type.a59 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.6f1: %Iterate_where.type.093 = facet_value %DiffMutableRange, (%Iterate.impl_witness.3b6) [concrete]
// CHECK:STDOUT:   %r.patt.5fe: %pattern_type.611 = ref_binding_pattern r [concrete]
// CHECK:STDOUT:   %r.param_patt.a4b: %pattern_type.611 = var_param_pattern %r.patt.5fe [concrete]
// CHECK:STDOUT:   %Iterator.7ad: type = class_type @Iterator.2 [concrete]
// CHECK:STDOUT:   %Sentinel.f0f: type = class_type @Sentinel.2 [concrete]
// CHECK:STDOUT:   %DiffConstRange.Begin.type: type = fn_type @DiffConstRange.Begin [concrete]
// CHECK:STDOUT:   %DiffConstRange.Begin: %DiffConstRange.Begin.type = struct_value () [concrete]
// CHECK:STDOUT:   %DiffConstRange.End.type: type = fn_type @DiffConstRange.End [concrete]
// CHECK:STDOUT:   %DiffConstRange.End: %DiffConstRange.End.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.c1b: <witness> = custom_witness (%Iterator.7ad, %Sentinel.f0f, %DiffConstRange.Begin, %DiffConstRange.End), @CppRangeForIterate [concrete]
// CHECK:STDOUT:   %Sentinel.Op.type.54e: type = fn_type @Sentinel.Op.2 [concrete]
// CHECK:STDOUT:   %Sentinel.Op.a37: %Sentinel.Op.type.54e = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.30c: <witness> = custom_witness (%Sentinel.Op.a37), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6f9: %SubobjectDestroy.type = facet_value %Sentinel.f0f, (%custom_witness.30c) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f8b: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6f9) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.b35306.1: type = fn_type @Iterator.Op.4 [concrete]
// CHECK:STDOUT:   %Iterator.Op.97003a.1: %Iterator.Op.type.b35306.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bb2: <witness> = custom_witness (%DiffValueType, %Iterator.Op.97003a.1), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.b35306.2: type = fn_type @Iterator.Op.5 [concrete]
// CHECK:STDOUT:   %Iterator.Op.97003a.2: %Iterator.Op.type.b35306.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.ff8: <witness> = custom_witness (%Iterator.Op.97003a.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.ad2: %SubobjectDestroy.type = facet_value %Iterator.7ad, (%custom_witness.ff8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.477: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.ad2) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.b35306.3: type = fn_type @Iterator.Op.6 [concrete]
// CHECK:STDOUT:   %Iterator.Op.97003a.3: %Iterator.Op.type.b35306.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.0ca: <witness> = custom_witness (%Iterator.Op.97003a.3), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type.ca8475.2: type = fn_type @Equal.2 [concrete]
// CHECK:STDOUT:   %Equal.285b15.2: %Equal.type.ca8475.2 = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type.53d9ee.2: type = fn_type @NotEqual.2 [concrete]
// CHECK:STDOUT:   %NotEqual.119263.2: %NotEqual.type.53d9ee.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5a2: <witness> = custom_witness (%Equal.285b15.2, %NotEqual.119263.2), @EqWith, @EqWith(%Sentinel.f0f) [concrete]
// CHECK:STDOUT:   %facet_value.4f1: %CppRange_where.type.4d3 = facet_value %DiffConstRange, (%custom_witness.30c, %DestroyImpl.impl_witness.f8b, %custom_witness.5df, %DestroyImpl.impl_witness.dbf, %custom_witness.3a1, %custom_witness.ff8, %DestroyImpl.impl_witness.477, %custom_witness.bb2, %custom_witness.0ca, %custom_witness.5a2, %custom_witness.c1b) [concrete]
// CHECK:STDOUT:   %tuple.type.198: type = tuple_type (%Iterator.7ad, %Sentinel.f0f) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.10: type = fn_type @SubobjectDestroy.WithSelf.Op.10 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.10: %SubobjectDestroy.WithSelf.Op.type.2cb159.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.c8f: %SubobjectDestroy.type = facet_value %tuple.type.198, (%custom_witness.d60edf.10) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.066: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.c8f) [concrete]
// CHECK:STDOUT:   %Destroy.facet.afb: %Destroy.type = facet_value %tuple.type.198, (%custom_witness.d60edf.10, %DestroyImpl.impl_witness.066) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.180: <witness> = impl_witness imports.%Iterate.impl_witness_table.e41, @T.as_type.as.Iterate.impl(%facet_value.4f1) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.b88d: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.4f1) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.7c7: %T.as_type.as.Iterate.impl.NewCursor.type.b88d = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.1f4: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.4f1) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.f84: %T.as_type.as.Iterate.impl.Next.type.1f4 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.e2a: %Iterate_where.type.093 = facet_value %DiffConstRange, (%Iterate.impl_witness.180) [concrete]
// CHECK:STDOUT:   %r.patt.9c0: %pattern_type.7dd = ref_binding_pattern r [concrete]
// CHECK:STDOUT:   %r.param_patt.992: %pattern_type.7dd = var_param_pattern %r.patt.9c0 [concrete]
// CHECK:STDOUT:   %Iterate.facet.76d: %Iterate.type = facet_value %DiffMutableRange, (%Iterate.impl_witness.3b6) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.c02: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.76d) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.e80: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.76d) [concrete]
// CHECK:STDOUT:   %.49e: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.c02, %Iterate.facet.76d [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn.780: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.acc, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.5fa) [concrete]
// CHECK:STDOUT:   %.811: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.e80, %Iterate.facet.76d [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn.ab3: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.0d6, @T.as_type.as.Iterate.impl.Next(%facet_value.5fa) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.9a9: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.deb) [concrete]
// CHECK:STDOUT:   %Iterate.facet.283: %Iterate.type = facet_value %DiffConstRange, (%Iterate.impl_witness.180) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.d8b: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.283) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.a45: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.283) [concrete]
// CHECK:STDOUT:   %.4b9: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.d8b, %Iterate.facet.283 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn.624: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.7c7, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.4f1) [concrete]
// CHECK:STDOUT:   %.a90: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.a45, %Iterate.facet.283 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn.d88: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.f84, @T.as_type.as.Iterate.impl.Next(%facet_value.4f1) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.f7f: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.afb) [concrete]
// CHECK:STDOUT:   %complete_type.34d: <witness> = complete_type_witness %tuple.type.ae9 [concrete]
// CHECK:STDOUT:   %complete_type.6be: <witness> = complete_type_witness %tuple.type.198 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .DiffValueType = %DiffValueType.decl
// CHECK:STDOUT:     .DiffMutableRange = %DiffMutableRange.decl
// CHECK:STDOUT:     .DiffConstRange = %DiffConstRange.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.d9a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.020)]
// CHECK:STDOUT:   %Core.import_ref.2e6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.38d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.f46)]
// CHECK:STDOUT:   %Core.import_ref.8049: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.695) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.39d)]
// CHECK:STDOUT:   %Core.import_ref.f49: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.8aa) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.8ed)]
// CHECK:STDOUT:   %Core.import_ref.c8c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.74f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.188)]
// CHECK:STDOUT:   %Core.import_ref.1cf = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.f67 = impl_witness_table (%Core.import_ref.d9a, %Core.import_ref.2e6, %Core.import_ref.8049, %Core.import_ref.f49, %Core.import_ref.c8c, %Core.import_ref.1cf), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.191: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.4b0) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.05f)]
// CHECK:STDOUT:   %Core.import_ref.6c47: @Optional.%Optional.Get.type (%Optional.Get.type.7f6) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.d28)]
// CHECK:STDOUT:   %Core.import_ref.28a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.28a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.409: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.692)]
// CHECK:STDOUT:   %Core.import_ref.edb: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.59a)]
// CHECK:STDOUT:   %Core.import_ref.e2f: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.c0f) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.396)]
// CHECK:STDOUT:   %Core.import_ref.caf: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.a7d) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.02f)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.e41 = impl_witness_table (%Core.import_ref.409, %Core.import_ref.edb, %Core.import_ref.e2f, %Core.import_ref.caf), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %DiffValueType.decl: type = class_decl @DiffValueType [concrete = constants.%DiffValueType] {} {}
// CHECK:STDOUT:   %Core.import_ref.cb3: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.533 = impl_witness_table (%Core.import_ref.cb3), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.decl: %operator_PlusEqual__carbon_thunk.type = fn_decl @operator_PlusEqual__carbon_thunk [concrete = constants.%operator_PlusEqual__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %DiffMutableRange.decl: type = class_decl @DiffMutableRange [concrete = constants.%DiffMutableRange] {} {}
// CHECK:STDOUT:   %DiffConstRange.decl: type = class_decl @DiffConstRange [concrete = constants.%DiffConstRange] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc40_17.2: %Iterate_where.type.093) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc40_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.b59)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc40_79.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.efc)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.608)]
// CHECK:STDOUT:   %.loc44_33.20: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc44_33.20 (constants.%.f2c)]
// CHECK:STDOUT:   %impl.elem2.loc44_33.2: @TestIterate.%.loc44_33.20 (%.f2c) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc44_33.2 (constants.%impl.elem2.d92)]
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.3: <specific function> = specific_impl_function %impl.elem2.loc44_33.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc44_33.3 (constants.%specific_impl_fn.214)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.1a3)]
// CHECK:STDOUT:   %.loc44_33.21: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc44_33.21 (constants.%.9ed)]
// CHECK:STDOUT:   %impl.elem3.loc44_33.2: @TestIterate.%.loc44_33.21 (%.9ed) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc44_33.2 (constants.%impl.elem3.522)]
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.4: <specific function> = specific_impl_function %impl.elem3.loc44_33.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc44_33.4 (constants.%specific_impl_fn.625)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: ref @TestIterate.%R.as_type.loc40_79.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.149 = value_binding_pattern i [concrete = constants.%i.patt.ec6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: ref @TestIterate.%R.as_type.loc40_79.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc44_33.1: @TestIterate.%.loc44_33.20 (%.f2c) = impl_witness_access constants.%Iterate.lookup_impl_witness.b59, element2 [symbolic = %impl.elem2.loc44_33.2 (constants.%impl.elem2.d92)]
// CHECK:STDOUT:     %bound_method.loc44_33.1: <bound method> = bound_method %r.ref, %impl.elem2.loc44_33.1
// CHECK:STDOUT:     %specific_impl_fn.loc44_33.1: <specific function> = specific_impl_function %impl.elem2.loc44_33.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.efc) [symbolic = %specific_impl_fn.loc44_33.3 (constants.%specific_impl_fn.214)]
// CHECK:STDOUT:     %bound_method.loc44_33.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc44_33.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.bd1) = var_storage invalid
// CHECK:STDOUT:     %.loc44_32.1: @TestIterate.%R.as_type.loc40_79.1 (%R.as_type) = acquire_value %r.ref
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.bd1) to %var = call %bound_method.loc44_33.2(%.loc44_32.1)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc44_33.1: @TestIterate.%.loc44_33.21 (%.9ed) = impl_witness_access constants.%Iterate.lookup_impl_witness.b59, element3 [symbolic = %impl.elem3.loc44_33.2 (constants.%impl.elem3.522)]
// CHECK:STDOUT:     %bound_method.loc44_33.3: <bound method> = bound_method %r.ref, %impl.elem3.loc44_33.1
// CHECK:STDOUT:     %specific_impl_fn.loc44_33.2: <specific function> = specific_impl_function %impl.elem3.loc44_33.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.efc) [symbolic = %specific_impl_fn.loc44_33.4 (constants.%specific_impl_fn.625)]
// CHECK:STDOUT:     %bound_method.loc44_33.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc44_33.2
// CHECK:STDOUT:     %.loc44_33.1: ref %Optional.11d = temporary_storage
// CHECK:STDOUT:     %.loc44_32.2: @TestIterate.%R.as_type.loc40_79.1 (%R.as_type) = acquire_value %r.ref
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.11d to %.loc44_33.1 = call %bound_method.loc44_33.4(%.loc44_32.2, %var)
// CHECK:STDOUT:     %.loc44_33.2: ref %Optional.11d = temporary %.loc44_33.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc44_33.3: %Optional.HasValue.type.294 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.4dc) [concrete = constants.%Optional.HasValue.f68]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.294 = name_ref HasValue, %.loc44_33.3 [concrete = constants.%Optional.HasValue.f68]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc44_33.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.4dc) [concrete = constants.%Optional.HasValue.specific_fn.e7f]
// CHECK:STDOUT:     %bound_method.loc44_33.5: <bound method> = bound_method %.loc44_33.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc44_33.4: %Optional.11d = acquire_value %.loc44_33.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc44_33.5(%.loc44_33.4)
// CHECK:STDOUT:     %.loc44_33.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc44_33.6: bool = converted %Optional.HasValue.call, %.loc44_33.5
// CHECK:STDOUT:     if %.loc44_33.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc44_33.7: %Optional.Get.type.e21 = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.4dc) [concrete = constants.%Optional.Get.bc2]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.e21 = name_ref Get, %.loc44_33.7 [concrete = constants.%Optional.Get.bc2]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc44_33.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.4dc) [concrete = constants.%Optional.Get.specific_fn.ccb]
// CHECK:STDOUT:     %bound_method.loc44_33.6: <bound method> = bound_method %.loc44_33.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc44_33.8: ref %DiffValueType = temporary_storage
// CHECK:STDOUT:     %.loc44_33.9: %Optional.11d = acquire_value %.loc44_33.2
// CHECK:STDOUT:     %Optional.Get.call: init %DiffValueType to %.loc44_33.8 = call %bound_method.loc44_33.6(%.loc44_33.9)
// CHECK:STDOUT:     %.loc44_33.10: ref %DiffValueType = temporary %.loc44_33.8, %Optional.Get.call
// CHECK:STDOUT:     %.loc44_33.11: %DiffValueType = acquire_value %.loc44_33.10
// CHECK:STDOUT:     %.loc44_14: type = splice_block %DiffValueType.ref.loc44 [concrete = constants.%DiffValueType] {
// CHECK:STDOUT:       %Cpp.ref.loc44: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %DiffValueType.ref.loc44: type = name_ref DiffValueType, imports.%DiffValueType.decl [concrete = constants.%DiffValueType]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %i: %DiffValueType = wrapper_binding i, %.loc44_33.11
// CHECK:STDOUT:     %sum.ref: ref %DiffValueType = name_ref sum, %sum
// CHECK:STDOUT:     %i.ref: %DiffValueType = name_ref i, %i
// CHECK:STDOUT:     %.loc45_12: ref %DiffValueType = value_as_ref %i.ref
// CHECK:STDOUT:     %addr.loc45: %ptr.cd0 = addr_of %.loc45_12
// CHECK:STDOUT:     %.loc45_9.1: %ptr.816 = as_compatible %addr.loc45
// CHECK:STDOUT:     %.loc45_9.2: %ptr.816 = converted %addr.loc45, %.loc45_9.1
// CHECK:STDOUT:     %operator_PlusEqual__carbon_thunk.call: ref %DiffValueType = call imports.%operator_PlusEqual__carbon_thunk.decl(%sum.ref, %.loc45_9.2)
// CHECK:STDOUT:     %Destroy.facet.loc44_33.1: %Destroy.type = facet_value constants.%DiffValueType, (constants.%custom_witness.5df, constants.%DestroyImpl.impl_witness.dbf) [concrete = constants.%Destroy.facet.0f2]
// CHECK:STDOUT:     %.loc44_33.12: %Destroy.type = converted constants.%DiffValueType, %Destroy.facet.loc44_33.1 [concrete = constants.%Destroy.facet.0f2]
// CHECK:STDOUT:     %Destroy.facet.loc44_33.2: %Destroy.type = facet_value constants.%DiffValueType, (constants.%custom_witness.5df, constants.%DestroyImpl.impl_witness.dbf) [concrete = constants.%Destroy.facet.0f2]
// CHECK:STDOUT:     %.loc44_33.13: %Destroy.type = converted constants.%DiffValueType, %Destroy.facet.loc44_33.2 [concrete = constants.%Destroy.facet.0f2]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc44_33.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc44_33.10)
// CHECK:STDOUT:     %Destroy.facet.loc44_33.3: %Destroy.type = facet_value constants.%Optional.11d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.743) [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:     %.loc44_33.14: %Destroy.type = converted constants.%Optional.11d, %Destroy.facet.loc44_33.3 [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:     %Destroy.facet.loc44_33.4: %Destroy.type = facet_value constants.%Optional.11d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.743) [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:     %.loc44_33.15: %Destroy.type = converted constants.%Optional.11d, %Destroy.facet.loc44_33.4 [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc44_33.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc44_33.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc44_33.5: %Destroy.type = facet_value constants.%Optional.11d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.743) [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:     %.loc44_33.16: %Destroy.type = converted constants.%Optional.11d, %Destroy.facet.loc44_33.5 [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:     %Destroy.facet.loc44_33.6: %Destroy.type = facet_value constants.%Optional.11d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.743) [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:     %.loc44_33.17: %Destroy.type = converted constants.%Optional.11d, %Destroy.facet.loc44_33.6 [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc44_33.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc44_33.2)
// CHECK:STDOUT:     %.loc44_33.18: %Destroy.type = converted constants.%as_type.bd1, constants.%impl.elem1.e1e [symbolic = %impl.elem1 (constants.%impl.elem1.e1e)]
// CHECK:STDOUT:     %.loc44_33.19: %Destroy.type = converted constants.%as_type.bd1, constants.%impl.elem1.e1e [symbolic = %impl.elem1 (constants.%impl.elem1.e1e)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc44_33.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc44(%self.param: ref %Optional.11d) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc44_33.1: ref %DefaultOptionalStorage.0f5 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc44_33.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.0f5, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.6c1) [concrete = constants.%Destroy.facet.fa4]
// CHECK:STDOUT:   %.loc44_33.2: %Destroy.type = converted constants.%DefaultOptionalStorage.0f5, %Destroy.facet.loc44_33.1 [concrete = constants.%Destroy.facet.fa4]
// CHECK:STDOUT:   %Destroy.facet.loc44_33.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.0f5, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.6c1) [concrete = constants.%Destroy.facet.fa4]
// CHECK:STDOUT:   %.loc44_33.3: %Destroy.type = converted constants.%DefaultOptionalStorage.0f5, %Destroy.facet.loc44_33.2 [concrete = constants.%Destroy.facet.fa4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc44_33.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestRangeFor(%m.param: ref %DiffMutableRange, %c.param: %DiffConstRange) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt.loc59: %pattern_type.149 = value_binding_pattern i [concrete = constants.%i.patt.ec6]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %m.ref: ref %DiffMutableRange = name_ref m, %m
// CHECK:STDOUT:   %impl.elem2.loc59: %.49e = impl_witness_access constants.%Iterate.impl_witness.3b6, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.acc]
// CHECK:STDOUT:   %bound_method.loc59_33.1: <bound method> = bound_method %m.ref, %impl.elem2.loc59
// CHECK:STDOUT:   %specific_fn.loc59_33.1: <specific function> = specific_function %impl.elem2.loc59, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.5fa) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.780]
// CHECK:STDOUT:   %bound_method.loc59_33.2: <bound method> = bound_method %m.ref, %specific_fn.loc59_33.1
// CHECK:STDOUT:   %var.loc59: ref %tuple.type.ae9 = var_storage invalid
// CHECK:STDOUT:   %.loc59_32.1: %DiffMutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call.loc59: init %tuple.type.ae9 to %var.loc59 = call %bound_method.loc59_33.2(%.loc59_32.1)
// CHECK:STDOUT:   assign %var.loc59, %T.as_type.as.Iterate.impl.NewCursor.call.loc59
// CHECK:STDOUT:   br !for.next.loc59
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next.loc59:
// CHECK:STDOUT:   %impl.elem3.loc59: %.811 = impl_witness_access constants.%Iterate.impl_witness.3b6, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.0d6]
// CHECK:STDOUT:   %bound_method.loc59_33.3: <bound method> = bound_method %m.ref, %impl.elem3.loc59
// CHECK:STDOUT:   %specific_fn.loc59_33.2: <specific function> = specific_function %impl.elem3.loc59, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.5fa) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn.ab3]
// CHECK:STDOUT:   %bound_method.loc59_33.4: <bound method> = bound_method %m.ref, %specific_fn.loc59_33.2
// CHECK:STDOUT:   %.loc59_33.1: ref %Optional.11d = temporary_storage
// CHECK:STDOUT:   %.loc59_32.2: %DiffMutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call.loc59: init %Optional.11d to %.loc59_33.1 = call %bound_method.loc59_33.4(%.loc59_32.2, %var.loc59)
// CHECK:STDOUT:   %.loc59_33.2: ref %Optional.11d = temporary %.loc59_33.1, %T.as_type.as.Iterate.impl.Next.call.loc59
// CHECK:STDOUT:   %.loc59_33.3: %Optional.HasValue.type.294 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.4dc) [concrete = constants.%Optional.HasValue.f68]
// CHECK:STDOUT:   %HasValue.ref.loc59: %Optional.HasValue.type.294 = name_ref HasValue, %.loc59_33.3 [concrete = constants.%Optional.HasValue.f68]
// CHECK:STDOUT:   %Optional.HasValue.bound.loc59: <bound method> = bound_method %.loc59_33.2, %HasValue.ref.loc59
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.loc59: <specific function> = specific_function %HasValue.ref.loc59, @Optional.HasValue(constants.%OptionalStorage.facet.4dc) [concrete = constants.%Optional.HasValue.specific_fn.e7f]
// CHECK:STDOUT:   %bound_method.loc59_33.5: <bound method> = bound_method %.loc59_33.2, %Optional.HasValue.specific_fn.loc59
// CHECK:STDOUT:   %.loc59_33.4: %Optional.11d = acquire_value %.loc59_33.2
// CHECK:STDOUT:   %Optional.HasValue.call.loc59: init bool = call %bound_method.loc59_33.5(%.loc59_33.4)
// CHECK:STDOUT:   %.loc59_33.5: bool = value_of_initializer %Optional.HasValue.call.loc59
// CHECK:STDOUT:   %.loc59_33.6: bool = converted %Optional.HasValue.call.loc59, %.loc59_33.5
// CHECK:STDOUT:   if %.loc59_33.6 br !for.body.loc59 else br !for.done.loc59
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body.loc59:
// CHECK:STDOUT:   %.loc59_33.7: %Optional.Get.type.e21 = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.4dc) [concrete = constants.%Optional.Get.bc2]
// CHECK:STDOUT:   %Get.ref.loc59: %Optional.Get.type.e21 = name_ref Get, %.loc59_33.7 [concrete = constants.%Optional.Get.bc2]
// CHECK:STDOUT:   %Optional.Get.bound.loc59: <bound method> = bound_method %.loc59_33.2, %Get.ref.loc59
// CHECK:STDOUT:   %Optional.Get.specific_fn.loc59: <specific function> = specific_function %Get.ref.loc59, @Optional.Get(constants.%OptionalStorage.facet.4dc) [concrete = constants.%Optional.Get.specific_fn.ccb]
// CHECK:STDOUT:   %bound_method.loc59_33.6: <bound method> = bound_method %.loc59_33.2, %Optional.Get.specific_fn.loc59
// CHECK:STDOUT:   %.loc59_33.8: ref %DiffValueType = temporary_storage
// CHECK:STDOUT:   %.loc59_33.9: %Optional.11d = acquire_value %.loc59_33.2
// CHECK:STDOUT:   %Optional.Get.call.loc59: init %DiffValueType to %.loc59_33.8 = call %bound_method.loc59_33.6(%.loc59_33.9)
// CHECK:STDOUT:   %.loc59_33.10: ref %DiffValueType = temporary %.loc59_33.8, %Optional.Get.call.loc59
// CHECK:STDOUT:   %.loc59_33.11: %DiffValueType = acquire_value %.loc59_33.10
// CHECK:STDOUT:   %.loc59_14: type = splice_block %DiffValueType.ref.loc59 [concrete = constants.%DiffValueType] {
// CHECK:STDOUT:     %Cpp.ref.loc59: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %DiffValueType.ref.loc59: type = name_ref DiffValueType, imports.%DiffValueType.decl [concrete = constants.%DiffValueType]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %i.loc59: %DiffValueType = wrapper_binding i, %.loc59_33.11
// CHECK:STDOUT:   %sum.ref.loc60: ref %DiffValueType = name_ref sum, %sum
// CHECK:STDOUT:   %i.ref.loc60: %DiffValueType = name_ref i, %i.loc59
// CHECK:STDOUT:   %.loc60_12: ref %DiffValueType = value_as_ref %i.ref.loc60
// CHECK:STDOUT:   %addr.loc60: %ptr.cd0 = addr_of %.loc60_12
// CHECK:STDOUT:   %.loc60_9.1: %ptr.816 = as_compatible %addr.loc60
// CHECK:STDOUT:   %.loc60_9.2: %ptr.816 = converted %addr.loc60, %.loc60_9.1
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.call.loc60: ref %DiffValueType = call imports.%operator_PlusEqual__carbon_thunk.decl(%sum.ref.loc60, %.loc60_9.2)
// CHECK:STDOUT:   %Destroy.facet.loc59_33.1: %Destroy.type = facet_value constants.%DiffValueType, (constants.%custom_witness.5df, constants.%DestroyImpl.impl_witness.dbf) [concrete = constants.%Destroy.facet.0f2]
// CHECK:STDOUT:   %.loc59_33.12: %Destroy.type = converted constants.%DiffValueType, %Destroy.facet.loc59_33.1 [concrete = constants.%Destroy.facet.0f2]
// CHECK:STDOUT:   %Destroy.facet.loc59_33.2: %Destroy.type = facet_value constants.%DiffValueType, (constants.%custom_witness.5df, constants.%DestroyImpl.impl_witness.dbf) [concrete = constants.%Destroy.facet.0f2]
// CHECK:STDOUT:   %.loc59_33.13: %Destroy.type = converted constants.%DiffValueType, %Destroy.facet.loc59_33.2 [concrete = constants.%Destroy.facet.0f2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_33.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc59_33.10)
// CHECK:STDOUT:   %Destroy.facet.loc59_33.3: %Destroy.type = facet_value constants.%Optional.11d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.743) [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:   %.loc59_33.14: %Destroy.type = converted constants.%Optional.11d, %Destroy.facet.loc59_33.3 [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:   %Destroy.facet.loc59_33.4: %Destroy.type = facet_value constants.%Optional.11d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.743) [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:   %.loc59_33.15: %Destroy.type = converted constants.%Optional.11d, %Destroy.facet.loc59_33.4 [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_33.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc59_33.2)
// CHECK:STDOUT:   br !for.next.loc59
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done.loc59:
// CHECK:STDOUT:   %Destroy.facet.loc59_33.5: %Destroy.type = facet_value constants.%Optional.11d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.743) [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:   %.loc59_33.16: %Destroy.type = converted constants.%Optional.11d, %Destroy.facet.loc59_33.5 [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:   %Destroy.facet.loc59_33.6: %Destroy.type = facet_value constants.%Optional.11d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.743) [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:   %.loc59_33.17: %Destroy.type = converted constants.%Optional.11d, %Destroy.facet.loc59_33.6 [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_33.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc59_33.2)
// CHECK:STDOUT:   %Destroy.facet.loc59_33.7: %Destroy.type = facet_value constants.%tuple.type.ae9, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.9f4) [concrete = constants.%Destroy.facet.deb]
// CHECK:STDOUT:   %.loc59_33.18: %Destroy.type = converted constants.%tuple.type.ae9, %Destroy.facet.loc59_33.7 [concrete = constants.%Destroy.facet.deb]
// CHECK:STDOUT:   %Destroy.facet.loc59_33.8: %Destroy.type = facet_value constants.%tuple.type.ae9, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.9f4) [concrete = constants.%Destroy.facet.deb]
// CHECK:STDOUT:   %.loc59_33.19: %Destroy.type = converted constants.%tuple.type.ae9, %Destroy.facet.loc59_33.8 [concrete = constants.%Destroy.facet.deb]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc59_33.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var.loc59)
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt.loc63: %pattern_type.149 = value_binding_pattern i [concrete = constants.%i.patt.ec6]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c.ref: %DiffConstRange = name_ref c, %c
// CHECK:STDOUT:   %impl.elem2.loc63: %.4b9 = impl_witness_access constants.%Iterate.impl_witness.180, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.7c7]
// CHECK:STDOUT:   %bound_method.loc63_33.1: <bound method> = bound_method %c.ref, %impl.elem2.loc63
// CHECK:STDOUT:   %specific_fn.loc63_33.1: <specific function> = specific_function %impl.elem2.loc63, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.4f1) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.624]
// CHECK:STDOUT:   %bound_method.loc63_33.2: <bound method> = bound_method %c.ref, %specific_fn.loc63_33.1
// CHECK:STDOUT:   %var.loc63: ref %tuple.type.198 = var_storage invalid
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call.loc63: init %tuple.type.198 to %var.loc63 = call %bound_method.loc63_33.2(%c.ref)
// CHECK:STDOUT:   assign %var.loc63, %T.as_type.as.Iterate.impl.NewCursor.call.loc63
// CHECK:STDOUT:   br !for.next.loc63
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next.loc63:
// CHECK:STDOUT:   %impl.elem3.loc63: %.a90 = impl_witness_access constants.%Iterate.impl_witness.180, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.f84]
// CHECK:STDOUT:   %bound_method.loc63_33.3: <bound method> = bound_method %c.ref, %impl.elem3.loc63
// CHECK:STDOUT:   %specific_fn.loc63_33.2: <specific function> = specific_function %impl.elem3.loc63, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.4f1) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn.d88]
// CHECK:STDOUT:   %bound_method.loc63_33.4: <bound method> = bound_method %c.ref, %specific_fn.loc63_33.2
// CHECK:STDOUT:   %.loc63_33.1: ref %Optional.11d = temporary_storage
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call.loc63: init %Optional.11d to %.loc63_33.1 = call %bound_method.loc63_33.4(%c.ref, %var.loc63)
// CHECK:STDOUT:   %.loc63_33.2: ref %Optional.11d = temporary %.loc63_33.1, %T.as_type.as.Iterate.impl.Next.call.loc63
// CHECK:STDOUT:   %.loc63_33.3: %Optional.HasValue.type.294 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.4dc) [concrete = constants.%Optional.HasValue.f68]
// CHECK:STDOUT:   %HasValue.ref.loc63: %Optional.HasValue.type.294 = name_ref HasValue, %.loc63_33.3 [concrete = constants.%Optional.HasValue.f68]
// CHECK:STDOUT:   %Optional.HasValue.bound.loc63: <bound method> = bound_method %.loc63_33.2, %HasValue.ref.loc63
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.loc63: <specific function> = specific_function %HasValue.ref.loc63, @Optional.HasValue(constants.%OptionalStorage.facet.4dc) [concrete = constants.%Optional.HasValue.specific_fn.e7f]
// CHECK:STDOUT:   %bound_method.loc63_33.5: <bound method> = bound_method %.loc63_33.2, %Optional.HasValue.specific_fn.loc63
// CHECK:STDOUT:   %.loc63_33.4: %Optional.11d = acquire_value %.loc63_33.2
// CHECK:STDOUT:   %Optional.HasValue.call.loc63: init bool = call %bound_method.loc63_33.5(%.loc63_33.4)
// CHECK:STDOUT:   %.loc63_33.5: bool = value_of_initializer %Optional.HasValue.call.loc63
// CHECK:STDOUT:   %.loc63_33.6: bool = converted %Optional.HasValue.call.loc63, %.loc63_33.5
// CHECK:STDOUT:   if %.loc63_33.6 br !for.body.loc63 else br !for.done.loc63
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body.loc63:
// CHECK:STDOUT:   %.loc63_33.7: %Optional.Get.type.e21 = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.4dc) [concrete = constants.%Optional.Get.bc2]
// CHECK:STDOUT:   %Get.ref.loc63: %Optional.Get.type.e21 = name_ref Get, %.loc63_33.7 [concrete = constants.%Optional.Get.bc2]
// CHECK:STDOUT:   %Optional.Get.bound.loc63: <bound method> = bound_method %.loc63_33.2, %Get.ref.loc63
// CHECK:STDOUT:   %Optional.Get.specific_fn.loc63: <specific function> = specific_function %Get.ref.loc63, @Optional.Get(constants.%OptionalStorage.facet.4dc) [concrete = constants.%Optional.Get.specific_fn.ccb]
// CHECK:STDOUT:   %bound_method.loc63_33.6: <bound method> = bound_method %.loc63_33.2, %Optional.Get.specific_fn.loc63
// CHECK:STDOUT:   %.loc63_33.8: ref %DiffValueType = temporary_storage
// CHECK:STDOUT:   %.loc63_33.9: %Optional.11d = acquire_value %.loc63_33.2
// CHECK:STDOUT:   %Optional.Get.call.loc63: init %DiffValueType to %.loc63_33.8 = call %bound_method.loc63_33.6(%.loc63_33.9)
// CHECK:STDOUT:   %.loc63_33.10: ref %DiffValueType = temporary %.loc63_33.8, %Optional.Get.call.loc63
// CHECK:STDOUT:   %.loc63_33.11: %DiffValueType = acquire_value %.loc63_33.10
// CHECK:STDOUT:   %.loc63_14: type = splice_block %DiffValueType.ref.loc63 [concrete = constants.%DiffValueType] {
// CHECK:STDOUT:     %Cpp.ref.loc63: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %DiffValueType.ref.loc63: type = name_ref DiffValueType, imports.%DiffValueType.decl [concrete = constants.%DiffValueType]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %i.loc63: %DiffValueType = wrapper_binding i, %.loc63_33.11
// CHECK:STDOUT:   %sum.ref.loc64: ref %DiffValueType = name_ref sum, %sum
// CHECK:STDOUT:   %i.ref.loc64: %DiffValueType = name_ref i, %i.loc63
// CHECK:STDOUT:   %.loc64_12: ref %DiffValueType = value_as_ref %i.ref.loc64
// CHECK:STDOUT:   %addr.loc64: %ptr.cd0 = addr_of %.loc64_12
// CHECK:STDOUT:   %.loc64_9.1: %ptr.816 = as_compatible %addr.loc64
// CHECK:STDOUT:   %.loc64_9.2: %ptr.816 = converted %addr.loc64, %.loc64_9.1
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.call.loc64: ref %DiffValueType = call imports.%operator_PlusEqual__carbon_thunk.decl(%sum.ref.loc64, %.loc64_9.2)
// CHECK:STDOUT:   %Destroy.facet.loc63_33.1: %Destroy.type = facet_value constants.%DiffValueType, (constants.%custom_witness.5df, constants.%DestroyImpl.impl_witness.dbf) [concrete = constants.%Destroy.facet.0f2]
// CHECK:STDOUT:   %.loc63_33.12: %Destroy.type = converted constants.%DiffValueType, %Destroy.facet.loc63_33.1 [concrete = constants.%Destroy.facet.0f2]
// CHECK:STDOUT:   %Destroy.facet.loc63_33.2: %Destroy.type = facet_value constants.%DiffValueType, (constants.%custom_witness.5df, constants.%DestroyImpl.impl_witness.dbf) [concrete = constants.%Destroy.facet.0f2]
// CHECK:STDOUT:   %.loc63_33.13: %Destroy.type = converted constants.%DiffValueType, %Destroy.facet.loc63_33.2 [concrete = constants.%Destroy.facet.0f2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc63_33.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc63_33.10)
// CHECK:STDOUT:   %Destroy.facet.loc63_33.3: %Destroy.type = facet_value constants.%Optional.11d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.743) [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:   %.loc63_33.14: %Destroy.type = converted constants.%Optional.11d, %Destroy.facet.loc63_33.3 [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:   %Destroy.facet.loc63_33.4: %Destroy.type = facet_value constants.%Optional.11d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.743) [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:   %.loc63_33.15: %Destroy.type = converted constants.%Optional.11d, %Destroy.facet.loc63_33.4 [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc63_33.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%.loc63_33.2)
// CHECK:STDOUT:   br !for.next.loc63
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done.loc63:
// CHECK:STDOUT:   %Destroy.facet.loc63_33.5: %Destroy.type = facet_value constants.%Optional.11d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.743) [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:   %.loc63_33.16: %Destroy.type = converted constants.%Optional.11d, %Destroy.facet.loc63_33.5 [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:   %Destroy.facet.loc63_33.6: %Destroy.type = facet_value constants.%Optional.11d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.743) [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:   %.loc63_33.17: %Destroy.type = converted constants.%Optional.11d, %Destroy.facet.loc63_33.6 [concrete = constants.%Destroy.facet.347]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc63_33.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.7(%.loc63_33.2)
// CHECK:STDOUT:   %Destroy.facet.loc63_33.7: %Destroy.type = facet_value constants.%tuple.type.198, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.066) [concrete = constants.%Destroy.facet.afb]
// CHECK:STDOUT:   %.loc63_33.18: %Destroy.type = converted constants.%tuple.type.198, %Destroy.facet.loc63_33.7 [concrete = constants.%Destroy.facet.afb]
// CHECK:STDOUT:   %Destroy.facet.loc63_33.8: %Destroy.type = facet_value constants.%tuple.type.198, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.066) [concrete = constants.%Destroy.facet.afb]
// CHECK:STDOUT:   %.loc63_33.19: %Destroy.type = converted constants.%tuple.type.198, %Destroy.facet.loc63_33.8 [concrete = constants.%Destroy.facet.afb]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc63_33.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.8(%var.loc63)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc40_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc40_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc40_79.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.666f
// CHECK:STDOUT:   %r.patt.loc40_77.2 => constants.%r.patt.aef
// CHECK:STDOUT:   %r.param_patt.loc40_72.2 => constants.%r.param_patt.b48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.6f1) {
// CHECK:STDOUT:   %R.patt.loc40_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc40_17.1 => constants.%facet_value.6f1
// CHECK:STDOUT:   %R.as_type.loc40_79.1 => constants.%DiffMutableRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.611
// CHECK:STDOUT:   %r.patt.loc40_77.2 => constants.%r.patt.5fe
// CHECK:STDOUT:   %r.param_patt.loc40_72.2 => constants.%r.param_patt.a4b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc40 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.3b6
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.76d
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.c02
// CHECK:STDOUT:   %.loc44_33.20 => constants.%.49e
// CHECK:STDOUT:   %impl.elem2.loc44_33.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.acc
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.780
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.deb
// CHECK:STDOUT:   %as_type => constants.%tuple.type.ae9
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.34d
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.e80
// CHECK:STDOUT:   %.loc44_33.21 => constants.%.811
// CHECK:STDOUT:   %impl.elem3.loc44_33.2 => constants.%T.as_type.as.Iterate.impl.Next.0d6
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn.ab3
// CHECK:STDOUT:   %SelfDestruct.specific_fn.6 => constants.%SelfDestruct.specific_fn.9a9
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.e2a) {
// CHECK:STDOUT:   %R.patt.loc40_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc40_17.1 => constants.%facet_value.e2a
// CHECK:STDOUT:   %R.as_type.loc40_79.1 => constants.%DiffConstRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.7dd
// CHECK:STDOUT:   %r.patt.loc40_77.2 => constants.%r.patt.9c0
// CHECK:STDOUT:   %r.param_patt.loc40_72.2 => constants.%r.param_patt.992
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc40 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.180
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.283
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.d8b
// CHECK:STDOUT:   %.loc44_33.20 => constants.%.4b9
// CHECK:STDOUT:   %impl.elem2.loc44_33.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.7c7
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn.624
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.afb
// CHECK:STDOUT:   %as_type => constants.%tuple.type.198
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.6be
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.a45
// CHECK:STDOUT:   %.loc44_33.21 => constants.%.a90
// CHECK:STDOUT:   %impl.elem3.loc44_33.2 => constants.%T.as_type.as.Iterate.impl.Next.f84
// CHECK:STDOUT:   %specific_impl_fn.loc44_33.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn.d88
// CHECK:STDOUT:   %SelfDestruct.specific_fn.6 => constants.%SelfDestruct.specific_fn.f7f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- method_overloads.carbon = $method_overloads
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.7f6: type = fn_type @Optional.Get, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.Get.d28: %Optional.Get.type.7f6 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.4b0: type = fn_type @Optional.HasValue, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.05f: %Optional.HasValue.type.4b0 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.6f0: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.74f: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.188: %T.as_type.as.OptionalStorage.impl.Get.type.74f = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.8aa: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.8ed: %T.as_type.as.OptionalStorage.impl.Has.type.8aa = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.695: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.39d: %T.as_type.as.OptionalStorage.impl.Some.type.695 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.38d: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.f46: %T.as_type.as.OptionalStorage.impl.None.type.38d = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.c3c: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.103: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.020: %Destroy.type = facet_value %DefaultOptionalStorage.6f0, (%SubobjectDestroy.lookup_impl_witness.c3c, %DestroyImpl.lookup_impl_witness.103) [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange.type: type = facet_type <@CppRange> [concrete]
// CHECK:STDOUT:   %.Self.ef5: %CppRange.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.28b: <witness> = lookup_impl_witness %.Self.ef5, @CppRangeForIterate [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.3c7: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.28b, element0 [symbolic_self]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.1aa: <witness> = lookup_impl_witness %impl.elem0.3c7, @CppUnsafeDeref [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.13e: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.1aa, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange_where.type.4d3: type = facet_type <@CppRange where %impl.elem0.13e impls @Copy> [concrete]
// CHECK:STDOUT:   %T.896: %CppRange_where.type.4d3 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.a7d: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.896) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.02f: %T.as_type.as.Iterate.impl.Next.type.a7d = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.e96: <witness> = lookup_impl_witness %T.896, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.7c1: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.e96, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.8d9: <witness> = lookup_impl_witness %impl.elem0.7c1, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.8fd: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.8d9, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.c0f: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.896) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.396: %T.as_type.as.Iterate.impl.NewCursor.type.c0f = struct_value () [symbolic]
// CHECK:STDOUT:   %impl.elem1.88a: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.e96, element1 [symbolic]
// CHECK:STDOUT:   %tuple.type.ac9: type = tuple_type (%impl.elem0.7c1, %impl.elem1.88a) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.217: <witness> = lookup_impl_witness %tuple.type.ac9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.b2e: <witness> = lookup_impl_witness %tuple.type.ac9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.59a: %Destroy.type = facet_value %tuple.type.ac9, (%SubobjectDestroy.lookup_impl_witness.217, %DestroyImpl.lookup_impl_witness.b2e) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.5cd: <witness> = lookup_impl_witness %impl.elem0.8fd, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.f40: <witness> = lookup_impl_witness %impl.elem0.8fd, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.467: <witness> = lookup_impl_witness %impl.elem0.8fd, @Copy [symbolic]
// CHECK:STDOUT:   %facet_value.692: %facet_type.130 = facet_value %impl.elem0.8fd, (%SubobjectDestroy.lookup_impl_witness.5cd, %DestroyImpl.lookup_impl_witness.f40, %Copy.lookup_impl_witness.467) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %OverloadValueType: type = class_type @OverloadValueType [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %pattern_type.804: type = pattern_type %OverloadValueType [concrete]
// CHECK:STDOUT:   %OverloadValueType.Op.type.1d5244.1: type = fn_type @OverloadValueType.Op.1 [concrete]
// CHECK:STDOUT:   %OverloadValueType.Op.8c031c.1: %OverloadValueType.Op.type.1d5244.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.0ab: <witness> = custom_witness (%OverloadValueType.Op.8c031c.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d8b: %SubobjectDestroy.type = facet_value %OverloadValueType, (%custom_witness.0ab) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.005: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d8b) [concrete]
// CHECK:STDOUT:   %OverloadValueType.Op.type.1d5244.2: type = fn_type @OverloadValueType.Op.2 [concrete]
// CHECK:STDOUT:   %OverloadValueType.Op.8c031c.2: %OverloadValueType.Op.type.1d5244.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.619: <witness> = custom_witness (%OverloadValueType.Op.8c031c.2), @Copy [concrete]
// CHECK:STDOUT:   %facet_value.eb6: %facet_type.130 = facet_value %OverloadValueType, (%custom_witness.0ab, %DestroyImpl.impl_witness.005, %custom_witness.619) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.caf: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.eb6> [concrete]
// CHECK:STDOUT:   %pattern_type.4e4: type = pattern_type %Iterate_where.type.caf [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.4e4 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.caf = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.460: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.patt.36a: %pattern_type.460 = ref_binding_pattern r [symbolic]
// CHECK:STDOUT:   %r.param_patt.9a2: %pattern_type.460 = var_param_pattern %r.patt.36a [symbolic]
// CHECK:STDOUT:   %_.patt.a10: %pattern_type.804 = value_binding_pattern _ [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.c2f: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.be1: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.c2f) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.d65: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.be1) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.47e: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.be1) [symbolic]
// CHECK:STDOUT:   %.94b: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.d65, %Iterate.facet.be1 [symbolic]
// CHECK:STDOUT:   %impl.elem2.029: %.94b = impl_witness_access %Iterate.lookup_impl_witness.c2f, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.39c: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.c2f, element1 [symbolic]
// CHECK:STDOUT:   %as_type.3c3: type = facet_access_type %impl.elem1.39c [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.9d3: <specific function> = specific_impl_function %impl.elem2.029, @Iterate.WithSelf.NewCursor(%Iterate.facet.be1) [symbolic]
// CHECK:STDOUT:   %.3a0: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.47e, %Iterate.facet.be1 [symbolic]
// CHECK:STDOUT:   %impl.elem3.f61: %.3a0 = impl_witness_access %Iterate.lookup_impl_witness.c2f, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.382: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.eb6) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.325: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.533, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.eb6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.d31: %Destroy.type = facet_value %OverloadValueType, (%custom_witness.0ab, %DestroyImpl.impl_witness.005) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.a70: %Destroy.type = facet_value %DefaultOptionalStorage.382, (%custom_witness.d60edf.7, %DestroyImpl.impl_witness.325) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.09c: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.eb6) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.f30: %OptionalStorage.type = facet_value %OverloadValueType, (%OptionalStorage.impl_witness.09c) [concrete]
// CHECK:STDOUT:   %Optional.deb: type = class_type @Optional, @Optional(%OptionalStorage.facet.f30) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.550: <specific function> = specific_impl_function %impl.elem3.f61, @Iterate.WithSelf.Next(%Iterate.facet.be1) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.eba: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.f30) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.5de: %Optional.HasValue.type.eba = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.78b: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.f30) [concrete]
// CHECK:STDOUT:   %Optional.Get.34a: %Optional.Get.type.78b = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.ce8: <specific function> = specific_function %Optional.HasValue.5de, @Optional.HasValue(%OptionalStorage.facet.f30) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.ef0: <specific function> = specific_function %Optional.Get.34a, @Optional.Get(%OptionalStorage.facet.f30) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc27 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f3a: %SubobjectDestroy.type = facet_value %Optional.deb, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.33d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f3a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.0c5: %Destroy.type = facet_value %Optional.deb, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.33d) [concrete]
// CHECK:STDOUT:   %Range: type = class_type @Range [concrete]
// CHECK:STDOUT:   %pattern_type.23f: type = pattern_type %Range [concrete]
// CHECK:STDOUT:   %Iterator: type = class_type @Iterator.1 [concrete]
// CHECK:STDOUT:   %Range.Begin.type: type = fn_type @Range.Begin [concrete]
// CHECK:STDOUT:   %Range.Begin: %Range.Begin.type = struct_value () [concrete]
// CHECK:STDOUT:   %Range.End.type: type = fn_type @Range.End [concrete]
// CHECK:STDOUT:   %Range.End: %Range.End.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.afd: <witness> = custom_witness (%Iterator, %Iterator, %Range.Begin, %Range.End), @CppRangeForIterate [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.738c6f.1: type = fn_type @Iterator.Op.1 [concrete]
// CHECK:STDOUT:   %Iterator.Op.a77356.1: %Iterator.Op.type.738c6f.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.a60: <witness> = custom_witness (%Iterator.Op.a77356.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.e6d: %SubobjectDestroy.type = facet_value %Iterator, (%custom_witness.a60) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.9ba: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.e6d) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.738c6f.2: type = fn_type @Iterator.Op.2 [concrete]
// CHECK:STDOUT:   %Iterator.Op.a77356.2: %Iterator.Op.type.738c6f.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.708: <witness> = custom_witness (%OverloadValueType, %Iterator.Op.a77356.2), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.738c6f.3: type = fn_type @Iterator.Op.3 [concrete]
// CHECK:STDOUT:   %Iterator.Op.a77356.3: %Iterator.Op.type.738c6f.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.fd1: <witness> = custom_witness (%Iterator.Op.a77356.3), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type: type = fn_type @Equal [concrete]
// CHECK:STDOUT:   %Equal: %Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type: type = fn_type @NotEqual [concrete]
// CHECK:STDOUT:   %NotEqual: %NotEqual.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.a1e: <witness> = custom_witness (%Equal, %NotEqual), @EqWith, @EqWith(%Iterator) [concrete]
// CHECK:STDOUT:   %facet_value.98e: %CppRange_where.type.4d3 = facet_value %Range, (%custom_witness.a60, %DestroyImpl.impl_witness.9ba, %custom_witness.0ab, %DestroyImpl.impl_witness.005, %custom_witness.619, %custom_witness.a60, %DestroyImpl.impl_witness.9ba, %custom_witness.708, %custom_witness.fd1, %custom_witness.a1e, %custom_witness.afd) [concrete]
// CHECK:STDOUT:   %tuple.type.e95: type = tuple_type (%Iterator, %Iterator) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.772: %SubobjectDestroy.type = facet_value %tuple.type.e95, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.011: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.772) [concrete]
// CHECK:STDOUT:   %Destroy.facet.cbb: %Destroy.type = facet_value %tuple.type.e95, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.011) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.d64: <witness> = impl_witness imports.%Iterate.impl_witness_table.e41, @T.as_type.as.Iterate.impl(%facet_value.98e) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.769: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.98e) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.6e6: %T.as_type.as.Iterate.impl.NewCursor.type.769 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.c3b: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.98e) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.607: %T.as_type.as.Iterate.impl.Next.type.c3b = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.4bc: %Iterate_where.type.caf = facet_value %Range, (%Iterate.impl_witness.d64) [concrete]
// CHECK:STDOUT:   %r.patt.b9f: %pattern_type.23f = ref_binding_pattern r [concrete]
// CHECK:STDOUT:   %r.param_patt.466: %pattern_type.23f = var_param_pattern %r.patt.b9f [concrete]
// CHECK:STDOUT:   %Iterate.facet.387: %Iterate.type = facet_value %Range, (%Iterate.impl_witness.d64) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.702: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.387) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.68d: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.387) [concrete]
// CHECK:STDOUT:   %.81c: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.702, %Iterate.facet.387 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.6e6, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.98e) [concrete]
// CHECK:STDOUT:   %.bad: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.68d, %Iterate.facet.387 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.607, @T.as_type.as.Iterate.impl.Next(%facet_value.98e) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.e8b: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.cbb) [concrete]
// CHECK:STDOUT:   %complete_type.b2f: <witness> = complete_type_witness %tuple.type.e95 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .OverloadValueType = %OverloadValueType.decl
// CHECK:STDOUT:     .Range = %Range.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.d9a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.020)]
// CHECK:STDOUT:   %Core.import_ref.2e6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.38d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.f46)]
// CHECK:STDOUT:   %Core.import_ref.8049: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.695) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.39d)]
// CHECK:STDOUT:   %Core.import_ref.f49: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.8aa) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.8ed)]
// CHECK:STDOUT:   %Core.import_ref.c8c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.74f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.188)]
// CHECK:STDOUT:   %Core.import_ref.1cf = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.f67 = impl_witness_table (%Core.import_ref.d9a, %Core.import_ref.2e6, %Core.import_ref.8049, %Core.import_ref.f49, %Core.import_ref.c8c, %Core.import_ref.1cf), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.191: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.4b0) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.05f)]
// CHECK:STDOUT:   %Core.import_ref.6c47: @Optional.%Optional.Get.type (%Optional.Get.type.7f6) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.d28)]
// CHECK:STDOUT:   %Core.import_ref.28a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.28a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.409: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.692)]
// CHECK:STDOUT:   %Core.import_ref.edb: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.59a)]
// CHECK:STDOUT:   %Core.import_ref.e2f: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.c0f) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.396)]
// CHECK:STDOUT:   %Core.import_ref.caf: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.a7d) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.02f)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.e41 = impl_witness_table (%Core.import_ref.409, %Core.import_ref.edb, %Core.import_ref.e2f, %Core.import_ref.caf), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %OverloadValueType.decl: type = class_decl @OverloadValueType [concrete = constants.%OverloadValueType] {} {}
// CHECK:STDOUT:   %Core.import_ref.cb3: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.533 = impl_witness_table (%Core.import_ref.cb3), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Range.decl: type = class_decl @Range [concrete = constants.%Range] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc25_17.2: %Iterate_where.type.caf) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc25_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.c2f)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc25_83.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.be1)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.d65)]
// CHECK:STDOUT:   %.loc27_37.20: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc27_37.20 (constants.%.94b)]
// CHECK:STDOUT:   %impl.elem2.loc27_37.2: @TestIterate.%.loc27_37.20 (%.94b) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc27_37.2 (constants.%impl.elem2.029)]
// CHECK:STDOUT:   %specific_impl_fn.loc27_37.3: <specific function> = specific_impl_function %impl.elem2.loc27_37.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc27_37.3 (constants.%specific_impl_fn.9d3)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.47e)]
// CHECK:STDOUT:   %.loc27_37.21: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc27_37.21 (constants.%.3a0)]
// CHECK:STDOUT:   %impl.elem3.loc27_37.2: @TestIterate.%.loc27_37.21 (%.3a0) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc27_37.2 (constants.%impl.elem3.f61)]
// CHECK:STDOUT:   %specific_impl_fn.loc27_37.4: <specific function> = specific_impl_function %impl.elem3.loc27_37.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc27_37.4 (constants.%specific_impl_fn.550)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: ref @TestIterate.%R.as_type.loc25_83.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %_.patt: %pattern_type.804 = value_binding_pattern _ [concrete = constants.%_.patt.a10]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: ref @TestIterate.%R.as_type.loc25_83.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc27_37.1: @TestIterate.%.loc27_37.20 (%.94b) = impl_witness_access constants.%Iterate.lookup_impl_witness.c2f, element2 [symbolic = %impl.elem2.loc27_37.2 (constants.%impl.elem2.029)]
// CHECK:STDOUT:     %bound_method.loc27_37.1: <bound method> = bound_method %r.ref, %impl.elem2.loc27_37.1
// CHECK:STDOUT:     %specific_impl_fn.loc27_37.1: <specific function> = specific_impl_function %impl.elem2.loc27_37.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.be1) [symbolic = %specific_impl_fn.loc27_37.3 (constants.%specific_impl_fn.9d3)]
// CHECK:STDOUT:     %bound_method.loc27_37.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc27_37.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.3c3) = var_storage invalid
// CHECK:STDOUT:     %.loc27_36.1: @TestIterate.%R.as_type.loc25_83.1 (%R.as_type) = acquire_value %r.ref
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.3c3) to %var = call %bound_method.loc27_37.2(%.loc27_36.1)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc27_37.1: @TestIterate.%.loc27_37.21 (%.3a0) = impl_witness_access constants.%Iterate.lookup_impl_witness.c2f, element3 [symbolic = %impl.elem3.loc27_37.2 (constants.%impl.elem3.f61)]
// CHECK:STDOUT:     %bound_method.loc27_37.3: <bound method> = bound_method %r.ref, %impl.elem3.loc27_37.1
// CHECK:STDOUT:     %specific_impl_fn.loc27_37.2: <specific function> = specific_impl_function %impl.elem3.loc27_37.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.be1) [symbolic = %specific_impl_fn.loc27_37.4 (constants.%specific_impl_fn.550)]
// CHECK:STDOUT:     %bound_method.loc27_37.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc27_37.2
// CHECK:STDOUT:     %.loc27_37.1: ref %Optional.deb = temporary_storage
// CHECK:STDOUT:     %.loc27_36.2: @TestIterate.%R.as_type.loc25_83.1 (%R.as_type) = acquire_value %r.ref
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.deb to %.loc27_37.1 = call %bound_method.loc27_37.4(%.loc27_36.2, %var)
// CHECK:STDOUT:     %.loc27_37.2: ref %Optional.deb = temporary %.loc27_37.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc27_37.3: %Optional.HasValue.type.eba = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.f30) [concrete = constants.%Optional.HasValue.5de]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.eba = name_ref HasValue, %.loc27_37.3 [concrete = constants.%Optional.HasValue.5de]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc27_37.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.f30) [concrete = constants.%Optional.HasValue.specific_fn.ce8]
// CHECK:STDOUT:     %bound_method.loc27_37.5: <bound method> = bound_method %.loc27_37.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc27_37.4: %Optional.deb = acquire_value %.loc27_37.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc27_37.5(%.loc27_37.4)
// CHECK:STDOUT:     %.loc27_37.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc27_37.6: bool = converted %Optional.HasValue.call, %.loc27_37.5
// CHECK:STDOUT:     if %.loc27_37.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc27_37.7: %Optional.Get.type.78b = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.f30) [concrete = constants.%Optional.Get.34a]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.78b = name_ref Get, %.loc27_37.7 [concrete = constants.%Optional.Get.34a]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc27_37.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.f30) [concrete = constants.%Optional.Get.specific_fn.ef0]
// CHECK:STDOUT:     %bound_method.loc27_37.6: <bound method> = bound_method %.loc27_37.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc27_37.8: ref %OverloadValueType = temporary_storage
// CHECK:STDOUT:     %.loc27_37.9: %Optional.deb = acquire_value %.loc27_37.2
// CHECK:STDOUT:     %Optional.Get.call: init %OverloadValueType to %.loc27_37.8 = call %bound_method.loc27_37.6(%.loc27_37.9)
// CHECK:STDOUT:     %.loc27_37.10: ref %OverloadValueType = temporary %.loc27_37.8, %Optional.Get.call
// CHECK:STDOUT:     %.loc27_37.11: %OverloadValueType = acquire_value %.loc27_37.10
// CHECK:STDOUT:     %.loc27_14: type = splice_block %OverloadValueType.ref.loc27 [concrete = constants.%OverloadValueType] {
// CHECK:STDOUT:       %Cpp.ref.loc27: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %OverloadValueType.ref.loc27: type = name_ref OverloadValueType, imports.%OverloadValueType.decl [concrete = constants.%OverloadValueType]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %_: %OverloadValueType = wrapper_binding _, %.loc27_37.11
// CHECK:STDOUT:     %Destroy.facet.loc27_37.1: %Destroy.type = facet_value constants.%OverloadValueType, (constants.%custom_witness.0ab, constants.%DestroyImpl.impl_witness.005) [concrete = constants.%Destroy.facet.d31]
// CHECK:STDOUT:     %.loc27_37.12: %Destroy.type = converted constants.%OverloadValueType, %Destroy.facet.loc27_37.1 [concrete = constants.%Destroy.facet.d31]
// CHECK:STDOUT:     %Destroy.facet.loc27_37.2: %Destroy.type = facet_value constants.%OverloadValueType, (constants.%custom_witness.0ab, constants.%DestroyImpl.impl_witness.005) [concrete = constants.%Destroy.facet.d31]
// CHECK:STDOUT:     %.loc27_37.13: %Destroy.type = converted constants.%OverloadValueType, %Destroy.facet.loc27_37.2 [concrete = constants.%Destroy.facet.d31]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc27_37.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc27_37.10)
// CHECK:STDOUT:     %Destroy.facet.loc27_37.3: %Destroy.type = facet_value constants.%Optional.deb, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.33d) [concrete = constants.%Destroy.facet.0c5]
// CHECK:STDOUT:     %.loc27_37.14: %Destroy.type = converted constants.%Optional.deb, %Destroy.facet.loc27_37.3 [concrete = constants.%Destroy.facet.0c5]
// CHECK:STDOUT:     %Destroy.facet.loc27_37.4: %Destroy.type = facet_value constants.%Optional.deb, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.33d) [concrete = constants.%Destroy.facet.0c5]
// CHECK:STDOUT:     %.loc27_37.15: %Destroy.type = converted constants.%Optional.deb, %Destroy.facet.loc27_37.4 [concrete = constants.%Destroy.facet.0c5]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc27_37.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc27_37.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc27_37.5: %Destroy.type = facet_value constants.%Optional.deb, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.33d) [concrete = constants.%Destroy.facet.0c5]
// CHECK:STDOUT:     %.loc27_37.16: %Destroy.type = converted constants.%Optional.deb, %Destroy.facet.loc27_37.5 [concrete = constants.%Destroy.facet.0c5]
// CHECK:STDOUT:     %Destroy.facet.loc27_37.6: %Destroy.type = facet_value constants.%Optional.deb, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.33d) [concrete = constants.%Destroy.facet.0c5]
// CHECK:STDOUT:     %.loc27_37.17: %Destroy.type = converted constants.%Optional.deb, %Destroy.facet.loc27_37.6 [concrete = constants.%Destroy.facet.0c5]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc27_37.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc27_37.2)
// CHECK:STDOUT:     %.loc27_37.18: %Destroy.type = converted constants.%as_type.3c3, constants.%impl.elem1.39c [symbolic = %impl.elem1 (constants.%impl.elem1.39c)]
// CHECK:STDOUT:     %.loc27_37.19: %Destroy.type = converted constants.%as_type.3c3, constants.%impl.elem1.39c [symbolic = %impl.elem1 (constants.%impl.elem1.39c)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc27_37.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27(%self.param: ref %Optional.deb) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc27_37.1: ref %DefaultOptionalStorage.382 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc27_37.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.382, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.325) [concrete = constants.%Destroy.facet.a70]
// CHECK:STDOUT:   %.loc27_37.2: %Destroy.type = converted constants.%DefaultOptionalStorage.382, %Destroy.facet.loc27_37.1 [concrete = constants.%Destroy.facet.a70]
// CHECK:STDOUT:   %Destroy.facet.loc27_37.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.382, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.325) [concrete = constants.%Destroy.facet.a70]
// CHECK:STDOUT:   %.loc27_37.3: %Destroy.type = converted constants.%DefaultOptionalStorage.382, %Destroy.facet.loc27_37.2 [concrete = constants.%Destroy.facet.a70]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc27_37.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestRangeFor(%r.param: ref %Range) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %_.patt: %pattern_type.804 = value_binding_pattern _ [concrete = constants.%_.patt.a10]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %r.ref: ref %Range = name_ref r, %r
// CHECK:STDOUT:   %impl.elem2: %.81c = impl_witness_access constants.%Iterate.impl_witness.d64, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.6e6]
// CHECK:STDOUT:   %bound_method.loc37_37.1: <bound method> = bound_method %r.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc37_37.1: <specific function> = specific_function %impl.elem2, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.98e) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc37_37.2: <bound method> = bound_method %r.ref, %specific_fn.loc37_37.1
// CHECK:STDOUT:   %var: ref %tuple.type.e95 = var_storage invalid
// CHECK:STDOUT:   %.loc37_36.1: %Range = acquire_value %r.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call: init %tuple.type.e95 to %var = call %bound_method.loc37_37.2(%.loc37_36.1)
// CHECK:STDOUT:   assign %var, %T.as_type.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.bad = impl_witness_access constants.%Iterate.impl_witness.d64, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.607]
// CHECK:STDOUT:   %bound_method.loc37_37.3: <bound method> = bound_method %r.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc37_37.2: <specific function> = specific_function %impl.elem3, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.98e) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc37_37.4: <bound method> = bound_method %r.ref, %specific_fn.loc37_37.2
// CHECK:STDOUT:   %.loc37_37.1: ref %Optional.deb = temporary_storage
// CHECK:STDOUT:   %.loc37_36.2: %Range = acquire_value %r.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call: init %Optional.deb to %.loc37_37.1 = call %bound_method.loc37_37.4(%.loc37_36.2, %var)
// CHECK:STDOUT:   %.loc37_37.2: ref %Optional.deb = temporary %.loc37_37.1, %T.as_type.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc37_37.3: %Optional.HasValue.type.eba = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.f30) [concrete = constants.%Optional.HasValue.5de]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.eba = name_ref HasValue, %.loc37_37.3 [concrete = constants.%Optional.HasValue.5de]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc37_37.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.f30) [concrete = constants.%Optional.HasValue.specific_fn.ce8]
// CHECK:STDOUT:   %bound_method.loc37_37.5: <bound method> = bound_method %.loc37_37.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc37_37.4: %Optional.deb = acquire_value %.loc37_37.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc37_37.5(%.loc37_37.4)
// CHECK:STDOUT:   %.loc37_37.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc37_37.6: bool = converted %Optional.HasValue.call, %.loc37_37.5
// CHECK:STDOUT:   if %.loc37_37.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc37_37.7: %Optional.Get.type.78b = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.f30) [concrete = constants.%Optional.Get.34a]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.78b = name_ref Get, %.loc37_37.7 [concrete = constants.%Optional.Get.34a]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc37_37.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.f30) [concrete = constants.%Optional.Get.specific_fn.ef0]
// CHECK:STDOUT:   %bound_method.loc37_37.6: <bound method> = bound_method %.loc37_37.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc37_37.8: ref %OverloadValueType = temporary_storage
// CHECK:STDOUT:   %.loc37_37.9: %Optional.deb = acquire_value %.loc37_37.2
// CHECK:STDOUT:   %Optional.Get.call: init %OverloadValueType to %.loc37_37.8 = call %bound_method.loc37_37.6(%.loc37_37.9)
// CHECK:STDOUT:   %.loc37_37.10: ref %OverloadValueType = temporary %.loc37_37.8, %Optional.Get.call
// CHECK:STDOUT:   %.loc37_37.11: %OverloadValueType = acquire_value %.loc37_37.10
// CHECK:STDOUT:   %.loc37_14: type = splice_block %OverloadValueType.ref [concrete = constants.%OverloadValueType] {
// CHECK:STDOUT:     %Cpp.ref.loc37: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %OverloadValueType.ref: type = name_ref OverloadValueType, imports.%OverloadValueType.decl [concrete = constants.%OverloadValueType]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %_: %OverloadValueType = wrapper_binding _, %.loc37_37.11
// CHECK:STDOUT:   %Destroy.facet.loc37_37.1: %Destroy.type = facet_value constants.%OverloadValueType, (constants.%custom_witness.0ab, constants.%DestroyImpl.impl_witness.005) [concrete = constants.%Destroy.facet.d31]
// CHECK:STDOUT:   %.loc37_37.12: %Destroy.type = converted constants.%OverloadValueType, %Destroy.facet.loc37_37.1 [concrete = constants.%Destroy.facet.d31]
// CHECK:STDOUT:   %Destroy.facet.loc37_37.2: %Destroy.type = facet_value constants.%OverloadValueType, (constants.%custom_witness.0ab, constants.%DestroyImpl.impl_witness.005) [concrete = constants.%Destroy.facet.d31]
// CHECK:STDOUT:   %.loc37_37.13: %Destroy.type = converted constants.%OverloadValueType, %Destroy.facet.loc37_37.2 [concrete = constants.%Destroy.facet.d31]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc37_37.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc37_37.10)
// CHECK:STDOUT:   %Destroy.facet.loc37_37.3: %Destroy.type = facet_value constants.%Optional.deb, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.33d) [concrete = constants.%Destroy.facet.0c5]
// CHECK:STDOUT:   %.loc37_37.14: %Destroy.type = converted constants.%Optional.deb, %Destroy.facet.loc37_37.3 [concrete = constants.%Destroy.facet.0c5]
// CHECK:STDOUT:   %Destroy.facet.loc37_37.4: %Destroy.type = facet_value constants.%Optional.deb, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.33d) [concrete = constants.%Destroy.facet.0c5]
// CHECK:STDOUT:   %.loc37_37.15: %Destroy.type = converted constants.%Optional.deb, %Destroy.facet.loc37_37.4 [concrete = constants.%Destroy.facet.0c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc37_37.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc37_37.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc37_37.5: %Destroy.type = facet_value constants.%Optional.deb, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.33d) [concrete = constants.%Destroy.facet.0c5]
// CHECK:STDOUT:   %.loc37_37.16: %Destroy.type = converted constants.%Optional.deb, %Destroy.facet.loc37_37.5 [concrete = constants.%Destroy.facet.0c5]
// CHECK:STDOUT:   %Destroy.facet.loc37_37.6: %Destroy.type = facet_value constants.%Optional.deb, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.33d) [concrete = constants.%Destroy.facet.0c5]
// CHECK:STDOUT:   %.loc37_37.17: %Destroy.type = converted constants.%Optional.deb, %Destroy.facet.loc37_37.6 [concrete = constants.%Destroy.facet.0c5]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc37_37.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc37_37.2)
// CHECK:STDOUT:   %Destroy.facet.loc37_37.7: %Destroy.type = facet_value constants.%tuple.type.e95, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.011) [concrete = constants.%Destroy.facet.cbb]
// CHECK:STDOUT:   %.loc37_37.18: %Destroy.type = converted constants.%tuple.type.e95, %Destroy.facet.loc37_37.7 [concrete = constants.%Destroy.facet.cbb]
// CHECK:STDOUT:   %Destroy.facet.loc37_37.8: %Destroy.type = facet_value constants.%tuple.type.e95, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.011) [concrete = constants.%Destroy.facet.cbb]
// CHECK:STDOUT:   %.loc37_37.19: %Destroy.type = converted constants.%tuple.type.e95, %Destroy.facet.loc37_37.8 [concrete = constants.%Destroy.facet.cbb]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc37_37.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc25_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc25_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc25_83.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.460
// CHECK:STDOUT:   %r.patt.loc25_81.2 => constants.%r.patt.36a
// CHECK:STDOUT:   %r.param_patt.loc25_76.2 => constants.%r.param_patt.9a2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.4bc) {
// CHECK:STDOUT:   %R.patt.loc25_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc25_17.1 => constants.%facet_value.4bc
// CHECK:STDOUT:   %R.as_type.loc25_83.1 => constants.%Range
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.23f
// CHECK:STDOUT:   %r.patt.loc25_81.2 => constants.%r.patt.b9f
// CHECK:STDOUT:   %r.param_patt.loc25_76.2 => constants.%r.param_patt.466
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc25 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.d64
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.387
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.702
// CHECK:STDOUT:   %.loc27_37.20 => constants.%.81c
// CHECK:STDOUT:   %impl.elem2.loc27_37.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.6e6
// CHECK:STDOUT:   %specific_impl_fn.loc27_37.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.cbb
// CHECK:STDOUT:   %as_type => constants.%tuple.type.e95
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.b2f
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.68d
// CHECK:STDOUT:   %.loc27_37.21 => constants.%.bad
// CHECK:STDOUT:   %impl.elem3.loc27_37.2 => constants.%T.as_type.as.Iterate.impl.Next.607
// CHECK:STDOUT:   %specific_impl_fn.loc27_37.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn
// CHECK:STDOUT:   %SelfDestruct.specific_fn.5 => constants.%SelfDestruct.specific_fn.e8b
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- adl_return_same_types.carbon = $adl_return_same_types
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.7f6: type = fn_type @Optional.Get, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.Get.d28: %Optional.Get.type.7f6 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.4b0: type = fn_type @Optional.HasValue, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.05f: %Optional.HasValue.type.4b0 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.6f0: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.74f: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.188: %T.as_type.as.OptionalStorage.impl.Get.type.74f = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.8aa: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.8ed: %T.as_type.as.OptionalStorage.impl.Has.type.8aa = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.695: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.39d: %T.as_type.as.OptionalStorage.impl.Some.type.695 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.38d: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.f46: %T.as_type.as.OptionalStorage.impl.None.type.38d = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.c3c: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.103: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.020: %Destroy.type = facet_value %DefaultOptionalStorage.6f0, (%SubobjectDestroy.lookup_impl_witness.c3c, %DestroyImpl.lookup_impl_witness.103) [symbolic]
// CHECK:STDOUT:   %N.586: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange.type: type = facet_type <@CppRange> [concrete]
// CHECK:STDOUT:   %.Self.ef5: %CppRange.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.28b: <witness> = lookup_impl_witness %.Self.ef5, @CppRangeForIterate [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.3c7: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.28b, element0 [symbolic_self]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.1aa: <witness> = lookup_impl_witness %impl.elem0.3c7, @CppUnsafeDeref [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.13e: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.1aa, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange_where.type.4d3: type = facet_type <@CppRange where %impl.elem0.13e impls @Copy> [concrete]
// CHECK:STDOUT:   %T.896: %CppRange_where.type.4d3 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.a7d: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.896) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.02f: %T.as_type.as.Iterate.impl.Next.type.a7d = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.e96: <witness> = lookup_impl_witness %T.896, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.7c1: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.e96, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.8d9: <witness> = lookup_impl_witness %impl.elem0.7c1, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.8fd: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.8d9, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.c0f: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.896) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.396: %T.as_type.as.Iterate.impl.NewCursor.type.c0f = struct_value () [symbolic]
// CHECK:STDOUT:   %impl.elem1.88a: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.e96, element1 [symbolic]
// CHECK:STDOUT:   %tuple.type.ac9: type = tuple_type (%impl.elem0.7c1, %impl.elem1.88a) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.217: <witness> = lookup_impl_witness %tuple.type.ac9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.b2e: <witness> = lookup_impl_witness %tuple.type.ac9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.59a: %Destroy.type = facet_value %tuple.type.ac9, (%SubobjectDestroy.lookup_impl_witness.217, %DestroyImpl.lookup_impl_witness.b2e) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.5cd: <witness> = lookup_impl_witness %impl.elem0.8fd, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.f40: <witness> = lookup_impl_witness %impl.elem0.8fd, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.467: <witness> = lookup_impl_witness %impl.elem0.8fd, @Copy [symbolic]
// CHECK:STDOUT:   %facet_value.692: %facet_type.130 = facet_value %impl.elem0.8fd, (%SubobjectDestroy.lookup_impl_witness.5cd, %DestroyImpl.lookup_impl_witness.f40, %Copy.lookup_impl_witness.467) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %f64.761: type = class_type @Float, @Float(%int_64) [concrete]
// CHECK:STDOUT:   %pattern_type.667: type = pattern_type %f64.761 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc20_53.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f67: %SubobjectDestroy.type = facet_value %f64.761, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.021: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f67) [concrete]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.type.750: type = fn_type @Float.as.Copy.impl.Op, @Float.as.Copy.impl(%N.586) [symbolic]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.037: %Float.as.Copy.impl.Op.type.750 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.d03: <witness> = impl_witness imports.%Copy.impl_witness_table.1dd, @Float.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %facet_value.4e2: %facet_type.130 = facet_value %f64.761, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.021, %Copy.impl_witness.d03) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.4e4: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.4e2> [concrete]
// CHECK:STDOUT:   %pattern_type.5fc5: type = pattern_type %Iterate_where.type.4e4 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.5fc5 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.4e4 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.2df: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt.5a9: %pattern_type.2df = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt.9a2: %pattern_type.2df = wrapper_binding_pattern r, %r.param_patt.5a9 [symbolic]
// CHECK:STDOUT:   %i.patt.f52: %pattern_type.667 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.f2c: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.006: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.f2c) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.132: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.006) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.0b0: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.006) [symbolic]
// CHECK:STDOUT:   %.971: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.132, %Iterate.facet.006 [symbolic]
// CHECK:STDOUT:   %impl.elem2.242: %.971 = impl_witness_access %Iterate.lookup_impl_witness.f2c, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.7b6: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.f2c, element1 [symbolic]
// CHECK:STDOUT:   %as_type.ea3: type = facet_access_type %impl.elem1.7b6 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.19f: <specific function> = specific_impl_function %impl.elem2.242, @Iterate.WithSelf.NewCursor(%Iterate.facet.006) [symbolic]
// CHECK:STDOUT:   %.3af: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.0b0, %Iterate.facet.006 [symbolic]
// CHECK:STDOUT:   %impl.elem3.d9c: %.3af = impl_witness_access %Iterate.lookup_impl_witness.f2c, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.2c7: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.4e2) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6ff: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.533, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.4e2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.b0b: %Destroy.type = facet_value %DefaultOptionalStorage.2c7, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.6ff) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.6ac: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.4e2) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.a29: %OptionalStorage.type = facet_value %f64.761, (%OptionalStorage.impl_witness.6ac) [concrete]
// CHECK:STDOUT:   %Optional.5b4: type = class_type @Optional, @Optional(%OptionalStorage.facet.a29) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.4b9: <specific function> = specific_impl_function %impl.elem3.d9c, @Iterate.WithSelf.Next(%Iterate.facet.006) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.77a: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.a29) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.ffa: %Optional.HasValue.type.77a = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.412: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.a29) [concrete]
// CHECK:STDOUT:   %Optional.Get.389: %Optional.Get.type.412 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.cbe: <specific function> = specific_function %Optional.HasValue.ffa, @Optional.HasValue(%OptionalStorage.facet.a29) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.02f: <specific function> = specific_function %Optional.Get.389, @Optional.Get(%OptionalStorage.facet.a29) [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.008: type = facet_type <@AddAssignWith, @AddAssignWith(%f64.761)> [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.type.271: type = fn_type @Float.as.AddAssignWith.impl.Op.1, @Float.as.AddAssignWith.impl.bf7(%N.586) [symbolic]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.8d5: %Float.as.AddAssignWith.impl.Op.type.271 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.a8d: <witness> = impl_witness imports.%AddAssignWith.impl_witness_table.e91, @Float.as.AddAssignWith.impl.bf7(%int_64) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.304: %AddAssignWith.type.008 = facet_value %f64.761, (%AddAssignWith.impl_witness.a8d) [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.57a: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%f64.761, %AddAssignWith.facet.304) [concrete]
// CHECK:STDOUT:   %.7df: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.57a, %AddAssignWith.facet.304 [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.type.064: type = fn_type @Float.as.AddAssignWith.impl.Op.1, @Float.as.AddAssignWith.impl.bf7(%int_64) [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.cb3: %Float.as.AddAssignWith.impl.Op.type.064 = struct_value () [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.specific_fn.c04: <specific function> = specific_function %Float.as.AddAssignWith.impl.Op.cb3, @Float.as.AddAssignWith.impl.Op.1(%int_64) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.10: type = fn_type @SubobjectDestroy.WithSelf.Op.loc24 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.10: %SubobjectDestroy.WithSelf.Op.type.2cb159.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.913: %SubobjectDestroy.type = facet_value %Optional.5b4, (%custom_witness.d60edf.10) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.8fe: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.913) [concrete]
// CHECK:STDOUT:   %Destroy.facet.083: %Destroy.type = facet_value %Optional.5b4, (%custom_witness.d60edf.10, %DestroyImpl.impl_witness.8fe) [concrete]
// CHECK:STDOUT:   %ConstRange: type = class_type @ConstRange [concrete]
// CHECK:STDOUT:   %pattern_type.025: type = pattern_type %ConstRange [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %Iterator: type = class_type @Iterator.1 [concrete]
// CHECK:STDOUT:   %Begin.type: type = fn_type @Begin [concrete]
// CHECK:STDOUT:   %Begin: %Begin.type = struct_value () [concrete]
// CHECK:STDOUT:   %End.type: type = fn_type @End [concrete]
// CHECK:STDOUT:   %End: %End.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.15b: <witness> = custom_witness (%Iterator, %Iterator, %Begin, %End), @CppRangeForIterate [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.f1d487.1: type = fn_type @Iterator.Op.1 [concrete]
// CHECK:STDOUT:   %Iterator.Op.92a776.1: %Iterator.Op.type.f1d487.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.8ef: <witness> = custom_witness (%Iterator.Op.92a776.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a7c: %SubobjectDestroy.type = facet_value %Iterator, (%custom_witness.8ef) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.604: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a7c) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.f1d487.2: type = fn_type @Iterator.Op.2 [concrete]
// CHECK:STDOUT:   %Iterator.Op.92a776.2: %Iterator.Op.type.f1d487.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.ed3: <witness> = custom_witness (%f64.761, %Iterator.Op.92a776.2), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.f1d487.3: type = fn_type @Iterator.Op.3 [concrete]
// CHECK:STDOUT:   %Iterator.Op.92a776.3: %Iterator.Op.type.f1d487.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.3a7: <witness> = custom_witness (%Iterator.Op.92a776.3), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type: type = fn_type @Equal [concrete]
// CHECK:STDOUT:   %Equal: %Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type: type = fn_type @NotEqual [concrete]
// CHECK:STDOUT:   %NotEqual: %NotEqual.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.499: <witness> = custom_witness (%Equal, %NotEqual), @EqWith, @EqWith(%Iterator) [concrete]
// CHECK:STDOUT:   %facet_value.bbe: %CppRange_where.type.4d3 = facet_value %ConstRange, (%custom_witness.8ef, %DestroyImpl.impl_witness.604, %custom_witness.d60edf.4, %DestroyImpl.impl_witness.021, %Copy.impl_witness.d03, %custom_witness.8ef, %DestroyImpl.impl_witness.604, %custom_witness.ed3, %custom_witness.3a7, %custom_witness.499, %custom_witness.15b) [concrete]
// CHECK:STDOUT:   %tuple.type.cb0: type = tuple_type (%Iterator, %Iterator) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.11: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.11: %SubobjectDestroy.WithSelf.Op.type.2cb159.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.11: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.11), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.cc6: %SubobjectDestroy.type = facet_value %tuple.type.cb0, (%custom_witness.d60edf.11) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.8f2: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.cc6) [concrete]
// CHECK:STDOUT:   %Destroy.facet.805: %Destroy.type = facet_value %tuple.type.cb0, (%custom_witness.d60edf.11, %DestroyImpl.impl_witness.8f2) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.7a6: <witness> = impl_witness imports.%Iterate.impl_witness_table.e41, @T.as_type.as.Iterate.impl(%facet_value.bbe) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.bc7: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.bbe) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.890: %T.as_type.as.Iterate.impl.NewCursor.type.bc7 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.afb: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.bbe) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.b70: %T.as_type.as.Iterate.impl.Next.type.afb = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.2ab: %Iterate_where.type.4e4 = facet_value %ConstRange, (%Iterate.impl_witness.7a6) [concrete]
// CHECK:STDOUT:   %r.param_patt.a73: %pattern_type.025 = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.0b5: %pattern_type.025 = wrapper_binding_pattern r, %r.param_patt.a73 [concrete]
// CHECK:STDOUT:   %Iterate.facet.148: %Iterate.type = facet_value %ConstRange, (%Iterate.impl_witness.7a6) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.2b6: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.148) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.abd: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.148) [concrete]
// CHECK:STDOUT:   %.764: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.2b6, %Iterate.facet.148 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.890, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.bbe) [concrete]
// CHECK:STDOUT:   %.d1d: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.abd, %Iterate.facet.148 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.b70, @T.as_type.as.Iterate.impl.Next(%facet_value.bbe) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.680: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.805) [concrete]
// CHECK:STDOUT:   %complete_type.e83: <witness> = complete_type_witness %tuple.type.cb0 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.d9a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.020)]
// CHECK:STDOUT:   %Core.import_ref.2e6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.38d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.f46)]
// CHECK:STDOUT:   %Core.import_ref.8049: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.695) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.39d)]
// CHECK:STDOUT:   %Core.import_ref.f49: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.8aa) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.8ed)]
// CHECK:STDOUT:   %Core.import_ref.c8c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.74f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.188)]
// CHECK:STDOUT:   %Core.import_ref.1cf3 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.f67 = impl_witness_table (%Core.import_ref.d9a, %Core.import_ref.2e6, %Core.import_ref.8049, %Core.import_ref.f49, %Core.import_ref.c8c, %Core.import_ref.1cf3), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.191: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.4b0) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.05f)]
// CHECK:STDOUT:   %Core.import_ref.6c47c: @Optional.%Optional.Get.type (%Optional.Get.type.7f6) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.d28)]
// CHECK:STDOUT:   %Core.import_ref.28a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.28a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.409: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.692)]
// CHECK:STDOUT:   %Core.import_ref.edb: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.59a)]
// CHECK:STDOUT:   %Core.import_ref.e2f: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.c0f) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.396)]
// CHECK:STDOUT:   %Core.import_ref.caf: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.a7d) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.02f)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.e41 = impl_witness_table (%Core.import_ref.409, %Core.import_ref.edb, %Core.import_ref.e2f, %Core.import_ref.caf), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.3ca: @Float.as.Copy.impl.%Float.as.Copy.impl.Op.type (%Float.as.Copy.impl.Op.type.750) = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, loaded [symbolic = @Float.as.Copy.impl.%Float.as.Copy.impl.Op (constants.%Float.as.Copy.impl.Op.037)]
// CHECK:STDOUT:   %Copy.impl_witness_table.1dd = impl_witness_table (%Core.import_ref.3ca), @Float.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cb3: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.533 = impl_witness_table (%Core.import_ref.cb3), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.f01f: @Float.as.AddAssignWith.impl.bf7.%Float.as.AddAssignWith.impl.Op.type (%Float.as.AddAssignWith.impl.Op.type.271) = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, loaded [symbolic = @Float.as.AddAssignWith.impl.bf7.%Float.as.AddAssignWith.impl.Op (constants.%Float.as.AddAssignWith.impl.Op.8d5)]
// CHECK:STDOUT:   %AddAssignWith.impl_witness_table.e91 = impl_witness_table (%Core.import_ref.f01f), @Float.as.AddAssignWith.impl.bf7 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc20_17.2: %Iterate_where.type.4e4) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc20_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.f2c)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc20_61.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.006)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.132)]
// CHECK:STDOUT:   %.loc24_19.17: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc24_19.17 (constants.%.971)]
// CHECK:STDOUT:   %impl.elem2.loc24_19.2: @TestIterate.%.loc24_19.17 (%.971) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc24_19.2 (constants.%impl.elem2.242)]
// CHECK:STDOUT:   %specific_impl_fn.loc24_19.3: <specific function> = specific_impl_function %impl.elem2.loc24_19.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc24_19.3 (constants.%specific_impl_fn.19f)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.0b0)]
// CHECK:STDOUT:   %.loc24_19.18: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc24_19.18 (constants.%.3af)]
// CHECK:STDOUT:   %impl.elem3.loc24_19.2: @TestIterate.%.loc24_19.18 (%.3af) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc24_19.2 (constants.%impl.elem3.d9c)]
// CHECK:STDOUT:   %specific_impl_fn.loc24_19.4: <specific function> = specific_impl_function %impl.elem3.loc24_19.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc24_19.4 (constants.%specific_impl_fn.4b9)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc20_61.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.667 = value_binding_pattern i [concrete = constants.%i.patt.f52]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc20_61.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc24_19.1: @TestIterate.%.loc24_19.17 (%.971) = impl_witness_access constants.%Iterate.lookup_impl_witness.f2c, element2 [symbolic = %impl.elem2.loc24_19.2 (constants.%impl.elem2.242)]
// CHECK:STDOUT:     %bound_method.loc24_19.1: <bound method> = bound_method %r.ref, %impl.elem2.loc24_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc24_19.1: <specific function> = specific_impl_function %impl.elem2.loc24_19.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.006) [symbolic = %specific_impl_fn.loc24_19.3 (constants.%specific_impl_fn.19f)]
// CHECK:STDOUT:     %bound_method.loc24_19.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc24_19.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.ea3) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.ea3) to %var = call %bound_method.loc24_19.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc24_19.1: @TestIterate.%.loc24_19.18 (%.3af) = impl_witness_access constants.%Iterate.lookup_impl_witness.f2c, element3 [symbolic = %impl.elem3.loc24_19.2 (constants.%impl.elem3.d9c)]
// CHECK:STDOUT:     %bound_method.loc24_19.3: <bound method> = bound_method %r.ref, %impl.elem3.loc24_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc24_19.2: <specific function> = specific_impl_function %impl.elem3.loc24_19.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.006) [symbolic = %specific_impl_fn.loc24_19.4 (constants.%specific_impl_fn.4b9)]
// CHECK:STDOUT:     %bound_method.loc24_19.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc24_19.2
// CHECK:STDOUT:     %.loc24_19.1: ref %Optional.5b4 = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.5b4 to %.loc24_19.1 = call %bound_method.loc24_19.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc24_19.2: ref %Optional.5b4 = temporary %.loc24_19.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc24_19.3: %Optional.HasValue.type.77a = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.a29) [concrete = constants.%Optional.HasValue.ffa]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.77a = name_ref HasValue, %.loc24_19.3 [concrete = constants.%Optional.HasValue.ffa]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc24_19.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.a29) [concrete = constants.%Optional.HasValue.specific_fn.cbe]
// CHECK:STDOUT:     %bound_method.loc24_19.5: <bound method> = bound_method %.loc24_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc24_19.4: %Optional.5b4 = acquire_value %.loc24_19.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc24_19.5(%.loc24_19.4)
// CHECK:STDOUT:     %.loc24_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc24_19.6: bool = converted %Optional.HasValue.call, %.loc24_19.5
// CHECK:STDOUT:     if %.loc24_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc24_19.7: %Optional.Get.type.412 = specific_constant imports.%Core.import_ref.6c47c, @Optional(constants.%OptionalStorage.facet.a29) [concrete = constants.%Optional.Get.389]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.412 = name_ref Get, %.loc24_19.7 [concrete = constants.%Optional.Get.389]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc24_19.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.a29) [concrete = constants.%Optional.Get.specific_fn.02f]
// CHECK:STDOUT:     %bound_method.loc24_19.6: <bound method> = bound_method %.loc24_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc24_19.8: %Optional.5b4 = acquire_value %.loc24_19.2
// CHECK:STDOUT:     %Optional.Get.call: init %f64.761 = call %bound_method.loc24_19.6(%.loc24_19.8)
// CHECK:STDOUT:     %.loc24_19.9: %f64.761 = value_of_initializer %Optional.Get.call
// CHECK:STDOUT:     %.loc24_19.10: %f64.761 = converted %Optional.Get.call, %.loc24_19.9
// CHECK:STDOUT:     %f64.loc24: type = type_literal constants.%f64.761 [concrete = constants.%f64.761]
// CHECK:STDOUT:     %i: %f64.761 = wrapper_binding i, %.loc24_19.10
// CHECK:STDOUT:     %sum.ref: ref %f64.761 = name_ref sum, %sum
// CHECK:STDOUT:     %i.ref: %f64.761 = name_ref i, %i
// CHECK:STDOUT:     %impl.elem0.loc25: %.7df = impl_witness_access constants.%AddAssignWith.impl_witness.a8d, element0 [concrete = constants.%Float.as.AddAssignWith.impl.Op.cb3]
// CHECK:STDOUT:     %bound_method.loc25_9.1: <bound method> = bound_method %sum.ref, %impl.elem0.loc25
// CHECK:STDOUT:     %specific_fn.loc25: <specific function> = specific_function %impl.elem0.loc25, @Float.as.AddAssignWith.impl.Op.1(constants.%int_64) [concrete = constants.%Float.as.AddAssignWith.impl.Op.specific_fn.c04]
// CHECK:STDOUT:     %bound_method.loc25_9.2: <bound method> = bound_method %sum.ref, %specific_fn.loc25
// CHECK:STDOUT:     %Float.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc25_9.2(%sum.ref, %i.ref)
// CHECK:STDOUT:     %Destroy.facet.loc24_19.1: %Destroy.type = facet_value constants.%Optional.5b4, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.8fe) [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:     %.loc24_19.11: %Destroy.type = converted constants.%Optional.5b4, %Destroy.facet.loc24_19.1 [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:     %Destroy.facet.loc24_19.2: %Destroy.type = facet_value constants.%Optional.5b4, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.8fe) [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:     %.loc24_19.12: %Destroy.type = converted constants.%Optional.5b4, %Destroy.facet.loc24_19.2 [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc24_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc24_19.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc24_19.3: %Destroy.type = facet_value constants.%Optional.5b4, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.8fe) [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:     %.loc24_19.13: %Destroy.type = converted constants.%Optional.5b4, %Destroy.facet.loc24_19.3 [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:     %Destroy.facet.loc24_19.4: %Destroy.type = facet_value constants.%Optional.5b4, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.8fe) [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:     %.loc24_19.14: %Destroy.type = converted constants.%Optional.5b4, %Destroy.facet.loc24_19.4 [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc24_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc24_19.2)
// CHECK:STDOUT:     %.loc24_19.15: %Destroy.type = converted constants.%as_type.ea3, constants.%impl.elem1.7b6 [symbolic = %impl.elem1 (constants.%impl.elem1.7b6)]
// CHECK:STDOUT:     %.loc24_19.16: %Destroy.type = converted constants.%as_type.ea3, constants.%impl.elem1.7b6 [symbolic = %impl.elem1 (constants.%impl.elem1.7b6)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc24_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24(%self.param: ref %Optional.5b4) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc24_19.1: ref %DefaultOptionalStorage.2c7 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc24_19.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.2c7, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.6ff) [concrete = constants.%Destroy.facet.b0b]
// CHECK:STDOUT:   %.loc24_19.2: %Destroy.type = converted constants.%DefaultOptionalStorage.2c7, %Destroy.facet.loc24_19.1 [concrete = constants.%Destroy.facet.b0b]
// CHECK:STDOUT:   %Destroy.facet.loc24_19.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.2c7, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.6ff) [concrete = constants.%Destroy.facet.b0b]
// CHECK:STDOUT:   %.loc24_19.3: %Destroy.type = converted constants.%DefaultOptionalStorage.2c7, %Destroy.facet.loc24_19.2 [concrete = constants.%Destroy.facet.b0b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc24_19.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestRangeFor(%c.param: %ConstRange) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt: %pattern_type.667 = value_binding_pattern i [concrete = constants.%i.patt.f52]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c.ref: %ConstRange = name_ref c, %c
// CHECK:STDOUT:   %impl.elem2: %.764 = impl_witness_access constants.%Iterate.impl_witness.7a6, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.890]
// CHECK:STDOUT:   %bound_method.loc38_19.1: <bound method> = bound_method %c.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc38_19.1: <specific function> = specific_function %impl.elem2, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.bbe) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc38_19.2: <bound method> = bound_method %c.ref, %specific_fn.loc38_19.1
// CHECK:STDOUT:   %var: ref %tuple.type.cb0 = var_storage invalid
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call: init %tuple.type.cb0 to %var = call %bound_method.loc38_19.2(%c.ref)
// CHECK:STDOUT:   assign %var, %T.as_type.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.d1d = impl_witness_access constants.%Iterate.impl_witness.7a6, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.b70]
// CHECK:STDOUT:   %bound_method.loc38_19.3: <bound method> = bound_method %c.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc38_19.2: <specific function> = specific_function %impl.elem3, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.bbe) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc38_19.4: <bound method> = bound_method %c.ref, %specific_fn.loc38_19.2
// CHECK:STDOUT:   %.loc38_19.1: ref %Optional.5b4 = temporary_storage
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call: init %Optional.5b4 to %.loc38_19.1 = call %bound_method.loc38_19.4(%c.ref, %var)
// CHECK:STDOUT:   %.loc38_19.2: ref %Optional.5b4 = temporary %.loc38_19.1, %T.as_type.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc38_19.3: %Optional.HasValue.type.77a = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.a29) [concrete = constants.%Optional.HasValue.ffa]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.77a = name_ref HasValue, %.loc38_19.3 [concrete = constants.%Optional.HasValue.ffa]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc38_19.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.a29) [concrete = constants.%Optional.HasValue.specific_fn.cbe]
// CHECK:STDOUT:   %bound_method.loc38_19.5: <bound method> = bound_method %.loc38_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc38_19.4: %Optional.5b4 = acquire_value %.loc38_19.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc38_19.5(%.loc38_19.4)
// CHECK:STDOUT:   %.loc38_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc38_19.6: bool = converted %Optional.HasValue.call, %.loc38_19.5
// CHECK:STDOUT:   if %.loc38_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc38_19.7: %Optional.Get.type.412 = specific_constant imports.%Core.import_ref.6c47c, @Optional(constants.%OptionalStorage.facet.a29) [concrete = constants.%Optional.Get.389]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.412 = name_ref Get, %.loc38_19.7 [concrete = constants.%Optional.Get.389]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc38_19.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.a29) [concrete = constants.%Optional.Get.specific_fn.02f]
// CHECK:STDOUT:   %bound_method.loc38_19.6: <bound method> = bound_method %.loc38_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc38_19.8: %Optional.5b4 = acquire_value %.loc38_19.2
// CHECK:STDOUT:   %Optional.Get.call: init %f64.761 = call %bound_method.loc38_19.6(%.loc38_19.8)
// CHECK:STDOUT:   %.loc38_19.9: %f64.761 = value_of_initializer %Optional.Get.call
// CHECK:STDOUT:   %.loc38_19.10: %f64.761 = converted %Optional.Get.call, %.loc38_19.9
// CHECK:STDOUT:   %f64.loc38: type = type_literal constants.%f64.761 [concrete = constants.%f64.761]
// CHECK:STDOUT:   %i: %f64.761 = wrapper_binding i, %.loc38_19.10
// CHECK:STDOUT:   %sum.ref: ref %f64.761 = name_ref sum, %sum
// CHECK:STDOUT:   %i.ref: %f64.761 = name_ref i, %i
// CHECK:STDOUT:   %impl.elem0.loc39: %.7df = impl_witness_access constants.%AddAssignWith.impl_witness.a8d, element0 [concrete = constants.%Float.as.AddAssignWith.impl.Op.cb3]
// CHECK:STDOUT:   %bound_method.loc39_9.1: <bound method> = bound_method %sum.ref, %impl.elem0.loc39
// CHECK:STDOUT:   %specific_fn.loc39: <specific function> = specific_function %impl.elem0.loc39, @Float.as.AddAssignWith.impl.Op.1(constants.%int_64) [concrete = constants.%Float.as.AddAssignWith.impl.Op.specific_fn.c04]
// CHECK:STDOUT:   %bound_method.loc39_9.2: <bound method> = bound_method %sum.ref, %specific_fn.loc39
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc39_9.2(%sum.ref, %i.ref)
// CHECK:STDOUT:   %Destroy.facet.loc38_19.1: %Destroy.type = facet_value constants.%Optional.5b4, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.8fe) [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:   %.loc38_19.11: %Destroy.type = converted constants.%Optional.5b4, %Destroy.facet.loc38_19.1 [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:   %Destroy.facet.loc38_19.2: %Destroy.type = facet_value constants.%Optional.5b4, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.8fe) [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:   %.loc38_19.12: %Destroy.type = converted constants.%Optional.5b4, %Destroy.facet.loc38_19.2 [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc38_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc38_19.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc38_19.3: %Destroy.type = facet_value constants.%Optional.5b4, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.8fe) [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:   %.loc38_19.13: %Destroy.type = converted constants.%Optional.5b4, %Destroy.facet.loc38_19.3 [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:   %Destroy.facet.loc38_19.4: %Destroy.type = facet_value constants.%Optional.5b4, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.8fe) [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:   %.loc38_19.14: %Destroy.type = converted constants.%Optional.5b4, %Destroy.facet.loc38_19.4 [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc38_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc38_19.2)
// CHECK:STDOUT:   %Destroy.facet.loc38_19.5: %Destroy.type = facet_value constants.%tuple.type.cb0, (constants.%custom_witness.d60edf.11, constants.%DestroyImpl.impl_witness.8f2) [concrete = constants.%Destroy.facet.805]
// CHECK:STDOUT:   %.loc38_19.15: %Destroy.type = converted constants.%tuple.type.cb0, %Destroy.facet.loc38_19.5 [concrete = constants.%Destroy.facet.805]
// CHECK:STDOUT:   %Destroy.facet.loc38_19.6: %Destroy.type = facet_value constants.%tuple.type.cb0, (constants.%custom_witness.d60edf.11, constants.%DestroyImpl.impl_witness.8f2) [concrete = constants.%Destroy.facet.805]
// CHECK:STDOUT:   %.loc38_19.16: %Destroy.type = converted constants.%tuple.type.cb0, %Destroy.facet.loc38_19.6 [concrete = constants.%Destroy.facet.805]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc38_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc20_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc20_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc20_61.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.2df
// CHECK:STDOUT:   %r.param_patt.loc20_59.2 => constants.%r.param_patt.5a9
// CHECK:STDOUT:   %r.patt.loc20_59.2 => constants.%r.patt.9a2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.2ab) {
// CHECK:STDOUT:   %R.patt.loc20_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc20_17.1 => constants.%facet_value.2ab
// CHECK:STDOUT:   %R.as_type.loc20_61.1 => constants.%ConstRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.025
// CHECK:STDOUT:   %r.param_patt.loc20_59.2 => constants.%r.param_patt.a73
// CHECK:STDOUT:   %r.patt.loc20_59.2 => constants.%r.patt.0b5
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc20 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.7a6
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.148
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.2b6
// CHECK:STDOUT:   %.loc24_19.17 => constants.%.764
// CHECK:STDOUT:   %impl.elem2.loc24_19.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.890
// CHECK:STDOUT:   %specific_impl_fn.loc24_19.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.805
// CHECK:STDOUT:   %as_type => constants.%tuple.type.cb0
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.e83
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.abd
// CHECK:STDOUT:   %.loc24_19.18 => constants.%.d1d
// CHECK:STDOUT:   %impl.elem3.loc24_19.2 => constants.%T.as_type.as.Iterate.impl.Next.b70
// CHECK:STDOUT:   %specific_impl_fn.loc24_19.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.680
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_todo_adl_returns_same_types_mutable.carbon = $fail_todo_adl_returns_same_types_mutable
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.7f6: type = fn_type @Optional.Get, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.Get.d28: %Optional.Get.type.7f6 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.4b0: type = fn_type @Optional.HasValue, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.05f: %Optional.HasValue.type.4b0 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.6f0: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.74f: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.188: %T.as_type.as.OptionalStorage.impl.Get.type.74f = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.8aa: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.8ed: %T.as_type.as.OptionalStorage.impl.Has.type.8aa = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.695: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.39d: %T.as_type.as.OptionalStorage.impl.Some.type.695 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.38d: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.f46: %T.as_type.as.OptionalStorage.impl.None.type.38d = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.c3c: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.103: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.020: %Destroy.type = facet_value %DefaultOptionalStorage.6f0, (%SubobjectDestroy.lookup_impl_witness.c3c, %DestroyImpl.lookup_impl_witness.103) [symbolic]
// CHECK:STDOUT:   %N.586: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange.type: type = facet_type <@CppRange> [concrete]
// CHECK:STDOUT:   %.Self.ef5: %CppRange.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.28b: <witness> = lookup_impl_witness %.Self.ef5, @CppRangeForIterate [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.3c7: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.28b, element0 [symbolic_self]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.1aa: <witness> = lookup_impl_witness %impl.elem0.3c7, @CppUnsafeDeref [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.13e: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.1aa, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange_where.type.4d3: type = facet_type <@CppRange where %impl.elem0.13e impls @Copy> [concrete]
// CHECK:STDOUT:   %T.896: %CppRange_where.type.4d3 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.a7d: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.896) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.02f: %T.as_type.as.Iterate.impl.Next.type.a7d = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.e96: <witness> = lookup_impl_witness %T.896, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.7c1: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.e96, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.8d9: <witness> = lookup_impl_witness %impl.elem0.7c1, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.8fd: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.8d9, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.c0f: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.896) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.396: %T.as_type.as.Iterate.impl.NewCursor.type.c0f = struct_value () [symbolic]
// CHECK:STDOUT:   %impl.elem1.88a: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.e96, element1 [symbolic]
// CHECK:STDOUT:   %tuple.type.ac9: type = tuple_type (%impl.elem0.7c1, %impl.elem1.88a) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.217: <witness> = lookup_impl_witness %tuple.type.ac9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.b2e: <witness> = lookup_impl_witness %tuple.type.ac9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.59a: %Destroy.type = facet_value %tuple.type.ac9, (%SubobjectDestroy.lookup_impl_witness.217, %DestroyImpl.lookup_impl_witness.b2e) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.5cd: <witness> = lookup_impl_witness %impl.elem0.8fd, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.f40: <witness> = lookup_impl_witness %impl.elem0.8fd, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.467: <witness> = lookup_impl_witness %impl.elem0.8fd, @Copy [symbolic]
// CHECK:STDOUT:   %facet_value.692: %facet_type.130 = facet_value %impl.elem0.8fd, (%SubobjectDestroy.lookup_impl_witness.5cd, %DestroyImpl.lookup_impl_witness.f40, %Copy.lookup_impl_witness.467) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %f64.761: type = class_type @Float, @Float(%int_64) [concrete]
// CHECK:STDOUT:   %pattern_type.667: type = pattern_type %f64.761 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc64_53.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f67: %SubobjectDestroy.type = facet_value %f64.761, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.021: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f67) [concrete]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.type.750: type = fn_type @Float.as.Copy.impl.Op, @Float.as.Copy.impl(%N.586) [symbolic]
// CHECK:STDOUT:   %Float.as.Copy.impl.Op.037: %Float.as.Copy.impl.Op.type.750 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.d03: <witness> = impl_witness imports.%Copy.impl_witness_table.1dd, @Float.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %facet_value.4e2: %facet_type.130 = facet_value %f64.761, (%custom_witness.d60edf.4, %DestroyImpl.impl_witness.021, %Copy.impl_witness.d03) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.4e4: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.4e2> [concrete]
// CHECK:STDOUT:   %pattern_type.5fc5: type = pattern_type %Iterate_where.type.4e4 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.5fc5 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.4e4 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.2df: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt.5a9: %pattern_type.2df = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt.9a2: %pattern_type.2df = wrapper_binding_pattern r, %r.param_patt.5a9 [symbolic]
// CHECK:STDOUT:   %i.patt.f52: %pattern_type.667 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.f2c: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.006: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.f2c) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.132: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.006) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.0b0: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.006) [symbolic]
// CHECK:STDOUT:   %.971: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.132, %Iterate.facet.006 [symbolic]
// CHECK:STDOUT:   %impl.elem2.242: %.971 = impl_witness_access %Iterate.lookup_impl_witness.f2c, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.7b6: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.f2c, element1 [symbolic]
// CHECK:STDOUT:   %as_type.ea3: type = facet_access_type %impl.elem1.7b6 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.19f: <specific function> = specific_impl_function %impl.elem2.242, @Iterate.WithSelf.NewCursor(%Iterate.facet.006) [symbolic]
// CHECK:STDOUT:   %.3af: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.0b0, %Iterate.facet.006 [symbolic]
// CHECK:STDOUT:   %impl.elem3.d9c: %.3af = impl_witness_access %Iterate.lookup_impl_witness.f2c, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.2c7: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.4e2) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6ff: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.533, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.4e2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.b0b: %Destroy.type = facet_value %DefaultOptionalStorage.2c7, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.6ff) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.6ac: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.4e2) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.a29: %OptionalStorage.type = facet_value %f64.761, (%OptionalStorage.impl_witness.6ac) [concrete]
// CHECK:STDOUT:   %Optional.5b4: type = class_type @Optional, @Optional(%OptionalStorage.facet.a29) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.4b9: <specific function> = specific_impl_function %impl.elem3.d9c, @Iterate.WithSelf.Next(%Iterate.facet.006) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.77a: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.a29) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.ffa: %Optional.HasValue.type.77a = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.412: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.a29) [concrete]
// CHECK:STDOUT:   %Optional.Get.389: %Optional.Get.type.412 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.cbe: <specific function> = specific_function %Optional.HasValue.ffa, @Optional.HasValue(%OptionalStorage.facet.a29) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.02f: <specific function> = specific_function %Optional.Get.389, @Optional.Get(%OptionalStorage.facet.a29) [concrete]
// CHECK:STDOUT:   %AddAssignWith.type.008: type = facet_type <@AddAssignWith, @AddAssignWith(%f64.761)> [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.type.271: type = fn_type @Float.as.AddAssignWith.impl.Op.1, @Float.as.AddAssignWith.impl.bf7(%N.586) [symbolic]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.8d5: %Float.as.AddAssignWith.impl.Op.type.271 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddAssignWith.impl_witness.a8d: <witness> = impl_witness imports.%AddAssignWith.impl_witness_table.e91, @Float.as.AddAssignWith.impl.bf7(%int_64) [concrete]
// CHECK:STDOUT:   %AddAssignWith.facet.304: %AddAssignWith.type.008 = facet_value %f64.761, (%AddAssignWith.impl_witness.a8d) [concrete]
// CHECK:STDOUT:   %AddAssignWith.WithSelf.Op.type.57a: type = fn_type @AddAssignWith.WithSelf.Op, @AddAssignWith.WithSelf(%f64.761, %AddAssignWith.facet.304) [concrete]
// CHECK:STDOUT:   %.7df: type = fn_type_with_self_type %AddAssignWith.WithSelf.Op.type.57a, %AddAssignWith.facet.304 [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.type.064: type = fn_type @Float.as.AddAssignWith.impl.Op.1, @Float.as.AddAssignWith.impl.bf7(%int_64) [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.cb3: %Float.as.AddAssignWith.impl.Op.type.064 = struct_value () [concrete]
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.specific_fn.c04: <specific function> = specific_function %Float.as.AddAssignWith.impl.Op.cb3, @Float.as.AddAssignWith.impl.Op.1(%int_64) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.10: type = fn_type @SubobjectDestroy.WithSelf.Op.loc68 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.10: %SubobjectDestroy.WithSelf.Op.type.2cb159.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.913: %SubobjectDestroy.type = facet_value %Optional.5b4, (%custom_witness.d60edf.10) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.8fe: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.913) [concrete]
// CHECK:STDOUT:   %Destroy.facet.083: %Destroy.type = facet_value %Optional.5b4, (%custom_witness.d60edf.10, %DestroyImpl.impl_witness.8fe) [concrete]
// CHECK:STDOUT:   %MutableRange: type = class_type @MutableRange [concrete]
// CHECK:STDOUT:   %pattern_type.992: type = pattern_type %MutableRange [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %Iterator: type = class_type @Iterator.1 [concrete]
// CHECK:STDOUT:   %Begin.type: type = fn_type @Begin [concrete]
// CHECK:STDOUT:   %Begin: %Begin.type = struct_value () [concrete]
// CHECK:STDOUT:   %End.type: type = fn_type @End [concrete]
// CHECK:STDOUT:   %End: %End.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.526: <witness> = custom_witness (%Iterator, %Iterator, %Begin, %End), @CppRangeForIterate [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.17a24c.1: type = fn_type @Iterator.Op.1 [concrete]
// CHECK:STDOUT:   %Iterator.Op.3660bf.1: %Iterator.Op.type.17a24c.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.49f: <witness> = custom_witness (%Iterator.Op.3660bf.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.211: %SubobjectDestroy.type = facet_value %Iterator, (%custom_witness.49f) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.004: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.211) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.17a24c.2: type = fn_type @Iterator.Op.2 [concrete]
// CHECK:STDOUT:   %Iterator.Op.3660bf.2: %Iterator.Op.type.17a24c.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.8bc: <witness> = custom_witness (%f64.761, %Iterator.Op.3660bf.2), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.17a24c.3: type = fn_type @Iterator.Op.3 [concrete]
// CHECK:STDOUT:   %Iterator.Op.3660bf.3: %Iterator.Op.type.17a24c.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b81: <witness> = custom_witness (%Iterator.Op.3660bf.3), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type: type = fn_type @Equal [concrete]
// CHECK:STDOUT:   %Equal: %Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type: type = fn_type @NotEqual [concrete]
// CHECK:STDOUT:   %NotEqual: %NotEqual.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b6f: <witness> = custom_witness (%Equal, %NotEqual), @EqWith, @EqWith(%Iterator) [concrete]
// CHECK:STDOUT:   %facet_value.c3c: %CppRange_where.type.4d3 = facet_value %MutableRange, (%custom_witness.49f, %DestroyImpl.impl_witness.004, %custom_witness.d60edf.4, %DestroyImpl.impl_witness.021, %Copy.impl_witness.d03, %custom_witness.49f, %DestroyImpl.impl_witness.004, %custom_witness.8bc, %custom_witness.b81, %custom_witness.b6f, %custom_witness.526) [concrete]
// CHECK:STDOUT:   %tuple.type.edd: type = tuple_type (%Iterator, %Iterator) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.11: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.11: %SubobjectDestroy.WithSelf.Op.type.2cb159.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.11: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.11), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.a56: %SubobjectDestroy.type = facet_value %tuple.type.edd, (%custom_witness.d60edf.11) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.eae: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.a56) [concrete]
// CHECK:STDOUT:   %Destroy.facet.3f2: %Destroy.type = facet_value %tuple.type.edd, (%custom_witness.d60edf.11, %DestroyImpl.impl_witness.eae) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.52d: <witness> = impl_witness imports.%Iterate.impl_witness_table.e41, @T.as_type.as.Iterate.impl(%facet_value.c3c) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.922: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.c3c) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.2c7: %T.as_type.as.Iterate.impl.NewCursor.type.922 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.31a: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.c3c) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.759: %T.as_type.as.Iterate.impl.Next.type.31a = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.fe1: %Iterate_where.type.4e4 = facet_value %MutableRange, (%Iterate.impl_witness.52d) [concrete]
// CHECK:STDOUT:   %r.param_patt.aeb: %pattern_type.992 = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.892: %pattern_type.992 = wrapper_binding_pattern r, %r.param_patt.aeb [concrete]
// CHECK:STDOUT:   %Iterate.facet.ac1: %Iterate.type = facet_value %MutableRange, (%Iterate.impl_witness.52d) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.be4: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.ac1) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.95f: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.ac1) [concrete]
// CHECK:STDOUT:   %.794: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.be4, %Iterate.facet.ac1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.2c7, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.c3c) [concrete]
// CHECK:STDOUT:   %.eca: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.95f, %Iterate.facet.ac1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.759, @T.as_type.as.Iterate.impl.Next(%facet_value.c3c) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.133: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.3f2) [concrete]
// CHECK:STDOUT:   %complete_type.2cb: <witness> = complete_type_witness %tuple.type.edd [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.d9a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.020)]
// CHECK:STDOUT:   %Core.import_ref.2e6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.38d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.f46)]
// CHECK:STDOUT:   %Core.import_ref.8049: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.695) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.39d)]
// CHECK:STDOUT:   %Core.import_ref.f49: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.8aa) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.8ed)]
// CHECK:STDOUT:   %Core.import_ref.c8c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.74f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.188)]
// CHECK:STDOUT:   %Core.import_ref.1cf3 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.f67 = impl_witness_table (%Core.import_ref.d9a, %Core.import_ref.2e6, %Core.import_ref.8049, %Core.import_ref.f49, %Core.import_ref.c8c, %Core.import_ref.1cf3), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.191: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.4b0) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.05f)]
// CHECK:STDOUT:   %Core.import_ref.6c47c: @Optional.%Optional.Get.type (%Optional.Get.type.7f6) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.d28)]
// CHECK:STDOUT:   %Core.import_ref.28a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.28a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.409: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.692)]
// CHECK:STDOUT:   %Core.import_ref.edb: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.59a)]
// CHECK:STDOUT:   %Core.import_ref.e2f: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.c0f) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.396)]
// CHECK:STDOUT:   %Core.import_ref.caf: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.a7d) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.02f)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.e41 = impl_witness_table (%Core.import_ref.409, %Core.import_ref.edb, %Core.import_ref.e2f, %Core.import_ref.caf), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.3ca: @Float.as.Copy.impl.%Float.as.Copy.impl.Op.type (%Float.as.Copy.impl.Op.type.750) = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, loaded [symbolic = @Float.as.Copy.impl.%Float.as.Copy.impl.Op (constants.%Float.as.Copy.impl.Op.037)]
// CHECK:STDOUT:   %Copy.impl_witness_table.1dd = impl_witness_table (%Core.import_ref.3ca), @Float.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.cb3: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.533 = impl_witness_table (%Core.import_ref.cb3), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.f01f: @Float.as.AddAssignWith.impl.bf7.%Float.as.AddAssignWith.impl.Op.type (%Float.as.AddAssignWith.impl.Op.type.271) = import_ref Core//prelude/types/float, loc{{\d+_\d+}}, loaded [symbolic = @Float.as.AddAssignWith.impl.bf7.%Float.as.AddAssignWith.impl.Op (constants.%Float.as.AddAssignWith.impl.Op.8d5)]
// CHECK:STDOUT:   %AddAssignWith.impl_witness_table.e91 = impl_witness_table (%Core.import_ref.f01f), @Float.as.AddAssignWith.impl.bf7 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc64_17.2: %Iterate_where.type.4e4) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc64_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.f2c)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc64_61.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.006)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.132)]
// CHECK:STDOUT:   %.loc68_19.17: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc68_19.17 (constants.%.971)]
// CHECK:STDOUT:   %impl.elem2.loc68_19.2: @TestIterate.%.loc68_19.17 (%.971) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc68_19.2 (constants.%impl.elem2.242)]
// CHECK:STDOUT:   %specific_impl_fn.loc68_19.3: <specific function> = specific_impl_function %impl.elem2.loc68_19.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc68_19.3 (constants.%specific_impl_fn.19f)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.0b0)]
// CHECK:STDOUT:   %.loc68_19.18: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc68_19.18 (constants.%.3af)]
// CHECK:STDOUT:   %impl.elem3.loc68_19.2: @TestIterate.%.loc68_19.18 (%.3af) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc68_19.2 (constants.%impl.elem3.d9c)]
// CHECK:STDOUT:   %specific_impl_fn.loc68_19.4: <specific function> = specific_impl_function %impl.elem3.loc68_19.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc68_19.4 (constants.%specific_impl_fn.4b9)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc64_61.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.667 = value_binding_pattern i [concrete = constants.%i.patt.f52]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc64_61.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc68_19.1: @TestIterate.%.loc68_19.17 (%.971) = impl_witness_access constants.%Iterate.lookup_impl_witness.f2c, element2 [symbolic = %impl.elem2.loc68_19.2 (constants.%impl.elem2.242)]
// CHECK:STDOUT:     %bound_method.loc68_19.1: <bound method> = bound_method %r.ref, %impl.elem2.loc68_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc68_19.1: <specific function> = specific_impl_function %impl.elem2.loc68_19.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.006) [symbolic = %specific_impl_fn.loc68_19.3 (constants.%specific_impl_fn.19f)]
// CHECK:STDOUT:     %bound_method.loc68_19.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc68_19.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.ea3) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.ea3) to %var = call %bound_method.loc68_19.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc68_19.1: @TestIterate.%.loc68_19.18 (%.3af) = impl_witness_access constants.%Iterate.lookup_impl_witness.f2c, element3 [symbolic = %impl.elem3.loc68_19.2 (constants.%impl.elem3.d9c)]
// CHECK:STDOUT:     %bound_method.loc68_19.3: <bound method> = bound_method %r.ref, %impl.elem3.loc68_19.1
// CHECK:STDOUT:     %specific_impl_fn.loc68_19.2: <specific function> = specific_impl_function %impl.elem3.loc68_19.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.006) [symbolic = %specific_impl_fn.loc68_19.4 (constants.%specific_impl_fn.4b9)]
// CHECK:STDOUT:     %bound_method.loc68_19.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc68_19.2
// CHECK:STDOUT:     %.loc68_19.1: ref %Optional.5b4 = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.5b4 to %.loc68_19.1 = call %bound_method.loc68_19.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc68_19.2: ref %Optional.5b4 = temporary %.loc68_19.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc68_19.3: %Optional.HasValue.type.77a = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.a29) [concrete = constants.%Optional.HasValue.ffa]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.77a = name_ref HasValue, %.loc68_19.3 [concrete = constants.%Optional.HasValue.ffa]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc68_19.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.a29) [concrete = constants.%Optional.HasValue.specific_fn.cbe]
// CHECK:STDOUT:     %bound_method.loc68_19.5: <bound method> = bound_method %.loc68_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc68_19.4: %Optional.5b4 = acquire_value %.loc68_19.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc68_19.5(%.loc68_19.4)
// CHECK:STDOUT:     %.loc68_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc68_19.6: bool = converted %Optional.HasValue.call, %.loc68_19.5
// CHECK:STDOUT:     if %.loc68_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc68_19.7: %Optional.Get.type.412 = specific_constant imports.%Core.import_ref.6c47c, @Optional(constants.%OptionalStorage.facet.a29) [concrete = constants.%Optional.Get.389]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.412 = name_ref Get, %.loc68_19.7 [concrete = constants.%Optional.Get.389]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc68_19.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.a29) [concrete = constants.%Optional.Get.specific_fn.02f]
// CHECK:STDOUT:     %bound_method.loc68_19.6: <bound method> = bound_method %.loc68_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc68_19.8: %Optional.5b4 = acquire_value %.loc68_19.2
// CHECK:STDOUT:     %Optional.Get.call: init %f64.761 = call %bound_method.loc68_19.6(%.loc68_19.8)
// CHECK:STDOUT:     %.loc68_19.9: %f64.761 = value_of_initializer %Optional.Get.call
// CHECK:STDOUT:     %.loc68_19.10: %f64.761 = converted %Optional.Get.call, %.loc68_19.9
// CHECK:STDOUT:     %f64.loc68: type = type_literal constants.%f64.761 [concrete = constants.%f64.761]
// CHECK:STDOUT:     %i: %f64.761 = wrapper_binding i, %.loc68_19.10
// CHECK:STDOUT:     %sum.ref: ref %f64.761 = name_ref sum, %sum
// CHECK:STDOUT:     %i.ref: %f64.761 = name_ref i, %i
// CHECK:STDOUT:     %impl.elem0.loc69: %.7df = impl_witness_access constants.%AddAssignWith.impl_witness.a8d, element0 [concrete = constants.%Float.as.AddAssignWith.impl.Op.cb3]
// CHECK:STDOUT:     %bound_method.loc69_9.1: <bound method> = bound_method %sum.ref, %impl.elem0.loc69
// CHECK:STDOUT:     %specific_fn.loc69: <specific function> = specific_function %impl.elem0.loc69, @Float.as.AddAssignWith.impl.Op.1(constants.%int_64) [concrete = constants.%Float.as.AddAssignWith.impl.Op.specific_fn.c04]
// CHECK:STDOUT:     %bound_method.loc69_9.2: <bound method> = bound_method %sum.ref, %specific_fn.loc69
// CHECK:STDOUT:     %Float.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc69_9.2(%sum.ref, %i.ref)
// CHECK:STDOUT:     %Destroy.facet.loc68_19.1: %Destroy.type = facet_value constants.%Optional.5b4, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.8fe) [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:     %.loc68_19.11: %Destroy.type = converted constants.%Optional.5b4, %Destroy.facet.loc68_19.1 [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:     %Destroy.facet.loc68_19.2: %Destroy.type = facet_value constants.%Optional.5b4, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.8fe) [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:     %.loc68_19.12: %Destroy.type = converted constants.%Optional.5b4, %Destroy.facet.loc68_19.2 [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc68_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc68_19.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc68_19.3: %Destroy.type = facet_value constants.%Optional.5b4, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.8fe) [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:     %.loc68_19.13: %Destroy.type = converted constants.%Optional.5b4, %Destroy.facet.loc68_19.3 [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:     %Destroy.facet.loc68_19.4: %Destroy.type = facet_value constants.%Optional.5b4, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.8fe) [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:     %.loc68_19.14: %Destroy.type = converted constants.%Optional.5b4, %Destroy.facet.loc68_19.4 [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc68_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc68_19.2)
// CHECK:STDOUT:     %.loc68_19.15: %Destroy.type = converted constants.%as_type.ea3, constants.%impl.elem1.7b6 [symbolic = %impl.elem1 (constants.%impl.elem1.7b6)]
// CHECK:STDOUT:     %.loc68_19.16: %Destroy.type = converted constants.%as_type.ea3, constants.%impl.elem1.7b6 [symbolic = %impl.elem1 (constants.%impl.elem1.7b6)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc68_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc68(%self.param: ref %Optional.5b4) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc68_19.1: ref %DefaultOptionalStorage.2c7 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc68_19.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.2c7, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.6ff) [concrete = constants.%Destroy.facet.b0b]
// CHECK:STDOUT:   %.loc68_19.2: %Destroy.type = converted constants.%DefaultOptionalStorage.2c7, %Destroy.facet.loc68_19.1 [concrete = constants.%Destroy.facet.b0b]
// CHECK:STDOUT:   %Destroy.facet.loc68_19.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.2c7, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.6ff) [concrete = constants.%Destroy.facet.b0b]
// CHECK:STDOUT:   %.loc68_19.3: %Destroy.type = converted constants.%DefaultOptionalStorage.2c7, %Destroy.facet.loc68_19.2 [concrete = constants.%Destroy.facet.b0b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc68_19.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestRangeFor(%m.param: ref %MutableRange) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt: %pattern_type.667 = value_binding_pattern i [concrete = constants.%i.patt.f52]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %m.ref: ref %MutableRange = name_ref m, %m
// CHECK:STDOUT:   %impl.elem2: %.794 = impl_witness_access constants.%Iterate.impl_witness.52d, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.2c7]
// CHECK:STDOUT:   %bound_method.loc82_19.1: <bound method> = bound_method %m.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc82_19.1: <specific function> = specific_function %impl.elem2, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.c3c) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc82_19.2: <bound method> = bound_method %m.ref, %specific_fn.loc82_19.1
// CHECK:STDOUT:   %var: ref %tuple.type.edd = var_storage invalid
// CHECK:STDOUT:   %.loc82_18.1: %MutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call: init %tuple.type.edd to %var = call %bound_method.loc82_19.2(%.loc82_18.1)
// CHECK:STDOUT:   assign %var, %T.as_type.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.eca = impl_witness_access constants.%Iterate.impl_witness.52d, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.759]
// CHECK:STDOUT:   %bound_method.loc82_19.3: <bound method> = bound_method %m.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc82_19.2: <specific function> = specific_function %impl.elem3, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.c3c) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc82_19.4: <bound method> = bound_method %m.ref, %specific_fn.loc82_19.2
// CHECK:STDOUT:   %.loc82_19.1: ref %Optional.5b4 = temporary_storage
// CHECK:STDOUT:   %.loc82_18.2: %MutableRange = acquire_value %m.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call: init %Optional.5b4 to %.loc82_19.1 = call %bound_method.loc82_19.4(%.loc82_18.2, %var)
// CHECK:STDOUT:   %.loc82_19.2: ref %Optional.5b4 = temporary %.loc82_19.1, %T.as_type.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc82_19.3: %Optional.HasValue.type.77a = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.a29) [concrete = constants.%Optional.HasValue.ffa]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.77a = name_ref HasValue, %.loc82_19.3 [concrete = constants.%Optional.HasValue.ffa]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc82_19.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.a29) [concrete = constants.%Optional.HasValue.specific_fn.cbe]
// CHECK:STDOUT:   %bound_method.loc82_19.5: <bound method> = bound_method %.loc82_19.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc82_19.4: %Optional.5b4 = acquire_value %.loc82_19.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc82_19.5(%.loc82_19.4)
// CHECK:STDOUT:   %.loc82_19.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc82_19.6: bool = converted %Optional.HasValue.call, %.loc82_19.5
// CHECK:STDOUT:   if %.loc82_19.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc82_19.7: %Optional.Get.type.412 = specific_constant imports.%Core.import_ref.6c47c, @Optional(constants.%OptionalStorage.facet.a29) [concrete = constants.%Optional.Get.389]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.412 = name_ref Get, %.loc82_19.7 [concrete = constants.%Optional.Get.389]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc82_19.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.a29) [concrete = constants.%Optional.Get.specific_fn.02f]
// CHECK:STDOUT:   %bound_method.loc82_19.6: <bound method> = bound_method %.loc82_19.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc82_19.8: %Optional.5b4 = acquire_value %.loc82_19.2
// CHECK:STDOUT:   %Optional.Get.call: init %f64.761 = call %bound_method.loc82_19.6(%.loc82_19.8)
// CHECK:STDOUT:   %.loc82_19.9: %f64.761 = value_of_initializer %Optional.Get.call
// CHECK:STDOUT:   %.loc82_19.10: %f64.761 = converted %Optional.Get.call, %.loc82_19.9
// CHECK:STDOUT:   %f64.loc82: type = type_literal constants.%f64.761 [concrete = constants.%f64.761]
// CHECK:STDOUT:   %i: %f64.761 = wrapper_binding i, %.loc82_19.10
// CHECK:STDOUT:   %sum.ref: ref %f64.761 = name_ref sum, %sum
// CHECK:STDOUT:   %i.ref: %f64.761 = name_ref i, %i
// CHECK:STDOUT:   %impl.elem0.loc83: %.7df = impl_witness_access constants.%AddAssignWith.impl_witness.a8d, element0 [concrete = constants.%Float.as.AddAssignWith.impl.Op.cb3]
// CHECK:STDOUT:   %bound_method.loc83_9.1: <bound method> = bound_method %sum.ref, %impl.elem0.loc83
// CHECK:STDOUT:   %specific_fn.loc83: <specific function> = specific_function %impl.elem0.loc83, @Float.as.AddAssignWith.impl.Op.1(constants.%int_64) [concrete = constants.%Float.as.AddAssignWith.impl.Op.specific_fn.c04]
// CHECK:STDOUT:   %bound_method.loc83_9.2: <bound method> = bound_method %sum.ref, %specific_fn.loc83
// CHECK:STDOUT:   %Float.as.AddAssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc83_9.2(%sum.ref, %i.ref)
// CHECK:STDOUT:   %Destroy.facet.loc82_19.1: %Destroy.type = facet_value constants.%Optional.5b4, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.8fe) [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:   %.loc82_19.11: %Destroy.type = converted constants.%Optional.5b4, %Destroy.facet.loc82_19.1 [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:   %Destroy.facet.loc82_19.2: %Destroy.type = facet_value constants.%Optional.5b4, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.8fe) [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:   %.loc82_19.12: %Destroy.type = converted constants.%Optional.5b4, %Destroy.facet.loc82_19.2 [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc82_19.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc82_19.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc82_19.3: %Destroy.type = facet_value constants.%Optional.5b4, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.8fe) [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:   %.loc82_19.13: %Destroy.type = converted constants.%Optional.5b4, %Destroy.facet.loc82_19.3 [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:   %Destroy.facet.loc82_19.4: %Destroy.type = facet_value constants.%Optional.5b4, (constants.%custom_witness.d60edf.10, constants.%DestroyImpl.impl_witness.8fe) [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:   %.loc82_19.14: %Destroy.type = converted constants.%Optional.5b4, %Destroy.facet.loc82_19.4 [concrete = constants.%Destroy.facet.083]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc82_19.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc82_19.2)
// CHECK:STDOUT:   %Destroy.facet.loc82_19.5: %Destroy.type = facet_value constants.%tuple.type.edd, (constants.%custom_witness.d60edf.11, constants.%DestroyImpl.impl_witness.eae) [concrete = constants.%Destroy.facet.3f2]
// CHECK:STDOUT:   %.loc82_19.15: %Destroy.type = converted constants.%tuple.type.edd, %Destroy.facet.loc82_19.5 [concrete = constants.%Destroy.facet.3f2]
// CHECK:STDOUT:   %Destroy.facet.loc82_19.6: %Destroy.type = facet_value constants.%tuple.type.edd, (constants.%custom_witness.d60edf.11, constants.%DestroyImpl.impl_witness.eae) [concrete = constants.%Destroy.facet.3f2]
// CHECK:STDOUT:   %.loc82_19.16: %Destroy.type = converted constants.%tuple.type.edd, %Destroy.facet.loc82_19.6 [concrete = constants.%Destroy.facet.3f2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc82_19.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc64_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc64_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc64_61.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.2df
// CHECK:STDOUT:   %r.param_patt.loc64_59.2 => constants.%r.param_patt.5a9
// CHECK:STDOUT:   %r.patt.loc64_59.2 => constants.%r.patt.9a2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.fe1) {
// CHECK:STDOUT:   %R.patt.loc64_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc64_17.1 => constants.%facet_value.fe1
// CHECK:STDOUT:   %R.as_type.loc64_61.1 => constants.%MutableRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.992
// CHECK:STDOUT:   %r.param_patt.loc64_59.2 => constants.%r.param_patt.aeb
// CHECK:STDOUT:   %r.patt.loc64_59.2 => constants.%r.patt.892
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc64 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.52d
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.ac1
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.be4
// CHECK:STDOUT:   %.loc68_19.17 => constants.%.794
// CHECK:STDOUT:   %impl.elem2.loc68_19.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.2c7
// CHECK:STDOUT:   %specific_impl_fn.loc68_19.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.3f2
// CHECK:STDOUT:   %as_type => constants.%tuple.type.edd
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.2cb
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.95f
// CHECK:STDOUT:   %.loc68_19.18 => constants.%.eca
// CHECK:STDOUT:   %impl.elem3.loc68_19.2 => constants.%T.as_type.as.Iterate.impl.Next.759
// CHECK:STDOUT:   %specific_impl_fn.loc68_19.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn
// CHECK:STDOUT:   %SelfDestruct.specific_fn.4 => constants.%SelfDestruct.specific_fn.133
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- adl_returns_different_types.carbon = $adl_returns_different_types
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.7f6: type = fn_type @Optional.Get, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.Get.d28: %Optional.Get.type.7f6 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.4b0: type = fn_type @Optional.HasValue, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.05f: %Optional.HasValue.type.4b0 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.6f0: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.74f: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.188: %T.as_type.as.OptionalStorage.impl.Get.type.74f = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.8aa: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.8ed: %T.as_type.as.OptionalStorage.impl.Has.type.8aa = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.695: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.39d: %T.as_type.as.OptionalStorage.impl.Some.type.695 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.38d: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.f46: %T.as_type.as.OptionalStorage.impl.None.type.38d = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.c3c: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.103: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.020: %Destroy.type = facet_value %DefaultOptionalStorage.6f0, (%SubobjectDestroy.lookup_impl_witness.c3c, %DestroyImpl.lookup_impl_witness.103) [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange.type: type = facet_type <@CppRange> [concrete]
// CHECK:STDOUT:   %.Self.ef5: %CppRange.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.28b: <witness> = lookup_impl_witness %.Self.ef5, @CppRangeForIterate [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.3c7: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.28b, element0 [symbolic_self]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.1aa: <witness> = lookup_impl_witness %impl.elem0.3c7, @CppUnsafeDeref [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.13e: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.1aa, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange_where.type.4d3: type = facet_type <@CppRange where %impl.elem0.13e impls @Copy> [concrete]
// CHECK:STDOUT:   %T.896: %CppRange_where.type.4d3 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.a7d: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.896) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.02f: %T.as_type.as.Iterate.impl.Next.type.a7d = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.e96: <witness> = lookup_impl_witness %T.896, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.7c1: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.e96, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.8d9: <witness> = lookup_impl_witness %impl.elem0.7c1, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.8fd: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.8d9, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.c0f: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.896) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.396: %T.as_type.as.Iterate.impl.NewCursor.type.c0f = struct_value () [symbolic]
// CHECK:STDOUT:   %impl.elem1.88a: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.e96, element1 [symbolic]
// CHECK:STDOUT:   %tuple.type.ac9: type = tuple_type (%impl.elem0.7c1, %impl.elem1.88a) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.217: <witness> = lookup_impl_witness %tuple.type.ac9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.b2e: <witness> = lookup_impl_witness %tuple.type.ac9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.59a: %Destroy.type = facet_value %tuple.type.ac9, (%SubobjectDestroy.lookup_impl_witness.217, %DestroyImpl.lookup_impl_witness.b2e) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.5cd: <witness> = lookup_impl_witness %impl.elem0.8fd, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.f40: <witness> = lookup_impl_witness %impl.elem0.8fd, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.467: <witness> = lookup_impl_witness %impl.elem0.8fd, @Copy [symbolic]
// CHECK:STDOUT:   %facet_value.692: %facet_type.130 = facet_value %impl.elem0.8fd, (%SubobjectDestroy.lookup_impl_witness.5cd, %DestroyImpl.lookup_impl_witness.f40, %Copy.lookup_impl_witness.467) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %ValueType: type = class_type @ValueType [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %pattern_type.c43: type = pattern_type %ValueType [concrete]
// CHECK:STDOUT:   %ValueType.Op.type.e8b65f.1: type = fn_type @ValueType.Op.1 [concrete]
// CHECK:STDOUT:   %ValueType.Op.70766f.1: %ValueType.Op.type.e8b65f.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.42c: <witness> = custom_witness (%ValueType.Op.70766f.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f05: %SubobjectDestroy.type = facet_value %ValueType, (%custom_witness.42c) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.a7a: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f05) [concrete]
// CHECK:STDOUT:   %const.dd6: type = const_type %ValueType [concrete]
// CHECK:STDOUT:   %ptr.69c: type = ptr_type %const.dd6 [concrete]
// CHECK:STDOUT:   %ptr.233: type = ptr_type %ValueType [concrete]
// CHECK:STDOUT:   %ValueType.Op.type.e8b65f.2: type = fn_type @ValueType.Op.2 [concrete]
// CHECK:STDOUT:   %ValueType.Op.70766f.2: %ValueType.Op.type.e8b65f.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b11: <witness> = custom_witness (%ValueType.Op.70766f.2), @Copy [concrete]
// CHECK:STDOUT:   %facet_value.f2d: %facet_type.130 = facet_value %ValueType, (%custom_witness.42c, %DestroyImpl.impl_witness.a7a, %custom_witness.b11) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.a79: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.f2d> [concrete]
// CHECK:STDOUT:   %pattern_type.f7f: type = pattern_type %Iterate_where.type.a79 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.f7f = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.a79 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.83a: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt.d2a: %pattern_type.83a = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt.c31: %pattern_type.83a = wrapper_binding_pattern r, %r.param_patt.d2a [symbolic]
// CHECK:STDOUT:   %i.patt.7b3: %pattern_type.c43 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.1f0: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.ef1: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.1f0) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.473: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.ef1) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.441: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.ef1) [symbolic]
// CHECK:STDOUT:   %.cc1b: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.473, %Iterate.facet.ef1 [symbolic]
// CHECK:STDOUT:   %impl.elem2.5dd: %.cc1b = impl_witness_access %Iterate.lookup_impl_witness.1f0, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.9af: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.1f0, element1 [symbolic]
// CHECK:STDOUT:   %as_type.827: type = facet_access_type %impl.elem1.9af [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.b9c: <specific function> = specific_impl_function %impl.elem2.5dd, @Iterate.WithSelf.NewCursor(%Iterate.facet.ef1) [symbolic]
// CHECK:STDOUT:   %.05a: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.441, %Iterate.facet.ef1 [symbolic]
// CHECK:STDOUT:   %impl.elem3.215: %.05a = impl_witness_access %Iterate.lookup_impl_witness.1f0, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.32e: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.f2d) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.01f: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.533, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.f2d) [concrete]
// CHECK:STDOUT:   %Destroy.facet.93b: %Destroy.type = facet_value %ValueType, (%custom_witness.42c, %DestroyImpl.impl_witness.a7a) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.e56: %Destroy.type = facet_value %DefaultOptionalStorage.32e, (%custom_witness.d60edf.7, %DestroyImpl.impl_witness.01f) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.7df: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.f2d) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.d2e: %OptionalStorage.type = facet_value %ValueType, (%OptionalStorage.impl_witness.7df) [concrete]
// CHECK:STDOUT:   %Optional.2ad: type = class_type @Optional, @Optional(%OptionalStorage.facet.d2e) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.b9a: <specific function> = specific_impl_function %impl.elem3.215, @Iterate.WithSelf.Next(%Iterate.facet.ef1) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.e66: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.d2e) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.c7d: %Optional.HasValue.type.e66 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.509: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.d2e) [concrete]
// CHECK:STDOUT:   %Optional.Get.cfb: %Optional.Get.type.509 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.869: <specific function> = specific_function %Optional.HasValue.c7d, @Optional.HasValue(%OptionalStorage.facet.d2e) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.29a: <specific function> = specific_function %Optional.Get.cfb, @Optional.Get(%OptionalStorage.facet.d2e) [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.type: type = fn_type @operator_PlusEqual__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk: %operator_PlusEqual__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc31 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.433: %SubobjectDestroy.type = facet_value %Optional.2ad, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.85f: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.433) [concrete]
// CHECK:STDOUT:   %Destroy.facet.f11: %Destroy.type = facet_value %Optional.2ad, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.85f) [concrete]
// CHECK:STDOUT:   %ConstRange: type = class_type @ConstRange [concrete]
// CHECK:STDOUT:   %pattern_type.c1d: type = pattern_type %ConstRange [concrete]
// CHECK:STDOUT:   %Iterator: type = class_type @Iterator.1 [concrete]
// CHECK:STDOUT:   %Sentinel: type = class_type @Sentinel.1 [concrete]
// CHECK:STDOUT:   %Begin.type: type = fn_type @Begin [concrete]
// CHECK:STDOUT:   %Begin: %Begin.type = struct_value () [concrete]
// CHECK:STDOUT:   %End.type: type = fn_type @End [concrete]
// CHECK:STDOUT:   %End: %End.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.db4: <witness> = custom_witness (%Iterator, %Sentinel, %Begin, %End), @CppRangeForIterate [concrete]
// CHECK:STDOUT:   %Sentinel.Op.type: type = fn_type @Sentinel.Op [concrete]
// CHECK:STDOUT:   %Sentinel.Op: %Sentinel.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.280: <witness> = custom_witness (%Sentinel.Op), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.636: %SubobjectDestroy.type = facet_value %Sentinel, (%custom_witness.280) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e18: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.636) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.1ddfc7.1: type = fn_type @Iterator.Op.1 [concrete]
// CHECK:STDOUT:   %Iterator.Op.99145f.1: %Iterator.Op.type.1ddfc7.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d25: <witness> = custom_witness (%ValueType, %Iterator.Op.99145f.1), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.1ddfc7.2: type = fn_type @Iterator.Op.2 [concrete]
// CHECK:STDOUT:   %Iterator.Op.99145f.2: %Iterator.Op.type.1ddfc7.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.1e6: <witness> = custom_witness (%Iterator.Op.99145f.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.341: %SubobjectDestroy.type = facet_value %Iterator, (%custom_witness.1e6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6e0: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.341) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.1ddfc7.3: type = fn_type @Iterator.Op.3 [concrete]
// CHECK:STDOUT:   %Iterator.Op.99145f.3: %Iterator.Op.type.1ddfc7.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.cee: <witness> = custom_witness (%Iterator.Op.99145f.3), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type: type = fn_type @Equal [concrete]
// CHECK:STDOUT:   %Equal: %Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type: type = fn_type @NotEqual [concrete]
// CHECK:STDOUT:   %NotEqual: %NotEqual.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.0d1: <witness> = custom_witness (%Equal, %NotEqual), @EqWith, @EqWith(%Sentinel) [concrete]
// CHECK:STDOUT:   %facet_value.c44: %CppRange_where.type.4d3 = facet_value %ConstRange, (%custom_witness.280, %DestroyImpl.impl_witness.e18, %custom_witness.42c, %DestroyImpl.impl_witness.a7a, %custom_witness.b11, %custom_witness.1e6, %DestroyImpl.impl_witness.6e0, %custom_witness.d25, %custom_witness.cee, %custom_witness.0d1, %custom_witness.db4) [concrete]
// CHECK:STDOUT:   %tuple.type.f39: type = tuple_type (%Iterator, %Sentinel) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b52: %SubobjectDestroy.type = facet_value %tuple.type.f39, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.dee: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b52) [concrete]
// CHECK:STDOUT:   %Destroy.facet.135: %Destroy.type = facet_value %tuple.type.f39, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.dee) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.bf6: <witness> = impl_witness imports.%Iterate.impl_witness_table.e41, @T.as_type.as.Iterate.impl(%facet_value.c44) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.034: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.c44) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.8cf: %T.as_type.as.Iterate.impl.NewCursor.type.034 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.25c: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.c44) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.730: %T.as_type.as.Iterate.impl.Next.type.25c = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.ea7: %Iterate_where.type.a79 = facet_value %ConstRange, (%Iterate.impl_witness.bf6) [concrete]
// CHECK:STDOUT:   %r.param_patt.ac5: %pattern_type.c1d = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.97f: %pattern_type.c1d = wrapper_binding_pattern r, %r.param_patt.ac5 [concrete]
// CHECK:STDOUT:   %Iterate.facet.d7f: %Iterate.type = facet_value %ConstRange, (%Iterate.impl_witness.bf6) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.e9b: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.d7f) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.671: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.d7f) [concrete]
// CHECK:STDOUT:   %.78a: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.e9b, %Iterate.facet.d7f [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.8cf, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.c44) [concrete]
// CHECK:STDOUT:   %.3be: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.671, %Iterate.facet.d7f [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.730, @T.as_type.as.Iterate.impl.Next(%facet_value.c44) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.aa2: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.135) [concrete]
// CHECK:STDOUT:   %complete_type.1a7: <witness> = complete_type_witness %tuple.type.f39 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .DiffADL = %DiffADL
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.d9a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.020)]
// CHECK:STDOUT:   %Core.import_ref.2e6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.38d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.f46)]
// CHECK:STDOUT:   %Core.import_ref.8049: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.695) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.39d)]
// CHECK:STDOUT:   %Core.import_ref.f49: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.8aa) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.8ed)]
// CHECK:STDOUT:   %Core.import_ref.c8c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.74f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.188)]
// CHECK:STDOUT:   %Core.import_ref.1cf = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.f67 = impl_witness_table (%Core.import_ref.d9a, %Core.import_ref.2e6, %Core.import_ref.8049, %Core.import_ref.f49, %Core.import_ref.c8c, %Core.import_ref.1cf), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.191: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.4b0) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.05f)]
// CHECK:STDOUT:   %Core.import_ref.6c47: @Optional.%Optional.Get.type (%Optional.Get.type.7f6) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.d28)]
// CHECK:STDOUT:   %Core.import_ref.28a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.28a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.409: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.692)]
// CHECK:STDOUT:   %Core.import_ref.edb: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.59a)]
// CHECK:STDOUT:   %Core.import_ref.e2f: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.c0f) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.396)]
// CHECK:STDOUT:   %Core.import_ref.caf: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.a7d) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.02f)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.e41 = impl_witness_table (%Core.import_ref.409, %Core.import_ref.edb, %Core.import_ref.e2f, %Core.import_ref.caf), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %DiffADL: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .ValueType = %ValueType.decl
// CHECK:STDOUT:     .ConstRange = %ConstRange.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ValueType.decl: type = class_decl @ValueType [concrete = constants.%ValueType] {} {}
// CHECK:STDOUT:   %Core.import_ref.cb3: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.533 = impl_witness_table (%Core.import_ref.cb3), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.decl: %operator_PlusEqual__carbon_thunk.type = fn_decl @operator_PlusEqual__carbon_thunk [concrete = constants.%operator_PlusEqual__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ConstRange.decl: type = class_decl @ConstRange [concrete = constants.%ConstRange] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc27_17.2: %Iterate_where.type.a79) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc27_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.1f0)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc27_79.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.ef1)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.473)]
// CHECK:STDOUT:   %.loc31_37.20: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc31_37.20 (constants.%.cc1b)]
// CHECK:STDOUT:   %impl.elem2.loc31_37.2: @TestIterate.%.loc31_37.20 (%.cc1b) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc31_37.2 (constants.%impl.elem2.5dd)]
// CHECK:STDOUT:   %specific_impl_fn.loc31_37.3: <specific function> = specific_impl_function %impl.elem2.loc31_37.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc31_37.3 (constants.%specific_impl_fn.b9c)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.441)]
// CHECK:STDOUT:   %.loc31_37.21: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc31_37.21 (constants.%.05a)]
// CHECK:STDOUT:   %impl.elem3.loc31_37.2: @TestIterate.%.loc31_37.21 (%.05a) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc31_37.2 (constants.%impl.elem3.215)]
// CHECK:STDOUT:   %specific_impl_fn.loc31_37.4: <specific function> = specific_impl_function %impl.elem3.loc31_37.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc31_37.4 (constants.%specific_impl_fn.b9a)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc27_79.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.c43 = value_binding_pattern i [concrete = constants.%i.patt.7b3]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc27_79.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc31_37.1: @TestIterate.%.loc31_37.20 (%.cc1b) = impl_witness_access constants.%Iterate.lookup_impl_witness.1f0, element2 [symbolic = %impl.elem2.loc31_37.2 (constants.%impl.elem2.5dd)]
// CHECK:STDOUT:     %bound_method.loc31_37.1: <bound method> = bound_method %r.ref, %impl.elem2.loc31_37.1
// CHECK:STDOUT:     %specific_impl_fn.loc31_37.1: <specific function> = specific_impl_function %impl.elem2.loc31_37.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.ef1) [symbolic = %specific_impl_fn.loc31_37.3 (constants.%specific_impl_fn.b9c)]
// CHECK:STDOUT:     %bound_method.loc31_37.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc31_37.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.827) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.827) to %var = call %bound_method.loc31_37.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc31_37.1: @TestIterate.%.loc31_37.21 (%.05a) = impl_witness_access constants.%Iterate.lookup_impl_witness.1f0, element3 [symbolic = %impl.elem3.loc31_37.2 (constants.%impl.elem3.215)]
// CHECK:STDOUT:     %bound_method.loc31_37.3: <bound method> = bound_method %r.ref, %impl.elem3.loc31_37.1
// CHECK:STDOUT:     %specific_impl_fn.loc31_37.2: <specific function> = specific_impl_function %impl.elem3.loc31_37.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.ef1) [symbolic = %specific_impl_fn.loc31_37.4 (constants.%specific_impl_fn.b9a)]
// CHECK:STDOUT:     %bound_method.loc31_37.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc31_37.2
// CHECK:STDOUT:     %.loc31_37.1: ref %Optional.2ad = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.2ad to %.loc31_37.1 = call %bound_method.loc31_37.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc31_37.2: ref %Optional.2ad = temporary %.loc31_37.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc31_37.3: %Optional.HasValue.type.e66 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.d2e) [concrete = constants.%Optional.HasValue.c7d]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.e66 = name_ref HasValue, %.loc31_37.3 [concrete = constants.%Optional.HasValue.c7d]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc31_37.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.d2e) [concrete = constants.%Optional.HasValue.specific_fn.869]
// CHECK:STDOUT:     %bound_method.loc31_37.5: <bound method> = bound_method %.loc31_37.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc31_37.4: %Optional.2ad = acquire_value %.loc31_37.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc31_37.5(%.loc31_37.4)
// CHECK:STDOUT:     %.loc31_37.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc31_37.6: bool = converted %Optional.HasValue.call, %.loc31_37.5
// CHECK:STDOUT:     if %.loc31_37.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc31_37.7: %Optional.Get.type.509 = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.d2e) [concrete = constants.%Optional.Get.cfb]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.509 = name_ref Get, %.loc31_37.7 [concrete = constants.%Optional.Get.cfb]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc31_37.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.d2e) [concrete = constants.%Optional.Get.specific_fn.29a]
// CHECK:STDOUT:     %bound_method.loc31_37.6: <bound method> = bound_method %.loc31_37.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc31_37.8: ref %ValueType = temporary_storage
// CHECK:STDOUT:     %.loc31_37.9: %Optional.2ad = acquire_value %.loc31_37.2
// CHECK:STDOUT:     %Optional.Get.call: init %ValueType to %.loc31_37.8 = call %bound_method.loc31_37.6(%.loc31_37.9)
// CHECK:STDOUT:     %.loc31_37.10: ref %ValueType = temporary %.loc31_37.8, %Optional.Get.call
// CHECK:STDOUT:     %.loc31_37.11: %ValueType = acquire_value %.loc31_37.10
// CHECK:STDOUT:     %.loc31_22: type = splice_block %ValueType.ref.loc31 [concrete = constants.%ValueType] {
// CHECK:STDOUT:       %Cpp.ref.loc31: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %DiffADL.ref.loc31: <namespace> = name_ref DiffADL, imports.%DiffADL [concrete = imports.%DiffADL]
// CHECK:STDOUT:       %ValueType.ref.loc31: type = name_ref ValueType, imports.%ValueType.decl [concrete = constants.%ValueType]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %i: %ValueType = wrapper_binding i, %.loc31_37.11
// CHECK:STDOUT:     %sum.ref: ref %ValueType = name_ref sum, %sum
// CHECK:STDOUT:     %i.ref: %ValueType = name_ref i, %i
// CHECK:STDOUT:     %.loc32_12: ref %ValueType = value_as_ref %i.ref
// CHECK:STDOUT:     %addr.loc32: %ptr.233 = addr_of %.loc32_12
// CHECK:STDOUT:     %.loc32_9.1: %ptr.69c = as_compatible %addr.loc32
// CHECK:STDOUT:     %.loc32_9.2: %ptr.69c = converted %addr.loc32, %.loc32_9.1
// CHECK:STDOUT:     %operator_PlusEqual__carbon_thunk.call: ref %ValueType = call imports.%operator_PlusEqual__carbon_thunk.decl(%sum.ref, %.loc32_9.2)
// CHECK:STDOUT:     %Destroy.facet.loc31_37.1: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.42c, constants.%DestroyImpl.impl_witness.a7a) [concrete = constants.%Destroy.facet.93b]
// CHECK:STDOUT:     %.loc31_37.12: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc31_37.1 [concrete = constants.%Destroy.facet.93b]
// CHECK:STDOUT:     %Destroy.facet.loc31_37.2: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.42c, constants.%DestroyImpl.impl_witness.a7a) [concrete = constants.%Destroy.facet.93b]
// CHECK:STDOUT:     %.loc31_37.13: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc31_37.2 [concrete = constants.%Destroy.facet.93b]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc31_37.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc31_37.10)
// CHECK:STDOUT:     %Destroy.facet.loc31_37.3: %Destroy.type = facet_value constants.%Optional.2ad, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.f11]
// CHECK:STDOUT:     %.loc31_37.14: %Destroy.type = converted constants.%Optional.2ad, %Destroy.facet.loc31_37.3 [concrete = constants.%Destroy.facet.f11]
// CHECK:STDOUT:     %Destroy.facet.loc31_37.4: %Destroy.type = facet_value constants.%Optional.2ad, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.f11]
// CHECK:STDOUT:     %.loc31_37.15: %Destroy.type = converted constants.%Optional.2ad, %Destroy.facet.loc31_37.4 [concrete = constants.%Destroy.facet.f11]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc31_37.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc31_37.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc31_37.5: %Destroy.type = facet_value constants.%Optional.2ad, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.f11]
// CHECK:STDOUT:     %.loc31_37.16: %Destroy.type = converted constants.%Optional.2ad, %Destroy.facet.loc31_37.5 [concrete = constants.%Destroy.facet.f11]
// CHECK:STDOUT:     %Destroy.facet.loc31_37.6: %Destroy.type = facet_value constants.%Optional.2ad, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.f11]
// CHECK:STDOUT:     %.loc31_37.17: %Destroy.type = converted constants.%Optional.2ad, %Destroy.facet.loc31_37.6 [concrete = constants.%Destroy.facet.f11]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc31_37.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc31_37.2)
// CHECK:STDOUT:     %.loc31_37.18: %Destroy.type = converted constants.%as_type.827, constants.%impl.elem1.9af [symbolic = %impl.elem1 (constants.%impl.elem1.9af)]
// CHECK:STDOUT:     %.loc31_37.19: %Destroy.type = converted constants.%as_type.827, constants.%impl.elem1.9af [symbolic = %impl.elem1 (constants.%impl.elem1.9af)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc31_37.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31(%self.param: ref %Optional.2ad) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc31_37.1: ref %DefaultOptionalStorage.32e = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc31_37.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.32e, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.01f) [concrete = constants.%Destroy.facet.e56]
// CHECK:STDOUT:   %.loc31_37.2: %Destroy.type = converted constants.%DefaultOptionalStorage.32e, %Destroy.facet.loc31_37.1 [concrete = constants.%Destroy.facet.e56]
// CHECK:STDOUT:   %Destroy.facet.loc31_37.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.32e, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.01f) [concrete = constants.%Destroy.facet.e56]
// CHECK:STDOUT:   %.loc31_37.3: %Destroy.type = converted constants.%DefaultOptionalStorage.32e, %Destroy.facet.loc31_37.2 [concrete = constants.%Destroy.facet.e56]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc31_37.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestRangeFor(%c.param: %ConstRange) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt: %pattern_type.c43 = value_binding_pattern i [concrete = constants.%i.patt.7b3]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c.ref: %ConstRange = name_ref c, %c
// CHECK:STDOUT:   %impl.elem2: %.78a = impl_witness_access constants.%Iterate.impl_witness.bf6, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.8cf]
// CHECK:STDOUT:   %bound_method.loc45_37.1: <bound method> = bound_method %c.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc45_37.1: <specific function> = specific_function %impl.elem2, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.c44) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc45_37.2: <bound method> = bound_method %c.ref, %specific_fn.loc45_37.1
// CHECK:STDOUT:   %var: ref %tuple.type.f39 = var_storage invalid
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call: init %tuple.type.f39 to %var = call %bound_method.loc45_37.2(%c.ref)
// CHECK:STDOUT:   assign %var, %T.as_type.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.3be = impl_witness_access constants.%Iterate.impl_witness.bf6, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.730]
// CHECK:STDOUT:   %bound_method.loc45_37.3: <bound method> = bound_method %c.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc45_37.2: <specific function> = specific_function %impl.elem3, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.c44) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc45_37.4: <bound method> = bound_method %c.ref, %specific_fn.loc45_37.2
// CHECK:STDOUT:   %.loc45_37.1: ref %Optional.2ad = temporary_storage
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call: init %Optional.2ad to %.loc45_37.1 = call %bound_method.loc45_37.4(%c.ref, %var)
// CHECK:STDOUT:   %.loc45_37.2: ref %Optional.2ad = temporary %.loc45_37.1, %T.as_type.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc45_37.3: %Optional.HasValue.type.e66 = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.d2e) [concrete = constants.%Optional.HasValue.c7d]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.e66 = name_ref HasValue, %.loc45_37.3 [concrete = constants.%Optional.HasValue.c7d]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc45_37.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.d2e) [concrete = constants.%Optional.HasValue.specific_fn.869]
// CHECK:STDOUT:   %bound_method.loc45_37.5: <bound method> = bound_method %.loc45_37.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc45_37.4: %Optional.2ad = acquire_value %.loc45_37.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc45_37.5(%.loc45_37.4)
// CHECK:STDOUT:   %.loc45_37.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc45_37.6: bool = converted %Optional.HasValue.call, %.loc45_37.5
// CHECK:STDOUT:   if %.loc45_37.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc45_37.7: %Optional.Get.type.509 = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.d2e) [concrete = constants.%Optional.Get.cfb]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.509 = name_ref Get, %.loc45_37.7 [concrete = constants.%Optional.Get.cfb]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc45_37.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.d2e) [concrete = constants.%Optional.Get.specific_fn.29a]
// CHECK:STDOUT:   %bound_method.loc45_37.6: <bound method> = bound_method %.loc45_37.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc45_37.8: ref %ValueType = temporary_storage
// CHECK:STDOUT:   %.loc45_37.9: %Optional.2ad = acquire_value %.loc45_37.2
// CHECK:STDOUT:   %Optional.Get.call: init %ValueType to %.loc45_37.8 = call %bound_method.loc45_37.6(%.loc45_37.9)
// CHECK:STDOUT:   %.loc45_37.10: ref %ValueType = temporary %.loc45_37.8, %Optional.Get.call
// CHECK:STDOUT:   %.loc45_37.11: %ValueType = acquire_value %.loc45_37.10
// CHECK:STDOUT:   %.loc45_22: type = splice_block %ValueType.ref.loc45 [concrete = constants.%ValueType] {
// CHECK:STDOUT:     %Cpp.ref.loc45: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %DiffADL.ref.loc45: <namespace> = name_ref DiffADL, imports.%DiffADL [concrete = imports.%DiffADL]
// CHECK:STDOUT:     %ValueType.ref.loc45: type = name_ref ValueType, imports.%ValueType.decl [concrete = constants.%ValueType]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %i: %ValueType = wrapper_binding i, %.loc45_37.11
// CHECK:STDOUT:   %sum.ref: ref %ValueType = name_ref sum, %sum
// CHECK:STDOUT:   %i.ref: %ValueType = name_ref i, %i
// CHECK:STDOUT:   %.loc46_12: ref %ValueType = value_as_ref %i.ref
// CHECK:STDOUT:   %addr.loc46: %ptr.233 = addr_of %.loc46_12
// CHECK:STDOUT:   %.loc46_9.1: %ptr.69c = as_compatible %addr.loc46
// CHECK:STDOUT:   %.loc46_9.2: %ptr.69c = converted %addr.loc46, %.loc46_9.1
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.call: ref %ValueType = call imports.%operator_PlusEqual__carbon_thunk.decl(%sum.ref, %.loc46_9.2)
// CHECK:STDOUT:   %Destroy.facet.loc45_37.1: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.42c, constants.%DestroyImpl.impl_witness.a7a) [concrete = constants.%Destroy.facet.93b]
// CHECK:STDOUT:   %.loc45_37.12: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc45_37.1 [concrete = constants.%Destroy.facet.93b]
// CHECK:STDOUT:   %Destroy.facet.loc45_37.2: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.42c, constants.%DestroyImpl.impl_witness.a7a) [concrete = constants.%Destroy.facet.93b]
// CHECK:STDOUT:   %.loc45_37.13: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc45_37.2 [concrete = constants.%Destroy.facet.93b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_37.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc45_37.10)
// CHECK:STDOUT:   %Destroy.facet.loc45_37.3: %Destroy.type = facet_value constants.%Optional.2ad, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.f11]
// CHECK:STDOUT:   %.loc45_37.14: %Destroy.type = converted constants.%Optional.2ad, %Destroy.facet.loc45_37.3 [concrete = constants.%Destroy.facet.f11]
// CHECK:STDOUT:   %Destroy.facet.loc45_37.4: %Destroy.type = facet_value constants.%Optional.2ad, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.f11]
// CHECK:STDOUT:   %.loc45_37.15: %Destroy.type = converted constants.%Optional.2ad, %Destroy.facet.loc45_37.4 [concrete = constants.%Destroy.facet.f11]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_37.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc45_37.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc45_37.5: %Destroy.type = facet_value constants.%Optional.2ad, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.f11]
// CHECK:STDOUT:   %.loc45_37.16: %Destroy.type = converted constants.%Optional.2ad, %Destroy.facet.loc45_37.5 [concrete = constants.%Destroy.facet.f11]
// CHECK:STDOUT:   %Destroy.facet.loc45_37.6: %Destroy.type = facet_value constants.%Optional.2ad, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.85f) [concrete = constants.%Destroy.facet.f11]
// CHECK:STDOUT:   %.loc45_37.17: %Destroy.type = converted constants.%Optional.2ad, %Destroy.facet.loc45_37.6 [concrete = constants.%Destroy.facet.f11]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_37.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc45_37.2)
// CHECK:STDOUT:   %Destroy.facet.loc45_37.7: %Destroy.type = facet_value constants.%tuple.type.f39, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.dee) [concrete = constants.%Destroy.facet.135]
// CHECK:STDOUT:   %.loc45_37.18: %Destroy.type = converted constants.%tuple.type.f39, %Destroy.facet.loc45_37.7 [concrete = constants.%Destroy.facet.135]
// CHECK:STDOUT:   %Destroy.facet.loc45_37.8: %Destroy.type = facet_value constants.%tuple.type.f39, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.dee) [concrete = constants.%Destroy.facet.135]
// CHECK:STDOUT:   %.loc45_37.19: %Destroy.type = converted constants.%tuple.type.f39, %Destroy.facet.loc45_37.8 [concrete = constants.%Destroy.facet.135]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc45_37.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc27_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc27_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc27_79.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.83a
// CHECK:STDOUT:   %r.param_patt.loc27_77.2 => constants.%r.param_patt.d2a
// CHECK:STDOUT:   %r.patt.loc27_77.2 => constants.%r.patt.c31
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.ea7) {
// CHECK:STDOUT:   %R.patt.loc27_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc27_17.1 => constants.%facet_value.ea7
// CHECK:STDOUT:   %R.as_type.loc27_79.1 => constants.%ConstRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.c1d
// CHECK:STDOUT:   %r.param_patt.loc27_77.2 => constants.%r.param_patt.ac5
// CHECK:STDOUT:   %r.patt.loc27_77.2 => constants.%r.patt.97f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc27 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.bf6
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.d7f
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.e9b
// CHECK:STDOUT:   %.loc31_37.20 => constants.%.78a
// CHECK:STDOUT:   %impl.elem2.loc31_37.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.8cf
// CHECK:STDOUT:   %specific_impl_fn.loc31_37.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.135
// CHECK:STDOUT:   %as_type => constants.%tuple.type.f39
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.1a7
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.671
// CHECK:STDOUT:   %.loc31_37.21 => constants.%.3be
// CHECK:STDOUT:   %impl.elem3.loc31_37.2 => constants.%T.as_type.as.Iterate.impl.Next.730
// CHECK:STDOUT:   %specific_impl_fn.loc31_37.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn
// CHECK:STDOUT:   %SelfDestruct.specific_fn.6 => constants.%SelfDestruct.specific_fn.aa2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_todo_adl_returns_different_types_mutable.carbon = $fail_todo_adl_returns_different_types_mutable
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.7f6: type = fn_type @Optional.Get, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.Get.d28: %Optional.Get.type.7f6 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.4b0: type = fn_type @Optional.HasValue, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.05f: %Optional.HasValue.type.4b0 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.6f0: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.74f: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.188: %T.as_type.as.OptionalStorage.impl.Get.type.74f = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.8aa: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.8ed: %T.as_type.as.OptionalStorage.impl.Has.type.8aa = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.c3c: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.103: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.020: %Destroy.type = facet_value %DefaultOptionalStorage.6f0, (%SubobjectDestroy.lookup_impl_witness.c3c, %DestroyImpl.lookup_impl_witness.103) [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %ValueType: type = class_type @ValueType [concrete]
// CHECK:STDOUT:   %pattern_type.d2d: type = pattern_type %ValueType [concrete]
// CHECK:STDOUT:   %ValueType.Op.type.ebbfcc.1: type = fn_type @ValueType.Op.1 [concrete]
// CHECK:STDOUT:   %ValueType.Op.1d673b.1: %ValueType.Op.type.ebbfcc.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5eef: <witness> = custom_witness (%ValueType.Op.1d673b.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f02: %SubobjectDestroy.type = facet_value %ValueType, (%custom_witness.5eef) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f05: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f02) [concrete]
// CHECK:STDOUT:   %const.91f: type = const_type %ValueType [concrete]
// CHECK:STDOUT:   %ptr.5f4: type = ptr_type %const.91f [concrete]
// CHECK:STDOUT:   %ptr.9c6: type = ptr_type %ValueType [concrete]
// CHECK:STDOUT:   %ValueType.Op.type.ebbfcc.2: type = fn_type @ValueType.Op.2 [concrete]
// CHECK:STDOUT:   %ValueType.Op.1d673b.2: %ValueType.Op.type.ebbfcc.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.57b: <witness> = custom_witness (%ValueType.Op.1d673b.2), @Copy [concrete]
// CHECK:STDOUT:   %facet_value.062: %facet_type.130 = facet_value %ValueType, (%custom_witness.5eef, %DestroyImpl.impl_witness.f05, %custom_witness.57b) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.764: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.062> [concrete]
// CHECK:STDOUT:   %pattern_type.515: type = pattern_type %Iterate_where.type.764 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.515 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.764 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.9eb: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt: %pattern_type.9eb = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt: %pattern_type.9eb = wrapper_binding_pattern r, %r.param_patt [symbolic]
// CHECK:STDOUT:   %i.patt.479: %pattern_type.d2d = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.ee2: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.52d: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.ee2) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.51e: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.52d) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.1bf: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.52d) [symbolic]
// CHECK:STDOUT:   %.8ff: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.51e, %Iterate.facet.52d [symbolic]
// CHECK:STDOUT:   %impl.elem2.d42: %.8ff = impl_witness_access %Iterate.lookup_impl_witness.ee2, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.1fe: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.ee2, element1 [symbolic]
// CHECK:STDOUT:   %as_type.bd1: type = facet_access_type %impl.elem1.1fe [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.295: <specific function> = specific_impl_function %impl.elem2.d42, @Iterate.WithSelf.NewCursor(%Iterate.facet.52d) [symbolic]
// CHECK:STDOUT:   %.3a2: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.1bf, %Iterate.facet.52d [symbolic]
// CHECK:STDOUT:   %impl.elem3.63e: %.3a2 = impl_witness_access %Iterate.lookup_impl_witness.ee2, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.e4e: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.062) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.627: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.533, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.062) [concrete]
// CHECK:STDOUT:   %Destroy.facet.94c: %Destroy.type = facet_value %ValueType, (%custom_witness.5eef, %DestroyImpl.impl_witness.f05) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.399: %Destroy.type = facet_value %DefaultOptionalStorage.e4e, (%custom_witness.d60edf.7, %DestroyImpl.impl_witness.627) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.26e: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.062) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.705: %OptionalStorage.type = facet_value %ValueType, (%OptionalStorage.impl_witness.26e) [concrete]
// CHECK:STDOUT:   %Optional.e77: type = class_type @Optional, @Optional(%OptionalStorage.facet.705) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.c9f: <specific function> = specific_impl_function %impl.elem3.63e, @Iterate.WithSelf.Next(%Iterate.facet.52d) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.a3d: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.705) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.951: %Optional.HasValue.type.a3d = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.9ee: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.705) [concrete]
// CHECK:STDOUT:   %Optional.Get.eb4: %Optional.Get.type.9ee = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.af4: <specific function> = specific_function %Optional.HasValue.951, @Optional.HasValue(%OptionalStorage.facet.705) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Optional.Get.eb4, @Optional.Get(%OptionalStorage.facet.705) [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.type: type = fn_type @operator_PlusEqual__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk: %operator_PlusEqual__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc73 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.7a7: %SubobjectDestroy.type = facet_value %Optional.e77, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.071: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.7a7) [concrete]
// CHECK:STDOUT:   %Destroy.facet.ea9: %Destroy.type = facet_value %Optional.e77, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.071) [concrete]
// CHECK:STDOUT:   %MutableRange: type = class_type @MutableRange [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .DiffMutableADL = %DiffMutableADL
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.d9a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.020)]
// CHECK:STDOUT:   %Core.import_ref.75e = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.37f = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f49: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.8aa) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.8ed)]
// CHECK:STDOUT:   %Core.import_ref.c8c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.74f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.188)]
// CHECK:STDOUT:   %Core.import_ref.1cf = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.f67 = impl_witness_table (%Core.import_ref.d9a, %Core.import_ref.75e, %Core.import_ref.37f, %Core.import_ref.f49, %Core.import_ref.c8c, %Core.import_ref.1cf), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.191: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.4b0) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.05f)]
// CHECK:STDOUT:   %Core.import_ref.6c47: @Optional.%Optional.Get.type (%Optional.Get.type.7f6) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.d28)]
// CHECK:STDOUT:   %Core.import_ref.28a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.28a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %DiffMutableADL: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .ValueType = %ValueType.decl
// CHECK:STDOUT:     .MutableRange = %MutableRange.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ValueType.decl: type = class_decl @ValueType [concrete = constants.%ValueType] {} {}
// CHECK:STDOUT:   %Core.import_ref.cb3: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.533 = impl_witness_table (%Core.import_ref.cb3), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.decl: %operator_PlusEqual__carbon_thunk.type = fn_decl @operator_PlusEqual__carbon_thunk [concrete = constants.%operator_PlusEqual__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MutableRange.decl: type = class_decl @MutableRange [concrete = constants.%MutableRange] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc69_17.2: %Iterate_where.type.764) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc69_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.ee2)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc69_86.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.52d)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.51e)]
// CHECK:STDOUT:   %.loc73_44.20: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc73_44.20 (constants.%.8ff)]
// CHECK:STDOUT:   %impl.elem2.loc73_44.2: @TestIterate.%.loc73_44.20 (%.8ff) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc73_44.2 (constants.%impl.elem2.d42)]
// CHECK:STDOUT:   %specific_impl_fn.loc73_44.3: <specific function> = specific_impl_function %impl.elem2.loc73_44.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc73_44.3 (constants.%specific_impl_fn.295)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.1bf)]
// CHECK:STDOUT:   %.loc73_44.21: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc73_44.21 (constants.%.3a2)]
// CHECK:STDOUT:   %impl.elem3.loc73_44.2: @TestIterate.%.loc73_44.21 (%.3a2) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc73_44.2 (constants.%impl.elem3.63e)]
// CHECK:STDOUT:   %specific_impl_fn.loc73_44.4: <specific function> = specific_impl_function %impl.elem3.loc73_44.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc73_44.4 (constants.%specific_impl_fn.c9f)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc69_86.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.d2d = value_binding_pattern i [concrete = constants.%i.patt.479]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc69_86.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc73_44.1: @TestIterate.%.loc73_44.20 (%.8ff) = impl_witness_access constants.%Iterate.lookup_impl_witness.ee2, element2 [symbolic = %impl.elem2.loc73_44.2 (constants.%impl.elem2.d42)]
// CHECK:STDOUT:     %bound_method.loc73_44.1: <bound method> = bound_method %r.ref, %impl.elem2.loc73_44.1
// CHECK:STDOUT:     %specific_impl_fn.loc73_44.1: <specific function> = specific_impl_function %impl.elem2.loc73_44.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.52d) [symbolic = %specific_impl_fn.loc73_44.3 (constants.%specific_impl_fn.295)]
// CHECK:STDOUT:     %bound_method.loc73_44.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc73_44.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.bd1) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.bd1) to %var = call %bound_method.loc73_44.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc73_44.1: @TestIterate.%.loc73_44.21 (%.3a2) = impl_witness_access constants.%Iterate.lookup_impl_witness.ee2, element3 [symbolic = %impl.elem3.loc73_44.2 (constants.%impl.elem3.63e)]
// CHECK:STDOUT:     %bound_method.loc73_44.3: <bound method> = bound_method %r.ref, %impl.elem3.loc73_44.1
// CHECK:STDOUT:     %specific_impl_fn.loc73_44.2: <specific function> = specific_impl_function %impl.elem3.loc73_44.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.52d) [symbolic = %specific_impl_fn.loc73_44.4 (constants.%specific_impl_fn.c9f)]
// CHECK:STDOUT:     %bound_method.loc73_44.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc73_44.2
// CHECK:STDOUT:     %.loc73_44.1: ref %Optional.e77 = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.e77 to %.loc73_44.1 = call %bound_method.loc73_44.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc73_44.2: ref %Optional.e77 = temporary %.loc73_44.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc73_44.3: %Optional.HasValue.type.a3d = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.705) [concrete = constants.%Optional.HasValue.951]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.a3d = name_ref HasValue, %.loc73_44.3 [concrete = constants.%Optional.HasValue.951]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc73_44.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.705) [concrete = constants.%Optional.HasValue.specific_fn.af4]
// CHECK:STDOUT:     %bound_method.loc73_44.5: <bound method> = bound_method %.loc73_44.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc73_44.4: %Optional.e77 = acquire_value %.loc73_44.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc73_44.5(%.loc73_44.4)
// CHECK:STDOUT:     %.loc73_44.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc73_44.6: bool = converted %Optional.HasValue.call, %.loc73_44.5
// CHECK:STDOUT:     if %.loc73_44.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc73_44.7: %Optional.Get.type.9ee = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.705) [concrete = constants.%Optional.Get.eb4]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.9ee = name_ref Get, %.loc73_44.7 [concrete = constants.%Optional.Get.eb4]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc73_44.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.705) [concrete = constants.%Optional.Get.specific_fn]
// CHECK:STDOUT:     %bound_method.loc73_44.6: <bound method> = bound_method %.loc73_44.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc73_44.8: ref %ValueType = temporary_storage
// CHECK:STDOUT:     %.loc73_44.9: %Optional.e77 = acquire_value %.loc73_44.2
// CHECK:STDOUT:     %Optional.Get.call: init %ValueType to %.loc73_44.8 = call %bound_method.loc73_44.6(%.loc73_44.9)
// CHECK:STDOUT:     %.loc73_44.10: ref %ValueType = temporary %.loc73_44.8, %Optional.Get.call
// CHECK:STDOUT:     %.loc73_44.11: %ValueType = acquire_value %.loc73_44.10
// CHECK:STDOUT:     %.loc73_29: type = splice_block %ValueType.ref.loc73 [concrete = constants.%ValueType] {
// CHECK:STDOUT:       %Cpp.ref.loc73: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %DiffMutableADL.ref.loc73: <namespace> = name_ref DiffMutableADL, imports.%DiffMutableADL [concrete = imports.%DiffMutableADL]
// CHECK:STDOUT:       %ValueType.ref.loc73: type = name_ref ValueType, imports.%ValueType.decl [concrete = constants.%ValueType]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %i: %ValueType = wrapper_binding i, %.loc73_44.11
// CHECK:STDOUT:     %sum.ref: ref %ValueType = name_ref sum, %sum
// CHECK:STDOUT:     %i.ref: %ValueType = name_ref i, %i
// CHECK:STDOUT:     %.loc74_12: ref %ValueType = value_as_ref %i.ref
// CHECK:STDOUT:     %addr.loc74: %ptr.9c6 = addr_of %.loc74_12
// CHECK:STDOUT:     %.loc74_9.1: %ptr.5f4 = as_compatible %addr.loc74
// CHECK:STDOUT:     %.loc74_9.2: %ptr.5f4 = converted %addr.loc74, %.loc74_9.1
// CHECK:STDOUT:     %operator_PlusEqual__carbon_thunk.call: ref %ValueType = call imports.%operator_PlusEqual__carbon_thunk.decl(%sum.ref, %.loc74_9.2)
// CHECK:STDOUT:     %Destroy.facet.loc73_44.1: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.5eef, constants.%DestroyImpl.impl_witness.f05) [concrete = constants.%Destroy.facet.94c]
// CHECK:STDOUT:     %.loc73_44.12: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc73_44.1 [concrete = constants.%Destroy.facet.94c]
// CHECK:STDOUT:     %Destroy.facet.loc73_44.2: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.5eef, constants.%DestroyImpl.impl_witness.f05) [concrete = constants.%Destroy.facet.94c]
// CHECK:STDOUT:     %.loc73_44.13: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc73_44.2 [concrete = constants.%Destroy.facet.94c]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc73_44.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc73_44.10)
// CHECK:STDOUT:     %Destroy.facet.loc73_44.3: %Destroy.type = facet_value constants.%Optional.e77, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.071) [concrete = constants.%Destroy.facet.ea9]
// CHECK:STDOUT:     %.loc73_44.14: %Destroy.type = converted constants.%Optional.e77, %Destroy.facet.loc73_44.3 [concrete = constants.%Destroy.facet.ea9]
// CHECK:STDOUT:     %Destroy.facet.loc73_44.4: %Destroy.type = facet_value constants.%Optional.e77, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.071) [concrete = constants.%Destroy.facet.ea9]
// CHECK:STDOUT:     %.loc73_44.15: %Destroy.type = converted constants.%Optional.e77, %Destroy.facet.loc73_44.4 [concrete = constants.%Destroy.facet.ea9]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc73_44.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc73_44.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc73_44.5: %Destroy.type = facet_value constants.%Optional.e77, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.071) [concrete = constants.%Destroy.facet.ea9]
// CHECK:STDOUT:     %.loc73_44.16: %Destroy.type = converted constants.%Optional.e77, %Destroy.facet.loc73_44.5 [concrete = constants.%Destroy.facet.ea9]
// CHECK:STDOUT:     %Destroy.facet.loc73_44.6: %Destroy.type = facet_value constants.%Optional.e77, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.071) [concrete = constants.%Destroy.facet.ea9]
// CHECK:STDOUT:     %.loc73_44.17: %Destroy.type = converted constants.%Optional.e77, %Destroy.facet.loc73_44.6 [concrete = constants.%Destroy.facet.ea9]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc73_44.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc73_44.2)
// CHECK:STDOUT:     %.loc73_44.18: %Destroy.type = converted constants.%as_type.bd1, constants.%impl.elem1.1fe [symbolic = %impl.elem1 (constants.%impl.elem1.1fe)]
// CHECK:STDOUT:     %.loc73_44.19: %Destroy.type = converted constants.%as_type.bd1, constants.%impl.elem1.1fe [symbolic = %impl.elem1 (constants.%impl.elem1.1fe)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc73_44.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc73(%self.param: ref %Optional.e77) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc73_44.1: ref %DefaultOptionalStorage.e4e = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc73_44.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.e4e, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.627) [concrete = constants.%Destroy.facet.399]
// CHECK:STDOUT:   %.loc73_44.2: %Destroy.type = converted constants.%DefaultOptionalStorage.e4e, %Destroy.facet.loc73_44.1 [concrete = constants.%Destroy.facet.399]
// CHECK:STDOUT:   %Destroy.facet.loc73_44.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.e4e, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.627) [concrete = constants.%Destroy.facet.399]
// CHECK:STDOUT:   %.loc73_44.3: %Destroy.type = converted constants.%DefaultOptionalStorage.e4e, %Destroy.facet.loc73_44.2 [concrete = constants.%Destroy.facet.399]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc73_44.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestRangeFor(%m.param: ref %MutableRange) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt: %pattern_type.d2d = value_binding_pattern i [concrete = constants.%i.patt.479]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %m.ref: ref %MutableRange = name_ref m, %m
// CHECK:STDOUT:   %var: ref <error> = var_storage invalid [concrete = <error>]
// CHECK:STDOUT:   assign <error>, <error>
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %HasValue.ref: <error> = name_ref HasValue, <error> [concrete = <error>]
// CHECK:STDOUT:   if <error> br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %Get.ref: <error> = name_ref Get, <error> [concrete = <error>]
// CHECK:STDOUT:   %.loc124: type = splice_block %ValueType.ref.loc124 [concrete = constants.%ValueType] {
// CHECK:STDOUT:     %Cpp.ref.loc124: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %DiffMutableADL.ref.loc124: <namespace> = name_ref DiffMutableADL, imports.%DiffMutableADL [concrete = imports.%DiffMutableADL]
// CHECK:STDOUT:     %ValueType.ref.loc124: type = name_ref ValueType, imports.%ValueType.decl [concrete = constants.%ValueType]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %i: %ValueType = wrapper_binding i, <error> [concrete = <error>]
// CHECK:STDOUT:   %sum.ref: ref %ValueType = name_ref sum, %sum
// CHECK:STDOUT:   %i.ref: %ValueType = name_ref i, %i [concrete = <error>]
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc69_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc69_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc69_86.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.9eb
// CHECK:STDOUT:   %r.param_patt.loc69_84.2 => constants.%r.param_patt
// CHECK:STDOUT:   %r.patt.loc69_84.2 => constants.%r.patt
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_todo_adl_overloads.carbon = $fail_todo_adl_overloads
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Iterate.type: type = facet_type <@Iterate> [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Get.type.7f6: type = fn_type @Optional.Get, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.Get.d28: %Optional.Get.type.7f6 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.4b0: type = fn_type @Optional.HasValue, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.05f: %Optional.HasValue.type.4b0 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.6f0: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.type.74f: type = fn_type @T.as_type.as.OptionalStorage.impl.Get, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Get.188: %T.as_type.as.OptionalStorage.impl.Get.type.74f = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.type.8aa: type = fn_type @T.as_type.as.OptionalStorage.impl.Has, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Has.8ed: %T.as_type.as.OptionalStorage.impl.Has.type.8aa = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.695: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.39d: %T.as_type.as.OptionalStorage.impl.Some.type.695 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.type.38d: type = fn_type @T.as_type.as.OptionalStorage.impl.None, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.None.f46: %T.as_type.as.OptionalStorage.impl.None.type.38d = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.c3c: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.103: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.020: %Destroy.type = facet_value %DefaultOptionalStorage.6f0, (%SubobjectDestroy.lookup_impl_witness.c3c, %DestroyImpl.lookup_impl_witness.103) [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %.Self.d18: %Iterate.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.c26: %facet_type.130 = rewrite_target %.Self.d18, @Iterate, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange.type: type = facet_type <@CppRange> [concrete]
// CHECK:STDOUT:   %.Self.ef5: %CppRange.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.28b: <witness> = lookup_impl_witness %.Self.ef5, @CppRangeForIterate [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.3c7: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.28b, element0 [symbolic_self]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.1aa: <witness> = lookup_impl_witness %impl.elem0.3c7, @CppUnsafeDeref [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.13e: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.1aa, element0 [symbolic_self]
// CHECK:STDOUT:   %CppRange_where.type.4d3: type = facet_type <@CppRange where %impl.elem0.13e impls @Copy> [concrete]
// CHECK:STDOUT:   %T.896: %CppRange_where.type.4d3 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.a7d: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%T.896) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.02f: %T.as_type.as.Iterate.impl.Next.type.a7d = struct_value () [symbolic]
// CHECK:STDOUT:   %CppRangeForIterate.lookup_impl_witness.e96: <witness> = lookup_impl_witness %T.896, @CppRangeForIterate [symbolic]
// CHECK:STDOUT:   %impl.elem0.7c1: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.e96, element0 [symbolic]
// CHECK:STDOUT:   %CppUnsafeDeref.lookup_impl_witness.8d9: <witness> = lookup_impl_witness %impl.elem0.7c1, @CppUnsafeDeref [symbolic]
// CHECK:STDOUT:   %impl.elem0.8fd: type = impl_witness_access %CppUnsafeDeref.lookup_impl_witness.8d9, element0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.c0f: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%T.896) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.396: %T.as_type.as.Iterate.impl.NewCursor.type.c0f = struct_value () [symbolic]
// CHECK:STDOUT:   %impl.elem1.88a: type = impl_witness_access %CppRangeForIterate.lookup_impl_witness.e96, element1 [symbolic]
// CHECK:STDOUT:   %tuple.type.ac9: type = tuple_type (%impl.elem0.7c1, %impl.elem1.88a) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.217: <witness> = lookup_impl_witness %tuple.type.ac9, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.b2e: <witness> = lookup_impl_witness %tuple.type.ac9, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.59a: %Destroy.type = facet_value %tuple.type.ac9, (%SubobjectDestroy.lookup_impl_witness.217, %DestroyImpl.lookup_impl_witness.b2e) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.5cd: <witness> = lookup_impl_witness %impl.elem0.8fd, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.f40: <witness> = lookup_impl_witness %impl.elem0.8fd, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.467: <witness> = lookup_impl_witness %impl.elem0.8fd, @Copy [symbolic]
// CHECK:STDOUT:   %facet_value.692: %facet_type.130 = facet_value %impl.elem0.8fd, (%SubobjectDestroy.lookup_impl_witness.5cd, %DestroyImpl.lookup_impl_witness.f40, %Copy.lookup_impl_witness.467) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %ValueType: type = class_type @ValueType [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %pattern_type.e09: type = pattern_type %ValueType [concrete]
// CHECK:STDOUT:   %ValueType.Op.type.307780.1: type = fn_type @ValueType.Op.1 [concrete]
// CHECK:STDOUT:   %ValueType.Op.a975b3.1: %ValueType.Op.type.307780.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d52: <witness> = custom_witness (%ValueType.Op.a975b3.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.e63: %SubobjectDestroy.type = facet_value %ValueType, (%custom_witness.d52) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.32d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.e63) [concrete]
// CHECK:STDOUT:   %const.924: type = const_type %ValueType [concrete]
// CHECK:STDOUT:   %ptr.403: type = ptr_type %const.924 [concrete]
// CHECK:STDOUT:   %ptr.6ed: type = ptr_type %ValueType [concrete]
// CHECK:STDOUT:   %ValueType.Op.type.307780.2: type = fn_type @ValueType.Op.2 [concrete]
// CHECK:STDOUT:   %ValueType.Op.a975b3.2: %ValueType.Op.type.307780.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.4f3: <witness> = custom_witness (%ValueType.Op.a975b3.2), @Copy [concrete]
// CHECK:STDOUT:   %facet_value.b92: %facet_type.130 = facet_value %ValueType, (%custom_witness.d52, %DestroyImpl.impl_witness.32d, %custom_witness.4f3) [concrete]
// CHECK:STDOUT:   %Iterate_where.type.b80: type = facet_type <@Iterate where %rewrite.elem0.c26 = %facet_value.b92> [concrete]
// CHECK:STDOUT:   %pattern_type.201: type = pattern_type %Iterate_where.type.b80 [concrete]
// CHECK:STDOUT:   %R.patt: %pattern_type.201 = symbolic_binding_pattern R, 0 [symbolic]
// CHECK:STDOUT:   %R: %Iterate_where.type.b80 = symbolic_binding R, 0 [symbolic]
// CHECK:STDOUT:   %R.as_type: type = facet_access_type %R [symbolic]
// CHECK:STDOUT:   %pattern_type.596: type = pattern_type %R.as_type [symbolic]
// CHECK:STDOUT:   %r.param_patt.197: %pattern_type.596 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %r.patt.2de: %pattern_type.596 = wrapper_binding_pattern r, %r.param_patt.197 [symbolic]
// CHECK:STDOUT:   %i.patt.c34: %pattern_type.e09 = value_binding_pattern i [concrete]
// CHECK:STDOUT:   %Iterate.lookup_impl_witness.fa3: <witness> = lookup_impl_witness %R, @Iterate [symbolic]
// CHECK:STDOUT:   %Iterate.facet.fd5: %Iterate.type = facet_value %R.as_type, (%Iterate.lookup_impl_witness.fa3) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.562: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.fd5) [symbolic]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.0b4: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.fd5) [symbolic]
// CHECK:STDOUT:   %.f85: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.562, %Iterate.facet.fd5 [symbolic]
// CHECK:STDOUT:   %impl.elem2.c47: %.f85 = impl_witness_access %Iterate.lookup_impl_witness.fa3, element2 [symbolic]
// CHECK:STDOUT:   %impl.elem1.cfc: %Destroy.type = impl_witness_access %Iterate.lookup_impl_witness.fa3, element1 [symbolic]
// CHECK:STDOUT:   %as_type.486: type = facet_access_type %impl.elem1.cfc [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.c6c: <specific function> = specific_impl_function %impl.elem2.c47, @Iterate.WithSelf.NewCursor(%Iterate.facet.fd5) [symbolic]
// CHECK:STDOUT:   %.2932: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.0b4, %Iterate.facet.fd5 [symbolic]
// CHECK:STDOUT:   %impl.elem3.ab4: %.2932 = impl_witness_access %Iterate.lookup_impl_witness.fa3, element3 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.16e: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value.b92) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e0b: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.533, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value.b92) [concrete]
// CHECK:STDOUT:   %Destroy.facet.0a7: %Destroy.type = facet_value %ValueType, (%custom_witness.d52, %DestroyImpl.impl_witness.32d) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.f5e: %Destroy.type = facet_value %DefaultOptionalStorage.16e, (%custom_witness.d60edf.7, %DestroyImpl.impl_witness.e0b) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.2eb: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value.b92) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.a3b: %OptionalStorage.type = facet_value %ValueType, (%OptionalStorage.impl_witness.2eb) [concrete]
// CHECK:STDOUT:   %Optional.71d: type = class_type @Optional, @Optional(%OptionalStorage.facet.a3b) [concrete]
// CHECK:STDOUT:   %specific_impl_fn.5df: <specific function> = specific_impl_function %impl.elem3.ab4, @Iterate.WithSelf.Next(%Iterate.facet.fd5) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.a9c: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.a3b) [concrete]
// CHECK:STDOUT:   %Optional.HasValue.b6a: %Optional.HasValue.type.a9c = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.Get.type.0c4: type = fn_type @Optional.Get, @Optional(%OptionalStorage.facet.a3b) [concrete]
// CHECK:STDOUT:   %Optional.Get.f04: %Optional.Get.type.0c4 = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.c4e: <specific function> = specific_function %Optional.HasValue.b6a, @Optional.HasValue(%OptionalStorage.facet.a3b) [concrete]
// CHECK:STDOUT:   %Optional.Get.specific_fn.200: <specific function> = specific_function %Optional.Get.f04, @Optional.Get(%OptionalStorage.facet.a3b) [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.type: type = fn_type @operator_PlusEqual__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk: %operator_PlusEqual__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc81 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.8ab: %SubobjectDestroy.type = facet_value %Optional.71d, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.041: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.8ab) [concrete]
// CHECK:STDOUT:   %Destroy.facet.aa6: %Destroy.type = facet_value %Optional.71d, (%custom_witness.d60edf.8, %DestroyImpl.impl_witness.041) [concrete]
// CHECK:STDOUT:   %MutableAndConstRange: type = class_type @MutableAndConstRange [concrete]
// CHECK:STDOUT:   %pattern_type.fdb: type = pattern_type %MutableAndConstRange [concrete]
// CHECK:STDOUT:   %Iterator: type = class_type @Iterator.1 [concrete]
// CHECK:STDOUT:   %Begin.type: type = fn_type @Begin [concrete]
// CHECK:STDOUT:   %Begin: %Begin.type = struct_value () [concrete]
// CHECK:STDOUT:   %End.type: type = fn_type @End [concrete]
// CHECK:STDOUT:   %End: %End.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.8cf: <witness> = custom_witness (%Iterator, %Iterator, %Begin, %End), @CppRangeForIterate [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.32188f.1: type = fn_type @Iterator.Op.1 [concrete]
// CHECK:STDOUT:   %Iterator.Op.63c09f.1: %Iterator.Op.type.32188f.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.240: <witness> = custom_witness (%Iterator.Op.63c09f.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.8b6: %SubobjectDestroy.type = facet_value %Iterator, (%custom_witness.240) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.9c0: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.8b6) [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.32188f.2: type = fn_type @Iterator.Op.2 [concrete]
// CHECK:STDOUT:   %Iterator.Op.63c09f.2: %Iterator.Op.type.32188f.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.0ca: <witness> = custom_witness (%ValueType, %Iterator.Op.63c09f.2), @CppUnsafeDeref [concrete]
// CHECK:STDOUT:   %Iterator.Op.type.32188f.3: type = fn_type @Iterator.Op.3 [concrete]
// CHECK:STDOUT:   %Iterator.Op.63c09f.3: %Iterator.Op.type.32188f.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.1f5: <witness> = custom_witness (%Iterator.Op.63c09f.3), @Inc [concrete]
// CHECK:STDOUT:   %Equal.type: type = fn_type @Equal [concrete]
// CHECK:STDOUT:   %Equal: %Equal.type = struct_value () [concrete]
// CHECK:STDOUT:   %NotEqual.type: type = fn_type @NotEqual [concrete]
// CHECK:STDOUT:   %NotEqual: %NotEqual.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.ead: <witness> = custom_witness (%Equal, %NotEqual), @EqWith, @EqWith(%Iterator) [concrete]
// CHECK:STDOUT:   %facet_value.731: %CppRange_where.type.4d3 = facet_value %MutableAndConstRange, (%custom_witness.240, %DestroyImpl.impl_witness.9c0, %custom_witness.d52, %DestroyImpl.impl_witness.32d, %custom_witness.4f3, %custom_witness.240, %DestroyImpl.impl_witness.9c0, %custom_witness.0ca, %custom_witness.1f5, %custom_witness.ead, %custom_witness.8cf) [concrete]
// CHECK:STDOUT:   %tuple.type.dab: type = tuple_type (%Iterator, %Iterator) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.9 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.453: %SubobjectDestroy.type = facet_value %tuple.type.dab, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e4c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.453) [concrete]
// CHECK:STDOUT:   %Destroy.facet.076: %Destroy.type = facet_value %tuple.type.dab, (%custom_witness.d60edf.9, %DestroyImpl.impl_witness.e4c) [concrete]
// CHECK:STDOUT:   %Iterate.impl_witness.77b: <witness> = impl_witness imports.%Iterate.impl_witness_table.e41, @T.as_type.as.Iterate.impl(%facet_value.731) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.type.969: type = fn_type @T.as_type.as.Iterate.impl.NewCursor, @T.as_type.as.Iterate.impl(%facet_value.731) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.2f6: %T.as_type.as.Iterate.impl.NewCursor.type.969 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.type.948: type = fn_type @T.as_type.as.Iterate.impl.Next, @T.as_type.as.Iterate.impl(%facet_value.731) [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.0c3: %T.as_type.as.Iterate.impl.Next.type.948 = struct_value () [concrete]
// CHECK:STDOUT:   %facet_value.0f3: %Iterate_where.type.b80 = facet_value %MutableAndConstRange, (%Iterate.impl_witness.77b) [concrete]
// CHECK:STDOUT:   %r.param_patt.3a6: %pattern_type.fdb = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt.403: %pattern_type.fdb = wrapper_binding_pattern r, %r.param_patt.3a6 [concrete]
// CHECK:STDOUT:   %Iterate.facet.be2: %Iterate.type = facet_value %MutableAndConstRange, (%Iterate.impl_witness.77b) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type.0da: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet.be2) [concrete]
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type.87f: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet.be2) [concrete]
// CHECK:STDOUT:   %.c83: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type.0da, %Iterate.facet.be2 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.NewCursor.2f6, @T.as_type.as.Iterate.impl.NewCursor(%facet_value.731) [concrete]
// CHECK:STDOUT:   %.54e: type = fn_type_with_self_type %Iterate.WithSelf.Next.type.87f, %Iterate.facet.be2 [concrete]
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.specific_fn: <specific function> = specific_function %T.as_type.as.Iterate.impl.Next.0c3, @T.as_type.as.Iterate.impl.Next(%facet_value.731) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.db0: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.076) [concrete]
// CHECK:STDOUT:   %complete_type.2cb: <witness> = complete_type_witness %tuple.type.dab [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .OverloadADL = %OverloadADL
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.d9a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.020)]
// CHECK:STDOUT:   %Core.import_ref.2e6: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None.type (%T.as_type.as.OptionalStorage.impl.None.type.38d) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.None (constants.%T.as_type.as.OptionalStorage.impl.None.f46)]
// CHECK:STDOUT:   %Core.import_ref.8049: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.695) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.39d)]
// CHECK:STDOUT:   %Core.import_ref.f49: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has.type (%T.as_type.as.OptionalStorage.impl.Has.type.8aa) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Has (constants.%T.as_type.as.OptionalStorage.impl.Has.8ed)]
// CHECK:STDOUT:   %Core.import_ref.c8c: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get.type (%T.as_type.as.OptionalStorage.impl.Get.type.74f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Get (constants.%T.as_type.as.OptionalStorage.impl.Get.188)]
// CHECK:STDOUT:   %Core.import_ref.1cf = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.f67 = impl_witness_table (%Core.import_ref.d9a, %Core.import_ref.2e6, %Core.import_ref.8049, %Core.import_ref.f49, %Core.import_ref.c8c, %Core.import_ref.1cf), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.191: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.4b0) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.05f)]
// CHECK:STDOUT:   %Core.import_ref.6c47: @Optional.%Optional.Get.type (%Optional.Get.type.7f6) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @Optional.%Optional.Get (constants.%Optional.Get.d28)]
// CHECK:STDOUT:   %Core.import_ref.28a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/iterate, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.28a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.409: %facet_type.130 = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%facet_value (constants.%facet_value.692)]
// CHECK:STDOUT:   %Core.import_ref.edb: %Destroy.type = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%Destroy.facet (constants.%Destroy.facet.59a)]
// CHECK:STDOUT:   %Core.import_ref.e2f: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor.type (%T.as_type.as.Iterate.impl.NewCursor.type.c0f) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.NewCursor (constants.%T.as_type.as.Iterate.impl.NewCursor.396)]
// CHECK:STDOUT:   %Core.import_ref.caf: @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next.type (%T.as_type.as.Iterate.impl.Next.type.a7d) = import_ref Core//prelude/iterate, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.Iterate.impl.%T.as_type.as.Iterate.impl.Next (constants.%T.as_type.as.Iterate.impl.Next.02f)]
// CHECK:STDOUT:   %Iterate.impl_witness_table.e41 = impl_witness_table (%Core.import_ref.409, %Core.import_ref.edb, %Core.import_ref.e2f, %Core.import_ref.caf), @T.as_type.as.Iterate.impl [concrete]
// CHECK:STDOUT:   %OverloadADL: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .ValueType = %ValueType.decl
// CHECK:STDOUT:     .MutableAndConstRange = %MutableAndConstRange.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ValueType.decl: type = class_decl @ValueType [concrete = constants.%ValueType] {} {}
// CHECK:STDOUT:   %Core.import_ref.cb3: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.533 = impl_witness_table (%Core.import_ref.cb3), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.decl: %operator_PlusEqual__carbon_thunk.type = fn_decl @operator_PlusEqual__carbon_thunk [concrete = constants.%operator_PlusEqual__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MutableAndConstRange.decl: type = class_decl @MutableAndConstRange [concrete = constants.%MutableAndConstRange] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @TestIterate(%R.loc77_17.2: %Iterate_where.type.b80) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.lookup_impl_witness: <witness> = lookup_impl_witness %R.loc77_17.1, @Iterate [symbolic = %Iterate.lookup_impl_witness (constants.%Iterate.lookup_impl_witness.fa3)]
// CHECK:STDOUT:   %Iterate.facet: %Iterate.type = facet_value %R.as_type.loc77_83.1, (%Iterate.lookup_impl_witness) [symbolic = %Iterate.facet (constants.%Iterate.facet.fd5)]
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type: type = fn_type @Iterate.WithSelf.NewCursor, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.NewCursor.type (constants.%Iterate.WithSelf.NewCursor.type.562)]
// CHECK:STDOUT:   %.loc81_41.20: type = fn_type_with_self_type %Iterate.WithSelf.NewCursor.type, %Iterate.facet [symbolic = %.loc81_41.20 (constants.%.f85)]
// CHECK:STDOUT:   %impl.elem2.loc81_41.2: @TestIterate.%.loc81_41.20 (%.f85) = impl_witness_access %Iterate.lookup_impl_witness, element2 [symbolic = %impl.elem2.loc81_41.2 (constants.%impl.elem2.c47)]
// CHECK:STDOUT:   %specific_impl_fn.loc81_41.3: <specific function> = specific_impl_function %impl.elem2.loc81_41.2, @Iterate.WithSelf.NewCursor(%Iterate.facet) [symbolic = %specific_impl_fn.loc81_41.3 (constants.%specific_impl_fn.c6c)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type: type = fn_type @Iterate.WithSelf.Next, @Iterate.WithSelf(%Iterate.facet) [symbolic = %Iterate.WithSelf.Next.type (constants.%Iterate.WithSelf.Next.type.0b4)]
// CHECK:STDOUT:   %.loc81_41.21: type = fn_type_with_self_type %Iterate.WithSelf.Next.type, %Iterate.facet [symbolic = %.loc81_41.21 (constants.%.2932)]
// CHECK:STDOUT:   %impl.elem3.loc81_41.2: @TestIterate.%.loc81_41.21 (%.2932) = impl_witness_access %Iterate.lookup_impl_witness, element3 [symbolic = %impl.elem3.loc81_41.2 (constants.%impl.elem3.ab4)]
// CHECK:STDOUT:   %specific_impl_fn.loc81_41.4: <specific function> = specific_impl_function %impl.elem3.loc81_41.2, @Iterate.WithSelf.Next(%Iterate.facet) [symbolic = %specific_impl_fn.loc81_41.4 (constants.%specific_impl_fn.5df)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%r.param: @TestIterate.%R.as_type.loc77_83.1 (%R.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %i.patt: %pattern_type.e09 = value_binding_pattern i [concrete = constants.%i.patt.c34]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %r.ref: @TestIterate.%R.as_type.loc77_83.1 (%R.as_type) = name_ref r, %r
// CHECK:STDOUT:     %impl.elem2.loc81_41.1: @TestIterate.%.loc81_41.20 (%.f85) = impl_witness_access constants.%Iterate.lookup_impl_witness.fa3, element2 [symbolic = %impl.elem2.loc81_41.2 (constants.%impl.elem2.c47)]
// CHECK:STDOUT:     %bound_method.loc81_41.1: <bound method> = bound_method %r.ref, %impl.elem2.loc81_41.1
// CHECK:STDOUT:     %specific_impl_fn.loc81_41.1: <specific function> = specific_impl_function %impl.elem2.loc81_41.1, @Iterate.WithSelf.NewCursor(constants.%Iterate.facet.fd5) [symbolic = %specific_impl_fn.loc81_41.3 (constants.%specific_impl_fn.c6c)]
// CHECK:STDOUT:     %bound_method.loc81_41.2: <bound method> = bound_method %r.ref, %specific_impl_fn.loc81_41.1
// CHECK:STDOUT:     %var: ref @TestIterate.%as_type (%as_type.486) = var_storage invalid
// CHECK:STDOUT:     %Iterate.WithSelf.NewCursor.call: init @TestIterate.%as_type (%as_type.486) to %var = call %bound_method.loc81_41.2(%r.ref)
// CHECK:STDOUT:     assign %var, %Iterate.WithSelf.NewCursor.call
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.next:
// CHECK:STDOUT:     %impl.elem3.loc81_41.1: @TestIterate.%.loc81_41.21 (%.2932) = impl_witness_access constants.%Iterate.lookup_impl_witness.fa3, element3 [symbolic = %impl.elem3.loc81_41.2 (constants.%impl.elem3.ab4)]
// CHECK:STDOUT:     %bound_method.loc81_41.3: <bound method> = bound_method %r.ref, %impl.elem3.loc81_41.1
// CHECK:STDOUT:     %specific_impl_fn.loc81_41.2: <specific function> = specific_impl_function %impl.elem3.loc81_41.1, @Iterate.WithSelf.Next(constants.%Iterate.facet.fd5) [symbolic = %specific_impl_fn.loc81_41.4 (constants.%specific_impl_fn.5df)]
// CHECK:STDOUT:     %bound_method.loc81_41.4: <bound method> = bound_method %r.ref, %specific_impl_fn.loc81_41.2
// CHECK:STDOUT:     %.loc81_41.1: ref %Optional.71d = temporary_storage
// CHECK:STDOUT:     %Iterate.WithSelf.Next.call: init %Optional.71d to %.loc81_41.1 = call %bound_method.loc81_41.4(%r.ref, %var)
// CHECK:STDOUT:     %.loc81_41.2: ref %Optional.71d = temporary %.loc81_41.1, %Iterate.WithSelf.Next.call
// CHECK:STDOUT:     %.loc81_41.3: %Optional.HasValue.type.a9c = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.a3b) [concrete = constants.%Optional.HasValue.b6a]
// CHECK:STDOUT:     %HasValue.ref: %Optional.HasValue.type.a9c = name_ref HasValue, %.loc81_41.3 [concrete = constants.%Optional.HasValue.b6a]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %.loc81_41.2, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.a3b) [concrete = constants.%Optional.HasValue.specific_fn.c4e]
// CHECK:STDOUT:     %bound_method.loc81_41.5: <bound method> = bound_method %.loc81_41.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:     %.loc81_41.4: %Optional.71d = acquire_value %.loc81_41.2
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc81_41.5(%.loc81_41.4)
// CHECK:STDOUT:     %.loc81_41.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:     %.loc81_41.6: bool = converted %Optional.HasValue.call, %.loc81_41.5
// CHECK:STDOUT:     if %.loc81_41.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.body:
// CHECK:STDOUT:     %.loc81_41.7: %Optional.Get.type.0c4 = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.a3b) [concrete = constants.%Optional.Get.f04]
// CHECK:STDOUT:     %Get.ref: %Optional.Get.type.0c4 = name_ref Get, %.loc81_41.7 [concrete = constants.%Optional.Get.f04]
// CHECK:STDOUT:     %Optional.Get.bound: <bound method> = bound_method %.loc81_41.2, %Get.ref
// CHECK:STDOUT:     %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.a3b) [concrete = constants.%Optional.Get.specific_fn.200]
// CHECK:STDOUT:     %bound_method.loc81_41.6: <bound method> = bound_method %.loc81_41.2, %Optional.Get.specific_fn
// CHECK:STDOUT:     %.loc81_41.8: ref %ValueType = temporary_storage
// CHECK:STDOUT:     %.loc81_41.9: %Optional.71d = acquire_value %.loc81_41.2
// CHECK:STDOUT:     %Optional.Get.call: init %ValueType to %.loc81_41.8 = call %bound_method.loc81_41.6(%.loc81_41.9)
// CHECK:STDOUT:     %.loc81_41.10: ref %ValueType = temporary %.loc81_41.8, %Optional.Get.call
// CHECK:STDOUT:     %.loc81_41.11: %ValueType = acquire_value %.loc81_41.10
// CHECK:STDOUT:     %.loc81_26: type = splice_block %ValueType.ref.loc81 [concrete = constants.%ValueType] {
// CHECK:STDOUT:       %Cpp.ref.loc81: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %OverloadADL.ref.loc81: <namespace> = name_ref OverloadADL, imports.%OverloadADL [concrete = imports.%OverloadADL]
// CHECK:STDOUT:       %ValueType.ref.loc81: type = name_ref ValueType, imports.%ValueType.decl [concrete = constants.%ValueType]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %i: %ValueType = wrapper_binding i, %.loc81_41.11
// CHECK:STDOUT:     %sum.ref: ref %ValueType = name_ref sum, %sum
// CHECK:STDOUT:     %i.ref: %ValueType = name_ref i, %i
// CHECK:STDOUT:     %.loc82_12: ref %ValueType = value_as_ref %i.ref
// CHECK:STDOUT:     %addr.loc82: %ptr.6ed = addr_of %.loc82_12
// CHECK:STDOUT:     %.loc82_9.1: %ptr.403 = as_compatible %addr.loc82
// CHECK:STDOUT:     %.loc82_9.2: %ptr.403 = converted %addr.loc82, %.loc82_9.1
// CHECK:STDOUT:     %operator_PlusEqual__carbon_thunk.call: ref %ValueType = call imports.%operator_PlusEqual__carbon_thunk.decl(%sum.ref, %.loc82_9.2)
// CHECK:STDOUT:     %Destroy.facet.loc81_41.1: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.d52, constants.%DestroyImpl.impl_witness.32d) [concrete = constants.%Destroy.facet.0a7]
// CHECK:STDOUT:     %.loc81_41.12: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc81_41.1 [concrete = constants.%Destroy.facet.0a7]
// CHECK:STDOUT:     %Destroy.facet.loc81_41.2: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.d52, constants.%DestroyImpl.impl_witness.32d) [concrete = constants.%Destroy.facet.0a7]
// CHECK:STDOUT:     %.loc81_41.13: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc81_41.2 [concrete = constants.%Destroy.facet.0a7]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc81_41.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc81_41.10)
// CHECK:STDOUT:     %Destroy.facet.loc81_41.3: %Destroy.type = facet_value constants.%Optional.71d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.041) [concrete = constants.%Destroy.facet.aa6]
// CHECK:STDOUT:     %.loc81_41.14: %Destroy.type = converted constants.%Optional.71d, %Destroy.facet.loc81_41.3 [concrete = constants.%Destroy.facet.aa6]
// CHECK:STDOUT:     %Destroy.facet.loc81_41.4: %Destroy.type = facet_value constants.%Optional.71d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.041) [concrete = constants.%Destroy.facet.aa6]
// CHECK:STDOUT:     %.loc81_41.15: %Destroy.type = converted constants.%Optional.71d, %Destroy.facet.loc81_41.4 [concrete = constants.%Destroy.facet.aa6]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc81_41.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc81_41.2)
// CHECK:STDOUT:     br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT:   !for.done:
// CHECK:STDOUT:     %Destroy.facet.loc81_41.5: %Destroy.type = facet_value constants.%Optional.71d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.041) [concrete = constants.%Destroy.facet.aa6]
// CHECK:STDOUT:     %.loc81_41.16: %Destroy.type = converted constants.%Optional.71d, %Destroy.facet.loc81_41.5 [concrete = constants.%Destroy.facet.aa6]
// CHECK:STDOUT:     %Destroy.facet.loc81_41.6: %Destroy.type = facet_value constants.%Optional.71d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.041) [concrete = constants.%Destroy.facet.aa6]
// CHECK:STDOUT:     %.loc81_41.17: %Destroy.type = converted constants.%Optional.71d, %Destroy.facet.loc81_41.6 [concrete = constants.%Destroy.facet.aa6]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc81_41.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc81_41.2)
// CHECK:STDOUT:     %.loc81_41.18: %Destroy.type = converted constants.%as_type.486, constants.%impl.elem1.cfc [symbolic = %impl.elem1 (constants.%impl.elem1.cfc)]
// CHECK:STDOUT:     %.loc81_41.19: %Destroy.type = converted constants.%as_type.486, constants.%impl.elem1.cfc [symbolic = %impl.elem1 (constants.%impl.elem1.cfc)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call.loc81_41.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc81(%self.param: ref %Optional.71d) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc81_41.1: ref %DefaultOptionalStorage.16e = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc81_41.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.16e, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.e0b) [concrete = constants.%Destroy.facet.f5e]
// CHECK:STDOUT:   %.loc81_41.2: %Destroy.type = converted constants.%DefaultOptionalStorage.16e, %Destroy.facet.loc81_41.1 [concrete = constants.%Destroy.facet.f5e]
// CHECK:STDOUT:   %Destroy.facet.loc81_41.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.16e, (constants.%custom_witness.d60edf.7, constants.%DestroyImpl.impl_witness.e0b) [concrete = constants.%Destroy.facet.f5e]
// CHECK:STDOUT:   %.loc81_41.3: %Destroy.type = converted constants.%DefaultOptionalStorage.16e, %Destroy.facet.loc81_41.2 [concrete = constants.%Destroy.facet.f5e]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc81_41.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestRangeFor(%mc.param: ref %MutableAndConstRange) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %i.patt: %pattern_type.e09 = value_binding_pattern i [concrete = constants.%i.patt.c34]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %mc.ref: ref %MutableAndConstRange = name_ref mc, %mc
// CHECK:STDOUT:   %impl.elem2: %.c83 = impl_witness_access constants.%Iterate.impl_witness.77b, element2 [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.2f6]
// CHECK:STDOUT:   %bound_method.loc95_42.1: <bound method> = bound_method %mc.ref, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc95_42.1: <specific function> = specific_function %impl.elem2, @T.as_type.as.Iterate.impl.NewCursor(constants.%facet_value.731) [concrete = constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn]
// CHECK:STDOUT:   %bound_method.loc95_42.2: <bound method> = bound_method %mc.ref, %specific_fn.loc95_42.1
// CHECK:STDOUT:   %var: ref %tuple.type.dab = var_storage invalid
// CHECK:STDOUT:   %.loc95_40.1: %MutableAndConstRange = acquire_value %mc.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.NewCursor.call: init %tuple.type.dab to %var = call %bound_method.loc95_42.2(%.loc95_40.1)
// CHECK:STDOUT:   assign %var, %T.as_type.as.Iterate.impl.NewCursor.call
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.next:
// CHECK:STDOUT:   %impl.elem3: %.54e = impl_witness_access constants.%Iterate.impl_witness.77b, element3 [concrete = constants.%T.as_type.as.Iterate.impl.Next.0c3]
// CHECK:STDOUT:   %bound_method.loc95_42.3: <bound method> = bound_method %mc.ref, %impl.elem3
// CHECK:STDOUT:   %specific_fn.loc95_42.2: <specific function> = specific_function %impl.elem3, @T.as_type.as.Iterate.impl.Next(constants.%facet_value.731) [concrete = constants.%T.as_type.as.Iterate.impl.Next.specific_fn]
// CHECK:STDOUT:   %bound_method.loc95_42.4: <bound method> = bound_method %mc.ref, %specific_fn.loc95_42.2
// CHECK:STDOUT:   %.loc95_42.1: ref %Optional.71d = temporary_storage
// CHECK:STDOUT:   %.loc95_40.2: %MutableAndConstRange = acquire_value %mc.ref
// CHECK:STDOUT:   %T.as_type.as.Iterate.impl.Next.call: init %Optional.71d to %.loc95_42.1 = call %bound_method.loc95_42.4(%.loc95_40.2, %var)
// CHECK:STDOUT:   %.loc95_42.2: ref %Optional.71d = temporary %.loc95_42.1, %T.as_type.as.Iterate.impl.Next.call
// CHECK:STDOUT:   %.loc95_42.3: %Optional.HasValue.type.a9c = specific_constant imports.%Core.import_ref.191, @Optional(constants.%OptionalStorage.facet.a3b) [concrete = constants.%Optional.HasValue.b6a]
// CHECK:STDOUT:   %HasValue.ref: %Optional.HasValue.type.a9c = name_ref HasValue, %.loc95_42.3 [concrete = constants.%Optional.HasValue.b6a]
// CHECK:STDOUT:   %Optional.HasValue.bound: <bound method> = bound_method %.loc95_42.2, %HasValue.ref
// CHECK:STDOUT:   %Optional.HasValue.specific_fn: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet.a3b) [concrete = constants.%Optional.HasValue.specific_fn.c4e]
// CHECK:STDOUT:   %bound_method.loc95_42.5: <bound method> = bound_method %.loc95_42.2, %Optional.HasValue.specific_fn
// CHECK:STDOUT:   %.loc95_42.4: %Optional.71d = acquire_value %.loc95_42.2
// CHECK:STDOUT:   %Optional.HasValue.call: init bool = call %bound_method.loc95_42.5(%.loc95_42.4)
// CHECK:STDOUT:   %.loc95_42.5: bool = value_of_initializer %Optional.HasValue.call
// CHECK:STDOUT:   %.loc95_42.6: bool = converted %Optional.HasValue.call, %.loc95_42.5
// CHECK:STDOUT:   if %.loc95_42.6 br !for.body else br !for.done
// CHECK:STDOUT:
// CHECK:STDOUT: !for.body:
// CHECK:STDOUT:   %.loc95_42.7: %Optional.Get.type.0c4 = specific_constant imports.%Core.import_ref.6c47, @Optional(constants.%OptionalStorage.facet.a3b) [concrete = constants.%Optional.Get.f04]
// CHECK:STDOUT:   %Get.ref: %Optional.Get.type.0c4 = name_ref Get, %.loc95_42.7 [concrete = constants.%Optional.Get.f04]
// CHECK:STDOUT:   %Optional.Get.bound: <bound method> = bound_method %.loc95_42.2, %Get.ref
// CHECK:STDOUT:   %Optional.Get.specific_fn: <specific function> = specific_function %Get.ref, @Optional.Get(constants.%OptionalStorage.facet.a3b) [concrete = constants.%Optional.Get.specific_fn.200]
// CHECK:STDOUT:   %bound_method.loc95_42.6: <bound method> = bound_method %.loc95_42.2, %Optional.Get.specific_fn
// CHECK:STDOUT:   %.loc95_42.8: ref %ValueType = temporary_storage
// CHECK:STDOUT:   %.loc95_42.9: %Optional.71d = acquire_value %.loc95_42.2
// CHECK:STDOUT:   %Optional.Get.call: init %ValueType to %.loc95_42.8 = call %bound_method.loc95_42.6(%.loc95_42.9)
// CHECK:STDOUT:   %.loc95_42.10: ref %ValueType = temporary %.loc95_42.8, %Optional.Get.call
// CHECK:STDOUT:   %.loc95_42.11: %ValueType = acquire_value %.loc95_42.10
// CHECK:STDOUT:   %.loc95_26: type = splice_block %ValueType.ref.loc95 [concrete = constants.%ValueType] {
// CHECK:STDOUT:     %Cpp.ref.loc95: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %OverloadADL.ref.loc95: <namespace> = name_ref OverloadADL, imports.%OverloadADL [concrete = imports.%OverloadADL]
// CHECK:STDOUT:     %ValueType.ref.loc95: type = name_ref ValueType, imports.%ValueType.decl [concrete = constants.%ValueType]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %i: %ValueType = wrapper_binding i, %.loc95_42.11
// CHECK:STDOUT:   %sum.ref: ref %ValueType = name_ref sum, %sum
// CHECK:STDOUT:   %i.ref: %ValueType = name_ref i, %i
// CHECK:STDOUT:   %.loc96_12: ref %ValueType = value_as_ref %i.ref
// CHECK:STDOUT:   %addr.loc96: %ptr.6ed = addr_of %.loc96_12
// CHECK:STDOUT:   %.loc96_9.1: %ptr.403 = as_compatible %addr.loc96
// CHECK:STDOUT:   %.loc96_9.2: %ptr.403 = converted %addr.loc96, %.loc96_9.1
// CHECK:STDOUT:   %operator_PlusEqual__carbon_thunk.call: ref %ValueType = call imports.%operator_PlusEqual__carbon_thunk.decl(%sum.ref, %.loc96_9.2)
// CHECK:STDOUT:   %Destroy.facet.loc95_42.1: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.d52, constants.%DestroyImpl.impl_witness.32d) [concrete = constants.%Destroy.facet.0a7]
// CHECK:STDOUT:   %.loc95_42.12: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc95_42.1 [concrete = constants.%Destroy.facet.0a7]
// CHECK:STDOUT:   %Destroy.facet.loc95_42.2: %Destroy.type = facet_value constants.%ValueType, (constants.%custom_witness.d52, constants.%DestroyImpl.impl_witness.32d) [concrete = constants.%Destroy.facet.0a7]
// CHECK:STDOUT:   %.loc95_42.13: %Destroy.type = converted constants.%ValueType, %Destroy.facet.loc95_42.2 [concrete = constants.%Destroy.facet.0a7]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc95_42.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc95_42.10)
// CHECK:STDOUT:   %Destroy.facet.loc95_42.3: %Destroy.type = facet_value constants.%Optional.71d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.041) [concrete = constants.%Destroy.facet.aa6]
// CHECK:STDOUT:   %.loc95_42.14: %Destroy.type = converted constants.%Optional.71d, %Destroy.facet.loc95_42.3 [concrete = constants.%Destroy.facet.aa6]
// CHECK:STDOUT:   %Destroy.facet.loc95_42.4: %Destroy.type = facet_value constants.%Optional.71d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.041) [concrete = constants.%Destroy.facet.aa6]
// CHECK:STDOUT:   %.loc95_42.15: %Destroy.type = converted constants.%Optional.71d, %Destroy.facet.loc95_42.4 [concrete = constants.%Destroy.facet.aa6]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc95_42.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc95_42.2)
// CHECK:STDOUT:   br !for.next
// CHECK:STDOUT:
// CHECK:STDOUT: !for.done:
// CHECK:STDOUT:   %Destroy.facet.loc95_42.5: %Destroy.type = facet_value constants.%Optional.71d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.041) [concrete = constants.%Destroy.facet.aa6]
// CHECK:STDOUT:   %.loc95_42.16: %Destroy.type = converted constants.%Optional.71d, %Destroy.facet.loc95_42.5 [concrete = constants.%Destroy.facet.aa6]
// CHECK:STDOUT:   %Destroy.facet.loc95_42.6: %Destroy.type = facet_value constants.%Optional.71d, (constants.%custom_witness.d60edf.8, constants.%DestroyImpl.impl_witness.041) [concrete = constants.%Destroy.facet.aa6]
// CHECK:STDOUT:   %.loc95_42.17: %Destroy.type = converted constants.%Optional.71d, %Destroy.facet.loc95_42.6 [concrete = constants.%Destroy.facet.aa6]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc95_42.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc95_42.2)
// CHECK:STDOUT:   %Destroy.facet.loc95_42.7: %Destroy.type = facet_value constants.%tuple.type.dab, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.e4c) [concrete = constants.%Destroy.facet.076]
// CHECK:STDOUT:   %.loc95_42.18: %Destroy.type = converted constants.%tuple.type.dab, %Destroy.facet.loc95_42.7 [concrete = constants.%Destroy.facet.076]
// CHECK:STDOUT:   %Destroy.facet.loc95_42.8: %Destroy.type = facet_value constants.%tuple.type.dab, (constants.%custom_witness.d60edf.9, constants.%DestroyImpl.impl_witness.e4c) [concrete = constants.%Destroy.facet.076]
// CHECK:STDOUT:   %.loc95_42.19: %Destroy.type = converted constants.%tuple.type.dab, %Destroy.facet.loc95_42.8 [concrete = constants.%Destroy.facet.076]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc95_42.4: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%R) {
// CHECK:STDOUT:   %R.patt.loc77_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc77_17.1 => constants.%R
// CHECK:STDOUT:   %R.as_type.loc77_83.1 => constants.%R.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.596
// CHECK:STDOUT:   %r.param_patt.loc77_81.2 => constants.%r.param_patt.197
// CHECK:STDOUT:   %r.patt.loc77_81.2 => constants.%r.patt.2de
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @TestIterate(constants.%facet_value.0f3) {
// CHECK:STDOUT:   %R.patt.loc77_17.2 => constants.%R.patt
// CHECK:STDOUT:   %R.loc77_17.1 => constants.%facet_value.0f3
// CHECK:STDOUT:   %R.as_type.loc77_83.1 => constants.%MutableAndConstRange
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.fdb
// CHECK:STDOUT:   %r.param_patt.loc77_81.2 => constants.%r.param_patt.3a6
// CHECK:STDOUT:   %r.patt.loc77_81.2 => constants.%r.patt.403
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc77 => constants.%complete_type.357
// CHECK:STDOUT:   %Iterate.lookup_impl_witness => constants.%Iterate.impl_witness.77b
// CHECK:STDOUT:   %Iterate.facet => constants.%Iterate.facet.be2
// CHECK:STDOUT:   %Iterate.WithSelf.NewCursor.type => constants.%Iterate.WithSelf.NewCursor.type.0da
// CHECK:STDOUT:   %.loc81_41.20 => constants.%.c83
// CHECK:STDOUT:   %impl.elem2.loc81_41.2 => constants.%T.as_type.as.Iterate.impl.NewCursor.2f6
// CHECK:STDOUT:   %specific_impl_fn.loc81_41.3 => constants.%T.as_type.as.Iterate.impl.NewCursor.specific_fn
// CHECK:STDOUT:   %impl.elem1 => constants.%Destroy.facet.076
// CHECK:STDOUT:   %as_type => constants.%tuple.type.dab
// CHECK:STDOUT:   %require_complete.1 => constants.%complete_type.2cb
// CHECK:STDOUT:   %Iterate.WithSelf.Next.type => constants.%Iterate.WithSelf.Next.type.87f
// CHECK:STDOUT:   %.loc81_41.21 => constants.%.54e
// CHECK:STDOUT:   %impl.elem3.loc81_41.2 => constants.%T.as_type.as.Iterate.impl.Next.0c3
// CHECK:STDOUT:   %specific_impl_fn.loc81_41.4 => constants.%T.as_type.as.Iterate.impl.Next.specific_fn
// CHECK:STDOUT:   %SelfDestruct.specific_fn.6 => constants.%SelfDestruct.specific_fn.db0
// CHECK:STDOUT: }
// CHECK:STDOUT:
